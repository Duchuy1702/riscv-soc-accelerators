    .include "common_defs.inc"
    .equ V_FLAG, 0x00
    .equ V_EPC,  0x04
    .equ SRC_BUF, 0xB00
    .equ DST_BUF, 0xB40

    .text
    .globl _start
_start:
    li   gp, MMIO_BASE
    li   s1, V_BASE
    li   s2, DMA_BASE
    li   s3, MAT_BASE
    li   s4, TIM_BASE
    li   s5, IRQ_BASE
    li   t5, 0
    sw   zero, V_FLAG(s1)
    li   t0, ST_E2E_BEGIN
    sw   t0, LED_OUT(gp)

    lw   t1, DMA_STATUS(s2)
    beq  t1, zero, d1
    addi t5, t5, 1
d1: li   t1, 0x123
    sw   t1, DMA_SRC(s2)
    lw   t2, DMA_SRC(s2)
    beq  t1, t2, d2
    addi t5, t5, 1
d2: li   t1, 0x20020456
    sw   t1, DMA_DST(s2)
    lw   t2, DMA_DST(s2)
    beq  t1, t2, d3
    addi t5, t5, 1
d3: li   t1, 7
    sw   t1, DMA_LEN(s2)
    lw   t2, DMA_LEN(s2)
    beq  t1, t2, d4
    addi t5, t5, 1
d4: li   t1, 1
    sw   t1, DMA_IER(s2)
    lw   t2, DMA_IER(s2)
    beq  t1, t2, d5
    addi t5, t5, 1
d5: sw   zero, DMA_IER(s2)

    li   t1, SRC_BUF
    li   t2, 0x11223344
    li   t3, 6
fill:
    sw   t2, 0(t1)
    addi t2, t2, 0x101
    addi t1, t1, 4
    addi t3, t3, -1
    bne  t3, zero, fill
    li   a0, SRC_BUF
    li   a1, DST_BUF
    li   a2, 6
    jal  ra, dma_copy
    li   a0, SRC_BUF
    li   a1, DST_BUF
    li   a2, 6
    jal  ra, cmp_words
    add  t5, t5, a3

    li   t1, SRC_BUF
    sw   t1, DMA_SRC(s2)
    li   t1, 0x70000000
    sw   t1, DMA_DST(s2)
    li   t1, 2
    sw   t1, DMA_LEN(s2)
    li   t1, 1
    sw   t1, DMA_CTRL(s2)
e1: lw   t1, DMA_STATUS(s2)
    andi t1, t1, 2
    beq  t1, zero, e1
    lw   t1, DMA_STATUS(s2)
    li   t2, 6
    beq  t1, t2, e2
    addi t5, t5, 1
e2: li   t1, 6
    sw   t1, DMA_STATUS(s2)
    lw   t1, DMA_STATUS(s2)
    beq  t1, zero, e3
    addi t5, t5, 1
e3:

    lw   t1, MAT_K_LEN(s3)
    li   t2, 8
    beq  t1, t2, m1
    addi t5, t5, 1
m1: lw   t1, MAT_STATUS(s3)
    beq  t1, zero, m2
    addi t5, t5, 1
m2: li   t1, 1
    sw   t1, MAT_IER(s3)
    lw   t2, MAT_IER(s3)
    beq  t1, t2, m3
    addi t5, t5, 1
m3: sw   zero, MAT_IER(s3)

    li   t1, 1
    sw   t1, CONV_IRQ(gp)
    lw   t2, CONV_IRQ(gp)
    beq  t1, t2, c1
    addi t5, t5, 1
c1: sw   zero, CONV_IRQ(gp)

    lw   t1, IRQ_MIE(s5)
    beq  t1, zero, i1
    addi t5, t5, 1
i1: li   t1, 0x1234
    sw   t1, IRQ_MTVEC(s5)
    lw   t2, IRQ_MTVEC(s5)
    beq  t1, t2, i2
    addi t5, t5, 1
i2: lw   t1, IRQ_MIP(s5)
    beq  t1, zero, i3
    addi t5, t5, 1
