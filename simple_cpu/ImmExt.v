`ifndef ImmExt_V
`define ImmExt_V
module ImmExt(
        input[11:0] i_imm,
        input[11:0]  s_imm,
        input[11:0]  b_imm,
        input[19:0]  u_imm,
        input[19:0]  j_imm,
        input[4:0] ext_op,

        output[31:0] imm_ext
        );
        reg[31:0] imm_ext_temp;
        always @(*) begin
                case (ext_op)
                        5'b00001: imm_ext_temp <= {{20{i_imm[11]}}, i_imm}; // I-type
                        5'b00010: imm_ext_temp <= {{20{s_imm[11]}}, s_imm}; // S-type
                        5'b00100: imm_ext_temp <= {{19{b_imm[11]}}, b_imm, 1'b0}; // B-type
                        5'b01000: imm_ext_temp <= {u_imm, 12'b0}; // U-type
                        5'b10000: imm_ext_temp <= {{11{j_imm[19]}}, j_imm, 1'b0}; // J-type
                default: 
                        imm_ext_temp <= 32'b0;
                endcase
        end
        assign imm_ext = imm_ext_temp;
endmodule
`endif 