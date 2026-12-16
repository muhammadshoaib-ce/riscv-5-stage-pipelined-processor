`timescale 1ns / 1ps
// ============================================================
// Module : forwarding_unit
// Stage  : EX
// Desc   : Data forwarding control (D6).
//          Compares the source registers of the instruction in
//          EX with the destination registers of the instructions
//          in MEM and WB. If they match, the newer value is sent
//          to the ALU inputs instead of the old register value.
//          - EX/MEM has priority over MEM/WB (newest value wins)
//          - rd = x0 is never forwarded
//          - no forwarding when reg_write = 0 (also covers bubbles)
//          Distance 3 is handled by the register file bypass (D8).
//          Pure combinational.
// ------------------------------------------------------------
// Inputs : id_ex_rs1, id_ex_rs2     - sources of the instr in EX
//          ex_mem_rd, ex_mem_reg_write   - instr in MEM
//          mem_wb_rd, mem_wb_reg_write   - instr in WB
// Outputs: forward_a, forward_b (for ALU input A / input B)
//            00 = value from ID/EX (register file)
//            10 = ALU result from EX/MEM
//            01 = write-back value from MEM/WB
// ============================================================
module forwarding_unit (
    input  wire [4:0] id_ex_rs1,
    input  wire [4:0] id_ex_rs2,
    input  wire [4:0] ex_mem_rd,
    input  wire       ex_mem_reg_write,
    input  wire [4:0] mem_wb_rd,
    input  wire       mem_wb_reg_write,
    output reg  [1:0] forward_a,
    output reg  [1:0] forward_b
);

    wire ex_mem_ok = ex_mem_reg_write && (ex_mem_rd != 5'd0);
    wire mem_wb_ok = mem_wb_reg_write && (mem_wb_rd != 5'd0);

    // Input A (rs1)
    always @(*) begin
        if (ex_mem_ok && (ex_mem_rd == id_ex_rs1))
            forward_a = 2'b10;
        else if (mem_wb_ok && (mem_wb_rd == id_ex_rs1))
            forward_a = 2'b01;
        else
            forward_a = 2'b00;
    end

    // Input B (rs2)
    always @(*) begin
        if (ex_mem_ok && (ex_mem_rd == id_ex_rs2))
            forward_b = 2'b10;
        else if (mem_wb_ok && (mem_wb_rd == id_ex_rs2))
            forward_b = 2'b01;
        else
            forward_b = 2'b00;
    end

endmodule
