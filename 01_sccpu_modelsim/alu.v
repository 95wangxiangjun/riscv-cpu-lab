`include "ctrl_encode_def.v"

// -----------------------------------------------------------------------------
// ALU
// Modified version: add signed/unsigned comparison, I-type logic/shift support,
// and branch condition evaluation for bne/blt/bge/bltu/bgeu.
// -----------------------------------------------------------------------------
module alu(A, B, ALUOp, C, Zero);
   input  [31:0] A, B;
   input  [4:0]  ALUOp;
   output reg [31:0] C;
   output Zero;  // For branch instructions, 1 means branch condition is true.

   wire [4:0] shamt;
   assign shamt = B[4:0];

   always @(*) begin
      case (ALUOp)
         `ALUOp_lui:  C = B;
         `ALUOp_add:  C = A + B;
         `ALUOp_sub:  C = A - B;                     // used by sub and beq
         `ALUOp_bne:  C = (A != B) ? 32'b1 : 32'b0;
         `ALUOp_blt:  C = ($signed(A) <  $signed(B)) ? 32'b1 : 32'b0;
         `ALUOp_bge:  C = ($signed(A) >= $signed(B)) ? 32'b1 : 32'b0;
         `ALUOp_bltu: C = (A <  B) ? 32'b1 : 32'b0;
         `ALUOp_bgeu: C = (A >= B) ? 32'b1 : 32'b0;
         `ALUOp_slt:  C = ($signed(A) <  $signed(B)) ? 32'b1 : 32'b0;
         `ALUOp_sltu: C = (A < B) ? 32'b1 : 32'b0;
         `ALUOp_xor:  C = A ^ B;
         `ALUOp_or:   C = A | B;
         `ALUOp_and:  C = A & B;
         `ALUOp_sll:  C = A << shamt;
         `ALUOp_srl:  C = A >> shamt;
         `ALUOp_sra:  C = $signed(A) >>> shamt;
         default:     C = A;
      endcase
   end

   // Existing beq path uses ALUOp_sub, so C==0 means equal.
   // Other branch operations directly generate C=1 when the branch condition is true.
   assign Zero = (ALUOp == `ALUOp_bne  ||
                  ALUOp == `ALUOp_blt  ||
                  ALUOp == `ALUOp_bge  ||
                  ALUOp == `ALUOp_bltu ||
                  ALUOp == `ALUOp_bgeu) ? C[0] : (C == 32'b0);

endmodule
