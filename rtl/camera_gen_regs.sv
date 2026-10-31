// AXI4-Lite slave with independent AW/W buffering and byte strobes.
// All writable registers are SHADOW configuration. Commands are W1P.
// Write responses: OKAY for legal offsets; SLVERR for unknown/RO offsets.
`default_nettype none
module camera_gen_regs (
    input wire clk, rst,
    input wire [31:0] s_axi_awaddr,
    input wire [2:0] s_axi_awprot,
    input wire s_axi_awvalid,
    output wire s_axi_awready,
    input wire [31:0] s_axi_wdata,
    input wire [3:0] s_axi_wstrb,
    input wire s_axi_wvalid,
    output wire s_axi_wready,
    output logic [1:0] s_axi_bresp,
    output logic s_axi_bvalid,
    input wire s_axi_bready,
    input wire [31:0] s_axi_araddr,
    input wire [2:0] s_axi_arprot,
    input wire s_axi_arvalid,
    output wire s_axi_arready,
    output logic [31:0] s_axi_rdata,
    output logic [1:0] s_axi_rresp,
    output logic s_axi_rvalid,
    input wire s_axi_rready,
    output logic cmd_start, cmd_stop, cmd_clear,
    output logic pause_req,
    output logic [31:0] cfg_mode, cfg_frame_words, cfg_rate_num, cfg_rate_den,
    output logic [63:0] cfg_constant,
    output logic [31:0] cfg_trig_mode, cfg_trig_first, cfg_trig_period,
    output logic [31:0] cfg_trig_word, cfg_ext_width,
    input wire running, paused, cfg_error, start_busy,
    input wire [31:0] frame_index,
    input wire [15:0] word_index,
    input wire [31:0] words_sent, frames_sent,
    input wire [31:0] alg_count, ext_count, last_trigger_frame,
    input wire [63:0] timestamp
);
    logic aw_pending, w_pending;
    logic [31:0] awaddr_q, wdata_q;
    logic [3:0] wstrb_q;
    assign s_axi_awready = !aw_pending && !s_axi_bvalid;
    assign s_axi_wready  = !w_pending && !s_axi_bvalid;
    assign s_axi_arready = !s_axi_rvalid;

    function automatic [31:0] merge_strobes(
        input [31:0] old_value, input [31:0] new_value, input [3:0] strb
    );
        integer i;
        begin
            merge_strobes = old_value;
            for (i=0;i<4;i=i+1)
                if (strb[i]) merge_strobes[i*8+:8] = new_value[i*8+:8];
        end
    endfunction
    function automatic legal_write(input [7:0] addr);
        begin
            case (addr)
                8'h00,8'h04,8'h08,8'h0c,8'h10,8'h14,
                8'h18,8'h1c,8'h20,8'h24,8'h28,8'h2c,8'h30:
                    legal_write=1'b1;
                default: legal_write=1'b0;
            endcase
        end
    endfunction

    always_ff @(posedge clk) begin
        if (rst) begin
            aw_pending <= 1'b0; w_pending <= 1'b0;
            awaddr_q <= 32'd0; wdata_q <= 32'd0; wstrb_q <= 4'd0;
            s_axi_bvalid <= 1'b0; s_axi_bresp <= 2'b00;
            s_axi_rvalid <= 1'b0; s_axi_rresp <= 2'b00;
            s_axi_rdata <= 32'd0;
            cmd_start <= 1'b0; cmd_stop <= 1'b0; cmd_clear <= 1'b0;
            cfg_mode <= 32'd0; cfg_frame_words <= 32'd96;
            cfg_rate_num <= 32'd24; cfg_rate_den <= 32'd125;
            cfg_constant <= 64'd0;
            cfg_trig_mode <= 32'd1;
            cfg_trig_first <= 32'd128;
            cfg_trig_period <= 32'd128;
            cfg_trig_word <= 32'd0;
            cfg_ext_width <= 32'd4;
            pause_req <= 1'b0;
        end else begin
            cmd_start <= 1'b0; cmd_stop <= 1'b0; cmd_clear <= 1'b0;
            if (s_axi_awvalid && s_axi_awready) begin
                aw_pending <= 1'b1;
                awaddr_q <= s_axi_awaddr;
            end
            if (s_axi_wvalid && s_axi_wready) begin
                w_pending <= 1'b1;
                wdata_q <= s_axi_wdata;
                wstrb_q <= s_axi_wstrb;
            end
            if (aw_pending && w_pending && !s_axi_bvalid) begin
                aw_pending <= 1'b0;
                w_pending <= 1'b0;
                s_axi_bvalid <= 1'b1;
                s_axi_bresp <= ((awaddr_q[31:8] == 24'd0) &&
                     (awaddr_q[1:0] == 2'b00) &&
                     legal_write(awaddr_q[7:0])) ? 2'b00 : 2'b10;
                if ((awaddr_q[31:8] == 24'd0) && (awaddr_q[1:0] == 2'b00)) begin
                    case (awaddr_q[7:0])
                        8'h00: if (wstrb_q[0]) begin
                            cmd_start <= wdata_q[0];
                            cmd_stop <= wdata_q[1];
                            cmd_clear <= wdata_q[2];
                        end
                        8'h04: pause_req <= merge_strobes({31'd0,pause_req},wdata_q,wstrb_q) & 32'd1;
                        8'h08: cfg_mode <= merge_strobes(cfg_mode,wdata_q,wstrb_q);
                        8'h0c: cfg_frame_words <= merge_strobes(cfg_frame_words,wdata_q,wstrb_q);
                        8'h10: cfg_rate_num <= merge_strobes(cfg_rate_num,wdata_q,wstrb_q);
                        8'h14: cfg_rate_den <= merge_strobes(cfg_rate_den,wdata_q,wstrb_q);
                        8'h18: cfg_constant[31:0] <= merge_strobes(cfg_constant[31:0],wdata_q,wstrb_q);
                        8'h1c: cfg_constant[63:32] <= merge_strobes(cfg_constant[63:32],wdata_q,wstrb_q);
                        8'h20: cfg_trig_mode <= merge_strobes(cfg_trig_mode,wdata_q,wstrb_q);
                        8'h24: cfg_trig_first <= merge_strobes(cfg_trig_first,wdata_q,wstrb_q);
                        8'h28: cfg_trig_period <= merge_strobes(cfg_trig_period,wdata_q,wstrb_q);
                        8'h2c: cfg_trig_word <= merge_strobes(cfg_trig_word,wdata_q,wstrb_q);
                        8'h30: cfg_ext_width <= merge_strobes(cfg_ext_width,wdata_q,wstrb_q);
                        default: begin end
                    endcase
                end
            end else if (s_axi_bvalid && s_axi_bready) begin
                s_axi_bvalid <= 1'b0;
            end
            if (s_axi_arvalid && s_axi_arready) begin
                s_axi_rvalid <= 1'b1;
                s_axi_rresp <= 2'b00;
                s_axi_rdata <= 32'd0;
                if ((s_axi_araddr[31:8] != 24'd0) || (s_axi_araddr[1:0] != 2'b00))
                    s_axi_rresp <= 2'b10;
                else case (s_axi_araddr[7:0])
                    8'h00: s_axi_rdata <= 32'd0;
                    8'h04: s_axi_rdata <= {31'd0,pause_req};
                    8'h08: s_axi_rdata <= cfg_mode;
                    8'h0c: s_axi_rdata <= cfg_frame_words;
                    8'h10: s_axi_rdata <= cfg_rate_num;
                    8'h14: s_axi_rdata <= cfg_rate_den;
                    8'h18: s_axi_rdata <= cfg_constant[31:0];
                    8'h1c: s_axi_rdata <= cfg_constant[63:32];
                    8'h20: s_axi_rdata <= cfg_trig_mode;
                    8'h24: s_axi_rdata <= cfg_trig_first;
                    8'h28: s_axi_rdata <= cfg_trig_period;
                    8'h2c: s_axi_rdata <= cfg_trig_word;
                    8'h30: s_axi_rdata <= cfg_ext_width;
                    8'h34: s_axi_rdata <= {28'd0,start_busy,cfg_error,paused,running};
                    8'h38: s_axi_rdata <= frame_index;
                    8'h3c: s_axi_rdata <= {16'd0,word_index};
                    8'h40: s_axi_rdata <= words_sent;
                    8'h44: s_axi_rdata <= frames_sent;
                    8'h48: s_axi_rdata <= alg_count;
                    8'h4c: s_axi_rdata <= ext_count;
                    8'h50: s_axi_rdata <= last_trigger_frame;
                    8'h54: s_axi_rdata <= timestamp[31:0];
                    8'h58: s_axi_rdata <= timestamp[63:32];
                    8'h5c: s_axi_rdata <= 32'h00010000; // version 1.0
                    default: s_axi_rresp <= 2'b10;
                endcase
            end else if (s_axi_rvalid && s_axi_rready) begin
                s_axi_rvalid <= 1'b0;
            end
        end
    end
endmodule
`default_nettype wire
