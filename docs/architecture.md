# V1 architecture / partition

```
PS M_AXI_GP0 -> AXI Interconnect -> camera_gen_regs (AXI4-Lite)
                                    |
                                    v
                              camera_gen_control
                              snapshot at START
                                   /  |  \
                                  v   v   v
                         gen_timing pattern gen_trigger
                                  |   |   | (alg/ext)
                                  +---+---+-----> camera_capture
```

- `camera_gen_regs.sv`: AXI4-Lite, shadow config, commands, status reads.
- `camera_gen_control.sv`: config validation, snapshot, run, cursor and stats.
- `camera_gen_timing.sv`: one-beat-per-clock maximum rate fractional divider.
- `camera_gen_pattern.sv`: stateless deterministic word.
- `camera_gen_trigger.sv`: trigger schedule and ext pulse stretcher.
- `camera_test_gen.sv`: connects modules, drives 64-bit timestamp.
- `camera_test_gen_bd.v`: Verilog-2001 Module Reference adapter for Vivado 2023.1.

No FIFO or BRAM is used by the generator; output TVALID is freely driven at each clock. The camera_capture core is not modified.

`integration/camera_capture_bd.v` is a **separate example adapter for the Aragatz project** that replaces the earlier combined `capture_demo_bd` source. Copy it to the Aragatz source tree or maintain it in its own Git repository. Ensure it is compiled **only once** (don't keep the older combined adapter as a BD instance).
