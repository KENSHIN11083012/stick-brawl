"""Dibuja el burndown del documento (PNG) a partir de docs/diagramas/burndown.csv, solo con la biblioteca estandar.

CSV con cabecera; se usan las columnas que contengan "dia" o "iteracion" (etiqueta del eje X), "ideal" y "real"
(puntos restantes). Las filas van en orden de tiempo. Un valor vacio en "real" corta la linea real (dias futuros).

Uso: python -I tools/docs/burndown_chart.py [entrada.csv] [salida.png]
"""

from __future__ import annotations

import csv
import struct
import sys
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]

# Fuente de 5x7 pixeles (solo mayusculas, digitos y algunos signos).
FONT = {
    "0": "01110 10001 10011 10101 11001 10001 01110", "1": "00100 01100 00100 00100 00100 00100 01110",
    "2": "01110 10001 00001 00010 00100 01000 11111", "3": "11110 00001 00001 01110 00001 00001 11110",
    "4": "00010 00110 01010 10010 11111 00010 00010", "5": "11111 10000 11110 00001 00001 10001 01110",
    "6": "00110 01000 10000 11110 10001 10001 01110", "7": "11111 00001 00010 00100 01000 01000 01000",
    "8": "01110 10001 10001 01110 10001 10001 01110", "9": "01110 10001 10001 01111 00001 00010 01100",
    "A": "01110 10001 10001 11111 10001 10001 10001", "B": "11110 10001 10001 11110 10001 10001 11110",
    "C": "01110 10001 10000 10000 10000 10001 01110", "D": "11100 10010 10001 10001 10001 10010 11100",
    "E": "11111 10000 10000 11110 10000 10000 11111", "F": "11111 10000 10000 11110 10000 10000 10000",
    "G": "01110 10001 10000 10111 10001 10001 01111", "H": "10001 10001 10001 11111 10001 10001 10001",
    "I": "01110 00100 00100 00100 00100 00100 01110", "J": "00111 00010 00010 00010 00010 10010 01100",
    "K": "10001 10010 10100 11000 10100 10010 10001", "L": "10000 10000 10000 10000 10000 10000 11111",
    "M": "10001 11011 10101 10101 10001 10001 10001", "N": "10001 10001 11001 10101 10011 10001 10001",
    "O": "01110 10001 10001 10001 10001 10001 01110", "P": "11110 10001 10001 11110 10000 10000 10000",
    "Q": "01110 10001 10001 10001 10101 10010 01101", "R": "11110 10001 10001 11110 10100 10010 10001",
    "S": "01111 10000 10000 01110 00001 00001 11110", "T": "11111 00100 00100 00100 00100 00100 00100",
    "U": "10001 10001 10001 10001 10001 10001 01110", "V": "10001 10001 10001 10001 10001 01010 00100",
    "W": "10001 10001 10001 10101 10101 10101 01010", "X": "10001 10001 01010 00100 01010 10001 10001",
    "Y": "10001 10001 01010 00100 00100 00100 00100", "Z": "11111 00001 00010 00100 01000 10000 11111",
    "-": "00000 00000 00000 11111 00000 00000 00000", ".": "00000 00000 00000 00000 00000 01100 01100",
    ":": "00000 01100 01100 00000 01100 01100 00000", "/": "00001 00010 00010 00100 01000 01000 10000",
    "(": "00010 00100 01000 01000 01000 00100 00010", ")": "01000 00100 00010 00010 00010 00100 01000",
    " ": "00000 00000 00000 00000 00000 00000 00000",
}
ACCENTS = str.maketrans("ÁÉÍÓÚÜÑáéíóúüñ", "AEIOUUNAEIOUUN")


class Canvas:
    def __init__(self, w: int, h: int) -> None:
        self.w, self.h = w, h
        self.px = bytearray(b"\xff" * (w * h * 3))

    def set(self, x: int, y: int, c: tuple[int, int, int]) -> None:
        if 0 <= x < self.w and 0 <= y < self.h:
            i = (y * self.w + x) * 3
            self.px[i : i + 3] = bytes(c)

    def rect(self, x0: int, y0: int, x1: int, y1: int, c: tuple[int, int, int]) -> None:
        for y in range(max(0, y0), min(self.h, y1)):
            for x in range(max(0, x0), min(self.w, x1)):
                self.set(x, y, c)

    def line(self, x0: float, y0: float, x1: float, y1: float, c: tuple[int, int, int], width: int = 3,
             dash: int = 0) -> None:
        steps = int(max(abs(x1 - x0), abs(y1 - y0))) + 1
        for s in range(steps + 1):
            if dash and (s // dash) % 2 == 1:
                continue
            t = s / steps
            x, y = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t
            r = width // 2
            self.rect(int(x) - r, int(y) - r, int(x) - r + width, int(y) - r + width, c)

    def text(self, x: int, y: int, s: str, c: tuple[int, int, int] = (40, 40, 40), scale: int = 2) -> int:
        for ch in s.translate(ACCENTS).upper():
            rows = FONT.get(ch, FONT[" "]).split()
            for ry, row in enumerate(rows):
                for rx, bit in enumerate(row):
                    if bit == "1":
                        self.rect(x + rx * scale, y + ry * scale, x + (rx + 1) * scale, y + (ry + 1) * scale, c)
            x += 6 * scale
        return x

    @staticmethod
    def text_width(s: str, scale: int = 2) -> int:
        return len(s) * 6 * scale

    def png(self) -> bytes:
        raw = b"".join(b"\x00" + bytes(self.px[y * self.w * 3 : (y + 1) * self.w * 3]) for y in range(self.h))

        def chunk(tag: bytes, data: bytes) -> bytes:
            return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)

        ihdr = struct.pack(">IIBBBBB", self.w, self.h, 8, 2, 0, 0, 0)
        return b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b"")


