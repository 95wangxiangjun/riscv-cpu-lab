module PC(clk, rst, en, NPC, PC);
  input              clk;
  input              rst;
  input              en;      // 1: update PC; 0: hold PC for pipeline stall
  input       [31:0] NPC;
  output reg  [31:0] PC;

  always @(posedge clk, posedge rst) begin
    if (rst)
       PC <= 32'h0000_0000;
    else if (en)
       PC <= NPC;
  end
endmodule
