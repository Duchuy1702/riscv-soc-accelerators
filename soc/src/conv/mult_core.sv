module mult_core (
    input  logic signed [15:0] i_a,
    input  logic signed [15:0] i_b,
    output logic signed [31:0] o_p
);
    assign o_p = i_a * i_b;
endmodule
