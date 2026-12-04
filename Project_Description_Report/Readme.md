
# Hardware I – Digital Hardware Design and I2C Communication

## Overview

This repository contains the implementation, simulation and functional verification of the Hardware I coursework for the academic year 2026–2027 at the School of Electrical and Computer Engineering, Aristotle University of Thessaloniki (AUTH).

The project focuses on Register Transfer Level (RTL) design using Verilog HDL, Finite State Machine (FSM) development, serial communication protocols and modular hardware integration.

The assignment is divided into three progressively interconnected tasks, starting with the implementation of a four-digit seven-segment display controller, followed by the development of an I2C communication interface and concluding with the integration of a complete temperature transmission and visualization system.

## Project Objectives

- Digital hardware design using Verilog HDL.
- Combinational and sequential circuit implementation.
- Finite State Machine (FSM) design.
- Clock division and timing control.
- I2C master-slave communication.
- Signal synchronization and edge detection.
- ACK/NACK handling and error management.
- Modular RTL design and system integration.
- Functional verification through testbenches.
- Waveform analysis and hardware debugging.

## System Architecture

The final system consists of a central device that receives an encoded temperature value and transmits it through an I2C interface to a peripheral device responsible for displaying the received information.

```text
                  Central Device
              +-------------------+
Temperature ->|   Controller FSM  |
              |         |         |
              |    I2C Master     |
              +---------+---------+
                        |
                    SDA & SCL
                        |
              +---------+---------+
              |     I2C Slave     |
              |         |         |
              |   Register Bank   |
              |         |         |
              |   Display Driver  |
              |         |         |
              |    LED Decoder    |
              +---------+---------+
                 Peripheral Device
                        |
                 4-Digit Display
```

## Task 1 – Seven-Segment Display Controller

The first task implements a multiplexed four-digit seven-segment display controller capable of displaying numerical values, negative signs, blank characters and supported hexadecimal characters.

### Source Files

| File | Description |
|------|-------------|
| `led_decoder.v` | Combinational decoder that converts 4-bit character codes into seven-segment output patterns. |
| `display_driver.v` | Sequential display controller responsible for clock division, digit selection and display multiplexing. |
| `tb_display.v` | Testbench for functional verification of the display controller. |

### Key Features

- Four-digit seven-segment display.
- Active-low segment and digit-select signals.
- 100 MHz system clock.
- Clock divider and phase-based digit scanning.
- 80 ns scan phases.
- Dead time between digit activations to reduce ghosting.
- Asynchronous active-low reset.
- Support for signed numerical display patterns.

### Verification

The display controller is tested using multiple character sequences:

- `-194`
- `  10`
- `- 32`
- `FFFF`

Waveform analysis is performed to verify character decoding, digit selection, scan timing and display multiplexing.

## Task 2 – I2C Master-Slave Communication

The second task implements an I2C communication interface using independent master and slave finite state machines.

The master transmits 8-bit data to addressed registers on the slave device through the shared SDA and SCL communication lines.

### Source Files

| File | Description |
|------|-------------|
| `i2c_master.v` | FSM-based I2C master responsible for generating transactions and handling acknowledgements. |
| `i2c_slave.v` | FSM-based I2C slave responsible for address recognition, data reception and register storage. |
| `tb_i2c.v` | Self-checking testbench for communication and register verification. |

### Key Features

- 100 MHz system clock.
- 100 kHz I2C communication frequency.
- 7-bit slave addressing.
- 8-bit register addressing and data transmission.
- Open-drain bus behavior with simulated pull-up resistors.
- START and STOP condition generation and detection.
- ACK/NACK processing.
- Error detection and transaction termination.
- Two-stage input synchronization.
- Rising and falling edge detection.
- Two 8-bit storage registers.
- Reconstruction of 16-bit values.

### Finite State Machines

| FSM | Number of States |
|-----|------------------|
| I2C Master | 9 |
| I2C Slave | 7 |

The master controls the transmission of the slave address, register address and data byte, while the slave handles address validation, acknowledgement generation and data storage.

### I2C Transaction Structure

```text
START
  |
Slave Address + Write Bit
  |
ACK
  |
Register Address
  |
ACK
  |
Data Byte
  |
ACK
  |
STOP
```

### Verification

The testbench performs multiple 16-bit data transfers by dividing each word into two separate 8-bit write transactions.

The received values are reconstructed from the slave's output nibbles and compared against the original transmitted values.

The verification process includes:

