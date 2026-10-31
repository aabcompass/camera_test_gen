`timescale 1ns/1ps
`default_nettype none
// Self-checking BD adapter test:
//  1. The adapter AXIS FFs sample their own raw generator signals.
//  2. All five AXIS signals are delayed together by exactly one clock.
//  3. AXI-Lite passthrough and frame/trigger alignment are checked.
module tb_camera_test_gen_bd;
    reg clk=0, rst=1;
    always #2.5 clk=~clk;
    reg [31:0] s_axi_awaddr=0, s_axi_araddr=0;
    reg [2:0] s_axi_awprot=0, s_axi_arprot=0;
    reg s_axi_awvalid=0, s_axi_wvalid=0, s_axi_arvalid=0;
    reg [31:0] s_axi_wdata=0;
    reg [3:0] s_axi_wstrb=4'hf;
    reg s_axi_bready=0, s_axi_rready=0;
    wire s_axi_awready, s_axi_wready, s_axi_bvalid;
    wire [1:0] s_axi_bresp, s_axi_rresp;
    wire [31:0] s_axi_rdata;
    wire s_axi_arready, s_axi_rvalid;
    wire [63:0] dut_data, dut_trg_data, dut_timestamp;
    wire dut_valid, dut_last, dut_trg_valid, dut_ext;

    camera_test_gen_bd dut (
        .clk(clk),.rst(rst),
        .s_axi_awaddr(s_axi_awaddr),.s_axi_awprot(s_axi_awprot),
        .s_axi_awvalid(s_axi_awvalid),.s_axi_awready(s_axi_awready),
        .s_axi_wdata(s_axi_wdata),.s_axi_wstrb(s_axi_wstrb),
        .s_axi_wvalid(s_axi_wvalid),.s_axi_wready(s_axi_wready),
        .s_axi_bresp(s_axi_bresp),.s_axi_bvalid(s_axi_bvalid),.s_axi_bready(s_axi_bready),
        .s_axi_araddr(s_axi_araddr),.s_axi_arprot(s_axi_arprot),
        .s_axi_arvalid(s_axi_arvalid),.s_axi_arready(s_axi_arready),
        .s_axi_rdata(s_axi_rdata),.s_axi_rresp(s_axi_rresp),
        .s_axi_rvalid(s_axi_rvalid),.s_axi_rready(s_axi_rready),
        .m_axis_tdata(dut_data),.m_axis_tvalid(dut_valid),.m_axis_tlast(dut_last),
        .m_axis_trg_tdata(dut_trg_data),.m_axis_trg_tvalid(dut_trg_valid),
        .ext_trig(dut_ext),.timestamp(dut_timestamp)
    );

    reg [63:0] sampled_data, sampled_trg_data;
    reg sampled_valid, sampled_last, sampled_trg_valid;
    integer checks=0, n_words=0, n_frames=0, n_triggers=0;
    integer word_idx=0, frame_idx=0;
    reg [63:0] expected;
    reg monitor=0;

    always @(posedge clk) begin
        // These are the values the BD boundary FFs see just before this edge.
        sampled_data <= dut.src_tdata;
        sampled_valid <= dut.src_tvalid;
        sampled_last <= dut.src_tlast;
        sampled_trg_data <= dut.src_trg_tdata;
        sampled_trg_valid <= dut.src_trg_tvalid;
        #1;
        if (!rst) begin
            if ({dut_valid,dut_last,dut_trg_valid,dut_data,dut_trg_data} !==
                {sampled_valid,sampled_last,sampled_trg_valid,sampled_data,sampled_trg_data})
                $fatal(1,"BD output is not exactly one cycle delayed");
            if (dut_ext !== dut.u_gen.ext_trig ||
                dut_timestamp !== dut.u_gen.timestamp)
                $fatal(1,"ext trigger or timestamp was unexpectedly delayed");
            // Validate wiring against the single core instantiated in DUT.
            // Comparing two independent AXI slaves cycle by cycle is not
            // a reliable test of an adapter's combinational passthrough.
            if ({s_axi_awready,s_axi_wready,s_axi_bvalid,s_axi_bresp,
                 s_axi_arready,s_axi_rvalid,s_axi_rresp,s_axi_rdata} !==
                {dut.u_gen.s_axi_awready,dut.u_gen.s_axi_wready,
                 dut.u_gen.s_axi_bvalid,dut.u_gen.s_axi_bresp,
                 dut.u_gen.s_axi_arready,dut.u_gen.s_axi_rvalid,
                 dut.u_gen.s_axi_rresp,dut.u_gen.s_axi_rdata})
                $fatal(1,"AXI-Lite passthrough wiring mismatch");
            checks=checks+1;
            if (monitor && dut_valid) begin
                expected={frame_idx[31:0],16'd0,word_idx[15:0]};
                if(dut_data !== expected) $fatal(1,"frame/word data mismatch f=%0d w=%0d",frame_idx,word_idx);
                if(dut_last !== (word_idx==3)) $fatal(1,"TLAST misaligned");
                if(dut_trg_valid !== ((frame_idx>=1)&&((frame_idx%2)==1)&&(word_idx==3)))
                    $fatal(1,"trigger shifted away from its target word");
                if(dut_trg_valid && dut_trg_data !== {32'h54524752,frame_idx[31:0]})
                    $fatal(1,"trigger payload misaligned");
                n_words=n_words+1;
                if (dut_trg_valid) n_triggers=n_triggers+1;
                if (dut_last) begin
                    n_frames=n_frames+1;
                    frame_idx=frame_idx+1;
                    word_idx=0;
                end else word_idx=word_idx+1;
            end
        end else if (dut_valid || dut_trg_valid || dut_last)
            $fatal(1,"BD outputs valid during reset");
    end

    task automatic axi_write(input [15:0] addr, input [31:0] val);
        begin
            @(negedge clk); s_axi_awaddr=addr; s_axi_awvalid=1'b1;
            do @(posedge clk); while(!s_axi_awready);
            @(negedge clk); s_axi_awvalid=1'b0;
            // Intentionally separate AW and W.
            repeat(2) @(negedge clk);
            s_axi_wdata=val; s_axi_wvalid=1'b1;
            do @(posedge clk); while(!s_axi_wready);
            @(negedge clk); s_axi_wvalid=1'b0;
            do @(posedge clk); while(!s_axi_bvalid);
            // Hold the response until sampled, then acknowledge it.
            @(negedge clk);
            if(s_axi_bresp!==2'b00)
                $fatal(1,"AXI write addr=%h BRESP=%b latched_AW=%h",
                       addr,s_axi_bresp,dut.u_gen.u_regs.awaddr_q);
            s_axi_bready=1'b1;
            @(negedge clk); s_axi_bready=1'b0;
        end
    endtask
    // Real AXI-Lite readback: verifies that BD adapter passes register
    // addresses and bus data correctly to the generator core.
    task automatic axi_expect(input [15:0] addr, input [31:0] expected_val);
        reg [31:0] got;
        begin
            @(negedge clk); s_axi_araddr=addr; s_axi_arvalid=1'b1;
            do @(posedge clk); while(!s_axi_arready);
            @(negedge clk); s_axi_arvalid=1'b0;
            do @(posedge clk); while(!s_axi_rvalid);
            // RREADY=0 guarantees stable RDATA/RRESP while checking.
            @(negedge clk);
            got=s_axi_rdata;
            if (s_axi_rresp !== 2'b00 || got !== expected_val)
                $fatal(1, "AXI-Lite readback addr=%h got=%h expected=%h resp=%b",
                       addr, got, expected_val, s_axi_rresp);
            s_axi_rready=1'b1;
            @(negedge clk); s_axi_rready=1'b0;
            checks=checks+1;
        end
    endtask
    initial begin
        repeat (4) @(negedge clk); rst=0;
        // Four-word frames at full rate. Trigger on TLAST of frames 1,3,5...
        axi_write(16'h0c,32'd4);
        axi_write(16'h10,32'd2);
        axi_write(16'h14,32'd2);
        axi_write(16'h20,32'd3); // algorithmic + external
        axi_write(16'h24,32'd1);
        axi_write(16'h28,32'd2);
        axi_write(16'h2c,32'd3);
        axi_expect(16'h0c,32'd4);
        axi_expect(16'h10,32'd2);
        axi_expect(16'h14,32'd2);
        axi_expect(16'h20,32'd3);
        axi_expect(16'h24,32'd1);
        axi_expect(16'h28,32'd2);
        axi_expect(16'h2c,32'd3);
        monitor=1;
        axi_write(16'h00,32'd1);
        wait(n_frames>=12);
        axi_write(16'h00,32'd2);
        repeat(12) @(negedge clk);
        if(n_triggers < 5) $fatal(1,"too few triggers");
        if(n_words < 48) $fatal(1,"too few beats");
        $display("PASS: camera_test_gen_bd registered AXIS, %0d words, %0d frames, %0d triggers, %0d checks",n_words,n_frames,n_triggers,checks);
        $finish;
    end
    initial begin #100000; $fatal(1,"BD adapter timeout"); end
endmodule
`default_nettype wire
