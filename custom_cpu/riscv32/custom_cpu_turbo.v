// `timescale  10ns / 1ns

// `define ADDR_WIDTH 32
// `define DATA_WIDTH 32

// `define I_IMM_EXT  5'b00001
// `define S_IMM_EXT  5'b00010
// `define B_IMM_EXT  5'b00100
// `define U_IMM_EXT  5'b01000
// `define J_IMM_EXT  5'b10000

// module custom_cpu(
//     input         clk,
//     input         rst,

//     //Instruction request channel
//     output [31:0] PC,
//     output        Inst_Req_Valid,
//     input         Inst_Req_Ready,

//     //Instruction response channel
//     input  [31:0] Instruction,
//     input         Inst_Valid,
//     output        Inst_Ready,

//     //Memory request channel
//     output [31:0] Address,
//     output        MemWrite,
//     output [31:0] Write_data,
//     output [ 3:0] Write_strb,
//     output        MemRead,
//     input         Mem_Req_Ready,

//     //Memory data response channel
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
// 	output [31:0] cpu_perf_cnt_14,
//     output [31:0] cpu_perf_cnt_15,

//     output [69:0] inst_retire
// );
//     //---------IF/IW--------
//     reg[`ADDR_WIDTH - 1:0] PC_Reg_IFIW;
//     reg[`ADDR_WIDTH - 1:0] PC_Plus_4_Reg_IFIW;
//     reg[`ADDR_WIDTH - 1:0]  PC_IFIW_Old;
//     reg                     waiting_response;
//     wire[`ADDR_WIDTH - 1:0] PC_Next;
    
//     //---------IW/ID---------  
//     reg[`DATA_WIDTH - 1:0] IR_Reg_IWID; 
//     reg[`DATA_WIDTH - 1:0] PC_Reg_IWID;
//     reg[`DATA_WIDTH - 1:0] PC_Plus_4_Reg_IWID;
//     reg Inst_Req_Valid_reg;
//     //wire IWID_Write_en;
//     wire PC_en;
//     wire Inst_Req_Accept;    // one-cycle pulse when request accepted (Req && Ready)
//     wire Inst_Transfer_Success; // instruction transfer success (rvalid && rready)

//     //---------ID/EX---------
//     reg[`DATA_WIDTH - 1:0]  Aluin_A_Reg_IDEX;
//     reg[`DATA_WIDTH - 1:0]  Aluin_B_Reg_IDEX;
//     reg[`DATA_WIDTH - 1:0]  PC_Reg_IDEX;
//     reg[`DATA_WIDTH - 1:0]  PC_Plus_4_Reg_IDEX;

//     reg                     MemWrite_Reg_IDEX, MemRead_Reg_IDEX, RegDst_Reg_IDEX, 
//                             RegWrite_Reg_IDEX;
//     reg[2:0]                Aluop_Reg_IDEX;
//     reg[`DATA_WIDTH - 1:0]  RFr_Data2_Reg_IDEX;
//     reg[4:0]                Rd_Reg_IDEX;
//     reg[1:0]                Write_Data_Mem_Mux_IDEX;
//     reg[`DATA_WIDTH - 1:0]  Branch_Target_IDEX;
//     reg[6:0]                Opcode_Reg_IDEX;
//     reg[2:0]                Func3_Reg_IDEX;
//     reg                     I_shift_wb_IDEX;
//     reg                     Is_IShift_Reg_IDEX;
//     reg[31:0]               Branch_Imm_Reg_IDEX;
//     reg[4:0]                Rs1_Reg_IDEX;
//     reg[4:0]                Rs2_Reg_IDEX;
//     reg[4:0]                Imm_Shamt_Reg_IDEX;
//     reg                     Is_Ishift_Reg_IDEX;
//     reg[1:0]                Shift_Op_Reg_IDEX;
//     reg                     Is_PC_Plus_4_WB_Reg_IDEX;

//     reg UseRs1_Reg_IDEX;
//     reg UseRs2_Reg_IDEX;

//     wire[31:0] RFr_Data1;
//     wire[31:0] RFr_Data2;
//     wire[2:0] func3;
//     wire[6:0] func7;
//     wire[6:0] opcode;
//     wire[4:0] rd;
//     wire[4:0] rs1;
//     wire[4:0] rs2;
//     wire[4:0] imm_shamt;
//     wire[4:0] shamt;
//     wire[1:0] shift_op;

//     wire[`DATA_WIDTH - 1:0] Imm_out_Wire;

//     // ID control sigs
//     wire[1:0] AluA_src;
//     wire AluB_src;
//     wire memwrite, memread, regdst, regwrite;
//     wire is_pc_plus_4_wb;
//     wire[2:0] Aluop;
//     wire[1:0] write_mem_data_mux; // 10: sh ; 01: sb; 00: sw 
//     wire[4:0] Ext_op;
    
//     // FIX: 移出 always 块，用于 ID 阶段的 WB 旁路
//     wire [31:0] RF_R1_Fwd_ID;
//     wire [31:0] RF_R2_Fwd_ID;


//     //-----------EX/MEM-----------
//     reg[`DATA_WIDTH - 1:0]  Alu_Result_Reg_EXMEM;
//     reg                     MemWrite_Reg_EXMEM, MemRead_Reg_EXMEM; 
//     reg[`DATA_WIDTH - 1:0]  RFr_Data2_Reg_EXMEM;
//     reg[4:0]                Rd_Reg_EXMEM;
//     reg[1:0]                Write_Data_Mem_Mux_EXMEM;
//     reg[`DATA_WIDTH - 1:0]  PC_Reg_EXMEM;
//     reg[`DATA_WIDTH - 1:0]  PC_Plus_4_Reg_EXMEM;
//     reg[2:0]                Func3_Reg_EXMEM;
//     reg[`DATA_WIDTH - 1:0]  Shift_Out_Reg_EXMEM;
//     reg                     RegWrite_Reg_EXMEM;   
//     reg                     I_shift_wb_EXMEM;
//     reg                     Is_PC_Plus_4_WB_Reg_EXMEM;
//     reg [31:0]              Jump_Target_Reg;
//     reg                     MemWrite_Ack,MemRead_Ack;
//     reg                     Inject_NOP_IDEX;
//     reg                     flush_pending;

//     wire overflow, carryout, zero, sltf, sltuf;
//     wire[`DATA_WIDTH - 1:0] shifter_out_wire;
//     wire[`DATA_WIDTH - 1:0] Alu_res_wire;
//     wire                    Load_Use_Hazard;
//     wire                    Stall_Pipeline;     // Main stall control sigs
//     wire                    Flush_Pipeline;
//     wire                    Jump_or_Branch_Taken_EX;
//     wire [`ADDR_WIDTH - 1:0]Jump_Target;
//     wire[31:0]              Branch_Target_EX;
//     //-----------MEM/RDW----------  write mem  
//     reg[`DATA_WIDTH - 1:0]  Alu_Result_Reg_MEMRDW;
//     reg                     MemRead_Reg_MEMRDW;
//     reg                     RegWrite_Reg_MEMRDW;
//     reg[4:0]                Rd_Reg_MEMRDW;
//     reg[`DATA_WIDTH - 1:0]  PC_Reg_MEMRDW;
//     reg[`DATA_WIDTH - 1:0]  PC_Plus_4_Reg_MEMRDW;
//     reg[`DATA_WIDTH - 1:0]  Shift_Out_Reg_MEMRDW;
//     reg                     I_shift_wb_MEMRDW;
//     reg                     Is_PC_Plus_4_WB_Reg_MEMRDW;
//     reg[2:0]                Func3_Reg_MEMRDW;
    
