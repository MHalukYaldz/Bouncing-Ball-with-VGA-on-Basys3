# VGA Bouncing Ball Animation on Basys3

This project implements a real-time VGA bouncing ball animation in VHDL on the Digilent Basys3 FPGA development board. The design combines VGA timing generation, frame-synchronized object movement, and a five-stage pipelined circle rendering datapath.

The original design has been revised to improve clock management, reset synchronization, DSP resource utilization, arithmetic bit width control, and FPGA implementation quality.

## Features

- 640×480 VGA resolution at approximately 60 Hz (59.52 Hz).
- MMCM-based 25 MHz pixel clock generation using Xilinx Clocking Wizard.
- Global clock distribution through BUFG resources.
- Independent two-stage reset synchronizers with ASYNC_REG attributes.
- Synchronous reset architecture in the pixel clock domain.
- Generic-based Ball Engine with configurable screen dimensions and ball radius.
- Frame-synchronized ball movement using VSYNC edge detection.
- Horizontal and vertical boundary collision detection.
- Five-stage pipelined circle rendering datapath.
- Explicit signed arithmetic and bit width management.
- DSP48E1 inference with enabled AREG, BREG, MREG, and PREG registers.
- Data and control signal alignment.
- Registered RGB, HSYNC, and VSYNC outputs.
- Automated synthesis, implementation, bitstream generation, and reporting using Tcl.

## Hardware and Development Environment

| Parameter | Specification |
|---|---|
| FPGA Board | Digilent Basys3 |
| FPGA Device | Artix-7 XC7A35T-1CPG236 |
| HDL | VHDL |
| Design Tool | Vivado 2025.2 |
| System Clock | 100 MHz |
| Pixel Clock | 25 MHz |
| Resolution | 640×480 |
| Color Depth | 12-bit RGB (RGB444) |
| Refresh Rate | 59.52 Hz |
| Ball Radius | 20 pixels |
| Pipeline Depth | 5 stages |
| Counter-to-Output Latency | 5 clock cycles (200 ns) |
| Throughput | 1 pixel per clock cycle |

## System Architecture

The 100 MHz board clock is converted to a 25 MHz pixel clock using an MMCM. Independent reset synchronizers handle the external reset and MMCM LOCKED signal before releasing the pixel clock domain from reset.

The VGA Controller generates horizontal and vertical pixel coordinates, synchronization signals, and the video enable signal.

The Ball Engine updates the center coordinates of the ball on the rising edge of VSYNC during the vertical blanking interval. The Circle Rendering Pipeline calculates whether each pixel belongs to the ball or the background.

RGB and synchronization signals are aligned through pipeline registers to maintain consistent output latency.


```mermaid
flowchart TD
    A[100 MHz Board Clock] --> B[Clocking Wizard - MMCM / BUFG]
    C[External Reset] --> B
    C --> D[Reset Synchronization]
    B -->|LOCKED| D
    B -->|25 MHz| D

    B -->|25 MHz| E[VGA Controller]
    B -->|25 MHz| F[Ball Engine]
    B -->|25 MHz| G[Circle Rendering Pipeline]

    D -->|Pixel Reset| E
    D -->|Pixel Reset| F
    D -->|Pixel Reset| G

    E -->|VSYNC| F
    E -->|Pixel Coordinates| G
    F -->|Ball Center Coordinates| G
    E -->|HSYNC / VSYNC / Video Enable| H[Control Signal Pipeline]

    B -->|25 MHz| H
    D -->|Pixel Reset| H

    G -->|Registered RGB444| I[VGA Monitor]
    H -->|Registered HSYNC / VSYNC| I
    H -->|Aligned Video Enable| G
```


## VGA Timing Parameters

| Parameter | Horizontal | Vertical |
|---|---:|---:|
| Active Display | 640 | 480 |
| Front Porch | 16 | 10 |
| Sync Pulse | 96 | 2 |
| Back Porch | 48 | 33 |
| Total | 800 | 525 |
| Sync Polarity | Active Low | Active Low |

## Ball Engine

The Ball Engine controls the position and movement of the ball using generic parameters and frame-synchronized coordinate updates.

| Parameter | Value |
|---|---|
| Initial Position | (320, 240) |
| Ball Radius | 20 pixels |
| Horizontal Velocity | ±1 pixel/frame |
| Vertical Velocity | ±1 pixel/frame |
| Horizontal Center Limits | 20–619 |
| Vertical Center Limits | 20–459 |
| Position Update | Rising edge of VSYNC |

