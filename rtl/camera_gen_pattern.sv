// Stateless data words; no dependency on AXIS READY.
`default_nettype none
module camera_gen_pattern (
    input wire mode_constant,
    input wire [63:0] constant_data,
    input wire [31:0] frame_index,
    input wire [15:0] word_index,
    output wire [63:0] data_word
);
    assign data_word = mode_constant ? constant_data :
                       {frame_index,16'd0,word_index};
endmodule
`default_nettype wire
