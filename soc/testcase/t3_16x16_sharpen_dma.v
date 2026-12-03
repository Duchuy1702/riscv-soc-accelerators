localparam TC_NAME  = "t3_16x16_sharpen_dma";
localparam TC_MODE  = "conv";
localparam TC_IMPL  = "C_DMA";
localparam TC_IMEM  = "../sw/hex/convC_dma.hex";
localparam TC_DMEM  = "../data/t3_16x16_sharpen_dmem.hex";
localparam TC_GOLD  = "../data/t3_16x16_sharpen_golden.hex";
localparam TC_REF   = "../ref/t3_16x16_sharpen_out_A.hex";
localparam TC_MGOLD = "";
