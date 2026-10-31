// Rate generator. Fire exactly NUM beats for every DEN clock cycles,
// when 1<=NUM<=DEN. Phase restarts on start; pauses freeze phase.
`default_nettype none
module camera_gen_timing (
    input wire clk, rst,
    input wire start, running, pause,
    input wire [15:0] rate_num, rate_den,
    output wire beat_fire
);
    logic [16:0] phase_q;
    wire [16:0] sum = phase_q + {1'b0, rate_num};
    assign beat_fire = running && !pause && (sum >= {1'b0,rate_den});
    always_ff @(posedge clk) begin
        if (rst || start) phase_q <= 17'd0;
        else if (running && !pause) begin
            if (beat_fire) phase_q <= sum - {1'b0,rate_den};
            else phase_q <= sum;
        end
    end
endmodule
`default_nettype wire
