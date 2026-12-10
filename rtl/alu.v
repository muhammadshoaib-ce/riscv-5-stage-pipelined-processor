`timescale 1ns / 1ps
// ============================================================
// Module : alu
// Stage  : EX
// Desc   : 32-bit ALU for the RV32I subset (D13).
//          Supports AND, OR, ADD, XOR, SUB.
//          Pure combinational, no clock, no pipeline logic,
//          so it can be reused in a single-cycle design (D19).
// ------------------------------------------------------------
// Inputs : a        - operand A (forwarded rs1 value)
//          b        - operand B (forwarded rs2 or immediate)
//          alu_ctrl - 4-bit operation code from alu_control
// Outputs: result   - 32-bit result
//          zero     - 1 when result == 0 (used by BEQ/BNE)
// ============================================================
module alu (
    input  wire [31:0] a,
    input  wire [31:0] b,
    input  wire [3:0]  alu_ctrl,
    output reg  [31:0] result,
    output wire        zero
);

    // ALU control codes (D13)
    localparam ALU_AND = 4'b0000;
    localparam ALU_OR  = 4'b0001;
    localparam ALU_ADD = 4'b0010;
    localparam ALU_XOR = 4'b0011;
    localparam ALU_SUB = 4'b0110;

    always @(*) begin
        case (alu_ctrl)
            ALU_AND: result = a & b;
            ALU_OR : result = a | b;
            ALU_ADD: result = a + b;
            ALU_XOR: result = a ^ b;
            ALU_SUB: result = a - b;
            default: result = 32'd0;   // unused code: safe value, no latch
        endcase
    end

    assign zero = (result == 32'd0);

endmodule
