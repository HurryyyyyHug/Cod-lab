`timescale 10ns / 1ns

`include "PC.v"
`include "NPC.v"
`include "ControlUnit.v"
`include "ImmExt.v"
`include "../alu/alu.v"
`include "../reg_file/reg_file.v"
`include "../shifter/shifter.v"

module simple_cpu(
	input             clk,
	input             rst,

	output [31:0]     PC,
	input  [31:0]     Instruction,

	output [31:0]     Address,	// 数据访问端口地址，仅仅通过读写信号区分
	output            MemWrite,
	output [31:0]     Write_data,
	output [ 3:0]     Write_strb,

	input  [31:0]     Read_data,
	output            MemRead
);

	// THESE THREE SIGNALS ARE USED IN OUR TESTBENCH
	// PLEASE DO NOT MODIFY SIGNAL NAMES
	// AND PLEASE USE THEM TO CONNECT PORTS
	// OF YOUR INSTANTIATION OF THE REGISTER FILE MODULE
	wire			RF_wen;
	wire [4:0]		RF_waddr;
	wire [31:0]		RF_wdata;

	// TODO: PLEASE ADD YOUR CODE BELOW
	wire [6:0]	opcode;
	wire [4:0]	rd;
	wire [4:0]	rs1;
	wire [4:0]	rs2;
	wire [2:0]	func3;
	wire [6:0]	func7;

	// control signals
	wire            regdst,branch,memtotreg,aluBsrc,shamtimm,regwritesrc; 
    wire[1:0]		aluAsrc;		// the first operand of alu, i_lui is 32'b0, i_jal and i_auipc is pc
	wire[2:0]     	Aluop, npcop;	// alu's op, including 8 types; npcop: next pc's op
	wire[2:0]		unalign;		// unalign access to mem
	
	wire[31:0] 	Regr_Data1, Regr_Data2; 
	wire[31:0]	Alu_A,Alu_B,Alu_Rst;
	wire 		OverFlow,CarryOut,Zero;
	wire[31:0]	Shift_Rst;     		// shifter's result

	wire[31:0]	PC;		
	wire[31:0]	NPC;

	wire[31:0]	immout;


	wire[4:0]	imm_shamt;
	wire[1:0]	shmop;
	wire[11:0]	i_imm,s_imm,b_imm;
	wire[19:0]	u_imm,j_imm;

	wire[4:0]	extop;				//extender's op
	wire 		pcplus4toreg;		//shall we write pc+4 to rd?

	wire[1:0]	shiftop;			//shifter's op
	wire[31:0]	shift_out;
	wire[4:0]	shamt;				

	wire[31:0]  lbu_data, lb_data, lh_data, lhu_data;

	wire[1:0] 	addr_offset = Alu_Rst[1:0];
	wire[4:0]	byte_shift = addr_offset * 8;
	wire[31:0] shift_data = Read_data >> byte_shift;

	wire [4:0] store_shift_amount = (func3 == 3'b010) ? 5'b0 : // SW: 0 shift
                                (func3 == 3'b001) ? {Alu_Rst[1], 4'b0} : // SH: 0 or 16 shift (if A[1]==0 -> 0, if A[1]==1 -> 16)
                                {Alu_Rst[1:0], 3'b0}; // SB: 0, 8, 16, or 24 shift

	assign imm_shamt = Instruction[24:20];
	assign i_imm = Instruction[31:20];
	assign s_imm = {Instruction[31:25],Instruction[11:7]};
	assign b_imm = {Instruction[31],Instruction[7],Instruction[30:25],Instruction[11:8]};
	assign u_imm = {Instruction[31:12]};
	assign j_imm = {Instruction[31],Instruction[19:12],Instruction[20],Instruction[30:21]};

	assign lb_data = {{24{shift_data[7]}}, shift_data[7:0]}; // lbu load low byte and signed-ext
	assign lbu_data = {24'b0, shift_data[7:0]};
	assign lh_data = {{16{shift_data[15] }}, shift_data[15:0]}; 
	assign lhu_data = {16'b0, shift_data[15:0]};

	assign opcode = Instruction[6:0];
	assign rd = Instruction[11:7];
	assign rs1 = Instruction[19:15];
	assign rs2 = Instruction[24:20];
	assign func3 = Instruction[14:12];
	assign func7 = Instruction[31:25];

	assign RF_wdata = RF_wdata_r;
	assign RF_waddr = rd;
	assign Alu_A = aluAsrc[0] ? 32'b0 : (aluAsrc[1] ? PC : Regr_Data1);
	assign Alu_B = aluBsrc ? immout : Regr_Data2;
	assign Address = Alu_Rst;
	assign Write_data = Write_data_reg;
	assign shamt = shamtimm ? (imm_shamt) : Regr_Data2[4:0];

	reg[31:0] RF_wdata_r;
	always @* begin
    	if (pcplus4toreg) begin
    	    RF_wdata_r = PC + 4;
    	end 
		else if (memtotreg) begin
			case(unalign)
			// Load Byte/Halfword 
            	3'b001: RF_wdata_r = lb_data;  // Load Byte, Signed
            	3'b010: RF_wdata_r = lbu_data; // Load Byte, Unsigned
            	3'b011: RF_wdata_r = lh_data;  // Load Halfword, Signed
            	3'b100: RF_wdata_r = lhu_data; // Load Halfword, Unsigned
			default:RF_wdata_r = Read_data;
			endcase	
    	end 
		else if (regwritesrc) begin
        	RF_wdata_r = shift_out;
    	end 
		else begin
			RF_wdata_r = Alu_Rst;
		end
	end

	reg [31:0] Write_data_reg;
	always @* begin
    	// Store 指令：将 rs2 的有效低位左移到 Wdata 的正确位置
    	if (MemWrite) begin
        	case (func3)
            	3'b000: begin // SB (Store Byte)
                // 只取 rs2 的低 8 位，并左移 0/8/16/24 位
                Write_data_reg = Regr_Data2[7:0] << (addr_offset * 8); 
            	end
            	3'b001: begin // SH (Store Halfword)
                // 只取 rs2 的低 16 位，并左移 0/16 位
                Write_data_reg = Regr_Data2[15:0] << (Alu_Rst[1] * 16); 
            	end
            	3'b010: begin // SW (Store Word)
                Write_data_reg = Regr_Data2; 
            	end
            default: Write_data_reg = 32'hX; // 默认值
        	endcase
    	end
    	else begin
        Write_data_reg = 32'h0; //default value, 
    	end
	end


	PC U_PC(
		.clk(clk),
		.rst(rst),
		.npc(NPC),

		.pc(PC)
	); 

	ControlUnit U_ControlUnit(
		.opcode(opcode), 
		.func7(func7), 
		.func3(func3), 
		.zero(Zero), 
		.addr_offset(Alu_Rst[1:0]),

		.regdst(regdst),
		.branch(branch),
		.memread(MemRead),
		.memtoreg(memtotreg),
		.aluop(Aluop),
		.memwrite(MemWrite),
		.aluBsrc(aluBsrc),
		.aluAsrc(aluAsrc),
		.regwrite(RF_wen),
		.shamtimm(shamtimm),
		.npcop(npcop),
		.extop(extop),
		.pcplus4toreg(pcplus4toreg),
		.shiftop(shiftop),
		.regwritesrc(regwritesrc),
		.unalign(unalign),
		.write_strb(Write_strb)
	);

	NPC U_NPC(
		.zero(Zero),
		.func3(func3),
		.branch(npcop[0]),
		.i_jal(npcop[1]),
		.i_jalr(npcop[2]),
		.aluout(Alu_Rst),
		.pc(PC),
		.imm(immout),

		.npc(NPC)
	);

	ImmExt U_ImmExt(
		.i_imm(i_imm),
		.s_imm(s_imm),
		.b_imm(b_imm),
		.u_imm(u_imm),
		.j_imm(j_imm),
		.ext_op(extop),

		.imm_ext(immout)
	);

	alu U_alu(
		.A(Alu_A),
		.B(Alu_B),
		.ALUop(Aluop),

		.Overflow(OverFlow),
		.CarryOut(CarryOut),
		.Zero(Zero),
		.Result(Alu_Rst)
	);

	reg_file U_rf(
		.clk(clk),
		.waddr(RF_waddr),
		.raddr1(rs1),
		.raddr2(rs2),
		.wen(RF_wen),
		.wdata(RF_wdata),

		.rdata1(Regr_Data1),
		.rdata2(Regr_Data2)
	);

	shifter U_shifter(
		.A(Regr_Data1), //rs1
		.B(shamt),
		.Shiftop(shiftop),

		.Result(shift_out)
	);
endmodule
