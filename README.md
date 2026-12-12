# VHDL Debayering Filter for Zynq SoC

This repository contains a professional VHDL implementation of a **Debayering (Demosaicing) Filter** targeted for Xilinx Zynq-7000 SoC FPGAs. The project is inspired by the **"Digital VLSI Systems"** laboratory course at the School of Electrical and Computer Engineering, **National Technical University of Athens (NTUA)**.

## Project Overview
The filter converts raw camera sensor data captured through a **Bayer Color Filter Array (CFA)** into a full RGB image. The implementation specifically targets the **GBRG pattern**. It reconstructs the missing color components for each pixel by calculating the average values of neighboring pixels in **3x3 neighborhoods** (Bilinear Interpolation).

### Project Structure
- **`simulation_debayering_filter/`**: Core hardware logic, windowing mechanisms, and behavioral testbench (100% verified).
- **`axi_stream_version/`**: Packaged AXI4-Stream IP (`debayering_filter_ip_1_0`), Zynq Block Design Tcl script (`filter_system.tcl`), and Zynq VIP / AXI DMA SystemVerilog testbench (100% verified).

---

## Part A: Simulation & Core Logic
Located in `simulation_debayering_filter/`, this section focuses on the hardware architecture required for real-time pixel stream processing.

### Hardware Architecture
- **Serial-to-Parallel Converter**: Uses a combination of **Line Buffers (RAM FIFOs)** with depth $N$ and cascaded Flip-Flops to generate a parallel 3x3 pixel window from a raster-scan input stream.
- **Arithmetic Logic**: Implements bilinear interpolation for four distinct neighborhood cases (Green pixel on Red row, Green pixel on Blue row, Red pixel, or Blue pixel).
- **Control Unit**: A **Finite State Machine (FSM)** synchronizes the processing flow and generates control signals.
- **Parametric Design**: The architecture is generic and supports various image sizes ($N \times N$, where $N = 32, 64, 128, \dots$).

### Simulation & Verification
- **Status**: **Verified (100% Bit-Accurate)** on a **32x32** test image (1,024 pixels) with zero mismatches against the golden reference.
- **Testbench**: Utilizes the **VHDL TextIO library** to read raw pixel data from text files and write the processed RGB results (`data/output_rgb.txt`) back to disk.
- **Verification**: Results are validated against a software golden reference (MATLAB/Python) to ensure bit-perfect accuracy.
- **Key Fix**: Resolved a control logic bug (`xor` replaced with `or`) in `src/serial_2_parallel.vhd` that previously caused pixel mismatches near the end of the frame.

### Note on the Sensitivity List in `simulation_debayering_filter/src/processing.vhd`

In the `processing.vhd` file, the combinational process of the FSM is defined. In the code, there are three forms (two in comments) for the sensitivity list:

1. `combinational : process(all)`
2. `combinational : process(S_curr, count, temp_valid_in, row_index, col_index, p_0_0, p_0_1, p_0_2, p_1_0, p_1_1, p_1_2, p_2_0, p_2_1, p_2_2)`
3. `combinational : process(S_curr, count, temp_valid_in, row_index, col_index, pixel_counter)`

**Explanation of Simulation Behavior:**
Options 1 and 2 are exactly the same. In VHDL, the rule for a combinational process is that the parentheses (Sensitivity List) must include ALL the signals "read" inside the block. That means everything on the right side of an assignment (`<=`) and everything evaluated inside an `if` or `case` statement.

The `process(all)` construct from VHDL-2008 automatically includes all these read signals (such as the `p_0_0` pixel signals, etc.). Therefore, its behavior in simulation is identical to writing out all the signals explicitly (as seen in Option 2). Conversely, Option 3 is incorrect because it omits the pixel signals that are read inside the process to calculate the RGB outputs. As a result, the simulator fails to update the outputs whenever those pixel values change.

---

## Part B: AXI-Stream Integration & Zynq SoC Verification
Located in `axi_stream_version/`, this part wraps the core filter into a custom Vivado IP (`debayering_filter_ip_v1_0`) with standard AXI4-Stream interfaces for high-throughput communication with the Zynq Processing System via AXI DMA.

### Target SoC Architecture
- **AXI4-Stream Slave (`S00_AXIS`)**: Receives 8-bit raw Bayer pixel data (`S00_AXIS_TDATA[7:0]`) from the AXI DMA MM2S channel.
- **AXI4-Stream Master (`M00_AXIS`)**: Transmits 32-bit packets containing the reconstructed RGB values (`"00000000" & R[7:0] & G[7:0] & B[7:0]`) with `TLAST` assertion at the end of the frame to the AXI DMA S2MM channel.
- **Backpressure & Flow Control**: Both the Serial-to-Parallel line buffers (`ready_out_in_s2p`) and the interpolation pipeline (`ready_out_in_processing`) stall cleanly when downstream `M00_AXIS_TREADY` deasserts or upstream `S00_AXIS_TVALID` pauses between DMA bursts.
- **Key Synchronization Fix**: Converted FIFO `wr_en` and `rd_en` signals in `serial_2_parallel.vhd` to combinational logic gated by `s_en = (valid_in or s2p_keep_running_en) and ready_out_in_s2p`. This eliminates 1-cycle FIFO read/write pointer drift during `TVALID` gaps between AXI DMA bursts and `TREADY` backpressure.

### System-Level Simulation & Verification
- **Status**: **Verified (100% Bit-Accurate — 1024/1024 pixels, `MAE = [0, 0, 0]`, `MSE = 0.0000`, `PSNR = inf dB`)**.
- **Testbench (`sim/tb_filter_system.sv`)**: Uses the **Zynq-7000 Verification IP (VIP)** to configure the AXI DMA engine over AXI4-Lite, stream a 32x32 raw Bayer frame (`1,024` bytes) from simulated DDR memory through the PL accelerator, and dump the DMA-received RGB output to `rgb_out_32x32.txt` for bit-exact comparison against the golden reference.

![Bit-Exact Verification Result](assets/verification_result.png)

---

## Technical Specifications
- **Target Board**: Digilent Zybo Z7 (Zynq-7000 SoC).
- **Input**: 8-bit streaming pixels (Raster Scan).
- **Output**: Concurrent 8-bit R, G, B components (packed in 32-bit AXI4-Stream words in Part B).
- **Language**: VHDL-2008 & SystemVerilog (Zynq VIP Testbench).
- **Toolchain**: Xilinx Vivado & Vitis (2022.2).

## Acknowledgments
This project is based on the 5th Laboratory Exercise of the **Digital VLSI Systems** course at **NTUA**.

---

## How to Use this Repository

### Option 1: Standalone Core Simulation (Part A)
1. Clone the repository and navigate to `simulation_debayering_filter/`.
2. Open Vivado and run `source debayer_filter_project.tcl` in the Tcl Console to recreate the project.
3. Launch the behavioral simulation and compare `data/output_rgb.txt` with the provided golden reference.

### Option 2: AXI-Stream IP & Zynq VIP System Simulation (Part B)
1. Create a new Vivado project targeting the **Zybo Z7** board and add `axi_stream_version/ip_repo` to **Settings -> IP -> Repository**.
2. Source `axi_stream_version/filter_system.tcl` in the Vivado Tcl Console to rebuild the Zynq + AXI DMA + Debayering IP Block Design.
3. Add `axi_stream_version/sim/tb_filter_system.sv` as the simulation top module, place `input.txt` in the simulation run directory, and run the behavioral simulation (`run all`) to generate `rgb_out_32x32.txt`.
