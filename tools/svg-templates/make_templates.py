#!/usr/bin/env python3
"""Turns the dashed SVG pictures in Lookie/Resources/template-svg into
Lookie/Features/Templates/Core/TemplateDesign+SVGPictures.swift.

Each <path> of an SVG is one dashed line. The dashes are put back in order and joined into one
continuous line (the app cuts its own dashes again), so the voice guide can follow it from end to end.

Run from the repository root:  python3 tools/svg-templates/make_templates.py
"""

import math
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / "Lookie/Resources/template-svg"
TARGET = ROOT / "Lookie/Features/Templates/Core/TemplateDesign+SVGPictures.swift"

TITLES = {
    "geo-ellipse": "Elips", "balloon-outline": "Balon", "geo-kite": "Layang-layang", "geo-rhombus": "Belah Ketupat",
    "circle": "Lingkaran", "geo-octagon": "Segi Delapan", "flower-outline": "Bunga", "geo-triangle": "Segitiga",
    "heart": "Hati", "star-outline": "Bintang", "flower-yellow": "Bunga Kuning", "geo-square": "Persegi",
    "geo-star": "Bintang Lima", "geo-trefoil": "Daun Tiga", "tube": "Tabung", "geo-semicircle": "Setengah Lingkaran",
    "note": "Not Musik", "geo-trapeze": "Trapesium", "bow-2": "Pita", "rabbit-2": "Kelinci Manis",
    "rabbit": "Kelinci", "butterfly": "Kupu-kupu", "mochi": "Mochi", "star-yellow": "Bintang Kuning",
    "cloud-2": "Awan", "frog": "Katak", "flower-pink": "Bunga Merah Muda", "heart-orange": "Hati Oranye",
    "apple": "Apel", "chick": "Anak Ayam", "cat": "Kucing", "bear": "Beruang", "strawberry-2": "Stroberi",
    "hamster": "Hamster", "flower-blue-1": "Bunga Biru", "bear-2": "Beruang Kecil", "flower-small": "Bunga Kecil",
    "sun": "Matahari", "dog": "Anjing",
}

# Ten pictures per level, in the order of the file numbers (tpl-01 to tpl-10 are level 1, and so on).
PER_LEVEL = 10

# Dashes further apart than this (in SVG units) are separate lines, not one line with a gap.
APART = 80

TOKEN = re.compile(r"[A-Za-z]|-?\d+\.?\d*(?:e-?\d+)?")


def dist(a, b):
    return math.hypot(a[0] - b[0], a[1] - b[1])


def parse_dashes(d):
    """One dash per M: (start point, [segment]); a segment is ("L", p) or ("C", c1, c2, p)."""
    tokens = TOKEN.findall(d)
    i = 0
    dashes = []
    current = None
    pos = (0.0, 0.0)
    command = None

    def number():
        nonlocal i
        value = float(tokens[i])
        i += 1
        return value

    while i < len(tokens):
        if tokens[i].isalpha():
            command = tokens[i]
            i += 1
        if command == "M":
            pos = (number(), number())
            current = (pos, [])
            dashes.append(current)
            command = "L"
        elif command == "L":
            pos = (number(), number())
            current[1].append(("L", pos))
        elif command == "H":
            pos = (number(), pos[1])
            current[1].append(("L", pos))
        elif command == "V":
            pos = (pos[0], number())
            current[1].append(("L", pos))
        elif command == "C":
            c1 = (number(), number())
            c2 = (number(), number())
            pos = (number(), number())
            current[1].append(("C", c1, c2, pos))
        else:
            sys.exit(f"command {command!r} is not supported")
    return dashes


def end_of(dash):
    start, segments = dash
    return segments[-1][-1] if segments else start


