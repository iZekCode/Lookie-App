"""Render what the six shipped NCA models grow, with the app's settings. Needs numpy only.

Usage:
  .venv/bin/python preview_nca.py models previews [--size 128] [--steps 200] [--seed 0]

Reads models/model0 ... model5 (nca.bin, nca.json), starts each from a blank (all zero) grid, runs the
rule `steps` times and writes previews/model<N>.png plus previews/contact_sheet.png (3 x 2).

The rule is the one in ncaStep (PaintShaders.metal) and train_nca.py: 12 channels, 4 fixed 3x3 filters per
channel (identity, Sobel-x, Sobel-y, Laplacian, raw), 48 -> 96 ReLU -> 12, stride 1, no jitter, dt 1,
fire rate 0.5, wrapping edges. rgb = state[0:3] + 0.5. The app hashes the pixel to decide who fires; here a
fixed numpy random generator does, so the pictures show the same kind of texture, not the same pixels.

The pictures are renders of the shipped weights, not the previews the original training runs wrote.
Also prints each render's mean colour next to the model's stored meanRGB (the target's mean).
"""
import argparse
import json
import struct
import zlib
from pathlib import Path

import numpy as np

CHANNELS = 12
HIDDEN = 96
FIRE_RATE = 0.5
DT = 1.0

KERNELS = np.array([
    [[0, 0, 0], [0, 1, 0], [0, 0, 0]],      # identity
    [[-1, 0, 1], [-2, 0, 2], [-1, 0, 1]],   # sobel_x
    [[-1, -2, -1], [0, 0, 0], [1, 2, 1]],   # sobel_y
    [[1, 2, 1], [2, -12, 2], [1, 2, 1]],    # laplacian
], np.float32)


def load_model(run):
    w = np.fromfile(run / "nca.bin", dtype="<f4")
    w1 = w[:HIDDEN * CHANNELS * 4].reshape(HIDDEN, CHANNELS * 4)
    b1 = w[HIDDEN * CHANNELS * 4:HIDDEN * CHANNELS * 4 + HIDDEN]
    w2 = w[HIDDEN * CHANNELS * 4 + HIDDEN:].reshape(CHANNELS, HIDDEN)
    return w1, b1, w2


def perceive(state):
    """state (H, W, C) -> (H, W, C * 4), value index = channel * 4 + filter."""
    out = np.zeros(state.shape + (4,), np.float32)
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            tap = np.roll(state, (-dy, -dx), axis=(0, 1))  # tap[y, x] = state[y + dy, x + dx]
            for k in range(4):
                weight = KERNELS[k, dy + 1, dx + 1]
                if weight != 0:
                    out[..., k] += weight * tap
    return out.reshape(state.shape[0], state.shape[1], CHANNELS * 4)


def grow(model, size, steps, rng):
    w1, b1, w2 = model
    state = np.zeros((size, size, CHANNELS), np.float32)
    for _ in range(steps):
        hidden = np.maximum(perceive(state) @ w1.T + b1, 0.0)
        delta = hidden @ w2.T
        fire = (rng.random((size, size, 1)) < FIRE_RATE).astype(np.float32)
        state = state + DT * delta * fire
    return np.clip(state[..., :3] + 0.5, 0.0, 1.0)


def write_png(path, rgb):
    """Write a (H, W, 3) float 0..1 array as an 8-bit RGB PNG with the standard library."""
    pixels = (rgb * 255.0 + 0.5).astype(np.uint8)
    h, w, _ = pixels.shape
    rows = b"".join(b"\x00" + pixels[y].tobytes() for y in range(h))

    def chunk(tag, data):
        body = tag + data
        return struct.pack(">I", len(data)) + body + struct.pack(">I", zlib.crc32(body) & 0xFFFFFFFF)

    png = (b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0))
           + chunk(b"IDAT", zlib.compress(rows, 9)) + chunk(b"IEND", b""))
    Path(path).write_bytes(png)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("models", help="folder with model0 ... model5")
    ap.add_argument("out", help="folder for the pictures")
    ap.add_argument("--size", type=int, default=128)
    ap.add_argument("--steps", type=int, default=200)
    ap.add_argument("--seed", type=int, default=0)
    args = ap.parse_args()

    models_dir, out_dir = Path(args.models), Path(args.out)
    out_dir.mkdir(parents=True, exist_ok=True)
    tiles = []
    for m in range(6):
        run = models_dir / f"model{m}"
        meta = json.loads((run / "nca.json").read_text())
        rgb = grow(load_model(run), args.size, args.steps, np.random.default_rng(args.seed + m))
        write_png(out_dir / f"model{m}.png", rgb)
        tiles.append(rgb)
        mean = rgb.reshape(-1, 3).mean(axis=0)
        print(f"model{m} {meta.get('colour', '')}: render mean {np.round(mean, 3).tolist()}  stored meanRGB {meta['meanRGB']}")
    gap = 4
    sheet = np.full((2 * args.size + 3 * gap, 3 * args.size + 4 * gap, 3), 1.0, np.float32)
    for m, tile in enumerate(tiles):
        row, col = divmod(m, 3)
        y, x = gap + row * (args.size + gap), gap + col * (args.size + gap)
        sheet[y:y + args.size, x:x + args.size] = tile
    write_png(out_dir / "contact_sheet.png", sheet)
    print(f"wrote {out_dir}/model0..5.png and contact_sheet.png")


if __name__ == "__main__":
    main()
