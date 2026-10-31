// Camera algorithmic and external triggers share a programmable schedule.
// The external output is registered and held for ext_width clock cycles.
// A real external trigger is synchronized inside camera_capture and is
// therefore detected later than the stream beat that caused it.
`default_nettype none
module camera_gen_trigger (
    input wire clk, rst, start,
    input wire beat_fire,
    input wire [31:0] frame_index,
    input wire [15:0] word_index,
    input wire [1:0] mode,
    input wire [31:0] first_frame, period_frames,
    input wire [15:0] trig_word,
    input wire [7:0] ext_width,
    output wire alg_valid,
    output wire [63:0] alg_data,
    output wire schedule_event,
    output logic ext_trig
);
    logic [31:0] next_frame_q;
    logic enabled_q;
    logic [7:0] ext_remaining_q;
    assign schedule_event = enabled_q && beat_fire &&
        (frame_index == next_frame_q) && (word_index == trig_word);
    assign alg_valid = schedule_event && mode[0];
    assign alg_data = alg_valid ? {32'h54524752,frame_index} : 64'd0;

    always_ff @(posedge clk) begin
        if (rst) begin
            next_frame_q <= 32'd0;
            enabled_q <= 1'b0;
            ext_trig <= 1'b0;
            ext_remaining_q <= 8'd0;
        end else if (start) begin
            next_frame_q <= first_frame;
            enabled_q <= |mode;
            ext_trig <= 1'b0;
            ext_remaining_q <= 8'd0;
        end else begin
            // Registered trigger pulse: ext_width=4 means four full cycles.
            if (schedule_event && mode[1]) begin
                ext_trig <= 1'b1;
                ext_remaining_q <= ext_width - 8'd1;
            end else if (ext_remaining_q != 8'd0) begin
                ext_trig <= 1'b1;
                ext_remaining_q <= ext_remaining_q - 8'd1;
            end else begin
                ext_trig <= 1'b0;
            end
            if (schedule_event) begin
                if (period_frames == 32'd0) enabled_q <= 1'b0;
                else if (next_frame_q + period_frames < next_frame_q) enabled_q <= 1'b0;
                else next_frame_q <= next_frame_q + period_frames;
            end
        end
    end
endmodule
`default_nettype wire
