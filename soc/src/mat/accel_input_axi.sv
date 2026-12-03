module accel_input_axi #(
    parameter int ADDR_WIDTH = 32,
    parameter int DATA_WIDTH = 32
) (
    input  logic clk,
    input  logic rst_n,

    input  logic [ADDR_WIDTH-1:0] s_axi_awaddr,
    input  logic [7:0]            s_axi_awlen,
    input  logic [2:0]            s_axi_awsize,
    input  logic [1:0]            s_axi_awburst,
    input  logic                  s_axi_awvalid,
    output logic                  s_axi_awready,
    input  logic [DATA_WIDTH-1:0] s_axi_wdata,
    input  logic [(DATA_WIDTH/8)-1:0] s_axi_wstrb,
    input  logic                  s_axi_wlast,
    input  logic                  s_axi_wvalid,
    output logic                  s_axi_wready,
    output logic [1:0]            s_axi_bresp,
    output logic                  s_axi_bvalid,
    input  logic                  s_axi_bready,
    input  logic [ADDR_WIDTH-1:0] s_axi_araddr,
    input  logic [7:0]            s_axi_arlen,
    input  logic [2:0]            s_axi_arsize,
    input  logic [1:0]            s_axi_arburst,
    input  logic                  s_axi_arvalid,
    output logic                  s_axi_arready,
    output logic [DATA_WIDTH-1:0] s_axi_rdata,
    output logic [1:0]            s_axi_rresp,
    output logic                  s_axi_rlast,
    output logic                  s_axi_rvalid,
    input  logic                  s_axi_rready,

    output logic [7:0] a_mem_out [0:7][0:7],
    output logic [7:0] b_mem_out [0:7][0:7]
);

    logic [7:0] a_store [0:7][0:7];
    logic [7:0] b_store [0:7][0:7];
    assign a_mem_out = a_store;
    assign b_mem_out = b_store;

    typedef enum logic [1:0] {W_IDLE, W_DATA, W_RESP} wstate_t;
    wstate_t wstate;
    logic [ADDR_WIDTH-1:0] waddr_latched;
    logic [7:0] wbeats_left;

    logic        w_is_b;
    logic [2:0]  w_row;
    logic        w_grp;

    assign w_is_b = waddr_latched[13];
    assign w_row  = waddr_latched[5:3];
    assign w_grp  = waddr_latched[2];

    assign s_axi_awready = (wstate == W_IDLE);
    assign s_axi_wready   = (wstate == W_DATA);
    assign s_axi_bvalid   = (wstate == W_RESP);
    assign s_axi_bresp    = 2'b00;

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            wstate <= W_IDLE;
        end else begin
            case (wstate)
                W_IDLE: if (s_axi_awvalid) begin
                    waddr_latched <= s_axi_awaddr;
                    wbeats_left   <= s_axi_awlen + 8'd1;
                    wstate        <= W_DATA;
                end
                W_DATA: if (s_axi_wvalid) begin

                    if (w_is_b) begin
                        b_store[w_row][{w_grp,2'b00}] <= s_axi_wdata[7:0];
                        b_store[w_row][{w_grp,2'b01}] <= s_axi_wdata[15:8];
                        b_store[w_row][{w_grp,2'b10}] <= s_axi_wdata[23:16];
                        b_store[w_row][{w_grp,2'b11}] <= s_axi_wdata[31:24];
                    end else begin
                        a_store[w_row][{w_grp,2'b00}] <= s_axi_wdata[7:0];
                        a_store[w_row][{w_grp,2'b01}] <= s_axi_wdata[15:8];
                        a_store[w_row][{w_grp,2'b10}] <= s_axi_wdata[23:16];
                        a_store[w_row][{w_grp,2'b11}] <= s_axi_wdata[31:24];
                    end
                    waddr_latched <= waddr_latched + (DATA_WIDTH/8);
                    wbeats_left   <= wbeats_left - 8'd1;
                    if (s_axi_wlast) wstate <= W_RESP;
                end
                W_RESP: if (s_axi_bready) wstate <= W_IDLE;
                default: wstate <= W_IDLE;
            endcase
        end
    end

    typedef enum logic [1:0] {R_IDLE, R_DATA} rstate_t;
    rstate_t rstate;
    logic [ADDR_WIDTH-1:0] raddr_latched;
    logic [7:0] rbeats_left;

    logic       r_is_b; logic [2:0] r_row; logic r_grp;
    assign r_is_b = raddr_latched[13];
    assign r_row  = raddr_latched[5:3];
    assign r_grp  = raddr_latched[2];

    assign s_axi_arready = (rstate == R_IDLE);
    assign s_axi_rvalid  = (rstate == R_DATA);
    assign s_axi_rresp   = 2'b00;
    assign s_axi_rlast   = (rstate == R_DATA) && (rbeats_left == 8'd1);
    assign s_axi_rdata   = r_is_b
        ? {b_store[r_row][{r_grp,2'b11}], b_store[r_row][{r_grp,2'b10}], b_store[r_row][{r_grp,2'b01}], b_store[r_row][{r_grp,2'b00}]}
        : {a_store[r_row][{r_grp,2'b11}], a_store[r_row][{r_grp,2'b10}], a_store[r_row][{r_grp,2'b01}], a_store[r_row][{r_grp,2'b00}]};

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            rstate <= R_IDLE;
        end else begin
            case (rstate)
                R_IDLE: if (s_axi_arvalid) begin
                    raddr_latched <= s_axi_araddr;
                    rbeats_left   <= s_axi_arlen + 8'd1;
                    rstate        <= R_DATA;
                end
                R_DATA: if (s_axi_rready) begin
                    raddr_latched <= raddr_latched + (DATA_WIDTH/8);
                    rbeats_left   <= rbeats_left - 8'd1;
                    if (rbeats_left == 8'd1) rstate <= R_IDLE;
                end
                default: rstate <= R_IDLE;
            endcase
        end
    end

endmodule