- Master and slave FSM transitions.
- SDA and SCL signal timing.
- Acknowledgement behavior.
- Register address selection.
- Data transmission and storage.
- Transaction completion.
- Automated PASS/FAIL reporting.

## Task 3 – Integrated Temperature Transmission and Display System

The third task combines the modules developed in Tasks 1 and 2 into a complete hardware communication and visualization system.

A central device receives a 16-bit encoded temperature value and transmits it to a peripheral device through the I2C interface. The peripheral device stores the received bytes and displays the corresponding characters on a four-digit seven-segment display.

### Source Files

| File | Description |
|------|-------------|
| `central_device.v` | Central controller responsible for coordinating I2C data transmission. |
| `peripheral_device.v` | Peripheral module integrating the I2C slave and display controller. |
| `tb_system.v` | System-level testbench for end-to-end functional verification. |

### Key Features

- Integration of previously developed RTL modules.
- Five-state central controller FSM.
- Temperature input and slave address latching.
- Sequential transmission of two 8-bit data bytes.
- Master-controller synchronization through control signals.
- Transaction error handling.
- Peripheral register storage.
- Real-time multiplexed display operation.
- Fixed and randomized test inputs.
- End-to-end data integrity verification.

### Data Flow

1. The central device receives a 16-bit encoded temperature value.
2. The input value and destination slave address are latched.
3. The lower byte is transmitted to slave register 0.
4. The upper byte is transmitted to slave register 1.
5. The I2C slave exposes the stored data as four 4-bit character values.
6. The display driver sequentially activates each display digit.
7. The LED decoder generates the corresponding seven-segment patterns.
8. The testbench reconstructs the displayed value and compares it against the original input.

### System Verification

The integrated system is verified using fixed and randomized positive and negative temperature codes.

The testbench monitors the seven-segment outputs and digit-select signals, reconstructs the displayed characters and validates the complete communication path through automated PASS/FAIL checks.

## Technical Specifications

| Parameter | Specification |
|-----------|---------------|
| Hardware Description Language | Verilog HDL |
| System Clock | 100 MHz |
| System Clock Period | 10 ns |
| I2C Frequency | 100 kHz |
| I2C Clock Period | 10 us |
| I2C Half-Period | 5 us |
| Slave Address Width | 7 bits |
| Data Byte Width | 8 bits |
| Temperature Code Width | 16 bits |
| Storage Registers | 2 x 8-bit |
| Display | Four-digit seven-segment |
| Reset | Asynchronous active-low |
| Master FSM | 9 states |
| Slave FSM | 7 states |
| Central Controller FSM | 5 states |

## Simulation and Development Tools

- Verilog HDL
- QuestaSim
- EDA Playground
- EPWave
- Value Change Dump (VCD) waveform files

EDA Playground and EPWave were initially used for the development and verification of the display controller. The project was subsequently migrated to QuestaSim for more extensive simulation and waveform analysis.

## Verification Methodology

The project follows a modular, bottom-up verification approach:

1. Component-level verification.
2. Interface-level verification.
3. Finite State Machine transition analysis.
4. Communication protocol verification.
5. System-level integration.
6. End-to-end functional verification.

Each task includes dedicated testbenches and simulation waveforms documenting the behavior of the implemented hardware.

## Assignment Report

The accompanying assignment report provides detailed documentation of the hardware implementation and verification process.

It includes:

- RTL module descriptions.
- Design decisions and implementation explanations.
- FSM transition tables.
- FSM state diagrams.
- Timing and waveform analysis.
- I2C protocol-related questions.
- Hardware design considerations.
- 38 annotated simulation figures.
- System integration and functional verification.

For additional implementation details, refer to the comments included in the Verilog source files.

## Potential Future Improvements

- Multi-byte I2C burst transactions.
- Automatic register address incrementing.
- General call addressing support.
- CRC-based data integrity verification.
- Automatic retransmission mechanisms.
- Timeout-based error recovery.
- Temperature filtering through sample averaging.
- FPGA synthesis and physical hardware validation.

## Skills and Concepts Demonstrated

- RTL Hardware Design
- Digital Logic Design
- Verilog HDL
- Finite State Machines
- I2C Communication Protocol
- Clock and Timing Management
- Signal Synchronization
- Hardware Verification
- Testbench Development
- Waveform Debugging
- Modular Hardware Architecture
- System-Level Integration

## Author

**Foteini Kokkoni**

School of Electrical and Computer Engineering  
Aristotle University of Thessaloniki (AUTH)

**Course:** Hardware I  
**Academic Year:** 2026–2027

## Disclaimer

This repository was developed for educational purposes as part of the Hardware I university coursework.
