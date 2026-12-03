    .equ D_H,        0x000
    .equ D_W,        0x004
    .equ D_NOUT,     0x008
    .equ D_NPIX,     0x00C
    .equ KER_BASE,   0x010
    .equ IMG_BASE,   0x020
    .equ GOLD_BASE,  0x120
    .equ OUT_BASE,   0x430

    .equ M_A,        0x800
    .equ M_B,        0x840
    .equ M_GOLD,     0x880
    .equ M_C,        0x980
    .equ V_BASE,     0xA80

    .equ MMIO_BASE,  0x40000000
    .equ GPIO_IN,    0x000
    .equ LED_OUT,    0x004
    .equ MUL_A,      0x100
    .equ MUL_B,      0x104
    .equ MUL_CTRL,   0x108
    .equ MUL_STATUS, 0x10C
    .equ MUL_RESULT, 0x110
    .equ CONV_CTRL,  0x200
    .equ CONV_STATUS,0x204
    .equ IMG_WIDTH,  0x208
    .equ IMG_HEIGHT, 0x20C
    .equ IMG_ADDR,   0x210
    .equ IMG_DATA,   0x214
    .equ KER_ADDR,   0x218
    .equ KER_DATA,   0x21C
    .equ OUT_ADDR,   0x220
    .equ OUT_DATA,   0x224
    .equ CONV_IRQ,   0x228

    .equ DMA_BASE,   0x40001000
    .equ DMA_SRC,    0x00
    .equ DMA_DST,    0x04
    .equ DMA_LEN,    0x08
    .equ DMA_CTRL,   0x0C
    .equ DMA_STATUS, 0x10
    .equ DMA_IER,    0x14

    .equ MAT_BASE,   0x20010000
    .equ MAT_CTRL,   0x00
    .equ MAT_K_LEN,  0x04
    .equ MAT_STATUS, 0x08
    .equ MAT_RD_ADDR,0x0C
    .equ MAT_RD_DATA,0x10
    .equ MAT_IER,    0x14

    .equ TIM_BASE,   0x30000000
    .equ TIM_TCR,    0x00
    .equ TIM_TDR0,   0x04
    .equ TIM_TDR1,   0x08
    .equ TIM_TCMP0,  0x0C
    .equ TIM_TCMP1,  0x10
    .equ TIM_TIER,   0x14
    .equ TIM_TISR,   0x18
    .equ TIM_THCSR,  0x1C

    .equ IRQ_BASE,   0x50000000
    .equ IRQ_EPC,    0x00
    .equ IRQ_MIE,    0x04
    .equ IRQ_MTVEC,  0x08
    .equ IRQ_MIP,    0x0C

    .equ CONV_IMG_BUF, 0x20020000
    .equ CONV_KER_BUF, 0x20020400
    .equ CONV_OUT_BUF, 0x20020800
    .equ MAT_A_BUF,    0x20000000
    .equ MAT_B_BUF,    0x20002000
    .equ MAT_C_BUF,    0x20004000

    .equ ST_E2E_BEGIN,  0x001
    .equ ST_COMP_BEGIN, 0x003
    .equ ST_COMP_END,   0x007
    .equ ST_E2E_END,    0x00F
    .equ ST_PASS,       0x10F
    .equ ST_FAIL,       0x20F
