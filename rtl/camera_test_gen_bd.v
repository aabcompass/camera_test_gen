// Module Reference adapter for Vivado 2023.1. No source files copied into BD.
`default_nettype none
module camera_test_gen_bd (
    (* X_INTERFACE_INFO = "xilinx.com:signal:clock:1.0 clk CLK" *)
    (* X_INTERFACE_PARAMETER = "ASSOCIATED_BUSIF S_AXI:M_AXIS:M_AXIS_TRG, ASSOCIATED_RESET rst, FREQ_HZ 200000000" *)
    input wire clk,
    (* X_INTERFACE_INFO = "xilinx.com:signal:reset:1.0 rst RST" *)
    (* X_INTERFACE_PARAMETER = "POLARITY ACTIVE_HIGH" *)
    input wire rst,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 S_AXI AWADDR" *)
    (* X_INTERFACE_PARAMETER = "PROTOCOL AXI4LITE, DATA_WIDTH 32, ADDR_WIDTH 32, READ_WRITE_MODE READ_WRITE" *)
    input wire [31:0] s_axi_awaddr,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 S_AXI AWPROT" *)
    input wire [2:0] s_axi_awprot,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 S_AXI AWVALID" *)
    input wire s_axi_awvalid,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 S_AXI AWREADY" *)
    output wire s_axi_awready,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 S_AXI WDATA" *)
    input wire [31:0] s_axi_wdata,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 S_AXI WSTRB" *)
    input wire [3:0] s_axi_wstrb,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 S_AXI WVALID" *)
    input wire s_axi_wvalid,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 S_AXI WREADY" *)
    output wire s_axi_wready,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 S_AXI BRESP" *)
    output wire [1:0] s_axi_bresp,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 S_AXI BVALID" *)
    output wire s_axi_bvalid,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 S_AXI BREADY" *)
    input wire s_axi_bready,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 S_AXI ARADDR" *)
    input wire [31:0] s_axi_araddr,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 S_AXI ARPROT" *)
    input wire [2:0] s_axi_arprot,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 S_AXI ARVALID" *)
    input wire s_axi_arvalid,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 S_AXI ARREADY" *)
    output wire s_axi_arready,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 S_AXI RDATA" *)
    output wire [31:0] s_axi_rdata,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 S_AXI RRESP" *)
    output wire [1:0] s_axi_rresp,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 S_AXI RVALID" *)
    output wire s_axi_rvalid,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 S_AXI RREADY" *)
    input wire s_axi_rready,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 M_AXIS TDATA" *)
    (* X_INTERFACE_PARAMETER = "TDATA_NUM_BYTES 8, HAS_TREADY 0, HAS_TLAST 1" *)
    output wire [63:0] m_axis_tdata,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 M_AXIS TVALID" *)
    output wire m_axis_tvalid,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 M_AXIS TLAST" *)
    output wire m_axis_tlast,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 M_AXIS_TRG TDATA" *)
    (* X_INTERFACE_PARAMETER = "TDATA_NUM_BYTES 8, HAS_TREADY 0, HAS_TLAST 0" *)
    output wire [63:0] m_axis_trg_tdata,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 M_AXIS_TRG TVALID" *)
    output wire m_axis_trg_tvalid,
    output wire ext_trig,
    output wire [63:0] timestamp
);
    // Register both camera streams together at the BD boundary.
    // AXIS has no TREADY, so there is exactly one clock of latency
    // and no handshake/backpressure logic. Preserve data/last/trigger
    // alignment even when the source runs at one word per clock.
    wire [63:0] src_tdata, src_trg_tdata;
    wire src_tvalid, src_tlast, src_trg_tvalid;
    reg [63:0] out_tdata_q, out_trg_tdata_q;
    reg out_tvalid_q, out_tlast_q, out_trg_tvalid_q;

    always @(posedge clk) begin
        if (rst) begin
            out_tdata_q      <= 64'd0;
            out_tvalid_q     <= 1'b0;
            out_tlast_q      <= 1'b0;
            out_trg_tdata_q  <= 64'd0;
            out_trg_tvalid_q <= 1'b0;
        end else begin
            out_tdata_q      <= src_tdata;
            out_tvalid_q     <= src_tvalid;
            out_tlast_q      <= src_tlast;
            out_trg_tdata_q  <= src_trg_tdata;
            out_trg_tvalid_q <= src_trg_tvalid;
        end
    end

    assign m_axis_tdata      = out_tdata_q;
    assign m_axis_tvalid     = out_tvalid_q;
    assign m_axis_tlast      = out_tlast_q;
    assign m_axis_trg_tdata  = out_trg_tdata_q;
    assign m_axis_trg_tvalid = out_trg_tvalid_q;

    // ext_trig is already registered by camera_gen_trigger. With this
    // added stream stage it remains aligned with the generated event.
    // timestamp remains the free-running clock counter (not event data).
    camera_test_gen u_gen (
        .clk(clk),.rst(rst),
        .s_axi_awaddr({16'd0, s_axi_awaddr[15:0]}),.s_axi_awprot(s_axi_awprot),
        .s_axi_awvalid(s_axi_awvalid),.s_axi_awready(s_axi_awready),
        .s_axi_wdata(s_axi_wdata),.s_axi_wstrb(s_axi_wstrb),
        .s_axi_wvalid(s_axi_wvalid),.s_axi_wready(s_axi_wready),
        .s_axi_bresp(s_axi_bresp),.s_axi_bvalid(s_axi_bvalid),.s_axi_bready(s_axi_bready),
        .s_axi_araddr({16'd0, s_axi_araddr[15:0]}),.s_axi_arprot(s_axi_arprot),
        .s_axi_arvalid(s_axi_arvalid),.s_axi_arready(s_axi_arready),
        .s_axi_rdata(s_axi_rdata),.s_axi_rresp(s_axi_rresp),
        .s_axi_rvalid(s_axi_rvalid),.s_axi_rready(s_axi_rready),
        .m_axis_tdata(src_tdata),.m_axis_tvalid(src_tvalid),
        .m_axis_tlast(src_tlast),
        .m_axis_trg_tdata(src_trg_tdata),
        .m_axis_trg_tvalid(src_trg_tvalid),
        .ext_trig(ext_trig),.timestamp(timestamp)
    );
endmodule
`default_nettype wire
