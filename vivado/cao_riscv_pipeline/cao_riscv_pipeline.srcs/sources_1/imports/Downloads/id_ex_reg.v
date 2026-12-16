`timescale 1ns / 1ps
// ============================================================
// Module : id_ex_reg
// Desc   : ID/EX pipeline register (D14).
//          Carries operands, immediate, register numbers,
//          funct bits and all control signals into EX.
//          clear = 1 loads a bubble (all 0, valid 0).
//          The top drives clear = branch_flush | load_use_stall
//          (D5, D7): both cases need a bubble here.
// ------------------------------------------------------------
// Data   : pc, rs1_data, rs2_data, imm, rs1, rs2, rd,
//          funct3, funct7_5
// Control: reg_write, mem_read, mem_write, mem_to_reg,
//          alu_src, branch, alu_op, valid
// ============================================================
module id_ex_reg (
    input  wire        clk,
    input  wire        rst,
    input  wire        clear,
    // data in
    input  wire [31:0] pc_in,
    input  wire [31:0] rs1_data_in,
    input  wire [31:0] rs2_data_in,
    input  wire [31:0] imm_in,
    input  wire [4:0]  rs1_in,
    input  wire [4:0]  rs2_in,
    input  wire [4:0]  rd_in,
    input  wire [2:0]  funct3_in,
    input  wire        funct7_5_in,
    // control in
    input  wire        reg_write_in,
    input  wire        mem_read_in,
    input  wire        mem_write_in,
    input  wire        mem_to_reg_in,
    input  wire        alu_src_in,
    input  wire        branch_in,
    input  wire [1:0]  alu_op_in,
    input  wire        valid_in,
    // data out
    output reg  [31:0] pc_out,
    output reg  [31:0] rs1_data_out,
    output reg  [31:0] rs2_data_out,
    output reg  [31:0] imm_out,
    output reg  [4:0]  rs1_out,
    output reg  [4:0]  rs2_out,
    output reg  [4:0]  rd_out,
    output reg  [2:0]  funct3_out,
    output reg         funct7_5_out,
    // control out
    output reg         reg_write_out,
    output reg         mem_read_out,
    output reg         mem_write_out,
    output reg         mem_to_reg_out,
    output reg         alu_src_out,
    output reg         branch_out,
    output reg  [1:0]  alu_op_out,
    output reg         valid_out
);

    always @(posedge clk) begin
        if (rst || clear) begin
            pc_out         <= 32'd0;
            rs1_data_out   <= 32'd0;
            rs2_data_out   <= 32'd0;
            imm_out        <= 32'd0;
            rs1_out        <= 5'd0;
            rs2_out        <= 5'd0;
            rd_out         <= 5'd0;
            funct3_out     <= 3'd0;
            funct7_5_out   <= 1'b0;
            reg_write_out  <= 1'b0;
            mem_read_out   <= 1'b0;
            mem_write_out  <= 1'b0;
            mem_to_reg_out <= 1'b0;
            alu_src_out    <= 1'b0;
            branch_out     <= 1'b0;
            alu_op_out     <= 2'b00;
            valid_out      <= 1'b0;
        end
        else begin
            pc_out         <= pc_in;
            rs1_data_out   <= rs1_data_in;
            rs2_data_out   <= rs2_data_in;
            imm_out        <= imm_in;
            rs1_out        <= rs1_in;
            rs2_out        <= rs2_in;
            rd_out         <= rd_in;
            funct3_out     <= funct3_in;
            funct7_5_out   <= funct7_5_in;
            reg_write_out  <= reg_write_in;
            mem_read_out   <= mem_read_in;
            mem_write_out  <= mem_write_in;
            mem_to_reg_out <= mem_to_reg_in;
            alu_src_out    <= alu_src_in;
            branch_out     <= branch_in;
            alu_op_out     <= alu_op_in;
            valid_out      <= valid_in;
        end
    end

endmodule
