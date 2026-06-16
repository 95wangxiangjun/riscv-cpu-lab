`include "ctrl_encode_def.v"

// -----------------------------------------------------------------------------
// Next PC unit
// Modified version: add JALR target computation.
// -----------------------------------------------------------------------------
module NPC(PC, NPCOp, IMM, RS1, NPC);
   input  [31:0] PC;        // current PC
   input  [2:0]  NPCOp;     // next PC operation
   input  [31:0] IMM;       // immediate offset
   input  [31:0] RS1;       // rs1 value, used by jalr
   output reg [31:0] NPC;   // next PC

   wire [31:0] PCPLUS4;
   assign PCPLUS4 = PC + 4;

   always @(*) begin
      case (NPCOp)
         `NPC_PLUS4:  NPC = PCPLUS4;
         `NPC_BRANCH: NPC = PC + IMM;                 // B-type target
         `NPC_JUMP:   NPC = PC + IMM;                 // JAL target
         `NPC_JALR:   NPC = (RS1 + IMM) & 32'hffff_fffe; // JALR target, bit0 cleared
         default:     NPC = PCPLUS4;
      endcase
   end

endmodule
