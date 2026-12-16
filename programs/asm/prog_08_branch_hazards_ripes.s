# ====================================================================
# Program 8 of 9: branch_hazards
# Branches that depend on ALU results and loads, wrong-path branch
# ====================================================================

.text
    addi x30, x0, 1024
    add  x30, x30, x30
    add  x30, x30, x30
    add  x30, x30, x30        # x30 = 0x2000 (data memory base)

    sw   x0, 0(x30)            # mem[0] = 0
    addi x1, x0, 5
    addi x2, x0, 5
    beq  x1, x2, A             # x2 EX/MEM, x1 MEM/WB: taken
    addi x10, x0, 1            # flushed
A:  addi x3, x0, 7
    bne  x3, x0, B             # x3 forwarded: taken
    addi x11, x0, 1            # flushed
B:  lw   x4, 0(x30)
    beq  x4, x0, C             # load-use stall, then taken
    addi x12, x0, 1            # flushed
C:  addi x5, x0, 9
    sw   x5, 0(x30)
    lw   x6, 0(x30)
    bne  x6, x5, D             # load-use stall, equal, not taken
    addi x13, x0, 1            # runs
D:  sub  x7, x6, x5
    beq  x7, x0, E             # forwarded zero: taken
    addi x14, x0, 1            # flushed
E:  beq  x0, x0, G             # taken
    beq  x0, x0, H             # wrong path, must never execute
    addi x15, x0, 1            # wrong path
G:  addi x16, x0, 6            # must run
H:  addi x17, x0, 7            # runs
    
end_loop:
    nop                        # last instruction: program ends here
