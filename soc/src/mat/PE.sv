module PE #(
    parameter int DATA_WIDTH = 8,
    parameter int ACC_WIDTH  = 32
) (
    input  logic                  clk,
    input  logic                  rst_n,
    input  logic                  clear_acc,
    input  logic                  en,

    input  logic [DATA_WIDTH-1:0] a_in,
    input  logic [DATA_WIDTH-1:0] b_in,

    output logic [DATA_WIDTH-1:0] a_out,
    output logic [DATA_WIDTH-1:0] b_out,

    output logic [ACC_WIDTH-1:0]  acc_out
);

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            a_out <= {DATA_WIDTH{1'b0}};
            b_out <= {DATA_WIDTH{1'b0}};
        end else begin
            a_out <= a_in;
            b_out <= b_in;
        end
    end

    logic [2*DATA_WIDTH-1:0] product;
    multiplier_param #(.WIDTH(DATA_WIDTH)) u_mult (
        .a       (a_in),
        .b       (b_in),
        .product (product)
    );

    logic [ACC_WIDTH-1:0] product_ext;
    assign product_ext = {{(ACC_WIDTH-2*DATA_WIDTH){1'b0}}, product};

    logic [ACC_WIDTH-1:0] acc_reg;
    logic [ACC_WIDTH-1:0] sum_next;
    logic                 cout_unused;

    adder_param #(.WIDTH(ACC_WIDTH)) u_acc_add (
        .a    (acc_reg),
        .b    (product_ext),
        .cin  (1'b0),
        .sum  (sum_next),
        .cout (cout_unused)
    );

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            acc_reg <= {ACC_WIDTH{1'b0}};
        else if (clear_acc)
            acc_reg <= {ACC_WIDTH{1'b0}};
        else if (en)
            acc_reg <= sum_next;

    end

    assign acc_out = acc_reg;

endmodule
