"""Pack trained NCA models into the one file the app loads (Lookie/Resources/nca.bin).

Ported from PuffyPond2 tools/nca/pack_models.py. Same byte layout; the file sizes are now worked out from the
channel and hidden counts, and the paths point at Lookie.

Layout (float32, little-endian): the weights of every model in order (each 5856 floats), then every model's
mean colour as 4 floats (r, g, b, 0). The order must match Paint.colors in Lookie/Engines/Paint/Core/Paint.swift.

Usage (red blue yellow orange green purple, the order of Paint.colors; the butterfly's blue and green and the
ladybug's red and orange are trained on their own targets in tools/nca/targets/<animal>/, yellow and purple reuse
the octopus models):
  python pack_models.py Lookie/Resources/nca.bin runs/ladybug/red runs/butterfly/blue runs/octopus/yellow \
      runs/ladybug/orange runs/butterfly/green runs/octopus/purple

Each run folder is what train_nca.py writes: nca.bin (one model) and nca.json (holds meanRGB).
tools/nca/check_nca.py --split can cut a packed file back into run folders like these.
"""
import json
import sys
from pathlib import Path

import numpy as np

CHANNELS = 12
HIDDEN = 96
WEIGHTS = HIDDEN * CHANNELS * 4 + HIDDEN + CHANNELS * HIDDEN  # w1 + b1 + w2 = 5856


def main():
    if len(sys.argv) < 3:
        sys.exit(__doc__)
    out, runs = Path(sys.argv[1]), [Path(p) for p in sys.argv[2:]]
    weights, means = [], []
    for run in runs:
        w = np.fromfile(run / "nca.bin", dtype="<f4")
        if w.size != WEIGHTS:
            sys.exit(f"{run}: expected {WEIGHTS} floats, got {w.size}")
        weights.append(w)
        mean = json.loads((run / "nca.json").read_text())["meanRGB"]
        means.append(np.array([*mean, 0.0], dtype="<f4"))
    blob = np.concatenate(weights + means).astype("<f4")
    out.write_bytes(blob.tobytes())
    print(f"{len(runs)} models -> {out} ({blob.size} floats, {out.stat().st_size} bytes)")


if __name__ == "__main__":
    main()
