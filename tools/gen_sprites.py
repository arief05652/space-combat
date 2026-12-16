#!/usr/bin/env python3
"""Generate 10 pixel-art aircraft (top-down, nose up), 16x16 each, as PNGs + contact sheet.
Rows are ASCII art; each char is a palette key. '.' = transparent.
"""
import os
from PIL import Image

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "sprites")
os.makedirs(OUT, exist_ok=True)

PALETTE = {
    ".": ("alpha", (0, 0, 0, 0)),
    "D": ("dark", (30, 30, 42, 255)),
    "B": ("body", (84, 96, 140, 255)),
    "L": ("light", (165, 180, 225, 255)),
    "A": ("accent", (255, 170, 60, 255)),
    "E": ("engine", (255, 120, 40, 255)),
    "W": ("white", (235, 240, 255, 255)),
    "G": ("glass", (120, 200, 255, 255)),
    "R": ("red", (235, 80, 80, 255)),
    "C": ("cyan", (80, 220, 220, 255)),
    "Y": ("yellow", (250, 215, 90, 255)),
    "P": ("purple", (150, 110, 220, 255)),
    "Gr": ("green", (120, 230, 140, 255)),
    "Bl": ("blue", (90, 140, 255, 255)),
    "O": ("orange", (255, 140, 50, 255)),
}

# 16-wide, height varies. Nose up.
SHIPS = {
    "jet_fighter": [
        "......EEEE......",
        ".....EBBBBE.....",
        ".....DBBBBBD....",
        "L...DBLBBBD...L.",
        "L..DBLBGGBBD..L.",
        "L..DBLBGGBBD..L.",
        "LDDBLBBGGBBBDDL.",
        "LDBBBBBBBBBBBBDL",
        "LDBBBBBBBBBBBBDL",
        ".DBBBBBBBBBBBBD.",
        ".DBBBBBBBBBBBBD.",
        "..DBBBBBBBBBBD..",
        "...DBBBBBBBBD...",
        "....DBBBBBBD....",
        ".....DBBBBD.....",
        "......DBBD......",
    ],
    "helicopter": [
        "......L.L.......",
        "....LLLLLLLL....",
        "..LLBBBBBBBBLL..",
        ".LBBBBBGGGBBBL..",
        ".LBBBBBGGGBBBL..",
        ".LBBBBBGGGBBBL..",
        ".LBBBBBBBBBBBL..",
        "..LBBBBBBBBBL...",
        "...L..BBB..L....",
        "...L..DGD..L....",
        "...L..DGD..L....",
        "...L........L...",
        "...LL......LL...",
        "......L...L.....",
        "......DLLL......",
        ".......DDD......",
    ],
    "turboprop": [
        "...A........A...",
        "...A........A...",
        "..LLLLLLLLLLLL..",
        "..LBBBBBBBBBBL..",
        "..LBBBBBGGGBBL..",
        "..LBBBBBGGGBBL..",
        "..LBBBBBGGGBBL..",
        "..LBBBBBBBBBBL..",
        "..LBBBBBBBBBBL..",
        "..LLLLLLLLLLLL..",
        "...A........A...",
        "....BB....BB....",
        ".....DD..DD.....",
    ],
    "cargo": [
        "......EEEE......",
        ".....EBBBBE.....",
        "..LLDBBBBBBDLL..",
        "..LDBBBBBBBBDL..",
        "LLDBBBBBBBBBBDLL",
        "LDBBBBBBGGGBBDL.",
        "LDBBBBBBGGGBBDL.",
        "LDBBBBBBGGGBBDL.",
        "LDBBBBBBBBBBBBDL",
        "LLDBBBBBBBBBBDLL",
        "..LDBBBBBBBBDL..",
        "..LDBBBBBBBBDL..",
        "..LDBBBBBBBBDL..",
        "...DBBBBBBBBD...",
        "...DBBBBBBBBD...",
        "....DBBBBBBD....",
    ],
    "bomber": [
        ".....EEEE.......",
        "....EBBBBE......",
        "..AABBBBBBAA....",
        ".L.AABBBBBAA.L..",
        "L.AABBBBGBBAAL..",
        "L.AABBBBGBBAAL..",
        "L.AABBBBGBBAAL..",
        "LAAABBBBBBBAALL.",
        "L.AABBBBBBBAA.L.",
        ".L.AABBBBBAA.L..",
        "..AABBBBBBBAA...",
        "...ABBBBBBBA....",
        "....ABBBBBA.....",
        ".....ABBBA......",
        ".....AB.BA......",
        "......D.D.......",
    ],
    "seaplane": [
        "......EEEE......",
        ".....EBBBBE.....",
        "L...DBBBBBBD.L..",
        "L..DBBLBBBD..L..",
        "L.DBBLBGGBBD.L..",
        "LDBBLBBGGBBDDL..",
        "LDBBBBBBBBBBDL..",
        "LDBBBBBBBBBBDL..",
        "L.DBBBBBBBBBD.L.",
        "..DBBBBBBBBD...L",
        "..DBBBBBBBBD...L",
        "..DBBBBBBBBD...L",
        "...DBBBBBBD....L",
        "...DDDDDDDD.....",
        "..DBBBBBBBBD....",
        "..DBBBBBBBBD....",
    ],
    "drone": [
        "D..........D....",
        ".D........D.....",
        "..D..DDDD..D....",
        "....DBBBBD......",
        "....DBGGBD......",
        "....DBGGBD......",
        "....DBBBBD......",
        "..D..DDDD..D....",
        ".D........D.....",
        "D..........D....",
        "............D...",
        "...........D....",
        "............D...",
        "...........D....",
        "............D...",
        "...........D....",
    ],
    "airliner": [
        "......E..E......",
        ".....EB..BE.....",
        "....E..B..BE....",
        "......BBBB......",
        ".....BBBBBB.....",
        "L...BBBBBGBB.L..",
        "L..BBBBBGBB..LL.",
        "L..BBBBBBBBB.LL.",
        "L..BBBBBBBBB.LL.",
        "L..BBBBBBBBB.LL.",
        "L..BBBBBBBBB.LL.",
        ".L.BBBBBBBBB.LL.",
        "..BBBBBBBBBB...L",
        "..BBBBBBBBBB...L",
        "...BBBBBBBB.....",
        "....B.B..B.B....",
    ],
    "space_fighter": [
        ".....EEEE.......",
        "....EBBBBE......",
        "L..DBBBBBBD...L.",
        "L..DBLBGBBD...L.",
        "L.DBBLGGBBBD..L.",
        "LDBBLBGGGBBDL.L.",
        "LDBBBBBBBBBBDL..",
        "LDBBBBBBBBBBDL..",
        "LDBBBBBBBBBBDL..",
        ".DBBBBBBBBBBD...",
        "..DBBBBBBBBD....",
        "...DBBBBBBD.....",
        "....DBBBBD......",
        ".....DBBD.......",
        "......DD........",
    ],
    "biplane": [
        "..L......L......",
        "..L......L......",
        "..L......L......",
        "..LLLLLLLLL.....",
        "..LBBBBBBBGL....",
        "..LBBBBBBBBL....",
        "..LLLLLLLLLL....",
        "..L.B.B.B.BL....",
        "..L..BBB..L.....",
        "..L..DGD..L.....",
        "..L........L....",
        "..LL......LL....",
        "...L......L.....",
        "...L......L.....",
        "...L......L.....",
        "....DDDDDD......",
    ],
}

