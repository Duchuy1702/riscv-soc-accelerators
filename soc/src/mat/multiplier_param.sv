module multiplier_param #(
    parameter int WIDTH = 8
) (
    input  logic [WIDTH-1:0]   a,
    input  logic [WIDTH-1:0]   b,
    output logic [2*WIDTH-1:0] product
);

    logic [WIDTH-1:0] pp [0:WIDTH-1];

    genvar i, j;
    generate
        for (i = 0; i < WIDTH; i++) begin : gen_pp_row
            for (j = 0; j < WIDTH; j++) begin : gen_pp_bit
                assign pp[i][j] = a[j] & b[i];
            end
        end
    endgenerate

    logic [2*WIDTH-1:0] pp_shifted [0:WIDTH-1];
    generate
        for (i = 0; i < WIDTH; i++) begin : gen_shift
            assign pp_shifted[i] = ({{WIDTH{1'b0}}, pp[i]}) << i;
        end
    endgenerate

    logic [2*WIDTH-1:0] acc [0:WIDTH-1];
    assign acc[0] = pp_shifted[0];

    generate
        for (i = 1; i < WIDTH; i++) begin : gen_acc_stage
            logic cout_unused;
            adder_param #(.WIDTH(2*WIDTH)) u_add (
                .a    (acc[i-1]),
                .b    (pp_shifted[i]),
                .cin  (1'b0),
                .sum  (acc[i]),
                .cout (cout_unused)
            );
        end
    endgenerate

    assign product = acc[WIDTH-1];

endmodule
