    .text
    .globl _start
_start:
    li   t0, 0x40000000
    li   t1, 0x40000004
loop:
    lw   t2, 0(t0)
    sw   t2, 0(t1)
    jal  x0, loop