//     wire[`DATA_WIDTH - 1:0] Write_Mem_Data;

    
//     //-----------RDW/WB------------
//     reg[`DATA_WIDTH - 1:0]  Wb_Data_Reg_WB;
//     reg                     RegWrite_Reg_WB;
//     reg[`DATA_WIDTH - 1:0]  PC_Reg_WB;
//     reg[4:0]                Rd_Reg_WB;
//     reg                     MemRead_Reg_WB; //区分写回的数据是从内存读取的，因为MemReadRegMeMRDW已经在写回阶段不在记录当前写回指令是否来自读取内存
        
//     wire[`DATA_WIDTH - 1:0] Wb_Data_Mux_MEMRDW;

//     wire[69:0] inst_retire_reg;

//     assign func3 = IR_Reg_IWID[14:12];
//     assign func7 = IR_Reg_IWID[31:25];
//     assign opcode = IR_Reg_IWID[6:0];
//     assign rd = IR_Reg_IWID[11:7];
//     assign rs1 = IR_Reg_IWID[19:15];
//     assign rs2 = IR_Reg_IWID[24:20];
//     assign imm_shamt = IR_Reg_IWID[24:20];


//     //R-format opcode:0110011
//     wire R_type = (opcode == 7'b0110011);
//         wire i_add = R_type & (func7 == 7'b0000000) & (func3 == 3'b000);
//         wire i_sub = R_type & (func7 == 7'b0100000) & (func3 == 3'b000);
//         wire i_sll = R_type & (func7 == 7'b0000000) & (func3 == 3'b001);
//         wire i_slt = R_type & (func7 == 7'b0000000) & (func3 == 3'b010);
//         wire i_sltu = R_type & (func7 == 7'b0000000) & (func3 == 3'b011);
//         wire i_xor = R_type & (func7 == 7'b0000000) & (func3 == 3'b100);
//         wire i_srl = R_type & (func7 == 7'b0000000) & (func3 == 3'b101);
//         wire i_sra = R_type & (func7 == 7'b0100000) & (func3 == 3'b101);
//         wire i_or = R_type & (func7 == 7'b0000000) & (func3 == 3'b110);
//         wire i_and = R_type & (func7 == 7'b0000000) & (func3 == 3'b111);
        
//     //S-format opcode:0100011
//     wire S_type = (opcode == 7'b0100011);
//         wire i_sb = S_type & (func3 == 3'b000);
//         wire i_sh = S_type & (func3 == 3'b001);
//         wire i_sw = S_type & (func3 == 3'b010);
        
//     //I-format opcode: 0010011 | 0000011
//     wire I_type_l = (opcode == 7'b0000011);
//         wire i_lb = I_type_l & (func3 == 3'b000);
//         wire i_lh = I_type_l & (func3 == 3'b001);
//         wire i_lw = I_type_l & (func3 == 3'b010);
//         wire i_lbu = I_type_l & (func3 == 3'b100);
//         wire i_lhu = I_type_l & (func3 == 3'b101);
    
//     wire I_type_r = (opcode == 7'b0010011);
//         wire i_addi = I_type_r & (func3 == 3'b000);
//         wire i_slti = I_type_r & (func3 == 3'b010);
//         wire i_sltiu = I_type_r & (func3 == 3'b011);
//         wire i_xori = I_type_r & (func3 == 3'b100);
//         wire i_ori = I_type_r & (func3 == 3'b110);
//         wire i_andi = I_type_r & (func3 == 3'b111);
//         wire i_slli = I_type_r & (func3 == 3'b001);
//         wire i_srli = I_type_r & (func3 == 3'b101) & (func7 == 7'b0000000);
//         wire i_srai = I_type_r & (func3 == 3'b101) & (func7 == 7'b0100000);

//     // B-format opcode: 1100011    
//     wire B_type = (opcode == 7'b1100011);
//         wire i_beq = B_type & (func3 == 3'b000);
//         wire i_bne = B_type & (func3 == 3'b001);
//         wire i_blt = B_type & (func3 == 3'b100);
//         wire i_bge = B_type & (func3 == 3'b101);
//         wire i_bltu = B_type & (func3 == 3'b110);
//         wire i_bgeu = B_type & (func3 == 3'b111);
        
//     wire J_type = (opcode == 7'b1101111);
//         wire i_jal = J_type;
        
//     wire i_lui = (opcode == 7'b0110111);
//     wire i_auipc = (opcode == 7'b0010111);
//     wire i_jalr = (opcode == 7'b1100111);
//     wire i_shift = (i_sll | i_srl | i_sra | i_slli | i_srli | i_srai); 
//     assign shamt = (i_slli | i_srli | i_srai) ?  imm_shamt : RFr_Data2[4:0];
//     assign is_pc_plus_4_wb = J_type | i_jalr | i_auipc;
    
//     // generate ext_op
//     assign Ext_op = 
//         (I_type_l | I_type_r | i_jalr) ? `I_IMM_EXT :
//         (S_type) ? `S_IMM_EXT :
//         (B_type) ? `B_IMM_EXT :
//         (i_lui | i_auipc) ? `U_IMM_EXT :
//         (J_type) ? `J_IMM_EXT :
//         5'b0;
    
//     assign Aluop =
//         (i_sltu | i_sltiu | i_bltu | i_bgeu) ? 3'b011 :
//         (i_slt | i_slti | i_blt | i_bge) ? 3'b111 :
//         (i_xor | i_xori) ? 3'b100 :
//         (i_or | i_ori) ? 3'b001 :
//         (i_and | i_andi) ? 3'b000 :
//         (i_sub | i_beq | i_bne)  ? 3'b110 :
//         // Default: ADD for ADD, ADDI, Loads, Stores, Jumps, LUI, AUIPC, and Shifts
//         3'b010;

//     assign shift_op = 
//         (i_sll | i_slli) ? 2'b00 :
//         (i_srl | i_srli) ? 2'b10 :
//         (i_sra | i_srai) ? 2'b11 : 
//             2'b01;
//     // cu's control sig as follows 
//     assign memwrite = S_type;
//     assign memread  = I_type_l;
//     assign regwrite = R_type | I_type_l | I_type_r | J_type | i_lui | i_jalr | i_auipc;
//     assign regdst   = 1'b1; // always choose IR[11:7] as rd

//     assign AluA_src = (i_lui) ? 2'b01 : (i_auipc | i_jal) ? 2'b10 : 2'b00;
//     assign AluB_src = I_type_l | I_type_r | S_type | i_jal | i_jalr | i_auipc | i_lui ;
//     assign write_mem_data_mux = i_sw ? 2'b00 : i_sh ? 2'b01 : 2'b10;  
    
//     assign sltf = Alu_res_wire[0];
//     assign sltuf = Alu_res_wire[0];
    
//     assign Address = Alu_Result_Reg_EXMEM; 

//     wire [1:0] addr_offset_EX = Alu_Result_Reg_EXMEM[1:0];
//     wire [4:0] byte_shift_EX = addr_offset_EX * 8;

