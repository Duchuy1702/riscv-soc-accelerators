    .include "common_defs.inc"

    .equ V_JOB,      0x00
    .equ V_CONV_FIN, 0x04
    .equ V_DMA_IDLE, 0x08
    .equ V_ALL_DONE, 0x0C
    .equ V_WORK,     0x10
    .equ V_TIME,     0x14
    .equ V_NIRQ,     0x18
    .equ JOB_OFF,    0x20

    .text
    .globl _start
_start:
    li   gp, MMIO_BASE
    li   s1, V_BASE
    sw   zero, V_JOB(s1)
    sw   zero, V_CONV_FIN(s1)
    sw   zero, V_DMA_IDLE(s1)
    sw   zero, V_ALL_DONE(s1)
    sw   zero, V_NIRQ(s1)
    li   s0, 0

    addi t2, s1, JOB_OFF
    li   t0, KER_BASE
    sw   t0, 0(t2)
    li   t0, CONV_KER_BUF
    sw   t0, 4(t2)
    li   t0, 3
    sw   t0, 8(t2)
    li   t0, IMG_BASE
    sw   t0, 12(t2)
    li   t0, CONV_IMG_BUF
    sw   t0, 16(t2)
    lw   t0, D_NPIX(zero)
    addi t0, t0, 3
    srli t0, t0, 2
    sw   t0, 20(t2)
    li   t0, M_A
    sw   t0, 24(t2)
    li   t0, MAT_A_BUF
    sw   t0, 28(t2)
    li   t0, 16
    sw   t0, 32(t2)
    li   t0, M_B
    sw   t0, 36(t2)
    li   t0, MAT_B_BUF
    sw   t0, 40(t2)
    li   t0, 16
    sw   t0, 44(t2)
    li   t0, MAT_C_BUF
    sw   t0, 48(t2)
    li   t0, M_C
    sw   t0, 52(t2)
    li   t0, 64
    sw   t0, 56(t2)
    li   t0, CONV_OUT_BUF
    sw   t0, 60(t2)
    li   t0, OUT_BASE
    sw   t0, 64(t2)
    lw   t0, D_NOUT(zero)
    sw   t0, 68(t2)

    lw   t0, D_W(zero)
    sw   t0, IMG_WIDTH(gp)
    lw   t0, D_H(zero)
    sw   t0, IMG_HEIGHT(gp)
    li   t0, 1
    sw   t0, CONV_IRQ(gp)
    li   t1, DMA_BASE
    sw   t0, DMA_IER(t1)
    li   t1, MAT_BASE
    sw   t0, MAT_IER(t1)
    li   t1, IRQ_BASE
    la   t2, isr
    sw   t2, IRQ_MTVEC(t1)

    li   t1, TIM_BASE
    sw   zero, TIM_TDR0(t1)
    sw   zero, TIM_TDR1(t1)
    li   t0, 1
    sw   t0, TIM_TCR(t1)

    li   t0, ST_E2E_BEGIN
    sw   t0, LED_OUT(gp)

    li   s5, V_BASE
    li   s7, 0
    jal  s11, start_job
    li   t1, IRQ_BASE
    li   t0, 1
    sw   t0, IRQ_MIE(t1)

main_loop:
    addi s0, s0, 1
    lw   t0, V_ALL_DONE(s1)
    beq  t0, zero, main_loop

    li   t0, ST_E2E_END
    sw   t0, LED_OUT(gp)
    li   t1, TIM_BASE
    lw   t0, TIM_TDR0(t1)
    sw   t0, V_TIME(s1)
    sw   zero, TIM_TCR(t1)
    sw   s0, V_WORK(s1)
    li   t1, IRQ_BASE
    sw   zero, IRQ_MIE(t1)

    li   a0, GOLD_BASE
    li   a1, OUT_BASE
    lw   a2, D_NOUT(zero)
    jal  ra, cmp_words
    mv   s3, a3
    li   a0, M_GOLD
    li   a1, M_C
    li   a2, 64
    jal  ra, cmp_words
    add  s3, s3, a3
    li   t0, ST_PASS
    beq  s3, zero, report
    li   t0, ST_FAIL
report:
    sw   t0, LED_OUT(gp)
halt:
    j    halt

start_job:
    slli s9, s7, 3
    slli s10, s7, 2
    add  s9, s9, s10
    add  s9, s9, s5
    addi s9, s9, JOB_OFF
    li   s8, DMA_BASE
    lw   s10, 0(s9)
    sw   s10, DMA_SRC(s8)
    lw   s10, 4(s9)
    sw   s10, DMA_DST(s8)
    lw   s10, 8(s9)
    sw   s10, DMA_LEN(s8)
    li   s10, 1
    sw   s10, DMA_CTRL(s8)
    jalr x0, 0(s11)

isr:
    li   s4, IRQ_BASE
    li   s5, V_BASE
    lw   s6, V_NIRQ(s5)
    addi s6, s6, 1
    sw   s6, V_NIRQ(s5)
    lw   s6, IRQ_MIP(s4)

    andi s7, s6, 4
    beq  s7, zero, isr_conv
    li   s8, MAT_BASE
    li   s7, 2
    sw   s7, MAT_STATUS(s8)
    li   s7, 4
    jal  s11, start_job

isr_conv:
    andi s7, s6, 2
    beq  s7, zero, isr_dma
    li   s8, MMIO_BASE
    li   s7, 3
    sw   s7, CONV_IRQ(s8)
    li   s7, 1
    sw   s7, V_CONV_FIN(s5)
    lw   s7, V_DMA_IDLE(s5)
    beq  s7, zero, isr_dma
    sw   zero, V_DMA_IDLE(s5)
    li   s7, 5
    jal  s11, start_job

isr_dma:
    andi s7, s6, 1
    beq  s7, zero, isr_ret
    li   s8, DMA_BASE
    li   s7, 2
    sw   s7, DMA_STATUS(s8)
    lw   s9, V_JOB(s5)
    addi s9, s9, 1
    sw   s9, V_JOB(s5)
    li   s7, 1
    beq  s9, s7, d_ker
    li   s7, 2
    beq  s9, s7, d_img
    li   s7, 3
    beq  s9, s7, d_a
    li   s7, 4
    beq  s9, s7, d_b
    li   s7, 5
    beq  s9, s7, d_c
    li   s7, 6
    beq  s9, s7, d_out
    j    isr_ret
d_ker:
    li   s7, 1
    jal  s11, start_job
    j    isr_ret
d_img:
    li   s8, MMIO_BASE
    li   s7, 1
    sw   s7, CONV_CTRL(s8)
    li   s7, 2
    jal  s11, start_job
    j    isr_ret
d_a:
    li   s7, 3
    jal  s11, start_job
    j    isr_ret
d_b:
    li   s8, MAT_BASE
    li   s7, 1
    sw   s7, MAT_CTRL(s8)
    j    isr_ret
d_c:
    lw   s7, V_CONV_FIN(s5)
    beq  s7, zero, d_wait
    li   s7, 5
    jal  s11, start_job
    j    isr_ret
d_wait:
    li   s7, 1
    sw   s7, V_DMA_IDLE(s5)
    j    isr_ret
d_out:
    li   s7, 1
    sw   s7, V_ALL_DONE(s5)

isr_ret:
    lw   s6, IRQ_EPC(s4)
    li   s7, 1
    sw   s7, IRQ_MIE(s4)
    jalr x0, 0(s6)

    .include "dma_lib.inc"