def read(path: Path) -> tuple[list[str], list[float | None], list[float | None]]:
    with path.open(encoding="utf-8-sig", newline="") as f:
        rows = list(csv.DictReader(f))
    if not rows:
        raise SystemExit(f"{path}: sin filas")
    keys = list(rows[0].keys())

    def find(*names: str) -> str | None:
        for k in keys:
            if any(n in k.lower() for n in names):
                return k
        return None

    k_day, k_it = find("dia", "fecha"), find("iteracion")
    k_ideal, k_real = find("ideal"), find("real")
    if k_ideal is None or k_real is None:
        raise SystemExit(f"{path}: faltan columnas ideal/real ({keys})")

    def num(v: str | None) -> float | None:
        v = (v or "").strip().replace(",", ".")
        try:
            return float(v)
        except ValueError:
            return None

    labels = []
    for r in rows:
        parts = [r.get(k_it, "") if k_it else "", r.get(k_day, "") if k_day else ""]
        labels.append(" ".join(p.strip() for p in parts if p and p.strip()))
    return labels, [num(r[k_ideal]) for r in rows], [num(r[k_real]) for r in rows]


def draw(labels: list[str], ideal: list[float | None], real: list[float | None], out: Path) -> None:
    W, H = 1400, 760
    L, R, T, B = 130, 60, 70, 140
    cv = Canvas(W, H)
    vals = [v for v in ideal + real if v is not None]
    top = max(vals) if vals else 1.0
    step = 10 ** max(0, len(str(int(top))) - 1)
    top = (int(top / step) + 1) * step
    n = len(labels)

    def px(i: int) -> float:
        return L + (W - L - R) * (i / max(1, n - 1))

    def py(v: float) -> float:
        return H - B - (H - T - B) * (v / top)

    grid, axis = (225, 225, 225), (60, 60, 60)
    ticks = 5
    for k in range(ticks + 1):
        v = top * k / ticks
        y = int(py(v))
        cv.line(L, y, W - R, y, grid, 1)
        lab = str(int(v))
        cv.text(L - 14 - Canvas.text_width(lab), y - 7, lab)
    cv.line(L, T, L, H - B, axis, 2)
    cv.line(L, H - B, W - R, H - B, axis, 2)
    every = max(1, n // 14)
    for i, lab in enumerate(labels):
        x = int(px(i))
        cv.line(x, H - B, x, H - B + 8, axis, 2)
        if i % every == 0 or i == n - 1:
            # Etiqueta vertical: un caracter por linea seria ilegible; se escribe en dos renglones si es larga.
            short = lab if len(lab) <= 18 else lab[:18]
            cv.text(x - Canvas.text_width(short, 1) // 2, H - B + 16 + (i % 2) * 14, short, scale=1)

    blue, gray = (31, 78, 160), (150, 150, 150)
    prev = None
    for i, v in enumerate(ideal):
        if v is None:
            prev = None
            continue
        if prev is not None:
            cv.line(px(prev[0]), py(prev[1]), px(i), py(v), gray, 3, dash=10)
        prev = (i, v)
    prev = None
    for i, v in enumerate(real):
        if v is None:
            prev = None
            continue
        if prev is not None:
            cv.line(px(prev[0]), py(prev[1]), px(i), py(v), blue, 4)
        cv.rect(int(px(i)) - 5, int(py(v)) - 5, int(px(i)) + 6, int(py(v)) + 6, blue)
        prev = (i, v)

    cv.text(L, 24, "BURNDOWN DEL PROYECTO (PUNTOS DE HISTORIA RESTANTES)", (20, 40, 90), 3)
    cv.text(20, T - 30, "PUNTOS", axis)
    cv.text(W // 2 - 90, H - 50, "ITERACION Y DIA", axis)
    lx, ly = W - R - 330, T + 10
    cv.line(lx, ly + 7, lx + 50, ly + 7, gray, 3, dash=10)
    cv.text(lx + 62, ly, "IDEAL", axis)
    cv.line(lx + 150, ly + 7, lx + 200, ly + 7, blue, 4)
    cv.text(lx + 212, ly, "REAL", axis)
    out.write_bytes(cv.png())
    print(f"burndown: {out} ({n} puntos)")


if __name__ == "__main__":
    src = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / "docs" / "diagramas" / "burndown.csv"
    dst = Path(sys.argv[2]) if len(sys.argv) > 2 else src.with_suffix(".png")
    draw(*read(src), dst)
