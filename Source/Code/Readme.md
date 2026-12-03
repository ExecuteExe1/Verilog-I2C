# Task 1: Four-Digit Seven-Segment Display

This task implements a multiplexed four-digit seven-segment display using Verilog. The design has a decoder that converts each 4-bit character into active-low segment signals, and a display driver that cycles through the four digits.

## Modules

- **`led_decoder.v`** — Decodes the digits 0–9, a dash (`4'b1010`), and `F` (`4'b1111`). Other inputs display as blank.
- **`display_driver.v`** — Selects one character at a time, drives the corresponding digit-select signal, and connects the decoder to the segment outputs. The decimal point is kept off.
- **`tb_display.v`** — Generates a 100 MHz clock, applies reset, and changes the four-character display value every 700 ns.

## Display Order and Signals

`char3` is the leftmost digit and `char0` is the rightmost. The digit-select outputs (`an0`–`an3`) and segment outputs are active-low. The decoder’s segment bus uses the order `{g,f,e,d,c,b,a}`.

The testbench applies these patterns:

- `-194`
- `  10`
- `- 32`
- `FFFF`

## Running the Testbench in Questa

From the directory containing the three Verilog files, enter these commands in the Questa Transcript:

```tcl
vlib work
vlog -2002 led_decoder.v display_driver.v tb_display.v
vsim -voptargs=+acc work.tb_display
add wave -r sim:/tb_display/*
run -all
wave zoom full
