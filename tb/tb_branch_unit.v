`timescale 1ns / 1ps
// ============================================================
// Testbench : tb_branch_unit
// Desc      : Self-checking test for branch_unit.v.
//             Covers BEQ and BNE taken and not taken, non-branch
//             instructions, unsupported funct3, and target
//             addresses: forward, backward, the end loop, and
//             the B-type range limits (+4094, -4096).
// ============================================================
module tb_branch_unit;

    reg         branch, zero;
    reg  [2:0]  funct3;
    reg  [31:0] pc, imm;
    wire        branch_taken;
    wire [31:0] branch_target;

    integer pass_count = 0;
    integer fail_count = 0;

    branch_unit dut (
        .branch(branch), .funct3(funct3), .zero(zero),
        .pc(pc), .imm(imm),
        .branch_taken(branch_taken), .branch_target(branch_target)
    );

    task check;
        input          t_branch;
        input [2:0]    t_funct3;
        input          t_zero;
        input [31:0]   t_pc, t_imm;
        input          exp_taken;
        input [31:0]   exp_target;
        input [8*34:1] name;
        begin
            branch = t_branch; funct3 = t_funct3; zero = t_zero;
            pc = t_pc; imm = t_imm;
            #10;
            if (branch_taken === exp_taken && branch_target === exp_target) begin
                $display("PASS  %-34s taken=%b target=%h", name, branch_taken, branch_target);
                pass_count = pass_count + 1;
            end else begin
                $display("FAIL  %-34s taken=%b target=%h (expected %b, %h)",
                         name, branch_taken, branch_target, exp_taken, exp_target);
                fail_count = fail_count + 1;
            end
        end
    endtask

    initial begin
        $display("------ Branch unit test start ------");
        //    br f3     zero  pc          imm          taken  target
        // ---- BEQ ----
        check(1, 3'b000, 1,  32'h10, 32'h00000008, 1'b1, 32'h18, "BEQ equal -> taken");
        check(1, 3'b000, 0,  32'h10, 32'h00000008, 1'b0, 32'h18, "BEQ not equal -> not taken");
        // ---- BNE ----
        check(1, 3'b001, 0,  32'h10, 32'h00000008, 1'b1, 32'h18, "BNE not equal -> taken");
        check(1, 3'b001, 1,  32'h10, 32'h00000008, 1'b0, 32'h18, "BNE equal -> not taken");
        // ---- Not a branch instruction ----
        check(0, 3'b000, 1,  32'h10, 32'h00000008, 1'b0, 32'h18, "branch=0, zero=1 -> not taken");
        check(0, 3'b001, 0,  32'h10, 32'h00000008, 1'b0, 32'h18, "branch=0, BNE pattern -> no");
        check(0, 3'b000, 1,  32'h10, 32'h00000000, 1'b0, 32'h10, "bubble in EX -> not taken");
        // ---- funct3 not in our 12 instructions ----
        check(1, 3'b100, 1,  32'h10, 32'h00000008, 1'b0, 32'h18, "BLT pattern -> not taken");
        check(1, 3'b101, 0,  32'h10, 32'h00000008, 1'b0, 32'h18, "BGE pattern -> not taken");
        check(1, 3'b111, 1,  32'h10, 32'h00000008, 1'b0, 32'h18, "BGEU pattern -> not taken");
        // ---- Target address ----
        check(1, 3'b000, 1,  32'h00, 32'h00000010, 1'b1, 32'h10,  "Forward from PC=0");
        check(1, 3'b000, 1,  32'h20, 32'hFFFFFFF8, 1'b1, 32'h18,  "Backward -8 (loop)");
        check(1, 3'b000, 1,  32'h30, 32'hFFFFFFE8, 1'b1, 32'h18,  "Backward -24");
        check(1, 3'b000, 1,  32'h10, 32'h00000000, 1'b1, 32'h10,  "beq x0,x0,0 end loop");
        check(1, 3'b001, 1,  32'h2C, 32'hFFFFFFF4, 1'b0, 32'h20,  "Target valid when not taken");
        // ---- B-type range limits (D12) ----
        check(1, 3'b000, 1,  32'h1000, 32'h00000FFE, 1'b1, 32'h1FFE, "Max offset +4094");
        check(1, 3'b000, 1,  32'h1000, 32'hFFFFF000, 1'b1, 32'h0000, "Min offset -4096");
        check(1, 3'b000, 1,  32'h3FC,  32'h00000004, 1'b1, 32'h400,  "Past end of IMEM");
        $display("------ Branch unit test end --------");
        $display("PASSED: %0d   FAILED: %0d", pass_count, fail_count);
        $finish;
    end

endmodule
