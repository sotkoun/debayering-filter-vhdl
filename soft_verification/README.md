# Software Golden Model & Verification Suite

This directory contains `soft_verification.py`, a unified Python verification script used to generate the bit-exact golden reference for the **GBRG Bayer Debayering Filter** and evaluate hardware simulation outputs.

## Key Functions

1. **`debayer_gbrg(input_path="input.txt", output_path="output_expected.txt")`**: Reads raw 8-bit Bayer values, infers $N \times N$ resolution, and generates `R G B` triplets using 3x3 bilinear interpolation with zero-padding at image borders.
2. **`load_rgb_data(filepath, width=None, height=None)`**: Loads RGB data from `.txt` dumps or standard image files (`.png`, `.jpg`, `.bmp`).
3. **`compare_rgb(output_file, expected_file, ...)`**: Computes Exact Match (`diff == 0`), Tolerance (`diff <= 1`), MAE, Max Error, MSE, PSNR, logs any mismatches, and displays a 3-panel comparison plot (Expected, Simulation, Error Heatmap).

## Requirements & Usage

```bash
pip install numpy matplotlib pillow
```

```python
from soft_verification import debayer_gbrg, compare_rgb

debayer_gbrg("input.txt", "output_expected.txt")
compare_rgb("rgb_out_32x32.txt", "output_expected.txt")  # Part B (AXI-Stream VIP)
compare_rgb("output_rgb.txt", "output_expected.txt")     # Part A (Standalone TB)
```
