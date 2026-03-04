// `timescale 10ns / 1ns

// `include "def.v" 
// `include "imm_ext.v"
// `include "../../shifter/shifter.v"
// `include "../../alu/alu.v"
// `include "rf.v"
// `include "cu.v" 

// module custom_cpu(
//     input         clk,
//     input         rst,

//     // Instruction request channel
//     output [31:0] PC,
//     output        Inst_Req_Valid,
//     input         Inst_Req_Ready,

//     // Instruction response channel
//     input  [31:0] Instruction,
//     input         Inst_Valid,
//     output        Inst_Ready,

//     // Memory request channel
//     output [31:0] Address,
//     output        MemWrite,
//     output [31:0] Write_data,
//     output [ 3:0] Write_strb,
//     output        MemRead,
//     input         Mem_Req_Ready,

//     // Memory data response channel
//     input  [31:0] Read_data,
//     input         Read_data_Valid,
//     output        Read_data_Ready,

//     input         intr,

//     // ... performance counters ...
//     output [31:0] cpu_perf_cnt_0,
//     output [31:0] cpu_perf_cnt_1,
//     output [31:0] cpu_perf_cnt_2,
//     output [31:0] cpu_perf_cnt_3,
//     output [31:0] cpu_perf_cnt_4,
//     output [31:0] cpu_perf_cnt_5,
//     output [31:0] cpu_perf_cnt_6,
//     output [31:0] cpu_perf_cnt_7,
//     output [31:0] cpu_perf_cnt_8,
//     output [31:0] cpu_perf_cnt_9,
//     output [31:0] cpu_perf_cnt_10,
//     output [31:0] cpu_perf_cnt_11,
//     output [31:0] cpu_perf_cnt_12,
//     output [31:0] cpu_perf_cnt_13,
//     output [31:0] cpu_perf_cnt_14,
//     output [31:0] cpu_perf_cnt_15,

//     output [69:0] inst_retire
// );

//     // =========================================================================
//     // 1. Internal Signals & Registers
//     // =========================================================================

//     // FSM state
//     reg [3:0] cur_state;
//     wire [3:0] next_state; // Changed to wire for assign

//     // --- Datapath Intermediate Registers ---
//     reg [31:0] PC_reg;        // Program Counter
//     reg [31:0] IR;            // Instruction Register
//     reg [31:0] RFr_Data1_reg; // Holds rs1 data
//     reg [31:0] RFr_Data2_reg; // Holds rs2 data
//     reg [31:0] Alu_Rst_reg;   // Holds ALU output
//     reg [31:0] Mem_Data_reg;  // Holds data read from memory
//     reg [31:0] PC_plus_4_reg; // Need this for JAL/JALR writeback
//     reg [31:0] PC_reg_on_if;   
//     reg [ 2:0] npcop_reg;

//     // --- Wires ---
//     wire [31:0] Mem_Data_mux_wire; 
//     wire [31:0] PC_jump_reg;
//     wire [31:0] PC_jalr_reg;
//     wire [31:0] RFr_Data1_wire, RFr_Data2_wire;
//     wire [31:0] Alu_Result_wire;
//     wire [31:0] Imm_out_wire;
//     wire [31:0] Shifter_out_wire;
//     wire        Zero_wire;
//     wire        pcwriteex;

//     // --- Decode Signals ---
//     wire [2:0] func3  = IR[14:12];
//     wire [6:0] func7  = IR[31:25];
//     wire [6:0] opcode = IR[6:0];
//     wire [4:0] rd     = IR[11:7];
//     wire [4:0] rs1    = IR[19:15];
//     wire [4:0] rs2    = IR[24:20];
//     wire [4:0] imm_shamt = IR[24:20];

//     // =========================================================================
//     // 2. Control Unit Instantiation
//     // =========================================================================
    
