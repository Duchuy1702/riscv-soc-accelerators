module timer_top (
    input  logic        sys_clk    ,
    input  logic        sys_rst_n  ,
    input  logic        tim_psel   ,
    input  logic        tim_pwrite ,
    input  logic        tim_penable,
    input  logic [11:0] tim_paddr  ,
    input  logic [31:0] tim_pwdata ,
    input  logic [3:0]  tim_pstrb  ,
    input  logic        dbg_mode   ,
    output logic        tim_int    ,
    output logic [31:0] tim_prdata ,
    output logic        tim_pready ,
    output logic        tim_pslverr
);
    localparam [11:0] TCR = 12'h00, TDR0 = 12'h04, TDR1 = 12'h08, TCMP0 = 12'h0C,
                      TCMP1 = 12'h10, TIER = 12'h14, TISR = 12'h18, THCSR = 12'h1C;

    logic        wr_en, rd_en;
    logic        timer_en, div_en, int_en, int_st, halt_req;
    logic [3:0]  div_val;
    logic [63:0] cnt, cmp;
    logic [7:0]  pre_cnt;
    logic        halt, cnt_en, tick_lim;
    logic [7:0]  limit;

    assign wr_en      = tim_psel & tim_penable &  tim_pwrite;
    assign rd_en      = tim_psel & tim_penable & ~tim_pwrite;
    assign tim_pready = 1'b1;

    function automatic [31:0] merge(input [31:0] old, input [31:0] nw, input [3:0] st);
        for (int i = 0; i < 4; i++) merge[8*i +: 8] = st[i] ? nw[8*i +: 8] : old[8*i +: 8];
    endfunction

    logic       tcr_wr, tcr_err;
    logic       new_en, new_div_en;
    logic [3:0] new_div_val;
    assign tcr_wr      = wr_en && (tim_paddr == TCR);
    assign new_en      = tim_pstrb[0] ? tim_pwdata[0]    : timer_en;
    assign new_div_en  = tim_pstrb[0] ? tim_pwdata[1]    : div_en;
    assign new_div_val = tim_pstrb[1] ? tim_pwdata[11:8] : div_val;
    assign tcr_err     = tcr_wr && ( (timer_en && ((new_div_en != div_en) || (new_div_val != div_val)))
                                   || (new_div_val > 4'd8) );
    assign tim_pslverr = tcr_err;

    always_comb begin
        case (div_val)
            4'd0: limit = 8'd0;   4'd1: limit = 8'd1;   4'd2: limit = 8'd3;
            4'd3: limit = 8'd7;   4'd4: limit = 8'd15;  4'd5: limit = 8'd31;
            4'd6: limit = 8'd63;  4'd7: limit = 8'd127; default: limit = 8'd255;
        endcase
    end
    assign halt     = halt_req & dbg_mode;
    assign tick_lim = (pre_cnt == limit);
    assign cnt_en   = timer_en & ~halt & (~div_en | (div_val == 4'd0) | tick_lim);

    always_ff @(posedge sys_clk or negedge sys_rst_n) begin
        if (!sys_rst_n) begin
            timer_en <= 1'b0;  div_en <= 1'b0;  div_val <= 4'd1;
            cnt      <= 64'd0; cmp    <= 64'hFFFF_FFFF_FFFF_FFFF;
            pre_cnt  <= 8'd0;  int_en <= 1'b0;  int_st  <= 1'b0;
            halt_req <= 1'b0;
        end else begin

            if (tcr_wr && !tcr_err) begin
                timer_en <= new_en;
                div_en   <= new_div_en;
                div_val  <= new_div_val;
            end

            if (!timer_en || !div_en || div_val == 4'd0) pre_cnt <= 8'd0;
            else if (!halt)                               pre_cnt <= tick_lim ? 8'd0 : pre_cnt + 8'd1;

            if (tcr_wr && !tcr_err && timer_en && !new_en) cnt <= 64'd0;
            else if (wr_en && tim_paddr == TDR0)           cnt[31:0]  <= merge(cnt[31:0],  tim_pwdata, tim_pstrb);
            else if (wr_en && tim_paddr == TDR1)           cnt[63:32] <= merge(cnt[63:32], tim_pwdata, tim_pstrb);
            else if (cnt_en)                               cnt <= cnt + 64'd1;

            if (wr_en && tim_paddr == TCMP0) cmp[31:0]  <= merge(cmp[31:0],  tim_pwdata, tim_pstrb);
            if (wr_en && tim_paddr == TCMP1) cmp[63:32] <= merge(cmp[63:32], tim_pwdata, tim_pstrb);

            if (wr_en && tim_paddr == TIER  && tim_pstrb[0]) int_en   <= tim_pwdata[0];
            if (wr_en && tim_paddr == THCSR && tim_pstrb[0]) halt_req <= tim_pwdata[0];

            if (cnt == cmp)                                                  int_st <= 1'b1;
            else if (wr_en && tim_paddr == TISR && tim_pstrb[0] && tim_pwdata[0]) int_st <= 1'b0;
        end
    end

    assign tim_int = int_en & int_st;

    always_comb begin
        tim_prdata = 32'h0;
        if (rd_en) begin
            case (tim_paddr)
                TCR  : tim_prdata = {20'h0, div_val, 6'h0, div_en, timer_en};
                TDR0 : tim_prdata = cnt[31:0];
                TDR1 : tim_prdata = cnt[63:32];
                TCMP0: tim_prdata = cmp[31:0];
                TCMP1: tim_prdata = cmp[63:32];
                TIER : tim_prdata = {31'h0, int_en};
                TISR : tim_prdata = {31'h0, int_st};
                THCSR: tim_prdata = {30'h0, halt, halt_req};
                default: tim_prdata = 32'h0;
            endcase
        end
    end
endmodule
