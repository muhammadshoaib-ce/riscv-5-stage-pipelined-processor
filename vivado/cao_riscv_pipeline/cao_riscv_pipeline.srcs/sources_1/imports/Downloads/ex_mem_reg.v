`timescale 1ns / 1ps
// ============================================================
// Module : ex_mem_reg
// Desc   : EX/MEM pipeline register (D14).
//          Always updates (no stall or flush here).
//          store_data is the FORWARDED rs2 value (D6), so SW
//          stores the newest value.
//          Branch fields are not carried: branches finish in EX.
// ------------------------------------------------------------
// Data   : alu_result, store_data, rd
// Control: reg_write, mem_read, mem_write, mem_to_reg, valid
// ============================================================
module ex_mem_reg (
    input  wire        clk,
    input  wire        rst,
    input  wire [31:0] alu_result_in,
    input  wire [31:0] store_data_in,
    input  wire [4:0]  rd_in,
    input  wire        reg_write_in,
    input  wire        mem_read_in,
    input  wire        mem_write_in,
    input  wire        mem_to_reg_in,
    input  wire        valid_in,
    output reg  [31:0] alu_result_out,
    output reg  [31:0] store_data_out,
    output reg  [4:0]  rd_out,
    output reg         reg_write_out,
    output reg         mem_read_out,
    output reg         mem_write_out,
    output reg         mem_to_reg_out,
    output reg         valid_out
);

    always @(posedge clk) begin
        if (rst) begin
            alu_result_out <= 32'd0;
            store_data_out <= 32'd0;
            rd_out         <= 5'd0;
            reg_write_out  <= 1'b0;
            mem_read_out   <= 1'b0;
            mem_write_out  <= 1'b0;
            mem_to_reg_out <= 1'b0;
            valid_out      <= 1'b0;
        end
        else begin
            alu_result_out <= alu_result_in;
            store_data_out <= store_data_in;
            rd_out         <= rd_in;
            reg_write_out  <= reg_write_in;
            mem_read_out   <= mem_read_in;
            mem_write_out  <= mem_write_in;
            mem_to_reg_out <= mem_to_reg_in;
            valid_out      <= valid_in;
        end
    end

endmodule