//     wire [31:0] sb_data_shifted = {24'b0, RFr_Data2_Reg_EXMEM[7:0]} << byte_shift_EX;
//     wire [31:0] sh_data_shifted = {16'b0, RFr_Data2_Reg_EXMEM[15:0]} << (addr_offset_EX[1] ? 16 : 0);
//     wire [31:0] sw_data = RFr_Data2_Reg_EXMEM;

//     assign Write_Mem_Data = (Write_Data_Mem_Mux_EXMEM == 2'b00) ? sw_data :
//                             (Write_Data_Mem_Mux_EXMEM == 2'b01) ? sh_data_shifted :
//                             sb_data_shifted;
    
//     assign Write_strb = (Func3_Reg_EXMEM == 3'b010) ? 4'b1111 : // SW
//                         (Func3_Reg_EXMEM == 3'b001) ? // SH
//                             (Alu_Result_Reg_EXMEM[1] ? 4'b1100 : 4'b0011) :
//                         (Func3_Reg_EXMEM == 3'b000) ? // SB
//                             (4'b0001 << Alu_Result_Reg_EXMEM[1:0]) :
//                         4'b0000;
    
//     assign Write_data = Write_Mem_Data;  
//     assign MemWrite = MemWrite_Reg_EXMEM & (~MemWrite_Ack); // 只发一次
//     assign MemRead  = MemRead_Reg_EXMEM & (~MemRead_Ack);   // 只发一次  // fix memread
//     assign Read_data_Ready = MemRead_Reg_EXMEM;
    
//     always @(posedge clk) begin
//         if(rst) begin
//             MemWrite_Ack <= 1'b0;
//             MemRead_Ack  <= 1'b0;
//         end else begin
//             if(Mem_Req_Ready & MemWrite_Reg_EXMEM)
//                 MemWrite_Ack <= 1'b1;  // memory 已接受写
//             else if(!MemWrite_Reg_EXMEM)
//                 MemWrite_Ack <= 1'b0;  // 新指令到来，重置

//             if(Mem_Req_Ready & MemWrite_Reg_EXMEM)
//                 MemRead_Ack <= 1'b1;   // memory 已接受读
//             else if(!MemWrite_Reg_EXMEM)
//                 MemRead_Ack <= 1'b0;
//         end
//     end
//     assign Load_Use_Hazard = 
//         MemRead_Reg_IDEX & (Rd_Reg_IDEX != 5'b0) &
//         ((Rd_Reg_IDEX == rs1) || // IW/ID 阶段 Rs1 (beq) 是否依赖 ID/EX 的 Rd (lw)
//         (Rd_Reg_IDEX == rs2)); // IW/ID 阶段 Rs2 (beq) 是否依赖 ID/EX 的 Rd (lw)

//     wire IWID_Write_ok;
//     wire [4:0] shift_amount_exec = Is_IShift_Reg_IDEX ? Imm_Shamt_Reg_IDEX : Alu_B_Forwarded[4:0];
//     // =========================================================================
//     // FIXED: Memory Stall Logic
//     // 1. Write Stall: 仅需等待地址握手成功 (Mem_Req_Ready)
//     // 2. Read Stall:  必须等待数据有效 (Read_data_Valid)，涵盖了握手和延迟的所有时间
//     // =========================================================================
//     wire Mem_Stall = (MemWrite && !Mem_Req_Ready) ||          // 写请求阻塞
//                      (MemRead_Reg_EXMEM && !Read_data_Valid); // 读请求阻塞 (直到数据返回)

//     // MODIFIED: Stall_Pipeline includes Mem_Stall
//     assign Stall_Pipeline = Load_Use_Hazard || Mem_Stall;
//     //assign Inject_NOP_IDEX = ~IWID_Write_ok;

//     // IF/IW
//     // ======================
//     // IF阶段 FSM 控制逻辑
//     // ======================
//     localparam IF_IDLE       = 2'b00;
//     localparam IF_WAIT_READY = 2'b01;
//     localparam IF_WAIT_DATA  = 2'b10;

//     reg [1:0]   if_state;
//     reg         wait_old_ready_after_flush;
//     // === 组合输出 ===
//     assign PC             = PC_Reg_IFIW;
//     assign Inst_Req_Valid = (if_state == IF_WAIT_READY)
//                             && !Flush_Pipeline
//                             && !wait_old_ready_after_flush;
//     assign Inst_Ready = (if_state == IF_WAIT_DATA)
//                         && !Stall_Pipeline;

//     assign Inst_Transfer_Success = Inst_Valid && Inst_Ready
//                                 && !Flush_Pipeline
//                                 && !wait_old_ready_after_flush;

//     // === 主状态机 ===
//     always @(posedge clk) begin
//         if (rst) begin
//             if_state           <= IF_IDLE;
//             PC_Reg_IFIW        <= 32'h00000000;
//             PC_Plus_4_Reg_IFIW <= 32'h00000004;
//         end 
//         else if (Flush_Pipeline) begin
//             if_state           <= IF_IDLE;  // flush后立即重置
//             PC_Reg_IFIW        <= Jump_Target;
//             PC_Plus_4_Reg_IFIW <= Jump_Target + 4;
//         end
//         // MODIFIED: Removed "else if (!Stall_Pipeline)" wrapper.
//         // The FSM transitions for handshake should happen regardless of pipeline stall.
//         // The stall is handled by Inst_Ready (backpressure) and PC update logic inside IF_WAIT_DATA.
//         else begin
//             case (if_state)
//                 IF_IDLE: begin
//                     // Optional: We can choose to hold in IDLE if stalled to avoid prefetching, 
//                     // but letting it run is better for performance (hiding latency).
//                     if (!wait_old_ready_after_flush)
//                         if_state <= IF_WAIT_READY;
//                 end

//                 IF_WAIT_READY: begin
//                     // Critical Fix: Always transition if Ready comes, even if stalled.
//                     if (Inst_Req_Ready)
//                         if_state <= IF_WAIT_DATA;
//                 end

//                 IF_WAIT_DATA: begin
//                     // Stall Logic is handled here implicitly:
//                     // Inst_Transfer_Success depends on Inst_Ready.
//                     // Inst_Ready depends on !Stall_Pipeline.
//                     // So if Stalled, Inst_Transfer_Success is 0, and we stay in IF_WAIT_DATA (Backpressure).
//                     if (Inst_Transfer_Success) begin
//                         if_state <= IF_IDLE;
//                         PC_Reg_IFIW        <= PC_Next;
//                         PC_Plus_4_Reg_IFIW <= PC_Plus_4_Reg_IFIW + 4;
//                     end
//                 end
//                 default: ;
//             endcase
//         end
//     end

//     // === flush后等待旧Ready的控制 ===
//     always @(posedge clk) begin
//         if (rst)
//             wait_old_ready_after_flush <= 1'b0;
//         else if (Flush_Pipeline)
//             wait_old_ready_after_flush <= 1'b1;
//         else if (Inst_Req_Ready && wait_old_ready_after_flush)
//             wait_old_ready_after_flush <= 1'b0;
//     end
//     // -------------------------------------------------------------
//     // 外部信号修正
//     // -------------------------------------------------------------

