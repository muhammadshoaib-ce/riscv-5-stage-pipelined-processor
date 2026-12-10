`timescale 1ns / 1ps
// ============================================================
// Testbench : tb_data_memory
// Desc      : Self-checking test for data_memory.v.
//             Covers initial zero, write/read, first and last
//             word, overwrite, mem_read = 0, write timing
//             (value appears only after the clock edge),
//             out-of-range read and write.
// ============================================================
module tb_data_memory;

    reg         clk, mem_read, mem_write;
    reg  [31:0] addr, write_data;
    wire [31:0] read_data;

    integer pass_count = 0;
    integer fail_count = 0;

    data_memory dut (
        .clk(clk), .mem_read(mem_read), .mem_write(mem_write),
        .addr(addr), .write_data(write_data), .read_data(read_data)
    );

    always #5 clk = ~clk;

    // SW: write one word on the next rising edge
    task store;
        input [31:0] t_addr, t_data;
        begin
            mem_read = 0; mem_write = 1; addr = t_addr; write_data = t_data;
            @(posedge clk); #1;
            mem_write = 0; write_data = 0;
        end
    endtask

    // LW: set address, wait (no clock), compare
    task load_check;
        input          t_read;
        input [31:0]   t_addr, exp_data;
        input [8*30:1] name;
        begin
            mem_write = 0; mem_read = t_read; addr = t_addr;
            #2;
            if (read_data === exp_data) begin
                $display("PASS  %-30s addr=%h data=%h", name, addr, read_data);
                pass_count = pass_count + 1;
            end else begin
                $display("FAIL  %-30s addr=%h data=%h (expected %h)", name, addr, read_data, exp_data);
                fail_count = fail_count + 1;
            end
        end
    endtask

    initial begin
        clk = 0; mem_read = 0; mem_write = 0; addr = 32'h2000; write_data = 0;
        @(posedge clk); #1;
        $display("------ Data memory test start ------");

        load_check(1, 32'h2000, 32'h00000000, "Initial value is 0");

        store(32'h2000, 32'h11111111);
        load_check(1, 32'h2000, 32'h11111111, "SW/LW first word 0x2000");

        store(32'h2004, 32'hDEADBEEF);
        load_check(1, 32'h2004, 32'hDEADBEEF, "SW/LW 0x2004");
        load_check(1, 32'h2000, 32'h11111111, "0x2000 not changed");

        store(32'h23FC, 32'hCAFEBABE);
        load_check(1, 32'h23FC, 32'hCAFEBABE, "SW/LW last word 0x23FC");

        store(32'h2004, 32'h12345678);
        load_check(1, 32'h2004, 32'h12345678, "Overwrite 0x2004");

        load_check(0, 32'h2004, 32'h00000000, "mem_read=0 gives 0");

        // Write timing: value must NOT appear before the edge
        mem_read = 1; mem_write = 1; addr = 32'h2008; write_data = 32'hAAAA5555;
        #2;
        if (read_data === 32'd0) begin
            $display("PASS  %-30s addr=%h data=%h", "Before edge: still old value", addr, read_data);
            pass_count = pass_count + 1;
        end else begin
            $display("FAIL  %-30s data=%h", "Before edge: still old value", read_data);
            fail_count = fail_count + 1;
        end
        @(posedge clk); #1; mem_write = 0;
        load_check(1, 32'h2008, 32'hAAAA5555, "After edge: new value");

        // Out of range
        load_check(1, 32'h1FFC, 32'h00000000, "Read below range 0x1FFC");
        load_check(1, 32'h2400, 32'h00000000, "Read above range 0x2400");
        store(32'h2400, 32'hFFFFFFFF);
        load_check(1, 32'h2000, 32'h11111111, "Write 0x2400 ignored (no wrap)");
        store(32'h0000, 32'hFFFFFFFF);
        load_check(1, 32'h2000, 32'h11111111, "Write 0x0000 ignored");

        $display("------ Data memory test end --------");
        $display("PASSED: %0d   FAILED: %0d", pass_count, fail_count);
        $finish;
    end

endmodule
