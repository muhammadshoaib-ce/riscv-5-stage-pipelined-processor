`timescale 1ns / 1ps
// ============================================================
// Module : control_unit
// Stage  : ID
// Desc   : Main control unit (D13), first level of the
//          two-level control. Decodes the 12 supported
//          instructions and makes all control signals.
//          Also makes uses_rs1 / uses_rs2 for the hazard
//          unit (D7). Any other instruction is a NOP:
//          all outputs 0, so it writes nothing.
//          Pure combinational, reusable in single-cycle (D19):
//          tie valid = 1 there.
// ------------------------------------------------------------
// Inputs : opcode   - instr[6:0]
//          funct3   - instr[14:12]
//          funct7   - instr[31:25]
//          valid    - IF/ID.valid, 0 = bubble or flushed slot
// Outputs: reg_write  - write rd in WB
//          alu_src    - ALU input B: 0 = rs2, 1 = immediate
//          mem_read   - read data memory (LW)
//          mem_write  - write data memory (SW)
//          mem_to_reg - WB value: 0 = ALU result, 1 = memory data
//          branch     - instruction is BEQ or BNE
//          alu_op     - 00 LW/SW, 01 branch, 10 R-type, 11 I-type
//          uses_rs1   - instruction really reads rs1
//          uses_rs2   - instruction really reads rs2
// ============================================================
module control_unit (
    input  wire [6:0] opcode,
    input  wire [2:0] funct3,
    input  wire [6:0] funct7,
    input  wire       valid,
    output reg        reg_write,
    output reg        alu_src,
    output reg        mem_read,
    output reg        mem_write,
    output reg        mem_to_reg,
    output reg        branch,
    output reg  [1:0] alu_op,
    output reg        uses_rs1,
    output reg        uses_rs2
);

    localparam OP_R_TYPE = 7'b0110011;   // ADD, SUB, XOR, OR, AND
    localparam OP_I_ALU  = 7'b0010011;   // ADDI, ORI, ANDI
    localparam OP_LOAD   = 7'b0000011;   // LW
    localparam OP_STORE  = 7'b0100011;   // SW
    localparam OP_BRANCH = 7'b1100011;   // BEQ, BNE

    // ---- Step 1: is this one of our 12 instructions? ----
    reg is_r, is_i, is_lw, is_sw, is_br;

    always @(*) begin
        is_r  = (opcode == OP_R_TYPE) &&
                ( (funct7 == 7'b0000000 && (funct3 == 3'b000 ||    // ADD
                                            funct3 == 3'b100 ||    // XOR
                                            funct3 == 3'b110 ||    // OR
                                            funct3 == 3'b111)) ||  // AND
                  (funct7 == 7'b0100000 &&  funct3 == 3'b000) );   // SUB
        is_i  = (opcode == OP_I_ALU)  && (funct3 == 3'b000 ||      // ADDI
                                          funct3 == 3'b110 ||      // ORI
                                          funct3 == 3'b111);       // ANDI
        is_lw = (opcode == OP_LOAD)   && (funct3 == 3'b010);
        is_sw = (opcode == OP_STORE)  && (funct3 == 3'b010);
        is_br = (opcode == OP_BRANCH) && (funct3 == 3'b000 ||      // BEQ
                                          funct3 == 3'b001);       // BNE
    end

    // ---- Step 2: control table (D13) ----
    always @(*) begin
        // Default: NOP / bubble, nothing is written
        reg_write  = 1'b0;  alu_src  = 1'b0;
        mem_read   = 1'b0;  mem_write = 1'b0;
        mem_to_reg = 1'b0;  branch   = 1'b0;
        alu_op     = 2'b00;
        uses_rs1   = 1'b0;  uses_rs2 = 1'b0;

        if (valid) begin
            if (is_r) begin
                reg_write = 1'b1;  alu_op = 2'b10;
                uses_rs1  = 1'b1;  uses_rs2 = 1'b1;
            end
            else if (is_i) begin
                reg_write = 1'b1;  alu_src = 1'b1;  alu_op = 2'b11;
                uses_rs1  = 1'b1;
            end
            else if (is_lw) begin
                reg_write = 1'b1;  alu_src = 1'b1;
                mem_read  = 1'b1;  mem_to_reg = 1'b1;  alu_op = 2'b00;
                uses_rs1  = 1'b1;
            end
            else if (is_sw) begin
                alu_src   = 1'b1;  mem_write = 1'b1;  alu_op = 2'b00;
                uses_rs1  = 1'b1;  uses_rs2  = 1'b1;   // rs2 = store data
            end
            else if (is_br) begin
                branch    = 1'b1;  alu_op = 2'b01;
                uses_rs1  = 1'b1;  uses_rs2 = 1'b1;
            end
            // else: unsupported instruction, stays NOP
        end
    end

endmodule
