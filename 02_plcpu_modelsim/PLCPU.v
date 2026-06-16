`include "ctrl_encode_def.v"

// -----------------------------------------------------------------------------
// Five-stage pipelined CPU for the RV32I experiment subset.
// Modified version: adds 30-instruction decode/execute support, EX-stage
// branch/jump target generation, data forwarding, load-use stall and control
// hazard flush.
// -----------------------------------------------------------------------------
module PLCPU(
    input             clk,       // clock
    input             reset,     // active-high reset
    input      [31:0] inst_in,   // instruction from instruction memory
    input      [31:0] Data_in,   // data from data memory
    output     [31:0] PC_out,    // PC address to instruction memory
    output     [31:0] Addr_out,  // ALU output to data memory
    output     [31:0] Data_out,  // data to data memory
    output            mem_w,     // data memory write enable
    output            mem_r      // data memory read enable
);
    // ----------------------------- ID-stage wires ----------------------------
    wire        RegWrite;
    wire        ID_MemWrite;
    wire        ID_MemRead;
    wire [5:0]  EXTOp;
    wire [4:0]  ALUOp;
    wire [4:0]  NPCOp;
    wire        ALUSrc;
    wire [1:0]  WDSel;

    wire [31:0] instr;
    wire [6:0]  Op;
    wire [6:0]  Funct7;
    wire [2:0]  Funct3;
    wire [4:0]  rs1;
    wire [4:0]  rs2;
    wire [4:0]  rd;
    wire [11:0] iimm;
    wire [11:0] simm;
    wire [11:0] bimm;
    wire [19:0] uimm;
    wire [19:0] jimm;
    wire [31:0] immout;
    wire [31:0] RD1;
    wire [31:0] RD2;

    assign Op     = instr[6:0];
    assign Funct7 = instr[31:25];
    assign Funct3 = instr[14:12];
    assign rs1    = instr[19:15];
    assign rs2    = instr[24:20];
    assign rd     = instr[11:7];

    assign iimm = instr[31:20];
    assign simm = {instr[31:25], instr[11:7]};
    assign bimm = {instr[31], instr[7], instr[30:25], instr[11:8]};
    assign uimm = instr[31:12];
    assign jimm = {instr[31], instr[19:12], instr[20], instr[30:21]};

    // ----------------------------- EX-stage wires ----------------------------
    wire [31:0] EX_pc;
    wire [4:0]  EX_rd;
    wire [4:0]  EX_rs1;
    wire [4:0]  EX_rs2;
    wire [31:0] EX_immout;
    wire [31:0] EX_RD1;
    wire [31:0] EX_RD2;
    wire        EX_RegWrite;
    wire        EX_MemWrite;
    wire        EX_MemRead;
    wire [4:0]  EX_ALUOp;
    wire [4:0]  EX_NPCOp_raw;
    wire        EX_ALUSrc;
    wire [2:0]  EX_DMType;
    wire [1:0]  EX_WDSel;
    wire [31:0] EX_instr;

    wire [31:0] alu_in1;
    wire [31:0] alu_in2_reg;
    wire [31:0] alu_B;
    wire [31:0] aluout;
    wire        Zero;

    // ----------------------------- MEM-stage wires ---------------------------
    wire [31:0] MEM_pc;
    wire [4:0]  MEM_rd;
    wire [4:0]  MEM_rs2;
    wire [31:0] MEM_RD2;
    wire [31:0] MEM_aluout;
    wire        MEM_RegWrite;
    wire        MEM_MemWrite;
    wire        MEM_MemRead;
    wire [2:0]  MEM_DMType;
    wire [1:0]  MEM_WDSel;
    wire [31:0] MEM_instr;
    wire [31:0] MEM_forward_value;

    // ----------------------------- WB-stage wires ----------------------------
    wire [31:0] WB_pc;
    wire [4:0]  WB_rd;
    wire [31:0] WB_aluout;
    wire [31:0] WB_MemData;
    wire        WB_RegWrite;
    wire [1:0]  WB_WDSel;
    wire [31:0] WB_instr;
    reg  [31:0] WD;

    // ----------------------------- Control units -----------------------------
    ctrl U_ctrl(
        .Op(Op), .Funct7(Funct7), .Funct3(Funct3), .Zero(Zero),
        .RegWrite(RegWrite), .MemWrite(ID_MemWrite), .MemRead(ID_MemRead),
        .EXTOp(EXTOp), .ALUOp(ALUOp), .NPCOp(NPCOp),
        .ALUSrc(ALUSrc), .WDSel(WDSel)
    );

    EXT U_EXT(
        .iimm(iimm), .simm(simm), .bimm(bimm), .uimm(uimm), .jimm(jimm),
        .EXTOp(EXTOp), .immout(immout)
    );

    RF U_RF(
        .clk(clk), .rst(reset),
        .RFWr(WB_RegWrite),
        .A1(rs1), .A2(rs2), .A3(WB_rd),
        .WD(WD),
        .RD1(RD1), .RD2(RD2)
    );

    // ----------------------------- Write-back mux ----------------------------
    always @(*) begin
        case (WB_WDSel)
            `WDSel_FromALU: WD = WB_aluout;
            `WDSel_FromMEM: WD = WB_MemData;
            `WDSel_FromPC:  WD = WB_pc + 32'd4;
            default:        WD = WB_aluout;
        endcase
    end

    // ----------------------------- Forwarding unit ---------------------------
    // Forward from EX/MEM for ALU or PC+4 results. Load data is not forwarded
    // from MEM here; load-use hazard is solved by one bubble and then WB->EX.
    assign MEM_forward_value = (MEM_WDSel == `WDSel_FromPC) ? (MEM_pc + 32'd4) : MEM_aluout;

    assign alu_in1 = (MEM_RegWrite && (MEM_rd != 5'b0) && (MEM_rd == EX_rs1) &&
                      (MEM_WDSel != `WDSel_FromMEM)) ? MEM_forward_value :
                     (WB_RegWrite  && (WB_rd  != 5'b0) && (WB_rd  == EX_rs1)) ? WD :
                      EX_RD1;

    assign alu_in2_reg = (MEM_RegWrite && (MEM_rd != 5'b0) && (MEM_rd == EX_rs2) &&
                          (MEM_WDSel != `WDSel_FromMEM)) ? MEM_forward_value :
                         (WB_RegWrite  && (WB_rd  != 5'b0) && (WB_rd  == EX_rs2)) ? WD :
                          EX_RD2;

    assign alu_B = EX_ALUSrc ? EX_immout : alu_in2_reg;

    alu U_alu(.A(alu_in1), .B(alu_B), .ALUOp(EX_ALUOp), .C(aluout), .Zero(Zero));

    // ----------------------------- Hazard control ----------------------------
    // One-cycle stall for load-use hazard: the load is in EX and the following
    // instruction in ID needs its rd value.
    wire load_use_stall;
    assign load_use_stall = EX_MemRead && (EX_rd != 5'b0) &&
                            ((EX_rd == rs1) || (EX_rd == rs2));

    // Branch/jump is resolved in EX. If taken, flush younger IF/ID and ID/EX.
    wire branch_taken;
    wire jump_taken;
    wire control_flush;
    wire [4:0] EX_NPCOp;
    wire [31:0] npc_calc;

    assign branch_taken = (EX_NPCOp_raw == `NPC_BRANCH) && Zero;
    assign jump_taken   = (EX_NPCOp_raw == `NPC_JUMP) || (EX_NPCOp_raw == `NPC_JALR);
    assign control_flush = branch_taken || jump_taken;
    assign EX_NPCOp = branch_taken ? `NPC_BRANCH :
                      jump_taken   ? EX_NPCOp_raw :
                                     `NPC_PLUS4;

    NPC U_NPC(
        .PC(PC_out), .BASEPC(EX_pc), .NPCOp(EX_NPCOp),
        .IMM(EX_immout), .RS1(alu_in1), .NPC(npc_calc)
    );

    wire pc_hold;
    wire pc_en;
    wire [31:0] NPC;
    assign pc_hold = load_use_stall & ~control_flush;
    assign pc_en   = ~pc_hold;
    assign NPC     = pc_hold ? PC_out : npc_calc;

    PC U_PC(.clk(~clk), .rst(reset), .en(pc_en), .NPC(NPC), .PC(PC_out));

    // ----------------------------- Memory interface --------------------------
    assign Addr_out = MEM_aluout;
    assign mem_w    = MEM_MemWrite;
    assign mem_r    = MEM_MemRead;

    // Store-data forwarding in MEM stage. This covers the WB->MEM path for sw.
    assign Data_out = (MEM_MemWrite && WB_RegWrite && (WB_rd != 5'b0) &&
                       (WB_rd == MEM_rs2)) ? WD : MEM_RD2;

    // ----------------------------- IF/ID register ----------------------------
    wire [63:0] IF_ID_in;
    wire [63:0] IF_ID_next;
    wire [63:0] IF_ID_out;

    assign IF_ID_in[31:0]  = PC_out;
    assign IF_ID_in[63:32] = inst_in;
    assign IF_ID_next = control_flush ? 64'b0 :
                        load_use_stall ? IF_ID_out :
                        IF_ID_in;
    assign instr = IF_ID_out[63:32];

    pl_reg #(.WIDTH(64)) IF_ID(
        .clk(~clk), .rst(reset),
        .in(IF_ID_next), .out(IF_ID_out)
    );

    // ----------------------------- ID/EX register ----------------------------
    wire [193:0] ID_EX_in;
    wire [193:0] ID_EX_next;
    wire [193:0] ID_EX_out;

    assign ID_EX_in[31:0]    = IF_ID_out[31:0];
    assign ID_EX_in[36:32]   = rd;                         
    assign ID_EX_in[41:37]   = rs1;
    assign ID_EX_in[46:42]   = rs2;
    assign ID_EX_in[78:47]   = immout;
    assign ID_EX_in[110:79]  = RD1;
    assign ID_EX_in[142:111] = RD2;
    assign ID_EX_in[143]     = RegWrite;
    assign ID_EX_in[144]     = ID_MemWrite;
    assign ID_EX_in[149:145] = ALUOp;
    assign ID_EX_in[154:150] = NPCOp;
    assign ID_EX_in[155]     = ALUSrc;
    assign ID_EX_in[158:156] = 3'b000;
    assign ID_EX_in[160:159] = WDSel;
    assign ID_EX_in[161]     = ID_MemRead;
    assign ID_EX_in[193:162] = IF_ID_out[63:32];

    // Bubble is inserted for load-use stall and for a taken branch/jump.
    assign ID_EX_next = (control_flush || load_use_stall) ? 194'b0 : ID_EX_in;

    assign EX_pc        = ID_EX_out[31:0];
    assign EX_rd        = ID_EX_out[36:32];
    assign EX_rs1       = ID_EX_out[41:37];
    assign EX_rs2       = ID_EX_out[46:42];
    assign EX_immout    = ID_EX_out[78:47];
    assign EX_RD1       = ID_EX_out[110:79];
    assign EX_RD2       = ID_EX_out[142:111];
    assign EX_RegWrite  = ID_EX_out[143];
    assign EX_MemWrite  = ID_EX_out[144];
    assign EX_ALUOp     = ID_EX_out[149:145];
    assign EX_NPCOp_raw = ID_EX_out[154:150];
    assign EX_ALUSrc    = ID_EX_out[155];
    assign EX_DMType    = ID_EX_out[158:156];
    assign EX_WDSel     = ID_EX_out[160:159];
    assign EX_MemRead   = ID_EX_out[161];
    assign EX_instr     = ID_EX_out[193:162];

    pl_reg #(.WIDTH(194)) ID_EX(
        .clk(~clk), .rst(reset),
        .in(ID_EX_next), .out(ID_EX_out)
    );

    // ----------------------------- EX/MEM register ---------------------------
    wire [145:0] EX_MEM_in;
    wire [145:0] EX_MEM_out;

    assign EX_MEM_in[31:0]    = EX_pc;
    assign EX_MEM_in[36:32]   = EX_rd;
    assign EX_MEM_in[68:37]   = alu_in2_reg;   // forwarded rs2, used by sw
    assign EX_MEM_in[100:69]  = aluout;
    assign EX_MEM_in[101]     = EX_RegWrite;
    assign EX_MEM_in[102]     = EX_MemWrite;
    assign EX_MEM_in[105:103] = EX_DMType;
    assign EX_MEM_in[107:106] = EX_WDSel;
    assign EX_MEM_in[112:108] = EX_rs2;
    assign EX_MEM_in[113]     = EX_MemRead;
    assign EX_MEM_in[145:114] = EX_instr;

    assign MEM_pc       = EX_MEM_out[31:0];
    assign MEM_rd       = EX_MEM_out[36:32];
    assign MEM_RD2      = EX_MEM_out[68:37];
    assign MEM_aluout   = EX_MEM_out[100:69];
    assign MEM_RegWrite = EX_MEM_out[101];
    assign MEM_MemWrite = EX_MEM_out[102];
    assign MEM_DMType   = EX_MEM_out[105:103];
    assign MEM_WDSel    = EX_MEM_out[107:106];
    assign MEM_rs2      = EX_MEM_out[112:108];
    assign MEM_MemRead  = EX_MEM_out[113];
    assign MEM_instr    = EX_MEM_out[145:114];

    pl_reg #(.WIDTH(146)) EX_MEM(
        .clk(~clk), .rst(reset),
        .in(EX_MEM_in), .out(EX_MEM_out)
    );

    // ----------------------------- MEM/WB register ---------------------------
    wire [135:0] MEM_WB_in;
    wire [135:0] MEM_WB_out;

    assign MEM_WB_in[31:0]    = MEM_pc;
    assign MEM_WB_in[36:32]   = MEM_rd;
    assign MEM_WB_in[68:37]   = MEM_aluout;
    assign MEM_WB_in[100:69]  = Data_in;
    assign MEM_WB_in[101]     = MEM_RegWrite;
    assign MEM_WB_in[103:102] = MEM_WDSel;
    assign MEM_WB_in[135:104] = MEM_instr;

    assign WB_pc       = MEM_WB_out[31:0];
    assign WB_rd       = MEM_WB_out[36:32];
    assign WB_aluout   = MEM_WB_out[68:37];
    assign WB_MemData  = MEM_WB_out[100:69];
    assign WB_RegWrite = MEM_WB_out[101];
    assign WB_WDSel    = MEM_WB_out[103:102];
    assign WB_instr    = MEM_WB_out[135:104];

    pl_reg #(.WIDTH(136)) MEM_WB(
        .clk(~clk), .rst(reset),
        .in(MEM_WB_in), .out(MEM_WB_out)
    );

endmodule
