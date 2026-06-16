`timescale 1ns/1ns
module plcomp_tb();
  reg clk, rstn;
  integer i = 0;

  // instantiation of plcomp
  plcomp plcomp(clk, rstn);

  initial begin
    // Formal experiment test file. Put Test_30_Instr.dat in this project folder.
    // For the original demo program, change this line back to "rv32_pl_sim.dat".
    $readmemh("riscv_sidascsorting_sim.dat", plcomp.U_imem.RAM);
    clk = 0;
    rstn = 1;
    #50;
    rstn = 0;
  end

  always begin
    #(5) clk = ~clk;
  end

  always @(posedge clk) begin
    i = i + 1;
    if (clk) $write("\n cycle=%d, IF_PC=%h, IF_ins=%h, ", i, plcomp.PC, plcomp.instr);
    if (plcomp.U_PLCPU.U_RF.RFWr && plcomp.U_PLCPU.U_RF.A3)
      $write("x%d = %h  ", plcomp.U_PLCPU.U_RF.A3, plcomp.U_PLCPU.U_RF.WD);
  end
endmodule
