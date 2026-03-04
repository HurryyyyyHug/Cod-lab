`ifndef SHIFTER_V
`define SHIFTER_V
`timescale 10 ns / 1 ns
`define DATA_WIDTH 32

module shifter (
	input  [`DATA_WIDTH - 1:0] A,	// num to shift
	input  [              4:0] B,	// len of shift
	input  [              1:0] Shiftop,	// operate : 00 leftshift 10 logical-right-shift 11 arithmetic-right-shift
	output [`DATA_WIDTH - 1:0] Result	// rst
);
	
	// TODO: Please add your logic code here	
	reg[`DATA_WIDTH * 2 -1:0] 	rst64;
	reg[`DATA_WIDTH -1:0]	rst32;
	wire			flag; // simble bit
	assign flag = A[`DATA_WIDTH - 1];

	/* fit rulls：
	*	left-shift: 0->lower bits
	*	logical-right-shift: 0->higher bits
	*	arithmetic-right-shift: simble->higher bits	
	*/
	always @(*) begin
		case (Shiftop)
			2'b00: rst32 = A << B; //left-shift
			2'b10: rst32 = A >> B; //logical-right-shift
			2'b11: begin
				rst32 = $signed(A) >>> B;
			end
			default:
				rst32 = A; 
		endcase
	end
	

	assign Result = rst32;
endmodule
`endif 