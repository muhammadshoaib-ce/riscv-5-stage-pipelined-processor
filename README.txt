================================================================================
  DESIGN AND IMPLEMENTATION OF A 5-STAGE RISC-V PIPELINED MICROPROCESSOR
  USING VERILOG HDL
================================================================================

  Course      : Computer Architecture and Organization (Lab Project)
  Department  : Computer Engineering
  University  : Bahria University, H-11 Campus Islamabad
  Class       : BCE-5
  Submitted To: Sir Muhammad Huzaifa

--------------------------------------------------------------------------------
  GROUP MEMBERS
--------------------------------------------------------------------------------

  Name                            Enrollment Number
  ------------------------------  -----------------
  Muhammad Shoaib                 09-132242-032
  Haseeb Ahmed Khan Niazi         09-132242-053

--------------------------------------------------------------------------------
  PROJECT DESCRIPTION
--------------------------------------------------------------------------------

  This project is a 32-bit five stage pipelined RISC-V microprocessor written
  in Verilog HDL. It implements the Instruction Fetch, Instruction Decode,
  Execute, Memory Access and Write Back stages, with four pipeline registers
  between them (IF/ID, ID/EX, EX/MEM and MEM/WB).

  Supported instructions (RV32I subset, 12 instructions):

    Arithmetic : ADD, SUB
    Logical    : AND, OR, XOR
    Immediate  : ADDI, ANDI, ORI
    Memory     : LW, SW
    Branch     : BEQ, BNE

  Hazard handling:

    Data hazards     : Forwarding unit (EX/MEM and MEM/WB paths), plus a
                       write-first bypass inside the register file.
    Load-use hazard  : Hazard detection unit stalls the pipeline for one
                       cycle and inserts a bubble.
    Control hazards  : Branches are resolved in the Execute stage under a
                       predict-not-taken policy. A taken branch flushes
                       IF/ID and clears ID/EX, which costs two cycles.

  Design files : 16 Verilog modules
  Testbenches  : 13 Verilog testbenches (12 module level, 1 processor level)
  Test programs: 9 RISC-V assembly programs

  Tools used   : AMD Vivado 2018.2 (coding and XSim simulation)
                 Ripes (RISC-V assembly execution and cross checking)

--------------------------------------------------------------------------------
  RESULTS SUMMARY
--------------------------------------------------------------------------------

  Module level testing   : 187 test vectors, all pass
  Processor level testing: 9 programs, all pass (468 value comparisons)
  Ripes cross check      : Register and memory results match for all programs

  Instructions executed  : 269
  Total clock cycles     : 374
  Average CPI            : 1.390
  Speedup over a single-cycle processor : 2.88

--------------------------------------------------------------------------------
  SUBMISSION DELIVERABLES AND WHERE TO FIND THEM
--------------------------------------------------------------------------------

  1. Complete Verilog HDL source files
       rtl\
       16 design modules, from program_counter.v to riscv_pipeline_top.v

  2. Verilog testbench files
       tb\
       12 module level testbenches and tb_riscv_top.v for the full processor

  3. RISC-V assembly programs used for testing
       programs\asm\
       prog_01_basic_ripes.s to prog_09_full_program_ripes.s

  4. Processor block diagram and datapath architecture
       docs\architecture\processor_block_diagram.png
       docs\architecture\datapath_architecture.png

  5. Pipeline timing diagram
       docs\architecture\pipeline_timing_prog1.png
       Shows test program 1 across all five stages for 24 clock cycles

  6. Simulation waveform screenshots
       sim\waveforms images\     waveform screenshots (14 images)
       sim\Tcl Cosole\           console output screenshots (16 images)
       sim\waveforms\            Vivado waveform configuration files (.wcfg)
       sim\ripes\                Ripes screenshots for the 5-stage and the
                                 single-cycle processor

  7. Test cases with expected and actual results
       docs\reports\Test_Cases_Expected_vs_Actual.pdf

  8. Performance evaluation report, including CPI and pipeline analysis
       docs\reports\Performance_Evaluation_CPI_Analysis.pdf
       Charts used in this report are in docs\performance\

  9. Project report
       docs\reports\Project_Report.pdf
       Hard copy submitted separately

 10. Live project demonstration and presentation
       Presented in the lab

--------------------------------------------------------------------------------
  FOLDER STRUCTURE
--------------------------------------------------------------------------------

  docs\
      architecture\       Block diagram, datapath and pipeline timing diagram
      performance\        Charts used in the performance evaluation report
      reports\            The three project reports in PDF form

  programs\
      asm\                9 RISC-V assembly test programs

  rtl\                    16 Verilog design files

  sim\
      ripes\              Ripes screenshots, 5-stage and single cycle
      Tcl Cosole\         Vivado console output screenshots
      waveforms\          Vivado waveform configuration files
      waveforms images\   Vivado waveform screenshots

  tb\                     13 Verilog testbenches

  vivado\
      cao_riscv_pipeline\ The complete Vivado 2018.2 project.
                          This folder holds the project file
                          (cao_riscv_pipeline.xpr) along with all the
                          source, simulation, cache and log folders that
                          Vivado creates and manages on its own. The
                          individual files inside it are not listed here
                          because they are generated by the tool.

--------------------------------------------------------------------------------
  HOW TO RUN THE SIMULATION
--------------------------------------------------------------------------------

  1. Open Vivado 2018.2.

  2. Open the project file:
       vivado\cao_riscv_pipeline\cao_riscv_pipeline.xpr

  3. To test the complete processor, set tb_riscv_top as the simulation top
     module, then click Run Simulation and choose Run Behavioral Simulation.

  4. The simulation needs about 4 microseconds to finish all nine programs.
     If it stops early, type the following in the Tcl Console:

       run all

  5. The Tcl Console prints a PASS or FAIL result for every program, followed
     by a summary. The expected output is:

       All tests: N = 269, C = 374, average CPI = 1.390335
       PASSED: 9   FAILED: 0

  6. To test an individual module, set the matching testbench as the
     simulation top (for example tb_alu) and run the behavioral simulation
     again. Each testbench prints its own pass and fail count.

--------------------------------------------------------------------------------
  NOTES
--------------------------------------------------------------------------------

  1. During simulation Vivado prints a warning saying that the file
     "program.mem" cannot be opened. This warning is expected and harmless.
     The instruction memory fills itself with NOP instructions first, and the
     testbench then writes the machine code of each test program directly into
     the memory at run time. No .mem file is needed for tb_riscv_top.

  2. The testbench tb_instruction_memory uses a small file named
     test_imem.mem. This file is already part of the Vivado project, so the
     testbench runs correctly when it is launched from inside Vivado.

  3. The assembly programs in programs\asm\ end with a nop, because Ripes
     stops at the end of a program by itself. Inside tb_riscv_top the same
     programs end with the instruction beq x0, x0, 0 instead, which branches
     to itself and tells the testbench that the program has finished. Neither
     instruction writes a register or memory, so the results are identical in
     both tools.

  4. The expected values used by tb_riscv_top were produced by a separate
     instruction set model and are stored in the testbench as constants. They
     are not taken from the design itself, so the checks are independent.

================================================================================
