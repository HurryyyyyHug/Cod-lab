
// sign-imm_extend

`define DATA_WIDTH 32
module sign_extender(
        input   [15:0] imm,

        output  [`DATA_WIDTH-1:0] imm_extend
);

        assign  imm_extend = {{16{imm[15]}}, imm};
        
endmodule