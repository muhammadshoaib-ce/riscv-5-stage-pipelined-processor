# ====================================================================
# Program 7 of 9: load_use
# Load-use stall via rs1, rs2, store data, and no stall with a gap
# ====================================================================

.text
    addi x30, x0, 1024
    add  x30, x30, x30
    add  x30, x30, x30
    add  x30, x30, x30        # x30 = 0x2000 (data memory base)

    addi x1, x0, 40
    sw   x1, 0(x30)
    addi x2, x0, 2
    sw   x2, 4(x30)
    addi x15, x30, 4
    sw   x15, 16(x30)          # mem[4] = 0x2004 (an address)
    nop
    nop
    lw   x3, 0(x30)
    add  x4, x3, x2            # stall: rs1 from load
    lw   x5, 4(x30)
    add  x6, x1, x5            # stall: rs2 from load
    lw   x7, 0(x30)
    sw   x7, 8(x30)            # stall: store data from load
    lw   x8, 0(x30)
    nop                        # one instruction gap
    add  x9, x8, x8            # no stall, MEM/WB forwarding
    lw   x10, 0(x30)
    addi x11, x1, 1            # independent instruction after load
    add  x12, x10, x11         # no stall
    lw   x13, 16(x30)
    lw   x14, 0(x13)           # stall: load address comes from a load
    
end_loop:
    nop                        # last instruction: program ends here
