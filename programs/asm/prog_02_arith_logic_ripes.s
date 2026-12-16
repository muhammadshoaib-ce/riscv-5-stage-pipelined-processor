# ====================================================================
# Program 1 of 9: basic
# Basic mix: forwarding, SW/LW, load-use stall, taken BEQ and BNE
# ====================================================================

.text
    addi x1, x0, 5
    addi x2, x0, 10
    add  x3, x1, x2
    sub  x4, x2, x1
    addi x5, x0, 1024
    add  x5, x5, x5
    add  x5, x5, x5
    add  x5, x5, x5
    sw   x3, 0(x5)
    lw   x6, 0(x5)
    add  x7, x6, x1
    beq  x1, x1, L1
    addi x8, x0, 99
    addi x8, x0, 98
L1: addi x9, x0, 1
    bne  x9, x0, L2
    addi x10, x0, 77
L2:
end_loop:
    nop                        # last instruction: program ends here
