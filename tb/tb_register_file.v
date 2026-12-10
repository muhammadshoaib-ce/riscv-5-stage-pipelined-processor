`timescale 1ns / 1ps
// ============================================================
// Testbench : tb_register_file
// Desc      : Self-checking test for register_file.v.
//             Covers reset, write/read, x0 rules, two read
//             ports at once, overwrite, and the WB-to-ID bypass.
// ============================================================
module tb_register_file;

    reg         clk, rst, reg_write;
    reg  [4:0]  rs1, rs2, rd;
    reg  [31:0] write_data;
    wire [31:0] read_data1, read_data2;

    integer pass_count = 0;
    integer fail_count = 0;

    register_file dut (
        .clk(clk), .rst(rst), .reg_write(reg_write),
        .rs1(rs1), .rs2(rs2), .rd(rd), .write_data(write_data),
        .read_data1(read_data1), .read_data2(read_data2)
    );

    always #5 clk = ~clk;   // 10 ns clock, rising edges at 5, 15, 25 ...

    // Write one register on the next rising edge, then turn write off
    task write_reg;
        input [4:0]  t_rd;
        input [31:0] t_data;
        begin
            reg_write = 1; rd = t_rd; write_data = t_data;
            @(posedge clk); #1;
            reg_write = 0; rd = 0; write_data = 0;
        end
    endtask

    // Set read addresses, wait (no clock edge), compare both ports
    task check_read;
        input [4:0]    t_rs1, t_rs2;
        input [31:0]   exp1, exp2;
        input [8*30:1] name;
        begin
            rs1 = t_rs1; rs2 = t_rs2;
            #2;
            if (read_data1 === exp1 && read_data2 === exp2) begin
                $display("PASS  %-30s rd1=%h rd2=%h", name, read_data1, read_data2);
                pass_count = pass_count + 1;
            end else begin
                $display("FAIL  %-30s rd1=%h rd2=%h (expected %h, %h)",
                         name, read_data1, read_data2, exp1, exp2);
                fail_count = fail_count + 1;
            end
        end
    endtask

    initial begin
        clk = 0; rst = 1; reg_write = 0;
        rs1 = 0; rs2 = 0; rd = 0; write_data = 0;
        @(posedge clk); @(posedge clk); #1;   // reset held for 2 cycles (D15)
        rst = 0;

        $display("---- Register file test start ----");
        check_read(5'd1, 5'd31, 32'd0, 32'd0, "After reset x1, x31 = 0");

        write_reg(5'd5, 32'h000000AA);
        check_read(5'd5, 5'd0, 32'h000000AA, 32'd0, "Write/read x5");

        write_reg(5'd0, 32'hFFFFFFFF);
        check_read(5'd0, 5'd0, 32'd0, 32'd0, "Write to x0 ignored");

        write_reg(5'd31, 32'hDEADBEEF);
        check_read(5'd0, 5'd31, 32'd0, 32'hDEADBEEF, "Write x31, read on port 2");
        check_read(5'd5, 5'd31, 32'h000000AA, 32'hDEADBEEF, "Both ports at once");

        write_reg(5'd5, 32'h12345678);
        check_read(5'd5, 5'd5, 32'h12345678, 32'h12345678, "Overwrite x5, same on both");

        // ---- Bypass tests: checked BEFORE the clock edge ----
        reg_write = 1; rd = 5'd7; write_data = 32'hCAFE0007;
        check_read(5'd7, 5'd7, 32'hCAFE0007, 32'hCAFE0007, "Bypass x7 before edge");
        @(posedge clk); #1;
        reg_write = 0; rd = 0; write_data = 0;
        check_read(5'd7, 5'd0, 32'hCAFE0007, 32'd0, "x7 stored after edge");

        reg_write = 0; rd = 5'd5; write_data = 32'h99999999;
        check_read(5'd5, 5'd0, 32'h12345678, 32'd0, "No bypass when reg_write=0");

        reg_write = 1; rd = 5'd0; write_data = 32'h99999999;
        check_read(5'd0, 5'd0, 32'd0, 32'd0, "No bypass for x0");

        reg_write = 1; rd = 5'd9; write_data = 32'h99999999;
        check_read(5'd5, 5'd31, 32'h12345678, 32'hDEADBEEF, "No bypass for other regs");
        reg_write = 0; rd = 0; write_data = 0;

        // ---- Reset again ----
        rst = 1; @(posedge clk); #1; rst = 0;
        check_read(5'd5, 5'd31, 32'd0, 32'd0, "Second reset clears x5, x31");

        $display("---- Register file test end ------");
        $display("PASSED: %0d   FAILED: %0d", pass_count, fail_count);
        $finish;
    end

endmodule
