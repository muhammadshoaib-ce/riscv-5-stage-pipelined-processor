`timescale 1ns / 1ps
// ============================================================
// Testbench : tb_alu
// Desc      : Self-checking test for alu.v.
//             Prints PASS/FAIL for each case and a summary.
// ============================================================
module tb_alu;

    reg  [31:0] a, b;
    reg  [3:0]  alu_ctrl;
    wire [31:0] result;
    wire        zero;

    integer pass_count = 0;
    integer fail_count = 0;

    alu dut (
        .a(a), .b(b), .alu_ctrl(alu_ctrl),
        .result(result), .zero(zero)
    );

    // Apply inputs, wait, compare with expected values
    task check;
        input [31:0]  t_a, t_b;
        input [3:0]   t_ctrl;
        input [31:0]  exp_result;
        input         exp_zero;
        input [8*24:1] name;
        begin
            a = t_a; b = t_b; alu_ctrl = t_ctrl;
            #10;
            if (result === exp_result && zero === exp_zero) begin
                $display("PASS  %-24s result=%h zero=%b", name, result, zero);
                pass_count = pass_count + 1;
            end else begin
                $display("FAIL  %-24s result=%h zero=%b  (expected %h, %b)",
                         name, result, zero, exp_result, exp_zero);
                fail_count = fail_count + 1;
            end
        end
    endtask

    initial begin
        $display("---------- ALU test start ----------");
        //     a             b             ctrl     expected      zero  name
        check(32'd10,       32'd20,       4'b0010, 32'd30,       1'b0, "ADD 10+20");
        check(32'd5,        32'hFFFFFFFD, 4'b0010, 32'd2,        1'b0, "ADD 5+(-3)");
        check(32'hFFFFFFFF, 32'd1,        4'b0010, 32'd0,        1'b1, "ADD overflow wrap");
        check(32'd20,       32'd5,        4'b0110, 32'd15,       1'b0, "SUB 20-5");
        check(32'd5,        32'd20,       4'b0110, 32'hFFFFFFF1, 1'b0, "SUB 5-20 negative");
        check(32'd77,       32'd77,       4'b0110, 32'd0,        1'b1, "SUB equal (BEQ)");
        check(32'hF0F0F0F0, 32'h0FF00FF0, 4'b0000, 32'h00F000F0, 1'b0, "AND");
        check(32'hAAAA0000, 32'h00005555, 4'b0000, 32'd0,        1'b1, "AND no overlap");
        check(32'hF0F0F0F0, 32'h0FF00FF0, 4'b0001, 32'hFFF0FFF0, 1'b0, "OR");
        check(32'hF0F0F0F0, 32'h0FF00FF0, 4'b0011, 32'hFF00FF00, 1'b0, "XOR");
        check(32'h12345678, 32'h12345678, 4'b0011, 32'd0,        1'b1, "XOR same");
        check(32'h12345678, 32'h11111111, 4'b1111, 32'd0,        1'b1, "Invalid code -> 0");
        $display("---------- ALU test end ------------");
        $display("PASSED: %0d   FAILED: %0d", pass_count, fail_count);
        $finish;
    end

endmodule
