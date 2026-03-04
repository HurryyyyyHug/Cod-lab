`ifndef ImmExt_V
`include "def.v" 
`define ImmExt_V

module ImmExt(
    input  [31:0] Instruction,
    input  [4:0]  ext_op,      // 来自 ControlUnit 的控制信号

    output [31:0] imm_ext_out  // 扩展后的立即数
);

    // =========================================================================
    // 1. Immediate Field Extraction (Slicing)
    //    根据 RISC-V 指令格式从 Instruction 中提取原始位
    // =========================================================================
    
    wire [11:0] i_imm = Instruction[31:20];
    wire [11:0] s_imm = {Instruction[31:25], Instruction[11:7]};
    wire [11:0] b_imm = {Instruction[31], Instruction[7], Instruction[30:25], Instruction[11:8]};
    wire [19:0] u_imm = Instruction[31:12];
    wire [19:0] j_imm = {Instruction[31], Instruction[19:12], Instruction[20], Instruction[30:21]};

    // =========================================================================
    // 2. Extension & Selection Logic (Combinational Mux)
    //    替换原有的 always @(*) case 结构
    // =========================================================================

    assign imm_ext_out = 
        (ext_op == `I_IMM) ? {{20{i_imm[11]}}, i_imm} :       // I-type: Sign-ext 12->32
        (ext_op == `S_IMM) ? {{20{s_imm[11]}}, s_imm} :       // S-type: Sign-ext 12->32
        (ext_op == `B_IMM) ? {{19{b_imm[11]}}, b_imm, 1'b0} : // B-type: Sign-ext 12->32, 左移1位
        (ext_op == `U_IMM) ? {u_imm, 12'b0} :                 // U-type: 高20位放前面，低12位补0
        (ext_op == `J_IMM) ? {{11{j_imm[19]}}, j_imm, 1'b0} : // J-type: Sign-ext 20->32, 左移1位
        32'b0;                                                // Default: 0

endmodule
`endif