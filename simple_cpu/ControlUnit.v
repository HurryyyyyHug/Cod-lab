`ifndef CU_V
`define CU_V
`define DATA_WIDTH 32
module ControlUnit(
        input [6:0]     opcode,
        input [6:0]     func7,
        input [2:0]     func3,
        input           zero,
        input[1:0]      addr_offset,
        
        output          regdst,
        output          branch,
        output          memread,
        output          memtoreg,
        output[2:0]     aluop,
        output          memwrite,
        output          aluBsrc,
        output[1:0]     aluAsrc,
        output          regwrite,
        output          shamtimm,
        output          regwritesrc,
        output[2:0]     npcop,
        output[4:0]     extop,
        output          pcplus4toreg,
        output[1:0]     shiftop,
        output[2:0]     unalign,
        output[3:0]     write_strb
);
        //R-format opcode:0110011
        wire R_type = (opcode == 7'b0110011);

                wire i_add = R_type & (func7 == 7'b0000000) & (func3 == 3'b000);
                wire i_sub = R_type & (func7 == 7'b0100000) & (func3 == 3'b000);
                wire i_sll = R_type & (func7 == 7'b0000000) & (func3 == 3'b001);
                wire i_slt = R_type & (func7 == 7'b0000000) & (func3 == 3'b010);
                wire i_sltu = R_type & (func7 == 7'b0000000) & (func3 == 3'b011);
                wire i_xor = R_type & (func7 == 7'b0000000) & (func3 == 3'b100);
                wire i_srl = R_type & (func7 == 7'b0000000) & (func3 == 3'b101);
                wire i_sra = R_type & (func7 == 7'b0100000) & (func3 == 3'b101);
                wire i_or = R_type & (func7 == 7'b0000000) & (func3 == 3'b110);
                wire i_and = R_type & (func7 == 7'b0000000) & (func3 == 3'b111);
        
        //S-format opcode:0100011
        wire S_type = (opcode == 7'b0100011);
                wire i_sb = S_type & (func3 == 3'b000);
                wire i_sh = S_type & (func3 == 3'b001);
                wire i_sw = S_type & (func3 == 3'b010);
        
        //I-format opcode: 0010011 | 0000011
        wire I_type_l = (opcode == 7'b0000011);
                wire i_lb = I_type_l & (func3 == 3'b000);
                wire i_lh = I_type_l & (func3 == 3'b001);
                wire i_lw = I_type_l & (func3 == 3'b010);
                wire i_lbu = I_type_l & (func3 == 3'b100);
                wire i_lhu = I_type_l & (func3 == 3'b101);
        wire I_type_r = (opcode == 7'b0010011);
                wire i_addi = I_type_r & (func3 == 3'b000);
                wire i_slti = I_type_r & (func3 == 3'b010);
                wire i_sltiu = I_type_r & (func3 == 3'b011);
                wire i_xori = I_type_r & (func3 == 3'b100);
                wire i_ori = I_type_r & (func3 == 3'b110);
                wire i_andi = I_type_r & (func3 == 3'b111);
                wire i_slli = I_type_r & (func3 == 3'b001);
                wire i_srli = I_type_r & (func3 == 3'b101) & (func7 == 7'b0000000);
                wire i_srai = I_type_r & (func3 == 3'b101) & (func7 == 7'b0100000);

        // B-format opcode: 1100011    
        wire B_type = (opcode == 7'b1100011);
                wire i_beq = B_type & (func3 == 3'b000);
                wire i_bne = B_type & (func3 == 3'b001);
                wire i_blt = B_type & (func3 == 3'b100);
                wire i_bge = B_type & (func3 == 3'b101);
                wire i_bltu = B_type & (func3 == 3'b110);
                wire i_bgeu = B_type & (func3 == 3'b111);
        

        wire J_type = (opcode == 7'b1101111);
                wire i_jal = J_type;
        
        wire i_lui = (opcode == 7'b0110111);
        wire i_auipc = (opcode == 7'b0010111);
        wire i_jalr = (opcode == 7'b1100111);
        wire i_shift = (i_sll | i_srl | i_sra | i_slli | i_srli | i_srai);
        
        reg [2:0] aluop_r;
        reg [1:0] shiftop_r;
        reg [1:0] aluAsrc_r;
        reg [2:0] unalign_r;

        // generate control signals
        assign regwrite = R_type | I_type_l | I_type_r | i_jalr | i_jal | i_lui | i_auipc; // write regfile
        assign memwrite = S_type;
        assign aluBsrc = I_type_l | I_type_r | S_type | i_jal | i_jalr | i_auipc | i_lui;   // select Instruction's imm as aluB
        
        assign branch = B_type;
        assign memread = I_type_l;
        assign memtoreg = I_type_l;
        assign regdst = regwrite; // always 1

        assign shamtimm = (i_slli | i_srli | i_srai);
        assign regwritesrc = i_shift;

        assign npcop[2] = i_jalr; // JALR
        assign npcop[1] = i_jal;  // JAL
        assign npcop[0] = B_type; // Branch Int ent

        assign extop[4] = i_jal;
        assign extop[3] = i_lui | i_auipc;
        assign extop[2] = B_type;
        assign extop[1] = S_type;
        assign extop[0] = I_type_l | i_addi | i_slti | i_sltiu | i_xori | i_ori | i_andi | i_jalr;

        assign pcplus4toreg = J_type | i_jalr;
        assign aluAsrc = aluAsrc_r;         
        assign aluop = aluop_r;
        assign shiftop = shiftop_r;
        assign unalign = unalign_r;
        
        assign write_strb = memwrite ? (
    	        // SW (Store Word, func3 == 3'b010)
    	        (func3 == 3'b010) ? 4'b1111 :
    	        // SH (Store Halfword, func3 == 3'b001)
    	        (func3 == 3'b001) ? 
                // SH logic: check Address[1] for halfword offset
                (addr_offset[1] ? 4'b1100 : 4'b0011) :
    	        // SB (Store Byte, func3 == 3'b000)
    	        (func3 == 3'b000) ? 
        	        ( 
        	        (addr_offset == 2'b00) ? 4'b0001 : // Byte 0
            	        (addr_offset == 2'b01) ? 4'b0010 : // Byte 1
            	        (addr_offset == 2'b10) ? 4'b0100 : // Byte 2
            	        4'b1000                            // Byte 3 (addr_offset == 2'b11)
        	        ) :     4'b0000 
		) : 4'b0000;

        
        always @(*) begin
        // ALUop Generation Logic
                // Default to NOR 
                aluop_r = 3'b101; 
                
                // 1. ADD / Address Calculation (3'b010)
                if (i_add | i_addi | I_type_l | S_type | i_auipc | i_jalr | i_jal | i_lui)
                aluop_r = 3'b010; 
                
                // 2. SUB / Branch Comparison (3'b110)
                else if (i_sub | i_beq | i_bne)
                aluop_r = 3'b110; 

                // 3. AND (3'b000) ANDI/AND
                else if (i_and | i_andi)
                aluop_r = 3'b000; // AND
                else if (i_or | i_ori)
                aluop_r = 3'b001; // OR
                else if (i_xor | i_xori)
                aluop_r = 3'b100; // XOR
                
                else if (i_slt | i_slti | i_blt | i_bge)
                aluop_r = 3'b111; // SLT
                else if (i_sltu | i_sltiu | i_bltu | i_bgeu)
                aluop_r = 3'b011; // SLTU

        // generate shiftop_r
                shiftop_r = 2'b01;
                if (i_sll | i_slli) begin
                        shiftop_r = 2'b00;
                end
                else if (i_srl | i_srli) begin
                        shiftop_r = 2'b10;
                end
                else if (i_sra | i_srai) begin
                        shiftop_r = 2'b11;
                end

                aluAsrc_r = 2'b00;
                if (i_lui) begin
                        aluAsrc_r = 2'b01; // 32'b0
                end
                else if (i_auipc | i_jal) begin
                        aluAsrc_r = 2'b10; // AUIPC, JAL: select PC
                end
        //generate unalign_r
                unalign_r = 3'b000;
                if(i_lb) begin
                        unalign_r = 3'b001;
                end
                else if(i_lbu) begin
                        unalign_r = 3'b010;
                end
                else if(i_lh) begin
                        unalign_r = 3'b011;
                end
                else if(i_lhu) begin
                        unalign_r = 3'b100;
                end

        end


endmodule       
`endif