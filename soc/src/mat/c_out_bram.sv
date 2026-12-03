module c_out_bram #(
    parameter int ARRAY_SIZE = 8,
    parameter int ACC_WIDTH  = 32
) (
    input  logic clk,
    input  logic rst_n,

    input  logic [ACC_WIDTH-1:0] c_in [0:ARRAY_SIZE-1][0:ARRAY_SIZE-1],
    input  logic                 copy_start,
    output logic                 copy_done,
    output logic                 copying,

    input  logic [$clog2(ARRAY_SIZE*ARRAY_SIZE)-1:0] rd_addr,
    output logic [ACC_WIDTH-1:0]                     rd_data,

    input  logic [31:0] s_axi_awaddr,
    input  logic [7:0]  s_axi_awlen,
    input  logic [2:0]  s_axi_awsize,
    input  logic [1:0]  s_axi_awburst,
    input  logic        s_axi_awvalid,
    output logic        s_axi_awready,
    input  logic [31:0] s_axi_wdata,
    input  logic [3:0]  s_axi_wstrb,
    input  logic        s_axi_wlast,
    input  logic        s_axi_wvalid,
    output logic        s_axi_wready,
    output logic [1:0]  s_axi_bresp,
    output logic        s_axi_bvalid,
    input  logic        s_axi_bready,

    input  logic [31:0] s_axi_araddr,
    input  logic [7:0]  s_axi_arlen,
    input  logic [2:0]  s_axi_arsize,
    input  logic [1:0]  s_axi_arburst,
    input  logic        s_axi_arvalid,
    output logic        s_axi_arready,
    output logic [31:0] s_axi_rdata,
    output logic [1:0]  s_axi_rresp,
    output logic        s_axi_rlast,
    output logic        s_axi_rvalid,
    input  logic        s_axi_rready
);

    localparam int DEPTH = ARRAY_SIZE * ARRAY_SIZE;

    logic [ACC_WIDTH-1:0] bram [0:DEPTH-1];

    typedef enum logic [1:0] {B_IDLE, B_COPY, B_DONE} bstate_t;
    bstate_t state;
    logic [$clog2(DEPTH+1)-1:0] idx;

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= B_IDLE;
            idx   <= {($clog2(DEPTH+1)){1'b0}};
        end else begin
            case (state)
                B_IDLE: begin
                    idx <= {($clog2(DEPTH+1)){1'b0}};
                    if (copy_start) state <= B_COPY;
                end
                B_COPY: begin
                    bram[idx] <= c_in[idx / ARRAY_SIZE][idx % ARRAY_SIZE];
                    if (idx == DEPTH-1) state <= B_DONE;
                    else                idx   <= idx + 1'b1;
                end
                B_DONE: begin
                    state <= B_IDLE;
                end
                default: state <= B_IDLE;
            endcase
        end
    end

    assign copying   = (state == B_COPY);
    assign copy_done = (state == B_DONE);
    assign rd_data    = bram[rd_addr];

    typedef enum logic [1:0] {W_IDLE, W_DATA, W_RESP} wstate_t;
    wstate_t wstate;
    logic [7:0] wbeats_left;

    assign s_axi_awready = (wstate == W_IDLE);
    assign s_axi_wready   = (wstate == W_DATA);
    assign s_axi_bvalid   = (wstate == W_RESP);
    assign s_axi_bresp    = 2'b10;

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) wstate <= W_IDLE;
        else case (wstate)
            W_IDLE: if (s_axi_awvalid) begin wbeats_left <= s_axi_awlen + 8'd1; wstate <= W_DATA; end
            W_DATA: if (s_axi_wvalid) begin
                wbeats_left <= wbeats_left - 8'd1;
                if (s_axi_wlast) wstate <= W_RESP;
            end
            W_RESP: if (s_axi_bready) wstate <= W_IDLE;
            default: wstate <= W_IDLE;
        endcase
    end

    typedef enum logic [1:0] {R_IDLE, R_DATA} rstate_t;
    rstate_t rstate;
    logic [31:0] raddr_latched;
    logic [7:0]  rbeats_left;
    logic [$clog2(DEPTH)-1:0] r_word_idx;

    assign r_word_idx = raddr_latched[7:2];
    assign s_axi_arready = (rstate == R_IDLE);
    assign s_axi_rvalid  = (rstate == R_DATA);
    assign s_axi_rresp   = 2'b00;
    assign s_axi_rlast   = (rstate == R_DATA) && (rbeats_left == 8'd1);
    assign s_axi_rdata   = bram[r_word_idx];

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            rstate <= R_IDLE;
        end else case (rstate)
            R_IDLE: if (s_axi_arvalid) begin
                raddr_latched <= s_axi_araddr;
                rbeats_left   <= s_axi_arlen + 8'd1;
                rstate        <= R_DATA;
            end
            R_DATA: if (s_axi_rready) begin
                raddr_latched <= raddr_latched + 32'd4;
                rbeats_left   <= rbeats_left - 8'd1;
                if (rbeats_left == 8'd1) rstate <= R_IDLE;
            end
            default: rstate <= R_IDLE;
        endcase
    end

endmodule
