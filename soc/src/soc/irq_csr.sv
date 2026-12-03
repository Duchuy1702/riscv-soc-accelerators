module irq_csr (
    input  logic        i_clk,
    input  logic        i_rst_n,

    input  logic [7:0]  i_addr,
    input  logic        i_we,
    input  logic [31:0] i_wdata,
    output logic [31:0] o_rdata,

    input  logic [3:0]  i_irq_src,

    output logic        o_irq,
    output logic        o_mie,
    output logic [31:0] o_mtvec,
    input  logic        i_irq_ack,
    input  logic [31:0] i_epc
);
    localparam [7:0] A_EPC = 8'h00, A_MIE = 8'h04, A_MTVEC = 8'h08, A_MIP = 8'h0C;

    logic [31:0] epc_q, mtvec_q;
    logic        mie_q;

    always_ff @(posedge i_clk or negedge i_rst_n) begin
        if (!i_rst_n) begin
            epc_q   <= 32'h0;
            mtvec_q <= 32'h0;
            mie_q   <= 1'b0;
        end else begin
            if (i_irq_ack) begin
                epc_q <= i_epc;
                mie_q <= 1'b0;
            end else begin
                if (i_we && i_addr == A_EPC) epc_q <= i_wdata;
                if (i_we && i_addr == A_MIE) mie_q <= i_wdata[0];
            end
            if (i_we && i_addr == A_MTVEC) mtvec_q <= {i_wdata[31:2], 2'b00};
        end
    end

    assign o_irq   = |i_irq_src;
    assign o_mie   = mie_q;
    assign o_mtvec = mtvec_q;

    always_comb begin
        case (i_addr)
            A_EPC  : o_rdata = epc_q;
            A_MIE  : o_rdata = {31'h0, mie_q};
            A_MTVEC: o_rdata = mtvec_q;
            A_MIP  : o_rdata = {28'h0, i_irq_src};
            default: o_rdata = 32'h0;
        endcase
    end
endmodule
