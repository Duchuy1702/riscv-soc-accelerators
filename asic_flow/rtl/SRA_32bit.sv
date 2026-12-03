module SRA_32bit(
    input logic [31:0] a_i,
    input logic [4:0] shift_i,
    output logic [31:0] s_o
);

    logic msb;

    assign msb = a_i[31];

    always_comb begin
        case (shift_i)
            5'd0: s_o = a_i;
            5'd1: s_o = {msb, a_i[31:1]};
            5'd2: s_o = {{2{msb}}, a_i[31:2]};
            5'd3: s_o = {{3{msb}}, a_i[31:3]};
            5'd4: s_o = {{4{msb}}, a_i[31:4]};
            5'd5: s_o = {{5{msb}}, a_i[31:5]};
            5'd6: s_o = {{6{msb}}, a_i[31:6]};
            5'd7: s_o = {{7{msb}}, a_i[31:7]};
            5'd8: s_o = {{8{msb}}, a_i[31:8]};
            5'd9: s_o = {{9{msb}}, a_i[31:9]};
            5'd10: s_o = {{10{msb}}, a_i[31:10]};
            5'd11: s_o = {{11{msb}}, a_i[31:11]};
            5'd12: s_o = {{12{msb}}, a_i[31:12]};
            5'd13: s_o = {{13{msb}}, a_i[31:13]};
            5'd14: s_o = {{14{msb}}, a_i[31:14]};
            5'd15: s_o = {{15{msb}}, a_i[31:15]};
            5'd16: s_o = {{16{msb}}, a_i[31:16]};
            5'd17: s_o = {{17{msb}}, a_i[31:17]};
            5'd18: s_o = {{18{msb}}, a_i[31:18]};
            5'd19: s_o = {{19{msb}}, a_i[31:19]};
            5'd20: s_o = {{20{msb}}, a_i[31:20]};
            5'd21: s_o = {{21{msb}}, a_i[31:21]};
            5'd22: s_o = {{22{msb}}, a_i[31:22]};
            5'd23: s_o = {{23{msb}}, a_i[31:23]};
            5'd24: s_o = {{24{msb}}, a_i[31:24]};
            5'd25: s_o = {{25{msb}}, a_i[31:25]};
            5'd26: s_o = {{26{msb}}, a_i[31:26]};
            5'd27: s_o = {{27{msb}}, a_i[31:27]};
            5'd28: s_o = {{28{msb}}, a_i[31:28]};
            5'd29: s_o = {{29{msb}}, a_i[31:29]};
            5'd30: s_o = {{30{msb}}, a_i[31:30]};
            5'd31: s_o = {{31{msb}}, a_i[31]};
            default: s_o = 32'b0;
        endcase
    end

endmodule
