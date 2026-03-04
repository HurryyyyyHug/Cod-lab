`ifndef DATA_ARRS
`define DATA_ARRS
`timescale 10 ns / 1 ns

`define DARRAY_DATA_WIDTH 256
`define DARRAY_ADDR_WIDTH 3

module data_array(
	input                             clk,
	input  [`DARRAY_ADDR_WIDTH - 1:0] waddr,
	input  [`DARRAY_ADDR_WIDTH - 1:0] raddr,
	input                             wen,
	input  [`DARRAY_DATA_WIDTH - 1:0] wdata,
	output [`DARRAY_DATA_WIDTH - 1:0] rdata
);

	reg [`DARRAY_DATA_WIDTH-1:0] array[ (1 << `DARRAY_ADDR_WIDTH) - 1 : 0];
	
	always @(posedge clk)
	begin
		if(wen) begin
			array[waddr] <= wdata;
			// if(wdata != {`DARRAY_DATA_WIDTH{1'b0}})
			// 	$display("[%0t ns] D-ARRAY WRITE: Set Index=%d, Line=%h", 
			// 					$time, waddr, wdata); 
		end
	end

assign rdata = array[raddr];

// always @(posedge clk) begin
//         if (!wen) begin
//             // READ Debug: 打印时间、地址(Set Index)和读出的数据
//             // rdata 是 combinational output，这里打印的是当前 cycle 的输出值。
//             $display("[%0t ns] D-ARRAY READ : Set Index=%d, Word[0]=%h, Line=%h", 
// 				 $time, raddr, rdata[31:0], rdata);
//         end
//     end

endmodule
`endif 