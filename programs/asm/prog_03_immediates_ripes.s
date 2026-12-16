# ====================================================================
# Program 3 of 9: immediates
# ADDI, ANDI, ORI with positive and negative immediates, write to x0
# ====================================================================

.text
    addi x1, x0, 100
    addi x2, x0, -1            # must be ADD, not SUB (D8)
    addi x3, x0, -2048
    addi x4, x0, 2047
    nop
    nop
    andi x5, x2, 240           # 0xF0
    ori  x6, x0, 1365          # 0x555
    andi x7, x1, -1            # 100
    ori  x8, x1, -16           # 0xFFFFFFF4
    addi x9, x1, -100          # 0
    addi x0, x0, 5             # write to x0 must be ignored
    add  x10, x0, x0           # 0
    andi x11, x4, 255          # 0xFF
    ori  x12, x3, 7            # 0xFFFFF807
    
end_loop:
    nop                        # last instruction: program ends here
