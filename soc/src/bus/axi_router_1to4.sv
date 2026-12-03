module axi_router_1to4 (
    input  logic        clk,
    input  logic        rst_n,

    input  logic [31:0] m_awaddr, input  logic [7:0] m_awlen, input  logic [2:0] m_awsize, input  logic [1:0] m_awburst,
    input  logic        m_awvalid, output logic m_awready,
    input  logic [31:0] m_wdata,  input  logic [3:0] m_wstrb, input  logic m_wlast,
    input  logic        m_wvalid, output logic m_wready,
    output logic [1:0]  m_bresp,  output logic m_bvalid, input  logic m_bready,
    input  logic [31:0] m_araddr, input  logic [7:0] m_arlen, input  logic [2:0] m_arsize, input  logic [1:0] m_arburst,
    input  logic        m_arvalid, output logic m_arready,
    output logic [31:0] m_rdata,  output logic [1:0] m_rresp, output logic m_rlast,
    output logic        m_rvalid, input  logic m_rready,

    output logic [31:0] s0_awaddr, output logic [7:0] s0_awlen, output logic [2:0] s0_awsize, output logic [1:0] s0_awburst,
    output logic        s0_awvalid, input  logic s0_awready,
    output logic [31:0] s0_wdata, output logic [3:0] s0_wstrb, output logic s0_wlast,
    output logic        s0_wvalid, input  logic s0_wready,
    input  logic [1:0]  s0_bresp, input  logic s0_bvalid, output logic s0_bready,
    output logic [31:0] s0_araddr, output logic [7:0] s0_arlen, output logic [2:0] s0_arsize, output logic [1:0] s0_arburst,
    output logic        s0_arvalid, input  logic s0_arready,
    input  logic [31:0] s0_rdata, input  logic [1:0] s0_rresp, input  logic s0_rlast,
    input  logic        s0_rvalid, output logic s0_rready,

    output logic [31:0] s1_awaddr, output logic [7:0] s1_awlen, output logic [2:0] s1_awsize, output logic [1:0] s1_awburst,
    output logic        s1_awvalid, input  logic s1_awready,
    output logic [31:0] s1_wdata, output logic [3:0] s1_wstrb, output logic s1_wlast,
    output logic        s1_wvalid, input  logic s1_wready,
    input  logic [1:0]  s1_bresp, input  logic s1_bvalid, output logic s1_bready,
    output logic [31:0] s1_araddr, output logic [7:0] s1_arlen, output logic [2:0] s1_arsize, output logic [1:0] s1_arburst,
    output logic        s1_arvalid, input  logic s1_arready,
    input  logic [31:0] s1_rdata, input  logic [1:0] s1_rresp, input  logic s1_rlast,
    input  logic        s1_rvalid, output logic s1_rready,

    output logic [31:0] s2_awaddr, output logic [7:0] s2_awlen, output logic [2:0] s2_awsize, output logic [1:0] s2_awburst,
    output logic        s2_awvalid, input  logic s2_awready,
    output logic [31:0] s2_wdata, output logic [3:0] s2_wstrb, output logic s2_wlast,
    output logic        s2_wvalid, input  logic s2_wready,
    input  logic [1:0]  s2_bresp, input  logic s2_bvalid, output logic s2_bready,
    output logic [31:0] s2_araddr, output logic [7:0] s2_arlen, output logic [2:0] s2_arsize, output logic [1:0] s2_arburst,
    output logic        s2_arvalid, input  logic s2_arready,
    input  logic [31:0] s2_rdata, input  logic [1:0] s2_rresp, input  logic s2_rlast,
    input  logic        s2_rvalid, output logic s2_rready,

    output logic [31:0] s3_awaddr, output logic [7:0] s3_awlen, output logic [2:0] s3_awsize, output logic [1:0] s3_awburst,
    output logic        s3_awvalid, input  logic s3_awready,
    output logic [31:0] s3_wdata, output logic [3:0] s3_wstrb, output logic s3_wlast,
    output logic        s3_wvalid, input  logic s3_wready,
    input  logic [1:0]  s3_bresp, input  logic s3_bvalid, output logic s3_bready,
    output logic [31:0] s3_araddr, output logic [7:0] s3_arlen, output logic [2:0] s3_arsize, output logic [1:0] s3_arburst,
    output logic        s3_arvalid, input  logic s3_arready,
    input  logic [31:0] s3_rdata, input  logic [1:0] s3_rresp, input  logic s3_rlast,
    input  logic        s3_rvalid, output logic s3_rready
);
    localparam [2:0] SEL_DMEM = 3'd0, SEL_MAT_AB = 3'd1, SEL_MAT_C = 3'd2,
                     SEL_CONV = 3'd3, SEL_ERR = 3'd4;

    function automatic [2:0] decode(input logic [31:0] a);
        if      (a[31:16] == 16'h0000)            decode = SEL_DMEM;
        else if (a[31:16] == 16'h2000 && !a[14])  decode = SEL_MAT_AB;
        else if (a[31:16] == 16'h2000 &&  a[14])  decode = SEL_MAT_C;
        else if (a[31:16] == 16'h2002)            decode = SEL_CONV;
        else                                      decode = SEL_ERR;
    endfunction

    logic       w_busy;
    logic [2:0] w_sel_q, w_sel;
    assign w_sel = w_busy ? w_sel_q : decode(m_awaddr);

    logic err_aw_ready, err_w_ready, err_bvalid, err_w_inb;
    assign err_aw_ready = 1'b1;
    assign err_w_ready  = 1'b1;

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            w_busy <= 1'b0; w_sel_q <= SEL_DMEM; err_bvalid <= 1'b0;
        end else begin
            if (!w_busy && m_awvalid && m_awready) begin
                w_busy  <= 1'b1;
                w_sel_q <= decode(m_awaddr);
            end else if (w_busy && m_bvalid && m_bready) begin
                w_busy  <= 1'b0;
            end

            if (w_busy && w_sel_q == SEL_ERR && m_wvalid && m_wlast) err_bvalid <= 1'b1;
            else if (err_bvalid && m_bready)                         err_bvalid <= 1'b0;
        end
    end

    assign s0_awvalid = m_awvalid && !w_busy && (w_sel == SEL_DMEM);
    assign s1_awvalid = m_awvalid && !w_busy && (w_sel == SEL_MAT_AB);
    assign s2_awvalid = m_awvalid && !w_busy && (w_sel == SEL_MAT_C);
    assign s3_awvalid = m_awvalid && !w_busy && (w_sel == SEL_CONV);
    always_comb begin
        if (w_busy) m_awready = 1'b0;
        else case (w_sel)
            SEL_DMEM:   m_awready = s0_awready;
            SEL_MAT_AB: m_awready = s1_awready;
            SEL_MAT_C:  m_awready = s2_awready;
            SEL_CONV:   m_awready = s3_awready;
            default:    m_awready = err_aw_ready;
        endcase
    end
    assign {s0_awaddr, s0_awlen, s0_awsize, s0_awburst} = {m_awaddr, m_awlen, m_awsize, m_awburst};
    assign {s1_awaddr, s1_awlen, s1_awsize, s1_awburst} = {m_awaddr, m_awlen, m_awsize, m_awburst};
    assign {s2_awaddr, s2_awlen, s2_awsize, s2_awburst} = {m_awaddr, m_awlen, m_awsize, m_awburst};
    assign {s3_awaddr, s3_awlen, s3_awsize, s3_awburst} = {m_awaddr, m_awlen, m_awsize, m_awburst};

    assign {s0_wdata, s0_wstrb, s0_wlast} = {m_wdata, m_wstrb, m_wlast};
    assign {s1_wdata, s1_wstrb, s1_wlast} = {m_wdata, m_wstrb, m_wlast};
    assign {s2_wdata, s2_wstrb, s2_wlast} = {m_wdata, m_wstrb, m_wlast};
    assign {s3_wdata, s3_wstrb, s3_wlast} = {m_wdata, m_wstrb, m_wlast};
    assign s0_wvalid = m_wvalid && w_busy && (w_sel_q == SEL_DMEM);
    assign s1_wvalid = m_wvalid && w_busy && (w_sel_q == SEL_MAT_AB);
    assign s2_wvalid = m_wvalid && w_busy && (w_sel_q == SEL_MAT_C);
    assign s3_wvalid = m_wvalid && w_busy && (w_sel_q == SEL_CONV);
    assign err_w_inb = w_busy && (w_sel_q == SEL_ERR) && !err_bvalid;
    always_comb begin
        if (!w_busy) m_wready = 1'b0;
        else case (w_sel_q)
            SEL_DMEM:   m_wready = s0_wready;
            SEL_MAT_AB: m_wready = s1_wready;
            SEL_MAT_C:  m_wready = s2_wready;
            SEL_CONV:   m_wready = s3_wready;
            default:    m_wready = err_w_inb & err_w_ready;
        endcase
    end

    assign s0_bready = m_bready && w_busy && (w_sel_q == SEL_DMEM);
    assign s1_bready = m_bready && w_busy && (w_sel_q == SEL_MAT_AB);
    assign s2_bready = m_bready && w_busy && (w_sel_q == SEL_MAT_C);
    assign s3_bready = m_bready && w_busy && (w_sel_q == SEL_CONV);
    always_comb begin
        m_bvalid = 1'b0; m_bresp = 2'b00;
        if (w_busy) case (w_sel_q)
            SEL_DMEM:   begin m_bvalid = s0_bvalid; m_bresp = s0_bresp; end
            SEL_MAT_AB: begin m_bvalid = s1_bvalid; m_bresp = s1_bresp; end
            SEL_MAT_C:  begin m_bvalid = s2_bvalid; m_bresp = s2_bresp; end
            SEL_CONV:   begin m_bvalid = s3_bvalid; m_bresp = s3_bresp; end
            default:    begin m_bvalid = err_bvalid; m_bresp = 2'b11; end
        endcase
    end

    logic       r_busy;
    logic [2:0] r_sel_q, r_sel;
    logic [7:0] err_rbeats;
    assign r_sel = r_busy ? r_sel_q : decode(m_araddr);

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            r_busy <= 1'b0; r_sel_q <= SEL_DMEM; err_rbeats <= 8'd0;
        end else begin
            if (!r_busy && m_arvalid && m_arready) begin
                r_busy     <= 1'b1;
                r_sel_q    <= decode(m_araddr);
                err_rbeats <= m_arlen + 8'd1;
            end else if (r_busy && m_rvalid && m_rready && m_rlast) begin
                r_busy <= 1'b0;
            end
            if (r_busy && r_sel_q == SEL_ERR && m_rready && err_rbeats != 8'd0)
                err_rbeats <= err_rbeats - 8'd1;
        end
    end

    assign s0_arvalid = m_arvalid && !r_busy && (r_sel == SEL_DMEM);
    assign s1_arvalid = m_arvalid && !r_busy && (r_sel == SEL_MAT_AB);
    assign s2_arvalid = m_arvalid && !r_busy && (r_sel == SEL_MAT_C);
    assign s3_arvalid = m_arvalid && !r_busy && (r_sel == SEL_CONV);
    always_comb begin
        if (r_busy) m_arready = 1'b0;
        else case (r_sel)
            SEL_DMEM:   m_arready = s0_arready;
            SEL_MAT_AB: m_arready = s1_arready;
            SEL_MAT_C:  m_arready = s2_arready;
            SEL_CONV:   m_arready = s3_arready;
            default:    m_arready = 1'b1;
        endcase
    end
    assign {s0_araddr, s0_arlen, s0_arsize, s0_arburst} = {m_araddr, m_arlen, m_arsize, m_arburst};
    assign {s1_araddr, s1_arlen, s1_arsize, s1_arburst} = {m_araddr, m_arlen, m_arsize, m_arburst};
    assign {s2_araddr, s2_arlen, s2_arsize, s2_arburst} = {m_araddr, m_arlen, m_arsize, m_arburst};
    assign {s3_araddr, s3_arlen, s3_arsize, s3_arburst} = {m_araddr, m_arlen, m_arsize, m_arburst};

    assign s0_rready = m_rready && r_busy && (r_sel_q == SEL_DMEM);
    assign s1_rready = m_rready && r_busy && (r_sel_q == SEL_MAT_AB);
    assign s2_rready = m_rready && r_busy && (r_sel_q == SEL_MAT_C);
    assign s3_rready = m_rready && r_busy && (r_sel_q == SEL_CONV);
    always_comb begin
        m_rvalid = 1'b0; m_rdata = 32'h0; m_rresp = 2'b00; m_rlast = 1'b0;
        if (r_busy) case (r_sel_q)
            SEL_DMEM:   begin m_rvalid = s0_rvalid; m_rdata = s0_rdata; m_rresp = s0_rresp; m_rlast = s0_rlast; end
            SEL_MAT_AB: begin m_rvalid = s1_rvalid; m_rdata = s1_rdata; m_rresp = s1_rresp; m_rlast = s1_rlast; end
            SEL_MAT_C:  begin m_rvalid = s2_rvalid; m_rdata = s2_rdata; m_rresp = s2_rresp; m_rlast = s2_rlast; end
            SEL_CONV:   begin m_rvalid = s3_rvalid; m_rdata = s3_rdata; m_rresp = s3_rresp; m_rlast = s3_rlast; end
            default:    begin m_rvalid = (err_rbeats != 8'd0); m_rdata = 32'h0;
                              m_rresp  = 2'b11; m_rlast = (err_rbeats == 8'd1); end
        endcase
    end
endmodule
