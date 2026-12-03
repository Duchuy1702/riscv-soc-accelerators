module pipelined (
    input  logic        i_clk     ,
    input  logic        i_reset   ,
    input  logic [31:0] i_io_sw   ,
    output logic        o_ctrl    ,
    output logic        o_mispred ,
    output logic [31:0] o_io_lcd  ,
    output logic [31:0] o_io_ledg ,
    output logic [31:0] o_io_ledr ,
    output logic [6:0]  o_io_hex0 ,
    output logic [6:0]  o_io_hex1 ,
    output logic [6:0]  o_io_hex2 ,
    output logic [6:0]  o_io_hex3 ,
    output logic [6:0]  o_io_hex4 ,
    output logic [6:0]  o_io_hex5 ,
    output logic [6:0]  o_io_hex6 ,
    output logic [6:0]  o_io_hex7 ,
    output logic [31:0] o_pc_debug,
    output logic        o_insn_vld
);
    logic [31:0] imem_addr, imem_rdata;
    logic [31:0] dmem_addr, dmem_wdata, dmem_rdata;
    logic        dmem_wren;
    logic [2:0]  dmem_func3;

    cpu_core u_core (
        .i_clk(i_clk), .i_reset(i_reset), .i_io_sw(i_io_sw),
        .o_ctrl(o_ctrl), .o_mispred(o_mispred),
        .o_io_lcd(o_io_lcd), .o_io_ledg(o_io_ledg), .o_io_ledr(o_io_ledr),
        .o_io_hex0(o_io_hex0), .o_io_hex1(o_io_hex1), .o_io_hex2(o_io_hex2), .o_io_hex3(o_io_hex3),
        .o_io_hex4(o_io_hex4), .o_io_hex5(o_io_hex5), .o_io_hex6(o_io_hex6), .o_io_hex7(o_io_hex7),
        .o_pc_debug(o_pc_debug), .o_insn_vld(o_insn_vld),
        .o_imem_addr(imem_addr), .i_imem_rdata(imem_rdata),
        .o_dmem_addr(dmem_addr), .o_dmem_wdata(dmem_wdata), .o_dmem_wren(dmem_wren),
        .o_dmem_func3(dmem_func3), .i_dmem_rdata(dmem_rdata)
    );

    imem imem_dut (.pc(imem_addr), .instr(imem_rdata));

    dmem_2KiB u_dmem (
        .i_clk(i_clk), .rst_n(i_reset), .wr_en(dmem_wren), .addr(dmem_addr),
        .i_w_data(dmem_wdata), .i_func3(dmem_func3), .r_data(dmem_rdata)
    );
endmodule
