`timescale 1ns / 1ps
// ============================================================
// Testbench : tb_alu_control
// Desc      : Self-checking test for alu_control.v.
//             Covers all 12 instructions plus the ADDI
//             negative-immediate case and unsupported codes.
// ============================================================
module tb_alu_control;

    reg  [1:0] alu_op;
    reg  [2:0] funct3;
    reg        funct7_5;
    wire [3:0] alu_ctrl;

    integer pass_count = 0;
    integer fail_count = 0;

    alu_control dut (
        .alu_op(alu_op), .funct3(funct3), .funct7_5(funct7_5),
        .alu_ctrl(alu_ctrl)
    );

    task check;
        input [1:0]    t_op;
        input [2:0]    t_f3;
        input          t_f7;
        input [3:0]    exp_ctrl;
        input [8*28:1] name;
        begin
            alu_op = t_op; funct3 = t_f3; funct7_5 = t_f7;
            #10;
            if (alu_ctrl === exp_ctrl) begin
                $display("PASS  %-28s alu_ctrl=%b", name, alu_ctrl);
                pass_count = pass_count + 1;
            end else begin
                $display("FAIL  %-28s alu_ctrl=%b (expected %b)", name, alu_ctrl, exp_ctrl);
                fail_count = fail_count + 1;
            end
        end
    endtask

    initial begin
        $display("------ ALU control test start ------");
        //     ALUOp  funct3  f7_5  expected  name
        check(2'b00, 3'b010, 1'b0, 4'b0010, "LW  -> ADD");
        check(2'b00, 3'b010, 1'b0, 4'b0010, "SW  -> ADD");
        check(2'b01, 3'b000, 1'b0, 4'b0110, "BEQ -> SUB");
        check(2'b01, 3'b001, 1'b0, 4'b0110, "BNE -> SUB");
        check(2'b10, 3'b000, 1'b0, 4'b0010, "ADD -> ADD");
        check(2'b10, 3'b000, 1'b1, 4'b0110, "SUB -> SUB");
        check(2'b10, 3'b100, 1'b0, 4'b0011, "XOR -> XOR");
        check(2'b10, 3'b110, 1'b0, 4'b0001, "OR  -> OR");
        check(2'b10, 3'b111, 1'b0, 4'b0000, "AND -> AND");
        check(2'b11, 3'b000, 1'b0, 4'b0010, "ADDI positive imm -> ADD");
        check(2'b11, 3'b000, 1'b1, 4'b0010, "ADDI negative imm -> ADD");
        check(2'b11, 3'b110, 1'b0, 4'b0001, "ORI  -> OR");
        check(2'b11, 3'b111, 1'b1, 4'b0000, "ANDI -> AND");
        check(2'b10, 3'b001, 1'b0, 4'b1111, "R-type unsupported (SLL)");
        check(2'b11, 3'b100, 1'b0, 4'b1111, "I-type unsupported (XORI)");
        $display("------ ALU control test end --------");
        $display("PASSED: %0d   FAILED: %0d", pass_count, fail_count);
        $finish;
    end

endmodule
