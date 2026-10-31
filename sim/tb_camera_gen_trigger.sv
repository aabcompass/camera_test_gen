`timescale 1ns/1ps
module tb_camera_gen_trigger;
    reg clk=0,rst=1,start=0,beat_fire=0;
    reg [31:0] frame_index=0, first_frame=3, period_frames=2;
    reg [15:0] word_index=0,trig_word=1;
    reg [1:0] mode=2'b11;
    reg [7:0] ext_width=4;
    wire alg_valid, schedule_event, ext_trig;
    wire [63:0] alg_data;
    always #2.5 clk=~clk;
    camera_gen_trigger dut(.*);
    task automatic drive(input integer f, input integer w, input bit expected);
        begin
            @(negedge clk); frame_index=f; word_index=w; beat_fire=1;
            #1;
            if (schedule_event!==expected || alg_valid!==expected)
                $fatal(1,"schedule frame %0d word %0d expected %b",f,w,expected);
            if(expected && alg_data!=={32'h54524752,frame_index})
                $fatal(1,"algorithmic metadata");
            @(posedge clk);
            @(negedge clk); beat_fire=0;
        end
    endtask
    initial begin
        repeat(3) @(negedge clk); rst=0; start=1;
        @(negedge clk); start=0;
        drive(2,1,0);
        drive(3,0,0);
        drive(3,1,1);
        if(!ext_trig) $fatal(1,"external pulse not asserted");
        repeat(2) @(negedge clk);
        if(!ext_trig) $fatal(1,"external pulse too short");
        drive(4,1,0);
        drive(5,1,1);
        drive(7,1,1);
        mode=2'b01;
        drive(9,1,1);
        $display("PASS: camera_gen_trigger, frame/word schedule, periodic and ext pulse");
        $finish;
    end
    initial begin #200000; $fatal(1,"timeout"); end
endmodule
