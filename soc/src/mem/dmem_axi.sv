module dmem_axi #(
    parameter int SIZE      = 4096,
    parameter     DMEM_FILE = ""
)(
    input  logic        i_clk,
    input  logic        i_rst_n,

    input  logic        wr_en,
    input  logic [31:0] addr,
    input  logic [31:0] i_w_data,
    input  logic [2:0]  i_func3,
    output logic [31:0] r_data,

    input  logic [31:0] s_axi_awaddr, input  logic [7:0] s_axi_awlen, input  logic [2:0] s_axi_awsize, input  logic [1:0] s_axi_awburst,
    input  logic        s_axi_awvalid, output logic s_axi_awready,
    input  logic [31:0] s_axi_wdata, input  logic [3:0] s_axi_wstrb, input  logic s_axi_wlast,
    input  logic        s_axi_wvalid, output logic s_axi_wready,
    output logic [1:0]  s_axi_bresp, output logic s_axi_bvalid, input  logic s_axi_bready,
    input  logic [31:0] s_axi_araddr, input  logic [7:0] s_axi_arlen, input  logic [2:0] s_axi_arsize, input  logic [1:0] s_axi_arburst,
    input  logic        s_axi_arvalid, output logic s_axi_arready,
    output logic [31:0] s_axi_rdata, output logic [1:0] s_axi_rresp, output logic s_axi_rlast,
    output logic        s_axi_rvalid, input  logic s_axi_rready
);
    localparam int AW = $clog2(SIZE);
    localparam [2:0] LB = 3'b000, LH = 3'b001, LW = 3'b010,
                     LBU = 3'b100, LHU = 3'b101,
                     SB = 3'b000, SH = 3'b001, SW = 3'b010;

    logic [7:0] d_mem [0:SIZE-1];

    integer i;
    generate
        if (DMEM_FILE == "") begin : g_zero
            initial for (i = 0; i < SIZE; i = i + 1) d_mem[i] = 8'h00;
        end else begin : g_file
            initial $readmemh(DMEM_FILE, d_mem);
        end
    endgenerate

    reg [8*256-1:0] fname;
    initial begin
        #0;
        if ($value$plusargs("DMEM=%s", fname)) begin
            $display("[DMEM] load data image: %0s", fname);
            $readmemh(fname, d_mem);
        end
    end

    logic [AW-1:0] a0, a1, a2, a3;
    assign a0 = addr[AW-1:0];
    assign a1 = addr[AW-1:0] + 1'b1;
    assign a2 = addr[AW-1:0] + 2'd2;
    assign a3 = addr[AW-1:0] + 2'd3;

    always_comb begin
        case (i_func3)
            LB : r_data = {{24{d_mem[a0][7]}}, d_mem[a0]};
            LBU: r_data = {24'b0, d_mem[a0]};
            LH : r_data = {{16{d_mem[a1][7]}}, d_mem[a1], d_mem[a0]};
            LHU: r_data = {16'b0, d_mem[a1], d_mem[a0]};
            LW : r_data = {d_mem[a3], d_mem[a2], d_mem[a1], d_mem[a0]};
            default: r_data = 32'h0;
        endcase
    end

    logic        ax_wr_en, ax_rd_active;
    logic [31:0] ax_wr_addr, ax_wr_data, ax_rd_addr, ax_rd_beat_addr;
    logic [3:0]  ax_wr_strb;
    logic [31:0] ax_rd_q;

    axi_slave_if u_axi (
        .clk(i_clk), .rst_n(i_rst_n),
        .s_axi_awaddr(s_axi_awaddr), .s_axi_awlen(s_axi_awlen), .s_axi_awsize(s_axi_awsize), .s_axi_awburst(s_axi_awburst),
        .s_axi_awvalid(s_axi_awvalid), .s_axi_awready(s_axi_awready),
        .s_axi_wdata(s_axi_wdata), .s_axi_wstrb(s_axi_wstrb), .s_axi_wlast(s_axi_wlast),
        .s_axi_wvalid(s_axi_wvalid), .s_axi_wready(s_axi_wready),
        .s_axi_bresp(s_axi_bresp), .s_axi_bvalid(s_axi_bvalid), .s_axi_bready(s_axi_bready),
        .s_axi_araddr(s_axi_araddr), .s_axi_arlen(s_axi_arlen), .s_axi_arsize(s_axi_arsize), .s_axi_arburst(s_axi_arburst),
        .s_axi_arvalid(s_axi_arvalid), .s_axi_arready(s_axi_arready),
        .s_axi_rdata(s_axi_rdata), .s_axi_rresp(s_axi_rresp), .s_axi_rlast(s_axi_rlast),
        .s_axi_rvalid(s_axi_rvalid), .s_axi_rready(s_axi_rready),
        .o_wr_en(ax_wr_en), .o_wr_addr(ax_wr_addr), .o_wr_data(ax_wr_data), .o_wr_strb(ax_wr_strb),
        .i_wr_err(1'b0),
        .o_rd_active(ax_rd_active), .o_rd_addr(ax_rd_addr), .o_rd_beat_addr(ax_rd_beat_addr),
        .i_rd_data(ax_rd_q), .i_rd_err(1'b0)
    );

    logic [AW-1:0] wa;
    logic [AW-1:0] ra;
    assign wa = {ax_wr_addr[AW-1:2], 2'b00};
    assign ra = {ax_rd_addr[AW-1:2], 2'b00};

    always_ff @(posedge i_clk) begin

        if (wr_en) begin
            case (i_func3)
                SB: d_mem[a0] <= i_w_data[7:0];
                SH: begin
                    d_mem[a0] <= i_w_data[7:0];
                    d_mem[a1] <= i_w_data[15:8];
                end
                SW: begin
                    d_mem[a0] <= i_w_data[7:0];
                    d_mem[a1] <= i_w_data[15:8];
                    d_mem[a2] <= i_w_data[23:16];
                    d_mem[a3] <= i_w_data[31:24];
                end
                default: ;
            endcase
        end

        if (ax_wr_en) begin
            if (ax_wr_strb[0]) d_mem[wa      ] <= ax_wr_data[7:0];
            if (ax_wr_strb[1]) d_mem[wa + 2'd1] <= ax_wr_data[15:8];
            if (ax_wr_strb[2]) d_mem[wa + 2'd2] <= ax_wr_data[23:16];
            if (ax_wr_strb[3]) d_mem[wa + 2'd3] <= ax_wr_data[31:24];
        end

        ax_rd_q <= {d_mem[ra + 2'd3], d_mem[ra + 2'd2], d_mem[ra + 2'd1], d_mem[ra]};
    end
endmodule
