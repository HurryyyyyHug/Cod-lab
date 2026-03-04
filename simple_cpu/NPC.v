`ifndef  NPC_v
`define NPC_v
`define ADDR_WIDTH      32

module NPC(
        input           zero,

        input[2:0]      func3, // Needed to distinguish B-type instructions
        input           branch, // Branch Intent (npcop[0])
        input           i_jal, // JAL Intent (npcop[1])
        input           i_jalr, // JALR Intent (npcop[2])

        input[`ADDR_WIDTH-1:0] aluout,
        input[`ADDR_WIDTH-1:0]           pc,
        input[`ADDR_WIDTH-1:0]           imm,

        output reg[`ADDR_WIDTH-1:0]          npc
);

        wire sltf = aluout[0];
        wire sltuf = aluout[0];
        
        wire Branch_EQ = (func3 == 3'b000) & zero; // BEQ
        wire Branch_NE = (func3 == 3'b001) & ~zero; // BNE
    
        wire Branch_LT = (func3 == 3'b100) & sltf; // BLT
        wire Branch_GE = (func3 == 3'b101) & ~sltf; // BGE
        wire Branch_LTU = (func3 == 3'b110) & sltuf; // BLTU
        wire Branch_GEU = (func3 == 3'b111) & ~sltuf; // BGEU
        wire Branch_Taken = Branch_EQ | Branch_NE | Branch_LT | Branch_GE | Branch_LTU | Branch_GEU;

        wire[`ADDR_WIDTH-1:0] PC_Plus4 = pc + 4;
        wire[`ADDR_WIDTH-1:0] PC_Jump_Target = pc + imm; // btype || jal
        wire[`ADDR_WIDTH-1:0] PC_Jalr_Target = aluout;  //  

        always @(*) begin
                if(i_jalr) begin
                        npc = PC_Jalr_Target; 
                end 
                // JAL (Second Priority, npcop[1])
                else if(i_jal) begin
                        npc = PC_Jump_Target; // Assuming IMM is the J-type immediate
                end
                // Branch (Third Priority, npcop[0] AND Branch_Taken)
                else if(Branch_Taken & branch) begin
                        npc = PC_Jump_Target; // Assuming IMM is the B-type immediate
                end 
                // Default Sequential Execution (Lowest Priority)
                else begin
                        npc = PC_Plus4;
                end
 end
endmodule
`endif 