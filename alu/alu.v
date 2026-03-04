`timescale 10 ns / 1 ns
`ifndef ALU_V
`define ALU_V
`define DATA_WIDTH 32

module alu(
	input  [`DATA_WIDTH - 1:0]  A,
	input  [`DATA_WIDTH - 1:0]  B,
	input  [              2:0]  ALUop,
	output                      Overflow,
	output                      CarryOut,
	output                      Zero,
	output [`DATA_WIDTH - 1:0]  Result
);
	// TODO: Please add your logic design here
	wire [`DATA_WIDTH:0]  rst_full;      // 33-bit result for add/sub
	reg [`DATA_WIDTH-1:0] Result_data;  // Final 32-bit data result
	reg of_reg;                         // Overflow flag
	reg cf_reg;                         // CarryOut flag (from 33rd bit)
	reg sltf_reg;                       // SLT (Signed Less Than) flag
	reg sltuf_reg;                      // SLTU (Unsigned Less Than) flag

	// 确定 B 的操作数：B (for ADD) 或 (~B + 1) (for SUB/SLT/SLTU)
	// 3'b010 是 ADD，其他算术操作（3'b110, 3'b011, 3'b111）是 SUB
	wire is_add_op = (ALUop == 3'b010);
	wire is_sub_op = (ALUop == 3'b110) || (ALUop == 3'b111) || (ALUop == 3'b011);
	wire cin = is_sub_op ? 1'b1 : 1'b0;
	wire [`DATA_WIDTH - 1:0] B_prime_val = is_add_op ? B : ~B;  //这里不能简单取反+1，应该保留cin

	wire R_sign = rst_full[`DATA_WIDTH-1];
	wire A_sign = A[`DATA_WIDTH-1];
	wire B_sign = B[`DATA_WIDTH-1]; 

	assign rst_full = {1'b0, A} + {1'b0, B_prime_val} + {{`DATA_WIDTH{1'b0}}, cin};
	always @(*) begin
		Result_data = 32'h0;
		of_reg = 1'b0;
		cf_reg = 1'b0;
		sltf_reg = 1'b0;
		sltuf_reg = 1'b0;

		// 1. 执行算术操作 (用于 ADD/SUB/SLT/SLTU)
		if (is_add_op || is_sub_op) begin
			
			// CarryOut (cf_reg): 33位结果的最高位
			cf_reg = rst_full[`DATA_WIDTH]; 
			
			// Overflow (of_reg): 
			if (is_add_op) begin 
				// ADD: A, B 同号，结果异号
				of_reg = ~(A_sign ^ B_sign) & (A_sign ^ R_sign);
			end 
			else begin // is_sub_op
				// SUB: A, (-B) 同号，结果异号 (即 A, B 异号，结果与 A 异号)
				of_reg = (A_sign ^ B_sign) & (A_sign ^ R_sign);
			end
			
			// SLT/SLTU Flags 
			// sltf: Signed Set Less Than (A < B): Overflow XOR SignBit of Result
			sltf_reg = of_reg ^ R_sign; 
			
			// sltuf: Unsigned Set Less Than (A < B): A - B 产生借位 (CarryOut=0)
			sltuf_reg = ~cf_reg; 
		end

		case (ALUop)
			3'b000: Result_data = A & B;      // AND, ANDI
			3'b001: Result_data = A | B;      // OR, ORI
			
			// 3'b010: ADD, LW, SW (输出算术结果)
			3'b010: Result_data = rst_full[`DATA_WIDTH-1:0];
			
			// 3'b011: SLTU (输出 sltuf 标志)
			3'b011: Result_data = {31'b0, sltuf_reg};
			
			3'b100: Result_data = A ^ B;      // XOR, XORI
			
			3'b101: Result_data = A ~^ B;     // NOR (Not-XOR)
			
			// 3'b110: SUB (输出算术结果)
			3'b110: Result_data = rst_full[`DATA_WIDTH-1:0];
			
			// 3'b111: SLT (输出 sltf 标志)
			3'b111: Result_data = {31'b0, sltf_reg};
		
		default: Result_data = 32'h0;
		endcase
	end

	assign Result = Result_data;
	assign Overflow = of_reg; 
	assign CarryOut = cf_reg;
	assign Zero = (Result_data == 32'h0);
endmodule
`endif