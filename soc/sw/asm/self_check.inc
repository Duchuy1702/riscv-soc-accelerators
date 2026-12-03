self_check:
    lw   t0, D_NOUT(zero)
    li   t1, GOLD_BASE
    li   t2, OUT_BASE
    li   t5, 0
chk_loop:
    beq  t0, zero, chk_done
    lw   a3, 0(t1)
    lw   a4, 0(t2)
    beq  a3, a4, chk_next
    addi t5, t5, 1
chk_next:
    addi t1, t1, 4
    addi t2, t2, 4
    addi t0, t0, -1
    j    chk_loop
chk_done:
    li   t0, ST_PASS
    beq  t5, zero, chk_report
    li   t0, ST_FAIL
chk_report:
    sw   t0, LED_OUT(gp)
halt:
    j    halt
