# LED Dimmer on FPGA

A PWM LED dimmer in VHDL for the Xilinx ZedBoard: an 8-bit counter is the carrier, a comparator turns an 8-bit brightness into a duty cycle of `refrn/256`. Built in Vivado 2018.2 at ESTEI (Graduate School of Engineering); refreshed in 2026 so it simulates with open-source GHDL and checks itself.

[![CI](https://github.com/guilyx/led-dimmer/actions/workflows/ci.yml/badge.svg)](https://github.com/guilyx/led-dimmer/actions/workflows/ci.yml)
[![VHDL](https://img.shields.io/badge/VHDL-93%20%7C%202008-8b95f0?style=flat)](sim/run.sh)
[![Simulator: GHDL](https://img.shields.io/badge/sim-GHDL-8b95f0?style=flat)](https://github.com/ghdl/ghdl)
[![License: BSD-2](https://img.shields.io/badge/license-BSD--2-8b95f0?style=flat)](LICENSE)

![gradateur_tb waveform rendered from GHDL's VCD: the 8-bit sawtooth carrier, the brightness reference stepping 64, 128, 200, 255, and the PWM output getting wider](docs/gradateur_tb_wave.png)

## Learn from this project

**[docs/LEARNING.md](docs/LEARNING.md)**: PWM, clock dividers vs clock enables (and why a divided clock is a classic FPGA mistake), `numeric_std`, resets, self-checking testbenches and XDC constraints, with flashcards and FPGA interview questions.

## How it works

```
            ┌──────────────┐  modulant (0..255, sawtooth)  ┌─────────────┐
clk ──────► │ compteur8bits├──────────────────────────────►│ comparateur ├──► MLI (PWM) ──► LED
            └──────────────┘                     refrn ───►│  modulant < │
                                                 (0..255)  │    refrn    │
                                                           └─────────────┘
```

One PWM period is 256 clock cycles: 390.625 kHz from the ZedBoard's 100 MHz clock, far too fast for the eye to see flicker. The LED looks `refrn/256` bright.

| File | What it is |
| :--- | :--- |
| `sources_1/new/gradateur.vhd` | Dimmer top: counter + comparator |
| `sources_1/new/compteur8bits.vhd` | 8-bit up/down counter (the carrier) |
| `sources_1/new/comparateur.vhd` | `MLI = '1'` while `modulant < refrn` |
| `N_divider.vhd` | Divide-by-N: one-cycle `tick` enable and a registered `clk_div` |
| `constrs_1/new/compteur8bits_cnstr.xdc` | ZedBoard pins + 100 MHz clock for `compteur8bits` as top |
| `sim_1/new/*_tb.vhd` | Self-checking testbenches |
| `sources_1/bd/design_1/design_1.bd` | Empty Vivado block design (kept as it was) |

## Simulate it

You need [GHDL](https://github.com/ghdl/ghdl) (`sudo apt-get install ghdl`).

```bash
sim/run.sh                  # analyse everything, run all testbenches (VHDL-93)
sim/run.sh --std=08         # same in VHDL-2008
TBS=gradateur_tb sim/run.sh --waves    # also write build/gradateur_tb.vcd
python3 tools/vcd2png.py build/gradateur_tb.vcd wave.png \
  --signals "~modulants+refrn,mli" --start 78 --end 92 --unit us
```

| Testbench | Checks |
| :--- | :--- |
| `compteur8bits_tb` | Reset, 300 steps up through 255 → 0, 300 down through 0 → 255, async reset |
| `N_divider_tb` | N = 2, 7, 10: tick every N cycles, `clk_div` period N and low for N/2 |
| `gradateur_tb` | Comparator on all 65,536 input pairs; duty = 0, 1, 64, 128, 200, 255 out of 256, up and down |

![N_divider_tb waveform: one-cycle tick and registered clk_div for N = 7 and N = 10](docs/N_divider_tb_wave.png)

## On the board

Software: Vivado 2018.2. Hardware: Xilinx ZedBoard (Zynq-7020). Add `sources_1`, `constrs_1` and `sim_1` to a Vivado project. The XDC in this repo is written for `compteur8bits` as top. `gradateur` needs its own pins for `refrn` (switches, say) and `MLI` (an LED).

## License

[BSD 2-Clause](LICENSE)
