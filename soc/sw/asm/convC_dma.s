    .include "common_defs.inc"
    .text
    .globl _start
_start:
    li   gp, MMIO_BASE
    li   s2, DMA_BASE
    lw   s0, D_H(zero)
    lw   s1, D_W(zero)

    li   t0, ST_E2E_BEGIN
    sw   t0, LED_OUT(gp)

    sw   s1, IMG_WIDTH(gp)
    sw   s0, IMG_HEIGHT(gp)

    li   a0, KER_BASE
    li   a1, CONV_KER_BUF
    li   a2, 3
    jal  ra, dma_copy

    lw   a2, D_NPIX(zero)
    addi a2, a2, 3
    srli a2, a2, 2
    li   a0, IMG_BASE
    li   a1, CONV_IMG_BUF
    jal  ra, dma_copy

    li   t0, ST_COMP_BEGIN
    sw   t0, LED_OUT(gp)
    li   a0, 1
    sw   a0, CONV_CTRL(gp)

conv_wait:
    lw   a0, CONV_STATUS(gp)
    andi a0, a0, 2
    beq  a0, zero, conv_wait
    li   t0, ST_COMP_END
    sw   t0, LED_OUT(gp)

    li   a0, CONV_OUT_BUF
    li   a1, OUT_BASE
    lw   a2, D_NOUT(zero)
    jal  ra, dma_copy

    li   t0, ST_E2E_END
    sw   t0, LED_OUT(gp)
    j    self_check

    .include "dma_lib.inc"
    .include "self_check.inc"
