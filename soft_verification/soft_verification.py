import math
import os
import numpy as np
import matplotlib.pyplot as plt
from PIL import Image


def debayer_gbrg(input_path: str = "input.txt", output_path: str = "output_expected.txt"):
    """
    Software golden reference model for GBRG Bayer pattern demosaicing
    using 3x3 bilinear interpolation with zero-padding at image borders.
    """
    if not os.path.exists(input_path):
        raise FileNotFoundError(f"Input file not found: {input_path}")

    with open(input_path, "r") as f:
        pixels = [int(line.strip()) for line in f if line.strip()]

    n = int(math.isqrt(len(pixels)))
    if n * n != len(pixels):
        raise ValueError(f"File '{input_path}' contains {len(pixels)} pixels (not a square NxN image).")

    # Reshape 1D raster-scan stream into a 2D NxN array
    img = [pixels[r * n : (r + 1) * n] for r in range(n)]

    # Helper function with zero-padding outside image boundaries
    def get_pixel(r: int, c: int) -> int:
        if 0 <= r < n and 0 <= c < n:
            return img[r][c]
        return 0

    rgb_out = []
    for r in range(n):
        for c in range(n):
            center = get_pixel(r, c)
            up     = get_pixel(r - 1, c)
            down   = get_pixel(r + 1, c)
            left   = get_pixel(r, c - 1)
            right  = get_pixel(r, c + 1)
            ul     = get_pixel(r - 1, c - 1)
            ur     = get_pixel(r - 1, c + 1)
            dl     = get_pixel(r + 1, c - 1)
            dr     = get_pixel(r + 1, c + 1)

            if r % 2 == 0 and c % 2 == 0:      # Green pixel on GB row
                R = (up + down) // 2
                G = center
                B = (left + right) // 2
            elif r % 2 == 0 and c % 2 == 1:    # Blue pixel on GB row
                R = (ul + ur + dl + dr) // 4
                G = (up + down + left + right) // 4
                B = center
            elif r % 2 == 1 and c % 2 == 0:    # Red pixel on RG row
                R = center
                G = (up + down + left + right) // 4
                B = (ul + ur + dl + dr) // 4
            else:                              # Green pixel on RG row
                R = (left + right) // 2
                G = center
                B = (up + down) // 2

            rgb_out.append((R, G, B))

    with open(output_path, "w") as f:
        for R, G, B in rgb_out:
            f.write(f"{R} {G} {B}\n")

    print(f"[INFO] Generated {len(rgb_out)} golden RGB pixels ({n}x{n}) in '{output_path}'.")
    return np.array(rgb_out, dtype=np.int32).reshape((n, n, 3)), n


def load_rgb_data(filepath: str, width: int = None, height: int = None) -> np.ndarray:
    """
    Loads RGB data either from a .txt file (R G B triplets per line)
    or from a standard image file (.png, .jpg, .bmp).
    """
    if not os.path.exists(filepath):
        raise FileNotFoundError(f"File not found: {filepath}")

    ext = os.path.splitext(filepath)[1].lower()
    if ext == ".txt":
        data = np.loadtxt(filepath, dtype=np.int32)
        if data.ndim == 1 and data.size == 3:
            data = data.reshape(1, 3)

        # Infer square NxN dimensions if width/height are not explicitly provided
        if width is None or height is None:
            n = int(math.isqrt(data.shape[0]))
            if n * n != data.shape[0]:
                raise ValueError(
                    f"Cannot infer square dimensions for '{filepath}' with {data.shape[0]} pixels. "
                    "Please specify width and height explicitly."
                )
            width, height = n, n

        if data.shape != (width * height, 3):
            raise ValueError(f"'{filepath}' has shape {data.shape}, expected {(width * height, 3)}.")
        return data.reshape((height, width, 3))
    else:
        img = Image.open(filepath).convert("RGB")
        if width is not None and height is not None and img.size != (width, height):
            raise ValueError(f"Image '{filepath}' has size {img.size}, expected {(width, height)}.")
        return np.array(img, dtype=np.int32)


