`timescale 1ns/1ps
`default_nettype none
module tb_camera_test_gen;
    reg clk=0, rst=1;
    always #2.5 clk=~clk;
    reg [31:0] s_axi_awaddr=0, s_axi_wdata=0, s_axi_araddr=0;
    reg [2:0] s_axi_awprot=0, s_axi_arprot=0;
    reg s_axi_awvalid=0, s_axi_wvalid=0, s_axi_arvalid=0;
    reg [3:0] s_axi_wstrb=4'hf;
    wire s_axi_awready,s_axi_wready,s_axi_arready;
    wire [1:0] s_axi_bresp,s_axi_rresp;
    wire s_axi_bvalid,s_axi_rvalid;
    reg s_axi_bready=1,s_axi_rready=1;
    wire [31:0] s_axi_rdata;
    wire [63:0] m_axis_tdata,m_axis_trg_tdata,timestamp;
    wire m_axis_tvalid,m_axis_tlast,m_axis_trg_tvalid,ext_trig;
    camera_test_gen dut(.*);
    reg monitor_on=0, expect_constant=0;
    reg [63:0] constant_expected=64'h1122334455667788;
    integer mon_frame=0, mon_word=0, mon_beats=0, mon_alg=0;
    integer checks=0;
    reg [63:0] expected_data;

    always @(posedge clk) begin
        if (!rst && monitor_on && m_axis_tvalid) begin
            expected_data=expect_constant ? constant_expected :
                {mon_frame[31:0],16'd0,mon_word[15:0]};
            if(m_axis_tdata !== expected_data)
                $fatal(1,"stream data frame=%0d word=%0d got=%h exp=%h",
                        mon_frame,mon_word,m_axis_tdata,expected_data);
            if(m_axis_tlast !== (mon_word==3))
                $fatal(1,"TLAST frame=%0d word=%0d",mon_frame,mon_word);
            // Both test runs use triggers at scheduled word.
            if(!expect_constant) begin
                if(m_axis_trg_tvalid !== ((mon_frame>=1) &&
                      ((mon_frame%2)==1) && (mon_word==3)))
                    $fatal(1,"algorithmic trigger frame %0d word %0d",mon_frame,mon_word);
            end else begin
                if(m_axis_trg_tvalid !== ((mon_frame==0)&&(mon_word==0)))
                    $fatal(1,"one-shot algorithmic trigger");
            end
            if(m_axis_trg_tvalid) begin
                mon_alg=mon_alg+1;
                if(m_axis_trg_tdata!=={32'h54524752,mon_frame[31:0]})
                    $fatal(1,"trigger payload");
            end else if(m_axis_trg_tdata!==64'd0)
                $fatal(1,"unexpected trigger payload");
            mon_beats=mon_beats+1;
            checks=checks+4;
            if(mon_word==3) begin mon_word=0;mon_frame=mon_frame+1;end
            else mon_word=mon_word+1;
        end
    end

    // AW and W arrive on DIFFERENT cycles; checks correct AXI-Lite pairing.
    task automatic axi_write(input [31:0] addr, data,input [3:0] strobe,
                             input [1:0] expected_resp);
        begin
            @(negedge clk);
            s_axi_awaddr=addr;s_axi_awvalid=1;
            do @(posedge clk); while(!s_axi_awready);
            @(negedge clk);s_axi_awvalid=0;
            repeat(2) @(negedge clk);
            s_axi_wdata=data;s_axi_wstrb=strobe;s_axi_wvalid=1;
            do @(posedge clk); while(!s_axi_wready);
            @(negedge clk);s_axi_wvalid=0;
            do @(posedge clk); while(!s_axi_bvalid);
            if(s_axi_bresp!==expected_resp)
                $fatal(1,"BRESP addr %h got %b expected %b",addr,s_axi_bresp,expected_resp);
            checks=checks+1;
            @(negedge clk);
        end
    endtask
    // Reverse channel order: W accepted and buffered before AW.
    task automatic axi_write_wfirst(input [31:0] addr, data);
        begin
            @(negedge clk);s_axi_wdata=data;s_axi_wstrb=4'hf;s_axi_wvalid=1;
            do @(posedge clk); while(!s_axi_wready);
            @(negedge clk);s_axi_wvalid=0;
            repeat(2) @(negedge clk);
            s_axi_awaddr=addr;s_axi_awvalid=1;
            do @(posedge clk); while(!s_axi_awready);
            @(negedge clk);s_axi_awvalid=0;
            do @(posedge clk); while(!s_axi_bvalid);
            if(s_axi_bresp!==2'b00) $fatal(1,"reverse AW/W BRESP");
            checks=checks+1;
            @(negedge clk);
        end
    endtask
    task automatic axi_read(input [31:0] addr,output [31:0] val,
                            input [1:0] expected_resp);
        begin
            @(negedge clk);s_axi_araddr=addr;s_axi_arvalid=1;
            do @(posedge clk); while(!s_axi_arready);
            @(negedge clk);s_axi_arvalid=0;
            do @(posedge clk); while(!s_axi_rvalid);
            val=s_axi_rdata;
            if(s_axi_rresp!==expected_resp)
                $fatal(1,"RRESP addr %h got %b expected %b",addr,s_axi_rresp,expected_resp);
            checks=checks+1;
            @(negedge clk);
        end
    endtask
    task automatic expect_reg(input [31:0] addr, val);
        reg [31:0] got;
        begin
            axi_read(addr,got,2'b00);
            if(got!==val) $fatal(1,"read %h got %h expected %h",addr,got,val);
            checks=checks+1;
        end
    endtask
    reg [31:0] status_read;
    initial begin
        $display("[TEST] AXI4-Lite defaults, byte strobes and invalid addresses");
        repeat(4) @(negedge clk);rst=0;
        expect_reg(32'h0c,32'd96);
        expect_reg(32'h10,32'd24);
        expect_reg(32'h14,32'd125);
        expect_reg(32'h5c,32'h00010000);
        axi_write(32'h10,32'hDEADBEEF,4'b0001,2'b00);
        expect_reg(32'h10,32'h000000EF);
        axi_write_wfirst(32'h10,32'd1);
        expect_reg(32'h10,32'd1);
        axi_write(32'h38,32'd0,4'hf,2'b10); // read-only
        axi_read(32'h00000100,status_read,2'b10);

        $display("[TEST] invalid START rejected, sticky cfg_error, clear");
        axi_write(32'h14,32'd0,4'hf,2'b00); // denominator zero
        axi_write(32'h00,32'd1,4'hf,2'b00);
        axi_read(32'h34,status_read,2'b00);
        if(status_read[2]!==1'b1 || status_read[0]!==1'b0)
            $fatal(1,"invalid configuration not rejected: %h",status_read);
        axi_write(32'h00,32'd4,4'hf,2'b00);
        expect_reg(32'h34,32'd0);

        $display("[TEST] COUNTER, triggers, shadow snapshot, pause, stop");
        axi_write(32'h0c,32'd4,4'hf,2'b00);
        axi_write(32'h10,32'd1,4'hf,2'b00);
        axi_write(32'h14,32'd2,4'hf,2'b00);
        axi_write(32'h20,32'd3,4'hf,2'b00);
        axi_write(32'h24,32'd1,4'hf,2'b00);
        axi_write(32'h28,32'd2,4'hf,2'b00);
        axi_write(32'h2c,32'd3,4'hf,2'b00);
        axi_write(32'h30,32'd4,4'hf,2'b00);
        monitor_on=1;
        axi_write(32'h00,32'd1,4'hf,2'b00);
        wait(mon_frame>=2);
        axi_write(32'h04,32'd1,4'hf,2'b00);
        repeat(16) begin
            @(posedge clk);
            if(m_axis_tvalid) $fatal(1,"word while paused");
        end
        axi_read(32'h34,status_read,2'b00);
        if(status_read[1:0]!==2'b11) $fatal(1,"pause status %h",status_read);
        axi_write(32'h08,32'd1,4'hf,2'b00); // modify shadow only
        axi_write(32'h18,32'h55667788,4'hf,2'b00);
        axi_write(32'h1c,32'h11223344,4'hf,2'b00);
        axi_write(32'h04,32'd0,4'hf,2'b00);
        wait(mon_frame>=6);
        axi_write(32'h00,32'd2,4'hf,2'b00);
        monitor_on=0;
        axi_read(32'h34,status_read,2'b00);
        if(status_read[0]!==1'b0) $fatal(1,"STOP ignored");
        if(mon_alg<3) $fatal(1,"algorithmic trigger count %0d",mon_alg);
        axi_read(32'h48,status_read,2'b00);
        if(status_read!==mon_alg) $fatal(1,"alg count got %0d exp %0d",status_read,mon_alg);
        axi_read(32'h4c,status_read,2'b00);
        if(status_read!==mon_alg) $fatal(1,"ext count got %0d exp %0d",status_read,mon_alg);

        $display("[TEST] next START adopts CONSTANT shadow, full speed, one-shot trigger");
        axi_write(32'h10,32'd2,4'hf,2'b00);
        axi_write(32'h14,32'd2,4'hf,2'b00);
        axi_write(32'h20,32'd1,4'hf,2'b00);
        axi_write(32'h24,32'd0,4'hf,2'b00);
        axi_write(32'h28,32'd0,4'hf,2'b00);
        axi_write(32'h2c,32'd0,4'hf,2'b00);
        mon_frame=0;mon_word=0;mon_beats=0;mon_alg=0;
        expect_constant=1;monitor_on=1;
        axi_write(32'h00,32'd1,4'hf,2'b00);
        wait(mon_frame>=6);
        axi_write(32'h00,32'd2,4'hf,2'b00);
        monitor_on=0;
        if(mon_alg!=1) $fatal(1,"one-shot trigger occurred %0d times",mon_alg);
        axi_read(32'h34,status_read,2'b00);
        if(status_read[0]) $fatal(1,"STOP 2 ignored");
        axi_read(32'h40,status_read,2'b00);
        if(status_read==0) $fatal(1,"no word statistics");
        $display("PASS: camera_test_gen AXI-Lite/control/stream/triggers, %0d checks",checks);
        $finish;
    end
    initial begin #300000; $fatal(1,"test timeout"); end
endmodule
`default_nettype wire
