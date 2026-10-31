// camera_test_gen V1 - independent non-backpressurable camera emulator.
// One 200 MHz clock domain, active-high synchronous rst.
`default_nettype none
module camera_test_gen (
    input wire clk, rst,
    input wire [31:0] s_axi_awaddr,
    input wire [2:0] s_axi_awprot,
    input wire s_axi_awvalid,
    output wire s_axi_awready,
    input wire [31:0] s_axi_wdata,
    input wire [3:0] s_axi_wstrb,
    input wire s_axi_wvalid,
    output wire s_axi_wready,
    output wire [1:0] s_axi_bresp,
    output wire s_axi_bvalid,
    input wire s_axi_bready,
    input wire [31:0] s_axi_araddr,
    input wire [2:0] s_axi_arprot,
    input wire s_axi_arvalid,
    output wire s_axi_arready,
    output wire [31:0] s_axi_rdata,
    output wire [1:0] s_axi_rresp,
    output wire s_axi_rvalid,
    input wire s_axi_rready,
    output wire [63:0] m_axis_tdata,
    output wire m_axis_tvalid, m_axis_tlast,
    output wire [63:0] m_axis_trg_tdata,
    output wire m_axis_trg_tvalid,
    output wire ext_trig,
    output wire [63:0] timestamp
);
    wire cmd_start, cmd_stop, cmd_clear, pause_req;
    wire [31:0] cfg_mode, cfg_frame_words, cfg_rate_num, cfg_rate_den;
    wire [63:0] cfg_constant;
    wire [31:0] cfg_trig_mode, cfg_trig_first, cfg_trig_period;
    wire [31:0] cfg_trig_word, cfg_ext_width;
    wire running, paused, cfg_error, start_busy, start_accepted;
    wire [31:0] active_mode;
    wire [15:0] active_frame_words, active_rate_num, active_rate_den;
    wire [63:0] active_constant;
    wire [1:0] active_trig_mode;
    wire [31:0] active_trig_first, active_trig_period;
    wire [15:0] active_trig_word;
    wire [7:0] active_ext_width;
    wire [31:0] frame_index, words_sent, frames_sent;
    wire [31:0] alg_count, ext_count, last_trigger_frame;
    wire [15:0] word_index;
    wire scheduled;
    wire [63:0] pattern_data;
    wire fire;
    logic [63:0] time_q;
    always_ff @(posedge clk) begin
        if (rst) time_q <= 64'd0;
        else time_q <= time_q + 64'd1;
    end
    assign timestamp = time_q;

    camera_gen_regs u_regs (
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
        .cmd_start(cmd_start),.cmd_stop(cmd_stop),.cmd_clear(cmd_clear),
        .pause_req(pause_req),.cfg_mode(cfg_mode),
        .cfg_frame_words(cfg_frame_words),.cfg_rate_num(cfg_rate_num),
        .cfg_rate_den(cfg_rate_den),.cfg_constant(cfg_constant),
        .cfg_trig_mode(cfg_trig_mode),.cfg_trig_first(cfg_trig_first),
        .cfg_trig_period(cfg_trig_period),.cfg_trig_word(cfg_trig_word),
        .cfg_ext_width(cfg_ext_width),
        .running(running),.paused(paused),.cfg_error(cfg_error),.start_busy(start_busy),
        .frame_index(frame_index),.word_index(word_index),
        .words_sent(words_sent),.frames_sent(frames_sent),
        .alg_count(alg_count),.ext_count(ext_count),
        .last_trigger_frame(last_trigger_frame),.timestamp(timestamp)
    );
    camera_gen_control u_ctrl (
        .clk(clk),.rst(rst),
        .cmd_start(cmd_start),.cmd_stop(cmd_stop),.cmd_clear(cmd_clear),
        .pause_req(pause_req),
        .cfg_mode(cfg_mode),.cfg_frame_words(cfg_frame_words),
        .cfg_rate_num(cfg_rate_num),.cfg_rate_den(cfg_rate_den),
        .cfg_constant(cfg_constant),.cfg_trig_mode(cfg_trig_mode),
        .cfg_trig_first(cfg_trig_first),.cfg_trig_period(cfg_trig_period),
        .cfg_trig_word(cfg_trig_word),.cfg_ext_width(cfg_ext_width),
        .beat_fire(fire),.alg_fire(m_axis_trg_tvalid),
        .ext_fire(scheduled && active_trig_mode[1]),
        .running(running),.paused(paused),.cfg_error(cfg_error),
        .start_busy(start_busy),.start_accepted(start_accepted),
        .active_mode(active_mode),.active_frame_words(active_frame_words),
        .active_rate_num(active_rate_num),.active_rate_den(active_rate_den),
        .active_constant(active_constant),.active_trig_mode(active_trig_mode),
        .active_trig_first(active_trig_first),.active_trig_period(active_trig_period),
        .active_trig_word(active_trig_word),.active_ext_width(active_ext_width),
        .frame_index(frame_index),.word_index(word_index),
        .words_sent(words_sent),.frames_sent(frames_sent),
        .alg_count(alg_count),.ext_count(ext_count),
        .last_trigger_frame(last_trigger_frame)
    );
    camera_gen_timing u_timing (
        .clk(clk),.rst(rst),.start(start_accepted),
        .running(running && !start_accepted),.pause(pause_req),
        .rate_num(active_rate_num),.rate_den(active_rate_den),
        .beat_fire(fire)
    );
    camera_gen_pattern u_pattern (
        .mode_constant(active_mode[0]),.constant_data(active_constant),
        .frame_index(frame_index),.word_index(word_index),.data_word(pattern_data)
    );
    assign m_axis_tvalid = fire;
    assign m_axis_tlast = fire && (word_index == active_frame_words - 16'd1);
    assign m_axis_tdata = pattern_data;
    camera_gen_trigger u_trigger (
        .clk(clk),.rst(rst),.start(start_accepted),
        .beat_fire(fire),.frame_index(frame_index),.word_index(word_index),
        .mode(active_trig_mode),.first_frame(active_trig_first),
        .period_frames(active_trig_period),.trig_word(active_trig_word),
        .ext_width(active_ext_width),
        .alg_valid(m_axis_trg_tvalid),.alg_data(m_axis_trg_tdata),
        .schedule_event(scheduled),.ext_trig(ext_trig)
    );
endmodule
`default_nettype wire