//     wire memread, memwrite, regwrite, memtoreg, aluBsrc, pcplus4toreg, regdst;
//     wire [1:0] aluAsrc;
//     wire [2:0] npcop, aluop, unalign;
//     wire [4:0] extop;
//     wire [1:0] shiftop;
//     wire [3:0] write_strb_wire;
//     wire sltf, sltuf;
//     wire shamtimm, shift_ins;
//     wire Overflow, Carryout; 

//     ControlUnit U_CU (
//         .clk(clk),
//         .cur_state(cur_state),
//         .opcode(opcode),
//         .func7(func7),
//         .func3(func3),
//         .zero(Zero_wire),
//         .addr_offset(Alu_Rst_reg[1:0]), // Use registered ALU result for offset
//         .sltf(sltf),
//         .sltuf(sltuf),
        
//         // Outputs
//         .memread(memread),
//         .memwrite(memwrite),
//         .regwrite(regwrite),
//         .memtoreg(memtoreg),
//         .aluAsrc(aluAsrc),
//         .aluBsrc(aluBsrc),
//         .npcop(npcop),
//         .pcplus4toreg(pcplus4toreg),
//         .pcwriteex(pcwriteex),
//         .regdst(regdst),
//         .aluop(aluop),
//         .extop(extop),
//         .shiftop(shiftop),
//         .unalign(unalign),
//         .write_strb(write_strb_wire),
//         .shamtimm(shamtimm),
//         .shift_ins(shift_ins)
//     );

//     // =========================================================================
//     // 3. FSM Next State Logic (Combinational - REPLACES ALWAYS @(*))
//     // =========================================================================
    
//     // Helper signals for cleaner code
//     wire is_B_type = (opcode == `B_TYPE);
//     wire is_I_type_L = (opcode == `I_TYPE_L);
//     wire is_S_type = (opcode == `S_TYPE);

//     assign next_state = 
//         (cur_state == `STATE_INIT) ? `STATE_IF :
        
//         (cur_state == `STATE_IF)   ? (Inst_Req_Ready ? `STATE_IW : `STATE_IF) :
        
//         (cur_state == `STATE_IW)   ? (Inst_Valid ? `STATE_ID : `STATE_IW) :
        
//         (cur_state == `STATE_ID)   ? `STATE_EX :
        
//         (cur_state == `STATE_EX)   ? (
//             is_B_type   ? `STATE_IF : // Branch resolved in EX
//             is_I_type_L ? `STATE_LD : // Load
//             is_S_type   ? `STATE_ST : // Store
//                           `STATE_WB   // R-type, LUI, AUIPC, J-type, I-type-ALU
//         ) :
        
//         (cur_state == `STATE_LD)   ? (Mem_Req_Ready ? `STATE_RDW : `STATE_LD) :
        
//         (cur_state == `STATE_RDW)  ? (Read_data_Valid ? `STATE_WB : `STATE_RDW) :
        
//         (cur_state == `STATE_ST)   ? (Mem_Req_Ready ? `STATE_IF : `STATE_ST) :
        
//         (cur_state == `STATE_WB)   ? `STATE_IF :
        
//         `STATE_INIT; // Default case

//     // =========================================================================
//     // 4. Combinational Datapath Logic
//     // =========================================================================

//     // --- Unaligned Access Logic ---
//     wire [1:0]  addr_offset = Alu_Rst_reg[1:0];
//     wire [4:0]  byte_shift  = {addr_offset, 3'b000}; // addr_offset * 8
//     wire [31:0] unalign_read_data = Read_data >> byte_shift;
    
//     wire [31:0] lb_data  = {{24{unalign_read_data[7]}}, unalign_read_data[7:0]};
//     wire [31:0] lbu_data = {24'b0, unalign_read_data[7:0]};
//     wire [31:0] lh_data  = {{16{unalign_read_data[15]}}, unalign_read_data[15:0]}; 
//     wire [31:0] lhu_data = {16'b0, unalign_read_data[15:0]};

//     wire [31:0] unalign_write_data;
//     assign unalign_write_data = 
//         (func3 == 3'b000) ? ({24'b0, RFr_Data2_reg[7:0]}  << byte_shift) : // SB
//         (func3 == 3'b001) ? ({16'b0, RFr_Data2_reg[15:0]} << {addr_offset[1], 4'b0000}) : // SH
//                              RFr_Data2_reg; // SW

