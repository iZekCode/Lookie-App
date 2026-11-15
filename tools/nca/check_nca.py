"""Check a packed nca.bin against the layout PaintLayer reads. Plain Python, no packages needed.

Usage:
  python3 -I tools/nca/check_nca.py Lookie/Resources/nca.bin
  python3 -I tools/nca/check_nca.py Lookie/Resources/nca.bin --split /tmp/nca-runs   # also cut it into run folders
  python3 -I tools/nca/check_nca.py Lookie/Resources/nca.bin --verify-models tools/nca/models

What it checks (the same things LookieTests/Engines/Paint/NCAModelFileTests.swift checks):
  - the size is exactly 6 models * 5856 weights + 6 means * 4 floats, in float32, 140640 bytes
  - every float is finite
  - each model has a non-zero w2 (a fresh, untrained model has w2 = 0) and weights of a sane size
  - each mean colour is (r, g, b, 0) with r, g, b in 0...1
  - the models are all different from each other
  - the colour of each mean matches the paint colour in its slot (red, blue, yellow, orange, green, purple)

--split writes <dir>/model0 ... model5, each with nca.bin and nca.json (meanRGB), the same shape train_nca.py
writes, so pack_models.py can pack them again. Packing the result must give the same bytes back.
--verify-models DIR packs DIR/model0 ... model5 the way pack_models.py does and says whether the bytes equal the file.
"""
import json
import struct
import sys
from pathlib import Path

CHANNELS = 12
HIDDEN = 96
INPUTS = CHANNELS * 4
W1 = HIDDEN * INPUTS
B1 = HIDDEN
W2 = CHANNELS * HIDDEN
WEIGHTS = W1 + B1 + W2
MODELS = 6
MEAN_FLOATS = 4
EXPECTED_BYTES = (MODELS * WEIGHTS + MODELS * MEAN_FLOATS) * 4
SLOT_NAMES = ["red", "blue", "yellow", "orange", "green", "purple"]
SLOT_USERS = ["Ladybug", "Butterfly", "unused", "Snail", "Frog", "unused"]
# Paint.colors in Lookie/Engines/Paint/Core/Paint.swift
PAINT_COLORS = [
    (0.97, 0.38, 0.40),
    (0.36, 0.64, 0.89),
    (0.97, 0.82, 0.10),
    (0.99, 0.55, 0.12),
    (0.08, 0.66, 0.35),
    (0.54, 0.42, 0.77),
]


def load(path):
    data = Path(path).read_bytes()
    if len(data) != EXPECTED_BYTES:
        sys.exit(f"{path}: {len(data)} bytes, expected {EXPECTED_BYTES}")
    return data, struct.unpack(f"<{len(data) // 4}f", data)


def check(floats):
    problems = []
    if not all(abs(x) < float("inf") and x == x for x in floats):
        problems.append("a float is NaN or infinite")
    sections = []
    for m in range(MODELS):
        w = floats[m * WEIGHTS:(m + 1) * WEIGHTS]
        sections.append(w)
        w1, b1, w2 = w[:W1], w[W1:W1 + B1], w[W1 + B1:]
        if not any(w2):
            problems.append(f"model {m}: w2 is all zero (untrained)")
        if max(map(abs, w1 + b1 + w2)) > 2.0:
            problems.append(f"model {m}: a weight is bigger than 2")
        if not any(w1):
            problems.append(f"model {m}: w1 is all zero")
        mean = floats[MODELS * WEIGHTS + m * MEAN_FLOATS:MODELS * WEIGHTS + (m + 1) * MEAN_FLOATS]
        if mean[3] != 0.0 or not all(0.0 <= c <= 1.0 for c in mean[:3]):
            problems.append(f"model {m}: mean {mean} is not (r, g, b, 0) with r, g, b in 0...1")
        else:
            strongest = lambda rgb: max(range(3), key=lambda i: rgb[i])
            if strongest(mean) != strongest(PAINT_COLORS[m]):
                problems.append(f"model {m}: mean colour does not look {SLOT_NAMES[m]}")
    for a in range(MODELS):
        for b in range(a + 1, MODELS):
            if sections[a] == sections[b]:
                problems.append(f"models {a} and {b} are identical")
    return problems


def split(floats, out_dir):
    out_dir = Path(out_dir)
    for m in range(MODELS):
        run = out_dir / f"model{m}"
        run.mkdir(parents=True, exist_ok=True)
        w = floats[m * WEIGHTS:(m + 1) * WEIGHTS]
        (run / "nca.bin").write_bytes(struct.pack(f"<{WEIGHTS}f", *w))
        mean = floats[MODELS * WEIGHTS + m * MEAN_FLOATS:MODELS * WEIGHTS + m * MEAN_FLOATS + 3]
        meta = {"slot": m, "colour": SLOT_NAMES[m], "character": SLOT_USERS[m],
                "meanRGB": [round(float(c), 4) for c in mean]}  # the training run rounded the mean to 4 places too
        (run / "nca.json").write_text(json.dumps(meta, indent=2) + "\n")
    print(f"wrote {MODELS} run folders under {out_dir}")


def verify_models(packed, models_dir):
    parts, means = [], []
    for m in range(MODELS):
        run = Path(models_dir) / f"model{m}"
        weights = (run / "nca.bin").read_bytes()
        if len(weights) != WEIGHTS * 4:
            sys.exit(f"{run}: {len(weights)} bytes, expected {WEIGHTS * 4}")
        parts.append(weights)
        mean = json.loads((run / "nca.json").read_text())["meanRGB"]
        means.append(struct.pack("<4f", *mean, 0.0))
    if b"".join(parts + means) != packed:
        sys.exit(f"{models_dir}: packing model0 to model5 does NOT give the same bytes as the file")
    print(f"{models_dir}: packing model0 to model5 gives the same {len(packed)} bytes")


def main():
    args = sys.argv[1:]
    if not args or args[0].startswith("-"):
        sys.exit(__doc__)
    data, floats = load(args[0])
    problems = check(floats)
    for p in problems:
        print("PROBLEM:", p)
    if problems:
        sys.exit(1)
    print(f"{args[0]}: ok ({len(data)} bytes, {MODELS} models of {WEIGHTS} weights, {MODELS} means)")
    if "--split" in args:
        split(floats, args[args.index("--split") + 1])
    if "--verify-models" in args:
        verify_models(data, args[args.index("--verify-models") + 1])


if __name__ == "__main__":
    main()
