`timescale 1ns / 1ps
// ============================================================
// Testbench : tb_hazard_detection_unit
// Desc      : Self-checking test for hazard_detection_unit.v.
//             Covers real instruction pairs: load-use on rs1,
//             rs2 and both, the uses_rs flags that stop false
//             stalls, rd = x0, a non-load in EX, branch and
//             store after a load, and a bubble in EX.
// ============================================================
module tb_hazard_detection_unit;

    reg  [4:0] if_id_rs1, if_id_rs2, id_ex_rd;
    reg        if_id_uses_rs1, if_id_uses_rs2, id_ex_mem_read;
    wire       stall;

    integer pass_count = 0;
    integer fail_count = 0;

    hazard_detection_unit dut (
        .if_id_rs1(if_id_rs1), .if_id_rs2(if_id_rs2),
        .if_id_uses_rs1(if_id_uses_rs1), .if_id_uses_rs2(if_id_uses_rs2),
        .id_ex_mem_read(id_ex_mem_read), .id_ex_rd(id_ex_rd),
        .stall(stall)
    );

    task check;
        input [4:0]    t_rs1, t_rs2;
        input          t_u1, t_u2;
        input          t_mr;
        input [4:0]    t_rd;
        input          exp_stall;
        input [8*40:1] name;
        begin
            if_id_rs1 = t_rs1; if_id_rs2 = t_rs2;
            if_id_uses_rs1 = t_u1; if_id_uses_rs2 = t_u2;
            id_ex_mem_read = t_mr; id_ex_rd = t_rd;
            #10;
            if (stall === exp_stall) begin
                $display("PASS  %-40s stall=%b", name, stall);
                pass_count = pass_count + 1;
            end else begin
                $display("FAIL  %-40s stall=%b (expected %b)", name, stall, exp_stall);
                fail_count = fail_count + 1;
            end
        end
    endtask

    initial begin
        $display("------ Hazard detection unit test start ------");
        //    rs1 rs2  u1 u2  memrd rd  stall
        // ---- Load-use hazards: must stall ----
        check(5, 2,   1, 1,   1,    5,  1'b1, "lw x5 ; add x6,x5,x2  (rs1)");
        check(2, 5,   1, 1,   1,    5,  1'b1, "lw x5 ; add x6,x2,x5  (rs2)");
        check(5, 5,   1, 1,   1,    5,  1'b1, "lw x5 ; add x6,x5,x5  (both)");
        check(5, 9,   1, 0,   1,    5,  1'b1, "lw x5 ; addi x6,x5,1  (I-type)");
        check(5, 2,   1, 1,   1,    5,  1'b1, "lw x5 ; beq x5,x2     (branch)");
        check(5, 2,   1, 1,   1,    5,  1'b1, "lw x5 ; sw x2,0(x5)   (address)");
        check(1, 5,   1, 1,   1,    5,  1'b1, "lw x5 ; sw x5,0(x1)   (store data)");
        check(5, 9,   1, 0,   1,    5,  1'b1, "lw x5 ; lw x6,0(x5)   (load after load)");
        // ---- uses_rs flags stop false stalls ----
        check(1, 5,   1, 0,   1,    5,  1'b0, "addi: rs2 field is immediate, no stall");
        check(1, 5,   1, 0,   1,    5,  1'b0, "lw x6,..(x1): rs2 not used");
        check(5, 2,   0, 1,   1,    5,  1'b0, "uses_rs1 = 0, no stall");
        check(5, 5,   0, 0,   1,    5,  1'b0, "bubble in ID (no sources)");
        // ---- No hazard ----
        check(1, 2,   1, 1,   1,    5,  1'b0, "lw x5 ; add x6,x1,x2  (no match)");
        check(5, 2,   1, 1,   0,    5,  1'b0, "add x5 in EX (not a load)");
        check(0, 0,   1, 1,   1,    0,  1'b0, "lw x0 : rd = x0, no stall");
        check(0, 2,   1, 1,   1,    0,  1'b0, "rd = x0 and rs1 = x0");
        check(5, 2,   1, 1,   0,    0,  1'b0, "bubble in EX (memrd=0, rd=0)");
        // ---- Distance 2: load already in MEM, forwarding handles it ----
        check(5, 2,   1, 1,   0,    5,  1'b0, "lw x5 ; nop ; add x6,x5,x2");
        $display("------ Hazard detection unit test end --------");
        $display("PASSED: %0d   FAILED: %0d", pass_count, fail_count);
        $finish;
    end

endmodule
