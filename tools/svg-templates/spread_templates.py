#!/usr/bin/env python3
"""Makes the later pictures of Lookie/Resources/template-svg bigger, so they ask for a wider sweep of the arm.

The picture keeps its shape: it is scaled up around its own middle, never stretched, and kept inside the
1600 x 1000 page. The factor grows from 1 for tpl-01 to MAX_SPREAD for tpl-40. The factor used is written on the
<svg> tag as data-spread, and make_templates.py hands it to the app. A file that already has data-spread is skipped,
so the script can be run again safely.

Run from the repository root:  python3 tools/svg-templates/spread_templates.py
"""

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / "Lookie/Resources/template-svg"
WIDTH, HEIGHT, MARGIN = 1600, 1000, 24
MAX_SPREAD = 1.25
LAST = 40

TOKEN = re.compile(r"[A-Za-z]|-?\d+\.?\d*(?:e-?\d+)?")


def wanted(number):
    return 1 + (MAX_SPREAD - 1) * (number - 1) / (LAST - 1)


def walk(d, place):
    """Calls place(kind, value) for every number of a path (kind is 'x' or 'y') and gives back the new text."""
    tokens = TOKEN.findall(d)
    out, command, axis = [], None, 0
    for token in tokens:
        if token.isalpha():
            command, axis = token, 0
            if command not in "MLCHV":
                sys.exit(f"command {command!r} is not supported")
            out.append(token)
            continue
        kind = "x" if command == "H" else "y" if command == "V" else "xy"[axis % 2]
        out.append(place(kind, float(token)))
        axis += 1
    return out


def bounds(paths):
    xs, ys = [], []

    def see(kind, value):
        (xs if kind == "x" else ys).append(value)
        return ""

    for d in paths:
        walk(d, see)
    return min(xs), max(xs), min(ys), max(ys)


def fmt(value):
    text = f"{value:.3f}".rstrip("0").rstrip(".")
    return "0" if text in ("-0", "") else text


def main():
    for file in sorted(SOURCE.glob("tpl-*.svg")):
        number = int(re.match(r"tpl-(\d+)-", file.name).group(1))
        text = file.read_text()
        if "data-spread" in text:
            print(f"{file.name}: already done")
            continue
        tags = [t for t in re.findall(r"<path[^>]*>", text) if 'fill="white"' not in t]
        paths = [re.search(r' d="([^"]*)"', t).group(1) for t in tags]
        x0, x1, y0, y1 = bounds(paths)
        mid_x, mid_y = (x0 + x1) / 2, (y0 + y1) / 2
        room = min((WIDTH / 2 - MARGIN) / max(x1 - mid_x, mid_x - x0), (HEIGHT / 2 - MARGIN) / max(y1 - mid_y, mid_y - y0))
        factor = min(wanted(number), room)
        # The picture stays on the same middle as before; only its size changes.
        shift_x, shift_y = WIDTH / 2 - mid_x, HEIGHT / 2 - mid_y

        def place(kind, value):
            centre, shift = (mid_x, shift_x) if kind == "x" else (mid_y, shift_y)
            return fmt(centre + (value - centre) * factor + shift)

        for tag, d in zip(tags, paths):
            new_tag = tag.replace(f' d="{d}"', f' d="{" ".join(walk(d, place))}"')
            text = text.replace(tag, new_tag)
        text = text.replace("<svg ", f'<svg data-spread="{factor:.3f}" ', 1)
        file.write_text(text)
        print(f"{file.name}: x{factor:.3f}")


if __name__ == "__main__":
    main()
