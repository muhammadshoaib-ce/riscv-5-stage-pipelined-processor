`timescale 1ns / 1ps
// ============================================================
// Testbench : tb_pipeline_regs
// Desc      : One self-checking test for all four pipeline
//             registers. Checks reset, normal update, IF/ID
//             stall (hold), IF/ID flush, flush priority over
//             stall, ID/EX clear (bubble), and that EX/MEM and
//             MEM/WB pass every field one cycle later.
// ============================================================
module tb_pipeline_regs;

    reg clk, rst;
    always #5 clk = ~clk;

    integer pass_count = 0;
    integer fail_count = 0;

    task result;
        input          ok;
        input [8*34:1] name;
        begin
            if (ok) begin
                $display("PASS  %-34s", name);
                pass_count = pass_count + 1;
            end else begin
                $display("FAIL  %-34s", name);
                fail_count = fail_count + 1;
            end
        end
    endtask

    // ---------------- IF/ID ----------------
    reg         ifid_stall, ifid_flush;
    reg  [31:0] ifid_pc_in, ifid_instr_in;
    wire [31:0] ifid_pc, ifid_instr;
    wire        ifid_valid;

    if_id_reg u_ifid (
        .clk(clk), .rst(rst), .stall(ifid_stall), .flush(ifid_flush),
        .pc_in(ifid_pc_in), .instr_in(ifid_instr_in),
        .pc_out(ifid_pc), .instr_out(ifid_instr), .valid_out(ifid_valid)
    );

    // ---------------- ID/EX ----------------
    reg         idex_clear;
    reg  [31:0] idex_pc_in, idex_rs1d_in, idex_rs2d_in, idex_imm_in;
    reg  [4:0]  idex_rs1_in, idex_rs2_in, idex_rd_in;
    reg  [2:0]  idex_f3_in;
    reg         idex_f75_in;
    reg         idex_rw_in, idex_mr_in, idex_mw_in, idex_m2r_in, idex_as_in, idex_br_in;
    reg  [1:0]  idex_aop_in;
    reg         idex_v_in;

    wire [31:0] idex_pc, idex_rs1d, idex_rs2d, idex_imm;
    wire [4:0]  idex_rs1, idex_rs2, idex_rd;
    wire [2:0]  idex_f3;
    wire        idex_f75, idex_rw, idex_mr, idex_mw, idex_m2r, idex_as, idex_br, idex_v;
    wire [1:0]  idex_aop;

    id_ex_reg u_idex (
        .clk(clk), .rst(rst), .clear(idex_clear),
        .pc_in(idex_pc_in), .rs1_data_in(idex_rs1d_in), .rs2_data_in(idex_rs2d_in),
        .imm_in(idex_imm_in), .rs1_in(idex_rs1_in), .rs2_in(idex_rs2_in), .rd_in(idex_rd_in),
        .funct3_in(idex_f3_in), .funct7_5_in(idex_f75_in),
        .reg_write_in(idex_rw_in), .mem_read_in(idex_mr_in), .mem_write_in(idex_mw_in),
        .mem_to_reg_in(idex_m2r_in), .alu_src_in(idex_as_in), .branch_in(idex_br_in),
        .alu_op_in(idex_aop_in), .valid_in(idex_v_in),
        .pc_out(idex_pc), .rs1_data_out(idex_rs1d), .rs2_data_out(idex_rs2d),
        .imm_out(idex_imm), .rs1_out(idex_rs1), .rs2_out(idex_rs2), .rd_out(idex_rd),
        .funct3_out(idex_f3), .funct7_5_out(idex_f75),
        .reg_write_out(idex_rw), .mem_read_out(idex_mr), .mem_write_out(idex_mw),
        .mem_to_reg_out(idex_m2r), .alu_src_out(idex_as), .branch_out(idex_br),
        .alu_op_out(idex_aop), .valid_out(idex_v)
    );

    // ---------------- EX/MEM ----------------
    reg  [31:0] exmem_alu_in, exmem_sd_in;
    reg  [4:0]  exmem_rd_in;
    reg         exmem_rw_in, exmem_mr_in, exmem_mw_in, exmem_m2r_in, exmem_v_in;
    wire [31:0] exmem_alu, exmem_sd;
    wire [4:0]  exmem_rd;
    wire        exmem_rw, exmem_mr, exmem_mw, exmem_m2r, exmem_v;

    ex_mem_reg u_exmem (
        .clk(clk), .rst(rst),
        .alu_result_in(exmem_alu_in), .store_data_in(exmem_sd_in), .rd_in(exmem_rd_in),
        .reg_write_in(exmem_rw_in), .mem_read_in(exmem_mr_in), .mem_write_in(exmem_mw_in),
        .mem_to_reg_in(exmem_m2r_in), .valid_in(exmem_v_in),
        .alu_result_out(exmem_alu), .store_data_out(exmem_sd), .rd_out(exmem_rd),
        .reg_write_out(exmem_rw), .mem_read_out(exmem_mr), .mem_write_out(exmem_mw),
        .mem_to_reg_out(exmem_m2r), .valid_out(exmem_v)
    );

    // ---------------- MEM/WB ----------------
    reg  [31:0] memwb_alu_in, memwb_rdata_in;
    reg  [4:0]  memwb_rd_in;
    reg         memwb_rw_in, memwb_m2r_in, memwb_v_in;
    wire [31:0] memwb_alu, memwb_rdata;
    wire [4:0]  memwb_rd;
    wire        memwb_rw, memwb_m2r, memwb_v;

    mem_wb_reg u_memwb (
        .clk(clk), .rst(rst),
        .alu_result_in(memwb_alu_in), .read_data_in(memwb_rdata_in), .rd_in(memwb_rd_in),
        .reg_write_in(memwb_rw_in), .mem_to_reg_in(memwb_m2r_in), .valid_in(memwb_v_in),
        .alu_result_out(memwb_alu), .read_data_out(memwb_rdata), .rd_out(memwb_rd),
        .reg_write_out(memwb_rw), .mem_to_reg_out(memwb_m2r), .valid_out(memwb_v)
    );

    // Set all ID/EX inputs to one "real instruction" pattern
    task idex_load_pattern;
        begin
            idex_pc_in = 32'h0000_0008; idex_rs1d_in = 32'h1111_1111; idex_rs2d_in = 32'h2222_2222;
            idex_imm_in = 32'hFFFF_FFFC; idex_rs1_in = 5'd1; idex_rs2_in = 5'd2; idex_rd_in = 5'd3;
            idex_f3_in = 3'b010; idex_f75_in = 1'b1;
            idex_rw_in = 1; idex_mr_in = 1; idex_mw_in = 1; idex_m2r_in = 1;
            idex_as_in = 1; idex_br_in = 1; idex_aop_in = 2'b11; idex_v_in = 1;
        end
    endtask

    wire idex_is_pattern = (idex_pc == 32'h8) && (idex_rs1d == 32'h11111111) &&
                           (idex_rs2d == 32'h22222222) && (idex_imm == 32'hFFFFFFFC) &&
                           (idex_rs1 == 5'd1) && (idex_rs2 == 5'd2) && (idex_rd == 5'd3) &&
                           (idex_f3 == 3'b010) && idex_f75 && idex_rw && idex_mr && idex_mw &&
                           idex_m2r && idex_as && idex_br && (idex_aop == 2'b11) && idex_v;

    wire idex_is_bubble = (idex_pc == 0) && (idex_rs1d == 0) && (idex_rs2d == 0) && (idex_imm == 0) &&
                          (idex_rs1 == 0) && (idex_rs2 == 0) && (idex_rd == 0) && (idex_f3 == 0) &&
                          !idex_f75 && !idex_rw && !idex_mr && !idex_mw && !idex_m2r &&
                          !idex_as && !idex_br && (idex_aop == 0) && !idex_v;

    initial begin
        clk = 0; rst = 1;
        ifid_stall = 0; ifid_flush = 0; ifid_pc_in = 32'h4; ifid_instr_in = 32'h00100093;
        idex_clear = 0; idex_load_pattern;
        exmem_alu_in = 32'h2004; exmem_sd_in = 32'hDEADBEEF; exmem_rd_in = 5'd7;
        exmem_rw_in = 1; exmem_mr_in = 1; exmem_mw_in = 1; exmem_m2r_in = 1; exmem_v_in = 1;
        memwb_alu_in = 32'hABCD; memwb_rdata_in = 32'h12345678; memwb_rd_in = 5'd9;
        memwb_rw_in = 1; memwb_m2r_in = 1; memwb_v_in = 1;

        @(posedge clk); @(posedge clk); #1;
        $display("------ Pipeline registers test start ------");

        // ---- Reset: every register is a bubble ----
        result(ifid_pc == 0 && ifid_instr == 32'h13 && !ifid_valid, "IF/ID reset -> bubble (NOP)");
        result(idex_is_bubble,                                      "ID/EX reset -> bubble");
        result(exmem_alu == 0 && exmem_sd == 0 && exmem_rd == 0 && !exmem_rw &&
               !exmem_mr && !exmem_mw && !exmem_m2r && !exmem_v,    "EX/MEM reset -> all 0");
        result(memwb_alu == 0 && memwb_rdata == 0 && memwb_rd == 0 &&
               !memwb_rw && !memwb_m2r && !memwb_v,                 "MEM/WB reset -> all 0");
        rst = 0;

        // ---- Normal update ----
        @(posedge clk); #1;
        result(ifid_pc == 32'h4 && ifid_instr == 32'h00100093 && ifid_valid, "IF/ID normal update");
        result(idex_is_pattern,                                              "ID/EX passes all 17 fields");
        result(exmem_alu == 32'h2004 && exmem_sd == 32'hDEADBEEF && exmem_rd == 7 &&
               exmem_rw && exmem_mr && exmem_mw && exmem_m2r && exmem_v,     "EX/MEM passes all fields");
        result(memwb_alu == 32'hABCD && memwb_rdata == 32'h12345678 && memwb_rd == 9 &&
               memwb_rw && memwb_m2r && memwb_v,                             "MEM/WB passes all fields");

        // ---- IF/ID stall: hold old value ----
        ifid_stall = 1; ifid_pc_in = 32'h8; ifid_instr_in = 32'h00200113;
        @(posedge clk); #1;
        result(ifid_pc == 32'h4 && ifid_instr == 32'h00100093 && ifid_valid, "IF/ID stall holds value");
        @(posedge clk); #1;
        result(ifid_pc == 32'h4 && ifid_instr == 32'h00100093 && ifid_valid, "IF/ID stall 2nd cycle holds");
        ifid_stall = 0;
        @(posedge clk); #1;
        result(ifid_pc == 32'h8 && ifid_instr == 32'h00200113 && ifid_valid, "IF/ID resumes after stall");

        // ---- IF/ID flush ----
        ifid_flush = 1; ifid_pc_in = 32'hC; ifid_instr_in = 32'h002081B3;
        @(posedge clk); #1;
        result(ifid_pc == 0 && ifid_instr == 32'h13 && !ifid_valid,          "IF/ID flush -> bubble");
        ifid_flush = 0;

        // ---- Flush has priority over stall (D5) ----
        @(posedge clk); #1;                     // reload a real instruction first
        ifid_flush = 1; ifid_stall = 1;
        @(posedge clk); #1;
        result(!ifid_valid && ifid_instr == 32'h13,                          "IF/ID flush beats stall");
        ifid_flush = 0; ifid_stall = 0;

        // ---- ID/EX clear: bubble, then normal again ----
        idex_clear = 1;
        @(posedge clk); #1;
        result(idex_is_bubble,                                               "ID/EX clear -> bubble");
        idex_clear = 0;
        @(posedge clk); #1;
        result(idex_is_pattern,                                              "ID/EX updates after clear");

        // ---- EX/MEM and MEM/WB have no stall: always update ----
        exmem_alu_in = 32'h2008; exmem_v_in = 0; exmem_rw_in = 0;
        memwb_rdata_in = 32'h0000BEEF; memwb_v_in = 0;
        @(posedge clk); #1;
        result(exmem_alu == 32'h2008 && !exmem_v && !exmem_rw,               "EX/MEM takes new value");
        result(memwb_rdata == 32'h0000BEEF && !memwb_v,                      "MEM/WB takes new value");

        $display("------ Pipeline registers test end --------");
        $display("PASSED: %0d   FAILED: %0d", pass_count, fail_count);
        $finish;
    end

endmodule
