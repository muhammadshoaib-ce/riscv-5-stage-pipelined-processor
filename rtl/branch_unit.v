`timescale 1ns / 1ps
// ============================================================
// Module : branch_unit
// Stage  : EX
// Desc   : Branch decision and target address (D2, D4).
//          Branches are resolved in EX, so the ALU has already
//          done rs1 - rs2 and given the zero flag. This module
//          only reads that flag and funct3:
//            BEQ (funct3 = 000) : taken when zero = 1
//            BNE (funct3 = 001) : taken when zero = 0
//          Resolving in EX means the branch operands come from
//          the forwarding muxes, so no extra hazard logic is
//          needed. The cost is a 2-cycle penalty on a taken
//          branch (predict not taken, D3).
//
//          Target = ID/EX.pc + imm. No shift is needed, because
//          imm_gen already puts bit 0 = 0 in the B-type immediate
//          (D12).
//          Pure combinational.
// ------------------------------------------------------------
// Inputs : branch - 1 when the instruction in EX is BEQ or BNE
//          funct3 - instr[14:12] from ID/EX
//          zero   - ALU zero flag (result of rs1 - rs2)
//          pc     - ID/EX.pc, the branch's own address
//          imm    - ID/EX.imm, the sign-extended B-type offset
// Outputs: branch_taken  - 1 to load the PC and flush
//          branch_target - address to jump to
//
//          Top module wiring:
//            pc_next = branch_taken ? branch_target : pc + 4
//            if_id_reg.flush = branch_taken
//            id_ex_reg.clear = branch_taken | stall     (D5)
// ============================================================
module branch_unit (
    input  wire        branch,
    input  wire [2:0]  funct3,
    input  wire        zero,
    input  wire [31:0] pc,
    input  wire [31:0] imm,
    output reg         branch_taken,
    output wire [31:0] branch_target
);

    localparam F3_BEQ = 3'b000;
    localparam F3_BNE = 3'b001;

    always @(*) begin
        if (branch) begin
            case (funct3)
                F3_BEQ:  branch_taken =  zero;
                F3_BNE:  branch_taken = ~zero;
                default: branch_taken = 1'b0;   // not in our 12 instructions
            endcase
        end else begin
            branch_taken = 1'b0;
        end
    end

    assign branch_target = pc + imm;

endmodule
