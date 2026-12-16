`timescale 1ns / 1ps
// ============================================================
// Module : alu_control
// Stage  : EX
// Desc   : Second level of the two-level control (D13).
//          Turns ALUOp (from the main control unit) plus
//          funct3 and funct7[5] into the 4-bit ALU code.
//          Pure combinational, reusable in single-cycle (D19).
// ------------------------------------------------------------
// Inputs : alu_op   - 2-bit ALUOp from control_unit (via ID/EX)
//                     00 = LW/SW, 01 = BEQ/BNE,
//                     10 = R-type, 11 = I-type ALU
//          funct3   - instr[14:12]
//          funct7_5 - instr[30], only used for R-type ADD/SUB
// Outputs: alu_ctrl - 4-bit code for alu.v
// ============================================================
module alu_control (
    input  wire [1:0] alu_op,
    input  wire [2:0] funct3,
    input  wire       funct7_5,
    output reg  [3:0] alu_ctrl
);

    // ALU control codes (must match alu.v)
    localparam ALU_AND = 4'b0000;
    localparam ALU_OR  = 4'b0001;
    localparam ALU_ADD = 4'b0010;
    localparam ALU_XOR = 4'b0011;
    localparam ALU_SUB = 4'b0110;
    localparam ALU_NOP = 4'b1111;   // not used by any instruction, ALU gives 0

    always @(*) begin
        case (alu_op)
            2'b00: alu_ctrl = ALU_ADD;            // LW, SW: address = rs1 + imm
            2'b01: alu_ctrl = ALU_SUB;            // BEQ, BNE: compare rs1 - rs2

            2'b10: begin                          // R-type
                case (funct3)
                    3'b000:  alu_ctrl = funct7_5 ? ALU_SUB : ALU_ADD;
                    3'b100:  alu_ctrl = ALU_XOR;
                    3'b110:  alu_ctrl = ALU_OR;
                    3'b111:  alu_ctrl = ALU_AND;
                    default: alu_ctrl = ALU_NOP;
                endcase
            end

            2'b11: begin                          // I-type ALU: funct7_5 ignored
                case (funct3)
                    3'b000:  alu_ctrl = ALU_ADD;  // ADDI
                    3'b110:  alu_ctrl = ALU_OR;   // ORI
                    3'b111:  alu_ctrl = ALU_AND;  // ANDI
                    default: alu_ctrl = ALU_NOP;
                endcase
            end

            default: alu_ctrl = ALU_NOP;
        endcase
    end

endmodule
