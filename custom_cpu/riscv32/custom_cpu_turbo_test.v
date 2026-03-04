`timescale 1ns / 1ps

module custom_cpu_tb;

    // ===== 时钟与复位 =====
    reg clk;
    reg rst;

    initial begin
        $dumpfile("custom_cpu_tb.vcd");
        $dumpvars(0, custom_cpu_tb);
    end
    
    initial begin
        clk = 0;
        forever #0.5 clk = ~clk;   // 10ns 一个周期
    end

    initial begin
        rst = 1;
        #5;
        rst = 0;
    end
    
    // ===== CPU 接口信号 =====
    wire [31:0] PC;
    wire        Inst_Req_Valid;
    reg         Inst_Req_Ready;
    reg  [31:0] Instruction;
    reg         Inst_Valid;
    wire        Inst_Ready;

    wire [31:0] Address;
    wire        MemWrite;
    wire [31:0] Write_data;
    wire [3:0]  Write_strb;
    wire        MemRead;
    reg         Mem_Req_Ready;

    reg  [31:0] Read_data;
    reg         Read_data_Valid;
    wire        Read_data_Ready;

    reg         intr;

    wire [31:0] cpu_perf_cnt_0;
    wire [31:0] cpu_perf_cnt_1;
    wire [31:0] cpu_perf_cnt_2;
    wire [31:0] cpu_perf_cnt_3;
    wire [31:0] cpu_perf_cnt_4;
    wire [31:0] cpu_perf_cnt_5;
    wire [31:0] cpu_perf_cnt_6;
    wire [31:0] cpu_perf_cnt_7;
    wire [31:0] cpu_perf_cnt_8;
    wire [31:0] cpu_perf_cnt_9;
    wire [31:0] cpu_perf_cnt_10;
    wire [31:0] cpu_perf_cnt_11;
    wire [31:0] cpu_perf_cnt_12;
    wire [31:0] cpu_perf_cnt_13;
    wire [31:0] cpu_perf_cnt_14;
    wire [31:0] cpu_perf_cnt_15;

    wire [69:0] inst_retire;

    // ===== 实例化 CPU =====
    custom_cpu U_CPU (
        .clk(clk),
        .rst(rst),

        // instruction channel
        .PC(PC),
        .Inst_Req_Valid(Inst_Req_Valid),
        .Inst_Req_Ready(Inst_Req_Ready),
        .Instruction(Instruction),
        .Inst_Valid(Inst_Valid),
        .Inst_Ready(Inst_Ready),

        // memory channel
        .Address(Address),
        .MemWrite(MemWrite),
        .Write_data(Write_data),
        .Write_strb(Write_strb),
        .MemRead(MemRead),
        .Mem_Req_Ready(Mem_Req_Ready),

        .Read_data(Read_data),
        .Read_data_Valid(Read_data_Valid),
        .Read_data_Ready(Read_data_Ready),

        .intr(intr),

        // perf counters
        .cpu_perf_cnt_0(cpu_perf_cnt_0),
        .cpu_perf_cnt_1(cpu_perf_cnt_1),
        .cpu_perf_cnt_2(cpu_perf_cnt_2),
        .cpu_perf_cnt_3(cpu_perf_cnt_3),
        .cpu_perf_cnt_4(cpu_perf_cnt_4),
        .cpu_perf_cnt_5(cpu_perf_cnt_5),
        .cpu_perf_cnt_6(cpu_perf_cnt_6),
        .cpu_perf_cnt_7(cpu_perf_cnt_7),
        .cpu_perf_cnt_8(cpu_perf_cnt_8),
        .cpu_perf_cnt_9(cpu_perf_cnt_9),
        .cpu_perf_cnt_10(cpu_perf_cnt_10),
        .cpu_perf_cnt_11(cpu_perf_cnt_11),
        .cpu_perf_cnt_12(cpu_perf_cnt_12),
        .cpu_perf_cnt_13(cpu_perf_cnt_13),
        .cpu_perf_cnt_14(cpu_perf_cnt_14),
        .cpu_perf_cnt_15(cpu_perf_cnt_15),

        .inst_retire(inst_retire)
    );

    // ===== 指令存储器 =====
    reg [31:0] imem [0:255];
    integer i;

    initial begin
        // 示例程序
        imem[0] = 32'h00500093; // addi x1, x0, 5
        imem[1] = 32'h00A00113; // addi x2, x0, 10
        imem[2] = 32'h002081B3; // add x3, x1, x2
        imem[3] = 32'h00302023; // sw x3, 0(x0)
        imem[4] = 32'h00002203; // lw x4, 0(x0)
        imem[5] = 32'h00020263; // beq x3, x4, label     
        imem[6] = 32'h00100293; // addi x5, x0, 1
        imem[7] = 32'h00200313; // label: addi x6, x0, 2
        imem[8] = 32'h00000013; // nop
        for (i = 9; i < 256; i = i + 1)
            imem[i] = 32'h00000013;
    end

    // ===== 数据存储器 =====
    reg [31:0] dmem [0:255];
    initial begin
        for (i = 0; i < 256; i = i + 1)
            dmem[i] = 0;
    end

    // ===== 指令通道握手逻辑 =====
    always @(posedge clk) begin
        if (rst) begin
            Inst_Req_Ready <= 1'b1;
            Inst_Valid <= 1'b0;
            Instruction <= 32'h00000013;
        end else begin
            Inst_Req_Ready <= 1'b1;
            if (Inst_Req_Valid && Inst_Req_Ready) begin
                Instruction <= imem[PC[9:2]];
                Inst_Valid <= 1'b1;
            end else begin
                Inst_Valid <= 1'b0;
            end
        end
    end

    // ===== 数据通道握手逻辑 =====
    always @(posedge clk) begin
        if (rst) begin
            Mem_Req_Ready <= 1'b1;
            Read_data <= 32'b0;
            Read_data_Valid <= 1'b0;
        end else begin
            Mem_Req_Ready <= 1'b1;
            Read_data_Valid <= 1'b0;

            if (MemWrite && Mem_Req_Ready) begin
                if (Write_strb[0]) dmem[Address[9:2]][7:0]   <= Write_data[7:0];
                if (Write_strb[1]) dmem[Address[9:2]][15:8]  <= Write_data[15:8];
                if (Write_strb[2]) dmem[Address[9:2]][23:16] <= Write_data[23:16];
                if (Write_strb[3]) dmem[Address[9:2]][31:24] <= Write_data[31:24];
                $display("[%0t] MEM WRITE addr=0x%08h data=0x%08h strb=%b", $time, Address, Write_data, Write_strb);
            end

            if (MemRead && Mem_Req_Ready) begin
                Read_data <= dmem[Address[9:2]];
                Read_data_Valid <= 1'b1;
                $display("[%0t] MEM READ  addr=0x%08h data=0x%08h", $time, Address, dmem[Address[9:2]]);
            end
        end
    end

    // ===== 中断信号 =====
    initial begin
        intr = 0;  // 默认无中断
    end

    // ===== 调试输出 =====
    always @(posedge clk) begin
        if (!rst) begin
            $display("[%0t] PC=%08h | Inst=%08h | MemW=%b | MemR=%b | Addr=%08h | WData=%08h | RData=%08h",
                     $time, PC, Instruction, MemWrite, MemRead, Address, Write_data, Read_data);
        end
    end

    // ===== 仿真结束条件 =====
    initial begin
        #2000;
        $display("=== 仿真结束 ===");
        $finish;
    end

endmodule
