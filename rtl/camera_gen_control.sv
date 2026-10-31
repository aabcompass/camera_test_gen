// Run control, frame cursor, statistics and active configuration snapshot.
// Only active_* are used by the streaming datapath; shadow writes during
// a run take effect at the next START.
`default_nettype none
module camera_gen_control (
    input wire clk, rst,
    input wire cmd_start, cmd_stop, cmd_clear,
    input wire pause_req,
    input wire [31:0] cfg_mode, cfg_frame_words, cfg_rate_num, cfg_rate_den,
    input wire [63:0] cfg_constant,
    input wire [31:0] cfg_trig_mode, cfg_trig_first, cfg_trig_period,
    input wire [31:0] cfg_trig_word, cfg_ext_width,
    input wire beat_fire, alg_fire, ext_fire,
    output logic running,
    output wire paused,
    output logic cfg_error, start_busy,
    output logic start_accepted,
    output logic [31:0] active_mode,
    output logic [15:0] active_frame_words, active_rate_num, active_rate_den,
    output logic [63:0] active_constant,
    output logic [1:0] active_trig_mode,
    output logic [31:0] active_trig_first, active_trig_period,
    output logic [15:0] active_trig_word,
    output logic [7:0] active_ext_width,
    output logic [31:0] frame_index,
    output logic [15:0] word_index,
    output logic [31:0] words_sent, frames_sent,
    output logic [31:0] alg_count, ext_count, last_trigger_frame
);
    assign paused = running && pause_req;
    wire cfg_valid =
        (cfg_mode <= 32'd1) &&
        (cfg_frame_words >= 32'd1) && (cfg_frame_words <= 32'd65535) &&
        (cfg_rate_num >= 32'd1) && (cfg_rate_num <= 32'd65535) &&
        (cfg_rate_den >= 32'd1) && (cfg_rate_den <= 32'd65535) &&
        (cfg_rate_num <= cfg_rate_den) &&
        (cfg_trig_mode <= 32'd3) &&
        (cfg_trig_word < cfg_frame_words) &&
        (cfg_ext_width >= 32'd1) && (cfg_ext_width <= 32'd255);

    always_ff @(posedge clk) begin
        if (rst) begin
            running <= 1'b0; cfg_error <= 1'b0; start_busy <= 1'b0;
            start_accepted <= 1'b0;
            active_mode <= 32'd0;
            active_frame_words <= 16'd96;
            active_rate_num <= 16'd24; active_rate_den <= 16'd125;
            active_constant <= 64'd0;
            active_trig_mode <= 2'd0;
            active_trig_first <= 32'd128;
            active_trig_period <= 32'd128;
            active_trig_word <= 16'd0; active_ext_width <= 8'd4;
            frame_index <= 32'd0; word_index <= 16'd0;
            words_sent <= 32'd0; frames_sent <= 32'd0;
            alg_count <= 32'd0; ext_count <= 32'd0;
            last_trigger_frame <= 32'd0;
        end else begin
            start_accepted <= 1'b0;
            if (cmd_clear) begin
                words_sent <= 32'd0;
                frames_sent <= 32'd0;
                alg_count <= 32'd0;
                ext_count <= 32'd0;
                last_trigger_frame <= 32'd0;
                cfg_error <= 1'b0;
                start_busy <= 1'b0;
            end else begin
                if (beat_fire) words_sent <= words_sent + 32'd1;
                if (alg_fire) begin
                    alg_count <= alg_count + 32'd1;
                    last_trigger_frame <= frame_index;
                end
                if (ext_fire) begin
                    ext_count <= ext_count + 32'd1;
                    last_trigger_frame <= frame_index;
                end
            end

            if (cmd_stop) running <= 1'b0;
            else if (cmd_start) begin
                if (running) start_busy <= 1'b1;
                else if (!cfg_valid) cfg_error <= 1'b1;
                else begin
                    running <= 1'b1;
                    start_accepted <= 1'b1;
                    frame_index <= 32'd0; word_index <= 16'd0;
                    active_mode <= cfg_mode;
                    active_frame_words <= cfg_frame_words[15:0];
                    active_rate_num <= cfg_rate_num[15:0];
                    active_rate_den <= cfg_rate_den[15:0];
                    active_constant <= cfg_constant;
                    active_trig_mode <= cfg_trig_mode[1:0];
                    active_trig_first <= cfg_trig_first;
                    active_trig_period <= cfg_trig_period;
                    active_trig_word <= cfg_trig_word[15:0];
                    active_ext_width <= cfg_ext_width[7:0];
                end
            end
            if (beat_fire) begin
                if (word_index == active_frame_words - 16'd1) begin
                    word_index <= 16'd0;
                    frame_index <= frame_index + 32'd1;
                    if (!cmd_clear) frames_sent <= frames_sent + 32'd1;
                end else word_index <= word_index + 16'd1;
            end
        end
    end
endmodule
`default_nettype wire
