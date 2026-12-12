# AES

Hardware and software implementation of the AES block cipher (encryption and decryption in ECB mode)
according to FIPS 197, in SystemVerilog and C++. Both are checked against
random test vectors computed by OpenSSL.

## Repository layout

```
aes/
├── Makefile              entry point for tests, run `make help` for help
├── README.md
├── rtl/aes.sv            the synthesizable core
├── tb/aes_tb.sv          testbench
├── cpp/                  software implementation: aes.cpp, aes.h, main.cpp
├── scripts/generate.sh   writes the test vectors with OpenSSL
├── fpga/
│   ├── run.sh, run.ps1   FPGA implementation from Linux or WSL bash, or Windows PowerShell
│   ├── config.tcl        sources, variants and clock
│   ├── rtl/top.sv        registers around the core for the measurement
│   ├── vivado/           Digilent Nexys 4
│   └── quartus/          Terasic DE23-Lite
└── build/                everything generated (ignored by git)
```

## Quick start

Needs GNU make, a C++ compiler, OpenSSL, xxd and Verilator 5.

```console
git clone https://github.com/taneroksuz/aes.git
cd aes
make                  # new test vectors, then test the C++ code and the RTL
```

| Target | Action |
|:-------|:-------|
| `all` | `generate`, `run` and `simulate` (default) |
| `generate` | write new random test vectors: key, plaintext and ciphertext |
| `compile` | compile the C++ implementation |
| `run` | check the C++ implementation against the test vectors |
| `simulate` | check the RTL against the test vectors with Verilator |
| `clean` | remove `build/` |

| Variable | Default | Meaning |
|:---------|:--------|:--------|
| `KEY_BITS` | `256` | key size: `128`, `192` or `256` |
| `PLAINTEXT_BYTES` | `1024` | size of the plaintext, multiple of 16, at most 4096 |
| `DUMP` | `0` | `1` writes the waveform `aes_tb.vcd` |

```console
make KEY_BITS=128 PLAINTEXT_BYTES=64    # AES-128, 4 blocks
make simulate DUMP=1
```

The test vectors and the waveform are in `build/vectors/<key bits>-<plaintext bytes>/`.
`run` and `simulate` keep existing test vectors, only rebuild what has changed
and fail when a result is wrong. Tool commands can be overridden, e.g.
`make simulate VERILATOR=/opt/verilator/bin/verilator`.

## Hardware implementation

`rtl/aes.sv` is a finite state machine that computes one round per clock cycle.
The whole key schedule is expanded combinationally in the cycle of `start`, so a
new key costs no extra cycles, but this path limits the clock frequency.

| | AES-128 | AES-192 | AES-256 |
|:--|--:|--:|--:|
| `KEY_BITS` | 128 | 192 | 256 |
| Clock cycles per 16-byte block | 11 | 13 | 15 |

| Port | Direction | Width | Description |
|:-----|:----------|:------|:------------|
| `clk` | in | 1 | clock, rising edge |
| `rst` | in | 1 | synchronous reset, active low |
| `start` | in | 1 | starts a block, the inputs are read in this cycle |
| `encrypt` | in | 1 | `1` encrypts, `0` decrypts |
| `key_in` | in | `KEY_BITS` | key, first byte in the most significant bits |
| `data_in` | in | 128 | input block, first byte in the most significant bits |
| `data_out` | out | 128 | output block, valid while `ready` is `1` |
| `ready` | out | 1 | `1` for one cycle when the block is finished |

## FPGA resources

Resources of the core alone after place and route with a clock constraint of
15 MHz, which all variants meet on both boards.

### Digilent Nexys 4

Xilinx Artix-7 xc7a100tcsg324-1, Vivado 2026.1:

| Resource | AES-128 | AES-192 | AES-256 | Device |
|:--|--:|--:|--:|--:|
| LUTs | 7,586 | 7,348 | 8,444 | 63,400 |
| Registers (FFs) | 1,571 | 1,839 | 2,101 | 126,800 |
| Slices | 2,168 | 2,070 | 2,382 | 15,850 |
| Block RAM (36 Kb tiles) | 16 | 16 | 16 | 135 |
| DSP48E1 | 0 | 0 | 0 | 240 |
| Worst setup slack | 14.952 ns | 21.578 ns | 13.361 ns | – |

### Terasic DE23-Lite

Altera Agilex 3 A3CZ135BB18AE7S, Quartus Prime Pro 26.3:

| Resource | AES-128 | AES-192 | AES-256 | Device |
|:--|--:|--:|--:|--:|
| ALMs | 14,085 | 13,931 | 15,000 | 45,800 |
| ALUTs | 15,783 | 15,932 | 16,890 | – |
| Registers | 1,739 | 1,926 | 2,243 | – |
| M20K blocks | 0 | 0 | 0 | 353 |
| DSP blocks | 0 | 0 | 0 | 184 |
| Worst setup slack | 44.679 ns | 48.604 ns | 13.223 ns | – |

An ALM holds up to two ALUTs and four registers, so ALMs and Xilinx LUTs cannot
be compared directly. Quartus also duplicates registers while routing, its count
is therefore higher than the number of registers in the RTL.

### Reproducing the results

```console
fpga/run.sh vivado                     # Linux or WSL bash, all variants
fpga/run.sh quartus 128                # only AES-128
```
```powershell
.\fpga\run.ps1 vivado                  # Windows PowerShell
.\fpga\run.ps1 quartus 128
```

Vivado or Quartus has to be on `PATH`; `VIVADO` and `QUARTUS_SH` override the
commands. On WSL, `run.sh` uses the Windows installation when there is no Linux
one. If PowerShell refuses to run scripts, use
`powershell -ExecutionPolicy Bypass -File fpga\run.ps1 vivado`.

The table is printed at the end and written with the reports to
`build/fpga/<tool>/`, or to `FPGA_BUILD` when it is set. The Windows tools cannot
keep their projects on the WSL share, so for a checkout there they go to
`%LOCALAPPDATA%\aes\fpga\<tool>\`.

The ports of the core are wider than the packages of the boards. Therefore
`fpga/rtl/top.sv` shifts the inputs in and the result out serially; its registers
are not part of the tables. The flow measures the core and has no pin
assignments, it does not write a bitstream.

## License

See [LICENSE](LICENSE).