The direction of movement is reversed when the ball reaches the horizontal or vertical display boundaries. Position updates occur during vertical blanking to prevent movement-related artifacts within the active display area.

## Pipelined Circle Rendering

Circle rendering is based on the squared distance between the current pixel coordinates and the center of the ball.

**dx = x − bx**

**dy = y − by**

**dist_sq = dx² + dy²**

A pixel belongs to the ball when:

**dist_sq ≤ R²**

The calculation is divided into five sequential pipeline stages to reduce combinational path depth and enable the use of internal DSP48E1 pipeline registers.

| Stage | Operation | Data Width |
|---|---|---|
| S1 | Coordinate subtraction | 11-bit signed |
| S2 | Squared distance components | 22-bit signed |
| S3 | Product registers | 22-bit signed |
| S4 | Squared distance accumulation | 23-bit signed |
| S5 | Comparison and registered RGB output | 12-bit RGB |

HSYNC, VSYNC, and video enable signals are delayed alongside the arithmetic datapath to maintain pixel-level alignment.

After the pipeline is filled, the design generates one pixel per clock cycle, maintaining a throughput of 25 million pixels per second.


```mermaid
flowchart TD
    A[Pixel and Ball Coordinates]
    A --> B["S1 - Subtraction: 11-bit"]
    B --> C["S2 - Multiplication: 22-bit"]
    C --> D["S3 - Product Registers: 22-bit"]
    D --> E["S4 - Addition: 23-bit"]
    E --> F["S5 - Comparison and RGB Registers"]
    F --> G[RGB444 Output]

    H[HSYNC / VSYNC / Video Enable]
    H --> I[Control Delay - S1]
    I --> J[Control Delay - S2]
    J --> K[Control Delay - S3]
    K --> L[Control Delay - S4]
    L -->|Video Enable| F
    L --> M[Sync Output Registers - S5]
    M --> N[HSYNC / VSYNC Output]
```


## DSP48E1 Inference

The two multiplication operations used for circle rendering are mapped to two DSP48E1 blocks.

The Vivado synthesis report confirms that the internal input, multiplier, and output pipeline registers are enabled in both DSP blocks.

| DSP Parameter | DSP 1 | DSP 2 |
|---|---:|---:|
| AREG | 1 | 1 |
| BREG | 1 | 1 |
| MREG | 1 | 1 |
| PREG | 1 | 1 |

The revised datapath eliminates the previously reported DSP pipeline-related DRC warnings without increasing the number of DSP48E1 blocks.

## FPGA Implementation Results

Post-route implementation results obtained using Vivado 2025.2.

### Resource Utilization

| Resource | Used | Available | Utilization |
|---|---:|---:|---:|
| LUT | 155 | 20,800 | 0.75% |
| Flip-Flop | 88 | 41,600 | 0.21% |
| DSP48E1 | 2 | 90 | 2.22% |
| BRAM | 0 | 50 | 0% |
| BUFG | 2 | 32 | 6.25% |
| MMCM | 1 | 5 | 20% |

### Timing Analysis

| Parameter | Result |
|---|---:|
| Worst Negative Slack (WNS) | +35.027 ns |
| Total Negative Slack (TNS) | 0 ns |
| Worst Hold Slack (WHS) | +0.160 ns |
| Total Hold Slack (THS) | 0 ns |
| Setup Violations | 0 |
| Hold Violations | 0 |
| Unconstrained Internal Endpoints | 0 |
| DRC Violations | 0 |
| Methodology Violations | 0 |

All defined timing constraints are met, and bitstream generation has been completed successfully. External VGA output timing requirements have not been explicitly constrained.

## Design Improvements

Compared with the initial implementation, the revised design introduces:

- Replacement of the fabric-based clock divider with MMCM-based clock generation.
- Independent reset synchronization with asynchronous assertion and synchronous deassertion.
- Synchronous reset architecture in the pixel clock domain.
- Improved Ball Engine parametrization, boundary detection, and VSYNC edge detection.
- Conversion of the combinational circle rendering logic into a five-stage pipelined datapath.
- Explicit signed arithmetic and sign extension to control arithmetic bit widths.
- Inference of internal DSP48E1 pipeline registers.
- Registered and latency-aligned VGA outputs.
- Resolution of duplicate clock definitions and clock constraint overrides.
- Elimination of previously reported DRC and methodology violations.

## Implementation and Hardware Status

The original version was tested on the Digilent Basys3 FPGA development board.

The revised version has successfully completed synthesis, implementation, static timing analysis, and bitstream generation. Hardware validation of the revised version is pending.
