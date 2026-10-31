`timescale 1ns/1ps
module tb_camera_gen_pattern;
    reg mode_constant;
    reg [63:0] constant_data;
    reg [31:0] frame_index;
    reg [15:0] word_index;
    wire [63:0] data_word;
    camera_gen_pattern dut(.*);
    initial begin
        mode_constant=0;constant_data=64'hFEDCBA9876543210;
        frame_index=32'd1234567; word_index=16'd95;
        #1;
        if(data_word!=={frame_index,16'd0,word_index}) $fatal(1,"counter pattern");
        mode_constant=1; #1;
        if(data_word!==constant_data) $fatal(1,"constant pattern");
        constant_data=64'h0123456789ABCDEF; #1;
        if(data_word!==constant_data) $fatal(1,"constant dynamic");
        $display("PASS: camera_gen_pattern, counter and constant modes"); $finish;
    end
endmodule
