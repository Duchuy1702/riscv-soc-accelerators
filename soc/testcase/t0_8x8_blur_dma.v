localparam TC_NAME  = "t0_8x8_blur_dma";
localparam TC_MODE  = "conv";
localparam TC_IMPL  = "C_DMA";
localparam TC_IMEM  = "../sw/hex/convC_dma.hex";
localparam TC_DMEM  = "../data/t0_8x8_blur_dmem.hex";
localparam TC_GOLD  = "../data/t0_8x8_blur_golden.hex";
localparam TC_REF   = "../ref/t0_8x8_blur_out_A.hex";
localparam TC_MGOLD = "";
