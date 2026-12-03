# Verilog I2C Temperature Display System

A Verilog HDL project that transfers temperature data over an I2C bus and displays it on a multiplexed four-digit seven-segment display. The project includes an I2C master and slave, central and peripheral devices, and testbenches for module-level and system-level verification.

## Project Overview

The central device accepts a 16-bit temperature code and sends it to the peripheral device as two bytes over I2C. The peripheral stores the bytes in two registers and connects them to the display driver.

Temperature values use four BCD nibbles. For negative values, the most significant nibble is `F`; for example, `F723` represents −7.23 °C.

## Modules

| Module | Description |
|---|---|
| `led_decoder` | Converts a 4-bit character into seven-segment outputs. |
| `display_driver` | Multiplexes four characters across the display digits. |
| `i2c_master` | Sends the slave address, register address, and data byte over I2C. |
| `i2c_slave` | Receives I2C writes and stores data in two internal registers. |
| `central_device` | Latches the temperature input and sends its two bytes through the I2C master. |
| `peripheral_device` | Connects the I2C slave to the display driver. |

## System Operation

1. The central device latches `sense_in` and `slave_addr` when `enable` is asserted.
2. It writes the low byte of the temperature code to slave register 0.
3. It writes the high byte to slave register 1.
4. The peripheral’s display driver converts the stored nibbles into segment signals and scans the four digits.

The I2C bus uses SDA and SCL with pull-ups. The system clock is 100 MHz, and the I2C clock is configured for 100 kHz.

## Verification

The testbenches cover:

- Display-driver character sequences.
- Five 16-bit I2C writes, with checks that both bytes reach the correct slave registers.
- End-to-end display checks for positive and negative temperature codes, including randomized values.

The system testbench decodes the display’s segment outputs back into characters and compares the reconstructed 16-bit value with the original input.

## Running in Questa

Open Questa in the directory containing the Verilog files. Compile and run the complete system testbench with:

```tcl
vlib work
vlog -sv led_decoder.v display_driver.v i2c_master.v i2c_slave.v central_device.v peripheral_device.v tb_system.v
vsim -voptargs=+acc work.tb_system
add wave -r sim:/tb_system/*
run -all