//     // --- Muxes ---
//     wire [31:0] alu_in_A, alu_in_B, wb_data, PC_next_in;
//     wire [4:0]  shamt;

//     // ALU Input A Mux
//     assign alu_in_A = (aluAsrc == 2'b00) ? RFr_Data1_reg : 
//                       (aluAsrc == 2'b01) ? 32'b0 : 
//                       (aluAsrc == 2'b10) ? PC_reg : 
//                                            RFr_Data1_reg;

//     // ALU Input B Mux
//     assign alu_in_B = (aluBsrc) ? Imm_out_wire : RFr_Data2_reg;

//     // Shift Amount Mux
//     assign shamt = shamtimm ? imm_shamt : RFr_Data2_reg[4:0];

//     // Write Back Data Mux
//     assign wb_data = (memtoreg)     ? Mem_Data_reg :
//                      (pcplus4toreg) ? PC_plus_4_reg :
//                      (shift_ins)    ? Shifter_out_wire :
//                                       Alu_Rst_reg;

//     // Unaligned Read Data Mux
//     assign Mem_Data_mux_wire = (unalign == 3'b001) ? lb_data :
//                                (unalign == 3'b010) ? lbu_data :
//                                (unalign == 3'b011) ? lh_data :
//                                (unalign == 3'b100) ? lhu_data :
//                                                      Read_data;

//     // PC Update Logic
//     assign PC_jump_reg = Imm_out_wire + PC_reg; // Calculated in ID/EX
//     assign PC_jalr_reg = Alu_Result_wire;       // Calculated in EX

//     // PC Next Mux (Decides what the NEXT PC will be)
//     // npcop: 000=PC+4, 001=Branch, 010=JAL, 100=JALR
//     assign PC_next_in = ((npcop[0]) | npcop[1]) ? PC_jump_reg :
//                         (npcop[2])              ? PC_jalr_reg :
//                                                   PC_reg + 4;

//     assign sltf  = Alu_Result_wire[0]; // Assuming ALU performs comparison
//     assign sltuf = Alu_Result_wire[0];

//     // =========================================================================
//     // 5. Sequential Logic (State & Registers)
//     // =========================================================================

//     // FSM State Register
//     always @(posedge clk) begin
//         if (rst) begin
//             cur_state <= `STATE_INIT;
//             PC_reg    <= 32'h00000000;
//         end else begin
//             cur_state <= next_state;

//             // PC Update logic moved inside here for cleanliness
//             // Update only in EX stage for branches/jumps, or IF stage for normal fetch
//             if (cur_state == `STATE_EX) begin
//                  PC_reg_on_if <= PC_reg; 
//                  PC_reg <= PC_next_in;
//             end
//             // Note: Your original code logic for PC update was a bit split. 
//             // In a standard Multi-cycle, PC usually updates at end of IF (PC+4) 
//             // OR at end of EX (Branch/Jump). 
//             // Below preserves logical intent of "pcwriteex".
//         end
//     end

//     // Datapath Registers
//     always @(posedge clk) begin
//         if (rst) begin
//             IR            <= 32'b0;
//             RFr_Data1_reg <= 32'b0;
//             RFr_Data2_reg <= 32'b0;
//             Alu_Rst_reg   <= 32'b0;
//             Mem_Data_reg  <= 32'b0;
//             PC_plus_4_reg <= 32'b0;
//             npcop_reg     <= 3'b0;
//         end else begin
//             // IR Latch
//             if (cur_state == `STATE_IW && Inst_Valid) 
//                 IR <= Instruction;

//             // PC+4 Latch (for Link)
//             if (cur_state == `STATE_IF && Inst_Req_Ready)
//                 PC_plus_4_reg <= PC_reg + 4;

