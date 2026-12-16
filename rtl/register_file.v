`timescale 1ns / 1ps
// ============================================================
// Module : register_file
// Stage  : ID (read), WB (write)
// Desc   : 32 x 32-bit RISC-V register file (D8).
//          Based on Lab 11, with one addition: an internal
//          write-first bypass for the WB-to-ID hazard.
//          - 2 combinational read ports, 1 rising-edge write port
//          - x0 always reads 0, writes to x0 are ignored
//          - synchronous active-high reset clears all registers (D15)
// ------------------------------------------------------------
// Inputs : clk        - clock, write on rising edge
//          rst        - synchronous reset, active high
//          reg_write  - write enable (from MEM/WB.RegWrite)
//          rs1, rs2   - read addresses (from IF/ID instruction)
//          rd         - write address (from MEM/WB.rd)
//          write_data - data to write (from the WB mux)
// Outputs: read_data1 - value of rs1
//          read_data2 - value of rs2
// ============================================================
module register_file (
    input  wire        clk,
    input  wire        rst,
    input  wire        reg_write,
    input  wire [4:0]  rs1,
    input  wire [4:0]  rs2,
    input  wire [4:0]  rd,
    input  wire [31:0] write_data,
    output wire [31:0] read_data1,
    output wire [31:0] read_data2
);

    reg [31:0] registers [0:31];
    integer i;

    // Read with x0 rule and write-first bypass:
    // if WB is writing the same register this cycle, pass write_data
    // through, so ID gets the new value without waiting for the edge.
    assign read_data1 = (rs1 == 5'd0)                  ? 32'd0      :
                        (reg_write && (rd == rs1))     ? write_data :
                                                         registers[rs1];

    assign read_data2 = (rs2 == 5'd0)                  ? 32'd0      :
                        (reg_write && (rd == rs2))     ? write_data :
                                                         registers[rs2];

    // Synchronous reset and write (same as Lab 11)
    always @(posedge clk) begin
        if (rst) begin
            for (i = 0; i < 32; i = i + 1)
                registers[i] <= 32'd0;
        end
        else if (reg_write && (rd != 5'd0)) begin
            registers[rd] <= write_data;
        end
    end

endmodule
