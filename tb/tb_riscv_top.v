`timescale 1ns / 1ps
//==============================================================================
// Testbench : tb_riscv_top
// Tests     : riscv_pipeline_top (the whole 5-stage pipeline), 9 test programs
// Programs  : Machine code is written straight into instruction memory by this
//             file, so NO .mem file has to be added to the Vivado project.
//             The assembly source of every program is in riscv_test_programs.s
//
//   Test 1  basic            forwarding, SW/LW, load-use stall, BEQ, BNE
//   Test 2  arith_logic      ADD, SUB, AND, OR, XOR (no hazards)
//   Test 3  immediates       ADDI, ANDI, ORI, negative immediates, x0 write
//   Test 4  memory           SW, LW, offsets, back-to-back, unwritten word
//   Test 5  branches         BEQ, BNE taken and not taken, backward loop
//   Test 6  forwarding       EX/MEM, MEM/WB, priority, x0, store data
//   Test 7  load_use         stall on rs1, rs2, store data, no stall with a gap
//   Test 8  branch_hazards   branch after ALU and load, wrong-path branch
//   Test 9  full_program     fill an array, sum it, store the sum
//
// Method    : Self checking. For every test: reset, load program, run until the
//             end loop (beq x0,x0,0) is taken, then compare ALL 32 registers,
//             16 data memory words, the stall count S, the flush count B and
//             the cycle count C against the expected values.
//             Expected values come from an independent instruction-set model
//             (not from this design). Cycle rule: C = N + 4 + S + 2B.
//             N counts the end loop instruction once. B counts taken branches
//             before the end loop.
//
// Note      : Vivado prints a warning that "program.mem" cannot be opened.
//             That is expected and safe: instruction_memory fills itself with
//             NOPs and this testbench then writes the program in.
//==============================================================================
module tb_riscv_top;

    localparam NOP = 32'h00000013;

    reg clk = 1'b0;
    reg rst = 1'b1;

    riscv_pipeline_top dut (.clk(clk), .rst(rst));

    always #5 clk = ~clk;   // 10 ns period = 100 MHz

    // Program and expected results of the test that is running
    reg [31:0] prog    [0:255];
    reg [31:0] exp_reg [0:31];
    reg [31:0] exp_mem [0:15];     // data memory words 0x2000 to 0x203C
    integer    prog_len, exp_n, exp_s, exp_b;

    // Measured results
    integer cycle, c_total, stall_cnt, flush_cnt, retired;
    reg [31:0] exp_watch;          // registers written by flushed instructions
    reg     done;
    real    cpi;

    // Summary
    integer tests_pass, tests_fail, errors, total_n, total_c, i;

    //--------------------------------------------------------------------------
    // Test data: program (machine code) and expected results
    //--------------------------------------------------------------------------
    task load_test1;   // Basic mix: forwarding, SW/LW, load-use stall, taken BEQ and BNE
    begin
        prog_len = 18;
        exp_n = 15; exp_s = 1; exp_b = 2;
        prog[0] = 32'h00500093;
        prog[1] = 32'h00a00113;
        prog[2] = 32'h002081b3;
        prog[3] = 32'h40110233;
        prog[4] = 32'h40000293;
        prog[5] = 32'h005282b3;
        prog[6] = 32'h005282b3;
        prog[7] = 32'h005282b3;
        prog[8] = 32'h0032a023;
        prog[9] = 32'h0002a303;
        prog[10] = 32'h001303b3;
        prog[11] = 32'h00108663;
        prog[12] = 32'h06300413;
        prog[13] = 32'h06200413;
        prog[14] = 32'h00100493;
        prog[15] = 32'h00049463;
        prog[16] = 32'h04d00513;
        prog[17] = 32'h00000063;
        exp_reg[1] = 32'h00000005;
        exp_reg[2] = 32'h0000000a;
        exp_reg[3] = 32'h0000000f;
        exp_reg[4] = 32'h00000005;
        exp_reg[5] = 32'h00002000;
        exp_reg[6] = 32'h0000000f;
        exp_reg[7] = 32'h00000014;
        exp_reg[9] = 32'h00000001;
        exp_mem[0] = 32'h0000000f;
    end
    endtask

    task load_test2;   // ADD, SUB, AND, OR, XOR with no hazards (NOPs between dependent steps)
    begin
        prog_len = 17;
        exp_n = 17; exp_s = 0; exp_b = 0;
        prog[0] = 32'h00c00093;
        prog[1] = 32'h00a00113;
        prog[2] = 32'h00000013;
        prog[3] = 32'h00000013;
        prog[4] = 32'h002081b3;
        prog[5] = 32'h40208233;
        prog[6] = 32'h401102b3;
        prog[7] = 32'h0020f333;
        prog[8] = 32'h0020e3b3;
        prog[9] = 32'h0020c433;
        prog[10] = 32'h401004b3;
        prog[11] = 32'h00208033;
        prog[12] = 32'h00000533;
        prog[13] = 32'h0010c5b3;
        prog[14] = 32'h0022e633;
        prog[15] = 32'h0012f6b3;
        prog[16] = 32'h00000063;
        exp_reg[1] = 32'h0000000c;
        exp_reg[2] = 32'h0000000a;
        exp_reg[3] = 32'h00000016;
        exp_reg[4] = 32'h00000002;
        exp_reg[5] = 32'hfffffffe;
        exp_reg[6] = 32'h00000008;
        exp_reg[7] = 32'h0000000e;
        exp_reg[8] = 32'h00000006;
        exp_reg[9] = 32'hfffffff4;
        exp_reg[12] = 32'hfffffffe;
        exp_reg[13] = 32'h0000000c;
    end
    endtask

    task load_test3;   // ADDI, ANDI, ORI with positive and negative immediates, write to x0
    begin
        prog_len = 16;
        exp_n = 16; exp_s = 0; exp_b = 0;
        prog[0] = 32'h06400093;
        prog[1] = 32'hfff00113;
        prog[2] = 32'h80000193;
        prog[3] = 32'h7ff00213;
        prog[4] = 32'h00000013;
        prog[5] = 32'h00000013;
        prog[6] = 32'h0f017293;
        prog[7] = 32'h55506313;
        prog[8] = 32'hfff0f393;
        prog[9] = 32'hff00e413;
        prog[10] = 32'hf9c08493;
        prog[11] = 32'h00500013;
        prog[12] = 32'h00000533;
        prog[13] = 32'h0ff27593;
        prog[14] = 32'h0071e613;
        prog[15] = 32'h00000063;
        exp_reg[1] = 32'h00000064;
        exp_reg[2] = 32'hffffffff;
        exp_reg[3] = 32'hfffff800;
        exp_reg[4] = 32'h000007ff;
        exp_reg[5] = 32'h000000f0;
        exp_reg[6] = 32'h00000555;
        exp_reg[7] = 32'h00000064;
        exp_reg[8] = 32'hfffffff4;
        exp_reg[11] = 32'h000000ff;
        exp_reg[12] = 32'hfffff807;
    end
    endtask

    task load_test4;   // SW and LW: several offsets, back-to-back, negative value, unwritten word
    begin
        prog_len = 24;
        exp_n = 24; exp_s = 0; exp_b = 0;
        prog[0] = 32'h40000f13;
        prog[1] = 32'h01ef0f33;
        prog[2] = 32'h01ef0f33;
        prog[3] = 32'h01ef0f33;
        prog[4] = 32'h00b00093;
        prog[5] = 32'h01600113;
        prog[6] = 32'h02100193;
        prog[7] = 32'h001f2023;
        prog[8] = 32'h002f2223;
        prog[9] = 32'h003f2423;
        prog[10] = 32'h021f2e23;
        prog[11] = 32'h00000013;
        prog[12] = 32'h00000013;
        prog[13] = 32'h000f2203;
        prog[14] = 32'h004f2283;
        prog[15] = 32'h008f2303;
        prog[16] = 32'h03cf2383;
        prog[17] = 32'h004f2623;
        prog[18] = 32'h00cf2403;
        prog[19] = 32'h010f2483;
        prog[20] = 32'hffb00513;
        prog[21] = 32'h00af2a23;
        prog[22] = 32'h014f2583;
        prog[23] = 32'h00000063;
        exp_reg[1] = 32'h0000000b;
        exp_reg[2] = 32'h00000016;
        exp_reg[3] = 32'h00000021;
        exp_reg[4] = 32'h0000000b;
        exp_reg[5] = 32'h00000016;
        exp_reg[6] = 32'h00000021;
        exp_reg[7] = 32'h0000000b;
        exp_reg[8] = 32'h0000000b;
        exp_reg[10] = 32'hfffffffb;
        exp_reg[11] = 32'hfffffffb;
        exp_reg[30] = 32'h00002000;
        exp_mem[0] = 32'h0000000b;
        exp_mem[1] = 32'h00000016;
        exp_mem[2] = 32'h00000021;
        exp_mem[3] = 32'h0000000b;
        exp_mem[5] = 32'hfffffffb;
        exp_mem[15] = 32'h0000000b;
    end
    endtask

    task load_test5;   // BEQ and BNE taken and not taken, backward loop of 5 iterations
    begin
        prog_len = 19;
        exp_n = 29; exp_s = 0; exp_b = 6;
        prog[0] = 32'h00300093;
        prog[1] = 32'h00300113;
        prog[2] = 32'h00400193;
        prog[3] = 32'h00000013;
        prog[4] = 32'h00000013;
        prog[5] = 32'h00208463;
        prog[6] = 32'h00100513;
        prog[7] = 32'h00209463;
        prog[8] = 32'h00200593;
        prog[9] = 32'h00309463;
        prog[10] = 32'h00300613;
        prog[11] = 32'h00308463;
        prog[12] = 32'h00400693;
        prog[13] = 32'h00000293;
        prog[14] = 32'h00500313;
        prog[15] = 32'h00228293;
        prog[16] = 32'hfff30313;
        prog[17] = 32'hfe031ce3;
        prog[18] = 32'h00000063;
        exp_reg[1] = 32'h00000003;
        exp_reg[2] = 32'h00000003;
        exp_reg[3] = 32'h00000004;
        exp_reg[5] = 32'h0000000a;
        exp_reg[11] = 32'h00000002;
        exp_reg[13] = 32'h00000004;
    end
    endtask

    task load_test6;   // EX/MEM and MEM/WB forwarding, priority, x0 never forwarded, store data
    begin
        prog_len = 24;
        exp_n = 24; exp_s = 0; exp_b = 0;
        prog[0] = 32'h40000f13;
        prog[1] = 32'h01ef0f33;
        prog[2] = 32'h01ef0f33;
        prog[3] = 32'h01ef0f33;
        prog[4] = 32'h00100093;
        prog[5] = 32'h00108133;
        prog[6] = 32'h001101b3;
        prog[7] = 32'h00218233;
        prog[8] = 32'h004202b3;
        prog[9] = 32'h00100393;
        prog[10] = 32'h00200393;
        prog[11] = 32'h00038433;
        prog[12] = 32'h03200013;
        prog[13] = 32'h001004b3;
        prog[14] = 32'h00700513;
        prog[15] = 32'h00000013;
        prog[16] = 32'h00a085b3;
        prog[17] = 32'h06300613;
        prog[18] = 32'h00cf2023;
        prog[19] = 32'h000f2683;
        prog[20] = 32'h00500713;
        prog[21] = 32'h00ef2223;
        prog[22] = 32'h00ef2423;
        prog[23] = 32'h00000063;
        exp_reg[1] = 32'h00000001;
        exp_reg[2] = 32'h00000002;
        exp_reg[3] = 32'h00000003;
        exp_reg[4] = 32'h00000005;
        exp_reg[5] = 32'h0000000a;
        exp_reg[7] = 32'h00000002;
        exp_reg[8] = 32'h00000002;
        exp_reg[9] = 32'h00000001;
        exp_reg[10] = 32'h00000007;
        exp_reg[11] = 32'h00000008;
        exp_reg[12] = 32'h00000063;
        exp_reg[13] = 32'h00000063;
        exp_reg[14] = 32'h00000005;
        exp_reg[30] = 32'h00002000;
        exp_mem[0] = 32'h00000063;
        exp_mem[1] = 32'h00000005;
        exp_mem[2] = 32'h00000005;
    end
    endtask

    task load_test7;   // Load-use stall via rs1, rs2, store data, and no stall with a gap
    begin
        prog_len = 27;
        exp_n = 27; exp_s = 4; exp_b = 0;
        prog[0] = 32'h40000f13;
        prog[1] = 32'h01ef0f33;
        prog[2] = 32'h01ef0f33;
        prog[3] = 32'h01ef0f33;
        prog[4] = 32'h02800093;
        prog[5] = 32'h001f2023;
        prog[6] = 32'h00200113;
        prog[7] = 32'h002f2223;
        prog[8] = 32'h004f0793;
        prog[9] = 32'h00ff2823;
        prog[10] = 32'h00000013;
        prog[11] = 32'h00000013;
        prog[12] = 32'h000f2183;
        prog[13] = 32'h00218233;
        prog[14] = 32'h004f2283;
        prog[15] = 32'h00508333;
        prog[16] = 32'h000f2383;
        prog[17] = 32'h007f2423;
        prog[18] = 32'h000f2403;
        prog[19] = 32'h00000013;
        prog[20] = 32'h008404b3;
        prog[21] = 32'h000f2503;
        prog[22] = 32'h00108593;
        prog[23] = 32'h00b50633;
        prog[24] = 32'h010f2683;
        prog[25] = 32'h0006a703;
        prog[26] = 32'h00000063;
        exp_reg[1] = 32'h00000028;
        exp_reg[2] = 32'h00000002;
        exp_reg[3] = 32'h00000028;
        exp_reg[4] = 32'h0000002a;
        exp_reg[5] = 32'h00000002;
        exp_reg[6] = 32'h0000002a;
        exp_reg[7] = 32'h00000028;
        exp_reg[8] = 32'h00000028;
        exp_reg[9] = 32'h00000050;
        exp_reg[10] = 32'h00000028;
        exp_reg[11] = 32'h00000029;
        exp_reg[12] = 32'h00000051;
        exp_reg[13] = 32'h00002004;
        exp_reg[14] = 32'h00000002;
        exp_reg[15] = 32'h00002004;
        exp_reg[30] = 32'h00002000;
        exp_mem[0] = 32'h00000028;
        exp_mem[1] = 32'h00000002;
        exp_mem[2] = 32'h00000028;
        exp_mem[4] = 32'h00002004;
    end
    endtask

    task load_test8;   // Branches that depend on ALU results and loads, wrong-path branch
    begin
        prog_len = 29;
        exp_n = 23; exp_s = 2; exp_b = 5;
        prog[0] = 32'h40000f13;
        prog[1] = 32'h01ef0f33;
        prog[2] = 32'h01ef0f33;
        prog[3] = 32'h01ef0f33;
        prog[4] = 32'h000f2023;
        prog[5] = 32'h00500093;
        prog[6] = 32'h00500113;
        prog[7] = 32'h00208463;
        prog[8] = 32'h00100513;
        prog[9] = 32'h00700193;
        prog[10] = 32'h00019463;
        prog[11] = 32'h00100593;
        prog[12] = 32'h000f2203;
        prog[13] = 32'h00020463;
        prog[14] = 32'h00100613;
        prog[15] = 32'h00900293;
        prog[16] = 32'h005f2023;
        prog[17] = 32'h000f2303;
        prog[18] = 32'h00531463;
        prog[19] = 32'h00100693;
        prog[20] = 32'h405303b3;
        prog[21] = 32'h00038463;
        prog[22] = 32'h00100713;
        prog[23] = 32'h00000663;
        prog[24] = 32'h00000663;
        prog[25] = 32'h00100793;
        prog[26] = 32'h00600813;
        prog[27] = 32'h00700893;
        prog[28] = 32'h00000063;
        exp_reg[1] = 32'h00000005;
        exp_reg[2] = 32'h00000005;
        exp_reg[3] = 32'h00000007;
        exp_reg[5] = 32'h00000009;
        exp_reg[6] = 32'h00000009;
        exp_reg[13] = 32'h00000001;
        exp_reg[16] = 32'h00000006;
        exp_reg[17] = 32'h00000007;
        exp_reg[30] = 32'h00002000;
        exp_mem[0] = 32'h00000009;
    end
    endtask

    task load_test9;   // Fill an array in a loop, sum it in a loop, store the sum
    begin
        prog_len = 24;
        exp_n = 94; exp_s = 8; exp_b = 14;
        prog[0] = 32'h40000f13;
        prog[1] = 32'h01ef0f33;
        prog[2] = 32'h01ef0f33;
        prog[3] = 32'h01ef0f33;
        prog[4] = 32'h00000093;
        prog[5] = 32'h00000113;
        prog[6] = 32'h00800193;
        prog[7] = 32'h000f0233;
        prog[8] = 32'h00222023;
        prog[9] = 32'h00310113;
        prog[10] = 32'h00420213;
        prog[11] = 32'h00108093;
        prog[12] = 32'hfe3098e3;
        prog[13] = 32'h000f0233;
        prog[14] = 32'h00000093;
        prog[15] = 32'h00000293;
        prog[16] = 32'h00022303;
        prog[17] = 32'h006282b3;
        prog[18] = 32'h00420213;
        prog[19] = 32'h00108093;
        prog[20] = 32'hfe3098e3;
        prog[21] = 32'h025f2023;
        prog[22] = 32'h020f2383;
        prog[23] = 32'h00000063;
        exp_reg[1] = 32'h00000008;
        exp_reg[2] = 32'h00000018;
        exp_reg[3] = 32'h00000008;
        exp_reg[4] = 32'h00002020;
        exp_reg[5] = 32'h00000054;
        exp_reg[6] = 32'h00000015;
        exp_reg[7] = 32'h00000054;
        exp_reg[30] = 32'h00002000;
        exp_mem[1] = 32'h00000003;
        exp_mem[2] = 32'h00000006;
        exp_mem[3] = 32'h00000009;
        exp_mem[4] = 32'h0000000c;
        exp_mem[5] = 32'h0000000f;
        exp_mem[6] = 32'h00000012;
        exp_mem[7] = 32'h00000015;
        exp_mem[8] = 32'h00000054;
    end
    endtask

    //--------------------------------------------------------------------------
    // Run one test: reset, load, run until end loop, check
    //--------------------------------------------------------------------------
    //--------------------------------------------------------------------------
    // Print expected and actual side by side (test case evidence)
    //--------------------------------------------------------------------------
    task dump_results;
        input integer id;
        input [8*16:1] name;
        integer j, bad;
        begin
            $display("  ---- Test %0d  %0s : expected vs actual ----", id, name);

            $write("  registers  exp :");
            for (j = 0; j < 32; j = j + 1)
                if (exp_reg[j] !== 32'd0) $write(" x%0d=%0d", j, $signed(exp_reg[j]));
            $display("");
            $write("  registers  act :");
            for (j = 0; j < 32; j = j + 1)
                if (exp_reg[j] !== 32'd0)
                    $write(" x%0d=%0d", j, $signed(dut.u_register_file.registers[j]));
            $display("");

            if (exp_watch !== 32'd0) begin
                $write("  flushed    exp :");
                for (j = 0; j < 32; j = j + 1)
                    if (exp_watch[j]) $write(" x%0d=0", j);
                $display("");
                $write("  flushed    act :");
                for (j = 0; j < 32; j = j + 1)
                    if (exp_watch[j])
                        $write(" x%0d=%0d", j, $signed(dut.u_register_file.registers[j]));
                $display("");
            end

            bad = 0;
            for (j = 0; j < 32; j = j + 1)
                if (exp_reg[j] === 32'd0 && dut.u_register_file.registers[j] !== 32'd0)
                    bad = bad + 1;
            if (bad != 0) begin
                $write("  UNEXPECTED non-zero registers:");
                for (j = 0; j < 32; j = j + 1)
                    if (exp_reg[j] === 32'd0 && dut.u_register_file.registers[j] !== 32'd0)
                        $write(" x%0d=%0d", j, $signed(dut.u_register_file.registers[j]));
                $display("");
            end

            bad = 0;
            for (j = 0; j < 16; j = j + 1) if (exp_mem[j] !== 32'd0) bad = bad + 1;
            if (bad == 0)
                $display("  memory         : not used by this program (all 16 words = 0, checked)");
            else begin
                $write("  memory     exp :");
                for (j = 0; j < 16; j = j + 1)
                    if (exp_mem[j] !== 32'd0)
                        $write(" [%0h]=%0d", 16'h2000 + 4*j, $signed(exp_mem[j]));
                $display("");
                $write("  memory     act :");
                for (j = 0; j < 16; j = j + 1)
                    if (exp_mem[j] !== 32'd0)
                        $write(" [%0h]=%0d", 16'h2000 + 4*j, $signed(dut.u_data_memory.mem[j]));
                $display("");
            end

            $display("  counts     exp : N=%0d  S=%0d  B=%0d  C=%0d",
                     exp_n, exp_s, exp_b, exp_n + 4 + exp_s + 2*exp_b);
            $display("  counts     act : N=%0d  S=%0d  B=%0d  C=%0d",
                     retired, stall_cnt, flush_cnt, c_total);
        end
    endtask

    task run_test;
        input integer id;
        input [8*16:1] name;
        begin
            // clear expected values
            for (i = 0; i < 32; i = i + 1) exp_reg[i] = 32'd0;
            for (i = 0; i < 16; i = i + 1) exp_mem[i] = 32'd0;
            case (id)
                1: load_test1;
                2: load_test2;
                3: load_test3;
                4: load_test4;
                5: load_test5;
                6: load_test6;
                7: load_test7;
                8: load_test8;
                9: load_test9;
            endcase
            // registers written only by instructions that get flushed:
            // they must still read 0 at the end of the program
            case (id)
                1: exp_watch = (32'd1<<8)  | (32'd1<<10);
                2: exp_watch = (32'd1<<10) | (32'd1<<11);
                3: exp_watch = (32'd1<<9)  | (32'd1<<10);
                4: exp_watch = (32'd1<<9);
                5: exp_watch = (32'd1<<6)  | (32'd1<<10) | (32'd1<<12);
                8: exp_watch = (32'd1<<4)  | (32'd1<<7)  | (32'd1<<10) |
                               (32'd1<<11) | (32'd1<<12) | (32'd1<<14) | (32'd1<<15);
                default: exp_watch = 32'd0;
            endcase

            // reset the processor, then load program and clear data memory
            rst = 1'b1;
            @(posedge clk); #1;
            for (i = 0; i < 256; i = i + 1) begin
                dut.u_instruction_memory.mem[i] = (i < prog_len) ? prog[i] : NOP;
                dut.u_data_memory.mem[i]        = 32'd0;
            end
            @(posedge clk); #1;
            rst = 1'b0;

            // run until the end loop is taken in EX (it jumps to itself)
            stall_cnt = 0; flush_cnt = 0; done = 1'b0; cycle = 1; c_total = 0;
            retired = 0;
            while (!done && cycle < 5000) begin
                @(posedge clk); #1;
                cycle = cycle + 1;
                if (dut.wb_valid) retired = retired + 1;
                if (dut.stall) stall_cnt = stall_cnt + 1;
                if (dut.branch_taken) begin
                    if (dut.ex_pc == dut.branch_target) begin
                        done    = 1'b1;
                        c_total = cycle + 2;     // it still needs MEM and WB
                    end else
                        flush_cnt = flush_cnt + 1;
                end
            end
            repeat (3) begin                     // let the last instructions finish
                @(posedge clk); #1;
                if (dut.wb_valid) retired = retired + 1;
            end

            // compare
            errors = 0;
            if (!done) begin
                errors = errors + 1;
                $display("      FAIL: end loop not reached within 5000 cycles");
            end
            for (i = 0; i < 32; i = i + 1)
                if (dut.u_register_file.registers[i] !== exp_reg[i]) begin
                    errors = errors + 1;
                    $display("      FAIL: x%0d = 0x%08h, expected 0x%08h", i,
                             dut.u_register_file.registers[i], exp_reg[i]);
                end
            for (i = 0; i < 16; i = i + 1)
                if (dut.u_data_memory.mem[i] !== exp_mem[i]) begin
                    errors = errors + 1;
                    $display("      FAIL: mem[0x%04h] = 0x%08h, expected 0x%08h",
                             16'h2000 + 4*i, dut.u_data_memory.mem[i], exp_mem[i]);
                end
            if (stall_cnt !== exp_s) begin
                errors = errors + 1;
                $display("      FAIL: stalls S = %0d, expected %0d", stall_cnt, exp_s);
            end
            if (flush_cnt !== exp_b) begin
                errors = errors + 1;
                $display("      FAIL: flushes B = %0d, expected %0d", flush_cnt, exp_b);
            end
            if (c_total !== exp_n + 4 + exp_s + 2*exp_b) begin
                errors = errors + 1;
                $display("      FAIL: cycles C = %0d, expected %0d", c_total,
                         exp_n + 4 + exp_s + 2*exp_b);
            end

            if (retired !== exp_n) begin
                errors = errors + 1;
                $display("      FAIL: retired N = %0d, expected %0d", retired, exp_n);
            end

            dump_results(id, name);

            cpi = c_total * 1.0 / exp_n;
            if (errors == 0) tests_pass = tests_pass + 1; else tests_fail = tests_fail + 1;
            total_n = total_n + exp_n;
            total_c = total_c + c_total;
            $display("%s  Test %0d  %-16s N=%3d  S=%2d  B=%2d  C=%4d  CPI=%f",
                     (errors == 0) ? "PASS" : "FAIL", id, name, exp_n, stall_cnt,
                     flush_cnt, c_total, cpi);
        end
    endtask

    //--------------------------------------------------------------------------
    // Main
    //--------------------------------------------------------------------------
    initial begin
        tests_pass = 0; tests_fail = 0; total_n = 0; total_c = 0;
        repeat (2) @(posedge clk);
        $display("");
        $display("=========== tb_riscv_top: 5-stage pipelined RISC-V ===========");
        $display("Each test compares 32 registers, 16 memory words, N, S, B and C");
        $display("N is measured from wb_valid (retired instructions), not assumed");
        run_test(1, "basic");
        run_test(2, "arith_logic");
        run_test(3, "immediates");
        run_test(4, "memory");
        run_test(5, "branches");
        run_test(6, "forwarding");
        run_test(7, "load_use");
        run_test(8, "branch_hazards");
        run_test(9, "full_program");
        $display("==============================================================");
        $display("All tests: N = %0d, C = %0d, average CPI = %f",
                 total_n, total_c, total_c * 1.0 / total_n);
        $display("PASSED: %0d  FAILED: %0d", tests_pass, tests_fail);
        $finish;
    end

endmodule
