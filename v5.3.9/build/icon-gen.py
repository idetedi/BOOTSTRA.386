#!/usr/bin/env python3
"""Genera los SVG de los glifos de BOOTSTRA.386 a partir de la fuente EGA.

Cada glifo es una cadena de caracteres de la fuente, dibujada sobre la
rejilla de texto (una columna de 8 px y una fila de 14 px por carácter),
en cada color de la paleta. El Sass los pide con dos-glyph(nombre, color),
que devuelve "<nombre>-<color>.svg".

Uso: python3 build/icon-gen.py <fuente.otf> <carpeta-de-salida>
"""
import sys
from pathlib import Path

from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.transformPen import TransformPen
from fontTools.ttLib import TTFont

# nombre -> cadena que se dibuja
GLYPHS = {
    "left-brace": "[",
    "right-brace": "]",
    "hyphen": "-",
    "arrow-up": "\u25b2",              # ▲
    "arrow-down": "\u25bc",            # ▼
    "arrow-left": "\u25c4",            # ◄
    "arrow-right": "\u25ba",           # ►
    "shade-25": "\u2591",              # ░
    "shade-50": "\u2592",              # ▒
    "shade-75": "\u2593",              # ▓
    "shade-100": "\u2588",             # █
    "checkbox-unchecked": "[ ]",
    "checkbox-checked": "[X]",
    "checkbox-indeterminate": "[-]",
    "radio-unchecked": "( )",
    "radio-checked": "(\u2022)",       # (•)
    "switch-off": "\u2588\u2591\u2591",  # █░░
    "switch-on": "\u2591\u2591\u2588",   # ░░█
    "grid": "\u253c\u2584",            # ┼▄
}

# Los cuatro grises de la paleta EGA que usa el Sass (_variables.scss)
COLORS = {
    "black": "#000000",
    "grayDark": "#555555",
    "grayLight": "#aaaaaa",
    "white": "#ffffff",
}

ROW_PX = 14  # alto de una fila de texto en píxeles


def render(font, text, color):
    cmap = font.getBestCmap()
    glyphs = font.getGlyphSet()
    hmtx = font["hmtx"]
    ascent = font["hhea"].ascent
    height = ascent - font["hhea"].descent  # unidades por fila

    pen = SVGPathPen(glyphs)
    x = 0
    for ch in text:
        name = cmap.get(ord(ch))
        if name is None:
            raise SystemExit(f"La fuente no tiene el carácter {ch!r} (U+{ord(ch):04X})")
        # La fuente mide y hacia arriba y el SVG hacia abajo: se invierte el eje
        glyphs[name].draw(TransformPen(pen, (1, 0, 0, -1, x, ascent)))
        x += hmtx[name][0]

    width_px = round(x * ROW_PX / height)
    return (
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{width_px}" height="{ROW_PX}" '
        f'viewBox="0 0 {x} {height}" shape-rendering="crispEdges">'
        f'<path fill="{color}" d="{pen.getCommands()}"/></svg>\n'
    )


def main():
    if len(sys.argv) != 3:
        raise SystemExit("Uso: python3 build/icon-gen.py <fuente.otf> <carpeta-de-salida>")
    font = TTFont(sys.argv[1])
    out = Path(sys.argv[2])
    out.mkdir(parents=True, exist_ok=True)
    n = 0
    for name, text in GLYPHS.items():
        for cname, hexcolor in COLORS.items():
            (out / f"{name}-{cname}.svg").write_text(render(font, text, hexcolor), encoding="utf-8")
            n += 1
    print(f"{n} SVG generados en {out}")


if __name__ == "__main__":
    main()
