# ====================================================================
# Program 9 of 9: full_program
# Fill an array in a loop, sum it in a loop, store the sum
# ====================================================================

.text
    addi x30, x0, 1024
    add  x30, x30, x30
    add  x30, x30, x30
    add  x30, x30, x30        # x30 = 0x2000 (data memory base)

    addi x1, x0, 0             # i
    addi x2, x0, 0             # value
    addi x3, x0, 8             # count
    add  x4, x30, x0           # pointer
FL: sw   x2, 0(x4)
    addi x2, x2, 3
    addi x4, x4, 4
    addi x1, x1, 1
    bne  x1, x3, FL
    add  x4, x30, x0
    addi x1, x0, 0
    addi x5, x0, 0             # sum
SL: lw   x6, 0(x4)
    add  x5, x5, x6            # load-use stall every iteration
    addi x4, x4, 4
    addi x1, x1, 1
    bne  x1, x3, SL
    sw   x5, 32(x30)           # sum = 84
    lw   x7, 32(x30)
    
end_loop:
    nop                        # last instruction: program ends here
