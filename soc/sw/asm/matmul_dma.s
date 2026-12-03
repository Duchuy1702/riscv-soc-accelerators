    .include "common_defs.inc"
    .text
    .globl _start
_start:
    li   gp, MMIO_BASE
    li   s2, DMA_BASE
    li   s3, MAT_BASE

    li   t0, ST_E2E_BEGIN
    sw   t0, LED_OUT(gp)

    li   a0, M_A
    li   a1, MAT_A_BUF
    li   a2, 16
    jal  ra, dma_copy
    li   a0, M_B
    li   a1, MAT_B_BUF
    li   a2, 16
    jal  ra, dma_copy

    li   t0, ST_COMP_BEGIN
    sw   t0, LED_OUT(gp)
    li   t0, 1
    sw   t0, MAT_CTRL(s3)
mat_wait:
    lw   t0, MAT_STATUS(s3)
    andi t0, t0, 2
    beq  t0, zero, mat_wait
    li   t0, 2
    sw   t0, MAT_STATUS(s3)
    li   t0, ST_COMP_END
    sw   t0, LED_OUT(gp)

    li   a0, MAT_C_BUF
    li   a1, M_C
    li   a2, 64
    jal  ra, dma_copy

    li   t0, ST_E2E_END
    sw   t0, LED_OUT(gp)

    li   a0, M_GOLD
    li   a1, M_C
    li   a2, 64
    jal  ra, cmp_words
    li   t0, ST_PASS
    beq  a3, zero, report
    li   t0, ST_FAIL
report:
    sw   t0, LED_OUT(gp)
halt:
    j    halt

    .include "dma_lib.inc"
