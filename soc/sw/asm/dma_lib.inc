dma_copy:
    sw   a0, DMA_SRC(s2)
    sw   a1, DMA_DST(s2)
    sw   a2, DMA_LEN(s2)
    li   t0, 1
    sw   t0, DMA_CTRL(s2)
dma_wait:
    lw   t0, DMA_STATUS(s2)
    andi t0, t0, 2
    beq  t0, zero, dma_wait
    li   t0, 2
    sw   t0, DMA_STATUS(s2)
    jalr x0, 0(ra)

cmp_words:
    li   a3, 0
cmp_loop:
    beq  a2, zero, cmp_done
    lw   t0, 0(a0)
    lw   t1, 0(a1)
    beq  t0, t1, cmp_next
    addi a3, a3, 1
cmp_next:
    addi a0, a0, 4
    addi a1, a1, 4
    addi a2, a2, -1
    j    cmp_loop
cmp_done:
    jalr x0, 0(ra)
