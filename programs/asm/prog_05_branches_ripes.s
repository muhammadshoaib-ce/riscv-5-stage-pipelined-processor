# ====================================================================
# Program 5 of 9: branches
# BEQ and BNE taken and not taken, backward loop of 5 iterations
# ====================================================================

.text
    addi x1, x0, 3
    addi x2, x0, 3
    addi x3, x0, 4
    nop
    nop
    beq  x1, x2, T1            # taken
    addi x10, x0, 1            # skipped
T1: bne  x1, x2, T2            # not taken
    addi x11, x0, 2            # runs
T2: bne  x1, x3, T3            # taken
    addi x12, x0, 3            # skipped
T3: beq  x1, x3, T4            # not taken
    addi x13, x0, 4            # runs
T4: addi x5, x0, 0
    addi x6, x0, 5
LP: addi x5, x5, 2
    addi x6, x6, -1
    bne  x6, x0, LP            # backward, taken 4 times
    
end_loop:
    nop                        # last instruction: program ends here
