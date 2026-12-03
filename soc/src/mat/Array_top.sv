module Array_top #(
    parameter int DATA_WIDTH = 8,
    parameter int ACC_WIDTH  = 32,
    parameter int ARRAY_SIZE = 8
) (
    input  logic clk,
    input  logic rst_n,
    input  logic clear_acc,
    input  logic en,

    input  logic [DATA_WIDTH-1:0] a_row_in [0:ARRAY_SIZE-1],
    input  logic [DATA_WIDTH-1:0] b_col_in [0:ARRAY_SIZE-1],

    output logic [ACC_WIDTH-1:0]  c_out [0:ARRAY_SIZE-1][0:ARRAY_SIZE-1]
);

    logic [DATA_WIDTH-1:0] a_wire [0:ARRAY_SIZE-1][0:ARRAY_SIZE];
    logic [DATA_WIDTH-1:0] b_wire [0:ARRAY_SIZE][0:ARRAY_SIZE-1];

    genvar i, j, k;

    logic [DATA_WIDTH-1:0] a_skew [0:ARRAY_SIZE-1][0:ARRAY_SIZE-1];

    generate
        for (i = 0; i < ARRAY_SIZE; i++) begin : gen_a_skew
            always_ff @(posedge clk or negedge rst_n) begin
                if (!rst_n) begin
                    a_skew[i][0] <= {DATA_WIDTH{1'b0}};
                end else begin
                    a_skew[i][0] <= a_row_in[i];
                end
            end
            if (i > 1) begin : gen_a_skew_chain
                for (k = 1; k < i; k++) begin : gen_a_skew_stage
                    always_ff @(posedge clk or negedge rst_n) begin
                        if (!rst_n) a_skew[i][k] <= {DATA_WIDTH{1'b0}};
                        else        a_skew[i][k] <= a_skew[i][k-1];
                    end
                end
            end

            if (i == 0)
                assign a_wire[0][0] = a_row_in[0];
            else
                assign a_wire[i][0] = a_skew[i][i-1];
        end
    endgenerate

    logic [DATA_WIDTH-1:0] b_skew [0:ARRAY_SIZE-1][0:ARRAY_SIZE-1];

    generate
        for (j = 0; j < ARRAY_SIZE; j++) begin : gen_b_skew
            always_ff @(posedge clk or negedge rst_n) begin
                if (!rst_n) begin
                    b_skew[j][0] <= {DATA_WIDTH{1'b0}};
                end else begin
                    b_skew[j][0] <= b_col_in[j];
                end
            end
            if (j > 1) begin : gen_b_skew_chain
                for (k = 1; k < j; k++) begin : gen_b_skew_stage
                    always_ff @(posedge clk or negedge rst_n) begin
                        if (!rst_n) b_skew[j][k] <= {DATA_WIDTH{1'b0}};
                        else        b_skew[j][k] <= b_skew[j][k-1];
                    end
                end
            end

            if (j == 0)
                assign b_wire[0][0] = b_col_in[0];
            else
                assign b_wire[0][j] = b_skew[j][j-1];
        end
    endgenerate

    generate
        for (i = 0; i < ARRAY_SIZE; i++) begin : gen_row
            for (j = 0; j < ARRAY_SIZE; j++) begin : gen_col
                PE #(
                    .DATA_WIDTH (DATA_WIDTH),
                    .ACC_WIDTH  (ACC_WIDTH)
                ) u_pe (
                    .clk       (clk),
                    .rst_n     (rst_n),
                    .clear_acc (clear_acc),
                    .en        (en),
                    .a_in      (a_wire[i][j]),
                    .b_in      (b_wire[i][j]),
                    .a_out     (a_wire[i][j+1]),
                    .b_out     (b_wire[i+1][j]),
                    .acc_out   (c_out[i][j])
                );
            end
        end
    endgenerate

endmodule
