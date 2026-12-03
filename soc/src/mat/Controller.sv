module Controller #(
    parameter int DATA_WIDTH = 8,
    parameter int ARRAY_SIZE = 8,
    parameter int ACC_WIDTH  = 32,
    parameter int MAX_K      = 256
) (
    input  logic clk,
    input  logic rst_n,

    input  logic                           start,
    input  logic [$clog2(MAX_K+1)-1:0]     k_len,
    output logic                           done,

    input  logic [DATA_WIDTH-1:0] a_mem [0:ARRAY_SIZE-1][0:MAX_K-1],
    input  logic [DATA_WIDTH-1:0] b_mem [0:MAX_K-1][0:ARRAY_SIZE-1],

    output logic                       arr_clear_acc,
    output logic                       arr_en,
    output logic [DATA_WIDTH-1:0]      a_row_in [0:ARRAY_SIZE-1],
    output logic [DATA_WIDTH-1:0]      b_col_in [0:ARRAY_SIZE-1]
);

    typedef enum logic [1:0] {
        IDLE,
        CLEAR_ACC,
        COMPUTE,
        DRAIN
    } state_t;

    state_t state, next_state;

    logic [$clog2(MAX_K+1)-1:0] k_cnt;

    localparam int DRAIN_CYC = 2 * (ARRAY_SIZE - 1) + 1;
    logic [$clog2(DRAIN_CYC+1)-1:0] drain_cnt;

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) state <= IDLE;
        else        state <= next_state;
    end

    always_comb begin
        next_state = state;
        case (state)
            IDLE:       if (start)                     next_state = CLEAR_ACC;
            CLEAR_ACC:                                  next_state = COMPUTE;
            COMPUTE:    if (k_cnt == k_len - 1)         next_state = DRAIN;
            DRAIN:      if (drain_cnt == DRAIN_CYC - 1) next_state = IDLE;
            default:                                    next_state = IDLE;
        endcase
    end

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n)                  k_cnt <= {($clog2(MAX_K+1)){1'b0}};
        else if (state == CLEAR_ACC) k_cnt <= {($clog2(MAX_K+1)){1'b0}};
        else if (state == COMPUTE)   k_cnt <= k_cnt + 1'b1;
    end

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n)              drain_cnt <= {($clog2(DRAIN_CYC+1)){1'b0}};
        else if (state != DRAIN) drain_cnt <= {($clog2(DRAIN_CYC+1)){1'b0}};
        else                     drain_cnt <= drain_cnt + 1'b1;
    end

    logic done_reg;
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) done_reg <= 1'b0;
        else        done_reg <= (state == DRAIN) && (drain_cnt == DRAIN_CYC - 1);
    end
    assign done = done_reg;

    assign arr_clear_acc = (state == CLEAR_ACC);

    assign arr_en = (state == COMPUTE) || (state == DRAIN);

    genvar r, c;
    generate
        for (r = 0; r < ARRAY_SIZE; r++) begin : gen_a_feed
            assign a_row_in[r] = (state == COMPUTE) ? a_mem[r][k_cnt] : {DATA_WIDTH{1'b0}};
        end
        for (c = 0; c < ARRAY_SIZE; c++) begin : gen_b_feed
            assign b_col_in[c] = (state == COMPUTE) ? b_mem[k_cnt][c] : {DATA_WIDTH{1'b0}};
        end
    endgenerate

endmodule
