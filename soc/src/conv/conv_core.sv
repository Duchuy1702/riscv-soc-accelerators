module conv_core #(
    parameter IMG_AW = 8,
    parameter OUT_AW = 8,
    parameter DIM_W  = 8
)(
    input  logic               i_clk,
    input  logic               i_rst_n,
    input  logic               i_start,
    input  logic [DIM_W-1:0]   i_width,
    input  logic [DIM_W-1:0]   i_height,
    input  logic [71:0]        i_ker_flat,

    output logic [IMG_AW-1:0]  o_img_raddr,
    input  logic [7:0]         i_img_rdata,

    output logic               o_out_we,
    output logic [OUT_AW-1:0]  o_out_waddr,
    output logic [31:0]        o_out_wdata,

    output logic               o_busy,
    output logic               o_done
);

    localparam [2:0] S_IDLE  = 3'd0,
                     S_MAC   = 3'd1,
                     S_DRAIN = 3'd2,
                     S_WRITE = 3'd3,
                     S_DONE  = 3'd4;

    logic [2:0]         state;
    logic [DIM_W-1:0]   r, c;
    logic [IMG_AW-1:0]  pix_base, row_ptr;
    logic [1:0]         kc;
    logic [3:0]         tap;
    logic [OUT_AW-1:0]  o_idx;
    logic signed [7:0]  ker_q;
    logic               mac_vld;
    logic signed [31:0] acc;

    logic               last_tap, last_col, last_row;
    logic signed [31:0] prod;
    logic [IMG_AW-1:0]  next_base;

    assign last_tap = (tap == 4'd8);
    assign last_col = (c == i_width  - 3);
    assign last_row = (r == i_height - 3);

    assign o_img_raddr = row_ptr + {{(IMG_AW-2){1'b0}}, kc};

    assign next_base = last_col ? (pix_base + 3) : (pix_base + 1);

    mult_core u_mult (
        .i_a ({8'b0, i_img_rdata}),
        .i_b ({{8{ker_q[7]}}, ker_q}),
        .o_p (prod)
    );

    assign o_out_we    = (state == S_WRITE);
    assign o_out_waddr = o_idx;
    assign o_out_wdata = acc;

    assign o_busy = (state != S_IDLE);

    always_ff @(posedge i_clk or negedge i_rst_n) begin
        if (!i_rst_n) begin
            state    <= S_IDLE;
            r        <= {DIM_W{1'b0}};
            c        <= {DIM_W{1'b0}};
            pix_base <= {IMG_AW{1'b0}};
            row_ptr  <= {IMG_AW{1'b0}};
            kc       <= 2'd0;
            tap      <= 4'd0;
            o_idx    <= {OUT_AW{1'b0}};
            ker_q    <= 8'sd0;
            mac_vld  <= 1'b0;
            acc      <= 32'sd0;
            o_done   <= 1'b0;
        end else begin
            case (state)

                S_IDLE: begin
                    mac_vld <= 1'b0;
                    if (i_start) begin
                        r        <= {DIM_W{1'b0}};
                        c        <= {DIM_W{1'b0}};
                        pix_base <= {IMG_AW{1'b0}};
                        row_ptr  <= {IMG_AW{1'b0}};
                        kc       <= 2'd0;
                        tap      <= 4'd0;
                        o_idx    <= {OUT_AW{1'b0}};
                        acc      <= 32'sd0;
                        o_done   <= 1'b0;
                        state    <= S_MAC;
                    end
                end

                S_MAC: begin
                    ker_q   <= i_ker_flat[{tap, 3'b000} +: 8];
                    mac_vld <= 1'b1;
                    if (mac_vld) acc <= acc + prod;
                    tap <= tap + 4'd1;
                    if (kc == 2'd2) begin
                        kc      <= 2'd0;
                        row_ptr <= row_ptr + i_width[IMG_AW-1:0];
                    end else begin
                        kc      <= kc + 2'd1;
                    end
                    if (last_tap) state <= S_DRAIN;
                end

                S_DRAIN: begin
                    acc     <= acc + prod;
                    mac_vld <= 1'b0;
                    state   <= S_WRITE;
                end

                S_WRITE: begin
                    o_idx    <= o_idx + 1'b1;
                    acc      <= 32'sd0;
                    tap      <= 4'd0;
                    kc       <= 2'd0;
                    pix_base <= next_base;
                    row_ptr  <= next_base;
                    if (last_col) begin
                        c <= {DIM_W{1'b0}};
                        r <= r + 1'b1;
                    end else begin
                        c <= c + 1'b1;
                    end
                    if (last_col && last_row) state <= S_DONE;
                    else                      state <= S_MAC;
                end

                S_DONE: begin
                    o_done <= 1'b1;
                    state  <= S_IDLE;
                end
                default: state <= S_IDLE;
            endcase
        end
    end
endmodule
