`timescale 10 ns / 1 ns
`ifndef REG_FILE_V
`define REG_FILE_V
// `define DATA_WIDTH 32
// `define ADDR_WIDTH 5

module reg_file(
	input                       clk,
	input  [4:0]  waddr,
	input  [4:0]  raddr1,
	input  [4:0]  raddr2,
	input                       wen,
	input  [31:0]  wdata,
	output [31:0]  rdata1,
	output [31:0]  rdata2
);

	// TODO: Please add your logic design here
	localparam REG_CNT = 32'd1;
	integer i; 
	reg [31:0] regFile[0:(1 << 5) - 1];
	
	initial begin
	for (i=0; i < 32; i = i + 1) begin
		regFile[i] = 32'h00000000;
		end
	end
	// write regfile when write_enable and wdata 
	always @(posedge clk) begin
		if(wen)	
		regFile[waddr] <= wdata;
	end
	
	wire zero_addr1 = (raddr1 == 5'b0);
	wire zero_addr2 = (raddr2 == 5'b0);
	wire Zero_data  = 32'b0;

	assign rdata1 = ({32{zero_addr1}} & Zero_data ) | ( {32{~zero_addr1}} & regFile[raddr1]);
	assign rdata2 = ({32{zero_addr2}} & Zero_data ) | ( {32{~zero_addr2}} & regFile[raddr2]);

endmodule
`endif 