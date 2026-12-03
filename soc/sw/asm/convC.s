    .include "common_defs.inc"
    .text
    .globl _start
_start:
    li   gp, MMIO_BASE
    lw   s0, D_H(zero)
    lw   s1, D_W(zero)

    li   t0, ST_E2E_BEGIN
    sw   t0, LED_OUT(gp)

    sw   s1, IMG_WIDTH(gp)
    sw   s0, IMG_HEIGHT(gp)

    li   t1, 0
    li   t2, KER_BASE
    li   t0, 9
ker_loop:
    sw   t1, KER_ADDR(gp)
    lb   a0, 0(t2)
    sw   a0, KER_DATA(gp)
    addi t1, t1, 1
    addi t2, t2, 1
    bne  t1, t0, ker_loop

    lw   t0, D_NPIX(zero)
    li   t1, 0
    li   t2, IMG_BASE
img_loop:
    sw   t1, IMG_ADDR(gp)
    lbu  a0, 0(t2)
    sw   a0, IMG_DATA(gp)
    addi t1, t1, 1
    addi t2, t2, 1
    bne  t1, t0, img_loop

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

    lw   t0, D_NOUT(zero)
    li   t1, 0
    li   t2, OUT_BASE
out_loop:
    sw   t1, OUT_ADDR(gp)
    lw   a0, OUT_DATA(gp)
    sw   a0, 0(t2)
    addi t1, t1, 1
    addi t2, t2, 4
    bne  t1, t0, out_loop

    li   t0, ST_E2E_END
    sw   t0, LED_OUT(gp)
    j    self_check

    .include "self_check.inc"
