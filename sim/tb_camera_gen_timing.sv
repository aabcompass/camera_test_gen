`timescale 1ns/1ps
module tb_camera_gen_timing;
    reg clk=0, rst=1, start=0, running=0, pause=0;
    reg [15:0] num=24, den=125;
    wire fire;
    integer cycles, beats;
    always #2.5 clk=~clk;
    camera_gen_timing dut(.clk(clk),.rst(rst),.start(start),
        .running(running),.pause(pause),.rate_num(num),.rate_den(den),.beat_fire(fire));
    initial begin
        repeat(3) @(negedge clk);
        rst=0; start=1;
        @(negedge clk); start=0; running=1;
        beats=0;
        for(cycles=1;cycles<=1250;cycles=cycles+1) begin
            @(posedge clk);
            if(fire) beats=beats+1;
            if ((cycles%125)==0 && beats!=(cycles/125)*24)
                $fatal(1,"24/125 rate at %0d beats=%0d",cycles,beats);
        end
        @(negedge clk); pause=1;
        repeat(30) begin @(posedge clk); if(fire) $fatal(1,"fired while paused"); end
        @(negedge clk); pause=0;
        beats=0;
        for(cycles=1;cycles<=125;cycles=cycles+1) begin
            @(posedge clk); if(fire) beats=beats+1;
        end
        if(beats!=24) $fatal(1,"resume rate: %0d",beats);
        @(negedge clk); start=1; num=1; den=1;
        @(negedge clk); start=0;
        repeat(100) begin @(posedge clk); if(!fire) $fatal(1,"full-speed gap"); end
        $display("PASS: camera_gen_timing, nominal 24/125, pause/resume, full speed");
        $finish;
    end
    initial begin #100000; $fatal(1,"timeout"); end
endmodule
