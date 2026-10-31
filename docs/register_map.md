# camera_test_gen V1 register map (AXI4-Lite, 32 bit)

All offsets relative to generator base address. Little-endian, 32-bit-aligned.
**R/W configuration is shadowed at START** unless explicitly noted. `COMMAND` bits are write-one pulses.

| Offset | Name | R/W | Reset | Description |
| --- | --- | --- | --- | --- |
| `0x00` | COMMAND | W1P | 0 | bit0 START; bit1 STOP (wins over START); bit2 CLEAR_STATS |
| `0x04` | PAUSE | R/W | 0 | bit0 live pause; freezes output and rate phase while running |
| `0x08` | MODE | R/W | 0 | 0 counter, 1 constant |
| `0x0C` | FRAME_WORDS | R/W | 96 | 1..65535 words per frame |
| `0x10` | RATE_NUM | R/W | 24 | 1..65535 |
| `0x14` | RATE_DEN | R/W | 125 | 1..65535; NUM<=DEN |
| `0x18` | CONSTANT_LO | R/W | 0 | Data bits 31:0 |
| `0x1C` | CONSTANT_HI | R/W | 0 | Data bits 63:32 |
| `0x20` | TRIG_MODE | R/W | 1 | bit0 algorithmic, bit1 external, remaining bits zero |
| `0x24` | TRIG_FIRST_FRAME | R/W | 128 | First frame index (0-based) |
| `0x28` | TRIG_PERIOD_FRAMES | R/W | 128 | 0 one-shot; else repeat every N frames |
| `0x2C` | TRIG_WORD | R/W | 0 | 0-based word position, < FRAME_WORDS |
| `0x30` | EXT_WIDTH | R/W | 4 | External pulse length in 200 MHz cycles, 1..255 |
| `0x34` | STATUS | R | 0 | bit0 RUNNING; bit1 PAUSED; bit2 CFG_ERROR sticky; bit3 START_BUSY sticky |
| `0x38` | FRAME_INDEX | R | 0 | Index of current/next generated frame (resets on START) |
| `0x3C` | WORD_INDEX | R | 0 | Index of next word (resets on START) |
| `0x40` | WORDS_SENT | R | 0 | Count of emitted valid beats, modulo 2^32 |
| `0x44` | FRAMES_SENT | R | 0 | Count of completed frames (TLAST), modulo 2^32 |
| `0x48` | ALG_COUNT | R | 0 | Algorithmic trigger events, modulo 2^32 |
| `0x4C` | EXT_COUNT | R | 0 | External trigger requests, modulo 2^32 |
| `0x50` | LAST_TRIG_FRAME | R | 0 | Frame index of last trigger event |
| `0x54` | TIMESTAMP_LO | R | 0 | Free-running timestamp bits 31:0 |
| `0x58` | TIMESTAMP_HI | R | 0 | Free-running timestamp bits 63:32 |
| `0x5C` | VERSION | R | `0x00010000` | V1.0 |

Unknown or unaligned registers return SLVERR; writes to read-only offsets return SLVERR. WSTRB applies to writable registers. COMMAND only executes with byte strobe 0. CLEAR_STATS resets the five statistic registers and sticky error flags, not the frame position.

## Recommended first PS test

1. Write `0x04=0` (unpause), `FRAME_WORDS=96`, `RATE_NUM=24`, `RATE_DEN=125`, `MODE=0`.
2. Write `TRIG_MODE=1`, `TRIG_FIRST_FRAME=128`, `TRIG_PERIOD_FRAMES=128`, `TRIG_WORD=47`.
3. Configure and START `camera_capture` first, allow its prehistory to fill.
4. Write COMMAND=START in generator. For deterministic prehistory, initialize generator and capture in a controlled order (the PS can also choose a later trigger frame).
5. Wait for capture completion and validate DDR frames and preamble. On stop, stop `camera_capture` first, then COMMAND=STOP in generator.
