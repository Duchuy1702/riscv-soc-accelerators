set RTL_DIR [file normalize [file dirname [info script]]]

set RTL_FILES [list \
    $RTL_DIR/adder_32bit.sv \
    $RTL_DIR/alu.sv \
    $RTL_DIR/and_32bit.sv \
    $RTL_DIR/brc.sv \
    $RTL_DIR/Br_predict.sv \
    $RTL_DIR/control.sv \
    $RTL_DIR/cpu_core.sv \
    $RTL_DIR/DFF_EX_M.sv \
    $RTL_DIR/DFF_ID_EX.sv \
    $RTL_DIR/DFF_IF_ID.sv \
    $RTL_DIR/DFF_M_WB.sv \
    $RTL_DIR/Forwarding.sv \
    $RTL_DIR/Full_adder.sv \
    $RTL_DIR/Full_subtractor.sv \
    $RTL_DIR/GHR.sv \
    $RTL_DIR/immgen.sv \
    $RTL_DIR/input_buf.sv \
    $RTL_DIR/lsu.sv \
    $RTL_DIR/mux2_1.sv \
    $RTL_DIR/mux4_1.sv \
    $RTL_DIR/or_32bit.sv \
    $RTL_DIR/output_buf.sv \
    $RTL_DIR/pc.sv \
    $RTL_DIR/PC_plus_4.sv \
    $RTL_DIR/regfile.sv \
    $RTL_DIR/SLL_32bit.sv \
    $RTL_DIR/SLTU_32bit.sv \
    $RTL_DIR/SLT_32bit.sv \
    $RTL_DIR/SRA_32bit.sv \
    $RTL_DIR/SRL_32bit.sv \
    $RTL_DIR/subtractor_32bit.sv \
    $RTL_DIR/two_bit_predict.sv \
    $RTL_DIR/xor_32bit.sv \
]