//     // PC 启用信号 (如果需要)：PC 只有在成功收到指令后才推进。
//     // 在 FSM 逻辑中，PC 推进已内嵌在 IF_WAIT_DATA 状态的成功退出中，
//     // 外部 PC_en 信号可以不再需要，或定义为：
//     // assign PC_en = Inst_Transfer_Success; 
//     // 但更推荐直接在 FSM 内部更新 PC。

//     // IWID 寄存器写入使能 (当且仅当 IF 阶段成功传输，且非 Stall/Flush)
//     wire IF_Transfer_Success_Pulse = (if_state == IF_WAIT_DATA) && Inst_Transfer_Success;
//     assign IWID_Write_ok = (~Stall_Pipeline) & IF_Transfer_Success_Pulse;

//     // IW/ID   
//     always @(posedge clk) begin
//         Inject_NOP_IDEX <= ~IWID_Write_ok;
//         if(rst) begin
//             IR_Reg_IWID <= {`DATA_WIDTH{1'b0}};
//             PC_Reg_IWID <= {`ADDR_WIDTH{1'b0}};
//             PC_Plus_4_Reg_IWID <= {`ADDR_WIDTH{1'b0}};
//         end
//         else if(Flush_Pipeline) begin 
//         IR_Reg_IWID <= 32'h00000013; 
//         PC_Reg_IWID <= {`ADDR_WIDTH{1'b0}};
//         PC_Plus_4_Reg_IWID <= {`ADDR_WIDTH{1'b0}};
//     end
//         else if(Stall_Pipeline) begin
//             IR_Reg_IWID <= IR_Reg_IWID; 
//             PC_Reg_IWID <= PC_Reg_IWID;
//             PC_Plus_4_Reg_IWID <= PC_Plus_4_Reg_IWID;
//         end
//         else if(IWID_Write_ok) begin
//             IR_Reg_IWID <= Instruction;
//             //PC_Next <= PC_Reg_IFIW + 4;
//             PC_Reg_IWID <= PC_Reg_IFIW;
//             PC_Plus_4_Reg_IWID <= PC_Plus_4_Reg_IFIW;
//         end
//     end
//     //assign IWID_Write_en = Inst_Req_Valid;
//     //assign PC_en = Inst_Req_Valid;

//     // ID/EX 
//     wire Branch_condition_EX =  (Opcode_Reg_IDEX == 7'b1100011) && // B-type
//                                 ((Func3_Reg_IDEX == 3'b000) && zero) | //BEG
//                                 ((Func3_Reg_IDEX == 3'b001) && ~zero) | //BNE
//                                 ((Func3_Reg_IDEX == 3'b100) && sltf) | //BLT 
//                                 ((Func3_Reg_IDEX == 3'b101) && ~sltf) | // BGE
//                                 ((Func3_Reg_IDEX == 3'b110) && sltuf) | // BLTU
//                                 ((Func3_Reg_IDEX == 3'b111) && ~sltuf); // BGEU

//     assign Jump_or_Branch_Taken_EX =  (Opcode_Reg_IDEX == 7'b1101111) | // jal
//                                     (Opcode_Reg_IDEX == 7'b1100111) | // jalr
//                                     Branch_condition_EX;

//     assign Jump_Target =   (Opcode_Reg_IDEX == 7'b1100111) ? Alu_res_wire : Branch_Target_EX;
        
//     assign PC_Next = Flush_Pipeline ? Jump_Target : Inst_Transfer_Success  ? (PC_Reg_IFIW + 4) : PC_Reg_IFIW;  //PC + IMM | 
   
//     wire UseRs1_ID = ~(AluA_src == 2'b01 || AluA_src == 2'b10); // 根据你 ALuA_src 定义调整

//     wire UseRs2_ID = (~AluB_src) | B_type; // B-type、S-type 或 ALU B 来自 RF

//     always @(posedge clk) begin
//         if (rst)
//             flush_pending <= 1'b0;
//         else if (Flush_Pipeline)
//             flush_pending <= 1'b1;          // 记录flush状态
//         else if (if_state == IF_WAIT_READY && Inst_Req_Valid && Inst_Req_Ready && ~Flush_Pipeline)
//             flush_pending <= 1'b0;         // 新请求被接受后，旧响应不再 relevant
//     end
    
//     // FIX: 在 always 块外部进行 WB 旁路数据计算
//     // 计算 WB 旁路数据，如果 WB 阶段的指令写寄存器，并且写的寄存器是当前 ID 阶段指令要读的寄存器 rs1 或 rs2，则进行旁路
//     assign RF_R1_Fwd_ID = (RegWrite_Reg_WB && (Rd_Reg_WB == rs1) && (rs1 != 5'b0)) ? Wb_Data_Reg_WB : RFr_Data1;
//     assign RF_R2_Fwd_ID = (RegWrite_Reg_WB && (Rd_Reg_WB == rs2) && (rs2 != 5'b0)) ? Wb_Data_Reg_WB : RFr_Data2;


//     always @(posedge clk) begin
//         if(rst) begin
//             Aluin_A_Reg_IDEX <= {`DATA_WIDTH{1'b0}};
//             Aluin_B_Reg_IDEX <= {`DATA_WIDTH{1'b0}};
//             PC_Reg_IDEX <= {`ADDR_WIDTH{1'b0}};
//             PC_Plus_4_Reg_IDEX <= {`ADDR_WIDTH{1'b0}};

//             MemWrite_Reg_IDEX <= 1'b0; MemRead_Reg_IDEX <= 1'b0; RegDst_Reg_IDEX <= 1'b0;
//             RegWrite_Reg_IDEX <= 1'b0;

//             Aluop_Reg_IDEX <= 3'b000;
//             RFr_Data2_Reg_IDEX <= {`DATA_WIDTH{1'b0}};
//             Write_Data_Mem_Mux_IDEX <= 2'b00;
//             Rd_Reg_IDEX <= 5'b0;
//             Opcode_Reg_IDEX <= 7'b0;
//             Func3_Reg_IDEX <= 3'b0;
//             I_shift_wb_IDEX <= 1'b0;

//             Rs1_Reg_IDEX <= 5'b0;
//             Rs2_Reg_IDEX <= 5'b0;
//             Imm_Shamt_Reg_IDEX <= 5'b0;
//             Is_IShift_Reg_IDEX <= 1'b0;
//             Shift_Op_Reg_IDEX <= 2'b0;
//             Is_PC_Plus_4_WB_Reg_IDEX <= 1'b0;
//             UseRs1_Reg_IDEX <= 1'b0;
//             UseRs2_Reg_IDEX <= 1'b0;

//         end
//         else if(Flush_Pipeline | Inject_NOP_IDEX) begin // 优先处理 Flush (清除错误路径)
//             MemWrite_Reg_IDEX <= 1'b0; MemRead_Reg_IDEX <= 1'b0; RegDst_Reg_IDEX <= 1'b0;
//             RegWrite_Reg_IDEX <= 1'b0;

//             Aluop_Reg_IDEX <= 3'b000;
//             Rd_Reg_IDEX <= 5'b0; 
//             Opcode_Reg_IDEX <= 7'b0;
//             Func3_Reg_IDEX <= 3'b0;
//             I_shift_wb_IDEX <= 1'b0;
            
//             // 保留 Branch Target 仅在 Flush 时用于下一级逻辑（如果需要），否则清零更安全
//             //Branch_Target_IDEX <= {`ADDR_WIDTH{1'b0}}; 

