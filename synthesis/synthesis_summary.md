# XST Synthesis Summary

- Tool: Xilinx ISE 14.7 XST (P.20131013)
- Target: Spartan-6 `xc6slx9-2-tqg144`
- Top module: `spi_master`
- Parameter: `CLKS_PER_HALF = 25`

## Results

| Metric | Result |
|---|---:|
| Synthesis errors | 0 |
| Synthesis warnings | 2 |
| Slice registers | 36 / 11,440 |
| Slice LUTs | 50 / 5,720 |
| Inferred FSM | 1, four states |
| Estimated minimum period | 4.728 ns |
| Estimated maximum frequency | 211.506 MHz |

## Warnings

XST reports an unconnected sequential node named `rx_shift_reg_7` in both the standard and advanced synthesis passes. The design uses `rx_shift_reg[6:0]` plus the current MISO bit to form the completed output byte, so this top shift-register bit is not consumed by the output datapath and can be optimised away. The warnings are retained and disclosed rather than suppressed.

## Timing caveat

The 4.728 ns minimum period is an **XST synthesis estimate**. It is not a post-place-and-route timing result and should not be presented as timing closure. The raw report explicitly recommends using the TRACE report after place-and-route for accurate timing information.

See `xst_report.txt` for the complete report.
