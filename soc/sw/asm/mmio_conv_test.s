    .include "common_defs.inc"
    .text
    .globl _start
_start:
    li   gp, MMIO_BASE
    li   t5, 0
    li   t0, ST_E2E_BEGIN
    sw   t0, LED_OUT(gp)

    lw   t1, CONV_STATUS(gp)
    beq  t1, zero, c0
    addi t5, t5, 1
c0: lw   t1, CONV_CTRL(gp)
    beq  t1, zero, c1
    addi t5, t5, 1
c1: li   t1, 3
    sw   t1, IMG_WIDTH(gp)
    sw   t1, IMG_HEIGHT(gp)
    lw   t2, IMG_WIDTH(gp)
    beq  t1, t2, c2
    addi t5, t5, 1
c2: lw   t2, IMG_HEIGHT(gp)
    beq  t1, t2, c3
    addi t5, t5, 1
c3:

    li   t1, 0
    li   t0, 9
kl: sw   t1, KER_ADDR(gp)
    addi a0, t1, 1
    li   a1, 4
    bne  t1, a1, kw
    li   a0, -3
kw: sw   a0, KER_DATA(gp)
    addi t1, t1, 1
    bne  t1, t0, kl
    li   t1, 4
    sw   t1, KER_ADDR(gp)
    lw   t2, KER_ADDR(gp)
    beq  t1, t2, c4
    addi t5, t5, 1
c4: lw   t2, KER_DATA(gp)
    li   a1, -3
    beq  t2, a1, c5
    addi t5, t5, 1
c5:

    li   t1, 0
    li   t0, 9
il: sw   t1, IMG_ADDR(gp)
    addi a0, t1, 1
    sw   a0, IMG_DATA(gp)
    addi t1, t1, 1
    bne  t1, t0, il
    li   t1, 7
    sw   t1, IMG_ADDR(gp)
    lw   t2, IMG_DATA(gp)
    li   a1, 8
    beq  t2, a1, c6
    addi t5, t5, 1
c6:
    li   a0, 1
    sw   a0, CONV_CTRL(gp)
    lw   t1, CONV_STATUS(gp)
    andi t1, t1, 1
    bne  t1, zero, wt
    addi t5, t5, 1
wt: lw   t1, CONV_STATUS(gp)
    andi t1, t1, 2
    beq  t1, zero, wt
    lw   t1, CONV_STATUS(gp)
    li   t2, 2
    beq  t1, t2, c7
    addi t5, t5, 1
c7: sw   zero, OUT_ADDR(gp)
    lw   t1, OUT_DATA(gp)
    li   t2, 245
    beq  t1, t2, report
    addi t5, t5, 1
report:
    li   t1, 0x10001000
    sw   t5, 0(t1)
    li   t0, ST_PASS
    beq  t5, zero, fin
    li   t0, ST_FAIL
fin:
    sw   t0, LED_OUT(gp)
halt:
    j    halt
