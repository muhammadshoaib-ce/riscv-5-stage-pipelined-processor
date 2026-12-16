# ====================================================================
# Program 6 of 9: forwarding
# EX/MEM and MEM/WB forwarding, priority, x0 never forwarded, store data
# ====================================================================

.text
    addi x30, x0, 1024
    add  x30, x30, x30
    add  x30, x30, x30
    add  x30, x30, x30        # x30 = 0x2000 (data memory base)

    addi x1, x0, 1
    add  x2, x1, x1            # EX/MEM to rs1 and rs2
    add  x3, x2, x1            # x2 EX/MEM, x1 MEM/WB
    add  x4, x3, x2            # x3 EX/MEM, x2 MEM/WB
    add  x5, x4, x4            # both operands EX/MEM
    addi x7, x0, 1
    addi x7, x0, 2             # x7 written twice in a row
    add  x8, x7, x0            # must see 2 (EX/MEM wins over MEM/WB)
    addi x0, x0, 50            # tries to write x0
    add  x9, x0, x1            # x0 must still be 0
    addi x10, x0, 7
    nop
    add  x11, x1, x10          # x10 from MEM/WB into rs2
    addi x12, x0, 99
    sw   x12, 0(x30)           # store data forwarded from EX/MEM
    lw   x13, 0(x30)
    addi x14, x0, 5
    sw   x14, 4(x30)           # base x30 untouched, data x14 forwarded
    sw   x14, 8(x30)           # data x14 now from MEM/WB
    
end_loop:
    nop                        # last instruction: program ends here
