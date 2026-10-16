# VHDL Debayering Filter for Zynq SoC

This repository contains a professional VHDL implementation of a **Debayering (Demosaicing) Filter** targeted for Xilinx Zynq-7000 SoC FPGAs. The project is inspired by the **"Digital VLSI Systems"** laboratory course at the School of Electrical and Computer Engineering, **National Technical University of Athens (NTUA)**.

## Project Overview
The filter converts raw camera sensor data captured through a **Bayer Color Filter Array (CFA)** into a full RGB image. The implementation specifically targets the **GBRG pattern**. It reconstructs the missing color components for each pixel by calculating the average values of neighboring pixels in **3x3 neighborhoods** (Bilinear Interpolation).

### Project Structure
- 📂 **`simulation_debayering_filter/`**: Core hardware logic, windowing mechanisms, and behavioral testbench.
- 📂 **`axi_stream_version/`**: *(Under Development)* Implementation featuring AXI4-Stream interfaces for high-speed PS-PL communication.

---

## Part A: Simulation & Core Logic
Located in `simulation_debayering_filter/`, this section focuses on the hardware architecture required for real-time pixel stream processing.

### Hardware Architecture
- **Serial-to-Parallel Converter**: Uses a combination of **Line Buffers (RAM FIFOs)** with depth $N$ and cascaded Flip-Flops to generate a parallel 3x3 pixel window from a raster-scan input stream.
- **Arithmetic Logic**: Implements bilinear interpolation for four distinct neighborhood cases (Green pixel on Red row, Green pixel on Blue row, Red pixel, or Blue pixel). 
- **Control Unit**: A **Finite State Machine (FSM)** synchronizes the processing flow and generates control signals.
- **Parametric Design**: The architecture is generic and supports various image sizes ($N \times N$, where $N = 32, 64, 128, \dots$).

### Simulation & Verification
- **Testbench**: Utilizes the **VHDL TextIO library** to read raw pixel data from text files and write the processed RGB results back to disk.
- **Verification**: Results are validated against a software golden reference (MATLAB/Python) to ensure bit-perfect accuracy.

### Σημείωση για τη Λίστα Ευαισθησίας (Sensitivity List) στο debayering-filter-vhdl/simulation_debayering_filter/processing.vhd
Στο αρχείο `processing.vhd`, ορίζεται το συνδυαστικό process του FSM. Στον κώδικα υπάρχουν τρεις μορφές (οι δύο σε σχόλια) για τη λίστα ευαισθησίας:
1. `combinational : process(all)`
2. `combinational : process(S_curr, count, temp_valid_in, row_index, col_index, p_0_0, p_0_1, p_0_2, p_1_0, p_1_1, p_1_2, p_2_0, p_2_1, p_2_2)`
3. `combinational : process(S_curr, count, temp_valid_in, row_index, col_index, pixel_counter)`

**Επεξήγηση λειτουργίας στο Simulation:**
Οι επιλογές **1** και **2** είναι **ακριβώς το ίδιο πράγμα**. Στη VHDL, ο κανόνας για ένα συνδυαστικό (combinational) process είναι ότι μέσα στις παρενθέσεις (Sensitivity List) πρέπει να μπουν **ΟΛΑ τα σήματα που "διαβάζεις" μέσα σε αυτό**. Δηλαδή, ό,τι υπάρχει στα δεξιά ενός `=` και ό,τι υπάρχει μέσα σε `if` ή `case`. 

Το `process(all)` της VHDL-2008 συμπεριλαμβάνει αυτόματα όλα αυτά τα σήματα που διαβάζονται (όπως τα σήματα των pixels `p_0_0` κ.λπ.), οπότε η συμπεριφορά στο simulation είναι ταυτόσημη με το να γράψεις όλα τα σήματα αναλυτικά (όπως στην επιλογή 2). Αντίθετα, η επιλογή 3 είναι λανθασμένη, διότι λείπουν τα pixels τα οποία διαβάζονται μέσα στο process για τον υπολογισμό των RGB, με αποτέλεσμα ο simulator να μην ανανεώνει τις εξόδους όταν αυτά αλλάζουν.

---

## Part B: AXI-Stream Integration
Located in `axi_stream_version/`, this part wraps the core filter with industry-standard interfaces for integration into a Zynq System-on-Chip.

### Target SoC Architecture
- **AXI4-Stream Slave**: Receives 8-bit raw pixel data (`Slave_TDATA[7:0]`) from the ARM processor.
- **AXI4-Stream Master**: Transmits 32-bit packets containing the reconstructed RGB values (`"00000000" & R[7:0] & G[7:0] & B[7:0]`).
- **DMA Communication**: The data transfer between the **Processing System (PS)** and **Programmable Logic (PL)** is managed via **Direct Memory Access (DMA)** for maximum throughput.

---

## Technical Specifications
- **Target Board**: Digilent Zybo (Zynq-7000 SoC).
- **Input**: 8-bit streaming pixels (Raster Scan).
- **Output**: Concurrent 8-bit R, G, B components.
- **Language**: VHDL-2008.
- **Toolchain**: Xilinx Vivado.

## Acknowledgments
This project is based on the 5th Laboratory Exercise of the **Digital VLSI Systems** course at **NTUA**.

---

### How to Use this Repository
1. Clone the repository.
2. Navigate to `simulation_debayering_filter/`.
3. Open Vivado and run `source debayer_filter_project.tcl` to recreate the project.
4. Launch the simulation and compare `output_rgb.txt` with the provided golden reference.
