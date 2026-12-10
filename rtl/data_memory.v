`timescale 1ns / 1ps
// ============================================================
// Module : data_memory
// Stage  : MEM
// Desc   : Data RAM for LW and SW (D9, D10, D11).
//          - 256 words (1 KB), byte addresses 0x2000 to 0x23FC
//          - write on the rising edge when mem_write = 1
//          - combinational read, gated by mem_read
//          - address outside the range: read gives 0, write ignored
//          - word access only, addr[1:0] is ignored
//          - cleared to 0 by an initial loop, not by reset (D15)
// ------------------------------------------------------------
// Inputs : clk        - clock
//          mem_read   - 1 for LW
//          mem_write  - 1 for SW
//          addr       - byte address (ALU result)
//          write_data - store data (forwarded rs2, from EX/MEM)
// Outputs: read_data  - loaded word (0 when mem_read = 0)
// ============================================================
module data_memory #(
    parameter BASE_ADDR = 32'h00002000,
    parameter DEPTH     = 256
)(
    input  wire        clk,
    input  wire        mem_read,
    input  wire        mem_write,
    input  wire [31:0] addr,
    input  wire [31:0] write_data,
    output wire [31:0] read_data
);

    reg [31:0] mem [0:DEPTH-1];
    integer i;

    initial begin
        for (i = 0; i < DEPTH; i = i + 1)
            mem[i] = 32'd0;
    end

    // Offset from the base, then word index
    wire [31:0] offset   = addr - BASE_ADDR;
    wire [31:0] index    = offset >> 2;
    wire        in_range = (addr >= BASE_ADDR) && (index < DEPTH);

    // Synchronous write
    always @(posedge clk) begin
        if (mem_write && in_range)
            mem[index[7:0]] <= write_data;
    end

    // Combinational read
    assign read_data = (mem_read && in_range) ? mem[index[7:0]] : 32'd0;

endmodule
