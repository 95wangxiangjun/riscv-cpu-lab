`include "ctrl_encode_def.v"

// -----------------------------------------------------------------------------
// Pipelined CPU control unit
// Modified version: decode the 30-instruction RV32I subset required by the
// experiment and generate explicit MemRead/NPC/ALU/EXT/WB control signals.
// -----------------------------------------------------------------------------
module ctrl(
            Op, Funct7, Funct3, Zero,
            RegWrite, MemWrite, MemRead,
            EXTOp, ALUOp, NPCOp,
            ALUSrc, WDSel
            );

   input  [6:0] Op;       // opcode
   input  [6:0] Funct7;   // funct7
   input  [2:0] Funct3;   // funct3
   input        Zero;     // kept for compatibility; branch decision is made in EX

   output       RegWrite; // register file write enable
   output       MemWrite; // data memory write enable
   output       MemRead;  // data memory read enable
   output [5:0] EXTOp;    // immediate extension control
   output [4:0] ALUOp;    // ALU operation control
   output [4:0] NPCOp;    // next PC control
   output       ALUSrc;   // 1: ALU B operand comes from immediate
   output [1:0] WDSel;    // register write-back data source

   // Opcode classes.
   wire opcode_rtype  = (Op == 7'b0110011); // R-type integer register-register
   wire opcode_itype  = (Op == 7'b0010011); // I-type integer register-immediate
   wire opcode_load   = (Op == 7'b0000011); // load
   wire opcode_store  = (Op == 7'b0100011); // store
   wire opcode_branch = (Op == 7'b1100011); // conditional branch
   wire opcode_jal    = (Op == 7'b1101111); // jal
   wire opcode_jalr   = (Op == 7'b1100111); // jalr
   wire opcode_lui    = (Op == 7'b0110111); // lui

   // R-type: add/sub/sll/slt/sltu/xor/srl/sra/or/and.
   wire i_add  = opcode_rtype & (Funct3 == 3'b000) & (Funct7 == 7'b0000000);
   wire i_sub  = opcode_rtype & (Funct3 == 3'b000) & (Funct7 == 7'b0100000);
   wire i_sll  = opcode_rtype & (Funct3 == 3'b001) & (Funct7 == 7'b0000000);
   wire i_slt  = opcode_rtype & (Funct3 == 3'b010) & (Funct7 == 7'b0000000);
   wire i_sltu = opcode_rtype & (Funct3 == 3'b011) & (Funct7 == 7'b0000000);
   wire i_xor  = opcode_rtype & (Funct3 == 3'b100) & (Funct7 == 7'b0000000);
   wire i_srl  = opcode_rtype & (Funct3 == 3'b101) & (Funct7 == 7'b0000000);
   wire i_sra  = opcode_rtype & (Funct3 == 3'b101) & (Funct7 == 7'b0100000);
   wire i_or   = opcode_rtype & (Funct3 == 3'b110) & (Funct7 == 7'b0000000);
   wire i_and  = opcode_rtype & (Funct3 == 3'b111) & (Funct7 == 7'b0000000);

   // I-type arithmetic/logic: addi/slti/sltiu/xori/ori/andi/slli/srli/srai.
   wire i_addi  = opcode_itype & (Funct3 == 3'b000);
   wire i_slli  = opcode_itype & (Funct3 == 3'b001) & (Funct7 == 7'b0000000);
   wire i_slti  = opcode_itype & (Funct3 == 3'b010);
   wire i_sltiu = opcode_itype & (Funct3 == 3'b011);
   wire i_xori  = opcode_itype & (Funct3 == 3'b100);
   wire i_srli  = opcode_itype & (Funct3 == 3'b101) & (Funct7 == 7'b0000000);
   wire i_srai  = opcode_itype & (Funct3 == 3'b101) & (Funct7 == 7'b0100000);
   wire i_ori   = opcode_itype & (Funct3 == 3'b110);
   wire i_andi  = opcode_itype & (Funct3 == 3'b111);

   // Load/store.
   wire i_lw = opcode_load  & (Funct3 == 3'b010);
   wire i_sw = opcode_store & (Funct3 == 3'b010);

   // Branch: beq/bne/blt/bge/bltu/bgeu.
   wire i_beq  = opcode_branch & (Funct3 == 3'b000);
   wire i_bne  = opcode_branch & (Funct3 == 3'b001);
   wire i_blt  = opcode_branch & (Funct3 == 3'b100);
   wire i_bge  = opcode_branch & (Funct3 == 3'b101);
   wire i_bltu = opcode_branch & (Funct3 == 3'b110);
   wire i_bgeu = opcode_branch & (Funct3 == 3'b111);

   wire i_jal  = opcode_jal;
   wire i_jalr = opcode_jalr & (Funct3 == 3'b000);
   wire i_lui  = opcode_lui;

   wire rtype_valid  = i_add | i_sub | i_sll | i_slt | i_sltu | i_xor | i_srl | i_sra | i_or | i_and;
   wire itype_valid  = i_addi | i_slli | i_slti | i_sltiu | i_xori | i_srli | i_srai | i_ori | i_andi;
   wire branch_valid = i_beq | i_bne | i_blt | i_bge | i_bltu | i_bgeu;
   wire shift_imm    = i_slli | i_srli | i_srai;

   // Register write-back is needed by ALU instructions, lw, lui, jal and jalr.
   assign RegWrite = rtype_valid | itype_valid | i_lw | i_lui | i_jal | i_jalr;

   assign MemWrite = i_sw;
   assign MemRead  = i_lw;

   // I-type/lw/sw/lui/jalr use immediate as ALU B operand.
   assign ALUSrc = itype_valid | i_lw | i_sw | i_lui | i_jalr;

   // Immediate extension selection.
   assign EXTOp = shift_imm                    ? `EXT_CTRL_ITYPE_SHAMT :
                  (itype_valid | i_lw | i_jalr) ? `EXT_CTRL_ITYPE :
                  i_sw                         ? `EXT_CTRL_STYPE :
                  branch_valid                 ? `EXT_CTRL_BTYPE :
                  i_lui                        ? `EXT_CTRL_UTYPE :
                  i_jal                        ? `EXT_CTRL_JTYPE :
                                                  6'b000000;

   // Register write-back data source.
   assign WDSel = i_lw             ? `WDSel_FromMEM :
                  (i_jal | i_jalr) ? `WDSel_FromPC  :
                                     `WDSel_FromALU;

   // Next PC operation. For branches, the ALU decides whether the condition is true.
   assign NPCOp = i_jalr       ? `NPC_JALR   :
                  i_jal        ? `NPC_JUMP   :
                  branch_valid ? `NPC_BRANCH :
                                 `NPC_PLUS4;

   // ALU operation selection.
   assign ALUOp = i_lui                              ? `ALUOp_lui  :
                  (i_add | i_addi | i_lw | i_sw | i_jalr) ? `ALUOp_add :
                  (i_sub | i_beq)                    ? `ALUOp_sub  :
                  i_bne                              ? `ALUOp_bne  :
                  i_blt                              ? `ALUOp_blt  :
                  i_bge                              ? `ALUOp_bge  :
                  i_bltu                             ? `ALUOp_bltu :
                  i_bgeu                             ? `ALUOp_bgeu :
                  (i_slt | i_slti)                   ? `ALUOp_slt  :
                  (i_sltu | i_sltiu)                 ? `ALUOp_sltu :
                  (i_xor | i_xori)                   ? `ALUOp_xor  :
                  (i_or  | i_ori)                    ? `ALUOp_or   :
                  (i_and | i_andi)                   ? `ALUOp_and  :
                  (i_sll | i_slli)                   ? `ALUOp_sll  :
                  (i_srl | i_srli)                   ? `ALUOp_srl  :
                  (i_sra | i_srai)                   ? `ALUOp_sra  :
                                                        `ALUOp_nop;

endmodule