def compare_rgb(
    output_file: str = "output_rgb.txt",
    expected_file: str = "output_expected.txt",
    width: int = None,
    height: int = None,
    show_plot: bool = True,
    save_plot_path: str = None,
) -> bool:
    """
    Compares hardware simulation RGB output against the golden reference,
    prints quantitative error metrics (MAE, Max Error, MSE, PSNR),
    and displays side-by-side visual and error heatmap plots.
    """
    img_sim = load_rgb_data(output_file, width, height)
    img_ref = load_rgb_data(expected_file, width, height)

    if img_sim.shape != img_ref.shape:
        raise ValueError(f"Shape mismatch: simulation {img_sim.shape} vs reference {img_ref.shape}.")

    h, w, _ = img_ref.shape
    total_pixels = h * w

    diff = img_sim - img_ref
    abs_diff = np.abs(diff)

    exact_matches = int(np.sum(np.all(abs_diff == 0, axis=-1)))
    tol1_matches = int(np.sum(np.all(abs_diff <= 1, axis=-1)))

    mae_per_channel = np.mean(abs_diff, axis=(0, 1))
    max_err_per_channel = np.max(abs_diff, axis=(0, 1))
    mse = float(np.mean(diff ** 2))
    psnr = float("inf") if mse == 0 else 10.0 * np.log10((255.0 ** 2) / mse)

    print("\n" + "=" * 60)
    print(f"VERIFICATION REPORT: {output_file}  vs  {expected_file}")
    print("=" * 60)
    print(f"Image Resolution               : {w}x{h} ({total_pixels} pixels)")
    print(f"Exact Pixel Matches (diff == 0): {exact_matches}/{total_pixels} ({exact_matches / total_pixels * 100:.2f}%)")
    print(f"Tolerance ±1 Matches (diff <=1): {tol1_matches}/{total_pixels} ({tol1_matches / total_pixels * 100:.2f}%)")
    print(f"Mean Absolute Error [R, G, B]  : {mae_per_channel.round(3)}")
    print(f"Max Error           [R, G, B]  : {max_err_per_channel}")
    print(f"MSE: {mse:.4f} | PSNR: {psnr:.2f} dB")
    print("=" * 60)

    mismatch_coords = np.argwhere(np.any(abs_diff > 0, axis=-1))
    if len(mismatch_coords) > 0:
        print(f"\n[FAIL] Found {len(mismatch_coords)} mismatched pixels (showing up to 15):")
        for r, c in mismatch_coords[:15]:
            idx = r * w + c
            print(
                f"  Pixel #{idx:04d} (Row: {r:02d}, Col: {c:02d}) -> "
                f"Sim: {img_sim[r, c]}, Ref: {img_ref[r, c]}, Diff: {diff[r, c]}"
            )
    else:
        print("\n[PASS] 100% bit-exact match across all pixels!")

    # Visualization: Reference vs Simulation vs Error Heatmap
    if show_plot or save_plot_path:
        fig, axes = plt.subplots(1, 3, figsize=(15, 5))

        axes[0].imshow(np.clip(img_ref, 0, 255).astype(np.uint8))
        axes[0].set_title(f"Expected ({os.path.basename(expected_file)})")
        axes[0].axis("off")

        axes[1].imshow(np.clip(img_sim, 0, 255).astype(np.uint8))
        axes[1].set_title(f"Simulation ({os.path.basename(output_file)})")
        axes[1].axis("off")

        error_map = np.mean(abs_diff, axis=-1)
        im = axes[2].imshow(error_map, cmap="hot", vmin=0, vmax=max(1, np.max(error_map)))
        axes[2].set_title("Mean Abs Error per Pixel")
        axes[2].axis("off")
        plt.colorbar(im, ax=axes[2], fraction=0.046, pad=0.04)

        plt.tight_layout()
        if save_plot_path:
            plt.savefig(save_plot_path, dpi=150, bbox_inches="tight")
        if show_plot:
            plt.show()
        else:
            plt.close(fig)

    return len(mismatch_coords) == 0


if __name__ == "__main__":
    # 1. Generate golden reference from raw Bayer input if available
    if os.path.exists("input.txt"):
        debayer_gbrg("input.txt", "output_expected.txt")

    # 2. Compare simulation output against the golden reference
    # For AXI-Stream VIP output, pass "rgb_out_32x32.txt" as the first argument
    compare_rgb("output_rgb.txt", "output_expected.txt")
