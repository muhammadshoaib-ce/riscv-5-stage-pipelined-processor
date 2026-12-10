`timescale 1ns / 1ps
// ============================================================
// Testbench : tb_forwarding_unit
// Desc      : Self-checking test for forwarding_unit.v.
//             Covers no hazard, EX/MEM and MEM/WB forwarding on
//             both inputs, priority (EX/MEM beats MEM/WB),
//             x0 never forwarded, reg_write = 0, A and B from
//             different sources, and a real program sequence.
// ============================================================
module tb_forwarding_unit;

    reg  [4:0] id_ex_rs1, id_ex_rs2;
    reg  [4:0] ex_mem_rd, mem_wb_rd;
    reg        ex_mem_reg_write, mem_wb_reg_write;
    wire [1:0] forward_a, forward_b;

    integer pass_count = 0;
    integer fail_count = 0;

    forwarding_unit dut (
        .id_ex_rs1(id_ex_rs1), .id_ex_rs2(id_ex_rs2),
        .ex_mem_rd(ex_mem_rd), .ex_mem_reg_write(ex_mem_reg_write),
        .mem_wb_rd(mem_wb_rd), .mem_wb_reg_write(mem_wb_reg_write),
        .forward_a(forward_a), .forward_b(forward_b)
    );

    task check;
        input [4:0]    t_rs1, t_rs2;
        input [4:0]    t_mrd;
        input          t_mrw;
        input [4:0]    t_wrd;
        input          t_wrw;
        input [1:0]    exp_a, exp_b;
        input [8*34:1] name;
        begin
            id_ex_rs1 = t_rs1; id_ex_rs2 = t_rs2;
            ex_mem_rd = t_mrd; ex_mem_reg_write = t_mrw;
            mem_wb_rd = t_wrd; mem_wb_reg_write = t_wrw;
            #10;
            if (forward_a === exp_a && forward_b === exp_b) begin
                $display("PASS  %-34s A=%b B=%b", name, forward_a, forward_b);
                pass_count = pass_count + 1;
            end else begin
                $display("FAIL  %-34s A=%b B=%b (expected %b, %b)",
                         name, forward_a, forward_b, exp_a, exp_b);
                fail_count = fail_count + 1;
            end
        end
    endtask

    initial begin
        $display("------ Forwarding unit test start ------");
        //    rs1 rs2  MEM:rd rw   WB:rd rw   expA  expB
        check(1, 2,    5, 1,       6, 1,      2'b00, 2'b00, "No hazard");
        check(1, 2,    1, 1,       6, 1,      2'b10, 2'b00, "EX/MEM -> A (distance 1)");
        check(1, 2,    2, 1,       6, 1,      2'b00, 2'b10, "EX/MEM -> B (distance 1)");
        check(1, 2,    5, 1,       1, 1,      2'b01, 2'b00, "MEM/WB -> A (distance 2)");
        check(1, 2,    5, 1,       2, 1,      2'b00, 2'b01, "MEM/WB -> B (distance 2)");
        check(3, 3,    3, 1,       6, 1,      2'b10, 2'b10, "EX/MEM -> both A and B");
        check(3, 3,    5, 1,       3, 1,      2'b01, 2'b01, "MEM/WB -> both A and B");
        // Priority: both stages write the same register, newest (EX/MEM) wins
        check(4, 4,    4, 1,       4, 1,      2'b10, 2'b10, "Priority: EX/MEM beats MEM/WB");
        check(4, 7,    4, 1,       4, 1,      2'b10, 2'b00, "Priority on A only");
        // A and B from different stages
        check(1, 2,    1, 1,       2, 1,      2'b10, 2'b01, "A from EX/MEM, B from MEM/WB");
        check(1, 2,    2, 1,       1, 1,      2'b01, 2'b10, "A from MEM/WB, B from EX/MEM");
        // x0 is never forwarded
        check(0, 0,    0, 1,       0, 1,      2'b00, 2'b00, "x0 not forwarded");
        check(0, 5,    0, 1,       5, 1,      2'b00, 2'b01, "rs1 = x0 stays 00, B ok");
        // reg_write = 0 (store, branch, bubble): no forwarding
        check(1, 2,    1, 0,       2, 0,      2'b00, 2'b00, "reg_write = 0 no forward");
        check(1, 2,    1, 0,       1, 1,      2'b01, 2'b00, "EX/MEM rw=0, falls to MEM/WB");
        check(1, 2,    1, 1,       1, 0,      2'b10, 2'b00, "MEM/WB rw=0 ignored");
        // Real program sequences
        // add x5,x1,x2 ; sub x6,x5,x3 : x5 in MEM when sub is in EX
        check(5, 3,    5, 1,       9, 1,      2'b10, 2'b00, "add x5 -> sub x6,x5,x3");
        // add x5,.. ; nop ; or x7,x5,x2 : x5 in WB when or is in EX
        check(5, 2,    0, 0,       5, 1,      2'b01, 2'b00, "add x5 ; nop ; or x7,x5,x2");
        // add x5,.. ; sub x5,.. ; and x8,x5,x5 : newest x5 (sub) wins
        check(5, 5,    5, 1,       5, 1,      2'b10, 2'b10, "Two writes to x5, newest wins");
        // sw x5,0(x1) after add x5: store data rs2 = x5 forwarded
        check(1, 5,    5, 1,       9, 1,      2'b00, 2'b10, "SW store data forwarding");
        $display("------ Forwarding unit test end --------");
        $display("PASSED: %0d   FAILED: %0d", pass_count, fail_count);
        $finish;
    end

endmodule
