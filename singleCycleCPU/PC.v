`ifndef PC_V
`define PC_V
`define ADDR_WIDTH 32

/* pc process counter
*       clk:clock
*       rst:reset
*       npc:next pc
*            
*/
module PC(
        input                           clk,  
        input                           rst, 
        input[`ADDR_WIDTH-1 : 0]        npc,
        output reg [`ADDR_WIDTH-1 : 0]       pc

);

        always @(posedge clk, posedge rst) begin
                if(rst)
                        pc <= {`ADDR_WIDTH{1'b0}};
                else    
                        pc <= npc;
        end
endmodule
`endif 