# RISC-V SoC with Convolution and Matrix Accelerators, DMA and AXI Interconnect

SystemVerilog SoC built around a 5-stage pipelined RV32I CPU, with a 3x3 convolution accelerator,
an 8x8 systolic-array matrix accelerator, an AXI4 DMA engine, a 64-bit timer and an interrupt
controller. The CPU core was also taken from RTL to a routed layout and GDSII with Synopsys Design Compiler
and IC Compiler on the Nangate 45 nm library.

![Routed layout](docs/images/layout_routed.png)

## Architecture

```
            APB (CPU configures IPs)
   +--------------+---------------+--------------+------------+------------+
   |              |               |              |            |            |
+--+-------+  +---v--------+  +---v--------+  +--v-----+  +---v----+  +----v-----+
| RV32I    |  | Conv 3x3   |  | Matrix 8x8 |  |  DMA   |  | Timer  |  | IRQ CSR  |
| pipeline |  | accel      |  | systolic   |  |        |  | 64-bit |  |          |
| TAGE     |  +-----^------+  +--^------^--+  +---+----+  +--------+  +----+-----+
+----+-----+        |            |      |         | AXI4 master            | irq
     |              |   AXI s3   | s1   | s2      |                        v (to CPU)
+----v-------+   +--+------------+------+---------v--+
| DMEM 4 KiB |<--+  AXI router 1-to-4, DECERR on    |
| 2 ports    | s0|  unmapped addresses              |
+------------+   +----------------------------------+
```

| Block | Description |
|---|---|
| CPU | RV32I, 5-stage pipeline (IF/ID/EX/MEM/WB), forwarding and load-use stall, TAGE branch predictor (BTB, tagged tables, global history), level-triggered interrupts taken in EX with programmable MTVEC and EPC |
| Bus | APB for CPU register access; AXI4 for data movement through a 1-to-4 router that locks the slave for a whole burst and returns DECERR for unmapped addresses |
| DMEM | 4 KiB, dual-port: CPU port and AXI port, so the CPU and DMA share the same data |
| Conv accelerator | 3x3 2-D convolution, u8 pixels, s8 kernel, s32 output, FSMD core with one multiplier, 4-bank image RAM so DMA can write 4 pixels per cycle |
| Matrix accelerator | 8x8 output-stationary systolic array, 8-bit unsigned inputs, 32-bit accumulators |
| DMA | AXI4 master, INCR bursts up to 16 beats, busy/done/error status, interrupt |
| Timer | 64-bit counter with compare and interrupt |
| IRQ CSR | EPC, MIE, MTVEC, MIP (DMA, conv, matrix, timer) |

### CPU pipeline with TAGE branch predictor

![CPU pipeline](docs/images/cpu_pipeline_tage.png)

### Matrix accelerator

Each processing element of the 8x8 output-stationary array is built around this multiplier and
accumulates into a 32-bit register; A flows along rows and B along columns.

![PE multiplier](docs/images/pe_multiplier.png)

### Convolution accelerator

![Conv datapath](docs/images/conv_datapath.png)
![Conv FSMD](docs/images/conv_fsmd.png)

## Memory map (CPU side)

| Address | Block |
|---|---|
| 0x0000_0000 - 0x0000_0FFF | DMEM 4 KiB |
| 0x4000_0000 / 0x4000_0004 | GPIO_IN / LED_OUT |
| 0x4000_0200 - 0x4000_0228 | Conv accelerator registers |
| 0x4000_1000 | DMA: SRC, DST, LEN, CTRL, STATUS, IER |
| 0x2001_0000 | Matrix accelerator: CTRL, K_LEN, STATUS, RD_ADDR, RD_DATA, IER |
| 0x3000_0000 | Timer |
| 0x5000_0000 | IRQ: EPC, MIE, MTVEC, MIP |

DMA side (AXI): DMEM at 0x0000_0000, matrix A/B/C buffers at 0x2000_0000 / 0x2000_2000 / 0x2000_4000,
conv image/kernel/output buffers at 0x2002_0000 / 0x2002_0400 / 0x2002_0800.

