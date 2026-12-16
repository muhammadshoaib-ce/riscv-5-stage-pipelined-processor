`timescale 1ns / 1ps
// ============================================================
// Module : mem_wb_reg
// Desc   : MEM/WB pipeline register (D14).
//          Always updates. Holds both the ALU result and the
//          loaded data; mem_to_reg picks one in WB.
//          valid_out marks a completed instruction (CPI, D18).
// ------------------------------------------------------------
// Data   : alu_result, read_data, rd
// Control: reg_write, mem_to_reg, valid
// ============================================================
module mem_wb_reg (
    input  wire        clk,
    input  wire        rst,
    input  wire [31:0] alu_result_in,
    input  wire [31:0] read_data_in,
    input  wire [4:0]  rd_in,
    input  wire        reg_write_in,
    input  wire        mem_to_reg_in,
    input  wire        valid_in,
    output reg  [31:0] alu_result_out,
    output reg  [31:0] read_data_out,
    output reg  [4:0]  rd_out,
    output reg         reg_write_out,
    output reg         mem_to_reg_out,
    output reg         valid_out
);

    always @(posedge clk) begin
        if (rst) begin
            alu_result_out <= 32'd0;
            read_data_out  <= 32'd0;
            rd_out         <= 5'd0;
            reg_write_out  <= 1'b0;
            mem_to_reg_out <= 1'b0;
            valid_out      <= 1'b0;
        end
        else begin
            alu_result_out <= alu_result_in;
            read_data_out  <= read_data_in;
            rd_out         <= rd_in;
            reg_write_out  <= reg_write_in;
            mem_to_reg_out <= mem_to_reg_in;
            valid_out      <= valid_in;
        end
    end

endmodule
