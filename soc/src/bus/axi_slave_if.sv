module axi_slave_if (
    input  logic        clk,
    input  logic        rst_n,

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
    input  logic        s_axi_rready,

    output logic        o_wr_en,
    output logic [31:0] o_wr_addr,
    output logic [31:0] o_wr_data,
    output logic [3:0]  o_wr_strb,
    input  logic        i_wr_err,
    output logic        o_rd_active,
    output logic [31:0] o_rd_addr,
    output logic [31:0] o_rd_beat_addr,
    input  logic [31:0] i_rd_data,
    input  logic        i_rd_err
);
    localparam [1:0] RESP_OKAY = 2'b00, RESP_SLVERR = 2'b10;

    typedef enum logic [1:0] {W_IDLE, W_DATA, W_RESP} wstate_t;
    wstate_t     wstate;
    logic [31:0] waddr;
    logic        wfixed, werr;

    assign s_axi_awready = (wstate == W_IDLE);
    assign s_axi_wready  = (wstate == W_DATA);
    assign s_axi_bvalid  = (wstate == W_RESP);
    assign s_axi_bresp   = werr ? RESP_SLVERR : RESP_OKAY;

    assign o_wr_en   = (wstate == W_DATA) && s_axi_wvalid;
    assign o_wr_addr = waddr;
    assign o_wr_data = s_axi_wdata;
    assign o_wr_strb = s_axi_wstrb;

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            wstate <= W_IDLE;
            waddr  <= 32'h0;
            wfixed <= 1'b0;
            werr   <= 1'b0;
        end else begin
            case (wstate)
                W_IDLE: if (s_axi_awvalid) begin
                    waddr  <= s_axi_awaddr;
                    wfixed <= (s_axi_awburst == 2'b00);
                    werr   <= 1'b0;
                    wstate <= W_DATA;
                end
                W_DATA: if (s_axi_wvalid) begin
                    if (!wfixed) waddr <= waddr + 32'd4;
                    if (i_wr_err) werr <= 1'b1;
                    if (s_axi_wlast) wstate <= W_RESP;
                end
                W_RESP: if (s_axi_bready) wstate <= W_IDLE;
                default: wstate <= W_IDLE;
            endcase
        end
    end

    typedef enum logic {R_IDLE, R_DATA} rstate_t;
    rstate_t     rstate;
    logic [31:0] raddr;
    logic [7:0]  rbeats;
    logic        rfixed;

    assign s_axi_arready  = (rstate == R_IDLE);
    assign s_axi_rvalid   = (rstate == R_DATA);
    assign s_axi_rdata    = i_rd_data;
    assign s_axi_rresp    = i_rd_err ? RESP_SLVERR : RESP_OKAY;
    assign s_axi_rlast    = (rstate == R_DATA) && (rbeats == 8'd1);

    assign o_rd_active    = (rstate == R_DATA) || (s_axi_arvalid && rstate == R_IDLE);
    assign o_rd_beat_addr = raddr;
    always_comb begin
        if (rstate == R_IDLE)                  o_rd_addr = s_axi_araddr;
        else if (s_axi_rready && !rfixed)      o_rd_addr = raddr + 32'd4;
        else                                   o_rd_addr = raddr;
    end

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            rstate <= R_IDLE;
            raddr  <= 32'h0;
            rbeats <= 8'd0;
            rfixed <= 1'b0;
        end else begin
            case (rstate)
                R_IDLE: if (s_axi_arvalid) begin
                    raddr  <= s_axi_araddr;
                    rbeats <= s_axi_arlen + 8'd1;
                    rfixed <= (s_axi_arburst == 2'b00);
                    rstate <= R_DATA;
                end
                R_DATA: if (s_axi_rready) begin
                    if (!rfixed) raddr <= raddr + 32'd4;
                    rbeats <= rbeats - 8'd1;
                    if (rbeats == 8'd1) rstate <= R_IDLE;
                end
                default: rstate <= R_IDLE;
            endcase
        end
    end
endmodule
