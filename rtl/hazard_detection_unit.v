`timescale 1ns / 1ps
// ============================================================
// Module : hazard_detection_unit
// Stage  : ID
// Desc   : Load-use hazard detection (D7).
//          A load gives its data only at the end of MEM, so an
//          instruction right after it cannot get that value by
//          forwarding. One stall cycle fixes this: after the
//          stall the value comes from MEM/WB through forwarding.
//
//            lw  x5, 0(x1)   IF ID EX MEM WB
//            add x6, x5, x2     IF ID ** EX  MEM WB   (** = stall)
//
//          Condition (all must be true):
//            - the instruction in EX is a load (mem_read = 1)
//            - its rd is not x0
//            - the instruction in ID really reads that register
//              (uses_rs1 / uses_rs2 from the control unit)
//
//          uses_rs1 / uses_rs2 stop false stalls: in I-type and
//          LW, bits [24:20] are immediate bits, not a real rs2.
//          Pure combinational.
// ------------------------------------------------------------
// Inputs : if_id_rs1, if_id_rs2 - source registers in ID
//          if_id_uses_rs1/2     - from control_unit
//          id_ex_mem_read       - instruction in EX is a load
//          id_ex_rd             - its destination register
// Output : stall - 1 for one cycle to hold the pipeline
//
//          Top module wiring:
//            program_counter.pc_en = ~stall       (hold the PC)
//            if_id_reg.stall       =  stall       (hold IF/ID)
//            id_ex_reg.clear       =  stall | branch_flush  (bubble)
// ============================================================
module hazard_detection_unit (
    input  wire [4:0] if_id_rs1,
    input  wire [4:0] if_id_rs2,
    input  wire       if_id_uses_rs1,
    input  wire       if_id_uses_rs2,
    input  wire       id_ex_mem_read,
    input  wire [4:0] id_ex_rd,
    output wire       stall
);

    wire load_in_ex = id_ex_mem_read && (id_ex_rd != 5'd0);

    wire need_rs1 = if_id_uses_rs1 && (id_ex_rd == if_id_rs1);
    wire need_rs2 = if_id_uses_rs2 && (id_ex_rd == if_id_rs2);

    assign stall = load_in_ex && (need_rs1 || need_rs2);

endmodule
