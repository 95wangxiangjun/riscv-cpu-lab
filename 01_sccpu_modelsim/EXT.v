`include "ctrl_encode_def.v"

// -----------------------------------------------------------------------------
// Immediate extension unit
// Modified version: add shift-immediate zero extension and fix J-type sign
// extension width.
// -----------------------------------------------------------------------------
module EXT(
    input  [11:0] iimm, // instr[31:20]
    input  [11:0] simm, // {instr[31:25], instr[11:7]}
    input  [11:0] bimm, // {instr[31], instr[7], instr[30:25], instr[11:8]}
    input  [19:0] uimm, // instr[31:12]
    input  [19:0] jimm, // {instr[31], instr[19:12], instr[20], instr[30:21]}
    input  [5:0]  EXTOp,

    output reg [31:0] immout
    );

always @(*) begin
   case (EXTOp)
      // For slli/srli/srai, only shamt[4:0] is used.
      `EXT_CTRL_ITYPE_SHAMT: immout = {27'b0, iimm[4:0]};

      // Normal I-type: addi/slti/sltiu/xori/ori/andi/lw/jalr.
      `EXT_CTRL_ITYPE:       immout = {{20{iimm[11]}}, iimm[11:0]};

      // S-type sw immediate.
      `EXT_CTRL_STYPE:       immout = {{20{simm[11]}}, simm[11:0]};

      // B-type branch offset. Low bit is always 0.
      `EXT_CTRL_BTYPE:       immout = {{19{bimm[11]}}, bimm[11:0], 1'b0};

      // U-type lui immediate.
      `EXT_CTRL_UTYPE:       immout = {uimm[19:0], 12'b0};

      // J-type jal offset. Low bit is always 0. 11 sign bits + 20 imm bits + 1 low bit = 32 bits.
      `EXT_CTRL_JTYPE:       immout = {{11{jimm[19]}}, jimm[19:0], 1'b0};

      default:               immout = 32'b0;
   endcase
end

endmodule