//             Aluin_A_Reg_IDEX <= {`DATA_WIDTH{1'b0}};
//             Aluin_B_Reg_IDEX <= {`DATA_WIDTH{1'b0}};
//             PC_Reg_IDEX <= {`ADDR_WIDTH{1'b0}};
//             PC_Plus_4_Reg_IDEX <= {`ADDR_WIDTH{1'b0}};
//             RFr_Data2_Reg_IDEX <= {`DATA_WIDTH{1'b0}};
//             Write_Data_Mem_Mux_IDEX <= 2'b00;

//             Rs1_Reg_IDEX <= 5'b0;
//             Rs2_Reg_IDEX <= 5'b0;
//             Imm_Shamt_Reg_IDEX <= 5'b0;
//             Is_IShift_Reg_IDEX <= 1'b0;
//             Shift_Op_Reg_IDEX <= 2'b0;
//             Is_PC_Plus_4_WB_Reg_IDEX <= 1'b0;
//             UseRs1_Reg_IDEX <= 1'b0;
//             UseRs2_Reg_IDEX <= 1'b0;
//             Branch_Imm_Reg_IDEX <= {`DATA_WIDTH{1'b0}};
//     end
//         else if(Mem_Stall) begin
//              // Mem Stall 发生时，保持 ID/EX 寄存器内容（相当于 Stall）
//              // 不做任何赋值操作，寄存器值保持不变
//         end
//         else if(Load_Use_Hazard) begin // 其次处理 Stall (插入 NOP 气泡)
//             MemWrite_Reg_IDEX <= 1'b0; MemRead_Reg_IDEX <= 1'b0; RegDst_Reg_IDEX <= 1'b0;
//             RegWrite_Reg_IDEX <= 1'b0;

//             Aluop_Reg_IDEX <= 3'b000;
//             Rd_Reg_IDEX <= 5'b0; 
//             Opcode_Reg_IDEX <= 7'b0;
//             Func3_Reg_IDEX <= 3'b0;
//             I_shift_wb_IDEX <= 1'b0;
            
//             // 保留 Branch Target 仅在 Flush 时用于下一级逻辑，否则清零更安全
//             //Branch_Target_IDEX <= {`ADDR_WIDTH{1'b0}}; 

//             Aluin_A_Reg_IDEX <= {`DATA_WIDTH{1'b0}};
//             Aluin_B_Reg_IDEX <= {`DATA_WIDTH{1'b0}};
//             PC_Reg_IDEX <= PC_Reg_IDEX;
//             PC_Plus_4_Reg_IDEX <= PC_Plus_4_Reg_IDEX;
//             RFr_Data2_Reg_IDEX <= {`DATA_WIDTH{1'b0}};
//             Write_Data_Mem_Mux_IDEX <= 2'b00;

//             Rs1_Reg_IDEX <= 5'b0;
//             Rs2_Reg_IDEX <= 5'b0;
//             Imm_Shamt_Reg_IDEX <= 5'b0;
//             Is_IShift_Reg_IDEX <= 1'b0;
//             Shift_Op_Reg_IDEX <= 2'b0;
//             Is_PC_Plus_4_WB_Reg_IDEX <= 1'b0;
//             UseRs1_Reg_IDEX <= 1'b0;
//             UseRs2_Reg_IDEX <= 1'b0;
//             Branch_Imm_Reg_IDEX <= {`DATA_WIDTH{1'b0}};
//     end
//         else begin
//             // =================================================================
//             // FIX 1: ID Stage Bypassing (WB -> ID)
//             // 使用在 always 块外部计算好的旁路数据
//             // =================================================================
//             Aluin_A_Reg_IDEX <=  (AluA_src == 2'b01) ? 32'b0 : 
//                             (AluA_src == 2'b10) ? PC_Reg_IWID :
//                             RF_R1_Fwd_ID; // 使用旁路后的数据

//             Aluin_B_Reg_IDEX <=  (AluB_src) ? Imm_out_Wire :
//                             RF_R2_Fwd_ID; // 使用旁路后的数据

//             PC_Plus_4_Reg_IDEX <= PC_Plus_4_Reg_IWID;
//             PC_Reg_IDEX <= PC_Reg_IWID;

//             MemWrite_Reg_IDEX <= memwrite;
//             MemRead_Reg_IDEX <= memread;
//             RegDst_Reg_IDEX <= regdst;
//             RegWrite_Reg_IDEX <= regwrite;

//             Aluop_Reg_IDEX <= Aluop;

//             RFr_Data2_Reg_IDEX <= RF_R2_Fwd_ID; // 使用旁路后的数据 (这是 sw 的 store data)
//             Write_Data_Mem_Mux_IDEX <= write_mem_data_mux;
//             Rd_Reg_IDEX <= rd;
//             Opcode_Reg_IDEX <= opcode;
//             Func3_Reg_IDEX <= func3;
//             I_shift_wb_IDEX <= i_shift;

//             Rs1_Reg_IDEX <= rs1;
//             Rs2_Reg_IDEX <= rs2;
//             Imm_Shamt_Reg_IDEX <= imm_shamt;
//             Is_IShift_Reg_IDEX <= i_slli | i_srli | i_srai;
//             Shift_Op_Reg_IDEX <= shift_op;
//             Branch_Imm_Reg_IDEX <= Imm_out_Wire;
//             //Branch_Target_IDEX <= PC_Reg_IWID + Branch_Imm_Reg_IDEX; 
//             Is_PC_Plus_4_WB_Reg_IDEX <= is_pc_plus_4_wb;

//             UseRs1_Reg_IDEX <= UseRs1_ID;
//             UseRs2_Reg_IDEX <= UseRs2_ID;
//         end
//     end

//     assign Branch_Target_EX = PC_Reg_IDEX + Branch_Imm_Reg_IDEX;
//     assign Flush_Pipeline = Jump_or_Branch_Taken_EX;
//     // EX STAGE forwarding logic 
//     wire[1:0] ForwardA, ForwardB, ForwardS; // 00：None, 01: EX/MEM, 10: MEM/RDW

//     wire Ex_Mem_RegWrite_En = RegWrite_Reg_EXMEM & (Rd_Reg_EXMEM != 5'b0);
//     // ====================================================================
//     // FIX STEP 1: Move Load Data Alignment Logic HERE (Before Forwarding)
//     // Use _EXMEM signals because Read_data corresponds to the instruction currently in MEM.
//     // ====================================================================
//     wire[`DATA_WIDTH - 1:0] Read_Data_align_Fwd; // Renamed for clarity
//     wire[1:0]               addr_offset_Mem_Fwd = Alu_Result_Reg_EXMEM[1:0];
//     wire[4:0]               byte_shift_Mem_Fwd = addr_offset_Mem_Fwd * 8;
//     wire[31:0]              aligned_word_Fwd = Read_data >> byte_shift_Mem_Fwd;
    
//     // --- RESTORED DEFINITIONS HERE ---
//     wire Mem_Rdw_RegWrite_En = RegWrite_Reg_MEMRDW & (Rd_Reg_MEMRDW != 5'b0);
//     wire Rdw_Wb_RegWrite_En = RegWrite_Reg_WB & (Rd_Reg_WB != 5'b0);
//     // ---------------------------------

