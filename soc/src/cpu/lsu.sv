module lsu(
    input  logic         i_clk,
    input  logic         i_rst_n,
    input  logic         i_lsu_wren,
    input  logic [31:0]  i_lsu_addr,
    input  logic [31:0]  i_st_data,
    input  logic [31:0]  i_instr,
    input  logic [31:0]  i_io_sw,

    output logic [6:0]   o_io_hex0,
    output logic [6:0]   o_io_hex1,
    output logic [6:0]   o_io_hex2,
    output logic [6:0]   o_io_hex3,
    output logic [6:0]   o_io_hex4,
    output logic [6:0]   o_io_hex5,
    output logic [6:0]   o_io_hex6,
    output logic [6:0]   o_io_hex7,

    output logic [31:0]  o_ld_data,
    output logic [31:0]  o_io_ledr,
    output logic [31:0]  o_io_ledg,
    output logic [31:0]  o_io_lcd,

    output logic         o_dmem_we,
    output logic [31:0]  o_dmem_addr,
    output logic [31:0]  o_dmem_wdata,
    output logic [2:0]   o_dmem_func3,
    input  logic [31:0]  i_dmem_rdata,

    output logic         o_psel,
    output logic         o_penable,
    output logic         o_pwrite,
    output logic [31:0]  o_paddr,
    output logic [31:0]  o_pwdata,
    input  logic [31:0]  i_prdata
);

    logic is_load, is_store;
    assign is_load  = (i_instr[6:0] == 7'b0000011);
    assign is_store = i_lsu_wren;

    logic sel_dmem, sel_outbuf, sel_inbuf, sel_gpio_in, sel_led_out, sel_apb;
    assign sel_dmem    = (i_lsu_addr[31:16] == 16'h0000);
    assign sel_outbuf  = (i_lsu_addr[31:16] == 16'h1000);
    assign sel_inbuf   = (i_lsu_addr[31:16] == 16'h1001);
    assign sel_gpio_in = (i_lsu_addr        == 32'h4000_0000);
    assign sel_led_out = (i_lsu_addr        == 32'h4000_0004);
    assign sel_apb     = (i_lsu_addr[31:28] >= 4'h2) && (i_lsu_addr[31:28] <= 4'h5)
                         && !sel_gpio_in && !sel_led_out;

    logic [31:0] r_input_data, r_output_data, r_gpio_in;
    logic        wren_outbuf;

    assign wren_outbuf = is_store & (sel_outbuf | sel_led_out);

    input_buf u_input_buf(
        .i_clk   (i_clk),
        .rst_n   (i_rst_n),
        .func3   (i_instr[14:12]),
        .wren    (i_lsu_wren),
        .i_sw    (i_io_sw),
        .o_data  (r_input_data)
    );

    output_buf u_output_buf(
        .i_clk      (i_clk),
        .i_rst_n    (i_rst_n),
        .wren       (wren_outbuf),
        .func3      (i_instr[14:12]),
        .addr       (i_lsu_addr),
        .i_buf_data (i_st_data),
        .o_data     (r_output_data),
        .o_io_ledr  (o_io_ledr),
        .o_io_ledg  (o_io_ledg),
        .o_io_hex0  (o_io_hex0),
        .o_io_hex1  (o_io_hex1),
        .o_io_hex2  (o_io_hex2),
        .o_io_hex3  (o_io_hex3),
        .o_io_hex4  (o_io_hex4),
        .o_io_hex5  (o_io_hex5),
        .o_io_hex6  (o_io_hex6),
        .o_io_hex7  (o_io_hex7),
        .o_io_lcd   (o_io_lcd)
    );

    gpio_in u_gpio_in(
        .i_clk     (i_clk),
        .i_rst_n   (i_rst_n),
        .i_io_sw   (i_io_sw),
        .o_gpio_in (r_gpio_in)
    );

    assign o_dmem_we    = is_store & sel_dmem;
    assign o_dmem_addr  = i_lsu_addr;
    assign o_dmem_wdata = i_st_data;
    assign o_dmem_func3 = i_instr[14:12];

    assign o_psel    = sel_apb & (is_load | is_store);
    assign o_penable = o_psel;
    assign o_pwrite  = is_store;
    assign o_paddr   = i_lsu_addr;
    assign o_pwdata  = i_st_data;

    logic [31:0] ld_comb;
    always_comb begin
        ld_comb = 32'h0;
        if      (sel_dmem)    ld_comb = i_dmem_rdata;
        else if (sel_outbuf)  ld_comb = r_output_data;
        else if (sel_inbuf)   ld_comb = r_input_data;
        else if (sel_gpio_in) ld_comb = r_gpio_in;
        else if (sel_led_out) ld_comb = r_output_data;
        else if (sel_apb)     ld_comb = i_prdata;
    end

    always_ff @(posedge i_clk or negedge i_rst_n) begin
        if (!i_rst_n)     o_ld_data <= 32'h0;
        else if (is_load) o_ld_data <= ld_comb;
        else              o_ld_data <= 32'h0;
    end

endmodule
