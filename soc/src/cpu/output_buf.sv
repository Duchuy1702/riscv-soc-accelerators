module output_buf(
    input logic          i_clk            ,
    input logic          i_rst_n          ,
    input logic          wren             ,
    input logic  [2:0]   func3            ,
    input logic  [31:0]  addr             ,
    input logic  [31:0]  i_buf_data       ,
    output logic [31:0]  o_data           ,
    output logic [31:0]  o_io_ledr        ,
    output logic [31:0]  o_io_ledg        ,
    output logic [6:0]   o_io_hex0        ,
    output logic [6:0]   o_io_hex1        ,
    output logic [6:0]   o_io_hex2        ,
    output logic [6:0]   o_io_hex3        ,
    output logic [6:0]   o_io_hex4        ,
    output logic [6:0]   o_io_hex5        ,
    output logic [6:0]   o_io_hex6        ,
    output logic [6:0]   o_io_hex7        ,
    output logic [31:0]  o_io_lcd
);

logic [31:0] outbuf [0:4];
logic [31:0] data_out;

localparam [2:0] LB  = 3'b000 ,
                 SB  = 3'b000 ,
                 LBU = 3'b100 ,
                 LH  = 3'b001 ,
                 SH  = 3'b001 ,
                 LHU = 3'b101 ,
                 LW  = 3'b010 ,
                 SW  = 3'b010 ;

always_ff @(posedge i_clk or negedge i_rst_n) begin
    if(!i_rst_n) begin
      outbuf[0] <= 32'h0;
      outbuf[1] <= 32'h0;
      outbuf[2] <= 32'h0;
      outbuf[3] <= 32'h0;
      outbuf[4] <= 32'h0;
    end
     else if(wren) begin
        case(addr[15:12])
        4'h0: begin
         case(func3)
         SB: begin
            outbuf[0][7:0]  <= i_buf_data[7:0];
            outbuf[0][31:8] <= outbuf[0][31:8];
        end
        SH: begin
            outbuf[0][15:0]  <= i_buf_data[15:0];
            outbuf[0][31:16] <= outbuf[0][31:16];
        end
        SW: outbuf[0] <= i_buf_data;
        default: outbuf[0] <= outbuf[0];
        endcase
        end
        4'h1:begin
         case(func3)
         SB: begin
            outbuf[1][7:0]  <= i_buf_data[7:0];
            outbuf[1][31:8] <= outbuf[1][31:8];
        end
        SH: begin
            outbuf[1][15:0]  <= i_buf_data[15:0];
            outbuf[1][31:16] <= outbuf[1][31:16];
        end
        SW: outbuf[1] <= i_buf_data;
        default: outbuf[1] <= outbuf[1];
        endcase
        end
        4'h2:begin
         case(func3)
         SB: begin
            outbuf[2][7:0]  <= i_buf_data[7:0];
            outbuf[2][31:8] <= outbuf[2][31:8];
        end
        SH: begin
            outbuf[2][15:0]  <= i_buf_data[15:0];
            outbuf[2][31:16] <= outbuf[2][31:16];
        end
        SW: outbuf[2] <= i_buf_data;
        default: outbuf[2] <= outbuf[2];
        endcase
        end
        4'h3:begin
         case(func3)
         SB: begin
            outbuf[3][7:0]  <= i_buf_data[7:0];
            outbuf[3][31:8] <= outbuf[3][31:8];
        end
        SH: begin
            outbuf[3][15:0]  <= i_buf_data[15:0];
            outbuf[3][31:16] <= outbuf[3][31:16];
        end
        SW: outbuf[3] <= i_buf_data;
        default: outbuf[3] <= outbuf[3];
        endcase
        end
        4'h4: begin
         case(func3)
         SB: begin
            outbuf[4][7:0]  <= i_buf_data[7:0];
            outbuf[4][31:8] <= outbuf[4][31:8];
        end
        SH: begin
            outbuf[4][15:0]  <= i_buf_data[15:0];
            outbuf[4][31:16] <= outbuf[4][31:16];
        end
        SW: outbuf[4] <= i_buf_data;
        default: outbuf[4] <= outbuf[4];
        endcase
        end
        default : outbuf[0] <= outbuf[0];
    endcase
    end
 end

always_comb begin
 if(!wren) begin
   case(addr[15:12])
        4'h0: data_out = outbuf[0];
        4'h1: data_out = outbuf[1];
        4'h2: data_out = outbuf[2];
        4'h3: data_out = outbuf[3];
        4'h4: data_out = outbuf[4];
        default: data_out = 32'h0;
   endcase
end
   else data_out = 32'h0;
end

always_comb begin
    if(!wren) begin
        case(func3)
        LB :  o_data = {{24{data_out[7]}}, data_out[7:0]};
        LBU:  o_data = {24'b0, data_out[7:0]};
        LH :  o_data = {{16{data_out[15]}}, data_out[15:0]};
        LHU:  o_data = {16'b0, data_out[15:0]};
        LW :  o_data = data_out;
        default o_data = 32'h0;
        endcase
    end
    else o_data = 32'h0;
end

assign o_io_ledr = {15'b0,outbuf[0][16:0]};
assign o_io_ledg = {24'b0,outbuf[1][7:0]};
assign o_io_hex0 = outbuf[2][6:0]  ;
assign o_io_hex1 = outbuf[2][14:8] ;
assign o_io_hex2 = outbuf[2][22:16];
assign o_io_hex3 = outbuf[2][30:24];
assign o_io_hex4 = outbuf[3][6:0]  ;
assign o_io_hex5 = outbuf[3][14:8] ;
assign o_io_hex6 = outbuf[3][22:16];
assign o_io_hex7 = outbuf[3][30:24];
assign o_io_lcd  = { outbuf[4][31],20'b0, outbuf[4][10:0]};

endmodule
