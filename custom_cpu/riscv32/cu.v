`include "def.v" 
`ifndef CU_V
`define CU_V

module ControlUnit(
    input           clk,
    input [3:0]     cur_state,
    input [6:0]     opcode,
    input [6:0]     func7,
    input [2:0]     func3,
    input           zero,
    input [1:0]     addr_offset,
    input           sltf,
    input           sltuf,

    // ---State-dependent---
    // 注意：移除 reg，默认为 wire
    output          regdst,
    output          memread,
    output          memwrite,
    output          regwrite,
    output          memtoreg,
    output [1:0]    aluAsrc,
    output          aluBsrc,
    output [2:0]    npcop, // PC selection logic
    output          pcplus4toreg,
    output          pcwriteex,
    
    // ---Instruction-dependent---
    output [2:0]    aluop,
    output [4:0]    extop,
    output [1:0]    shiftop,
    output [2:0]    unalign,
    output [3:0]    write_strb,
    output          shamtimm,
    output          shift_ins
);

    // =========================================================================
    // 1. Instruction Decoding (No changes needed, already wires)
    // =========================================================================

    // R-format opcode:0110011
    wire R_type = (opcode == 7'b0110011);
        wire i_add  = R_type & (func7 == 7'b0000000) & (func3 == 3'b000);
        wire i_sub  = R_type & (func7 == 7'b0100000) & (func3 == 3'b000);
        wire i_sll  = R_type & (func7 == 7'b0000000) & (func3 == 3'b001);
        wire i_slt  = R_type & (func7 == 7'b0000000) & (func3 == 3'b010);
        wire i_sltu = R_type & (func7 == 7'b0000000) & (func3 == 3'b011);
        wire i_xor  = R_type & (func7 == 7'b0000000) & (func3 == 3'b100);
        wire i_srl  = R_type & (func7 == 7'b0000000) & (func3 == 3'b101);
        wire i_sra  = R_type & (func7 == 7'b0100000) & (func3 == 3'b101);
        wire i_or   = R_type & (func7 == 7'b0000000) & (func3 == 3'b110);
        wire i_and  = R_type & (func7 == 7'b0000000) & (func3 == 3'b111);
        
    // S-format opcode:0100011
    wire S_type = (opcode == 7'b0100011);
        // wire i_sb   = S_type & (func3 == 3'b000); // Unused explicitly in logic below except via S_type
        // wire i_sh   = S_type & (func3 == 3'b001);
        // wire i_sw   = S_type & (func3 == 3'b010);
        
    // I-format opcode: 0010011 | 0000011
    wire I_type_l = (opcode == 7'b0000011);
        wire i_lb   = I_type_l & (func3 == 3'b000);
        wire i_lh   = I_type_l & (func3 == 3'b001);
        // wire i_lw   = I_type_l & (func3 == 3'b010);
        wire i_lbu  = I_type_l & (func3 == 3'b100);
        wire i_lhu  = I_type_l & (func3 == 3'b101);

    wire I_type_r = (opcode == 7'b0010011);
        wire i_addi = I_type_r & (func3 == 3'b000);
        wire i_slti = I_type_r & (func3 == 3'b010);
        wire i_sltiu= I_type_r & (func3 == 3'b011);
        wire i_xori = I_type_r & (func3 == 3'b100);
        wire i_ori  = I_type_r & (func3 == 3'b110);
        wire i_andi = I_type_r & (func3 == 3'b111);
        wire i_slli = I_type_r & (func3 == 3'b001);
        wire i_srli = I_type_r & (func3 == 3'b101) & (func7 == 7'b0000000);
        wire i_srai = I_type_r & (func3 == 3'b101) & (func7 == 7'b0100000);

    // B-format opcode: 1100011    
    wire B_type = (opcode == 7'b1100011);
        wire i_beq  = B_type & (func3 == 3'b000);
        wire i_bne  = B_type & (func3 == 3'b001);
        wire i_blt  = B_type & (func3 == 3'b100);
        wire i_bge  = B_type & (func3 == 3'b101);
        wire i_bltu = B_type & (func3 == 3'b110);
        wire i_bgeu = B_type & (func3 == 3'b111);
        
    wire J_type = (opcode == 7'b1101111);
        wire i_jal  = J_type;
        
    wire i_lui   = (opcode == 7'b0110111);
    wire i_auipc = (opcode == 7'b0010111);
    wire i_jalr  = (opcode == 7'b1100111);
    
    wire i_shift = (i_sll | i_srl | i_sra | i_slli | i_srli | i_srai);

    // =========================================================================
    // 2. Combinational Logic for Instruction Properties (Replaces always @(*))
    // =========================================================================

    // --- ALUOp Generation ---
    // Priority Encoder Logic (Check specific cases, default to 3'b101)
    assign aluop = (i_add | i_addi | I_type_l | S_type | i_auipc | i_jalr | i_jal | i_lui) ? 3'b010 : // ADD
                   (i_sub | i_beq | i_bne)                      ? 3'b110 : // SUB
                   (i_and | i_andi)                             ? 3'b000 : // AND
                   (i_or  | i_ori)                              ? 3'b001 : // OR
                   (i_xor | i_xori)                             ? 3'b100 : // XOR
                   (i_slt | i_slti | i_blt | i_bge)             ? 3'b111 : // SLT
                   (i_sltu| i_sltiu| i_bltu| i_bgeu)            ? 3'b011 : // SLTU
                   3'b101;                                                 // Default

    // --- ShiftOp Generation ---
    // Priority Encoder Logic
    assign shiftop = (i_sll | i_slli) ? 2'b00 :
                     (i_srl | i_srli) ? 2'b10 :
                     (i_sra | i_srai) ? 2'b11 :
                     2'b01; // Default

    // --- UnalignOp Generation ---
    assign unalign = (i_lb)  ? 3'b001 :
                     (i_lbu) ? 3'b010 :
                     (i_lh)  ? 3'b011 :
                     (i_lhu) ? 3'b100 :
                     3'b000; // Default (LW)

    // --- Simple Assignments ---
    assign shamtimm  = (i_slli | i_srli | i_srai);
    assign shift_ins = i_shift;

    assign extop[4] = i_jal;
    assign extop[3] = i_lui | i_auipc;
    assign extop[2] = B_type;
    assign extop[1] = S_type;
    assign extop[0] = I_type_l | i_addi | i_slti | i_sltiu | i_xori | i_ori | i_andi | i_jalr;

    // --- Branch/Jump Helper Signals ---
    wire Branch_EQ  = (func3 == 3'b000) & zero;
    wire Branch_NE  = (func3 == 3'b001) & ~zero;
    wire Branch_LT  = (func3 == 3'b100) & sltf;
    wire Branch_GE  = (func3 == 3'b101) & ~sltf;
    wire Branch_LTU = (func3 == 3'b110) & sltuf;
    wire Branch_GEU = (func3 == 3'b111) & ~sltuf;
    
    wire Branch_Taken = Branch_EQ | Branch_NE | Branch_LT | Branch_GE | Branch_LTU | Branch_GEU;
    
    wire is_uncond_jump  = i_jal | i_jalr;
    wire is_branch_taken = B_type & Branch_Taken;

    // --- Memory Write Strobe Logic (Combinational) ---
    assign write_strb = memwrite ? (
            (func3 == 3'b010) ? 4'b1111 : // SW
            (func3 == 3'b001) ? (addr_offset[1] ? 4'b1100 : 4'b0011) : // SH
            (func3 == 3'b000) ? ( // SB
                (addr_offset == 2'b00) ? 4'b0001 : 
                (addr_offset == 2'b01) ? 4'b0010 : 
                (addr_offset == 2'b10) ? 4'b0100 : 4'b1000 
            ) : 4'b0000 
        ) : 4'b0000;

    // =========================================================================
    // 3. State-Dependent Control Logic (Replaces always @(*))
    // =========================================================================
    
    // Define helper signals for current state to make logic readable
    wire st_ID  = (cur_state == `STATE_ID);
    wire st_EX  = (cur_state == `STATE_EX);
    wire st_LD  = (cur_state == `STATE_LD);
    wire st_ST  = (cur_state == `STATE_ST);
    wire st_WB  = (cur_state == `STATE_WB);

    // --- Control Signals based on State and Instruction ---

    // 1. memread: Only high in LOAD state
    assign memread = st_LD;

    // 2. memwrite: Only high in STORE state
    assign memwrite = st_ST;

    // 3. regwrite: High in WB state dependent on instruction type
    //    Logic: Must be in WB state AND instruction must be one that writes back
    assign regwrite = st_WB & (R_type | I_type_r | I_type_l | i_jalr | i_jal | i_lui | i_auipc);

    // 4. memtoreg: Selects LOAD data. Valid only in WB state for Load instructions
    assign memtoreg = st_WB & I_type_l;

    // 5. pcplus4toreg: Valid in WB state for Jumps (link register)
    assign pcplus4toreg = st_WB & (J_type | i_jalr);

    // 6. pcwriteex: High in EX state if branch taken or unconditional jump
    assign pcwriteex = st_EX & (is_uncond_jump | is_branch_taken);

    // 7. npcop: Determines next PC source. Only active in EX state.
    //    001: Branch Target (ALU_Out)
    //    010: JAL Target (PC + Imm)
    //    100: JALR Target (Reg + Imm)
    //    000: Default/Hold
    assign npcop = (st_EX && is_branch_taken) ? 3'b001 :
                   (st_EX && i_jal)           ? 3'b010 :
                   (st_EX && i_jalr)          ? 3'b100 :
                   3'b000; 

    // 8. aluAsrc: Selects ALU Input A source. Only active in EX state.
    //    01: Zero/Imm (for LUI) - LUI needs 0 + Imm
    //    10: PC (for AUIPC/JAL)
    //    00: rs1 (Default)
    assign aluAsrc = (st_EX && i_lui) ? 2'b01 :
                     (st_EX && (i_auipc | i_jal)) ? 2'b10 : 
                     2'b00;

    // 9. aluBsrc: Selects ALU Input B source. Only active in EX state.
    //    1: Immediate
    //    0: rs2 (Default)
    assign aluBsrc = st_EX & (I_type_l | I_type_r | S_type | i_jal | i_jalr | i_auipc | i_lui);

    // 10. regdst: 
    //     In original code: 
    //       EX: J_type || R_type
    //       WB: R_type | J_type
    //     Logic: High if in EX or WB, AND is R-type or J-type.
    assign regdst = (st_EX | st_WB) & (R_type | J_type);

endmodule
`endif