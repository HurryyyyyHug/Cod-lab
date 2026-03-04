`timescale 10ns / 1ns
`include "tag_array.v"
`include "data_array.v"

`define CACHE_SET	8
`define CACHE_WAY	4
`define TAG_LEN		24
`define LINE_LEN	256

module icache_top (
	input	      clk,
	input	      rst,
	
	// CPU interface
	input         from_cpu_inst_req_valid,
	input  [31:0] from_cpu_inst_req_addr,
	output        to_cpu_inst_req_ready,
	
	output        to_cpu_cache_rsp_valid,
	output [31:0] to_cpu_cache_rsp_data,
	input	      from_cpu_cache_rsp_ready,

	// Memory interface
	output        to_mem_rd_req_valid,
	output [31:0] to_mem_rd_req_addr,
	input         from_mem_rd_req_ready,

	input         from_mem_rd_rsp_valid,
	input  [31:0] from_mem_rd_rsp_data,
	input         from_mem_rd_rsp_last,
	output        to_mem_rd_rsp_ready
);
    // STATE CODE
    localparam
        ICACHE_WAIT        =3'b000,
        ICACHE_TAG_RD      =3'b001,
        ICACHE_CACHE_RD    =3'b010,
        ICACHE_EVICT       =3'b011,
        ICACHE_MEM_RD      =3'b100,
        ICACHE_RECV        =3'b101,
        ICACHE_REFILL      =3'b110,
        ICACHE_RESP        =3'b111;

    reg [2:0] cur_state;
    wire [2:0] next_state;

    // Address decoding
    wire [23:0] tag_in = from_cpu_inst_req_addr[31:8];
    wire [2:0]  index  = from_cpu_inst_req_addr[7:5];
    wire [4:0]  offset = from_cpu_inst_req_addr[4:0];
    wire [2:0]  word_idx = offset[4:2];
    // Removed word_offset using +: to avoid syntax error

    wire [23:0] tag_out [0:`CACHE_WAY-1];
    wire [255:0] data_out [0:`CACHE_WAY-1];

    wire [`CACHE_WAY-1:0] tag_we;
    wire [23:0]          tag_wdata [0:`CACHE_WAY-1];
    wire [`CACHE_WAY-1:0] data_we;
    wire [255:0]          data_wdata [0:`CACHE_WAY-1];

    reg [`CACHE_WAY-1:0] valid_array [0:`CACHE_SET-1];
    reg [1:0] replace_ptr [0:`CACHE_SET-1];

    wire [`CACHE_WAY-1:0] way_hit;
    wire read_hit;
    wire finish_rd;
    
    reg [255:0] refill_buf;
    reg [2:0]   beat_cnt;
    
    wire [1:0] chosen_way;
    wire [31:0] selected_word;
    wire [1:0] hit_way;
    
    integer s;

    // ================================================================
    // FSM Next State Logic
    // ================================================================
    assign next_state = 
        (cur_state == ICACHE_WAIT)     ? (from_cpu_inst_req_valid ? ICACHE_TAG_RD : ICACHE_WAIT) :
        (cur_state == ICACHE_TAG_RD)   ? (read_hit ? ICACHE_CACHE_RD : ICACHE_EVICT) :
        (cur_state == ICACHE_EVICT)    ? ICACHE_MEM_RD :
        (cur_state == ICACHE_MEM_RD)   ? (from_mem_rd_req_ready ? ICACHE_RECV : ICACHE_MEM_RD) :
        (cur_state == ICACHE_RECV)     ? ((from_mem_rd_rsp_last && finish_rd) ? ICACHE_REFILL : ICACHE_RECV) :
        (cur_state == ICACHE_REFILL)   ? ICACHE_RESP :
        (cur_state == ICACHE_RESP)     ? (from_cpu_cache_rsp_ready ? ICACHE_WAIT : ICACHE_RESP) :
        (cur_state == ICACHE_CACHE_RD) ? ICACHE_RESP :
        ICACHE_WAIT;

    always @(posedge clk) begin
        if (rst) cur_state <= ICACHE_WAIT;
        else cur_state <= next_state;
    end

    assign to_cpu_inst_req_ready  = (cur_state == ICACHE_WAIT);
    assign to_mem_rd_req_valid    = (cur_state == ICACHE_MEM_RD);
    assign to_cpu_cache_rsp_valid = (cur_state == ICACHE_RESP);
    assign to_mem_rd_rsp_ready    = (cur_state == ICACHE_RECV);

    // ================================================================
    // Array Instantiation and Control
    // ================================================================
    assign chosen_way = replace_ptr[index];

    genvar k;
    generate
        for (k = 0; k < `CACHE_WAY; k = k + 1) begin : CTRL_GEN
            assign tag_we[k]   = (cur_state == ICACHE_REFILL) && (chosen_way == k[1:0]);
            assign data_we[k]  = (cur_state == ICACHE_REFILL) && (chosen_way == k[1:0]);
            assign tag_wdata[k]  = tag_in;
            assign data_wdata[k] = refill_buf;
        end
    endgenerate

    genvar gi;
    generate
        for (gi = 0; gi < `CACHE_WAY; gi = gi + 1) begin : TAG_ARRS
            tag_array u_tag_array (
                .clk  (clk),
                .waddr(index),
                .raddr(index),
                .wen  (tag_we[gi]),
                .wdata(tag_wdata[gi]),
                .rdata(tag_out[gi])
            );
        end
    endgenerate

    genvar gd;
    generate
        for (gd = 0; gd < `CACHE_WAY; gd = gd + 1) begin : DATA_ARRS
            data_array u_data_array (
                .clk(clk),
                .waddr(index),
                .raddr(index),
                .wen  (data_we[gd]),
                .wdata(data_wdata[gd]),
                .rdata(data_out[gd])
            );
        end
    endgenerate

    // ================================================================
    // Hit Logic
    // ================================================================
    genvar ii;
    generate
        for (ii = 0; ii < `CACHE_WAY; ii = ii + 1) begin : HIT_GEN
            assign way_hit[ii] = valid_array[index][ii] && (tag_out[ii] == tag_in);
        end
    endgenerate
    assign read_hit = |way_hit;

    assign hit_way = way_hit[0] ? 2'd0 :
                     way_hit[1] ? 2'd1 :
                     way_hit[2] ? 2'd2 :
                     way_hit[3] ? 2'd3 : 2'd0;

    // ================================================================
    // FIX: Data Mux (Removed +: syntax)
    // ================================================================
    // 1. Select the 256-bit line based on the hit way
    wire [255:0] selected_line_data;
    assign selected_line_data = 
        (hit_way == 2'd0) ? data_out[0] :
        (hit_way == 2'd1) ? data_out[1] :
        (hit_way == 2'd2) ? data_out[2] :
        (hit_way == 2'd3) ? data_out[3] : 256'b0;

    // 2. Select the 32-bit word based on word_idx
    assign selected_word = 
        (word_idx == 3'd0) ? selected_line_data[31:0] :
        (word_idx == 3'd1) ? selected_line_data[63:32] :
        (word_idx == 3'd2) ? selected_line_data[95:64] :
        (word_idx == 3'd3) ? selected_line_data[127:96] :
        (word_idx == 3'd4) ? selected_line_data[159:128] :
        (word_idx == 3'd5) ? selected_line_data[191:160] :
        (word_idx == 3'd6) ? selected_line_data[223:192] :
        (word_idx == 3'd7) ? selected_line_data[255:224] : 32'd0;

    assign to_cpu_cache_rsp_data = selected_word;

    // ================================================================
    // Sequential Logic
    // ================================================================
    always @(posedge clk) begin
        if (rst) begin
            for (s = 0; s < `CACHE_SET; s = s + 1) begin
                valid_array[s] <= {`CACHE_WAY{1'b0}};
                replace_ptr[s] <= 2'd0;
            end
        end else if (cur_state == ICACHE_REFILL) begin
            valid_array[index][chosen_way] <= 1'b1;
            replace_ptr[index] <= replace_ptr[index] + 2'd1;
        end
    end

    assign to_mem_rd_req_addr = {from_cpu_inst_req_addr[31:5], 5'b0};

    // ================================================================
    // FIX: Refill Buffer (Removed +: syntax)
    // ================================================================
    always @(posedge clk) begin
        if (rst) begin
            refill_buf <= 256'b0;
            beat_cnt <= 3'd0;
        end else begin
            if (cur_state == ICACHE_RECV) begin
                if (from_mem_rd_rsp_valid && to_mem_rd_rsp_ready) begin
                    // Use explicit CASE instead of [beat_offset +: 32]
                    case (beat_cnt)
                        3'd0: refill_buf[31:0]   <= from_mem_rd_rsp_data;
                        3'd1: refill_buf[63:32]  <= from_mem_rd_rsp_data;
                        3'd2: refill_buf[95:64]  <= from_mem_rd_rsp_data;
                        3'd3: refill_buf[127:96] <= from_mem_rd_rsp_data;
                        3'd4: refill_buf[159:128]<= from_mem_rd_rsp_data;
                        3'd5: refill_buf[191:160]<= from_mem_rd_rsp_data;
                        3'd6: refill_buf[223:192]<= from_mem_rd_rsp_data;
                        3'd7: refill_buf[255:224]<= from_mem_rd_rsp_data;
                    endcase
                    beat_cnt <= beat_cnt + 3'd1;
                end
            end else begin
                beat_cnt <= 3'd0;
            end
        end
    end

    assign finish_rd = (cur_state == ICACHE_RECV) && (from_mem_rd_rsp_valid && to_mem_rd_rsp_ready) && (beat_cnt == 3'd7);

endmodule