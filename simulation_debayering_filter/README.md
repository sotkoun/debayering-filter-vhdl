# VHDL Bit-Perfect Debayering Filter

A professional VHDL implementation of a Bayer-to-RGB imaging filter using **Bilinear Interpolation**. Optimized for FPGA deployment with a focus on arithmetic precision and synchronized data flow.

## 🚀 Key Features
- **Cascaded Line Buffers**: Utilizes sequential Xilinx FIFO IPs to maintain perfect vertical pixel alignment for a 3x3 sliding window.
- **Arithmetic Overflow Protection**: Implements 12-bit intermediate logic for 8-bit pixel summations. This prevents MSB truncation, fixing the common "128-unit offset" error found in 8-bit implementations.
- **Edge Normalization**: Intelligent boundary handling that adjusts divisors (e.g., /3 or /2) at image edges to maintain uniform brightness across the entire frame.
- **Bit-Perfect Results**: Verified and validated against golden reference data with 100% accuracy.

## 📁 Project Structure
- `src/`: Hardware design files (FSM, Windowing logic, and IP `.xci`).
- `tb/`: Testbench for behavioral simulation.
- `data/`: Sample input pixel streams and expected RGB output files.
- `debayer_filter_project.tcl`: Automated script to recreate the entire Vivado project.

## 🛠 How to Recreate the Project
1. Open Xilinx Vivado (tested on 2022.2).
2. In the Tcl Console, navigate to this directory.
3. Run the command:
   ```tcl
   source debayer_filter_project.tcl