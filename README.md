# VHDL Debayering Filter for Zynq SoC

This repository contains a professional VHDL implementation of a **Debayering (Demosaicing) Filter** targeted for Xilinx Zynq-7000 SoC FPGAs. The project is inspired by the **"Digital VLSI Systems"** laboratory course at the School of Electrical and Computer Engineering, **National Technical University of Athens (NTUA)**.

## Project Overview
The filter converts raw camera sensor data captured through a **Bayer Color Filter Array (CFA)** into a full RGB image. The implementation specifically targets the **GBRG pattern**. It reconstructs the missing color components for each pixel by calculating the average values of neighboring pixels in **3x3 neighborhoods** (Bilinear Interpolation).

### Project Structure
- **`simulation_debayering_filter/`**: Core hardware logic, windowing mechanisms, and behavioral testbench (100% verified).
- **`axi_stream_version/`**: *(Under Development)* Implementation featuring AXI4-Stream interfaces for high-speed PS-PL communication.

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

## Part B: AXI-Stream Integration
Located in `axi_stream_version/`, this part wraps the core filter with industry-standard interfaces for integration into a Zynq System-on-Chip.

### Target SoC Architecture
- **AXI4-Stream Slave**: Receives 8-bit raw pixel data (`Slave_TDATA[7:0]`) from the ARM processor.
- **AXI4-Stream Master**: Transmits 32-bit packets containing the reconstructed RGB values (`"00000000" & R[7:0] & G[7:0] & B[7:0]`).
- **DMA Communication**: The data transfer between the **Processing System (PS)** and **Programmable Logic (PL)** is managed via **Direct Memory Access (DMA)** for maximum throughput.

---

## Technical Specifications
- **Target Board**: Digilent Zybo Z7 (Zynq-7000 SoC).
- **Input**: 8-bit streaming pixels (Raster Scan).
- **Output**: Concurrent 8-bit R, G, B components.
- **Language**: VHDL-2008.
- **Toolchain**: Xilinx Vivado & Vitis.

## Acknowledgments
This project is based on the 5th Laboratory Exercise of the **Digital VLSI Systems** course at **NTUA**.

---

### How to Use this Repository
1. Clone the repository.
2. Navigate to `simulation_debayering_filter/`.
3. Open Vivado and run `source debayer_filter_project.tcl` to recreate the project.
4. Launch the behavioral simulation and compare `data/output_rgb.txt` with the provided golden reference.
