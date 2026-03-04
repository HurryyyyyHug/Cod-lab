`timescale 10ns / 1ns
`include "tag_array.v"
`include "data_array.v"

`define CACHE_SET   8
`define CACHE_WAY   4
`define TAG_LEN     24
`define LINE_LEN    256

module dcache_top (
    input           clk,
    input           rst,
    input           from_cpu_mem_req_valid,
    input           from_cpu_mem_req,        
    input  [31:0]   from_cpu_mem_req_addr,
    input  [31:0]   from_cpu_mem_req_wdata,
    input  [ 3:0]   from_cpu_mem_req_wstrb,
    output          to_cpu_mem_req_ready,
    output          to_cpu_cache_rsp_valid,
    output [31:0]   to_cpu_cache_rsp_data,
    input           from_cpu_cache_rsp_ready,
    output          to_mem_rd_req_valid,
    output [31:0]   to_mem_rd_req_addr,
    output [ 7:0]   to_mem_rd_req_len,
    input           from_mem_rd_req_ready,
    input           from_mem_rd_rsp_valid,
    input  [31:0]   from_mem_rd_rsp_data,
    input           from_mem_rd_rsp_last,
    output          to_mem_rd_rsp_ready,
    output          to_mem_wr_req_valid,
    output [31:0]   to_mem_wr_req_addr,
    output [ 7:0]   to_mem_wr_req_len,
    input           from_mem_wr_req_ready,
    output          to_mem_wr_data_valid,
    output [31:0]   to_mem_wr_data,
    output [ 3:0]   to_mem_wr_data_strb,
    output          to_mem_wr_data_last,
    input           from_mem_wr_data_ready
);

    localparam
        DCACHE_IDLE         = 4'b0000,
        DCACHE_TAG_LOOK     = 4'b0001,
        DCACHE_CACHE_RD     = 4'b0010,
        DCACHE_WRITE_UPDATE = 4'b0011,
        DCACHE_REFILL       = 4'b0100,
        DCACHE_RESP         = 4'b0101,
        DCACHE_WB           = 4'b0110,
        DCACHE_MEM_RD       = 4'b0111,
        DCACHE_RECV         = 4'b1000,
        DCACHE_WB_WAIT      = 4'b1001,
        DCACHE_IO_WR_REQ    = 4'b1010,
        DCACHE_IO_WR_DATA   = 4'b1011;

    integer j, k, m;

    reg [3:0] cur_state;
    wire [3:0] next_state;

    reg        req_valid_latched;
    reg        req_is_write_reg;
    reg [31:0] req_addr_reg;
    reg [31:0] req_wdata_reg;
    reg [ 3:0] req_wstrb_reg;

    wire [31:0] active_addr = (cur_state == DCACHE_IDLE) ? from_cpu_mem_req_addr : req_addr_reg;
    wire [`TAG_LEN - 1:0] tag_in    = active_addr[31:8];
    wire [2:0]            index_in  = active_addr[7:5];
    wire [4:0]            offset_in = active_addr[4:0];
    wire [2:0]            word_off  = active_addr[4:2];
    wire is_bypass_io = (active_addr[31:5] == 27'd0) || (active_addr >= 32'h60000000 && active_addr <= 32'h60000010) ; //0x00 ~ 0x1f || uart: 0x6000 0000 ~ 0x6000 0010
    wire request_fire = (cur_state == DCACHE_IDLE) && from_cpu_mem_req_valid;

    always @(posedge clk) begin
        if (rst) begin
            req_valid_latched <= 1'b0;
            req_is_write_reg  <= 1'b0;
            req_addr_reg      <= 32'd0;
            req_wdata_reg     <= 32'd0;
            req_wstrb_reg     <= 4'd0;
        end else begin
            if (cur_state == DCACHE_IDLE && from_cpu_mem_req_valid) begin
                req_valid_latched <= 1'b1;
                req_is_write_reg  <= from_cpu_mem_req;
                req_addr_reg      <= from_cpu_mem_req_addr;
                req_wdata_reg     <= from_cpu_mem_req_wdata;
                req_wstrb_reg     <= from_cpu_mem_req_wstrb;
            end
            else if (cur_state == DCACHE_RESP && from_cpu_cache_rsp_ready) begin
                req_valid_latched <= 1'b0;
            end
        end
    end

    reg [`CACHE_WAY - 1:0] valid_array [0:`CACHE_SET - 1];
    reg [`CACHE_WAY - 1:0] dirty_array [0:`CACHE_SET - 1];

    wire [`CACHE_WAY - 1:0] tag_wen;
    wire [`TAG_LEN - 1:0]   tag_wdata [0:`CACHE_WAY - 1];
    wire [`TAG_LEN - 1:0]  tag_out   [0:`CACHE_WAY - 1];

    wire [`CACHE_WAY - 1:0] data_wen;
    wire [`LINE_LEN - 1:0]  data_wdata [0:`CACHE_WAY - 1];
    wire [`LINE_LEN - 1:0] data_out   [0:`CACHE_WAY - 1];

    tag_array u_tag_array_0 (.clk(clk),.waddr(index_in),.raddr(index_in),.wen(tag_wen[0]),.wdata(tag_wdata[0]),.rdata(tag_out[0]));
    tag_array u_tag_array_1 (.clk(clk),.waddr(index_in),.raddr(index_in),.wen(tag_wen[1]),.wdata(tag_wdata[1]),.rdata(tag_out[1]));
    tag_array u_tag_array_2 (.clk(clk),.waddr(index_in),.raddr(index_in),.wen(tag_wen[2]),.wdata(tag_wdata[2]),.rdata(tag_out[2]));
    tag_array u_tag_array_3 (.clk(clk),.waddr(index_in),.raddr(index_in),.wen(tag_wen[3]),.wdata(tag_wdata[3]),.rdata(tag_out[3]));

    data_array u_data_array_0 (.clk(clk),.waddr(index_in),.raddr(index_in),.wen(data_wen[0]),.wdata(data_wdata[0]),.rdata(data_out[0]));
    data_array u_data_array_1 (.clk(clk),.waddr(index_in),.raddr(index_in),.wen(data_wen[1]),.wdata(data_wdata[1]),.rdata(data_out[1]));
    data_array u_data_array_2 (.clk(clk),.waddr(index_in),.raddr(index_in),.wen(data_wen[2]),.wdata(data_wdata[2]),.rdata(data_out[2]));
    data_array u_data_array_3 (.clk(clk),.waddr(index_in),.raddr(index_in),.wen(data_wen[3]),.wdata(data_wdata[3]),.rdata(data_out[3]));

    // =======================================================================
    // Hit/Miss Logic
    // =======================================================================
    wire [`CACHE_WAY - 1:0] way_hit;
    wire [1:0]              hit_way;
    wire                    hit, hit_read, hit_write;

    assign way_hit[0] = (valid_array[index_in][0]) && (tag_out[0] == tag_in);
    assign way_hit[1] = (valid_array[index_in][1]) && (tag_out[1] == tag_in);
    assign way_hit[2] = (valid_array[index_in][2]) && (tag_out[2] == tag_in);
    assign way_hit[3] = (valid_array[index_in][3]) && (tag_out[3] == tag_in);

    assign hit_way = way_hit[0] ? 2'd0 :
                     way_hit[1] ? 2'd1 :
                     way_hit[2] ? 2'd2 :
                     way_hit[3] ? 2'd3 : 2'd0;

    wire current_is_write = (cur_state == DCACHE_IDLE) ? from_cpu_mem_req : req_is_write_reg;
    assign hit       = |way_hit;
    assign hit_read  = hit & ~current_is_write;
    assign hit_write = hit &  current_is_write;

    // Victim Selection
    reg  [1:0] replace_ptr [0 : `CACHE_SET - 1];
    wire [1:0] victim_way_comb;
    wire       victim_is_dirty;
    
    wire [3:0] empty_way = {~valid_array[index_in][3], ~valid_array[index_in][2], ~valid_array[index_in][1], ~valid_array[index_in][0]};
    
    assign victim_way_comb = empty_way[0] ? 2'd0 :
                             empty_way[1] ? 2'd1 :
                             empty_way[2] ? 2'd2 :
                             empty_way[3] ? 2'd3 : 
                             replace_ptr[index_in];

    assign victim_is_dirty = (|empty_way) ? 1'b0 : dirty_array[index_in][victim_way_comb];

    reg [1:0] wb_way_reg;
    
    always @(posedge clk) begin
        if (rst) begin
            for(k=0; k<`CACHE_SET; k=k+1) replace_ptr[k] <= 2'b0;
        end else if (cur_state == DCACHE_REFILL) begin
            if (valid_array[index_in][replace_ptr[index_in]]) begin
                 replace_ptr[index_in] <= replace_ptr[index_in] + 1'b1;
            end
        end
    end

    always @(posedge clk) begin
        if ((cur_state == DCACHE_TAG_LOOK || request_fire) && next_state == DCACHE_WB_WAIT) begin
            wb_way_reg <= victim_way_comb;
        end
    end

    // =======================================================================
    // FSM
    // =======================================================================
    wire finish_rd;

    assign next_state = 
        (cur_state == DCACHE_IDLE) ? (
            from_cpu_mem_req_valid ? (
                is_bypass_io ? (from_cpu_mem_req ? DCACHE_IO_WR_REQ : DCACHE_MEM_RD) :
                hit ? (from_cpu_mem_req ? DCACHE_WRITE_UPDATE : DCACHE_RESP) :
                victim_is_dirty ? DCACHE_WB_WAIT : DCACHE_MEM_RD
            ) : DCACHE_IDLE
        ) :
        (cur_state == DCACHE_TAG_LOOK) ? (
            is_bypass_io ? (req_is_write_reg ? DCACHE_IO_WR_REQ : DCACHE_MEM_RD) :
            hit ? (req_is_write_reg ? DCACHE_WRITE_UPDATE : DCACHE_RESP) :
            victim_is_dirty ? DCACHE_WB_WAIT : DCACHE_MEM_RD
        ) :
        (cur_state == DCACHE_WB_WAIT) ? ((to_mem_wr_req_valid && from_mem_wr_req_ready) ? DCACHE_WB : DCACHE_WB_WAIT) :
        (cur_state == DCACHE_WB) ? ((to_mem_wr_data_last && from_mem_wr_data_ready) ? DCACHE_MEM_RD : DCACHE_WB) :
        (cur_state == DCACHE_MEM_RD) ? ((to_mem_rd_req_valid && from_mem_rd_req_ready) ? DCACHE_RECV : DCACHE_MEM_RD) :
        (cur_state == DCACHE_RECV) ? ((from_mem_rd_rsp_last & finish_rd) ? (is_bypass_io ? DCACHE_RESP : DCACHE_REFILL) : DCACHE_RECV) :
        (cur_state == DCACHE_REFILL) ? (req_is_write_reg ? DCACHE_IDLE : DCACHE_RESP) :
        (cur_state == DCACHE_WRITE_UPDATE) ? DCACHE_IDLE :
        (cur_state == DCACHE_IO_WR_REQ) ? ((to_mem_wr_req_valid && from_mem_wr_req_ready) ? DCACHE_IO_WR_DATA : DCACHE_IO_WR_REQ) :
        (cur_state == DCACHE_IO_WR_DATA) ? ((to_mem_wr_data_valid && from_mem_wr_data_ready) ? DCACHE_IDLE : DCACHE_IO_WR_DATA) :
        (cur_state == DCACHE_RESP) ? (from_cpu_cache_rsp_ready ? DCACHE_IDLE : DCACHE_RESP) :
        DCACHE_IDLE;

    always @(posedge clk) begin
        if(rst) cur_state <= DCACHE_IDLE;
        else    cur_state <= next_state;
    end

    assign to_cpu_mem_req_ready = (cur_state == DCACHE_IDLE);

    // =======================================================================
    // Datapath & Outputs
    // =======================================================================
    
    wire [`LINE_LEN-1:0] selected_line;
    wire [`LINE_LEN-1:0] wb_line;

    assign selected_line = (hit_way == 2'd0) ? data_out[0] :
                           (hit_way == 2'd1) ? data_out[1] :
                           (hit_way == 2'd2) ? data_out[2] :
                           (hit_way == 2'd3) ? data_out[3] : {`LINE_LEN{1'b0}};

    assign wb_line = (wb_way_reg == 2'd0) ? data_out[0] :
                     (wb_way_reg == 2'd1) ? data_out[1] :
                     (wb_way_reg == 2'd2) ? data_out[2] :
                     (wb_way_reg == 2'd3) ? data_out[3] : {`LINE_LEN{1'b0}};

    wire [31:0] selected_word;
    assign selected_word = 
        (word_off == 3'd0) ? selected_line[31:0] :
        (word_off == 3'd1) ? selected_line[63:32] :
        (word_off == 3'd2) ? selected_line[95:64] :
        (word_off == 3'd3) ? selected_line[127:96] :
        (word_off == 3'd4) ? selected_line[159:128] :
        (word_off == 3'd5) ? selected_line[191:160] :
        (word_off == 3'd6) ? selected_line[223:192] :
        (word_off == 3'd7) ? selected_line[255:224] : 32'd0;

    assign to_cpu_cache_rsp_valid = (cur_state == DCACHE_RESP);

    reg [`LINE_LEN - 1:0] recv_data_reg;
    wire [31:0] recv_word_mux = 
        (word_off == 3'd0) ? recv_data_reg[31:0] :
        (word_off == 3'd1) ? recv_data_reg[63:32] :
        (word_off == 3'd2) ? recv_data_reg[95:64] :
        (word_off == 3'd3) ? recv_data_reg[127:96] :
        (word_off == 3'd4) ? recv_data_reg[159:128] :
        (word_off == 3'd5) ? recv_data_reg[191:160] :
        (word_off == 3'd6) ? recv_data_reg[223:192] :
        (word_off == 3'd7) ? recv_data_reg[255:224] : 32'd0;

    assign to_cpu_cache_rsp_data = is_bypass_io ? recv_word_mux : selected_word;

    // -----------------------------------------------------------------------
    // Write Update / Refill Data Logic (Safe explicit concatenation)
    // -----------------------------------------------------------------------
    wire [`LINE_LEN-1:0] write_update_data;
    wire [`LINE_LEN-1:0] write_miss_refill;

    wire [31:0] wstrb_expanded = {{8{req_wstrb_reg[3]}}, {8{req_wstrb_reg[2]}}, {8{req_wstrb_reg[1]}}, {8{req_wstrb_reg[0]}}};
    wire [31:0] update_merged_word = (selected_word & ~wstrb_expanded) | (req_wdata_reg & wstrb_expanded);
    
    wire [31:0] refill_base_word = recv_word_mux; 
    wire [31:0] refill_merged_word = (refill_base_word & ~wstrb_expanded) | (req_wdata_reg & wstrb_expanded);

    assign write_update_data = {
        (word_off == 3'd7) ? update_merged_word : selected_line[255:224],
        (word_off == 3'd6) ? update_merged_word : selected_line[223:192],
        (word_off == 3'd5) ? update_merged_word : selected_line[191:160],
        (word_off == 3'd4) ? update_merged_word : selected_line[159:128],
        (word_off == 3'd3) ? update_merged_word : selected_line[127:96],
        (word_off == 3'd2) ? update_merged_word : selected_line[95:64],
        (word_off == 3'd1) ? update_merged_word : selected_line[63:32],
        (word_off == 3'd0) ? update_merged_word : selected_line[31:0]
    };

    assign write_miss_refill = {
        (word_off == 3'd7) ? refill_merged_word : recv_data_reg[255:224],
        (word_off == 3'd6) ? refill_merged_word : recv_data_reg[223:192],
        (word_off == 3'd5) ? refill_merged_word : recv_data_reg[191:160],
        (word_off == 3'd4) ? refill_merged_word : recv_data_reg[159:128],
        (word_off == 3'd3) ? refill_merged_word : recv_data_reg[127:96],
        (word_off == 3'd2) ? refill_merged_word : recv_data_reg[95:64],
        (word_off == 3'd1) ? refill_merged_word : recv_data_reg[63:32],
        (word_off == 3'd0) ? refill_merged_word : recv_data_reg[31:0]
    };

    always @(posedge clk) begin
        if(rst) begin
            for(m = 0; m < `CACHE_SET ; m = m + 1) dirty_array[m] <= 0;
        end
        else if(cur_state == DCACHE_WRITE_UPDATE) begin
            dirty_array[index_in][hit_way] <= 1'b1;
        end
        else if(cur_state == DCACHE_REFILL) begin
            dirty_array[index_in][victim_way_comb] <= req_is_write_reg;
        end
    end

    wire [`LINE_LEN - 1 : 0] refill_data = (req_is_write_reg) ? write_miss_refill : recv_data_reg;

    genvar gw;
    generate
        for (gw = 0; gw < `CACHE_WAY; gw = gw + 1) begin : WE_GEN
            assign tag_wen[gw] = (cur_state == DCACHE_REFILL) && (victim_way_comb == gw[1:0]);
            assign tag_wdata[gw] = tag_in; 

            assign data_wen[gw] = ((cur_state == DCACHE_REFILL) && (victim_way_comb == gw[1:0])) ||
                                  ((cur_state == DCACHE_WRITE_UPDATE) && (hit_way == gw[1:0]));
            
            assign data_wdata[gw] = (cur_state == DCACHE_WRITE_UPDATE) ? write_update_data : refill_data;
        end
    endgenerate

    always @(posedge clk) begin
        if(rst) begin
            for(j = 0; j< `CACHE_SET; j = j + 1) valid_array[j] <= 0;
        end
        else if(cur_state == DCACHE_REFILL) begin
            valid_array[index_in][victim_way_comb] <= 1'b1;
        end
    end

    assign to_mem_rd_req_valid = (cur_state == DCACHE_MEM_RD);
    reg [31:0] mem_rd_addr_reg;
    reg [7:0]  mem_rd_len_reg;

    always @(posedge clk) begin
        if (cur_state == DCACHE_TAG_LOOK || request_fire || cur_state == DCACHE_WB) begin
             if (is_bypass_io) begin
                 mem_rd_addr_reg <= active_addr;
                 mem_rd_len_reg  <= 8'd0;
             end else begin
                 mem_rd_addr_reg <= {active_addr[31:5], 5'b0};
                 mem_rd_len_reg  <= 8'd7;
             end
        end
    end
    assign to_mem_rd_req_addr = mem_rd_addr_reg;
    assign to_mem_rd_req_len  = mem_rd_len_reg;

    reg [2:0] beat_cnt_recv;
    always @(posedge clk) begin
        if(rst) begin
            recv_data_reg <= 0;
            beat_cnt_recv <= 0;
        end else if (cur_state == DCACHE_RECV && from_mem_rd_rsp_valid && to_mem_rd_rsp_ready) begin
            if (is_bypass_io) begin
                case (word_off)
                    3'd0: recv_data_reg[31:0]   <= from_mem_rd_rsp_data;
                    3'd1: recv_data_reg[63:32]  <= from_mem_rd_rsp_data;
                    3'd2: recv_data_reg[95:64]  <= from_mem_rd_rsp_data;
                    3'd3: recv_data_reg[127:96] <= from_mem_rd_rsp_data;
                    3'd4: recv_data_reg[159:128]<= from_mem_rd_rsp_data;
                    3'd5: recv_data_reg[191:160]<= from_mem_rd_rsp_data;
                    3'd6: recv_data_reg[223:192]<= from_mem_rd_rsp_data;
                    3'd7: recv_data_reg[255:224]<= from_mem_rd_rsp_data;
                endcase
            end else begin
                case (beat_cnt_recv)
                    3'd0: recv_data_reg[31:0]    <= from_mem_rd_rsp_data;
                    3'd1: recv_data_reg[63:32]   <= from_mem_rd_rsp_data;
                    3'd2: recv_data_reg[95:64]   <= from_mem_rd_rsp_data;
                    3'd3: recv_data_reg[127:96]  <= from_mem_rd_rsp_data;
                    3'd4: recv_data_reg[159:128] <= from_mem_rd_rsp_data;
                    3'd5: recv_data_reg[191:160] <= from_mem_rd_rsp_data;
                    3'd6: recv_data_reg[223:192] <= from_mem_rd_rsp_data;
                    3'd7: recv_data_reg[255:224] <= from_mem_rd_rsp_data;
                endcase
                beat_cnt_recv <= beat_cnt_recv + 1'b1;
            end
        end else if (cur_state != DCACHE_RECV) begin
            beat_cnt_recv <= 0;
        end
    end
    assign to_mem_rd_rsp_ready = (cur_state == DCACHE_RECV);
    assign finish_rd = (cur_state == DCACHE_RECV) && (from_mem_rd_rsp_valid && to_mem_rd_rsp_ready) && (
        (is_bypass_io && from_mem_rd_rsp_last) ||
        (!is_bypass_io && beat_cnt_recv == 3'd7)
    );

    assign to_mem_wr_req_valid = (cur_state == DCACHE_WB_WAIT) || (cur_state == DCACHE_IO_WR_REQ);

    reg [31:0] mem_wr_addr_reg;
    reg [7:0]  mem_wr_len_reg;
    always @(posedge clk) begin
        if (cur_state == DCACHE_TAG_LOOK || request_fire) begin
            if (is_bypass_io) begin
                mem_wr_addr_reg <= active_addr;
                mem_wr_len_reg  <= 8'd0;
            end else begin
                mem_wr_addr_reg <= { tag_out[victim_way_comb], index_in, 5'b0 };
                mem_wr_len_reg  <= 8'd7;
            end
        end
    end
    assign to_mem_wr_req_addr = mem_wr_addr_reg;
    assign to_mem_wr_req_len  = mem_wr_len_reg;

    reg [2:0] beat_cnt_wb;
    always @(posedge clk) begin
        if(rst) beat_cnt_wb <= 0;
        else if (cur_state == DCACHE_WB && from_mem_wr_data_ready) beat_cnt_wb <= beat_cnt_wb + 1'b1;
        else if (cur_state != DCACHE_WB) beat_cnt_wb <= 0;
    end

    assign to_mem_wr_data_valid = (cur_state == DCACHE_IO_WR_DATA) || (cur_state == DCACHE_WB);
    
    wire [31:0] mem_wr_data_word;
    assign mem_wr_data_word = (cur_state == DCACHE_IO_WR_DATA) ? req_wdata_reg :
        (beat_cnt_wb == 3'd0) ? wb_line[31:0] :
        (beat_cnt_wb == 3'd1) ? wb_line[63:32] :
        (beat_cnt_wb == 3'd2) ? wb_line[95:64] :
        (beat_cnt_wb == 3'd3) ? wb_line[127:96] :
        (beat_cnt_wb == 3'd4) ? wb_line[159:128] :
        (beat_cnt_wb == 3'd5) ? wb_line[191:160] :
        (beat_cnt_wb == 3'd6) ? wb_line[223:192] :
        (beat_cnt_wb == 3'd7) ? wb_line[255:224] : 32'd0;

    assign to_mem_wr_data      = mem_wr_data_word;
    assign to_mem_wr_data_strb = (cur_state == DCACHE_IO_WR_DATA) ? req_wstrb_reg : 4'b1111;
    assign to_mem_wr_data_last = (cur_state == DCACHE_IO_WR_DATA) ? 1'b1 : ((cur_state == DCACHE_WB) && (beat_cnt_wb == 3'd7));

endmodule