//     // Corrected: Use Func3_Reg_EXMEM and MemRead_Reg_EXMEM
//     assign Read_Data_align_Fwd = Read_data_Valid ? (
//         (MemRead_Reg_EXMEM & (Func3_Reg_EXMEM == 3'b010)) ? aligned_word_Fwd : 
//         (MemRead_Reg_EXMEM & (Func3_Reg_EXMEM == 3'b000)) ? {{24{aligned_word_Fwd[7]}}, aligned_word_Fwd[7:0]} :
//         (MemRead_Reg_EXMEM & (Func3_Reg_EXMEM == 3'b100)) ? {24'b0, aligned_word_Fwd[7:0]} :
//         (MemRead_Reg_EXMEM & (Func3_Reg_EXMEM == 3'b001)) ? {{16{aligned_word_Fwd[15]}}, aligned_word_Fwd[15:0]} :
//         (MemRead_Reg_EXMEM & (Func3_Reg_EXMEM == 3'b101)) ? {16'b0, aligned_word_Fwd[15:0]} :
//         32'h0 
//     ) : 32'h0;

//     //Forwaring source data ----EX/MEM stage result
//     // FIX STEP 2: If instruction in MEM is a Load, forward the Aligned Read Data
//     wire[`DATA_WIDTH - 1:0] EX_MEM_Result_Fwd = 
//                                 (MemRead_Reg_EXMEM) ? Read_Data_align_Fwd : // Forward Load Data
//                                 (I_shift_wb_EXMEM)  ? Shift_Out_Reg_EXMEM : 
//                                                       Alu_Result_Reg_EXMEM;
    
//     //Forwaring source data ----MEM/RDW stage result
//     wire[`DATA_WIDTH - 1:0] Mem_Rdw_Result = Wb_Data_Mux_MEMRDW;
//     //wire UseRs2_IDEX = ~(AluB_src) || S_type || B_type; 
//     //wire UseRs2_IDEX = ~(AluB_src) || B_type; 

//     /*
//     Forward encoding:
//     00 -> no forward (use register)
//     01 -> forward from EX/MEM
//     10 -> forward from MEM/RDW
//     11 -> forward from WB (Wb stage)
//     */
//     assign ForwardA = 
//         (Ex_Mem_RegWrite_En && (Rd_Reg_EXMEM == Rs1_Reg_IDEX) && UseRs1_Reg_IDEX) ? 2'b01 :
//         (Mem_Rdw_RegWrite_En && (Rd_Reg_MEMRDW == Rs1_Reg_IDEX) && UseRs1_Reg_IDEX) ? 2'b10 :
//         (Rdw_Wb_RegWrite_En && (Rd_Reg_WB == Rs1_Reg_IDEX) && UseRs1_Reg_IDEX) ? 2'b11 : 
//         2'b00;

//     assign ForwardB = 
//         (Ex_Mem_RegWrite_En && (Rd_Reg_EXMEM == Rs2_Reg_IDEX) && UseRs2_Reg_IDEX) ? 2'b01 :
//         (Mem_Rdw_RegWrite_En && (Rd_Reg_MEMRDW == Rs2_Reg_IDEX) && UseRs2_Reg_IDEX) ? 2'b10 :
//         (Rdw_Wb_RegWrite_En && (Rd_Reg_WB == Rs2_Reg_IDEX) && UseRs2_Reg_IDEX) ? 2'b11 : 
//         2'b00;

//     wire S_type_EX = (Opcode_Reg_IDEX == 7'b0100011);
//     wire Rs2_Is_Store_Data = S_type_EX;     // 单独分理出对于store的旁路，因为store在alu阶段并不使用rs2，只在写内存阶段使用rs2，因此ForwardB在UseRs2RegIDEX排除Stype，这里要补上

//     // =========================================================================
//     // FIX 2: Update ForwardS to include WB stage forwarding (2'b11)
//     // 确保如果 store data 的来源指令处于 WB 阶段，也能正确旁路
//     // =========================================================================
//     assign ForwardS = (Ex_Mem_RegWrite_En && (Rd_Reg_EXMEM == Rs2_Reg_IDEX) && Rs2_Is_Store_Data) ? 2'b01 :
//                   (Mem_Rdw_RegWrite_En && (Rd_Reg_MEMRDW == Rs2_Reg_IDEX) && Rs2_Is_Store_Data) ? 2'b10 :
//                   (Rdw_Wb_RegWrite_En && (Rd_Reg_WB == Rs2_Reg_IDEX) && Rs2_Is_Store_Data) ? 2'b11 : // Added
//                   2'b00;

//     wire[`DATA_WIDTH - 1:0] Alu_A_Forwarded =   (ForwardA == 2'b01) ? EX_MEM_Result_Fwd :
//                                                 (ForwardA == 2'b10) ? Wb_Data_Mux_MEMRDW :
//                                                 (ForwardA == 2'b11) ? Wb_Data_Reg_WB :
//                                                 Aluin_A_Reg_IDEX;

//     wire[`DATA_WIDTH - 1:0] Alu_B_Forwarded =   (ForwardB == 2'b01) ? EX_MEM_Result_Fwd :
//                                                 (ForwardB == 2'b10) ? Wb_Data_Mux_MEMRDW :
//                                                 (ForwardB == 2'b11) ? Wb_Data_Reg_WB :
//                                                 Aluin_B_Reg_IDEX;

//     wire[`DATA_WIDTH - 1:0] Store_Data_Forwarded =  (ForwardS == 2'b01) ? EX_MEM_Result_Fwd :
//                                                     (ForwardS == 2'b10) ? Wb_Data_Mux_MEMRDW :
//                                                     (ForwardS == 2'b11) ? Wb_Data_Reg_WB : // Added
//                                                     RFr_Data2_Reg_IDEX;
//     // EX/MEM

//     always @(posedge clk) begin
//         if (rst) begin
//             Jump_Target_Reg <= 32'b0;
//         end else if (Jump_or_Branch_Taken_EX) begin
//             // Use the computed branch target (or ALU result for jalr)
//             Jump_Target_Reg <= (Opcode_Reg_IDEX == 7'b1100111) ? Alu_res_wire : Branch_Target_EX;
//         end
//     end

//     always @(posedge clk) begin 
//         if(rst) begin
//                 Alu_Result_Reg_EXMEM <= 32'h00000000;
//                 MemWrite_Reg_EXMEM <= 1'b0; MemRead_Reg_EXMEM <= 1'b0; RegWrite_Reg_EXMEM <= 1'b0;
//                 RFr_Data2_Reg_EXMEM <= 32'h00000000;
//                 Write_Data_Mem_Mux_EXMEM <= 2'b00;
//                 Rd_Reg_EXMEM <= 5'b0;
//                 PC_Plus_4_Reg_EXMEM <= 32'h00000000;
//                 Func3_Reg_EXMEM <= 3'b0;
//                 Shift_Out_Reg_EXMEM <= 32'h00000000;
//                 I_shift_wb_EXMEM <= 1'b0;
//                 PC_Reg_EXMEM <= 32'b0;
//                 Is_PC_Plus_4_WB_Reg_EXMEM <= 1'b0;
//         end
//         else if (Mem_Stall) begin
//              // Memory Stall: 保持 EX/MEM 寄存器值，等待内存完成请求
//         end
//         else begin
//             Alu_Result_Reg_EXMEM <= Alu_res_wire;
//             MemWrite_Reg_EXMEM <= MemWrite_Reg_IDEX;
//             MemRead_Reg_EXMEM <= MemRead_Reg_IDEX;
//             RegWrite_Reg_EXMEM <= RegWrite_Reg_IDEX;
//             RFr_Data2_Reg_EXMEM <= Store_Data_Forwarded;
//             Write_Data_Mem_Mux_EXMEM <= Write_Data_Mem_Mux_IDEX;
//             Rd_Reg_EXMEM <= Rd_Reg_IDEX;
//             PC_Plus_4_Reg_EXMEM <= PC_Plus_4_Reg_IDEX;
//             Func3_Reg_EXMEM <= Func3_Reg_IDEX;
//             Shift_Out_Reg_EXMEM <= shifter_out_wire;
//             I_shift_wb_EXMEM <= I_shift_wb_IDEX;
//             Is_PC_Plus_4_WB_Reg_EXMEM <= Is_PC_Plus_4_WB_Reg_IDEX;
//             PC_Reg_EXMEM <= PC_Reg_IDEX;
//         end
//     end

