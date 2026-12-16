`timescale 1ns / 1ps
// ============================================================
// Testbench : tb_control_unit
// Desc      : Self-checking test for control_unit.v.
//             Uses real machine code (checked with an assembler).
//             Covers all 12 instructions, unsupported
//             instructions (must be NOP) and valid = 0 (bubble).
//
// Checked vector (10 bits), left to right:
//   reg_write alu_src mem_read mem_write mem_to_reg branch
//   alu_op[1:0] uses_rs1 uses_rs2
// ============================================================
module tb_control_unit;

    reg  [31:0] instr;
    reg         valid;
    wire        reg_write, alu_src, mem_read, mem_write, mem_to_reg, branch;
    wire [1:0]  alu_op;
    wire        uses_rs1, uses_rs2;

    wire [9:0] ctrl = {reg_write, alu_src, mem_read, mem_write, mem_to_reg,
                       branch, alu_op, uses_rs1, uses_rs2};

    // Expected vectors from the D13 control table
    localparam [9:0] C_R   = 10'b1_0_0_0_0_0_10_1_1;
    localparam [9:0] C_I   = 10'b1_1_0_0_0_0_11_1_0;
    localparam [9:0] C_LW  = 10'b1_1_1_0_1_0_00_1_0;
    localparam [9:0] C_SW  = 10'b0_1_0_1_0_0_00_1_1;
    localparam [9:0] C_BR  = 10'b0_0_0_0_0_1_01_1_1;
    localparam [9:0] C_NOP = 10'b0_0_0_0_0_0_00_0_0;

    integer pass_count = 0;
    integer fail_count = 0;

    control_unit dut (
        .opcode(instr[6:0]), .funct3(instr[14:12]), .funct7(instr[31:25]),
        .valid(valid),
        .reg_write(reg_write), .alu_src(alu_src), .mem_read(mem_read),
        .mem_write(mem_write), .mem_to_reg(mem_to_reg), .branch(branch),
        .alu_op(alu_op), .uses_rs1(uses_rs1), .uses_rs2(uses_rs2)
    );

    task check;
        input [31:0]   t_instr;
        input          t_valid;
        input [9:0]    exp_ctrl;
        input [8*26:1] name;
        begin
            instr = t_instr; valid = t_valid;
            #10;
            if (ctrl === exp_ctrl) begin
                $display("PASS  %-26s ctrl=%b", name, ctrl);
                pass_count = pass_count + 1;
            end else begin
                $display("FAIL  %-26s ctrl=%b (expected %b)", name, ctrl, exp_ctrl);
                fail_count = fail_count + 1;
            end
        end
    endtask

    initial begin
        $display("------ Control unit test start ------");
        $display("ctrl = RegWr ALUSrc MemRd MemWr MemToReg Branch ALUOp[1:0] uses_rs1 uses_rs2");
        // ---- The 12 supported instructions ----
        check(32'h002081B3, 1, C_R,   "add x3,x1,x2");
        check(32'h402081B3, 1, C_R,   "sub x3,x1,x2");
        check(32'h0020C1B3, 1, C_R,   "xor x3,x1,x2");
        check(32'h0020E1B3, 1, C_R,   "or  x3,x1,x2");
        check(32'h0020F1B3, 1, C_R,   "and x3,x1,x2");
        check(32'h00100093, 1, C_I,   "addi x1,x0,1");
        check(32'h0F016113, 1, C_I,   "ori x2,x2,0xF0");
        check(32'hFFB0F093, 1, C_I,   "andi x1,x1,-5");
        check(32'h00852283, 1, C_LW,  "lw x5,8(x10)");
        check(32'h00652623, 1, C_SW,  "sw x6,12(x10)");
        check(32'h00208463, 1, C_BR,  "beq x1,x2,+8");
        check(32'hFE209CE3, 1, C_BR,  "bne x1,x2,-8");
        // ---- Unsupported: must be NOP ----
        check(32'h0010C093, 1, C_NOP, "xori (not supported)");
        check(32'h0020A1B3, 1, C_NOP, "slt (not supported)");
        check(32'h4020D1B3, 1, C_NOP, "sra (not supported)");
        check(32'h4020C1B3, 1, C_NOP, "xor with bad funct7");
        check(32'h00850283, 1, C_NOP, "lb (not supported)");
        check(32'h0020C463, 1, C_NOP, "blt (not supported)");
        check(32'h123450B7, 1, C_NOP, "lui (not supported)");
        check(32'h00000000, 1, C_NOP, "all zeros");
        // ---- Bubble: valid = 0 forces NOP ----
        check(32'h002081B3, 0, C_NOP, "add with valid=0");
        check(32'h00652623, 0, C_NOP, "sw with valid=0");
        $display("------ Control unit test end --------");
        $display("PASSED: %0d   FAILED: %0d", pass_count, fail_count);
        $finish;
    end

endmodule
