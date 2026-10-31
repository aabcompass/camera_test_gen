# Aragatz BD integration (Vivado 2023.1)

## Source ownership

- `aragatz/ip_repo/camera_test_gen` is an independent Git repository for generator RTL, tests and scripts.
- `aragatz/ip_repo/camera_capture` stays unchanged.
- The Aragatz top-level BD owns its Zynq PS7 settings, AXI interconnect, DDR assignments, address map, and input/output connections.

## Replace the earlier combined demonstration block

The first demonstration `capture_demo_bd` contains the **old hardwired** `test_camera_stream_gen`. For two independent blocks, DO NOT leave this combined instance connected. Instead:

1. Add all `rtl/*.sv` plus `rtl/camera_test_gen_bd.v` as referenced sources (no copying), using **Add Module** to BD for `camera_test_gen_bd`.
2. Add `integration/camera_capture_bd.v` to **Aragatz** source tree (or implement equivalent wrapper), along with the verified camera_capture RTL. Add `camera_capture_bd` as a Module Reference.
3. Attach both S_AXI4-Lite interfaces to PS `M_AXI_GP0` through AXI Interconnect/SmartConnect. Give each an individual nonoverlapping AXI address assignment. Check address editor.
4. Connect generator `M_AXIS TDATA/TVALID/TLAST` to capture `camera_data/camera_valid/camera_last` respectively; generator `M_AXIS_TRG TDATA/TVALID` to `trigger_data/trigger_valid`; connect `ext_trig` and `timestamp`.
5. Connect `camera_capture_bd/M_AXI` directly to PS `S_AXI_HP0` in AXI3 64-bit mode as before, with all required AXI signals wired. **Don't** connect the generator to the DDR AXI master.
6. Clock both IP blocks, interconnect and HP0 interface coherently at 200 MHz; reset is **active-high synchronous** for these RTL modules. Use proper PS peripheral reset conversion and do not assume PS `FCLK_RESET0_N` is active high.
7. Configure Zynq using your board preset for DDR/MIO, run `Validate Design`, synth, implementation, and check routed timing.

NOTE: `camera_capture_bd.v` exposes plain camera inputs (not AXIS interfaces) to preserve the camera's no-backpressure contract. Depending on Vivado's auto-bundling, manually connect individual `M_AXIS_*` signals if the interface pin cannot directly join discrete pins. Do **not** connect the generator to an AXI Stream switch that expects TREADY handshakes.

## Minimal driver example (bare metal / pseudocode)

```c
#define CTG_BASE  /* address from BD Address Editor */
#define WR(off,val) Xil_Out32(CTG_BASE + (off), (val))
#define RD(off)     Xil_In32(CTG_BASE + (off))
WR(0x00, 4); // clear diagnostics
WR(0x0c, 96); WR(0x10, 24); WR(0x14, 125);
WR(0x20, 1); WR(0x24, 128); WR(0x28, 128); WR(0x2c, 47);
// Configure camera_capture START and reserve DDR first.
WR(0x00, 1); // start test generator
// Stop capture appropriately and verify DDR before stopping the generator.
```

DDR addresses must refer to memory reserved for the hardware writer; Linux cache maintenance or bare-metal cache invalidation are needed before CPU-side DDR verification.
