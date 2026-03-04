`ifndef RF_V
`define RF_V
`include "def.v" 

module rf(
	input                       clk,
    input                       rst,
	input  [4:0]  waddr,
	input  [4:0]  raddr1,
	input  [4:0]  raddr2,
	input                       wen,

	input  [31:0]  wdata,
	output [31:0]  rdata1,
	output [31:0]  rdata2
);

	// TODO: Please add your logic design here
	reg [31:0] regFile[0:31];
	
	// write regfile when write_enable and wdata 
	always @(posedge clk) begin
		// if(rst)	begin
        //     integer i;
		// 	for (i=0; i < 32; i = i + 1) 
		// 		regFile[i] = 32'h00000000;
		// end

        if(wen)
            if(waddr != 5'b00000)
                regFile[waddr] <= wdata;
	end
	
	wire zero_addr1 = (raddr1 == 5'b0);
	wire zero_addr2 = (raddr2 == 5'b0);
	wire[31:0] Zero_data  = 32'b0;

	assign rdata1 = ({32{zero_addr1}} & Zero_data ) | ( {32{~zero_addr1}} & regFile[raddr1]);
	assign rdata2 = ({32{zero_addr2}} & Zero_data ) | ( {32{~zero_addr2}} & regFile[raddr2]);

endmodule
`endif 