//     // MEM/RDW
//     // FIX STEP 3: Add a register to latch the aligned read data for WB stage
//     reg[`DATA_WIDTH - 1:0]  Mem_Data_Reg_MEMRDW; 

//     always @(posedge clk) begin 
//         if(rst) begin
//             Alu_Result_Reg_MEMRDW <= 32'h00000000;
//             RegWrite_Reg_MEMRDW <= 1'b0;
//             Rd_Reg_MEMRDW <= 5'b0;
//             PC_Plus_4_Reg_MEMRDW <= 32'h00000000;
//             Shift_Out_Reg_MEMRDW <= 32'h00000000;
//             I_shift_wb_MEMRDW <= 1'b0;
//             Is_PC_Plus_4_WB_Reg_MEMRDW <= 1'b0;
//             MemRead_Reg_MEMRDW <= 1'b0;
//             Func3_Reg_MEMRDW <= 3'b000;
//             PC_Reg_MEMRDW <= 32'h0;
//             Mem_Data_Reg_MEMRDW <= 32'h0; // Reset new register
//          end
//         else if (Mem_Stall) begin
//             // Memory Stall: 向 WB 阶段插入气泡，防止当前未完成的 EX/MEM 指令错误推进到 WB
//             RegWrite_Reg_MEMRDW <= 1'b0;
//             MemRead_Reg_MEMRDW <= 1'b0;
//             Rd_Reg_MEMRDW <= 5'b0;
//             Alu_Result_Reg_MEMRDW <= 32'h0;
//             PC_Plus_4_Reg_MEMRDW <= 32'h0;
//             Shift_Out_Reg_MEMRDW <= 32'h0;
//             I_shift_wb_MEMRDW <= 1'b0;
//             Is_PC_Plus_4_WB_Reg_MEMRDW <= 1'b0;
//             Func3_Reg_MEMRDW <= 3'b0;
//             PC_Reg_MEMRDW <= 32'h0;
//             Mem_Data_Reg_MEMRDW <= 32'h0; 
//         end
//         else begin
//             // Data movement
//             Alu_Result_Reg_MEMRDW <= Alu_Result_Reg_EXMEM;
//             PC_Plus_4_Reg_MEMRDW <= PC_Plus_4_Reg_EXMEM;
//             Shift_Out_Reg_MEMRDW <= Shift_Out_Reg_EXMEM;
//             // Latch the aligned Load Data when moving from MEM to WB pipeline stage
//             Mem_Data_Reg_MEMRDW  <= Read_Data_align_Fwd; 
            
//             // Control movement
//             RegWrite_Reg_MEMRDW <= RegWrite_Reg_EXMEM;
//             Rd_Reg_MEMRDW <= Rd_Reg_EXMEM;
//             I_shift_wb_MEMRDW <= I_shift_wb_EXMEM;
//             Is_PC_Plus_4_WB_Reg_MEMRDW <= Is_PC_Plus_4_WB_Reg_EXMEM;
//             MemRead_Reg_MEMRDW <= MemRead_Reg_EXMEM;
//             Func3_Reg_MEMRDW <= Func3_Reg_EXMEM;
//             PC_Reg_MEMRDW <= PC_Reg_EXMEM;
//         end
//     end

    
//     // RDW/WB

//     // FIX STEP 4: Use the latched Mem_Data_Reg_MEMRDW instead of recalculating it
//     assign Wb_Data_Mux_MEMRDW =     (MemRead_Reg_MEMRDW) ? Mem_Data_Reg_MEMRDW :
//                                     (Is_PC_Plus_4_WB_Reg_MEMRDW) ? PC_Plus_4_Reg_MEMRDW :
//                                     (I_shift_wb_MEMRDW) ? Shift_Out_Reg_MEMRDW :
//                                     Alu_Result_Reg_MEMRDW;
//     always @(posedge clk) begin 
//         if(rst) begin
//             Wb_Data_Reg_WB <= 32'h00000000;
//             RegWrite_Reg_WB <= 1'b0;
//             Rd_Reg_WB <= 5'b0;
//             //retired_inst_count <= 32'h0;
//             MemRead_Reg_WB <= 1'b0;
//             PC_Reg_WB <= 32'b0;
//         end
//         else begin
//             Wb_Data_Reg_WB <= Wb_Data_Mux_MEMRDW;
//             RegWrite_Reg_WB <= RegWrite_Reg_MEMRDW;
//             Rd_Reg_WB <= Rd_Reg_MEMRDW;
//             MemRead_Reg_WB <= MemRead_Reg_MEMRDW;
//             PC_Reg_WB <= PC_Reg_MEMRDW;
//             // Increment retired instruction counter
//             // if (RegWrite_Reg_MEMRDW | (MemWrite_Reg_EXMEM)) begin
//             //     retired_inst_count <= retired_inst_count + 1;
//             // end
//         end
//     end

//     Imm_ext U_IMM_EXT(
//         .Instruction(IR_Reg_IWID),
//         .ExtOp(Ext_op),

//         .Imm_out(Imm_out_Wire)
//     );

//     Alu U_ALU(
//         .A(Alu_A_Forwarded),
//         .B(Alu_B_Forwarded),
//         .ALUop(Aluop_Reg_IDEX),

//         .Overflow(overflow),
//         .CarryOut(carryout),
//         .Zero(zero),
//         .Result(Alu_res_wire)
//     );

//     RF U_RF(
//         .clk(clk),
//         .rst(rst),
//         .waddr(Rd_Reg_WB),
//         .raddr1(rs1),
//         .raddr2(rs2),
//         .wen(RegWrite_Reg_WB),
//         .wdata(Wb_Data_Reg_WB),

//         .rdata1(RFr_Data1),
//         .rdata2(RFr_Data2)
//     );

//     Shifter U_SHIFTER(
//         .A(Alu_A_Forwarded),
//         .B(shift_amount_exec),
//         .Shiftop(Shift_Op_Reg_IDEX),

//         .Result(shifter_out_wire)
//     );

//     reg[31:0] cyclt_cnt;

//     always @(posedge clk) begin
//         if(rst)
//             cyclt_cnt <= 0;
//         else
//             cyclt_cnt <= cyclt_cnt + 1'b1; 
//     end
//     assign cpu_perf_cnt_0 = cyclt_cnt;
//     assign cpu_perf_cnt_1 = 32'b0;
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
    
