`timescale 1ns / 1ps
// ============================================================
// Module : program_counter
// Stage  : IF
// Desc   : 32-bit Program Counter (D15, D7, D5).
//          Based on Lab 10. Change: the PC+4 / branch mux is
//          now OUTSIDE this module (in the top), so the PC
//          only stores the next address it is given.
//          - synchronous active-high reset, PC = 0x00000000
//          - pc_en = 0 holds the PC (load-use stall)
// ------------------------------------------------------------
// Inputs : clk     - clock, update on rising edge
//          rst     - synchronous reset, active high
//          pc_en   - 1 = load pc_next, 0 = hold (stall)
//          pc_next - next PC (PC+4 or branch target, from top)
// Outputs: pc      - current PC, goes to instruction memory
// ============================================================
module program_counter (
    input  wire        clk,
    input  wire        rst,
    input  wire        pc_en,
    input  wire [31:0] pc_next,
    output reg  [31:0] pc
);

    always @(posedge clk) begin
        if (rst)
            pc <= 32'h00000000;
        else if (pc_en)
            pc <= pc_next;
        // else: hold the current value (stall)
    end

endmodule