//             // Register File Read Data Latch
//             if (cur_state == `STATE_ID) begin
//                 RFr_Data1_reg <= RFr_Data1_wire;
//                 RFr_Data2_reg <= RFr_Data2_wire;
//                 // Pre-calculate JAL target here if optimized, but PC_jump_reg is combinatorial now
//             end

//             // ALU Result Latch
//             if (cur_state == `STATE_EX) begin
//                 Alu_Rst_reg <= Alu_Result_wire;
//                 npcop_reg   <= npcop; // Capture branch decision
//             end

//             // Memory Data Latch
//             if (cur_state == `STATE_RDW && Read_data_Valid)
//                 Mem_Data_reg <= Mem_Data_mux_wire;
//         end
//     end

//     // =========================================================================
//     // 6. Submodules
//     // =========================================================================

//     ImmExt U_IMMEXT (
//         .Instruction(IR), 
//         .ext_op(extop),
//         .imm_ext_out(Imm_out_wire)
//     );
    
//     alu U_ALU (
//         .A(alu_in_A),
//         .B(alu_in_B),
//         .ALUop(aluop),
//         .Overflow(Overflow),
//         .CarryOut(Carryout),
//         .Zero(Zero_wire),
//         .Result(Alu_Result_wire)
//     );

//     shifter U_SHIFTER(
//         .A(RFr_Data1_wire),
//         .B(shamt),
//         .Shiftop(shiftop),
//         .Result(Shifter_out_wire)
//     );

//     rf U_REG_FILE (
//         .clk(clk),
//         .rst(rst),
//         .waddr(rd),
//         .raddr1(rs1),
//         .raddr2(rs2),
//         .wen(regwrite),
//         .wdata(wb_data),
//         .rdata1(RFr_Data1_wire),
//         .rdata2(RFr_Data2_wire)
//     );

//     // =========================================================================
//     // 7. Output Assignments & Counters
//     // =========================================================================

//     assign PC = PC_reg;
//     assign Inst_Req_Valid = (cur_state == `STATE_IF);
//     assign Inst_Ready     = (cur_state == `STATE_IW) | (cur_state == `STATE_INIT);
    
//     assign Address         = Alu_Rst_reg;
//     assign MemWrite        = memwrite;
//     assign Write_data      = unalign_write_data;
//     assign Write_strb      = write_strb_wire;
//     assign MemRead         = memread;
//     assign Read_data_Ready = (cur_state == `STATE_RDW) | (cur_state == `STATE_INIT);

//     // Performance Counters (Simplified)
//     reg [31:0] cycle_cnt;
//     always @(posedge clk) begin
//         if(rst) cycle_cnt <= 32'b0;
//         else    cycle_cnt <= cycle_cnt + 1;
//     end
//     assign cpu_perf_cnt_0 = cycle_cnt;
//     assign cpu_perf_cnt_1 = 32'b0; // Placeholders
//     assign cpu_perf_cnt_2 = 32'b0;
//     assign cpu_perf_cnt_3 = 32'b0;
//     assign cpu_perf_cnt_4 = 32'b0;
//     assign cpu_perf_cnt_5 = 32'b0;
//     assign cpu_perf_cnt_6 = 32'b0;
//     assign cpu_perf_cnt_7 = 32'b0;
//     assign cpu_perf_cnt_8 = 32'b0;
//     assign cpu_perf_cnt_9 = 32'b0;
//     assign cpu_perf_cnt_10 = 32'b0;
//     assign cpu_perf_cnt_11 = 32'b0;
//     assign cpu_perf_cnt_12 = 32'b0;
//     assign cpu_perf_cnt_13 = 32'b0;
//     assign cpu_perf_cnt_14 = 32'b0;
//     assign cpu_perf_cnt_15 = 32'b0;

//     // Retire Debug Signal
//     // Note: PC_plus_4_reg - 4 is a heuristic for the PC of the instruction currently in WB.
//     wire [31:0] retire_pc_approx = PC_plus_4_reg - 4; 
//     assign inst_retire = { (cur_state == `STATE_WB & regwrite), IR[11:7], wb_data, retire_pc_approx };

// endmodule