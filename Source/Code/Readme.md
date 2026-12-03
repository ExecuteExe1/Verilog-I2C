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

```

# Task 2: I2C Master and Slave

This task implements an I2C write-only communication system in Verilog. The master sends a slave address, a register address, and one data byte. The slave checks the address, acknowledges valid messages, and stores received data in one of its two registers.

## Modules

- **`i2c_master.v`** — Sends the I2C address, register address, and data. It generates the SCL timing from the `CLK_HZ` and `I2C_HZ` parameters, checks the slave’s ACK/NACK response, and reports errors through `tx_error`.
- **`i2c_slave.v`** — Detects I2C START and STOP conditions, receives bytes, checks whether the address and register are valid, and stores data in register 0 or register 1.
- **`tb_i2c.v`** — Connects the master and slave, models bus pull-ups, sends five 16-bit test words, and checks that both bytes are stored in the correct registers.

## Data and Register Mapping

Each 16-bit test word is sent as two separate byte writes:

- The low byte is written to register 0.
- The high byte is written to register 1.

The slave exposes each 8-bit register as two 4-bit outputs:

- `char0` and `char1` provide the low and high nibbles of register 0.
- `char2` and `char3` provide the low and high nibbles of register 1.

The testbench uses the words `1234`, `ABCD`, `00FF`, `5A3C`, and `C0DE`. For example, after sending `1234`, register 0 should contain `34` and register 1 should contain `12`.

## I2C Bus and Timing

The testbench uses a 100 MHz system clock and configures SCL for 100 kHz. SDA and SCL are open-drain bus signals; `tri1` models the pull-up that makes a released bus line read high. The master and slave use an active-low asynchronous reset.

## Running the Testbench in Questa

From the directory containing the three Verilog files, enter these commands in the Questa Transcript:

```tcl
vlib work
vlog -2002 i2c_master.v i2c_slave.v tb_i2c.v
vsim -voptargs=+acc work.tb_i2c
add wave -r sim:/tb_i2c/*
run -all
```

# Task 3: I2C Temperature Display System

This task integrates the central device, I2C master, peripheral device, I2C slave, and seven-segment display into one system. The central device sends a 16-bit temperature code to the peripheral over I2C. The peripheral stores the two bytes and displays the four characters.

## Modules

- **`central_device.v`** — Latches the temperature code and slave address when `enable` is asserted. It sends the low byte to slave register 0 and the high byte to register 1.
- **`peripheral_device.v`** — Connects the I2C slave’s character outputs to the display driver.
- **`tb_system.v`** — Instantiates the central and peripheral devices, generates a 100 MHz clock, and verifies the displayed value by decoding the segment outputs back into characters.

The system also uses `i2c_master.v`, `i2c_slave.v`, `display_driver.v`, and `led_decoder.v` from the earlier tasks.

## Temperature Format

Temperature data is provided as four BCD nibbles. For negative values, the most significant nibble is `F`; for example, `16'hF723` represents −7.23 °C. Register 0 stores the low byte, and register 1 stores the high byte.

## Verification

The testbench checks six temperature codes:

- Fixed examples: `16'h2576` (25.76 °C) and `16'hF723` (−7.23 °C).
- Two random positive values from 00.00 °C to 99.99 °C.
- Two random negative values from −0.01 °C to −9.99 °C.

For each test, the testbench waits for the I2C transfers, captures all four multiplexed display digits, decodes them with `encode_7seg`, and compares the reconstructed code with `sense_in`. It prints a `PASS` or `FAIL` result.

## Timing and Reset

The system clock is 100 MHz, and the I2C clock is configured for 100 kHz. Reset is active-low. The testbench models the I2C pull-ups with `tri1` signals and starts each temperature test approximately 10 ms apart.

## Running the Testbench in Questa

From the directory containing the source files, enter these commands in the Questa Transcript:

```tcl
vlib work
vlog -sv led_decoder.v display_driver.v i2c_master.v i2c_slave.v central_device.v peripheral_device.v tb_system.v
vsim -voptargs=+acc work.tb_system
add wave -r sim:/tb_system/*
run -all
```
