module gpio_in (
    input  logic        i_clk,
    input  logic        i_rst_n,
    input  logic [31:0] i_io_sw,
    output logic [31:0] o_gpio_in
);
    logic [31:0] sync_q1, sync_q2;

    always_ff @(posedge i_clk or negedge i_rst_n) begin
        if (!i_rst_n) begin
            sync_q1 <= 32'h0;
            sync_q2 <= 32'h0;
        end else begin
            sync_q1 <= i_io_sw;
            sync_q2 <= sync_q1;
        end
    end

    assign o_gpio_in = sync_q2;
endmodule
