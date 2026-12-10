`timescale 1ns / 1ps
// ============================================================
// Module : imm_gen
// Stage  : ID
// Desc   : Immediate generator (D12).
//          Picks the immediate format from the opcode and
//          sign-extends it to 32 bits.
//          Pure combinational, reusable in single-cycle (D19).
// ------------------------------------------------------------
// Inputs : instr - 32-bit instruction (from IF/ID)
// Outputs: imm   - 32-bit sign-extended immediate
//
//   Format | Opcode           | Used by
//   I      | 0010011, 0000011 | ADDI, ANDI, ORI, LW
//   S      | 0100011          | SW
//   B      | 1100011          | BEQ, BNE (bit 0 is always 0)
//   other  | -                | R-type, unknown -> imm = 0
// ============================================================
module imm_gen (
    input  wire [31:0] instr,
    output reg  [31:0] imm
);

    localparam OP_I_ALU  = 7'b0010011;   // ADDI, ANDI, ORI
    localparam OP_LOAD   = 7'b0000011;   // LW
    localparam OP_STORE  = 7'b0100011;   // SW
    localparam OP_BRANCH = 7'b1100011;   // BEQ, BNE

    wire [6:0] opcode = instr[6:0];

    always @(*) begin
        case (opcode)
            // I-type: imm[11:0] = instr[31:20]
            OP_I_ALU,
            OP_LOAD:   imm = {{20{instr[31]}}, instr[31:20]};

            // S-type: imm[11:5] = instr[31:25], imm[4:0] = instr[11:7]
            OP_STORE:  imm = {{20{instr[31]}}, instr[31:25], instr[11:7]};

            // B-type: imm[12|10:5|4:1|11], imm[0] = 0
            OP_BRANCH: imm = {{19{instr[31]}}, instr[31], instr[7],
                              instr[30:25], instr[11:8], 1'b0};

            default:   imm = 32'd0;
        endcase
    end

endmodule
