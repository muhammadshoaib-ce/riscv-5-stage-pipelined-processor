# ====================================================================
# Program 4 of 9: memory
# SW and LW: several offsets, back-to-back, negative value, unwritten word
# ====================================================================

.text
    addi x30, x0, 1024
    add  x30, x30, x30
    add  x30, x30, x30
    add  x30, x30, x30        # x30 = 0x2000 (data memory base)

    addi x1, x0, 11
    addi x2, x0, 22
    addi x3, x0, 33
    sw   x1, 0(x30)
    sw   x2, 4(x30)
    sw   x3, 8(x30)
    sw   x1, 60(x30)           # last word of the checked range
    nop
    nop
    lw   x4, 0(x30)
    lw   x5, 4(x30)
    lw   x6, 8(x30)
    lw   x7, 60(x30)
    sw   x4, 12(x30)           # store a loaded value
    lw   x8, 12(x30)
    lw   x9, 16(x30)           # never written, must read 0
    addi x10, x0, -5
    sw   x10, 20(x30)          # store data from the instruction just before
    lw   x11, 20(x30)          # load right after store, same address
    
end_loop:
    nop                        # last instruction: program ends here
