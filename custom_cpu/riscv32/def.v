`ifndef DEF_V
`define DEF_V

// STATE_CODE
`define STATE_WIDTH 4
`define STATE_INIT  4'b0000
`define STATE_IF    4'b0001
`define STATE_IW    4'b0010
`define STATE_ID    4'b0011
`define STATE_EX    4'b0100
`define STATE_LD    4'b0101
`define STATE_ST    4'b0110
`define STATE_RDW   4'b0111 
`define STATE_WB    4'b1000

//`define DATA_WIDTH  32
//`define REG_WIDTH   5

//Instruction Type
`define B_TYPE      7'b1100011
`define S_TYPE      7'b0100011
`define R_TYPE      7'b0110011
`define I_TYPE_R    7'b0010011
`define I_TYPE_L    7'b0000011 
`define J_TYPE      7'b1101111;
`define U_TYPE_LUI  7'b0110111;
`define U_TYPE_AUIPC 7'b0010111;

//IMM-EXT OPCODE
`define I_IMM       5'b00001
`define S_IMM       5'b00010
`define B_IMM       5'b00100
`define U_IMM       5'b01000
`define J_IMM       5'b10000

`define SB_F3       3'b000
`define SH_F3       3'b001

//`define ADDR_WIDTH  5
`endif