# Learning notes: led-dimmer

A 2018 engineering-school lab (ESTEI) on a Xilinx ZedBoard: dim an LED by pulse-width modulation, built from a counter and a comparator in Vivado. It is small enough to read in five minutes and it contains four textbook FPGA lessons: PWM, clock division, mixing arithmetic libraries, and constraints. After reading, you'll know how a hardware PWM works and why `N_divider`'s original output should never have been used as a clock.

## Concept map

```mermaid
flowchart LR
  CLK[100 MHz clk] --> CNT[compteur8bits: sawtooth 0..255]
  CNT -->|modulant| CMP[comparateur: modulant &lt; refrn]
  REF[refrn: brightness] --> CMP
  CMP -->|MLI| LED[LED, duty = refrn/256]
  CLK --> DIV[N_divider]
  DIV -->|tick: clock enable| GOOD[same clock domain]
  DIV -.->|clk_div as a clock| BAD[new clock domain: avoid]
```

- **PWM**: a counter as carrier plus a comparator. [`compteur8bits.vhd`](../sources_1/new/compteur8bits.vhd#L24-L35), [`comparateur.vhd`](../sources_1/new/comparateur.vhd#L24), wired in [`gradateur.vhd`](../sources_1/new/gradateur.vhd#L25-L28).
- **Clock division vs clock enables**: [`N_divider.vhd`](../N_divider.vhd#L31-L44) gives both a one-cycle `tick` and a registered `clk_div`.
- **Synchronous design and reset**: every register is on `clk` with an asynchronous active-high reset (`reset`, `RAZ`).
- **`numeric_std` arithmetic**: `unsigned` counter, explicit unsigned compare.
- **Self-checking testbenches**: [`sim_1/new/`](../sim_1/new), run by [`sim/run.sh`](../sim/run.sh).
- **Constraints (XDC)**: pins, I/O standards and the clock in [`compteur8bits_cnstr.xdc`](../constrs_1/new/compteur8bits_cnstr.xdc).

## What the 2018 code got wrong

| Bug | Where | Why it matters |
| :--- | :--- | :--- |
| Counted `0..N` with `N := 7` | `N_divider.vhd` | Period of N+1 = 8 cycles, not 7: the classic off-by-one. |
| `clk_div <= '0' when count < N/2` | `N_divider.vhd` | Decoded combinationally from the counter: glitches, and 3/8 low, 5/8 high, not a square wave. Now registered. |
| `numeric_std` + `std_logic_arith` + `std_logic_signed` | `compteur8bits.vhd`, its testbench | Both families declare `UNSIGNED`/`SIGNED`, so using those names is ambiguous; `std_logic_signed` makes `+` and `<` on plain vectors *signed*; GHDL only accepts the non-IEEE ones with `-fsynopsys`. |
| `modulant < refrn` on raw `std_logic_vector` | `comparateur.vhd` | Worked only by luck (see flashcard). Now `unsigned(...) < unsigned(...)`. |
| Clock period 100 ms, stimulus in ns, `StopClock <= False` | `compteur8bits_tb.vhd` | No rising edge during the stimulus, and the simulation never ended. |
| No `create_clock` | XDC | Vivado had no timing target. |

**Open questions (not changed):**
- The XDC maps `S[7]..S[1]` to T22, T21, U22, U21, V22, W22, U19 and `S[0]` to Y11. From memory of the ZedBoard docs, T22 is LD0 (so the order is reversed) and LD7 is U14, while Y11 is a Pmod (JA) pin. Check against Digilent's ZedBoard master XDC before reusing it.
- As constrained, `compteur8bits` runs straight from the 100 MHz clock, so its bits toggle at 390 kHz and faster: all eight LEDs would look about half lit. The lab presumably slowed the clock with `N_divider` (generic `N` set much larger); the repo doesn't record how. Exercise 1 below does it properly.

## Flashcards

<details>
<summary><b>Q:</b> What is PWM, and what sets the brightness here?</summary>

**A:** Pulse-width modulation: a fixed-frequency square wave whose *high time* varies. The LED integrates it (and so does your eye), so average brightness follows the duty cycle. Here duty = `refrn / 256`: `MLI` is high while the 0..255 counter is below `refrn` (`comparateur.vhd`).
</details>

<details>
<summary><b>Q:</b> What is the PWM frequency on the ZedBoard, and is it too high or too low?</summary>

**A:** 100 MHz / 256 = 390.625 kHz. Far above flicker (≈100 Hz is enough), so it's fine for an LED. For a motor driver or an LED driver chip it could be too fast (switching losses, slow transistors); then you'd add a prescaler enable from `N_divider`'s `tick`.
</details>

<details>
<summary><b>Q:</b> Why can this PWM never be 100 % on?</summary>

**A:** `refrn` maxes at 255 and `MLI = '1'` only while `modulant < refrn`, so at most 255 of 256 cycles are high (`gradateur_tb` checks exactly that). Fix: a 9-bit `refrn`, or force `MLI = '1'` when `refrn = 255`.
</details>

<details>
<summary><b>Q:</b> Does counting down (<code>decompt = '1'</code>) change the duty cycle?</summary>

**A:** No: the counter still visits each value 0..255 once per period, so `refrn` of them are below `refrn`. Only the pulse moves to the end of the period. `gradateur_tb` checks every duty value in both directions.
</details>

<details>
<summary><b>Q:</b> Why is using <code>clk_div</code> as the clock of other flip-flops a classic FPGA mistake?</summary>

**A:** It comes out of a flip-flop, not a clock pin, so it doesn't use the low-skew global clock network, it's delayed relative to `clk`, and every signal between the two becomes a clock-domain crossing. Timing analysis gets hard and bugs appear only on hardware. Keep one clock and use `tick` as an *enable*: `if rising_edge(clk) then if tick = '1' then …`.
</details>

<details>
<summary><b>Q:</b> Spot the bug: <code>signal count : integer range 0 to N;</code> … <code>if count &lt; N then count &lt;= count + 1; else count &lt;= 0;</code></summary>

**A:** The counter visits 0, 1, …, N: that's N+1 states, so it divides by N+1. A divide-by-N counts 0..N-1 and wraps at `N - 1` (`N_divider.vhd` line 33). Put the counter back to `0..N` and `N_divider_tb` fails with 336 errors.
</details>

<details>
<summary><b>Q:</b> Why is <code>clk_div</code> now assigned inside the clocked process instead of <code>clk_div &lt;= '0' when count &lt; N/2 else '1'</code>?</summary>

**A:** A compare on a multi-bit counter is combinational logic: while the counter bits change, the output can glitch for a few hundred picoseconds. Harmless on an LED, fatal if anything uses it as a clock. Registering it makes it change only on `clk` edges. The registered version compares the *next* count so it stays aligned (line 40).
</details>

<details>
<summary><b>Q:</b> Why not mix <code>numeric_std</code> with <code>std_logic_arith</code> / <code>std_logic_signed</code>?</summary>

**A:** `numeric_std` is the IEEE standard. `std_logic_arith`/`std_logic_signed` are old Synopsys packages that sit in the `ieee` library but aren't IEEE. Both declare `UNSIGNED` and `SIGNED`, so the names become ambiguous, and `std_logic_signed` makes plain vectors behave as signed. GHDL only accepts them with `-fsynopsys`. Use `numeric_std` only and convert explicitly: `unsigned(v)`, `std_logic_vector(u)`, `to_integer(u)`.
</details>

<details>
<summary><b>Q:</b> The old <code>comparateur</code> did <code>modulant &lt; refrn</code> on two <code>std_logic_vector</code>s with only <code>std_logic_1164</code>. Did it work?</summary>

**A:** Yes, by luck. Without an arithmetic package, `<` on arrays is a left-to-right "dictionary" compare of enumeration values, and `'0' < '1'`. For two vectors of the *same length* that matches unsigned order. With different lengths it doesn't (`"1" < "01"` is false, though both are 1), and with `std_logic_signed` in scope `"10000000"` becomes -128. `gradateur_tb` now checks all 65,536 pairs.
</details>

<details>
<summary><b>Q:</b> What does an XDC file hold, and what was missing here?</summary>

**A:** Xilinx Design Constraints (Tcl): physical ones like `PACKAGE_PIN` and `IOSTANDARD`, and timing ones like `create_clock`, `set_input_delay`, `set_false_path`. The 2018 file placed the pins but never declared the clock, so Vivado didn't know `clk` was 100 MHz. Now: `create_clock -period 10.000 -name clk [get_ports clk]`.
</details>

<details>
<summary><b>Q:</b> Why does the XDC set the I/O standard per bank (LVCMOS33 for 13 and 33, LVCMOS18 for 34 and 35)?</summary>

**A:** All pins in one bank share a supply voltage (VCCO), fixed by the board. The I/O standard must match it or Vivado refuses to write a bitstream. The comments in the file note that on the ZedBoard banks 13 and 33 are 3.3 V, and 34 and 35 default to 1.8 V.
</details>

<details>
<summary><b>Q:</b> The 2018 testbench used a 100 ms clock with stimulus every few hundred ns. What did it show?</summary>

**A:** Nothing useful: the first rising edge came at 50 ms, long after all the stimulus, and `StopClock <= False` never stopped the clock, so the simulation ran forever. The rewritten `compteur8bits_tb` uses a 10 ns clock, compares `S` to a model after each edge, and ends with PASS/FAIL.
</details>

<details>
<summary><b>Q:</b> What makes a testbench "self-checking", and why does it matter for CI?</summary>

**A:** It computes what the design should do and `assert`s it, then reports `PASS` or fails with `severity failure`. GHDL then exits non-zero, so GitHub Actions turns red on its own. A waveform-only testbench needs a human to look at it every time.
</details>

<details>
<summary><b>Q:</b> In <code>N_divider_tb</code>, why does each checker's <code>errors</code> port default to 1?</summary>

**A:** So a checker that never finishes counts as a failure. An early version raced: the top read the results in the same time step the checkers were writing them, and only "passed" because the default was 0. Testbenches need tests too.
</details>

<details>
<summary><b>Q (FPGA interview):</b> Generate a 1 kHz PWM with 1 % resolution from 100 MHz. Sizes?</summary>

**A:** 100 steps per period → step rate 100 kHz → an enable every 1000 cycles (a 0..999 prescaler), and a 0..99 counter (7 bits) compared with the duty value. Same structure as `gradateur`, plus a `tick` from `N_divider` with `N => 1000` as the counter's enable.
</details>

<details>
<summary><b>Q (FPGA interview):</b> Your LED dimmer flickers when you change <code>refrn</code> mid-period. Why, and the fix?</summary>

**A:** Changing the compare value mid-period can make one period's pulse too long or too short (or even give two edges). Fix it like microcontroller timers do: double-buffer `refrn` and load the shadow register only when the counter wraps (at `tick` or when `modulant = 255`).
</details>

## Try it yourself

1. **Make the counter visible on the LEDs.** Slow `compteur8bits` to about 4 Hz without a second clock.
   <details><summary>Hint</summary>Add an enable to the counter, instantiate `N_divider` with `N => 25_000_000`, and connect `tick` to the enable. Keep `clk` everywhere.</details>
2. **Allow 100 % brightness.**
   <details><summary>Hint</summary>Either `MLI <= '1' when refrn = x"FF"`, or a 9-bit reference. Update the `255` case in `gradateur_tb`.</details>
3. **Breathing LED.** Make brightness rise and fall by itself.
   <details><summary>Hint</summary>A second counter, enabled every ~4 ms by `N_divider`'s `tick`, drives `refrn` up then down. Brightness looks more linear if you square the value (gamma).</details>
4. **Glitch-free duty updates.** Double-buffer `refrn` (see the interview card) and write a test that changes `refrn` mid-period.
5. **Debounce the switches.** Add a 2-flop synchronizer and a debouncer on `decompt` and `reset`.
   <details><summary>Hint</summary>See `sync2.vhd` and `debounce.vhd` in [guilyx/scoreboard-fpga](https://github.com/guilyx/scoreboard-fpga).</details>

## Go deeper

- Pong P. Chu, *FPGA Prototyping by VHDL Examples: Xilinx Spartan-3 Version* (Wiley, 2008): counters, PWM, LED time-multiplexing.
- AMD/Xilinx UG903, *Vivado Design Suite User Guide: Using Constraints*: XDC, `create_clock`, I/O standards.
- Digilent, *ZedBoard Hardware User's Guide* and the ZedBoard master XDC: the real pin map.
- David Harris and Sarah Harris, *Digital Design and Computer Architecture*, chapter 3 (sequential logic and timing).
- Clifford E. Cummings, *Clock Domain Crossing (CDC) Design & Verification Techniques Using SystemVerilog* (SNUG 2008): why one clock is easier than two.
- GHDL documentation: https://ghdl.github.io/ghdl/
