module soc_top #(
    parameter IMEM_FILE = "../sw/hex/isa_4b.hex",
    parameter DMEM_FILE = ""
)(
    input  logic         i_clk,
    input  logic         i_reset,
    input  logic [31:0]  i_io_sw,

    output logic [31:0]  o_io_ledr,
    output logic [31:0]  o_io_ledg,
    output logic [31:0]  o_io_lcd,
    output logic [6:0]   o_io_hex0,
    output logic [6:0]   o_io_hex1,
    output logic [6:0]   o_io_hex2,
    output logic [6:0]   o_io_hex3,
    output logic [6:0]   o_io_hex4,
    output logic [6:0]   o_io_hex5,
    output logic [6:0]   o_io_hex6,
    output logic [6:0]   o_io_hex7,
    output logic [31:0]  o_pc_debug,
    output logic         o_insn_vld,
    output logic         o_ctrl,
    output logic         o_mispred
);

    logic        dmem_we;
    logic [31:0] dmem_addr, dmem_wdata, dmem_rdata;
    logic [2:0]  dmem_func3;
    logic        psel, penable, pwrite;
    logic [31:0] paddr, pwdata, prdata;
    logic        irq, mie, irq_ack;
    logic [31:0] mtvec, epc;

    pipelined #(.IMEM_FILE(IMEM_FILE)) u_cpu (
        .i_clk(i_clk), .i_reset(i_reset), .i_io_sw(i_io_sw),
        .o_ctrl(o_ctrl), .o_mispred(o_mispred),
        .o_io_lcd(o_io_lcd), .o_io_ledg(o_io_ledg), .o_io_ledr(o_io_ledr),
        .o_io_hex0(o_io_hex0), .o_io_hex1(o_io_hex1), .o_io_hex2(o_io_hex2), .o_io_hex3(o_io_hex3),
        .o_io_hex4(o_io_hex4), .o_io_hex5(o_io_hex5), .o_io_hex6(o_io_hex6), .o_io_hex7(o_io_hex7),
        .o_pc_debug(o_pc_debug), .o_insn_vld(o_insn_vld),
        .o_dmem_we(dmem_we), .o_dmem_addr(dmem_addr), .o_dmem_wdata(dmem_wdata),
        .o_dmem_func3(dmem_func3), .i_dmem_rdata(dmem_rdata),
        .o_psel(psel), .o_penable(penable), .o_pwrite(pwrite),
        .o_paddr(paddr), .o_pwdata(pwdata), .i_prdata(prdata),
        .i_irq(irq), .i_mie(mie), .i_mtvec(mtvec), .o_irq_ack(irq_ack), .o_epc(epc)
    );

    logic sel_conv, sel_dma, sel_mat, sel_tim, sel_irq;
    logic apb_wr;
    assign sel_conv = (paddr[31:8]  == 24'h4000_02);
    assign sel_dma  = (paddr[31:12] == 20'h4000_1);
    assign sel_mat  = (paddr[31:16] == 16'h2001);
    assign sel_tim  = (paddr[31:16] == 16'h3000);
    assign sel_irq  = (paddr[31:16] == 16'h5000);
    assign apb_wr   = psel & penable & pwrite;

    logic [31:0] conv_rdata, dma_rdata, mat_rdata, tim_rdata, irq_rdata;
    always_comb begin
        if      (sel_conv) prdata = conv_rdata;
        else if (sel_dma)  prdata = dma_rdata;
        else if (sel_mat)  prdata = mat_rdata;
        else if (sel_tim)  prdata = tim_rdata;
        else if (sel_irq)  prdata = irq_rdata;
        else               prdata = 32'h0;
    end

    logic [31:0] m_awaddr, m_wdata, m_araddr, m_rdata;
    logic [7:0]  m_awlen, m_arlen;  logic [2:0] m_awsize, m_arsize;  logic [1:0] m_awburst, m_arburst, m_bresp, m_rresp;
    logic        m_awvalid, m_awready, m_wvalid, m_wready, m_wlast, m_bvalid, m_bready;
    logic        m_arvalid, m_arready, m_rvalid, m_rready, m_rlast;  logic [3:0] m_wstrb;

    logic [31:0] s0_awaddr, s0_wdata, s0_araddr, s0_rdata;  logic [7:0] s0_awlen, s0_arlen;  logic [2:0] s0_awsize, s0_arsize;
    logic [1:0]  s0_awburst, s0_arburst, s0_bresp, s0_rresp;  logic [3:0] s0_wstrb;
    logic        s0_awvalid, s0_awready, s0_wvalid, s0_wready, s0_wlast, s0_bvalid, s0_bready, s0_arvalid, s0_arready, s0_rvalid, s0_rready, s0_rlast;
    logic [31:0] s1_awaddr, s1_wdata, s1_araddr, s1_rdata;  logic [7:0] s1_awlen, s1_arlen;  logic [2:0] s1_awsize, s1_arsize;
    logic [1:0]  s1_awburst, s1_arburst, s1_bresp, s1_rresp;  logic [3:0] s1_wstrb;
    logic        s1_awvalid, s1_awready, s1_wvalid, s1_wready, s1_wlast, s1_bvalid, s1_bready, s1_arvalid, s1_arready, s1_rvalid, s1_rready, s1_rlast;
    logic [31:0] s2_awaddr, s2_wdata, s2_araddr, s2_rdata;  logic [7:0] s2_awlen, s2_arlen;  logic [2:0] s2_awsize, s2_arsize;
    logic [1:0]  s2_awburst, s2_arburst, s2_bresp, s2_rresp;  logic [3:0] s2_wstrb;
    logic        s2_awvalid, s2_awready, s2_wvalid, s2_wready, s2_wlast, s2_bvalid, s2_bready, s2_arvalid, s2_arready, s2_rvalid, s2_rready, s2_rlast;
    logic [31:0] s3_awaddr, s3_wdata, s3_araddr, s3_rdata;  logic [7:0] s3_awlen, s3_arlen;  logic [2:0] s3_awsize, s3_arsize;
    logic [1:0]  s3_awburst, s3_arburst, s3_bresp, s3_rresp;  logic [3:0] s3_wstrb;
    logic        s3_awvalid, s3_awready, s3_wvalid, s3_wready, s3_wlast, s3_bvalid, s3_bready, s3_arvalid, s3_arready, s3_rvalid, s3_rready, s3_rlast;

    axi_router_1to4 u_router (
        .clk(i_clk), .rst_n(i_reset),
        .m_awaddr(m_awaddr), .m_awlen(m_awlen), .m_awsize(m_awsize), .m_awburst(m_awburst), .m_awvalid(m_awvalid), .m_awready(m_awready),
        .m_wdata(m_wdata), .m_wstrb(m_wstrb), .m_wlast(m_wlast), .m_wvalid(m_wvalid), .m_wready(m_wready),
        .m_bresp(m_bresp), .m_bvalid(m_bvalid), .m_bready(m_bready),
        .m_araddr(m_araddr), .m_arlen(m_arlen), .m_arsize(m_arsize), .m_arburst(m_arburst), .m_arvalid(m_arvalid), .m_arready(m_arready),
        .m_rdata(m_rdata), .m_rresp(m_rresp), .m_rlast(m_rlast), .m_rvalid(m_rvalid), .m_rready(m_rready),
        .s0_awaddr(s0_awaddr), .s0_awlen(s0_awlen), .s0_awsize(s0_awsize), .s0_awburst(s0_awburst), .s0_awvalid(s0_awvalid), .s0_awready(s0_awready),
        .s0_wdata(s0_wdata), .s0_wstrb(s0_wstrb), .s0_wlast(s0_wlast), .s0_wvalid(s0_wvalid), .s0_wready(s0_wready),
        .s0_bresp(s0_bresp), .s0_bvalid(s0_bvalid), .s0_bready(s0_bready),
        .s0_araddr(s0_araddr), .s0_arlen(s0_arlen), .s0_arsize(s0_arsize), .s0_arburst(s0_arburst), .s0_arvalid(s0_arvalid), .s0_arready(s0_arready),
        .s0_rdata(s0_rdata), .s0_rresp(s0_rresp), .s0_rlast(s0_rlast), .s0_rvalid(s0_rvalid), .s0_rready(s0_rready),
        .s1_awaddr(s1_awaddr), .s1_awlen(s1_awlen), .s1_awsize(s1_awsize), .s1_awburst(s1_awburst), .s1_awvalid(s1_awvalid), .s1_awready(s1_awready),
        .s1_wdata(s1_wdata), .s1_wstrb(s1_wstrb), .s1_wlast(s1_wlast), .s1_wvalid(s1_wvalid), .s1_wready(s1_wready),
        .s1_bresp(s1_bresp), .s1_bvalid(s1_bvalid), .s1_bready(s1_bready),
        .s1_araddr(s1_araddr), .s1_arlen(s1_arlen), .s1_arsize(s1_arsize), .s1_arburst(s1_arburst), .s1_arvalid(s1_arvalid), .s1_arready(s1_arready),
        .s1_rdata(s1_rdata), .s1_rresp(s1_rresp), .s1_rlast(s1_rlast), .s1_rvalid(s1_rvalid), .s1_rready(s1_rready),
        .s2_awaddr(s2_awaddr), .s2_awlen(s2_awlen), .s2_awsize(s2_awsize), .s2_awburst(s2_awburst), .s2_awvalid(s2_awvalid), .s2_awready(s2_awready),
        .s2_wdata(s2_wdata), .s2_wstrb(s2_wstrb), .s2_wlast(s2_wlast), .s2_wvalid(s2_wvalid), .s2_wready(s2_wready),
        .s2_bresp(s2_bresp), .s2_bvalid(s2_bvalid), .s2_bready(s2_bready),
        .s2_araddr(s2_araddr), .s2_arlen(s2_arlen), .s2_arsize(s2_arsize), .s2_arburst(s2_arburst), .s2_arvalid(s2_arvalid), .s2_arready(s2_arready),
        .s2_rdata(s2_rdata), .s2_rresp(s2_rresp), .s2_rlast(s2_rlast), .s2_rvalid(s2_rvalid), .s2_rready(s2_rready),
        .s3_awaddr(s3_awaddr), .s3_awlen(s3_awlen), .s3_awsize(s3_awsize), .s3_awburst(s3_awburst), .s3_awvalid(s3_awvalid), .s3_awready(s3_awready),
        .s3_wdata(s3_wdata), .s3_wstrb(s3_wstrb), .s3_wlast(s3_wlast), .s3_wvalid(s3_wvalid), .s3_wready(s3_wready),
        .s3_bresp(s3_bresp), .s3_bvalid(s3_bvalid), .s3_bready(s3_bready),
        .s3_araddr(s3_araddr), .s3_arlen(s3_arlen), .s3_arsize(s3_arsize), .s3_arburst(s3_arburst), .s3_arvalid(s3_arvalid), .s3_arready(s3_arready),
        .s3_rdata(s3_rdata), .s3_rresp(s3_rresp), .s3_rlast(s3_rlast), .s3_rvalid(s3_rvalid), .s3_rready(s3_rready)
    );

    dmem_axi #(.SIZE(4096), .DMEM_FILE(DMEM_FILE)) u_dmem (
        .i_clk(i_clk), .i_rst_n(i_reset),
        .wr_en(dmem_we), .addr(dmem_addr), .i_w_data(dmem_wdata), .i_func3(dmem_func3), .r_data(dmem_rdata),
        .s_axi_awaddr(s0_awaddr), .s_axi_awlen(s0_awlen), .s_axi_awsize(s0_awsize), .s_axi_awburst(s0_awburst),
        .s_axi_awvalid(s0_awvalid), .s_axi_awready(s0_awready),
        .s_axi_wdata(s0_wdata), .s_axi_wstrb(s0_wstrb), .s_axi_wlast(s0_wlast), .s_axi_wvalid(s0_wvalid), .s_axi_wready(s0_wready),
        .s_axi_bresp(s0_bresp), .s_axi_bvalid(s0_bvalid), .s_axi_bready(s0_bready),
        .s_axi_araddr(s0_araddr), .s_axi_arlen(s0_arlen), .s_axi_arsize(s0_arsize), .s_axi_arburst(s0_arburst),
        .s_axi_arvalid(s0_arvalid), .s_axi_arready(s0_arready),
        .s_axi_rdata(s0_rdata), .s_axi_rresp(s0_rresp), .s_axi_rlast(s0_rlast), .s_axi_rvalid(s0_rvalid), .s_axi_rready(s0_rready)
    );

    logic conv_irq;
    conv_accel u_conv (
        .i_clk(i_clk), .i_rst_n(i_reset),
        .i_addr(paddr[7:0]), .i_we(apb_wr & sel_conv), .i_wdata(pwdata), .o_rdata(conv_rdata), .o_irq(conv_irq),
        .s_axi_awaddr(s3_awaddr), .s_axi_awlen(s3_awlen), .s_axi_awsize(s3_awsize), .s_axi_awburst(s3_awburst),
        .s_axi_awvalid(s3_awvalid), .s_axi_awready(s3_awready),
        .s_axi_wdata(s3_wdata), .s_axi_wstrb(s3_wstrb), .s_axi_wlast(s3_wlast), .s_axi_wvalid(s3_wvalid), .s_axi_wready(s3_wready),
        .s_axi_bresp(s3_bresp), .s_axi_bvalid(s3_bvalid), .s_axi_bready(s3_bready),
        .s_axi_araddr(s3_araddr), .s_axi_arlen(s3_arlen), .s_axi_arsize(s3_arsize), .s_axi_arburst(s3_arburst),
        .s_axi_arvalid(s3_arvalid), .s_axi_arready(s3_arready),
        .s_axi_rdata(s3_rdata), .s_axi_rresp(s3_rresp), .s_axi_rlast(s3_rlast), .s_axi_rvalid(s3_rvalid), .s_axi_rready(s3_rready)
    );

    logic mat_irq;
    mat_accel u_mat (
        .i_clk(i_clk), .i_rst_n(i_reset),
        .i_addr(paddr[7:0]), .i_we(apb_wr & sel_mat), .i_wdata(pwdata), .o_rdata(mat_rdata), .o_irq(mat_irq),
        .sab_awaddr(s1_awaddr), .sab_awlen(s1_awlen), .sab_awsize(s1_awsize), .sab_awburst(s1_awburst),
        .sab_awvalid(s1_awvalid), .sab_awready(s1_awready),
        .sab_wdata(s1_wdata), .sab_wstrb(s1_wstrb), .sab_wlast(s1_wlast), .sab_wvalid(s1_wvalid), .sab_wready(s1_wready),
        .sab_bresp(s1_bresp), .sab_bvalid(s1_bvalid), .sab_bready(s1_bready),
        .sab_araddr(s1_araddr), .sab_arlen(s1_arlen), .sab_arsize(s1_arsize), .sab_arburst(s1_arburst),
        .sab_arvalid(s1_arvalid), .sab_arready(s1_arready),
        .sab_rdata(s1_rdata), .sab_rresp(s1_rresp), .sab_rlast(s1_rlast), .sab_rvalid(s1_rvalid), .sab_rready(s1_rready),
        .sc_awaddr(s2_awaddr), .sc_awlen(s2_awlen), .sc_awsize(s2_awsize), .sc_awburst(s2_awburst),
        .sc_awvalid(s2_awvalid), .sc_awready(s2_awready),
        .sc_wdata(s2_wdata), .sc_wstrb(s2_wstrb), .sc_wlast(s2_wlast), .sc_wvalid(s2_wvalid), .sc_wready(s2_wready),
        .sc_bresp(s2_bresp), .sc_bvalid(s2_bvalid), .sc_bready(s2_bready),
        .sc_araddr(s2_araddr), .sc_arlen(s2_arlen), .sc_arsize(s2_arsize), .sc_arburst(s2_arburst),
        .sc_arvalid(s2_arvalid), .sc_arready(s2_arready),
        .sc_rdata(s2_rdata), .sc_rresp(s2_rresp), .sc_rlast(s2_rlast), .sc_rvalid(s2_rvalid), .sc_rready(s2_rready)
    );

    logic dma_irq, dma_pready;
    dma_top #(.ADDR_WIDTH(32), .DATA_WIDTH(32), .MAX_BURST_LEN(16)) u_dma (
        .pclk(i_clk), .presetn(i_reset),
        .psel(psel & sel_dma), .penable(penable & sel_dma), .pwrite(pwrite),
        .paddr(paddr[11:0]), .pwdata(pwdata), .prdata(dma_rdata), .pready(dma_pready), .dma_int(dma_irq),
        .m_axi_awaddr(m_awaddr), .m_axi_awlen(m_awlen), .m_axi_awsize(m_awsize), .m_axi_awburst(m_awburst),
        .m_axi_awvalid(m_awvalid), .m_axi_awready(m_awready),
        .m_axi_wdata(m_wdata), .m_axi_wstrb(m_wstrb), .m_axi_wlast(m_wlast),
        .m_axi_wvalid(m_wvalid), .m_axi_wready(m_wready),
        .m_axi_bresp(m_bresp), .m_axi_bvalid(m_bvalid), .m_axi_bready(m_bready),
        .m_axi_araddr(m_araddr), .m_axi_arlen(m_arlen), .m_axi_arsize(m_arsize), .m_axi_arburst(m_arburst),
        .m_axi_arvalid(m_arvalid), .m_axi_arready(m_arready),
        .m_axi_rdata(m_rdata), .m_axi_rresp(m_rresp), .m_axi_rlast(m_rlast),
        .m_axi_rvalid(m_rvalid), .m_axi_rready(m_rready)
    );

    logic tim_irq, tim_pready, tim_pslverr;
    timer_top u_timer (
        .sys_clk(i_clk), .sys_rst_n(i_reset),
        .tim_psel(psel & sel_tim), .tim_pwrite(pwrite), .tim_penable(penable & sel_tim),
        .tim_paddr(paddr[11:0]), .tim_pwdata(pwdata), .tim_pstrb(4'hF), .dbg_mode(1'b0),
        .tim_int(tim_irq), .tim_prdata(tim_rdata), .tim_pready(tim_pready), .tim_pslverr(tim_pslverr)
    );

    irq_csr u_irq (
        .i_clk(i_clk), .i_rst_n(i_reset),
        .i_addr(paddr[7:0]), .i_we(apb_wr & sel_irq), .i_wdata(pwdata), .o_rdata(irq_rdata),
        .i_irq_src({tim_irq, mat_irq, conv_irq, dma_irq}),
        .o_irq(irq), .o_mie(mie), .o_mtvec(mtvec), .i_irq_ack(irq_ack), .i_epc(epc)
    );

endmodule
