`include "ctrl_encode_def.v"

// -----------------------------------------------------------------------------
// Next PC unit for pipeline CPU
// PC is the current IF-stage PC. BASEPC is the PC carried by the EX-stage
// branch/jump instruction. JALR uses the forwarded rs1 value.
// -----------------------------------------------------------------------------
module NPC(PC, BASEPC, NPCOp, IMM, RS1, NPC);
   input  [31:0] PC;        // current IF-stage PC
   input  [31:0] BASEPC;    // EX-stage instruction PC
   input  [4:0]  NPCOp;     // next PC operation after branch-condition gating
   input  [31:0] IMM;       // immediate offset
   input  [31:0] RS1;       // forwarded rs1 value, used by jalr
   output reg [31:0] NPC;   // next PC

   wire [31:0] PCPLUS4;
   assign PCPLUS4 = PC + 4;

   always @(*) begin
      case (NPCOp)
         `NPC_PLUS4:  NPC = PCPLUS4;
         `NPC_BRANCH: NPC = BASEPC + IMM;
         `NPC_JUMP:   NPC = BASEPC + IMM;
         `NPC_JALR:   NPC = (RS1 + IMM) & 32'hffff_fffe;
         default:     NPC = PCPLUS4;
      endcase
   end

endmodule