VARIATION_PALETTE = {
    "jet_fighter": {"A": "R"},
    "helicopter": {"A": "Gr"},
    "turboprop": {"A": "Y"},
    "cargo": {"A": "Bl"},
    "bomber": {"A": "Y"},
    "seaplane": {"A": "C"},
    "drone": {"A": "Bl"},
    "airliner": {"A": "R"},
    "space_fighter": {"A": "P"},
    "biplane": {"A": "R"},
}


def render(rows, palette_overrides=None):
    h = len(rows)
    w = len(rows[0])
    pal = dict(PALETTE)
    if palette_overrides:
        for k, v in palette_overrides.items():
            pal[k] = PALETTE[v]
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = img.load()
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            _, rgba = pal.get(ch, pal["."])
            if rgba[3] > 0:
                px[x, y] = rgba
    return img


def main():
    ships = []
    for name, rows in SHIPS.items():
        img = render(rows, VARIATION_PALETTE.get(name, {}))
        # pad to 16x16, centered
        if img.width != 16 or img.height != 16:
            canvas = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
            canvas.alpha_composite(img, ((16 - img.width) // 2, (16 - img.height) // 2))
            img = canvas
        ships.append((name, img))

    # contact sheet: 5 cols x 2 rows, each slot 16x16 + padding
    cw, ch = 16, 16
    pad = 2
    sheet = Image.new("RGBA", (cw * 5 + pad * 6, ch * 2 + pad * 3), (30, 30, 40, 255))
    for i, (name, img) in enumerate(ships):
        img.save(os.path.join(OUT, f"{name}.png"))
        x = pad + (i % 5) * (cw + pad)
        y = pad + (i // 5) * (ch + pad)
        sheet.alpha_composite(img, (x, y))
    sheet.save(os.path.join(OUT, "contact_sheet.png"))
    print(f"OK wrote {len(ships)} sprites to {OUT}")


if __name__ == "__main__":
    main()