module dma_csr #(
    parameter int ADDR_WIDTH = 32,
    parameter int DATA_WIDTH = 32
) (
    input  logic        pclk,
    input  logic        presetn,

    input  logic                     psel,
    input  logic                     penable,
    input  logic                     pwrite,
    input  logic [11:0]              paddr,
    input  logic [31:0]              pwdata,
    output logic [31:0]              prdata,
    output logic                     pready,

    output logic                     eng_start,
    output logic [ADDR_WIDTH-1:0]    eng_src_addr,
    output logic [ADDR_WIDTH-1:0]    eng_dst_addr,
    output logic [15:0]              eng_xfer_len,
    input  logic                     eng_busy,
    input  logic                     eng_done,
    input  logic                     eng_err,

    output logic                     dma_int
);

    localparam logic [11:0] OFF_SRC    = 12'h00;
    localparam logic [11:0] OFF_DST    = 12'h04;
    localparam logic [11:0] OFF_LEN    = 12'h08;
    localparam logic [11:0] OFF_CTRL   = 12'h0C;
    localparam logic [11:0] OFF_STATUS = 12'h10;
    localparam logic [11:0] OFF_IER    = 12'h14;

    logic [ADDR_WIDTH-1:0] src_reg, dst_reg;
    logic [15:0]           len_reg;
    logic                  start_pulse;
    logic                  done_sticky, err_sticky;
    logic                  int_en;
    logic                  busy_all, wr_start;

    assign pready = 1'b1;

    wire apb_write = psel && penable && pwrite;
    wire apb_read  = psel && penable && !pwrite;

    assign busy_all = eng_busy | start_pulse;
    assign wr_start = apb_write && (paddr == OFF_CTRL) && pwdata[0] && !busy_all && (len_reg != 16'd0);

    always_ff @(posedge pclk or negedge presetn) begin
        if (!presetn) begin
            src_reg <= {ADDR_WIDTH{1'b0}};
            dst_reg <= {ADDR_WIDTH{1'b0}};
            len_reg <= 16'd0;
        end else if (apb_write && !busy_all) begin
            case (paddr)
                OFF_SRC: src_reg <= pwdata[ADDR_WIDTH-1:0];
                OFF_DST: dst_reg <= pwdata[ADDR_WIDTH-1:0];
                OFF_LEN: len_reg <= pwdata[15:0];
                default: ;
            endcase
        end
    end

    always_ff @(posedge pclk or negedge presetn) begin
        if (!presetn) start_pulse <= 1'b0;
        else          start_pulse <= wr_start;
    end

    always_ff @(posedge pclk or negedge presetn) begin
        if (!presetn)
            int_en <= 1'b0;
        else if (apb_write && paddr == OFF_IER)
            int_en <= pwdata[0];
    end

    always_ff @(posedge pclk or negedge presetn) begin
        if (!presetn) begin
            done_sticky <= 1'b0;
            err_sticky  <= 1'b0;
        end else begin
            if (eng_done)                                              done_sticky <= 1'b1;
            else if (wr_start)                                         done_sticky <= 1'b0;
            else if (apb_write && paddr == OFF_STATUS && pwdata[1])    done_sticky <= 1'b0;

            if (eng_err)                                               err_sticky  <= 1'b1;
            else if (wr_start)                                         err_sticky  <= 1'b0;
            else if (apb_write && paddr == OFF_STATUS && pwdata[2])    err_sticky  <= 1'b0;
        end
    end

    always_comb begin
        prdata = 32'h0;
        if (apb_read) begin
            case (paddr)
                OFF_SRC:    prdata = {{(32-ADDR_WIDTH){1'b0}}, src_reg};
                OFF_DST:    prdata = {{(32-ADDR_WIDTH){1'b0}}, dst_reg};
                OFF_LEN:    prdata = {16'h0, len_reg};
                OFF_STATUS: prdata = {29'h0, err_sticky, done_sticky, busy_all};
                OFF_IER:    prdata = {31'h0, int_en};
                default:    prdata = 32'h0;
            endcase
        end
    end

    assign eng_start    = start_pulse;
    assign eng_src_addr = src_reg;
    assign eng_dst_addr = dst_reg;
    assign eng_xfer_len = len_reg;

    assign dma_int = done_sticky && int_en;

endmodule