def reverse(dash):
    start, segments = dash
    points = [start] + [s[-1] for s in segments]
    out = []
    for k in range(len(segments) - 1, -1, -1):
        seg = segments[k]
        if seg[0] == "L":
            out.append(("L", points[k]))
        else:
            out.append(("C", seg[2], seg[1], points[k]))
    return (end_of(dash), out)


def chain(dashes):
    """Orders the dashes along the line, flipping any that were drawn the other way round."""
    todo = list(dashes[1:])
    ordered = [dashes[0]]
    while todo:
        tip = end_of(ordered[-1])
        best = min(todo, key=lambda d: min(dist(tip, d[0]), dist(tip, end_of(d))))
        todo.remove(best)
        ordered.append(best if dist(tip, best[0]) <= dist(tip, end_of(best)) else reverse(best))
    return ordered


def fmt(value):
    text = f"{value:.2f}".rstrip("0").rstrip(".")
    return "0" if text in ("-0", "") else text


def path_string(dashes):
    ordered = chain(dashes)
    gaps = [g for g in (dist(end_of(a), b[0]) for a, b in zip(ordered, ordered[1:])) if g <= APART]
    parts = []
    for k, (start, segments) in enumerate(ordered):
        apart = k == 0 or dist(end_of(ordered[k - 1]), start) > APART
        parts.append(("M" if apart else "L") + f" {fmt(start[0])} {fmt(start[1])}")
        for seg in segments:
            if seg[0] == "L":
                parts.append(f"L {fmt(seg[1][0])} {fmt(seg[1][1])}")
            else:
                parts.append("C " + " ".join(f"{fmt(p[0])} {fmt(p[1])}" for p in seg[1:]))
    first, last = ordered[0][0], end_of(ordered[-1])
    typical = sorted(gaps)[len(gaps) // 2] if gaps else 0
    closes = len(ordered) > 2 and dist(first, last) <= max(typical * 1.6, 1)
    if closes:
        parts.append(f"L {fmt(first[0])} {fmt(first[1])}")
    return " ".join(parts), max(gaps, default=0), closes


def main():
    lines = [
        "//",
        "//  TemplateDesign+SVGPictures.swift",
        "//  Lookie",
        "//",
        "//  Created by Filbert Naldo Wijaya on 12/11/26.",
        "//",
        "",
        "import simd",
        "",
        "extension TemplateDesign {",
        "    // The pictures drawn in Figma (Resources/template-svg), made by tools/svg-templates/make_templates.py; do not edit by hand.",
        "    static let svgPictures: [TemplateDesign] = [",
    ]
    for number, file in enumerate(sorted(SOURCE.glob("tpl-*.svg"))):
        match = re.fullmatch(r"tpl-(\d+)-(.+)", file.stem)
        if not match:
            sys.exit(f"unexpected file name {file.name}")
        level, slug = (int(match.group(1)) - 1) // PER_LEVEL + 1, match.group(2)
        text = file.read_text()
        strings = []
        for tag in re.findall(r"<path[^>]*>", text):
            if 'fill="white"' in tag:
                continue
            d = re.search(r' d="([^"]*)"', tag).group(1)
            string, widest, closes = path_string(parse_dashes(d))
            strings.append(string)
            print(f"{file.stem}: {d.count('M')} dashes, widest bridge {widest:.0f}, {'closed' if closes else 'open'}")
        spread = float(re.search(r'data-spread="([\d.]+)"', text).group(1)) if "data-spread" in text else 1.0
        joined = ",\n                                      ".join(f'"{s}"' for s in strings)
        lines.append(f'        TemplateDesign(id: "{file.stem}", title: "{TITLES[slug]}", level: {level},')
        lines.append(f"                       art: OutlineArt(paths: [{joined}],")
        lines.append(f"                                       eyes: [], color: Paint.colors[{number % 6}], spread: {spread:g})),")
    lines += ["    ]", "}", ""]
    TARGET.write_text("\n".join(lines))
    print("wrote", TARGET.relative_to(ROOT))



if __name__ == "__main__":
    main()
