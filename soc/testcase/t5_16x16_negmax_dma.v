localparam TC_NAME  = "t5_16x16_negmax_dma";
localparam TC_MODE  = "conv";
localparam TC_IMPL  = "C_DMA";
localparam TC_IMEM  = "../sw/hex/convC_dma.hex";
localparam TC_DMEM  = "../data/t5_16x16_negmax_dmem.hex";
localparam TC_GOLD  = "../data/t5_16x16_negmax_golden.hex";
localparam TC_REF   = "../ref/t5_16x16_negmax_out_A.hex";
localparam TC_MGOLD = "";
