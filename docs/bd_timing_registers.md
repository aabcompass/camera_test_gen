# Registered AXI4-Stream outputs in the BD adapter

The unmodified `camera_test_gen` produces `beat_fire` from the phase accumulator combinationally. When connected directly to `camera_capture`, the resulting cross-module path can reach camera-capture frame/FIFO/trigger statistics FFs.

`camera_test_gen_bd.v` now registers **five** signals together at the module-reference boundary: `M_AXIS` TDATA/TVALID/TLAST, and `M_AXIS_TRG` TDATA/TVALID. The pipeline has no TREADY and never drops or queues beats. Output data and trigger events are delayed exactly one 200 MHz clock relative to the internal generator and remain aligned to their original word/TLAST.

`ext_trig` is *not* additionally registered: `camera_gen_trigger` already has an FF. The external trigger continues through the synchronizer in `camera_capture` and may be detected on a later camera word. `timestamp` is a free-running live timestamp and remains connected directly; it is not per-beat AXIS metadata.

`camera_test_gen.sv` is unchanged; its existing tests remain valid. A new self-checking `tb_camera_test_gen_bd.sv` compares the boundary outputs with a reference instance sampled one clock earlier, runs full-speed frames with TLAST/algorithmic triggers coincident, and checks the AXI-Lite pass-through.

After applying: run `bash scripts/run_regression.sh`, then Refresh Module for `camera_test_gen_bd_0` in Aragatz, Validate Design, synthesize/implement, compare setup WNS and path endpoints. The original synthesis WNS for the full BD was about -0.602 ns. Timing improvement is **not guaranteed** until checked.
