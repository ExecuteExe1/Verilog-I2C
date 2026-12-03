# Simulation Waveforms

This folder contains waveform captures from the testbenches for the three project tasks. They were generated using Questa and show the designs’ signals changing during simulation.

## Contents

- **Task 1 – Seven-Segment Display:** Shows the display driver scanning four digits and changing the displayed character values.
- **Task 2 – I2C Master and Slave:** Shows I2C writes from the master and the slave storing received data in the correct registers.
- **Task 3 – Complete System:** Shows temperature data passing from the central device to the peripheral device and appearing on the seven-segment display. Tests include positive and negative temperature codes.

## Waveform Files

| Task | Waveform file | Testbench |
|---|---|---|
| Task 1 | `wave_Task1.wlf` | `tb_display` |
| Task 2 | `wave_Task2.wlf` | `tb_i2c` |
| Task 3 | `wave_Task3.wlf` | `tb_system` |

The waveforms are provided as simulation evidence. The corresponding Verilog testbenches and design files are located in the project source folders.
