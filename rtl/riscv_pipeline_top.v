`timescale 1ns / 1ps
//==============================================================================
// Module  : riscv_pipeline_top
// Project : 5-Stage Pipelined RISC-V Processor (RV32I subset)
// Purpose : Top level. Connects all 15 modules into the 5-stage pipeline:
//           IF -> ID -> EX -> MEM -> WB
//
// Ports   : clk  - system clock (rising edge only)
//           rst  - synchronous active-high reset (PC = 0, pipeline empty)
// Param   : IMEM_FILE - .mem file loaded into instruction memory
//
// Signal name prefixes show the stage that the signal belongs to:
//           if_  id_  ex_  mem_  wb_
//
// Design decisions used here:
//   - Branch is resolved in EX, predict not taken.
//       branch_taken = 1 -> PC loads branch_target,
//                           IF/ID is flushed, ID/EX is cleared (2 bubbles).
//   - Load-use hazard: stall = 1 -> PC and IF/ID hold, ID/EX gets a bubble.
//   - Flush has priority over stall (pc_en = ~stall | branch_taken).
//     They cannot both be 1 in practice, because the instruction in EX is a
//     branch, not a load. The OR only makes the priority explicit.
//   - Forwarding: 10 = from EX/MEM, 01 = from MEM/WB, 00 = register file.
//   - Store data uses the forwarded rs2 value (fwd_b_data).
//   - Register file writes on the rising edge and bypasses WB to ID.
//==============================================================================
module riscv_pipeline_top #(
    parameter IMEM_FILE = "program.mem"
)(
    input  wire clk,
    input  wire rst
);

    //--------------------------------------------------------------------------
    // Signal declarations
    //--------------------------------------------------------------------------

    // Control signals that cross stages
    wire        stall;            // from hazard_detection_unit
    wire        branch_taken;     // from branch_unit (EX stage)
    wire [31:0] branch_target;

    // IF stage
    wire [31:0] if_pc;
    wire [31:0] if_pc_plus4;
    wire [31:0] if_pc_next;
    wire [31:0] if_instr;

    // ID stage
    wire [31:0] id_pc;
    wire [31:0] id_instr;
    wire        id_valid;
    wire [4:0]  id_rs1   = id_instr[19:15];
    wire [4:0]  id_rs2   = id_instr[24:20];
    wire [4:0]  id_rd    = id_instr[11:7];
    wire [2:0]  id_funct3 = id_instr[14:12];
    wire        id_funct7_5 = id_instr[30];
    wire [31:0] id_rs1_data;
    wire [31:0] id_rs2_data;
    wire [31:0] id_imm;
    wire        id_reg_write;
    wire        id_alu_src;
    wire        id_mem_read;
    wire        id_mem_write;
    wire        id_mem_to_reg;
    wire        id_branch;
    wire [1:0]  id_alu_op;
    wire        id_uses_rs1;
    wire        id_uses_rs2;

    // EX stage
    wire [31:0] ex_pc;
    wire [31:0] ex_rs1_data;
    wire [31:0] ex_rs2_data;
    wire [31:0] ex_imm;
    wire [4:0]  ex_rs1;
    wire [4:0]  ex_rs2;
    wire [4:0]  ex_rd;
    wire [2:0]  ex_funct3;
    wire        ex_funct7_5;
    wire        ex_reg_write;
    wire        ex_mem_read;
    wire        ex_mem_write;
    wire        ex_mem_to_reg;
    wire        ex_alu_src;
    wire        ex_branch;
    wire [1:0]  ex_alu_op;
    wire        ex_valid;
    wire [1:0]  forward_a;
    wire [1:0]  forward_b;
    wire [31:0] ex_fwd_a_data;    // rs1 value after forwarding mux
    wire [31:0] ex_fwd_b_data;    // rs2 value after forwarding mux (store data)
    wire [31:0] ex_alu_in_b;      // ALU input B after ALUSrc mux
    wire [3:0]  ex_alu_ctrl;
    wire [31:0] ex_alu_result;
    wire        ex_zero;

    // MEM stage
    wire [31:0] mem_alu_result;
    wire [31:0] mem_store_data;
    wire [4:0]  mem_rd;
    wire        mem_reg_write;
    wire        mem_mem_read;
    wire        mem_mem_write;
    wire        mem_mem_to_reg;
    wire        mem_valid;
    wire [31:0] mem_read_data;

    // WB stage
    wire [31:0] wb_alu_result;
    wire [31:0] wb_read_data;
    wire [4:0]  wb_rd;
    wire        wb_reg_write;
    wire        wb_mem_to_reg;
    wire        wb_valid;         // not used by logic, kept for testbench (retired count)
    wire [31:0] wb_write_data;

    //==========================================================================
    // IF stage: Instruction Fetch
    //==========================================================================
    assign if_pc_plus4 = if_pc + 32'd4;
    assign if_pc_next  = branch_taken ? branch_target : if_pc_plus4;

    program_counter u_program_counter (
        .clk     (clk),
        .rst     (rst),
        .pc_en   (~stall | branch_taken),  // flush has priority over stall
        .pc_next (if_pc_next),
        .pc      (if_pc)
    );

    instruction_memory #(
        .MEM_FILE (IMEM_FILE)
    ) u_instruction_memory (
        .addr  (if_pc),
        .instr (if_instr)
    );

    //==========================================================================
    // IF/ID pipeline register
    //==========================================================================
    if_id_reg u_if_id_reg (
        .clk       (clk),
        .rst       (rst),
        .stall     (stall),
        .flush     (branch_taken),
        .pc_in     (if_pc),
        .instr_in  (if_instr),
        .pc_out    (id_pc),
        .instr_out (id_instr),
        .valid_out (id_valid)
    );

    //==========================================================================
    // ID stage: Instruction Decode
    //==========================================================================
    control_unit u_control_unit (
        .opcode     (id_instr[6:0]),
        .funct3     (id_funct3),
        .funct7     (id_instr[31:25]),
        .valid      (id_valid),
        .reg_write  (id_reg_write),
        .alu_src    (id_alu_src),
        .mem_read   (id_mem_read),
        .mem_write  (id_mem_write),
        .mem_to_reg (id_mem_to_reg),
        .branch     (id_branch),
        .alu_op     (id_alu_op),
        .uses_rs1   (id_uses_rs1),
        .uses_rs2   (id_uses_rs2)
    );

    imm_gen u_imm_gen (
        .instr (id_instr),
        .imm   (id_imm)
    );

    register_file u_register_file (
        .clk        (clk),
        .rst        (rst),
        .reg_write  (wb_reg_write),
        .rs1        (id_rs1),
        .rs2        (id_rs2),
        .rd         (wb_rd),
        .write_data (wb_write_data),
        .read_data1 (id_rs1_data),
        .read_data2 (id_rs2_data)
    );

    hazard_detection_unit u_hazard_detection_unit (
        .if_id_rs1      (id_rs1),
        .if_id_rs2      (id_rs2),
        .if_id_uses_rs1 (id_uses_rs1),
        .if_id_uses_rs2 (id_uses_rs2),
        .id_ex_mem_read (ex_mem_read),
        .id_ex_rd       (ex_rd),
        .stall          (stall)
    );

    //==========================================================================
    // ID/EX pipeline register
    // clear = taken branch (flush wrong-path instruction) or load-use stall
    // (insert one bubble).
    //==========================================================================
    id_ex_reg u_id_ex_reg (
        .clk            (clk),
        .rst            (rst),
        .clear          (branch_taken | stall),
        .pc_in          (id_pc),
        .rs1_data_in    (id_rs1_data),
        .rs2_data_in    (id_rs2_data),
        .imm_in         (id_imm),
        .rs1_in         (id_rs1),
        .rs2_in         (id_rs2),
        .rd_in          (id_rd),
        .funct3_in      (id_funct3),
        .funct7_5_in    (id_funct7_5),
        .reg_write_in   (id_reg_write),
        .mem_read_in    (id_mem_read),
        .mem_write_in   (id_mem_write),
        .mem_to_reg_in  (id_mem_to_reg),
        .alu_src_in     (id_alu_src),
        .branch_in      (id_branch),
        .alu_op_in      (id_alu_op),
        .valid_in       (id_valid),
        .pc_out         (ex_pc),
        .rs1_data_out   (ex_rs1_data),
        .rs2_data_out   (ex_rs2_data),
        .imm_out        (ex_imm),
        .rs1_out        (ex_rs1),
        .rs2_out        (ex_rs2),
        .rd_out         (ex_rd),
        .funct3_out     (ex_funct3),
        .funct7_5_out   (ex_funct7_5),
        .reg_write_out  (ex_reg_write),
        .mem_read_out   (ex_mem_read),
        .mem_write_out  (ex_mem_write),
        .mem_to_reg_out (ex_mem_to_reg),
        .alu_src_out    (ex_alu_src),
        .branch_out     (ex_branch),
        .alu_op_out     (ex_alu_op),
        .valid_out      (ex_valid)
    );

    //==========================================================================
    // EX stage: Execute
    //==========================================================================
    forwarding_unit u_forwarding_unit (
        .id_ex_rs1        (ex_rs1),
        .id_ex_rs2        (ex_rs2),
        .ex_mem_rd        (mem_rd),
        .ex_mem_reg_write (mem_reg_write),
        .mem_wb_rd        (wb_rd),
        .mem_wb_reg_write (wb_reg_write),
        .forward_a        (forward_a),
        .forward_b        (forward_b)
    );

    // Forwarding muxes: 00 = ID/EX value, 10 = EX/MEM result, 01 = MEM/WB result
    assign ex_fwd_a_data = (forward_a == 2'b10) ? mem_alu_result :
                           (forward_a == 2'b01) ? wb_write_data  :
                                                  ex_rs1_data;

    assign ex_fwd_b_data = (forward_b == 2'b10) ? mem_alu_result :
                           (forward_b == 2'b01) ? wb_write_data  :
                                                  ex_rs2_data;

    // ALUSrc mux: 0 = register value (forwarded), 1 = immediate
    assign ex_alu_in_b = ex_alu_src ? ex_imm : ex_fwd_b_data;

    alu_control u_alu_control (
        .alu_op   (ex_alu_op),
        .funct3   (ex_funct3),
        .funct7_5 (ex_funct7_5),
        .alu_ctrl (ex_alu_ctrl)
    );

    alu u_alu (
        .a        (ex_fwd_a_data),
        .b        (ex_alu_in_b),
        .alu_ctrl (ex_alu_ctrl),
        .result   (ex_alu_result),
        .zero     (ex_zero)
    );

    branch_unit u_branch_unit (
        .branch        (ex_branch),
        .funct3        (ex_funct3),
        .zero          (ex_zero),
        .pc            (ex_pc),
        .imm           (ex_imm),
        .branch_taken  (branch_taken),
        .branch_target (branch_target)
    );

    //==========================================================================
    // EX/MEM pipeline register
    //==========================================================================
    ex_mem_reg u_ex_mem_reg (
        .clk            (clk),
        .rst            (rst),
        .alu_result_in  (ex_alu_result),
        .store_data_in  (ex_fwd_b_data),
        .rd_in          (ex_rd),
        .reg_write_in   (ex_reg_write),
        .mem_read_in    (ex_mem_read),
        .mem_write_in   (ex_mem_write),
        .mem_to_reg_in  (ex_mem_to_reg),
        .valid_in       (ex_valid),
        .alu_result_out (mem_alu_result),
        .store_data_out (mem_store_data),
        .rd_out         (mem_rd),
        .reg_write_out  (mem_reg_write),
        .mem_read_out   (mem_mem_read),
        .mem_write_out  (mem_mem_write),
        .mem_to_reg_out (mem_mem_to_reg),
        .valid_out      (mem_valid)
    );

    //==========================================================================
    // MEM stage: Data Memory
    //==========================================================================
    data_memory u_data_memory (
        .clk        (clk),
        .mem_read   (mem_mem_read),
        .mem_write  (mem_mem_write),
        .addr       (mem_alu_result),
        .write_data (mem_store_data),
        .read_data  (mem_read_data)
    );

    //==========================================================================
    // MEM/WB pipeline register
    //==========================================================================
    mem_wb_reg u_mem_wb_reg (
        .clk            (clk),
        .rst            (rst),
        .alu_result_in  (mem_alu_result),
        .read_data_in   (mem_read_data),
        .rd_in          (mem_rd),
        .reg_write_in   (mem_reg_write),
        .mem_to_reg_in  (mem_mem_to_reg),
        .valid_in       (mem_valid),
        .alu_result_out (wb_alu_result),
        .read_data_out  (wb_read_data),
        .rd_out         (wb_rd),
        .reg_write_out  (wb_reg_write),
        .mem_to_reg_out (wb_mem_to_reg),
        .valid_out      (wb_valid)
    );

    //==========================================================================
    // WB stage: Write Back mux (0 = ALU result, 1 = memory data)
    //==========================================================================
    assign wb_write_data = wb_mem_to_reg ? wb_read_data : wb_alu_result;

endmodule
