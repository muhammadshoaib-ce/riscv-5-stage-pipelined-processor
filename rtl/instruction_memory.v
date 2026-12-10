`timescale 1ns / 1ps
// ============================================================
// Module : instruction_memory
// Stage  : IF
// Desc   : Instruction ROM (D9, D10, D11, D17).
//          Based on Lab 12. Changes:
//          - program loaded with $readmemh from a .mem file
//          - every word is first filled with NOP, so there
//            are no X values after the end of the program
//          - address outside 0x000 to 0x3FC returns NOP
//          Combinational read, word aligned: mem[addr[9:2]].
// ------------------------------------------------------------
// Params : MEM_FILE - hex file name, one 32-bit word per line
//          DEPTH    - number of words (256 = 1 KB)
// Inputs : addr  - byte address (PC)
// Outputs: instr - 32-bit instruction
// ============================================================
module instruction_memory #(
    parameter MEM_FILE = "program.mem",
    parameter DEPTH    = 256
)(
    input  wire [31:0] addr,
    output wire [31:0] instr
);

    localparam NOP = 32'h00000013;   // addi x0, x0, 0

    reg [31:0] mem [0:DEPTH-1];
    integer i;

    initial begin
        for (i = 0; i < DEPTH; i = i + 1)
            mem[i] = NOP;
        $readmemh(MEM_FILE, mem);
    end

    // Word index = addr / 4. Out-of-range address gives NOP.
    wire [31:0] index = addr >> 2;

    assign instr = (index < DEPTH) ? mem[index[7:0]] : NOP;

endmodule
