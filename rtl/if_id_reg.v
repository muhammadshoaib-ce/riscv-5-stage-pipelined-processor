`timescale 1ns / 1ps
// ============================================================
// Module : if_id_reg
// Desc   : IF/ID pipeline register (D14).
//          Holds the fetched instruction and its PC.
//          Priority: rst > flush > stall > normal update.
//          - flush (taken branch, D5): load a bubble
//          - stall (load-use, D7): hold the current values
//          - bubble = instr NOP, valid 0
// ------------------------------------------------------------
// Inputs : clk, rst
//          stall    - 1 = hold (from hazard_detection_unit)
//          flush    - 1 = bubble (from branch logic)
//          pc_in    - PC of the fetched instruction
//          instr_in - instruction from instruction_memory
// Outputs: pc_out, instr_out, valid_out
// ============================================================
module if_id_reg (
    input  wire        clk,
    input  wire        rst,
    input  wire        stall,
    input  wire        flush,
    input  wire [31:0] pc_in,
    input  wire [31:0] instr_in,
    output reg  [31:0] pc_out,
    output reg  [31:0] instr_out,
    output reg         valid_out
);

    localparam NOP = 32'h00000013;

    always @(posedge clk) begin
        if (rst || flush) begin
            pc_out    <= 32'd0;
            instr_out <= NOP;
            valid_out <= 1'b0;
        end
        else if (!stall) begin
            pc_out    <= pc_in;
            instr_out <= instr_in;
            valid_out <= 1'b1;
        end
        // stall: hold
    end

endmodule
