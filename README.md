# SPI Master — Verilog

An 8-bit, MSB-first SPI Master controller implemented in Verilog, supporting **SPI Mode 0** and full-duplex communication.

## Overview

This project implements a single-slave SPI Master using a 25 MHz FPGA reference clock.

| Parameter | Configuration |
|---|---|
| Protocol | SPI |
| SPI mode | Mode 0 (CPOL = 0, CPHA = 0) |
| Data width | 8 bits |
| Bit order | MSB first |
| FPGA reference clock | 25 MHz |
| SPI clock | 500 kHz |
| Half-period divider | 25 FPGA clock cycles |
| Chip select | Active-low |
| Reset | Synchronous, active-high |
| Communication | Full duplex |

The Master transmits one byte on MOSI while simultaneously receiving one byte on MISO. The first MOSI/MISO bit is available before the first rising SCLK edge. Data is sampled on rising edges and the transmit register advances on falling edges.

## Architecture

- **Clock divider:** produces an SCLK transition event every 25 rising edges of the 25 MHz system clock.
- **TX shift register:** loads an 8-bit word and transmits it MSB first on MOSI.
- **RX shift register:** collects serial MISO bits into a byte.
- **Bit counter:** tracks the eight received bits.
- **Control FSM:** sequences `IDLE`, `SETUP`, `TRANSFER`, and `FINISH`.
- **Status and output logic:** drives `cs_n`, `busy`, `done`, and `rx_data`.

All internal sequential logic uses the FPGA reference clock. The generated SCLK is an output signal; timing-enable events coordinate sampling and shifting.

## Interface

| Signal | Direction | Description |
|---|---|---|
| `clk` | Input | 25 MHz system clock |
| `rst` | Input | Synchronous active-high reset |
| `start` | Input | One-cycle transfer request, accepted while idle |
| `tx_data[7:0]` | Input | Byte to transmit |
| `miso` | Input | Serial data from the slave |
| `mosi` | Output | Serial data from the Master |
| `sclk` | Output | SPI clock |
| `cs_n` | Output | Active-low slave select |
| `rx_data[7:0]` | Output | Last completed received byte |
| `busy` | Output | High during setup and transfer |
| `done` | Output | One-system-clock completion pulse |

## Simulation

**Tool:** Xilinx ISE 14.7 ISim  
**Test:** One full-duplex Mode 0 transaction with a simulated SPI slave.

| Item | Value |
|---|---|
| Master transmit byte | `0xA5` |
| Simulated slave response | `0x3C` |
| Expected `rx_data` | `0x3C` |
| Result | **ALL TESTS PASSED** |
| Error count | 0 |

The self-checking testbench checks the transmitted MOSI bits, received byte, and final transaction status.

### ISim waveform

The original ISim screenshot was captured at its native 1920×969 resolution. It is being kept unchanged; the binary image still needs to be added at `simulation/spi_mode0_waveform.webp` for inline rendering.

## Synthesis

**Tool:** Xilinx ISE 14.7 XST  
**Target:** Spartan-6 `xc6slx9-2-tqg144`

| Resource / result | Synthesis result |
|---|---:|
| Slice registers | 36 / 11,440 |
| Slice LUTs | 50 / 5,720 |
| FSM inferred | 1 (4 states) |
| Synthesis errors | 0 |
| Synthesis warnings | 2 |

XST reported the same unconnected internal node (`rx_shift_reg_7`) during its synthesis passes. The node is not used by the external receive-byte construction and is eligible for optimisation. The warnings are retained in the raw report rather than hidden.

XST reported a minimum period estimate of **4.728 ns** (211.506 MHz). This is a synthesis estimate only, not post-place-and-route timing closure. See the selected XST report extract in [synthesis/xst_report.txt](synthesis/xst_report.txt); it is not the complete raw XST log.

## Repository structure

```text
SPI-Master-Verilog/
├── rtl/
│   └── spi_master.v
├── testbench/
│   └── spi_master_tb.v
├── simulation/
│   ├── test_results.txt
│   └── spi_mode0_waveform.webp
├── synthesis/
│   ├── synthesis_summary.md
│   └── xst_report.txt
├── .gitignore
└── README.md
```

## Scope and current limitations

- This version implements **SPI Mode 0 only**.
- Transfers are fixed at 8 bits and MSB first.
- The design targets one selected slave.
- The divider counter is 5 bits wide; the current default `CLKS_PER_HALF = 25` is supported (values up to 32 are representable by this counter).
- Verification and synthesis were performed in simulation/tool flow. Physical board-level SPI communication and post-route timing analysis have not been reported for this version.

## Future improvements

- Add CPOL/CPHA configuration for all four SPI modes.
- Generalise the data width and divider counter sizing.
- Add multi-slave chip-select support.
- Perform implementation and post-route timing analysis.

---
**Project focus:** RTL design, synchronous control, serial datapaths, FSM design, simulation, and FPGA synthesis.
