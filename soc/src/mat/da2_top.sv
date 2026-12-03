module da2_top #(
    parameter int DATA_WIDTH = 8,
    parameter int ARRAY_SIZE = 8,
    parameter int ACC_WIDTH  = 32,
    parameter int MAX_K      = 256
) (
    input  logic clk,
    input  logic rst_n,

    input  logic                       start,
    input  logic [$clog2(MAX_K+1)-1:0] k_len,
    output logic                       done,

    input  logic [DATA_WIDTH-1:0] a_mem [0:ARRAY_SIZE-1][0:MAX_K-1],
    input  logic [DATA_WIDTH-1:0] b_mem [0:MAX_K-1][0:ARRAY_SIZE-1],

    output logic [ACC_WIDTH-1:0] c_out [0:ARRAY_SIZE-1][0:ARRAY_SIZE-1]
);

    logic arr_clear_acc, arr_en;
    logic [DATA_WIDTH-1:0] a_row_in [0:ARRAY_SIZE-1];
    logic [DATA_WIDTH-1:0] b_col_in [0:ARRAY_SIZE-1];

    Controller #(
        .DATA_WIDTH (DATA_WIDTH),
        .ARRAY_SIZE (ARRAY_SIZE),
        .ACC_WIDTH  (ACC_WIDTH),
        .MAX_K      (MAX_K)
    ) u_ctrl (
        .clk           (clk),
        .rst_n         (rst_n),
        .start         (start),
        .k_len         (k_len),
        .done          (done),
        .a_mem         (a_mem),
        .b_mem         (b_mem),
        .arr_clear_acc (arr_clear_acc),
        .arr_en        (arr_en),
        .a_row_in      (a_row_in),
        .b_col_in      (b_col_in)
    );

    Array_top #(
        .DATA_WIDTH (DATA_WIDTH),
        .ACC_WIDTH  (ACC_WIDTH),
        .ARRAY_SIZE (ARRAY_SIZE)
    ) u_array (
        .clk       (clk),
        .rst_n     (rst_n),
        .clear_acc (arr_clear_acc),
        .en        (arr_en),
        .a_row_in  (a_row_in),
        .b_col_in  (b_col_in),
        .c_out     (c_out)
    );

endmodule
