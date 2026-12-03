module SLT_32bit (
    input logic [31:0] a_i,
    input logic [31:0] b_i,
    output logic [31:0 ] Result
);
 logic A_sign      ;
 logic B_sign      ;
 logic [31:0] D_sub;
 logic C_o         ;

subtractor_32bit dut (.a_i(a_i)  ,
                      .b_i(b_i)  ,
                      .d_o(D_sub),
                      .b_o(C_o)) ;

 assign A_sign = a_i[31];
 assign B_sign = b_i[31];

 assign Result = {{31{1'b0}}, (A_sign ^ B_sign) ? A_sign : C_o };

endmodule
