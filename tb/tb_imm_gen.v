`timescale 1ns / 1ps
// ============================================================
// Testbench : tb_imm_gen
// Desc      : Self-checking test for imm_gen.v.
//             Uses real machine code (can be checked in RARS/Ripes).
//             Covers I, S, B formats, positive and negative values,
//             range limits, and R-type / unknown opcodes.
// ============================================================
module tb_imm_gen;

    reg  [31:0] instr;
    wire [31:0] imm;

    integer pass_count = 0;
    integer fail_count = 0;

    imm_gen dut (.instr(instr), .imm(imm));

    task check;
        input [31:0]   t_instr;
        input [31:0]   exp_imm;
        input [8*28:1] name;
        begin
            instr = t_instr;
            #10;
            if (imm === exp_imm) begin
                $display("PASS  %-28s instr=%h imm=%h", name, instr, imm);
                pass_count = pass_count + 1;
            end else begin
                $display("FAIL  %-28s instr=%h imm=%h (expected %h)", name, instr, imm, exp_imm);
                fail_count = fail_count + 1;
            end
        end
    endtask

    initial begin
        $display("------ Immediate generator test start ------");
        //     machine code   expected imm   assembly
        // I-type ALU
        check(32'h00100093, 32'h00000001, "addi x1,x0,1");
        check(32'hFFF00093, 32'hFFFFFFFF, "addi x1,x0,-1");
        check(32'h7FF00093, 32'h000007FF, "addi x1,x0,2047 (max)");
        check(32'h80000093, 32'hFFFFF800, "addi x1,x0,-2048 (min)");
        check(32'hFFB0F093, 32'hFFFFFFFB, "andi x1,x1,-5");
        check(32'h0F016113, 32'h000000F0, "ori x2,x2,0xF0");
        // Load
        check(32'h00852283, 32'h00000008, "lw x5,8(x10)");
        check(32'hFFC52283, 32'hFFFFFFFC, "lw x5,-4(x10)");
        // Store
        check(32'h00652623, 32'h0000000C, "sw x6,12(x10)");
        check(32'hFE652C23, 32'hFFFFFFF8, "sw x6,-8(x10)");
        check(32'h7E652FA3, 32'h000007FF, "sw x6,2047(x10)");
        // Branch
        check(32'h00208463, 32'h00000008, "beq x1,x2,+8");
        check(32'hFE209CE3, 32'hFFFFFFF8, "bne x1,x2,-8");
        check(32'h00000063, 32'h00000000, "beq x0,x0,0 (end loop)");
        check(32'h7E000FE3, 32'h00000FFE, "beq +4094 (max)");
        check(32'h80000063, 32'hFFFFF000, "beq -4096 (min)");
        // No immediate
        check(32'h002081B3, 32'h00000000, "add x3,x1,x2 (R-type)");
        check(32'h123450B7, 32'h00000000, "lui (unsupported)");
        $display("------ Immediate generator test end --------");
        $display("PASSED: %0d   FAILED: %0d", pass_count, fail_count);
        $finish;
    end

endmodule
