localparam TC_NAME  = "t4_16x16_sobelx_dma";
localparam TC_MODE  = "conv";
localparam TC_IMPL  = "C_DMA";
localparam TC_IMEM  = "../sw/hex/convC_dma.hex";
localparam TC_DMEM  = "../data/t4_16x16_sobelx_dmem.hex";
localparam TC_GOLD  = "../data/t4_16x16_sobelx_golden.hex";
localparam TC_REF   = "../ref/t4_16x16_sobelx_out_A.hex";
localparam TC_MGOLD = "";
