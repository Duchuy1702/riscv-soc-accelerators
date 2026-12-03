module accel_output_top #(
    parameter int DATA_WIDTH = 8,
    parameter int ARRAY_SIZE = 8,
    parameter int ACC_WIDTH  = 32
) (
    input  logic clk,
    input  logic rst_n,

    input  logic                       start,
    output logic                       busy,
    output logic                       new_result,

    input  logic [DATA_WIDTH-1:0] a_mem [0:ARRAY_SIZE-1][0:ARRAY_SIZE-1],
    input  logic [DATA_WIDTH-1:0] b_mem [0:ARRAY_SIZE-1][0:ARRAY_SIZE-1],

    input  logic [$clog2(ARRAY_SIZE*ARRAY_SIZE)-1:0] rd_addr,
    output logic [ACC_WIDTH-1:0]                     rd_data,

    input  logic [31:0] s_axi_awaddr, input  logic [7:0] s_axi_awlen, input  logic [2:0] s_axi_awsize, input  logic [1:0] s_axi_awburst,
    input  logic s_axi_awvalid, output logic s_axi_awready,
    input  logic [31:0] s_axi_wdata, input  logic [3:0] s_axi_wstrb, input  logic s_axi_wlast,
    input  logic s_axi_wvalid, output logic s_axi_wready,
    output logic [1:0] s_axi_bresp, output logic s_axi_bvalid, input  logic s_axi_bready,
    input  logic [31:0] s_axi_araddr, input  logic [7:0] s_axi_arlen, input  logic [2:0] s_axi_arsize, input  logic [1:0] s_axi_arburst,
    input  logic s_axi_arvalid, output logic s_axi_arready,
    output logic [31:0] s_axi_rdata, output logic [1:0] s_axi_rresp, output logic s_axi_rlast,
    output logic s_axi_rvalid, input  logic s_axi_rready
);

    localparam int FIXED_K = ARRAY_SIZE;

    logic da2_start;
    logic da2_done;
    logic [ACC_WIDTH-1:0] c_out_internal [0:ARRAY_SIZE-1][0:ARRAY_SIZE-1];

    logic copying, copy_done;
    logic pend_start;
    logic state_busy_da2;

    da2_top #(
        .DATA_WIDTH (DATA_WIDTH),
        .ARRAY_SIZE (ARRAY_SIZE),
        .ACC_WIDTH  (ACC_WIDTH),
        .MAX_K      (FIXED_K)
    ) u_da2 (
        .clk    (clk),
        .rst_n  (rst_n),
        .start  (da2_start),
        .k_len  (FIXED_K[$clog2(FIXED_K+1)-1:0]),
        .done   (da2_done),
        .a_mem  (a_mem),
        .b_mem  (b_mem),
        .c_out  (c_out_internal)
    );

    c_out_bram #(
        .ARRAY_SIZE (ARRAY_SIZE),
        .ACC_WIDTH  (ACC_WIDTH)
    ) u_cbram (
        .clk        (clk),
        .rst_n      (rst_n),
        .c_in       (c_out_internal),
        .copy_start (da2_done),
        .copy_done  (copy_done),
        .copying    (copying),
        .rd_addr    (rd_addr),
        .rd_data    (rd_data),

        .s_axi_awaddr(s_axi_awaddr), .s_axi_awlen(s_axi_awlen), .s_axi_awsize(s_axi_awsize), .s_axi_awburst(s_axi_awburst),
        .s_axi_awvalid(s_axi_awvalid), .s_axi_awready(s_axi_awready),
        .s_axi_wdata(s_axi_wdata), .s_axi_wstrb(s_axi_wstrb), .s_axi_wlast(s_axi_wlast),
        .s_axi_wvalid(s_axi_wvalid), .s_axi_wready(s_axi_wready),
        .s_axi_bresp(s_axi_bresp), .s_axi_bvalid(s_axi_bvalid), .s_axi_bready(s_axi_bready),
        .s_axi_araddr(s_axi_araddr), .s_axi_arlen(s_axi_arlen), .s_axi_arsize(s_axi_arsize), .s_axi_arburst(s_axi_arburst),
        .s_axi_arvalid(s_axi_arvalid), .s_axi_arready(s_axi_arready),
        .s_axi_rdata(s_axi_rdata), .s_axi_rresp(s_axi_rresp), .s_axi_rlast(s_axi_rlast),
        .s_axi_rvalid(s_axi_rvalid), .s_axi_rready(s_axi_rready)
    );

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            pend_start <= 1'b0;
        else if (start && copying)
            pend_start <= 1'b1;
        else if (copy_done && pend_start)
            pend_start <= 1'b0;
    end

    assign da2_start  = (start && !copying) || (copy_done && pend_start);
    assign busy        = copying || state_busy_da2;
    assign new_result   = copy_done;

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n)              state_busy_da2 <= 1'b0;
        else if (da2_start)      state_busy_da2 <= 1'b1;
        else if (da2_done)       state_busy_da2 <= 1'b0;
    end

endmodule