## Directory structure

```
soc/src/        RTL (cpu, bus, mem, conv, mat, dma, timer, soc)
soc/tb/         testbench
soc/testcase/   test configurations
soc/sw/         RISC-V assembly programs and hex images
soc/data, ref/  input data, golden outputs
soc/sim/        ModelSim makefile and file lists
asic_flow/      Synopsys flow for the CPU core (Design Compiler, IC Compiler)
```

## Simulation (ModelSim)

```sh
cd soc/sim
make all TESTNAME=t3_16x16_sharpen_dma
make integ      # isa_chk gpio_chk mmio_chk soc_chk
make regress    # all application tests
```

Results: integration tests 4/4 PASS, application tests 18/18 PASS (every output pixel and matrix element
compared against golden data). ISA test on the pipelined CPU: 6043 cycles, 5382 instructions, IPC 0.89.

| Test | Mode | Compute cycles | End-to-end cycles | CPU writes to IP | Result |
|---|---|---:|---:|---:|---|
| t0_8x8_blur | CPU over MMIO | 408 | 1210 | 185 | PASS |
| t0_8x8_blur_dma | DMA | 408 | 611 | 18 | PASS |
| t3_16x16_sharpen | CPU over MMIO | 2168 | 5434 | 729 | PASS |
| t3_16x16_sharpen_dma | DMA | 2168 | 2827 | 18 | PASS |
| t6_12x10_extreme | CPU over MMIO | 892 | 2394 | 341 | PASS |
| t6_12x10_extreme_dma | DMA | 892 | 1223 | 18 | PASS |
| mm0_rand | Matrix 8x8 with DMA | 106 | 395 | 17 | PASS |
| soc_irq_demo | Conv 16x16 and matrix 8x8 in parallel, interrupt driven | - | 2960 | 34 | PASS |

- DMA reduces end-to-end latency by about 1.9x for a 16x16 convolution (5434 to 2827 cycles) and CPU
  writes to the accelerator from 729 to 18.
- In `soc_irq_demo`, the convolution and matrix jobs finish in 2960 cycles with no status polling;
  the whole sequence is driven by interrupt service routines while the CPU runs other work.

## ASIC flow for the CPU core

Top: `cpu_core` (pipelined CPU with instruction and data memories outside the core, smaller branch
predictor tables for synthesis). Library: Nangate 45 nm Open Cell Library. Tools: Synopsys L-2016.03-SP1.
Scripts are in `asic_flow/` (`setup.tcl` and `constraints.tcl` are shared by both steps).

### Synthesis (Design Compiler)

| Item | Result |
|---|---|
| Clock period | 10 ns (100 MHz) |
| Setup | WNS 0, TNS 0, 0 violating paths; critical path 5.67 ns, slack +4.20 ns |
| Hold (ideal clock) | 39 small violations (total 0.02 ns), fixed after CTS |
| Cell area | 34,646 um^2 (combinational 15,426, sequential 19,220) |
| Cell count | 16,677 (13,065 combinational, 3,612 sequential), 0 macros |
| Power | 3.32 mW dynamic, 0.64 mW leakage |
| Max transition / capacitance violations | 0 / 0 |

![DC QoR](docs/images/dc_qor.png)

### Physical design (IC Compiler)

Floorplan with VDD/VSS power ring and straps, placement, clock tree synthesis (hold fixed with the
real clock tree), global and detail routing, then DEF and GDSII export. The CEL/netlist consistency
check passed and the final design has 22,222 nets.

![Layout in IC Compiler](docs/images/layout_icc_window.png)
![GDSII export](docs/images/icc_gds_export.png)

## Earlier version on FPGA

The first version of this project used a single-cycle RV32I CPU. GPIO demo of that version on a DE2 board:

![DE2 demo](docs/images/de2_demo.jpg)

## Tools

ModelSim, Quartus (DE2 FPGA), Synopsys Design Compiler, IC Compiler.
