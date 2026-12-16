`timescale 1ns / 1ps
// ============================================================
// Testbench : tb_program_counter
// Desc      : Self-checking test for program_counter.v.
//             Covers reset, normal PC+4 counting, stall (hold),
//             branch load, branch during stall, and reset again.
// ============================================================
module tb_program_counter;

    reg         clk, rst, pc_en;
    reg  [31:0] pc_next;
    wire [31:0] pc;

    integer pass_count = 0;
    integer fail_count = 0;

    program_counter dut (
        .clk(clk), .rst(rst), .pc_en(pc_en),
        .pc_next(pc_next), .pc(pc)
    );

    always #5 clk = ~clk;

    // In this test the "top" mux is just PC + 4 unless we override it
    task step;
        input          t_en;
        input [31:0]   t_next;
        input [31:0]   exp_pc;
        input [8*26:1] name;
        begin
            pc_en = t_en; pc_next = t_next;
            @(posedge clk); #1;
            if (pc === exp_pc) begin
                $display("PASS  %-26s pc=%h", name, pc);
                pass_count = pass_count + 1;
            end else begin
                $display("FAIL  %-26s pc=%h (expected %h)", name, pc, exp_pc);
                fail_count = fail_count + 1;
            end
        end
    endtask

    initial begin
        clk = 0; rst = 1; pc_en = 1; pc_next = 32'h0000_0100;
        @(posedge clk); @(posedge clk); #1;
        $display("------ Program counter test start ------");
        if (pc === 32'd0) begin
            $display("PASS  %-26s pc=%h", "Reset -> 0 (ignores pc_next)", pc);
            pass_count = pass_count + 1;
        end else begin
            $display("FAIL  %-26s pc=%h", "Reset -> 0 (ignores pc_next)", pc);
            fail_count = fail_count + 1;
        end
        rst = 0;

        step(1, pc + 4, 32'h04, "Count 0 -> 4");
        step(1, pc + 4, 32'h08, "Count 4 -> 8");
        step(1, pc + 4, 32'h0C, "Count 8 -> C");
        step(0, pc + 4, 32'h0C, "Stall: hold at C");
        step(0, pc + 4, 32'h0C, "Stall 2nd cycle: hold");
        step(1, pc + 4, 32'h10, "Resume C -> 10");
        step(1, 32'h04, 32'h04, "Branch back to 4");
        step(1, pc + 4, 32'h08, "Count after branch");
        step(1, 32'h3FC, 32'h3FC, "Branch forward to 0x3FC");
        step(0, 32'h40, 32'h3FC, "pc_en=0 blocks pc_next");

        rst = 1;
        step(1, 32'h80, 32'h00, "Reset again -> 0");
        rst = 0;

        $display("------ Program counter test end --------");
        $display("PASSED: %0d   FAILED: %0d", pass_count, fail_count);
        $finish;
    end

endmodule
