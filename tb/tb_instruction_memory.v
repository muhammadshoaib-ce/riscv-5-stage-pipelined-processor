`timescale 1ns / 1ps
// ============================================================
// Testbench : tb_instruction_memory
// Desc      : Self-checking test for instruction_memory.v.
//             Loads test_imem.mem (5 instructions) and checks
//             each word, the NOP fill after the program, the
//             last word, and out-of-range addresses.
//
// test_imem.mem:
//   0x00  00100093  addi x1, x0, 1
//   0x04  00200113  addi x2, x0, 2
//   0x08  002081B3  add  x3, x1, x2
//   0x0C  402081B3  sub  x3, x1, x2
//   0x10  00000063  beq  x0, x0, 0   (end loop)
// ============================================================
module tb_instruction_memory;

    reg  [31:0] addr;
    wire [31:0] instr;

    integer pass_count = 0;
    integer fail_count = 0;

    instruction_memory #(.MEM_FILE("test_imem.mem")) dut (
        .addr(addr), .instr(instr)
    );

    task check;
        input [31:0]   t_addr;
        input [31:0]   exp_instr;
        input [8*28:1] name;
        begin
            addr = t_addr;
            #10;
            if (instr === exp_instr) begin
                $display("PASS  %-28s addr=%h instr=%h", name, addr, instr);
                pass_count = pass_count + 1;
            end else begin
                $display("FAIL  %-28s addr=%h instr=%h (expected %h)", name, addr, instr, exp_instr);
                fail_count = fail_count + 1;
            end
        end
    endtask

    initial begin
        $display("---- Instruction memory test start ----");
        check(32'h000, 32'h00100093, "0x00 addi x1,x0,1");
        check(32'h004, 32'h00200113, "0x04 addi x2,x0,2");
        check(32'h008, 32'h002081B3, "0x08 add x3,x1,x2");
        check(32'h00C, 32'h402081B3, "0x0C sub x3,x1,x2");
        check(32'h010, 32'h00000063, "0x10 beq x0,x0,0");
        check(32'h014, 32'h00000013, "0x14 after program -> NOP");
        check(32'h3FC, 32'h00000013, "0x3FC last word -> NOP");
        check(32'h400, 32'h00000013, "0x400 out of range -> NOP");
        check(32'h2000, 32'h00000013, "0x2000 (data area) -> NOP");
        check(32'h008, 32'h002081B3, "Back to 0x08 (combinational)");
        $display("---- Instruction memory test end ------");
        $display("PASSED: %0d   FAILED: %0d", pass_count, fail_count);
        $finish;
    end

endmodule
