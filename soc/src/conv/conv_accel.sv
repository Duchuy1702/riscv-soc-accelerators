module conv_accel #(
    parameter IMG_DEPTH = 256,
    parameter OUT_DEPTH = 256,
    parameter IMG_AW    = 8,
    parameter OUT_AW    = 8,
    parameter DIM_W     = 8
)(
    input  logic        i_clk,
    input  logic        i_rst_n,

    input  logic [7:0]  i_addr,
    input  logic        i_we,
    input  logic [31:0] i_wdata,
    output logic [31:0] o_rdata,
    output logic        o_irq,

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
    localparam [7:0] A_CTRL = 8'h00, A_STATUS = 8'h04, A_WIDTH = 8'h08,
                     A_HEIGHT = 8'h0C, A_IMG_ADDR = 8'h10, A_IMG_DATA = 8'h14,
                     A_KER_ADDR = 8'h18, A_KER_DATA = 8'h1C,
                     A_OUT_ADDR = 8'h20, A_OUT_DATA = 8'h24, A_IRQ = 8'h28;
    localparam int BW = IMG_AW - 2;

    localparam [1:0] RG_IMG = 2'b00, RG_KER = 2'b01;

    logic [DIM_W-1:0]  width_q, height_q;
    logic [IMG_AW-1:0] img_addr_q, img_addr_next;
    logic [3:0]        ker_addr_q;
    logic [7:0]        ker_q [0:8];
    logic [OUT_AW-1:0] out_addr_q, out_addr_next;
    logic [71:0]       ker_flat;
    logic              irq_ie, irq_ip, done_q;

    logic busy, done, start;
    logic cfg_we;

    logic        ax_wr_en, ax_rd_active, ax_wr_err, ax_rd_err;
    logic [31:0] ax_wr_addr, ax_wr_data, ax_rd_addr, ax_rd_beat_addr, ax_rd_data;
    logic [3:0]  ax_wr_strb;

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
        .i_wr_err(ax_wr_err),
        .o_rd_active(ax_rd_active), .o_rd_addr(ax_rd_addr), .o_rd_beat_addr(ax_rd_beat_addr),
        .i_rd_data(ax_rd_data), .i_rd_err(ax_rd_err)
    );

    logic ax_w_img, ax_w_ker, ax_w_out;
    assign ax_w_img = ax_wr_en && (ax_wr_addr[11:10] == RG_IMG);
    assign ax_w_ker = ax_wr_en && (ax_wr_addr[11:10] == RG_KER);
    assign ax_w_out = ax_wr_en &&  ax_wr_addr[11];
    assign ax_wr_err = ax_w_out || ((ax_w_img || ax_w_ker) && busy);

    logic ax_img_we, ax_ker_we;
    assign ax_img_we = ax_w_img && !busy;
    assign ax_ker_we = ax_w_ker && !busy;

    logic ax_r_img_act, ax_r_out_act;
    assign ax_r_img_act = ax_rd_active && (ax_rd_addr[11:10] == RG_IMG) && !busy;
    assign ax_r_out_act = ax_rd_active &&  ax_rd_addr[11];

    assign cfg_we = i_we && !busy;
    assign start  = i_we && (i_addr == A_CTRL) && i_wdata[0] && !busy;

    assign img_addr_next = (cfg_we && i_addr == A_IMG_ADDR) ? i_wdata[IMG_AW-1:0] : img_addr_q;
    assign out_addr_next = (i_we   && i_addr == A_OUT_ADDR) ? i_wdata[OUT_AW-1:0] : out_addr_q;

    integer k, b;
    always_ff @(posedge i_clk or negedge i_rst_n) begin
        if (!i_rst_n) begin
            width_q    <= {DIM_W{1'b0}};
            height_q   <= {DIM_W{1'b0}};
            img_addr_q <= {IMG_AW{1'b0}};
            ker_addr_q <= 4'd0;
            out_addr_q <= {OUT_AW{1'b0}};
            for (k = 0; k < 9; k = k + 1) ker_q[k] <= 8'h00;
        end else begin
            img_addr_q <= img_addr_next;
            out_addr_q <= out_addr_next;
            if (cfg_we && i_addr == A_WIDTH)    width_q    <= i_wdata[DIM_W-1:0];
            if (cfg_we && i_addr == A_HEIGHT)   height_q   <= i_wdata[DIM_W-1:0];
            if (cfg_we && i_addr == A_KER_ADDR) ker_addr_q <= i_wdata[3:0];
            if (cfg_we && i_addr == A_KER_DATA && ker_addr_q < 4'd9)
                ker_q[ker_addr_q] <= i_wdata[7:0];

            if (ax_ker_we)
                for (b = 0; b < 4; b = b + 1)
                    if (ax_wr_strb[b] && ({ax_wr_addr[3:2], 2'b00} + b) < 9)
                        ker_q[{ax_wr_addr[3:2], 2'b00} + b] <= ax_wr_data[8*b +: 8];
        end
    end

    always_ff @(posedge i_clk or negedge i_rst_n) begin
        if (!i_rst_n) begin
            irq_ie <= 1'b0;
            irq_ip <= 1'b0;
            done_q <= 1'b0;
        end else begin
            done_q <= done;
            if (i_we && i_addr == A_IRQ) irq_ie <= i_wdata[0];
            if (done && !done_q)                              irq_ip <= 1'b1;
            else if (i_we && i_addr == A_IRQ && i_wdata[1])   irq_ip <= 1'b0;
        end
    end
    assign o_irq = irq_ie & irq_ip;

    genvar g;
    generate
        for (g = 0; g < 9; g = g + 1) begin : g_ker
            assign ker_flat[8*g +: 8] = ker_q[g];
        end
    endgenerate

    logic [IMG_AW-1:0] core_img_raddr;
    logic [7:0]        img_rdata;
    logic [BW-1:0]     bank_raddr, bank_waddr;
    logic [3:0]        bank_we;
    logic [7:0]        bank_wdata [0:3];
    logic [7:0]        bank_rdata [0:3];
    logic [1:0]        lane_q;
    logic              cpu_img_we;

    assign cpu_img_we = cfg_we && (i_addr == A_IMG_DATA);

    always_comb begin
        for (int j = 0; j < 4; j++) begin
            if (ax_img_we) begin
                bank_we[j]    = ax_wr_strb[j];
                bank_wdata[j] = ax_wr_data[8*j +: 8];
            end else begin
                bank_we[j]    = cpu_img_we && (img_addr_q[1:0] == j[1:0]);
                bank_wdata[j] = i_wdata[7:0];
            end
        end
    end
    assign bank_waddr = ax_img_we ? ax_wr_addr[BW+1:2] : img_addr_q[IMG_AW-1:2];

    assign bank_raddr = busy         ? core_img_raddr[IMG_AW-1:2] :
                        ax_r_img_act ? ax_rd_addr[BW+1:2]         :
                                       img_addr_next[IMG_AW-1:2];

    always_ff @(posedge i_clk)
        lane_q <= busy ? core_img_raddr[1:0] : img_addr_next[1:0];

    generate
        for (g = 0; g < 4; g = g + 1) begin : g_bank
            sdp_ram #(.DW(8), .DEPTH(IMG_DEPTH/4), .AW(BW)) u_img_bank (
                .i_clk   (i_clk),
                .i_we    (bank_we[g]),
                .i_waddr (bank_waddr),
                .i_wdata (bank_wdata[g]),
                .i_raddr (bank_raddr),
                .o_rdata (bank_rdata[g])
            );
        end
    endgenerate
    assign img_rdata = bank_rdata[lane_q];

    logic              out_we;
    logic [OUT_AW-1:0] out_waddr, out_raddr;
    logic [31:0]       out_wdata, out_rdata;

    assign out_raddr = ax_r_out_act ? ax_rd_addr[OUT_AW+1:2] : out_addr_next;

    sdp_ram #(.DW(32), .DEPTH(OUT_DEPTH), .AW(OUT_AW)) u_out_ram (
        .i_clk   (i_clk),
        .i_we    (out_we),
        .i_waddr (out_waddr),
        .i_wdata (out_wdata),
        .i_raddr (out_raddr),
        .o_rdata (out_rdata)
    );

    logic [7:0] kw0, kw1, kw2, kw3;
    always_comb begin
        kw0 = 8'h0; kw1 = 8'h0; kw2 = 8'h0; kw3 = 8'h0;
        case (ax_rd_beat_addr[3:2])
            2'd0: begin kw0 = ker_q[0]; kw1 = ker_q[1]; kw2 = ker_q[2]; kw3 = ker_q[3]; end
            2'd1: begin kw0 = ker_q[4]; kw1 = ker_q[5]; kw2 = ker_q[6]; kw3 = ker_q[7]; end
            2'd2: begin kw0 = ker_q[8]; end
            default: ;
        endcase
    end
    always_comb begin
        if (ax_rd_beat_addr[11])
            ax_rd_data = out_rdata;
        else if (ax_rd_beat_addr[11:10] == RG_KER)
            ax_rd_data = {kw3, kw2, kw1, kw0};
        else
            ax_rd_data = {bank_rdata[3], bank_rdata[2], bank_rdata[1], bank_rdata[0]};
    end
    assign ax_rd_err = (ax_rd_beat_addr[11:10] == RG_IMG) && busy;

    conv_core #(.IMG_AW(IMG_AW), .OUT_AW(OUT_AW), .DIM_W(DIM_W)) u_core (
        .i_clk       (i_clk),
        .i_rst_n     (i_rst_n),
        .i_start     (start),
        .i_width     (width_q),
        .i_height    (height_q),
        .i_ker_flat  (ker_flat),
        .o_img_raddr (core_img_raddr),
        .i_img_rdata (img_rdata),
        .o_out_we    (out_we),
        .o_out_waddr (out_waddr),
        .o_out_wdata (out_wdata),
        .o_busy      (busy),
        .o_done      (done)
    );

    always_comb begin
        case (i_addr)
            A_CTRL    : o_rdata = 32'h0;
            A_STATUS  : o_rdata = {30'b0, done, busy};
            A_WIDTH   : o_rdata = {{(32-DIM_W){1'b0}}, width_q};
            A_HEIGHT  : o_rdata = {{(32-DIM_W){1'b0}}, height_q};
            A_IMG_ADDR: o_rdata = {{(32-IMG_AW){1'b0}}, img_addr_q};
            A_IMG_DATA: o_rdata = {24'b0, img_rdata};
            A_KER_ADDR: o_rdata = {28'b0, ker_addr_q};
            A_KER_DATA: o_rdata = (ker_addr_q < 4'd9) ? {{24{ker_q[ker_addr_q][7]}}, ker_q[ker_addr_q]} : 32'h0;
            A_OUT_ADDR: o_rdata = {{(32-OUT_AW){1'b0}}, out_addr_q};
            A_OUT_DATA: o_rdata = out_rdata;
            A_IRQ     : o_rdata = {30'b0, irq_ip, irq_ie};
            default   : o_rdata = 32'h0;
        endcase
    end
endmodule
