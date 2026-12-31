"""Bake the two map scales from yard coordinates. Run from root with numpy and Pillow."""

import re
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from track_plan import path

layout = Path("src/environment/layout.gd").read_text()


def vectors(name):
    block = layout.split("const " + name + " = [")[1].split("\n]")[0]
    return [
        tuple(map(float, s.split(","))) for s in re.findall(r"Vector\d\((.*?)\)", block)
    ]


def chart(span, size, name):
    scale = size / span
    rng = np.random.default_rng(47)
    n = np.arange(size, dtype="f") / scale - span / 2
    x, y = np.meshgrid(n, n)

    def noise(period):
        grid = rng.normal(size=(160, 160)).astype("f")
        a, b = x / period + 80, y / period + 80
        i, j = a.astype(int), b.astype(int)
        u, v = a - i, b - j
        return (
            (grid[j, i] * (1 - u) + grid[j, i + 1] * u) * (1 - v)
            + (grid[j + 1, i] * (1 - u) + grid[j + 1, i + 1] * u) * v
        ).astype("f")

    # Decorative meadow washes. Terrain features below use the actual layout.
    relief = noise(37) * 0.76 + noise(12) * 0.44 + noise(6) * 0.2
    for a, b, r, h in vectors("HILLS"):
        relief += h * np.maximum(0, 1 - ((x - a) ** 2 + (y - b) ** 2) / r**2) ** 2
    colors = [
        "#214e43",
        "#2d624e",
        "#407855",
        "#588954",
        "#749b57",
        "#92ac60",
        "#a6b865",
        "#bec775",
        "#d2ca81",
    ]
    index = np.clip(np.floor((relief + 1.9) * 2), 0, len(colors) - 1).astype(int)
    palette = np.array([list(bytes.fromhex(c[1:])) for c in colors], dtype="f")
    rgb = palette[index]
    rgb[np.diff(index, axis=0, prepend=index[:1]) != 0] *= 0.83
    rgb += (rng.normal(0, 3, x.shape) - np.gradient(relief, axis=0) * scale * 45)[
        :, :, None
    ]
    img = Image.fromarray(np.uint8(rgb.clip(0, 255)))
    draw = ImageDraw.Draw(img)

    def pt(a, b):
        return round(size / 2 + a * scale), round(size / 2 + b * scale)

    def patch(a, b, w, h, tone, rough=0.1):
        angle = np.linspace(0, 2 * np.pi, 100)
        rad = 1 + rough * (
            np.sin(angle * 3 + a)
            + 0.5 * np.sin(angle * 7 + b)
            + 0.3 * np.cos(angle * 11)
        )
        draw.polygon(
            [
                pt(i, j)
                for i, j in zip(
                    a + w * rad * np.cos(angle), b + h * rad * np.sin(angle)
                )
            ],
            tone,
        )

    # Grass hatching and clumps of clover at cartographic scale.
    for a, b in rng.uniform(-span / 2, span / 2, (2500, 2)):
        u = span / 900
        for k in [-1, 0, 1]:
            draw.line(
                [pt(a + k * u, b), pt(a + k * 2 * u, b - u * (3 - abs(k)))],
                "#345c3e",
                2,
            )
    for a, b, r, _ in vectors("SOILS"):
        patch(a, b, r, r, "#a58256")
    for a, b, r in vectors("SOLIDS"):
        for off, f, c in [
            (0.1, 1, "#293f36"),
            (0, 0.96, "#5a6052"),
            (-0.08, 0.82, "#93937a"),
            (-0.18, 0.55, "#b4ae8f"),
        ]:
            patch(a + off * r, b + off * r, r * f, r * f, c, 0.075)
    for a, b, r in vectors("CLEARINGS"):
        patch(a, b, 0.9 * r, 0.9 * r, "#c3ac71")
    for f, c in [
        (1.12, "#ddcf91"),
        (1.04, "#264e51"),
        (1, "#81d6cb"),
        (0.88, "#4eabbc"),
        (0.66, "#3685a3"),
    ]:
        patch(-25, -17, 5.4 * f, 7.2 * f, c, 0.075)
    for f, c in [
        (1, "#193d32"),
        (0.91, "#427847"),
        (0.72, "#81a54f"),
        (0.51, "#517840"),
        (0.26, "#453d2a"),
    ]:
        patch(-220, -265, 54 * f, 54 * f, c, 0.14)
    for angle in np.arange(0, 6.28, 0.48):
        patch(-220 + 39 * np.cos(angle), -265 + 39 * np.sin(angle), 10, 10, "#759e48")

    # Union the trail strokes before edging so junctions read as continuous.
    mask = Image.new("L", img.size)
    pen = ImageDraw.Draw(mask)
    for a, b, c, d, r in re.findall(
        r"\[Vector2\((.*?),(.*?)\),Vector2\((.*?),(.*?)\),([\d.]+)\]",
        layout.split("const TRAILS = [")[1].split("\n]")[0],
    ):
        ends = [pt(float(a), float(b)), pt(float(c), float(d))]
        width = max(3, round(float(r) * scale))
        pen.line(ends, 255, width)
        for end in ends:
            pen.ellipse(
                [
                    end[0] - width // 2,
                    end[1] - width // 2,
                    end[0] + width // 2,
                    end[1] + width // 2,
                ],
                255,
            )
    for w, c in [(9, "#353d30"), (5, "#ac8954"), (1, "#f7dea1")]:
        img.paste(c, mask=mask.filter(ImageFilter.MaxFilter(w)))
    if span > 200:
        points = [pt(*q) for q in path[::5]]
        for w, c in [(21, "#21372e"), (17, "#e4cca1"), (12, "#ac8052")]:
            draw.line(points + [points[0]], c, round(w * scale), joint="curve")
        for i in range(0, len(points) - 2, 5):
            draw.line(points[i : i + 2], "#ffedbb", 3)
        for d in [-380, 380]:
            draw.line([pt(d, -380), pt(d, 380)], "#273f31", 5)
            draw.line([pt(-380, d), pt(380, d)], "#273f31", 5)
    else:
        for a, b, w, h in [(4.6, -7.2, 6.6, 0.6), (6.4, -5.7, 4, 1.4)]:
            draw.rectangle([pt(a, b), pt(a + w, b + h)], "#fff3ce", "#523c24", 4)
        for i in range(8):
            for j in range(2):
                draw.rectangle(
                    [
                        pt(19 + i * 0.4, -11 + j * 0.4),
                        pt(19.4 + i * 0.4, -10.6 + j * 0.4),
                    ],
                    ["#fff3ca", "#262f28"][(i + j) % 2],
                )
    img.save("assets/ui/" + name + ".webp", quality=91)


chart(160, 2048, "settlement_chart")
chart(820, 2048, "meadow_chart")