//     // [69] rf_en_rt [68:64] rf_waddr_rt [63:32] rf_wdata_rt [31:0] pc_rt

//     assign inst_retire_reg = {RegWrite_Reg_WB, Rd_Reg_WB, Wb_Data_Reg_WB,PC_Reg_WB };
//     assign inst_retire = inst_retire_reg;
    
// endmodule

// module Imm_ext(
//     input[`DATA_WIDTH - 1:0]    Instruction,
//     input[4:0]                  ExtOp,
//     output[`DATA_WIDTH - 1:0]   Imm_out
// );
//     // Removed reg Imm_out_tmp;

//     assign Imm_out = 
//         (ExtOp == `I_IMM_EXT) ? {{20{Instruction[31]}}, Instruction[31:20]} :
//         (ExtOp == `S_IMM_EXT) ? {{20{Instruction[31]}}, Instruction[31:25], Instruction[11:7]} :
//         (ExtOp == `B_IMM_EXT) ? {{20{Instruction[31]}}, Instruction[7], Instruction[30:25], Instruction[11:8], 1'b0} :
//         (ExtOp == `U_IMM_EXT) ? {Instruction[31:12], 12'b0} :
//         (ExtOp == `J_IMM_EXT) ? {{12{Instruction[31]}}, Instruction[19:12], Instruction[20], Instruction[30:21], 1'b0} :
//         32'b0;

// endmodule

// module Alu(
//     input  [`DATA_WIDTH - 1:0]  A,
//     input  [`DATA_WIDTH - 1:0]  B,
//     input  [              2:0]  ALUop,
//     output                      Overflow,
//     output                      CarryOut,
//     output                      Zero,
//     output [`DATA_WIDTH - 1:0]  Result
// );
//     wire [`DATA_WIDTH:0]  rst_full;
    
//     // Replaced regs with wires
//     wire of_wire;
//     wire cf_wire;
//     wire sltf_wire;
//     wire sltuf_wire;

//     wire is_add_op = (ALUop == 3'b010);
//     wire is_sub_op = (ALUop == 3'b110) || (ALUop == 3'b111) || (ALUop == 3'b011);
//     wire cin       = is_sub_op ? 1'b1 : 1'b0;
//     wire [`DATA_WIDTH - 1:0] B_prime_val = is_add_op ? B : ~B;

//     assign rst_full = {1'b0, A} + {1'b0, B_prime_val} + {{`DATA_WIDTH{1'b0}}, cin};

//     wire R_sign = rst_full[`DATA_WIDTH-1];
//     wire A_sign = A[`DATA_WIDTH-1];
//     wire B_sign = B[`DATA_WIDTH-1];

//     // CarryOut logic
//     assign cf_wire = (is_add_op || is_sub_op) ? rst_full[`DATA_WIDTH] : 1'b0;

//     // Overflow logic
//     assign of_wire = (is_add_op) ? (~(A_sign ^ B_sign) & (A_sign ^ R_sign)) :
//                      (is_sub_op) ? ((A_sign ^ B_sign) & (A_sign ^ R_sign)) : 
//                      1'b0;

//     // SLT logic
//     assign sltf_wire  = (is_add_op || is_sub_op) ? (of_wire ^ R_sign) : 1'b0;
//     assign sltuf_wire = (is_add_op || is_sub_op) ? (~cf_wire) : 1'b0;

//     // Result Mux
//     assign Result = 
//         (ALUop == 3'b000) ? (A & B) :                   // AND
//         (ALUop == 3'b001) ? (A | B) :                   // OR
//         (ALUop == 3'b010) ? rst_full[`DATA_WIDTH-1:0] : // ADD
//         (ALUop == 3'b011) ? {31'b0, sltuf_wire} :       // SLTU
//         (ALUop == 3'b100) ? (A ^ B) :                   // XOR
//         (ALUop == 3'b101) ? (A ~^ B) :                  // NOR
//         (ALUop == 3'b110) ? rst_full[`DATA_WIDTH-1:0] : // SUB
//         (ALUop == 3'b111) ? {31'b0, sltf_wire} :        // SLT
//         32'h0;

//     assign Overflow = of_wire;
//     assign CarryOut = cf_wire;
//     assign Zero     = (Result == 32'h0);

// endmodule

// module RF(
// 	input                       clk,
//     input                       rst,
// 	input  [4:0]                waddr,
// 	input  [4:0]                raddr1,
// 	input  [4:0]                raddr2,
// 	input                       wen,

// 	input  [`DATA_WIDTH - 1:0]  wdata,
// 	output [`DATA_WIDTH - 1:0]  rdata1,
// 	output [`DATA_WIDTH - 1:0]  rdata2
// );
// 	reg [`DATA_WIDTH - 1:0] regFile[0:(1 << 5) - 1];
	
//     integer i;
// 	always @(posedge clk) begin
// 		if(rst)	begin
// 			for (i=0; i < 32; i = i + 1) 
// 				regFile[i] = 32'h00000000;
// 		end

//         if(wen)
//             if(waddr != 5'b00000)
//                 regFile[waddr] <= wdata;
// 	end
	
// 	wire zero_addr1 = (raddr1 == 5'b0);
// 	wire zero_addr2 = (raddr2 == 5'b0);
// 	wire[31:0] Zero_data  = 32'b0;

// 	assign rdata1 = ({`DATA_WIDTH{zero_addr1}} & Zero_data ) | ( {`DATA_WIDTH{~zero_addr1}} & regFile[raddr1]);
// 	assign rdata2 = ({`DATA_WIDTH{zero_addr2}} & Zero_data ) | ( {`DATA_WIDTH{~zero_addr2}} & regFile[raddr2]);
// endmodule

// module Shifter (
//     input  [`DATA_WIDTH - 1:0] A,
//     input  [              4:0] B,
//     input  [              1:0] Shiftop,
//     output [`DATA_WIDTH - 1:0] Result
// );

//     // ==========================================================
//     // 手动实现算术右移逻辑 (Manual Arithmetic Right Shift)
//     // ==========================================================
    
//     // 1. 符号位扩展：将 A 的符号位 (MSB) 复制 DATA_WIDTH 次，拼接到 A 的高位
//     // 例如：如果 A 是 8位 10000000，扩展后变为 11111111_10000000
//     wire [2*`DATA_WIDTH - 1:0] sign_extended_A;
//     assign sign_extended_A = {{`DATA_WIDTH{A[`DATA_WIDTH - 1]}}, A};

//     // 2. 对扩展后的向量进行逻辑右移
//     // 由于高位全是符号位，右移进来的位自然就是符号位
//     wire [2*`DATA_WIDTH - 1:0] sra_temp;
//     assign sra_temp = sign_extended_A >> B;

//     // ==========================================================
//     // MUX 选择输出
//     // ==========================================================
//     assign Result = 
//         (Shiftop == 2'b00) ? (A << B) :                      // Left Shift
//         (Shiftop == 2'b10) ? (A >> B) :                      // Logical Right Shift
//         (Shiftop == 2'b11) ? sra_temp[`DATA_WIDTH - 1:0] :   // Arithmetic Right Shift (取低32位)
//         A; 

// endmodule