i3:

    lw   t1, TIM_TCR(s4)
    li   t2, 0x100
    beq  t1, t2, t1a
    addi t5, t5, 1
t1a:lw   t1, TIM_TCMP0(s4)
    li   t2, -1
    beq  t1, t2, t1b
    addi t5, t5, 1
t1b:li   t1, 60
    sw   t1, TIM_TCMP0(s4)
    sw   zero, TIM_TCMP1(s4)
    sw   zero, TIM_TDR0(s4)
    sw   zero, TIM_TDR1(s4)
    li   t1, 1
    sw   t1, TIM_TIER(s4)
    li   t1, 0x101
    sw   t1, TIM_TCR(s4)
tw: lw   t1, TIM_TISR(s4)
    beq  t1, zero, tw
    lw   t1, IRQ_MIP(s5)
    li   t2, 8
    beq  t1, t2, t2a
    addi t5, t5, 1
t2a:li   t1, 1
    sw   t1, TIM_TISR(s4)
    lw   t1, TIM_TISR(s4)
    beq  t1, zero, t2b
    addi t5, t5, 1
t2b:lw   t1, IRQ_MIP(s5)
    beq  t1, zero, t2c
    addi t5, t5, 1
t2c:li   t1, 0x0303
    sw   t1, TIM_TCR(s4)
    lw   t1, TIM_TCR(s4)
    li   t2, 0x101
    beq  t1, t2, t2d
    addi t5, t5, 1
t2d:li   t1, 0x100
    sw   t1, TIM_TCR(s4)
    lw   t1, TIM_TDR0(s4)
    beq  t1, zero, t2e
    addi t5, t5, 1
t2e:li   t1, 0x0303
    sw   t1, TIM_TCR(s4)
    li   t1, 64
dl: addi t1, t1, -1
    bne  t1, zero, dl
    lw   t1, TIM_TDR0(s4)
    li   t2, 2
    blt  t1, t2, t2f
    li   t2, 40
    bgt  t1, t2, t2f
    j    t2g
t2f:addi t5, t5, 1
t2g:li   t1, 0x302
    sw   t1, TIM_TCR(s4)

    la   t1, tisr
    sw   t1, IRQ_MTVEC(s5)
    li   t1, 40
    sw   t1, TIM_TCMP0(s4)
    li   t1, 1
    sw   t1, TIM_TIER(s4)
    sw   t1, IRQ_MIE(s5)
    li   t1, 0x101
    sw   t1, TIM_TCR(s4)
    li   t3, 2000
wait_irq:
    lw   t1, V_FLAG(s1)
    bne  t1, zero, got_irq
    addi t3, t3, -1
    bne  t3, zero, wait_irq
wait_end:
    addi t5, t5, 1
got_irq:
    lw   t1, IRQ_MIE(s5)
    li   t2, 1
    beq  t1, t2, g1
    addi t5, t5, 1
g1: lw   t1, V_EPC(s1)
    la   t2, wait_irq
    blt  t1, t2, g2
    la   t2, wait_end
    bgt  t1, t2, g2
    j    g3
g2: addi t5, t5, 1
g3: sw   zero, IRQ_MIE(s5)
    li   t1, 0x100
    sw   t1, TIM_TCR(s4)

    li   t1, 0x10001000
    sw   t5, 0(t1)
    li   t0, ST_PASS
    beq  t5, zero, fin
    li   t0, ST_FAIL
fin:
    sw   t0, LED_OUT(gp)
halt:
    j    halt

tisr:
    li   s6, TIM_BASE
    li   s7, 1
    sw   s7, TIM_TISR(s6)
    sw   zero, TIM_TIER(s6)
    li   s8, V_BASE
    sw   s7, V_FLAG(s8)
    li   s9, IRQ_BASE
    lw   s10, IRQ_EPC(s9)
    sw   s10, V_EPC(s8)
    sw   s7, IRQ_MIE(s9)
    jalr x0, 0(s10)

    .include "dma_lib.inc"
