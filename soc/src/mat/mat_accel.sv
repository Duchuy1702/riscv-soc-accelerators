module mat_accel (
    input  logic        i_clk,
    input  logic        i_rst_n,

    input  logic [7:0]  i_addr,
    input  logic        i_we,
    input  logic [31:0] i_wdata,
    output logic [31:0] o_rdata,
    output logic        o_irq,

    input  logic [31:0] sab_awaddr, input  logic [7:0] sab_awlen, input  logic [2:0] sab_awsize, input  logic [1:0] sab_awburst,
    input  logic        sab_awvalid, output logic sab_awready,
    input  logic [31:0] sab_wdata, input  logic [3:0] sab_wstrb, input  logic sab_wlast,
    input  logic        sab_wvalid, output logic sab_wready,
    output logic [1:0]  sab_bresp, output logic sab_bvalid, input  logic sab_bready,
    input  logic [31:0] sab_araddr, input  logic [7:0] sab_arlen, input  logic [2:0] sab_arsize, input  logic [1:0] sab_arburst,
    input  logic        sab_arvalid, output logic sab_arready,
    output logic [31:0] sab_rdata, output logic [1:0] sab_rresp, output logic sab_rlast,
    output logic        sab_rvalid, input  logic sab_rready,

    input  logic [31:0] sc_awaddr, input  logic [7:0] sc_awlen, input  logic [2:0] sc_awsize, input  logic [1:0] sc_awburst,
    input  logic        sc_awvalid, output logic sc_awready,
    input  logic [31:0] sc_wdata, input  logic [3:0] sc_wstrb, input  logic sc_wlast,
    input  logic        sc_wvalid, output logic sc_wready,
    output logic [1:0]  sc_bresp, output logic sc_bvalid, input  logic sc_bready,
    input  logic [31:0] sc_araddr, input  logic [7:0] sc_arlen, input  logic [2:0] sc_arsize, input  logic [1:0] sc_arburst,
    input  logic        sc_arvalid, output logic sc_arready,
    output logic [31:0] sc_rdata, output logic [1:0] sc_rresp, output logic sc_rlast,
    output logic        sc_rvalid, input  logic sc_rready
);
    localparam [7:0] OFF_CTRL = 8'h00, OFF_K_LEN = 8'h04, OFF_STATUS = 8'h08,
                     OFF_RD_ADDR = 8'h0C, OFF_RD_DATA = 8'h10, OFF_IER = 8'h14;

    logic [7:0]  a_mem [0:7][0:7];
    logic [7:0]  b_mem [0:7][0:7];
    logic        start_pulse, eng_busy, eng_new_result;
    logic [5:0]  rd_addr_q;
    logic [31:0] rd_data, k_len_q;
    logic        done_q, ier_q;
    logic        wr_start;

    assign wr_start = i_we && (i_addr == OFF_CTRL) && i_wdata[0] && !(eng_busy || start_pulse);

    always_ff @(posedge i_clk or negedge i_rst_n) begin
        if (!i_rst_n) begin
            start_pulse <= 1'b0;
            k_len_q     <= 32'd8;
            rd_addr_q   <= 6'd0;
            done_q      <= 1'b0;
            ier_q       <= 1'b0;
        end else begin
            start_pulse <= wr_start;
            if (i_we && i_addr == OFF_K_LEN)   k_len_q   <= i_wdata;
            if (i_we && i_addr == OFF_RD_ADDR) rd_addr_q <= i_wdata[5:0];
            if (i_we && i_addr == OFF_IER)     ier_q     <= i_wdata[0];
            if (eng_new_result)                                       done_q <= 1'b1;
            else if (wr_start)                                        done_q <= 1'b0;
            else if (i_we && i_addr == OFF_STATUS && i_wdata[1])      done_q <= 1'b0;
        end
    end

    always_comb begin
        case (i_addr)
            OFF_K_LEN  : o_rdata = k_len_q;
            OFF_STATUS : o_rdata = {30'h0, done_q, eng_busy | start_pulse};
            OFF_RD_ADDR: o_rdata = {26'h0, rd_addr_q};
            OFF_RD_DATA: o_rdata = rd_data;
            OFF_IER    : o_rdata = {31'h0, ier_q};
            default    : o_rdata = 32'h0;
        endcase
    end
    assign o_irq = ier_q & done_q;

    accel_input_axi #(.ADDR_WIDTH(32), .DATA_WIDTH(32)) u_input (
        .clk(i_clk), .rst_n(i_rst_n),
        .s_axi_awaddr(sab_awaddr), .s_axi_awlen(sab_awlen), .s_axi_awsize(sab_awsize), .s_axi_awburst(sab_awburst),
        .s_axi_awvalid(sab_awvalid), .s_axi_awready(sab_awready),
        .s_axi_wdata(sab_wdata), .s_axi_wstrb(sab_wstrb), .s_axi_wlast(sab_wlast),
        .s_axi_wvalid(sab_wvalid), .s_axi_wready(sab_wready),
        .s_axi_bresp(sab_bresp), .s_axi_bvalid(sab_bvalid), .s_axi_bready(sab_bready),
        .s_axi_araddr(sab_araddr), .s_axi_arlen(sab_arlen), .s_axi_arsize(sab_arsize), .s_axi_arburst(sab_arburst),
        .s_axi_arvalid(sab_arvalid), .s_axi_arready(sab_arready),
        .s_axi_rdata(sab_rdata), .s_axi_rresp(sab_rresp), .s_axi_rlast(sab_rlast),
        .s_axi_rvalid(sab_rvalid), .s_axi_rready(sab_rready),
        .a_mem_out(a_mem), .b_mem_out(b_mem)
    );

    accel_output_top #(.DATA_WIDTH(8), .ARRAY_SIZE(8), .ACC_WIDTH(32)) u_core (
        .clk(i_clk), .rst_n(i_rst_n),
        .start(start_pulse), .busy(eng_busy), .new_result(eng_new_result),
        .a_mem(a_mem), .b_mem(b_mem),
        .rd_addr(rd_addr_q), .rd_data(rd_data),
        .s_axi_awaddr(sc_awaddr), .s_axi_awlen(sc_awlen), .s_axi_awsize(sc_awsize), .s_axi_awburst(sc_awburst),
        .s_axi_awvalid(sc_awvalid), .s_axi_awready(sc_awready),
        .s_axi_wdata(sc_wdata), .s_axi_wstrb(sc_wstrb), .s_axi_wlast(sc_wlast),
        .s_axi_wvalid(sc_wvalid), .s_axi_wready(sc_wready),
        .s_axi_bresp(sc_bresp), .s_axi_bvalid(sc_bvalid), .s_axi_bready(sc_bready),
        .s_axi_araddr(sc_araddr), .s_axi_arlen(sc_arlen), .s_axi_arsize(sc_arsize), .s_axi_arburst(sc_arburst),
        .s_axi_arvalid(sc_arvalid), .s_axi_arready(sc_arready),
        .s_axi_rdata(sc_rdata), .s_axi_rresp(sc_rresp), .s_axi_rlast(sc_rlast),
        .s_axi_rvalid(sc_rvalid), .s_axi_rready(sc_rready)
    );
endmodule
