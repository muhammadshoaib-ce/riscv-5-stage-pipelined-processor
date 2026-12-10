`timescale 1ns / 1ps
//==============================================================================
// Testbench : tb_riscv_top
// Tests     : riscv_pipeline_top (the whole 5-stage pipeline)
// Program   : Test program 1, written directly into instruction memory below,
//             so NO .mem file has to be added to the Vivado project.
//             The assembly source is in programs\asm\prog_01_basic.s
//
// What it covers:
//   - ADD, SUB, ADDI, SW, LW, BEQ, BNE
//   - EX/MEM and MEM/WB forwarding
//   - Load-use hazard (1 stall)
//   - Taken branches (2 flushes, wrong-path instructions must not write)
//
// Method    : Self checking. Runs until the end loop (beq x0, x0, 0) is taken,
//             then checks registers, data memory, stall count, flush count and
//             cycle count against C = N + 4 + S + 2B, and reports CPI.
//
// Note      : Vivado prints a warning that "program.mem" cannot be opened.
//             That is expected. instruction_memory fills itself with NOPs and
//             this testbench then writes the program in. The warning is safe.
//==============================================================================
module tb_riscv_top;

    //--------------------------------------------------------------------------
    // Expected values for test program 1
    //--------------------------------------------------------------------------
    parameter EXP_N = 15;   // instructions executed, including the end loop
    parameter EXP_S = 1;    // load-use stalls
    parameter EXP_B = 2;    // taken branches before the end loop

    reg clk = 1'b0;
    reg rst = 1'b1;

    riscv_pipeline_top dut (.clk(clk), .rst(rst));

    always #5 clk = ~clk;   // 10 ns period = 100 MHz

    integer cycle, c_total, stall_cnt, flush_cnt, pass_cnt, fail_cnt;
    reg     done;
    real    cpi;

    //--------------------------------------------------------------------------
    // Test program 1, machine code
    // Loaded at 1 ns, after instruction_memory has filled itself with NOPs
    // and before reset is released at 16 ns.
    //--------------------------------------------------------------------------
    initial begin
        #1;
        dut.u_instruction_memory.mem[0]  = 32'h00500093;  // addi x1, x0, 5
        dut.u_instruction_memory.mem[1]  = 32'h00a00113;  // addi x2, x0, 10
        dut.u_instruction_memory.mem[2]  = 32'h002081b3;  // add  x3, x1, x2   forward
        dut.u_instruction_memory.mem[3]  = 32'h40110233;  // sub  x4, x2, x1
        dut.u_instruction_memory.mem[4]  = 32'h40000293;  // addi x5, x0, 1024
        dut.u_instruction_memory.mem[5]  = 32'h005282b3;  // add  x5, x5, x5   2048
        dut.u_instruction_memory.mem[6]  = 32'h005282b3;  // add  x5, x5, x5   4096
        dut.u_instruction_memory.mem[7]  = 32'h005282b3;  // add  x5, x5, x5   8192 = 0x2000
        dut.u_instruction_memory.mem[8]  = 32'h0032a023;  // sw   x3, 0(x5)
        dut.u_instruction_memory.mem[9]  = 32'h0002a303;  // lw   x6, 0(x5)
        dut.u_instruction_memory.mem[10] = 32'h001303b3;  // add  x7, x6, x1   load-use stall
        dut.u_instruction_memory.mem[11] = 32'h00108663;  // beq  x1, x1, L1   taken
        dut.u_instruction_memory.mem[12] = 32'h06300413;  // addi x8, x0, 99   flushed
        dut.u_instruction_memory.mem[13] = 32'h06200413;  // addi x8, x0, 98   flushed
        dut.u_instruction_memory.mem[14] = 32'h00100493;  // L1: addi x9, x0, 1
        dut.u_instruction_memory.mem[15] = 32'h00049463;  // bne  x9, x0, L2   taken
        dut.u_instruction_memory.mem[16] = 32'h04d00513;  // addi x10, x0, 77  flushed
        dut.u_instruction_memory.mem[17] = 32'h00000063;  // L2: beq x0, x0, 0 end loop
    end

    //--------------------------------------------------------------------------
    // Compare one value against its expected value
    //--------------------------------------------------------------------------
    task check;
        input [8*16:1] name;
        input [31:0]   actual;
        input [31:0]   expected;
        begin
            if (actual === expected) begin
                pass_cnt = pass_cnt + 1;
                $display("PASS  %-16s = %0d", name, actual);
            end else begin
                fail_cnt = fail_cnt + 1;
                $display("FAIL  %-16s actual = %0d (0x%08h), expected = %0d (0x%08h)",
                         name, actual, actual, expected, expected);
            end
        end
    endtask

    //--------------------------------------------------------------------------
    // Run and check
    //--------------------------------------------------------------------------
    initial begin
        pass_cnt  = 0;
        fail_cnt  = 0;
        stall_cnt = 0;
        flush_cnt = 0;
        done      = 1'b0;
        cycle     = 1;

        repeat (2) @(posedge clk);
        #1 rst = 1'b0;

        // The end loop branches to itself, so ex_pc == branch_target marks the
        // end of the program. Every other branch jumps forward.
        while (!done && cycle < 10000) begin
            @(posedge clk);
            #1;
            cycle = cycle + 1;
            if (dut.stall)
                stall_cnt = stall_cnt + 1;
            if (dut.branch_taken) begin
                if (dut.ex_pc == dut.branch_target) begin
                    done    = 1'b1;
                    c_total = cycle + 2;    // it still needs MEM and WB
                end else begin
                    flush_cnt = flush_cnt + 1;
                end
            end
        end

        if (!done) begin
            $display("FAIL  TIMEOUT: end loop not reached within 10000 cycles");
            fail_cnt = fail_cnt + 1;
        end

        repeat (3) @(posedge clk);  // let the last instructions reach WB
        #1;

        $display("");
        $display("------------- Registers and data memory -------------");
        check("x0  (always 0)", dut.u_register_file.registers[0],  32'd0);
        check("x1",             dut.u_register_file.registers[1],  32'd5);
        check("x2",             dut.u_register_file.registers[2],  32'd10);
        check("x3  (add)",      dut.u_register_file.registers[3],  32'd15);
        check("x4  (sub)",      dut.u_register_file.registers[4],  32'd5);
        check("x5  (base)",     dut.u_register_file.registers[5],  32'd8192);
        check("x6  (lw)",       dut.u_register_file.registers[6],  32'd15);
        check("x7  (load-use)", dut.u_register_file.registers[7],  32'd20);
        check("x8  (flushed)",  dut.u_register_file.registers[8],  32'd0);
        check("x9",             dut.u_register_file.registers[9],  32'd1);
        check("x10 (flushed)",  dut.u_register_file.registers[10], 32'd0);
        check("mem[0x2000]",    dut.u_data_memory.mem[0],          32'd15);

        $display("");
        $display("------------- Hazards and cycle count ---------------");
        check("stalls S",  stall_cnt, EXP_S);
        check("flushes B", flush_cnt, EXP_B);
        check("cycles C",  c_total,   EXP_N + 4 + EXP_S + 2*EXP_B);

        cpi = c_total * 1.0 / EXP_N;
        $display("");
        $display("Performance: N = %0d, S = %0d, B = %0d, C = %0d",
                 EXP_N, stall_cnt, flush_cnt, c_total);
        $display("             C = N + 4 + S + 2B = %0d + 4 + %0d + %0d = %0d",
                 EXP_N, stall_cnt, 2*flush_cnt, EXP_N + 4 + stall_cnt + 2*flush_cnt);
        $display("             CPI = C / N = %0d / %0d = %f", c_total, EXP_N, cpi);
        $display("");
        $display("PASSED: %0d  FAILED: %0d", pass_cnt, fail_cnt);
        $finish;
    end

endmodule
