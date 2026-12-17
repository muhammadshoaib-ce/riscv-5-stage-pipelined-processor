<a name="top"></a>

<div align="center">


# 5-Stage Pipelined RISC-V Processor

![Verilog](https://img.shields.io/badge/HDL-Verilog-1E88E5?style=for-the-badge)
![Vivado](https://img.shields.io/badge/AMD%20Vivado-2018.2-ED1C24?style=for-the-badge&logo=amd&logoColor=white)
![RISC-V](https://img.shields.io/badge/ISA-RV32I%20subset-283272?style=for-the-badge&logo=riscv&logoColor=white)
![Ripes](https://img.shields.io/badge/Ripes-cross%20checked-00897B?style=for-the-badge)
![Course](https://img.shields.io/badge/CAO-Computer%20Architecture%20%26%20Organization-7C3AED?style=for-the-badge)
![Tests](https://img.shields.io/badge/tests-187%20vectors%20%2B%209%20programs-brightgreen?style=for-the-badge)
![CPI](https://img.shields.io/badge/Average%20CPI-1.390-0076A8?style=for-the-badge)
![Status](https://img.shields.io/badge/Status-Completed-brightgreen?style=for-the-badge)

<img src="sim/ripes/5%20stage%20processor/RISC-V%20Five-Stage%20Pipeline%20Processor.jpeg" width="1000" alt="RISC-V 5-Stage Pipelined Processor">

**CAO Project, Fall 2026**
Department of Computer Engineering, Bahria University Islamabad

</div>

---

## Table of Contents

1. [Project Overview](#1-project-overview)
2. [Pipeline Architecture](#2-pipeline-architecture)
3. [Supported Instructions](#3-supported-instructions)
4. [Datapath and Control Unit](#4-datapath-and-control-unit)
5. [Hazard Handling](#5-hazard-handling)
6. [Design Decisions](#6-design-decisions)
7. [Repository Structure](#7-repository-structure)
8. [Verilog Modules](#8-verilog-modules)
9. [Tools and How to Run](#9-tools-and-how-to-run)
10. [Verification](#10-verification)
11. [Performance Evaluation](#11-performance-evaluation)
12. [Documentation](#12-documentation)
13. [Limitations and Future Work](#13-limitations-and-future-work)
14. [Team](#14-team)

<div align="right"><a href="#top">Back to top</a></div>

---

## 1. Project Overview

This project implements a working 32-bit RISC-V microprocessor that executes real assembly programs. The processor splits instruction execution across five pipeline stages, so up to five instructions are in flight at the same time and one instruction completes every clock cycle in the ideal case.

### Objectives

- Design a complete RISC-V datapath and control unit from scratch in Verilog HDL.
- Implement five stage pipelining with four pipeline registers.
- Identify and resolve data hazards using a forwarding unit.
- Handle the load-use hazard using pipeline stalls and bubbles.
- Handle control hazards using pipeline flushing.
- Verify every module individually and the complete processor with self checking testbenches.
- Measure CPI and compare performance against a single-cycle implementation.

### At a Glance

| Property | Value |
| --- | --- |
| Architecture | RISC-V RV32I subset |
| Data width | 32-bit |
| Pipeline stages | 5 (IF, ID, EX, MEM, WB) |
| Pipeline registers | 4 (IF/ID, ID/EX, EX/MEM, MEM/WB) |
| Instructions supported | 12 |
| Register file | 32 registers x 32-bit, x0 hardwired to zero |
| Memory organisation | Harvard, 256 words each |
| Design modules | 16 Verilog files |
| Testbenches | 13 (12 module level, 1 processor level) |
| Test programs | 9 RISC-V assembly programs |
| Average CPI | 1.390 |
| Speedup over single-cycle | 2.88x |

<div align="right"><a href="#top">Back to top</a></div>

---

## 2. Pipeline Architecture

### Block Diagram

![Processor Block Diagram](docs/architecture/processor_block_diagram.png)

The five stage bands are marked along the top. The four pipeline registers are the dark vertical bars. The hazard detection unit and the forwarding unit are drawn in the stages where they operate. Data paths are black, control signals blue, forwarding paths purple, and the stall and flush signals red.

### The Five Stages

| Stage | Name | Work done in this stage |
| --- | --- | --- |
| **IF** | Instruction Fetch | Read the instruction at the current PC and compute PC + 4. |
| **ID** | Instruction Decode | Decode the opcode, read rs1 and rs2 from the register file, build the immediate, and check for a load-use hazard. |
| **EX** | Execute | Select the ALU operands through the forwarding muxes, perform the ALU operation, decide the branch and compute the branch target. |
| **MEM** | Memory Access | Read or write data memory for LW and SW. Other instructions pass straight through. |
| **WB** | Write Back | Write the ALU result or the loaded word back into the register file. |

Each stage uses a different part of the hardware, which is why they can overlap. The instruction memory is used only in IF and the data memory only in MEM, so a Harvard organisation with two separate memories lets both happen in the same cycle without a structural hazard.

### Pipeline Registers

A pipeline register is a bank of flip flops between two stages. It holds everything the later stages still need: the data values, the register numbers and the control signals that have not yet been consumed. Control signals are generated once in ID and then travel with the instruction, which is why each register carries fewer control bits than the one before it.

| Register | Data fields | Control fields |
| --- | --- | --- |
| **IF/ID** | `pc`, `instruction` | `valid` |
| **ID/EX** | `pc`, `rs1_data`, `rs2_data`, `imm`, `rs1`, `rs2`, `rd`, `funct3`, `funct7[5]` | `reg_write`, `mem_read`, `mem_write`, `mem_to_reg`, `alu_src`, `branch`, `alu_op`, `valid` |
| **EX/MEM** | `alu_result`, `store_data`, `rd` | `reg_write`, `mem_read`, `mem_write`, `mem_to_reg`, `valid` |
| **MEM/WB** | `alu_result`, `read_data`, `rd` | `reg_write`, `mem_to_reg`, `valid` |

Three of the registers also accept extra control from the hazard logic:

- **IF/ID** can hold its value during a stall, or be flushed on a taken branch.
- **ID/EX** can be cleared, which replaces the instruction with a bubble.
- **EX/MEM** and **MEM/WB** always update, because once an instruction has reached the Memory stage it must be allowed to finish.

Every pipeline register carries a `valid` bit. A bubble has `valid = 0` and writes nothing, which also makes it possible to count retired instructions at the Write Back stage for the CPI measurement.

### Cycle by Cycle Execution

The table below is taken from the simulation of test program 1. It shows the instruction in the Execute stage on each clock edge, the ALU result it produces, and the two forwarding selects chosen for it.

| Time | Instruction in EX | ALU result | `forward_a` | `forward_b` | Written back this cycle |
| --- | --- | --- | --- | --- | --- |
| 50 ns | `addi x1, x0, 5` | 5 | `00` | `00` | none |
| 60 ns | `addi x2, x0, 10` | 10 | `00` | `00` | none |
| 70 ns | `add x3, x1, x2` | 15 | `01` | `10` | `x1 = 5` |
| 80 ns | `sub x4, x2, x1` | 5 | `01` | `00` | `x2 = 10` |
| 90 ns | `addi x5, x0, 1024` | 1024 | `00` | `00` | `x3 = 15` |
| 100 ns | `add x5, x5, x5` | 2048 | `10` | `10` | `x4 = 5` |
| 110 ns | `add x5, x5, x5` | 4096 | `10` | `10` | `x5 = 1024` |

Two rows are worth reading closely. At **70 ns** the instruction `add x3, x1, x2` needs `x1` and `x2`, and neither has reached the register file yet: `x2` comes from EX/MEM (`10`) and `x1` from MEM/WB (`01`). At **100 ns** both operands of `add x5, x5, x5` come from the instruction immediately before it, so both selects are `10` and `x5` doubles every cycle.

<div align="right"><a href="#top">Back to top</a></div>

---

## 3. Supported Instructions

The processor supports twelve instructions from the RV32I base set and treats any other opcode as a NOP.

| Group | Instructions | Format | Operation |
| --- | --- | --- | --- |
| Arithmetic | `ADD`, `SUB` | R | `rd = rs1 + rs2`, `rd = rs1 - rs2` |
| Logical | `AND`, `OR`, `XOR` | R | Bitwise operation on rs1 and rs2 |
| Immediate | `ADDI`, `ANDI`, `ORI` | I | Operation on rs1 and a sign extended immediate |
| Memory | `LW`, `SW` | I, S | Load or store a 32-bit word at `rs1 + immediate` |
| Branch | `BEQ`, `BNE` | B | Branch to `PC + immediate` when the condition holds |

### Instruction Encoding

| Instruction | Opcode | funct3 | funct7[5] | Format |
| --- | --- | --- | --- | --- |
| `ADD` | `0110011` | `000` | `0` | R |
| `SUB` | `0110011` | `000` | `1` | R |
| `AND` | `0110011` | `111` | `0` | R |
| `OR` | `0110011` | `110` | `0` | R |
| `XOR` | `0110011` | `100` | `0` | R |
| `ADDI` | `0010011` | `000` | - | I |
| `ANDI` | `0010011` | `111` | - | I |
| `ORI` | `0010011` | `110` | - | I |
| `LW` | `0000011` | `010` | - | I |
| `SW` | `0100011` | `010` | - | S |
| `BEQ` | `1100011` | `000` | - | B |
| `BNE` | `1100011` | `001` | - | B |

### Instruction Formats

| Format | 31 to 25 | 24 to 20 | 19 to 15 | 14 to 12 | 11 to 7 | 6 to 0 |
| --- | --- | --- | --- | --- | --- | --- |
| R | funct7 | rs2 | rs1 | funct3 | rd | opcode |
| I | imm[11:0] | | rs1 | funct3 | rd | opcode |
| S | imm[11:5] | rs2 | rs1 | funct3 | imm[4:0] | opcode |
| B | imm[12,10:5] | rs2 | rs1 | funct3 | imm[4:1,11] | opcode |

The B-type format stores the branch offset in a scattered way. The immediate generator reassembles it and sign extends it to 32 bits, with bit 0 always zero because branch targets are even addresses. Because this bit is already in place, the branch unit adds the immediate to the PC directly and needs no shift.

<div align="right"><a href="#top">Back to top</a></div>

---

## 4. Datapath and Control Unit

### Datapath

![Datapath Architecture](docs/architecture/datapath_architecture.png)

The datapath diagram shows the processor at signal level. It adds the control fields carried inside each pipeline register, the two forwarding multiplexers on the ALU inputs with their select codes, the ALUSrc multiplexer and the write-back multiplexer.

### Two Level Control

Control is organised in two levels. The main control unit in ID looks only at the opcode and produces the high level signals, including a 2-bit `ALUOp`. The ALU control in EX then combines `ALUOp` with `funct3` and `funct7[5]` to produce the exact 4-bit ALU operation code. This split keeps the main control table small and means a new ALU operation can be added by changing only the second level.

| `ALUOp` | Instruction group | ALU operation needed |
| --- | --- | --- |
| `00` | `LW` and `SW` | ADD, to compute the address |
| `01` | `BEQ` and `BNE` | SUB, to produce the zero flag |
| `10` | R-type | Chosen from `funct3` and `funct7[5]` |
| `11` | I-type ALU | Chosen from `funct3` |

| Operation | ALU code | Used by |
| --- | --- | --- |
| AND | `0000` | `AND`, `ANDI` |
| OR | `0001` | `OR`, `ORI` |
| ADD | `0010` | `ADD`, `ADDI`, `LW`, `SW` |
| XOR | `0011` | `XOR` |
| SUB | `0110` | `SUB`, `BEQ`, `BNE` |

The ALU is purely combinational. It takes two 32-bit operands and a 4-bit operation code, and produces a 32-bit result together with a zero flag. The zero flag is a test of whether the result is zero, and it is what the branch unit uses to decide `BEQ` and `BNE` after the ALU has computed `rs1 - rs2`.

### Memory Organisation

| Property | Instruction memory | Data memory |
| --- | --- | --- |
| Size | 256 words (1 KB) | 256 words (1 KB) |
| Address range | `0x00000000` to `0x000003FC` | `0x00002000` to `0x000023FC` |
| Access | Read only | Read and write |
| Read timing | Combinational | Combinational, gated by `mem_read` |
| Write timing | Not applicable | Rising clock edge when `mem_write` is 1 |
| Initial contents | NOP, then loaded by `$readmemh` | All zero |
| Out of range access | Returns NOP | Read gives zero, write is ignored |

Both memories accept word access only, so the low two bits of the address are ignored. Filling the instruction memory with NOP before loading a program means the pipeline continues to fetch valid instructions past the end of the program instead of reading unknown values.

<div align="right"><a href="#top">Back to top</a></div>

---

## 5. Hazard Handling

A pipeline creates problems that a single-cycle processor does not have. Because several instructions are in flight at once, an instruction may need a value that an earlier instruction has not yet written, or the processor may fetch instructions that turn out to be on the wrong side of a branch.

### 5.1 Data Hazards and Forwarding

A read after write hazard happens when an instruction reads a register that an earlier instruction is still in the process of writing. The register file writes in the Write Back stage, which is three stages after Execute, so without help an instruction would read a stale value.

```
add x3, x1, x2      IF  ID  EX  MEM WB
sub x4, x3, x1          IF  ID  EX  MEM WB
```

Here `SUB` reaches Execute in the same cycle in which `ADD` reaches Memory. The result of the `ADD` already exists at the output of EX/MEM, even though it has not been written to the register file. The forwarding unit detects the match and sets the ALU input select to `10`, so the ALU takes the value from EX/MEM instead of from the register file. No cycle is lost.

```verilog
wire ex_mem_ok = ex_mem_reg_write && (ex_mem_rd != 5'd0);
wire mem_wb_ok = mem_wb_reg_write && (mem_wb_rd != 5'd0);

always @(*) begin
    if      (ex_mem_ok && ex_mem_rd == id_ex_rs1) forward_a = 2'b10;
    else if (mem_wb_ok && mem_wb_rd == id_ex_rs1) forward_a = 2'b01;
    else                                          forward_a = 2'b00;
end
```

The EX/MEM test is written first, so it wins when both match. That is correct, because the instruction in MEM is newer than the instruction in WB and therefore holds the value the program expects. Checking that the destination is not `x0` prevents a false forward from any instruction that writes to the zero register, and checking `reg_write` prevents forwarding from a bubble.

| Distance between instructions | Where the value is | Solution | Cost |
| --- | --- | --- | --- |
| 1 (ALU result) | EX/MEM register | Forward, select `10` | No stall |
| 2 | MEM/WB register | Forward, select `01` | No stall |
| 3 | Being written to the register file | Write-first bypass inside the register file | No stall |
| 1 (load result) | Not ready yet | Stall one cycle, then forward | One cycle |

<div align="center">
<img src="sim/waveforms%20images/tb_forwarding_unit_waveform.png" width="820" alt="Forwarding unit waveform">
<br><sub><i>Forwarding unit testbench: both select signals respond to every combination of matching destination registers</i></sub>
</div>

### 5.2 Load-Use Hazard and Stalling

A load is different from an arithmetic instruction because its result is not ready at the end of Execute. It comes out of data memory at the end of Memory. If the next instruction needs that value, there is nothing to forward at the moment it is required.

```
lw  x5, 0(x1)       IF  ID  EX  MEM WB
add x6, x5, x2          IF  ID  **  EX  MEM WB      (** = stall)
```

The hazard detection unit raises `stall` for one cycle:

```verilog
assign stall = id_ex_mem_read && (id_ex_rd != 5'd0) &&
               ((if_id_uses_rs1 && (id_ex_rd == if_id_rs1)) ||
                (if_id_uses_rs2 && (id_ex_rd == if_id_rs2)));
```

When `stall` is high the program counter and IF/ID hold their values, so the same instruction is decoded again in the next cycle, and ID/EX is cleared so that a bubble moves forward instead. One cycle later the load has reached MEM/WB and ordinary forwarding supplies the value.

The `uses_rs1` and `uses_rs2` signals come from the control unit and state whether the instruction really reads each source register. This matters because in an I-type instruction and in a load, bits 24 down to 20 are part of the immediate and not a register number. Without these signals the processor would stall whenever those bits happened to match the destination of a load in Execute. Section 10.4 shows a real case where this makes a measurable difference.

The trace below comes from the same simulation and shows one stall followed by one taken branch.

| Time | `stall` | `branch_taken` | PC | Instruction in Decode | What happens |
| --- | --- | --- | --- | --- | --- |
| 130 ns | 0 | 0 | `0x28` | `lw x6, 0(x5)` | The load is decoded normally |
| 140 ns | **1** | 0 | `0x2c` | `add x7, x6, x1` | Load-use hazard found, stall raised |
| 150 ns | 0 | 0 | `0x2c` | `add x7, x6, x1` | PC and IF/ID held, a bubble enters EX |
| 160 ns | 0 | 0 | `0x30` | `beq x1, x1, L1` | `add x7` completes in EX with the forwarded load value, 20 |
| 170 ns | 0 | **1** | `0x34` | `addi x8, x0, 99` | Branch taken in EX, this instruction is flushed |
| 180 ns | 0 | 0 | `0x38` | NOP (bubble) | PC jumps to `L1` and the pipeline refills |

Note that the PC holds the same value at 140 ns and 150 ns, which is the stall, and then jumps from `0x34` to `0x38` at 180 ns, which is the branch.

<div align="center">
<img src="sim/waveforms%20images/tb_hazard_detection_unit_waveform.png" width="820" alt="Hazard detection unit waveform">
<br><sub><i>Hazard detection unit testbench: stall rises only for a true load-use dependency</i></sub>
</div>

### 5.3 Control Hazards and Flushing

When the processor fetches a branch, it does not know whether the branch will be taken until the branch is resolved in Execute. By then, two more instructions have already entered the pipeline. The policy used here is **predict not taken**.

If the branch is not taken, the prediction was right and nothing has to be done. If the branch is taken, the branch unit raises `branch_taken`, which does three things in the same cycle:

1. The PC is loaded with the branch target instead of PC + 4.
2. IF/ID is flushed, which replaces the instruction fetched in that cycle with a bubble.
3. ID/EX is cleared, which turns the instruction that was in Decode into a bubble.

```
beq x1, x2, target      IF  ID  EX  MEM WB
instruction A               IF  ID  --  (flushed, becomes a bubble)
instruction B                   IF  --  (flushed, becomes a bubble)
target instruction                  IF  ID  EX  MEM WB
```

A bubble has its valid bit set to zero and all control signals set to zero, so it writes neither a register nor memory. The cost of a taken branch is two cycles. A branch that is not taken costs nothing.

In the top module the PC enable is written as `pc_en = ~stall | branch_taken`, so a flush always has priority over a stall.

<div align="center">
<img src="sim/waveforms%20images/tb_branch_unit_wavefoem.png" width="820" alt="Branch unit waveform">
<br><sub><i>Branch unit testbench: BEQ and BNE taken and not taken, with the computed branch target</i></sub>
</div>

### 5.4 Pipeline Timing Diagram

![Pipeline Timing Diagram](docs/architecture/pipeline_timing_prog1.png)

The diagram traces test program 1, which contains a forwarding case, a load-use stall and two taken branches. Each row is one instruction and each column is one clock cycle. The program contains 15 instructions, one stall and two taken branches, giving `15 + 4 + 1 + 4 = 24` cycles.

<div align="right"><a href="#top">Back to top</a></div>

---

## 6. Design Decisions

Several choices had to be made that the specification leaves open. They were fixed before coding started and followed in every module, so the design stayed consistent.

### Branch Handling

| Decision | Reason | Module |
| --- | --- | --- |
| Branches are resolved in the Execute stage. | The operands already pass through the forwarding muxes and the ALU already computes `rs1 - rs2`, so no extra comparator or forwarding path is needed. | `branch_unit` |
| Predict not taken. A taken branch flushes IF/ID and clears ID/EX. | Needs no prediction hardware. The two wrong-path instructions become bubbles, so the penalty is a fixed two cycles. | `branch_unit`, `if_id_reg`, `id_ex_reg` |
| Branch target is `PC + immediate`, computed inside the branch unit. | `imm_gen` already places bit 0 at zero in the B-type immediate, so no shift is needed. | `branch_unit`, `imm_gen` |

### Data Hazards

| Decision | Reason | Module |
| --- | --- | --- |
| Forwarding from EX/MEM (select `10`) and MEM/WB (select `01`). EX/MEM has priority, `x0` is never forwarded, and store data also uses the forwarded value. | Removes the stall for every dependency on an ALU result. EX/MEM holds the newer value, so it must win. | `forwarding_unit`, `ex_mem_reg` |
| The register file writes on the rising edge and bypasses the write value to its read ports. | Covers a dependency three instructions apart without a third forwarding path. | `register_file` |
| A load-use hazard causes a one cycle stall and a bubble. The control unit supplies `uses_rs1` and `uses_rs2`. | Load data is not ready in time for forwarding. The two signals prevent false stalls on I-type instructions and loads, which have no real rs2. | `hazard_detection_unit`, `control_unit` |

### Control and Datapath

| Decision | Reason | Module |
| --- | --- | --- |
| Two level control: the main control unit makes a 2-bit `ALUOp`, and the ALU control turns it into a 4-bit ALU code. | Keeps the main decoder small. A new ALU operation only changes the second level. | `control_unit`, `alu_control`, `alu` |
| Only the twelve required instructions are decoded. Any other opcode becomes a NOP. | An unsupported instruction can never write a register or memory. | `control_unit` |
| Every pipeline register carries a valid bit. | Bubbles have `valid = 0` and write nothing, and retired instructions can be counted at WB for the CPI. | all pipeline registers |
| Combinational modules contain no pipeline specific logic. | The same files can be reused in a single-cycle design. | `alu`, `alu_control`, `control_unit`, `imm_gen` |

### Memory, Clock and Scope

| Decision | Reason | Module |
| --- | --- | --- |
| Separate instruction and data memories (Harvard). | IF and MEM work in the same cycle without a structural hazard. | `instruction_memory`, `data_memory` |
| 256 words (1 KB) each, word access only. | Enough for all test programs. `LW` and `SW` only access full words. | `instruction_memory`, `data_memory` |
| Instruction memory is filled with NOP before the program is loaded. Data memory is cleared by an initial loop, not by reset. | No unknown values after the end of a program. A real RAM block has no reset input. | `instruction_memory`, `data_memory` |
| One clock, rising edge only. Reset is synchronous and active high and sets the PC to 0. | Simple and predictable timing across every module. | all sequential modules |
| The single-cycle comparison uses the built-in single-cycle processor of Ripes. | Gives an independent reference without writing and verifying a second Verilog design. | not applicable |
| No cache is implemented. | Not in the project requirements, and both memories answer in one cycle. | not applicable |

<div align="right"><a href="#top">Back to top</a></div>

---

## 7. Repository Structure

```
riscv-5-stage-pipelined-processor/
├── rtl/                          16 Verilog design modules
├── tb/                           13 Verilog testbenches
├── programs/
│   └── asm/                      9 RISC-V assembly test programs
├── sim/
│   ├── Tcl Cosole/               Vivado console output screenshots
│   ├── waveforms/                Vivado waveform configuration files (.wcfg)
│   ├── waveforms images/         Vivado waveform screenshots
│   └── ripes/
│       ├── 5 stage processor/    Ripes 5-stage screenshots
│       │   ├── execution info/
│       │   ├── pipeline diagram/
│       │   └── registers/
│       └── Single cycle processor/
├── docs/
│   ├── architecture/             Block diagram, datapath, pipeline timing
│   ├── performance/              Charts used in the performance report
│   └── reports/                  Project, performance and test case reports
├── vivado/
│   └── cao_riscv_pipeline/       Complete AMD Vivado 2018.2 project
├── README.md
└── README.txt
```

<div align="right"><a href="#top">Back to top</a></div>

---

## 8. Verilog Modules

The processor is built from sixteen Verilog files. Fifteen are components and the sixteenth is the top module that wires them together.

| Module | Stage | Function |
| --- | --- | --- |
| [`program_counter.v`](rtl/program_counter.v) | IF | Holds the current instruction address. Loads `pc_next` on a rising edge when `pc_en` is 1. |
| [`instruction_memory.v`](rtl/instruction_memory.v) | IF | Read only memory, 256 words. Returns the instruction at the given byte address. |
| [`if_id_reg.v`](rtl/if_id_reg.v) | IF/ID | Carries the PC and the fetched instruction. Supports hold (stall) and flush. |
| [`control_unit.v`](rtl/control_unit.v) | ID | Decodes the opcode and makes every control signal, including `uses_rs1` and `uses_rs2`. |
| [`register_file.v`](rtl/register_file.v) | ID / WB | 32 registers, two read ports, one write port, `x0` fixed at zero, write-first bypass. |
| [`imm_gen.v`](rtl/imm_gen.v) | ID | Builds the 32-bit sign extended immediate for the I, S and B formats. |
| [`hazard_detection_unit.v`](rtl/hazard_detection_unit.v) | ID | Detects the load-use hazard and raises `stall` for one cycle. |
| [`id_ex_reg.v`](rtl/id_ex_reg.v) | ID/EX | Carries data and control into EX. Can be cleared to insert a bubble. |
| [`alu_control.v`](rtl/alu_control.v) | EX | Turns `ALUOp`, `funct3` and `funct7[5]` into the 4-bit ALU operation code. |
| [`alu.v`](rtl/alu.v) | EX | 32-bit ALU. Performs ADD, SUB, AND, OR and XOR, and produces the zero flag. |
| [`forwarding_unit.v`](rtl/forwarding_unit.v) | EX | Chooses where each ALU operand comes from: register file, EX/MEM or MEM/WB. |
| [`branch_unit.v`](rtl/branch_unit.v) | EX | Decides whether a branch is taken and computes the branch target address. |
| [`ex_mem_reg.v`](rtl/ex_mem_reg.v) | EX/MEM | Carries the ALU result, the forwarded store data and the control signals into MEM. |
| [`data_memory.v`](rtl/data_memory.v) | MEM | Read and write memory for `LW` and `SW`, 256 words, word aligned. |
| [`mem_wb_reg.v`](rtl/mem_wb_reg.v) | MEM/WB | Carries the ALU result and the loaded word into WB, with the valid bit. |
| [`riscv_pipeline_top.v`](rtl/riscv_pipeline_top.v) | all | Top level. Connects the fifteen modules, the forwarding muxes and the PC select mux. |

The three multiplexers of the datapath (the PC select mux, the two forwarding muxes and the write-back mux) are written as continuous assignments inside the top module rather than as separate modules, because each one is a single line of logic.

<div align="right"><a href="#top">Back to top</a></div>

---

## 9. Tools and How to Run

| Tool | Version | Purpose |
| --- | --- | --- |
| AMD Vivado | 2018.2 | Verilog coding, elaboration and XSim simulation |
| Ripes | Latest | RISC-V assembly execution, pipeline visualisation and cross checking |
| GNU RISC-V assembler | Latest | Assembling the test programs into machine code |

### Running the Full Processor Simulation

1. Open **Vivado 2018.2**.
2. Open the project file `vivado/cao_riscv_pipeline/cao_riscv_pipeline.xpr`.
3. In the **Sources** panel, right click `tb_riscv_top` and choose **Set as Top** for the simulation set.
4. Click **Run Simulation** then **Run Behavioral Simulation**.
5. The simulation needs roughly 4 microseconds to finish all nine programs. If it stops early, type the following in the Tcl Console:

   ```tcl
   run all
   ```

   The runtime can also be set permanently:

   ```tcl
   set_property -name {xsim.simulate.runtime} -value {10us} -objects [get_filesets sim_1]
   ```

6. The Tcl Console prints a PASS or FAIL result for every program, followed by this summary:

   ```
   All tests: N = 269, C = 374, average CPI = 1.390335
   PASSED: 9   FAILED: 0
   ```

### Running a Single Module Testbench

Set the matching testbench as the simulation top (for example `tb_alu`) and run the behavioral simulation again. Each testbench prints its own pass and fail count.

### Note on the `program.mem` Warning

During simulation Vivado prints a warning saying that `program.mem` cannot be opened. **This warning is expected and harmless.** The instruction memory fills itself with NOP instructions first, and the testbench then writes the machine code of each test program directly into the memory at run time, so no `.mem` file is needed for `tb_riscv_top`.

<div align="right"><a href="#top">Back to top</a></div>

---

## 10. Verification

Verification was carried out at two levels. Each module was tested alone before it was connected, and then the complete processor was tested with nine programs. A fault found in a module of fifty lines is far easier to locate than the same fault found in a processor of twelve hundred lines.

### 10.1 Module Level Verification

Twelve testbenches apply directed test vectors to the individual modules. Each testbench contains the expected value for every vector and prints PASS or FAIL for each one.

| Testbench | Module under test | Vectors | What is covered |
| --- | --- | --- | --- |
| [`tb_alu`](tb/tb_alu.v) | `alu` | 12 | All five operations, zero flag, overflow wrap |
| [`tb_alu_control`](tb/tb_alu_control.v) | `alu_control` | 15 | Every `ALUOp`, `funct3` and `funct7[5]` combination |
| [`tb_branch_unit`](tb/tb_branch_unit.v) | `branch_unit` | 18 | `BEQ` and `BNE` taken and not taken, target address |
| [`tb_control_unit`](tb/tb_control_unit.v) | `control_unit` | 22 | All 12 opcodes, unknown opcode, `valid = 0` |
| [`tb_data_memory`](tb/tb_data_memory.v) | `data_memory` | 13 | Read, write, out of range, word alignment |
| [`tb_forwarding_unit`](tb/tb_forwarding_unit.v) | `forwarding_unit` | 20 | Both paths, priority, `x0`, `reg_write = 0` |
| [`tb_hazard_detection_unit`](tb/tb_hazard_detection_unit.v) | `hazard_detection_unit` | 18 | Load-use on rs1 and rs2, false stall cases |
| [`tb_imm_gen`](tb/tb_imm_gen.v) | `imm_gen` | 18 | I, S and B formats, negative immediates |
| [`tb_instruction_memory`](tb/tb_instruction_memory.v) | `instruction_memory` | 10 | Sequential fetch, out of range, NOP fill |
| [`tb_pipeline_regs`](tb/tb_pipeline_regs.v) | all four registers | 17 | Load, hold, flush, reset |
| [`tb_program_counter`](tb/tb_program_counter.v) | `program_counter` | 12 | Increment, hold on stall, branch load, reset |
| [`tb_register_file`](tb/tb_register_file.v) | `register_file` | 12 | Read, write, `x0` rule, write-first bypass |
| **Total** | | **187** | **All pass** |

![Module Testbench Console Output](sim/Tcl%20Cosole/tb_forwarding_unit_console.png)


<details open>
<summary><b>Module waveforms</b></summary>
<br>
<table>
<tr>
<td align="center" width="50%"><img src="sim/waveforms%20images/tb_alu_waveform.png" width="100%"><br><sub><b>alu</b></sub></td>
<td align="center" width="50%"><img src="sim/waveforms%20images/tb_alu_control_waveform.png" width="100%"><br><sub><b>alu_control</b></sub></td>
</tr>
<tr>
<td align="center" width="50%"><img src="sim/waveforms%20images/tb_imm_gen_waveform.png" width="100%"><br><sub><b>imm_gen</b></sub></td>
<td align="center" width="50%"><img src="sim/waveforms%20images/tb_control_unit_waveform.png" width="100%"><br><sub><b>control_unit</b></sub></td>
</tr>
<tr>
<td align="center" width="50%"><img src="sim/waveforms%20images/tb_register_file_waveform.png" width="100%"><br><sub><b>register_file</b></sub></td>
<td align="center" width="50%"><img src="sim/waveforms%20images/tb_program_counter_waveform.png" width="100%"><br><sub><b>program_counter</b></sub></td>
</tr>
<tr>
<td align="center" width="50%"><img src="sim/waveforms%20images/tb_pipeline_regs_waveform.png" width="100%"><br><sub><b>pipeline registers</b></sub></td>
<td align="center" width="50%"><img src="sim/waveforms%20images/tb_data_memory_waveform.png" width="100%"><br><sub><b>data_memory</b></sub></td>
</tr>
</table>
</details>

<details>
<summary><b>Module console output</b></summary>
<br>
<table>
<tr>
<td align="center" width="50%"><img src="sim/Tcl%20Cosole/tb_alu_console.png" width="100%"><br><sub><b>tb_alu</b></sub></td>
<td align="center" width="50%"><img src="sim/Tcl%20Cosole/tb_imm_gen_console.png" width="100%"><br><sub><b>tb_imm_gen</b></sub></td>
</tr>
<tr>
<td align="center" width="50%"><img src="sim/Tcl%20Cosole/tb_register_file_console.png" width="100%"><br><sub><b>tb_register_file</b></sub></td>
<td align="center" width="50%"><img src="sim/Tcl%20Cosole/tb_hazard_detection_unit_console.png" width="100%"><br><sub><b>tb_hazard_detection_unit</b></sub></td>
</tr>
<tr>
<td align="center" width="50%"><img src="sim/Tcl%20Cosole/tb_pipeline_regs_console.png" width="100%"><br><sub><b>tb_pipeline_regs</b></sub></td>
<td align="center" width="50%"><img src="sim/Tcl%20Cosole/tb_instruction_memory_console.png" width="100%"><br><sub><b>tb_instruction_memory</b></sub></td>
</tr>
</table>
</details>

### 10.2 Processor Level Verification

The testbench [`tb_riscv_top.v`](tb/tb_riscv_top.v) runs all nine programs on the complete processor. It is **self checking**: for each program it compares the final state of the processor against expected values and prints a verdict.

For each program the testbench checks:

- All 32 registers against their expected final values.
- Sixteen words of data memory against their expected contents.
- The number of instructions retired, `N`, counted from the valid bit at the Write Back stage.
- The number of stall cycles, `S`.
- The number of taken branches, `B`.
- The total cycle count, `C`, against the rule `C = N + 4 + S + 2B`.

The expected values do not come from the design itself. They were produced by an independent instruction set model written separately, together with the GNU RISC-V assembler, and are stored in the testbench as constants. A check that compared the design against itself would pass even if the design were wrong.

#### Test Programs

| No | Program | What it tests | Instructions |
| --- | --- | --- | --- |
| 1 | [`prog_01_basic`](programs/asm/prog_01_basic_ripes.s) | Forwarding, SW and LW, a load-use stall, taken BEQ and BNE | 15 |
| 2 | [`prog_02_arith_logic`](programs/asm/prog_02_arith_logic_ripes.s) | ADD, SUB, AND, OR and XOR with no hazards | 17 |
| 3 | [`prog_03_immediates`](programs/asm/prog_03_immediates_ripes.s) | ADDI, ANDI and ORI, negative immediates, a write to x0 | 16 |
| 4 | [`prog_04_memory`](programs/asm/prog_04_memory_ripes.s) | SW and LW with several offsets, back to back access, an unwritten word | 24 |
| 5 | [`prog_05_branches`](programs/asm/prog_05_branches_ripes.s) | BEQ and BNE taken and not taken, a backward loop | 29 |
| 6 | [`prog_06_forwarding`](programs/asm/prog_06_forwarding_ripes.s) | EX/MEM and MEM/WB forwarding, priority, x0, store data | 24 |
| 7 | [`prog_07_load_use`](programs/asm/prog_07_load_use_ripes.s) | Load-use stall through rs1, rs2 and store data | 27 |
| 8 | [`prog_08_branch_hazards`](programs/asm/prog_08_branch_hazards_ripes.s) | Branches depending on ALU results and loads, wrong-path branch | 23 |
| 9 | [`prog_09_full_program`](programs/asm/prog_09_full_program_ripes.s) | Fill an array in a loop, sum it, store the result | 94 |

#### Results

| Test | Program | N | S | B | C | CPI | Result |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | basic | 15 | 1 | 2 | 24 | 1.600 | PASS |
| 2 | arith_logic | 17 | 0 | 0 | 21 | 1.235 | PASS |
| 3 | immediates | 16 | 0 | 0 | 20 | 1.250 | PASS |
| 4 | memory | 24 | 0 | 0 | 28 | 1.167 | PASS |
| 5 | branches | 29 | 0 | 6 | 45 | 1.552 | PASS |
| 6 | forwarding | 24 | 0 | 0 | 28 | 1.167 | PASS |
| 7 | load_use | 27 | 4 | 0 | 35 | 1.296 | PASS |
| 8 | branch_hazards | 23 | 2 | 5 | 39 | 1.696 | PASS |
| 9 | full_program | 94 | 8 | 14 | 134 | 1.426 | PASS |
| | **Total** | **269** | **15** | **27** | **374** | **1.390** | **9 PASS** |

Each program compares 52 values (32 registers, 16 memory words and 4 counters). Across the nine programs this is **468 individual comparisons**, and all of them match.

![Processor Testbench Console Output](sim/Tcl%20Cosole/tb_riscv_top_console.png)

The run prints the expected and the actual value for every register, every memory word and every counter, for all nine programs.

<table>
<tr>
<td align="center" width="50%"><img src="sim/Tcl%20Cosole/tb_riscv_top_testcases_1.png" width="100%"><br><sub><b>Programs 1 to 3</b></sub></td>
<td align="center" width="50%"><img src="sim/Tcl%20Cosole/tb_riscv_top_testcases_2.png" width="100%"><br><sub><b>Programs 4 to 6</b></sub></td>
</tr>
</table>

<div align="center">
<img src="sim/Tcl%20Cosole/tb_riscv_top_testcases_3.png" width="720" alt="Programs 7 to 9 and final summary">
<br><sub><b>Programs 7 to 9 and the final summary</b></sub>
</div>

### 10.3 Waveform Inspection

Waveform inspection was used alongside the self checking output, because a waveform shows how the result was reached and not only whether it is correct.

![Processor Waveform](sim/waveforms%20images/tb_riscv_top_waveform.png)

Reading the waveform of test program 1:

- `if_instr` and `id_instr` carry the same values one cycle apart, which is the IF/ID pipeline register in action.
- `ex_alu_result` produces `5, 10, 15, 5, 1024, 2048, 4096`, matching `addi x1,x0,5`, `addi x2,x0,10`, `add x3,x1,x2`, `sub x4,x2,x1`, `addi x5,x0,1024` and two `add x5,x5,x5`.
- `forward_a = 01` with `forward_b = 10` while `add x3, x1, x2` is in Execute. The value of `x2` comes from EX/MEM and the value of `x1` from MEM/WB, neither of which has reached the register file yet.
- `wb_rd` and `wb_write_data` show registers `x1` to `x5` written in order, four cycles behind fetch.

<div align="center">
<img src="sim/waveforms%20images/tb_riscv_top_waveform_test8.png.png" width="820" alt="Branch hazards waveform">
<br><sub><i>Test program 8, branch_hazards: repeated taken branches and the flush that follows each one</i></sub>
</div>

All thirteen waveform configurations and screenshots are in [`sim/waveforms/`](sim/waveforms) and [`sim/waveforms images/`](sim/waveforms%20images).

### 10.4 Cross Check with Ripes

The nine programs were also executed in **Ripes** on its five stage processor, to check the design against a tool written independently.

<div align="center">
<img src="sim/ripes/5%20stage%20processor/5%20Stage%20Riscv%20Processor.png" width="620" alt="Ripes 5-stage processor">
<br><sub><i>The five stage processor as modelled in Ripes</i></sub>
<br><br>
<img src="sim/ripes/5%20stage%20processor/pipeline%20diagram/1.png" width="620" alt="Ripes pipeline diagram">
<br><sub><i>Ripes pipeline diagram for test program 1</i></sub>
</div>

<table>
<tr>
<td align="center" width="50%"><img src="sim/ripes/5%20stage%20processor/registers/1.png" width="100%"><br><sub><b>Final register values in Ripes</b></sub></td>
<td align="center" width="50%"><img src="sim/ripes/5%20stage%20processor/execution%20info/1.png" width="100%"><br><sub><b>Ripes execution information: cycle and instruction counts</b></sub></td>
</tr>
</table>

The register and memory results agree for all nine programs. The cycle counts agree for eight of the nine.

| Program | This design | Ripes 5-stage | Match |
| --- | --- | --- | --- |
| 1 basic | 24 | 24 | Yes |
| 2 arith_logic | 21 | 21 | Yes |
| 3 immediates | 20 | 20 | Yes |
| 4 memory | 28 | 29 | **Differs by 1** |
| 5 branches | 45 | 45 | Yes |
| 6 forwarding | 28 | 28 | Yes |
| 7 load_use | 35 | 35 | Yes |
| 8 branch_hazards | 39 | 39 | Yes |
| 9 full_program | 134 | 134 | Yes |

The one difference was traced and it is **not an error in either tool**. Program 4 contains two loads in a row, where the second load uses the same base register that the first one writes:

```asm
lw x4, 0(x30)
lw x5, 4(x30)
```

The hazard detection unit in this design uses the `uses_rs2` signal from the control unit, which knows that a load has no second source register, so no stall is raised. The Ripes hazard logic compares the rs2 bit field without checking whether the instruction actually uses it, and since those bits happen to match the destination of the first load, it inserts a stall that is not needed. Both processors produce the same final values, and this design takes one cycle fewer.

<div align="right"><a href="#top">Back to top</a></div>

---

## 11. Performance Evaluation

### 11.1 Cycle Count Rule

The number of cycles a program takes on this processor follows a simple rule. One cycle is needed per instruction, four more are needed to fill the pipeline before the first instruction completes, one is added for every stall and two for every taken branch.

```
C = N + 4 + S + 2B

CPI = C / N = 1 + (4 + S + 2B) / N
```

Where `N` is the number of instructions executed, `S` the number of stall cycles, `B` the number of taken branches and `C` the total cycle count. The rule was verified against the measured cycle count for all nine programs and holds exactly in every case.

### 11.2 CPI per Program

![CPI per Program](docs/performance/CPI_per_program.png)

The average CPI across all nine programs is **1.390**. The ideal value for a five stage pipeline is 1.0, and the gap comes from pipeline fill, stall cycles and branch flushes.

- The programs **memory** and **forwarding** are closest to the ideal at **1.167**, because neither contains a stall or a taken branch, so their only overhead is the pipeline fill spread over 24 instructions.
- The program **branch_hazards** is furthest at **1.696**, because it packs five taken branches and two stalls into only 23 instructions.

<div align="center">
<img src="docs/performance/Overhead_per_program.png" width="760" alt="Overhead per program">
<br><sub><i>Stall and flush overhead for each program</i></sub>
</div>

### 11.3 Comparison with a Single-Cycle Processor

A single-cycle processor completes one instruction per cycle, so its CPI is 1.0 and it appears better by that measure alone. CPI on its own is misleading, because the two processors do not run at the same clock speed. A single-cycle processor must have a clock period long enough for the slowest instruction to pass through the whole datapath, while a pipelined processor only needs a period long enough for its slowest single stage.

| Component | Delay |
| --- | --- |
| Instruction memory | 200 ps |
| Register file read | 100 ps |
| ALU operation | 200 ps |
| Data memory | 200 ps |
| Register file write | 100 ps |
| **Single-cycle clock period** | **800 ps** |
| **Pipelined clock period** | **200 ps** |

| Measure | Single-cycle | Pipelined |
| --- | --- | --- |
| Instructions executed | 269 | 269 |
| Clock cycles | 269 | 374 |
| CPI | 1.000 | 1.390 |
| Clock period | 800 ps | 200 ps |
| Total execution time | 215.2 ns | 74.8 ns |
| **Speedup** | **1.00x** | **2.88x** |

<table>
<tr>
<td align="center" width="50%"><img src="docs/performance/Speedup.png" width="100%"><br><sub><b>Speedup per program</b></sub></td>
<td align="center" width="50%"><img src="docs/performance/Execution_time.png" width="100%"><br><sub><b>Execution time, single-cycle against pipelined</b></sub></td>
</tr>
</table>

The pipelined processor is **2.88 times faster** overall. The theoretical maximum for a five stage pipeline is 5.00. Dividing 5 by the CPI of 1.390 gives 3.60, and the remaining difference comes from the fact that the five stages are not perfectly balanced, since the slowest stage takes 200 ps while the register write stage takes only 100 ps.

The single-cycle reference figures were obtained by running the same nine programs on the built-in single-cycle processor of Ripes.

![Ripes Single Cycle Processor](sim/ripes/Single%20cycle%20processor/single_cycle_riscv_processor.png)

### 11.4 Where the Extra Cycles Go

<table>
<tr>
<td align="center" width="50%"><img src="docs/performance/Cycle_breakdown.png" width="100%"><br><sub><b>Where all 374 cycles go</b></sub></td>
<td align="center" width="50%"><img src="docs/performance/Cycles_comparison.png" width="100%"><br><sub><b>Cycles per program, single-cycle against pipelined</b></sub></td>
</tr>
</table>

Of the 374 cycles used across the nine programs, 269 do useful work and the remaining 105 are overhead.

| Category | Cycles | Share |
| --- | --- | --- |
| Useful instruction execution | 269 | 71.9% |
| Pipeline fill (4 cycles per program) | 36 | 9.6% |
| Load-use stalls | 15 | 4.0% |
| Branch flushes (2 cycles per taken branch) | 54 | 14.4% |
| **Total** | **374** | **100.0%** |

**Branch flushes are the largest single source of overhead at 14.4 percent**, which is more than three times the cost of all the load-use stalls together. This points to where the design would be improved first. Stalls are a much smaller problem at 4.0 percent, which shows that forwarding is already handling nearly all of the data dependencies.

All six charts are in [`docs/performance/`](docs/performance) and are discussed in full in the [performance report](docs/reports/Performance_Evaluation_CPI_Analysis.pdf).

<div align="right"><a href="#top">Back to top</a></div>

---

## 12. Documentation

| Document | Description |
| --- | --- |
| [Project Report](docs/reports/Project_Report.pdf) | Full report: architecture, modules, hazard handling, verification and performance |
| [Performance Evaluation and CPI Analysis](docs/reports/Performance_Evaluation_CPI_Analysis.pdf) | Complete performance study with all six charts and per program analysis |
| [Test Cases: Expected vs Actual](docs/reports/Test_Cases_Expected_vs_Actual.pdf) | Expected against actual tables for every module and every program |
| [Assignment](docs/reports/Assignment.pdf) | The original lab project assignment |
| [README.txt](README.txt) | Plain text submission note listing the deliverables |

### Diagrams

| Diagram | File |
| --- | --- |
| Processor block diagram | [`docs/architecture/processor_block_diagram.png`](docs/architecture/processor_block_diagram.png) |
| Datapath architecture | [`docs/architecture/datapath_architecture.png`](docs/architecture/datapath_architecture.png) |
| Pipeline timing diagram | [`docs/architecture/pipeline_timing_prog1.png`](docs/architecture/pipeline_timing_prog1.png) |

<div align="right"><a href="#top">Back to top</a></div>

---

## 13. Limitations and Future Work

### Current Limitations

- **Instruction set.** Only the twelve instructions listed in Section 3 are decoded. `JAL`, `JALR`, `SLT`, the shift instructions and the byte and halfword memory operations are not implemented. Any unsupported opcode is treated as a NOP rather than raising an illegal instruction exception.
- **Memory size.** Both memories hold 256 words (1 KB), which is enough for the test programs but not for larger code.
- **Word access only.** The low two bits of every address are ignored, so byte and halfword access is not possible.
- **No cache.** Both memories answer in a single cycle, so a cache would not change any of the measured cycle counts.
- **Branch penalty.** Branches are resolved in Execute, which costs two cycles on every taken branch. This is the largest source of overhead in the design.
- **No exceptions or interrupts.** There is no trap handling, no CSR registers and no privileged mode.
- **Simulation only.** The design has been verified in behavioral simulation. It has not been synthesised for an FPGA board, so the clock periods quoted in Section 10 are the standard reference values rather than measured timing results.

### Future Improvements

1. **Resolve branches in Decode.** This would halve the two cycle branch penalty, which currently accounts for 14.4 percent of all cycles. It requires a separate comparator in ID with its own forwarding paths.
2. **Add a branch predictor.** A simple two bit predictor would remove most of the penalty inside loops.
3. **Extend the instruction set** with the remaining RV32I instructions, particularly jumps, shifts and set-less-than.
4. **Add instruction and data caches**, together with the memory latency that makes them worth having.
5. **Synthesise for an FPGA** to obtain a real maximum clock frequency and resource usage instead of calculated figures.
6. **Add exception handling** and the CSR register file.

<div align="right"><a href="#top">Back to top</a></div>

---

## 14. Team

| Name | Enrollment Number |
| --- | --- |
| Muhammad Shoaib | 09-132242-032 |
| Haseeb Ahmed Khan Niazi | 09-132242-053 |

**Course:** Computer Architecture and Organization (Lab Project)
**Class:** BCE-5
**Department:** Computer Engineering
**University:** Bahria University, H-11 Campus Islamabad

<div align="right"><a href="#top">Back to top</a></div>

---

## Acknowledgements and References

1. D. A. Patterson and J. L. Hennessy, *Computer Organization and Design RISC-V Edition: The Hardware Software Interface*, 2nd ed., Morgan Kaufmann, 2020.
2. S. L. Harris and D. Harris, *Digital Design and Computer Architecture: RISC-V Edition*, Morgan Kaufmann, 2022.
3. A. Waterman and K. Asanovic, Eds., *The RISC-V Instruction Set Manual, Volume I: Unprivileged ISA*, RISC-V International.
4. S. Palnitkar, *Verilog HDL: A Guide to Digital Design and Synthesis*, 2nd ed., Prentice Hall, 2003.
5. M. B. Petersen, *Ripes: A graphical processor simulator and assembly editor for the RISC-V ISA*. Available: https://github.com/mortbopet/Ripes

---

<p align="center">
This project was developed as a Computer Architecture and Organization lab project at Bahria University Islamabad.
</p>
