module dma_engine #(
    parameter int ADDR_WIDTH     = 32,
    parameter int DATA_WIDTH     = 32,
    parameter int MAX_BURST_LEN  = 16
) (
    input  logic clk,
    input  logic rst_n,

    input  logic                     start,
    input  logic [ADDR_WIDTH-1:0]    src_addr,
    input  logic [ADDR_WIDTH-1:0]    dst_addr,
    input  logic [15:0]              xfer_len,
    output logic                     busy,
    output logic                     done,
    output logic                     err,

    output logic [ADDR_WIDTH-1:0]    m_axi_awaddr,
    output logic [7:0]               m_axi_awlen,
    output logic [2:0]               m_axi_awsize,
    output logic [1:0]               m_axi_awburst,
    output logic                     m_axi_awvalid,
    input  logic                     m_axi_awready,

    output logic [DATA_WIDTH-1:0]    m_axi_wdata,
    output logic [(DATA_WIDTH/8)-1:0] m_axi_wstrb,
    output logic                     m_axi_wlast,
    output logic                     m_axi_wvalid,
    input  logic                     m_axi_wready,

    input  logic [1:0]               m_axi_bresp,
    input  logic                     m_axi_bvalid,
    output logic                     m_axi_bready,

    output logic [ADDR_WIDTH-1:0]    m_axi_araddr,
    output logic [7:0]               m_axi_arlen,
    output logic [2:0]               m_axi_arsize,
    output logic [1:0]               m_axi_arburst,
    output logic                     m_axi_arvalid,
    input  logic                     m_axi_arready,

    input  logic [DATA_WIDTH-1:0]    m_axi_rdata,
    input  logic [1:0]               m_axi_rresp,
    input  logic                     m_axi_rlast,
    input  logic                     m_axi_rvalid,
    output logic                     m_axi_rready
);

    localparam int BYTES_PER_BEAT = DATA_WIDTH / 8;

    localparam logic [2:0] AXI_SIZE = $clog2(BYTES_PER_BEAT);

    typedef enum logic [2:0] {
        S_IDLE,
        S_AR,
        S_RDATA,
        S_AW,
        S_WDATA,
        S_BRESP,
        S_DONE
    } state_t;

    state_t state, next_state;

    logic [DATA_WIDTH-1:0] buf_mem [0:MAX_BURST_LEN-1];

    logic [ADDR_WIDTH-1:0] cur_src, cur_dst;
    logic [15:0]           words_left;
    logic [7:0]            this_burst_len;
    logic [7:0]            beat_cnt;

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) state <= S_IDLE;
        else        state <= next_state;
    end

    always_comb begin
        next_state = state;
        case (state)
            S_IDLE:   if (start)                      next_state = S_AR;
            S_AR:     if (m_axi_arvalid && m_axi_arready) next_state = S_RDATA;
            S_RDATA:  if (m_axi_rvalid && m_axi_rready && m_axi_rlast) next_state = S_AW;
            S_AW:     if (m_axi_awvalid && m_axi_awready) next_state = S_WDATA;
            S_WDATA:  if (m_axi_wvalid && m_axi_wready && m_axi_wlast) next_state = S_BRESP;
            S_BRESP:  if (m_axi_bvalid && m_axi_bready) begin
                          if (words_left == this_burst_len) next_state = S_DONE;
                          else                              next_state = S_AR;
                      end
            S_DONE:                                    next_state = S_IDLE;
            default:                                   next_state = S_IDLE;
        endcase
    end

    logic [15:0] remaining_after_burst;
    assign remaining_after_burst = words_left - this_burst_len;

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            cur_src        <= {ADDR_WIDTH{1'b0}};
            cur_dst        <= {ADDR_WIDTH{1'b0}};
            words_left     <= 16'd0;
            this_burst_len <= 8'd0;
        end else if (state == S_IDLE && start) begin
            cur_src        <= src_addr;
            cur_dst        <= dst_addr;
            words_left     <= xfer_len;
            this_burst_len <= (xfer_len > MAX_BURST_LEN) ? MAX_BURST_LEN[7:0] : xfer_len[7:0];
        end else if (state == S_BRESP && m_axi_bvalid && m_axi_bready && words_left != this_burst_len) begin

            cur_src        <= cur_src + (this_burst_len * BYTES_PER_BEAT);
            cur_dst        <= cur_dst + (this_burst_len * BYTES_PER_BEAT);
            words_left     <= remaining_after_burst;
            this_burst_len <= (remaining_after_burst > MAX_BURST_LEN)
                                 ? MAX_BURST_LEN[7:0] : remaining_after_burst[7:0];
        end
    end

    assign m_axi_araddr  = cur_src;
    assign m_axi_arlen   = this_burst_len - 8'd1;
    assign m_axi_arsize  = AXI_SIZE;
    assign m_axi_arburst = 2'b01;
    assign m_axi_arvalid = (state == S_AR);

    assign m_axi_rready = (state == S_RDATA);

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            beat_cnt <= 8'd0;
        end else if (state == S_AR) begin
            beat_cnt <= 8'd0;
        end else if (state == S_RDATA && m_axi_rvalid && m_axi_rready) begin
            buf_mem[beat_cnt] <= m_axi_rdata;
            beat_cnt <= beat_cnt + 8'd1;
        end else if (state == S_AW) begin
            beat_cnt <= 8'd0;
        end else if (state == S_WDATA && m_axi_wvalid && m_axi_wready) begin
            beat_cnt <= beat_cnt + 8'd1;
        end
    end

    assign m_axi_awaddr  = cur_dst;
    assign m_axi_awlen   = this_burst_len - 8'd1;
    assign m_axi_awsize  = AXI_SIZE;
    assign m_axi_awburst = 2'b01;
    assign m_axi_awvalid = (state == S_AW);

    assign m_axi_wdata  = buf_mem[beat_cnt];
    assign m_axi_wstrb  = {(DATA_WIDTH/8){1'b1}};
    assign m_axi_wlast  = (beat_cnt == this_burst_len - 8'd1);
    assign m_axi_wvalid = (state == S_WDATA);

    assign m_axi_bready = (state == S_BRESP);

    assign busy = (state != S_IDLE);
    assign done = (state == S_DONE);

    assign err  = (state == S_RDATA && m_axi_rvalid && m_axi_rready && m_axi_rresp != 2'b00) ||
                  (state == S_BRESP && m_axi_bvalid && m_axi_bready && m_axi_bresp != 2'b00);

endmodule
