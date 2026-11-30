#!/usr/bin/env python3
"""Dev tool (M003): draws the Command Center's evidence board, the texture
the game puts in its frame (assets/graphics/hq/template_evidence_board.png,
replaceable by custom/graphics/hq/evidence_board.png). 2800 x 950 px for a
5.6 x 1.9 m board. Pins (u, v in 0..1) and threads are written to
src/hq/evidence_pins.gd for the 3D pins and red threads (EvidenceBoard). Fonts: Barlow Condensed (headlines, hand
printing), IBM Plex Mono (typed logs), IBM Plex Sans (body text).
Usage: python3 tools/branding/make_evidence_board.py
"""
import math
import os
import random

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../..")
OUT = os.path.join(ROOT, "assets/graphics/hq")
F_BOLD = os.path.join(ROOT, "assets/fonts/barlow_condensed/BarlowCondensed-Bold.ttf")
F_SEMI = os.path.join(ROOT, "assets/fonts/barlow_condensed/BarlowCondensed-SemiBold.ttf")
F_MED = os.path.join(ROOT, "assets/fonts/barlow_condensed/BarlowCondensed-Medium.ttf")
F_MONO = os.path.join(ROOT, "assets/fonts/ibm_plex_mono/IBMPlexMono-Regular.ttf")
F_SANS = os.path.join(ROOT, "assets/fonts/ibm_plex_sans/IBMPlexSans-VariableFont.ttf")

W, H = 2800, 950
rnd = random.Random(30)
PAPER = (214, 206, 186)
NEWS = (200, 194, 178)
INK = (34, 38, 52)
RED = (151, 87, 76)
pins = []          # (u, v, colour name)
threads = []       # pairs of pin indices


def font(path, size):
    return ImageFont.truetype(path, size)


def noise_paper(w, h, base, amount=10):
    img = Image.new("RGBA", (w, h), base + (255,))
    px = img.load()
    for y in range(h):
        for x in range(w):
            n = rnd.randint(-amount, amount)
            r, g, b, a = px[x, y]
            px[x, y] = (max(0, min(255, r + n)), max(0, min(255, g + n)), max(0, min(255, b + n)), 255)
    return img


def wrap(d, text, f, width):
    words, lines, cur = text.split(), [], ""
    for w in words:
        t = (cur + " " + w).strip()
        if d.textlength(t, font=f) > width and cur:
            lines.append(cur)
            cur = w
        else:
            cur = t
    lines.append(cur)
    return lines


def body_lines(d, x, y, w, h, f, colour, seed):
    # greyed body text: real words would be unreadable at this size anyway
    r = random.Random(seed)
    lh = f.size + 4
    yy = y
    while yy < y + h - lh:
        ln = r.randint(int(w * 0.6), w)
        d.line([(x, yy + lh * 0.55), (x + ln, yy + lh * 0.55)], fill=colour, width=max(2, f.size // 4))
        yy += lh


def clipping(w, h, masthead, headline, seed):
    img = noise_paper(w, h, NEWS, 8)
    d = ImageDraw.Draw(img)
    d.text((14, 10), masthead, font=font(F_SEMI, 22), fill=(60, 58, 54))
    d.line([(10, 40), (w - 10, 40)], fill=(70, 66, 60), width=2)
    fh = font(F_BOLD, 44)
    y = 48
    for ln in wrap(d, headline, fh, w - 28):
        d.text((14, y), ln, font=fh, fill=(28, 28, 30))
        y += 46
    y += 8
    col = (w - 36) // 2
    body_lines(d, 14, y, col, h - y - 12, font(F_SANS, 11), (110, 106, 98), seed)
    body_lines(d, 22 + col, y, col, h - y - 12, font(F_SANS, 11), (110, 106, 98), seed + 1)
    return img


def photo(w, h, kind, caption=None, polaroid=False):
    pw, ph = w - 24, h - (70 if polaroid else 24)
    p = Image.new("L", (pw, ph), 40)
    d = ImageDraw.Draw(p)
    if kind == "farm":
        for y in range(ph):
            d.line([(0, y), (pw, y)], fill=int(30 + 30 * y / ph))
        pts = [(0, ph * 0.62)]
        for i in range(40):
            pts.append((pw * i / 39, ph * (0.42 + 0.1 * math.sin(i * 1.7) + rnd.uniform(-0.04, 0.04))))
        pts += [(pw, ph), (0, ph)]
        d.polygon(pts, fill=18)
        hx, hy = pw * 0.38, ph * 0.58
        d.polygon([(hx, hy), (hx + 120, hy), (hx + 120, hy + 70), (hx, hy + 70)], fill=12)
        d.polygon([(hx - 10, hy), (hx + 60, hy - 45), (hx + 130, hy)], fill=10)
        d.rectangle((hx + 74, hy + 22, hx + 92, hy + 40), fill=215)
        d.rectangle((0, ph * 0.86, pw, ph), fill=22)
    elif kind == "mast":
        for y in range(ph):
            d.line([(0, y), (pw, y)], fill=int(150 - 90 * y / ph))
        cx = pw * 0.55
        for i in range(30):
            y0 = ph * 0.08 + i * ph * 0.028
            wdt = 4 + i * 0.6
            d.line([(cx - wdt, y0), (cx + wdt, y0 + ph * 0.028)], fill=25, width=1)
            d.line([(cx + wdt, y0), (cx - wdt, y0 + ph * 0.028)], fill=25, width=1)
        d.line([(cx - 4, ph * 0.08), (cx - 22, ph * 0.92)], fill=20, width=2)
        d.line([(cx + 4, ph * 0.08), (cx + 22, ph * 0.92)], fill=20, width=2)
        for gx in (-pw * 0.5, pw * 0.45):
            d.line([(cx, ph * 0.3), (cx + gx, ph)], fill=60, width=1)
        d.ellipse((cx - 4, ph * 0.06 - 4, cx + 4, ph * 0.06 + 4), fill=235)
        d.rectangle((0, ph * 0.88, pw, ph), fill=30)
    elif kind == "lake":
        for y in range(ph):
            d.line([(0, y), (pw, y)], fill=int(170 - 40 * y / ph) if y < ph * 0.45 else int(120 - 50 * (y - ph * 0.45) / ph))
        d.polygon([(0, ph * 0.45), (pw * 0.3, ph * 0.4), (pw * 0.7, ph * 0.43), (pw, ph * 0.39), (pw, ph * 0.47), (0, ph * 0.47)], fill=55)
        for i in range(60):
            x = rnd.uniform(0, pw * 0.35)
            d.line([(x, ph), (x + rnd.uniform(-6, 6), ph * rnd.uniform(0.7, 0.85))], fill=30, width=2)
        d.rectangle((pw * 0.66, ph * 0.36, pw * 0.66 + 5, ph * 0.44), fill=22)        # someone on the far shore?
        p = p.filter(ImageFilter.GaussianBlur(1.2))
        d = ImageDraw.Draw(p)
    elif kind == "ring":
        d.rectangle((0, 0, pw, ph), fill=70)
        cx, cy = pw * 0.5, ph * 0.52
        for r, wd in ((ph * 0.36, 9), (ph * 0.25, 5)):
            d.ellipse((cx - r, cy - r * 0.8, cx + r, cy + r * 0.8), outline=18, width=wd)
        d.ellipse((cx - 60, cy - 120, cx + 160, cy + 40), fill=None)
        for i in range(400):
            x, y = rnd.uniform(0, pw), rnd.uniform(0, ph)
            d.point((x, y), fill=rnd.randint(40, 100))
        glare = Image.new("L", (pw, ph), 0)
        ImageDraw.Draw(glare).ellipse((pw * 0.1, ph * 0.0, pw * 0.5, ph * 0.35), fill=90)
        glare = glare.filter(ImageFilter.GaussianBlur(30))
        p = Image.eval(Image.merge("L", [p]), lambda v: v)
        p = Image.composite(Image.new("L", (pw, ph), 255), p, glare.point(lambda v: v // 2))
        d = ImageDraw.Draw(p)
    elif kind == "trees":
        for y in range(ph):
            d.line([(0, y), (pw, y)], fill=int(60 + 20 * y / ph))
        for i in range(14):
            x = rnd.uniform(0, pw)
            d.rectangle((x, 0, x + rnd.uniform(6, 18), ph), fill=rnd.randint(15, 35))
        d.ellipse((pw * 0.55, ph * 0.25, pw * 0.62, ph * 0.7), fill=150)       # a pale smear between the trees
        p = p.filter(ImageFilter.GaussianBlur(2.4))
        d = ImageDraw.Draw(p)
    # film grain and a vignette
    px = p.load()
    for y in range(ph):
        for x in range(pw):
            v = px[x, y] + rnd.randint(-14, 14)
            dx, dy = (x / pw - 0.5) * 2, (y / ph - 0.5) * 2
            v = int(v * (1.0 - 0.35 * (dx * dx + dy * dy) * 0.5))
            px[x, y] = max(0, min(255, v))
    tone = Image.merge("RGB", [p.point(lambda v: min(255, int(v * 1.05))), p, p.point(lambda v: int(v * 0.92))])
    frame = Image.new("RGBA", (w, h), (232, 228, 216, 255))
    frame.paste(tone, (12, 12))
    if caption:
        d2 = ImageDraw.Draw(frame)
        fc = font(F_MED, 30)
        d2.text((16, ph + 18), caption, font=fc, fill=INK)
    return frame


def card(w, h, text, colour=(226, 214, 150), lines=True, size=38, ink=INK):
    img = noise_paper(w, h, colour, 6)
    d = ImageDraw.Draw(img)
    if lines:
        for y in range(46, h, 34):
            d.line([(8, y), (w - 8, y)], fill=(150, 160, 190), width=1)
        d.line([(40, 0), (40, h)], fill=(200, 120, 110), width=1)
    f = font(F_MED, size)
    y = 14
    for ln in wrap(d, text, f, w - 64):
        d.text((48, y), ln, font=f, fill=ink)
        y += size + 2
    return img


def log_sheet(w, h):
    img = noise_paper(w, h, (226, 222, 208), 6)
    d = ImageDraw.Draw(img)
    fm = font(F_MONO, 19)
    d.text((18, 14), "LISTENING LOG  CH 3  1420.4 kHz", font=font(F_MONO, 21), fill=(30, 30, 34))
    d.line([(18, 44), (w - 18, 44)], fill=(40, 40, 40), width=2)
    rows = ["02:11  CARRIER KEYED  11 PULSES", "       0.19 s / 0.38 s", "02:34  AGAIN. SAME.", "02:57  AGAIN.  (23 MIN?)",
            "03:20  AGAIN.", "03:43  -- NOTHING --", "03:51  DOGS. ALL OF THEM.", "04:06  CARRIER, WEAKER", "",
            "BEARING  047  (RIDGE?)", "         NOT THE MAST.", "         SOMETHING BEHIND IT"]
    y = 56
    for r in rows:
        d.text((18, y), r, font=fm, fill=(36, 36, 44))
        y += 27
    d.ellipse((w - 150, 300, w - 30, 360), outline=RED, width=3)
    return img


def strip_chart(w, h):
    img = noise_paper(w, h, (226, 226, 214), 4)
    d = ImageDraw.Draw(img)
    for x in range(0, w, 20):
        d.line([(x, 0), (x, h)], fill=(170, 200, 190), width=1)
    for y in range(0, h, 20):
        d.line([(0, y), (w, y)], fill=(170, 200, 190), width=1)
    pts = []
    for i in range(w):
        t = i / w
        y = h * 0.6 + math.sin(i * 0.3) * 3 + rnd.uniform(-3, 3)
        if 0.45 < t < 0.75:
            key = 1 if int((t - 0.45) * 60) % 3 != 2 else 0
            y -= key * 50 * math.sin(math.pi * (t - 0.45) / 0.3)
        pts.append((i, y))
    d.line(pts, fill=(60, 40, 110), width=2)
    d.text((10, 6), "PEN 2  10 mm/s", font=font(F_MONO, 15), fill=(60, 60, 70))
    return img


def region_map(w, h):
    img = noise_paper(w, h, (218, 208, 180), 6)
    d = ImageDraw.Draw(img)
    sx, sy = w / 3000.0, h / 2400.0
    # woods north and west, fields, the town, the river and the lake
    for i in range(160):
        x, y = rnd.uniform(0, 3000), rnd.uniform(0, 900)
        r = rnd.uniform(20, 60)
        d.ellipse(((x - r) * sx, (y - r) * sy, (x + r) * sx, (y + r) * sy), fill=(150, 162, 120))
    for gx in range(0, 3000, 170):
        for gy in range(1000, 2400, 130):
            if rnd.random() < 0.7:
                c = rnd.choice([(196, 184, 140), (176, 170, 120), (186, 160, 120), (166, 176, 128)])
                d.rectangle((gx * sx + 1, gy * sy + 1, (gx + 168) * sx - 1, (gy + 128) * sy - 1), fill=c)
    river = [(1160, 0), (1130, 260), (1060, 560), (1075, 820), (1095, 1000), (1085, 1180), (1050, 1380), (985, 1560), (1000, 1800), (1140, 2080), (1260, 2400)]
    d.line([(x * sx, y * sy) for x, y in river], fill=(100, 130, 150), width=5)
    d.ellipse(((2380 - 320) * sx, (560 - 190) * sy, (2380 + 320) * sx, (560 + 190) * sy), fill=(110, 140, 156))
    for x in range(1150, 1960, 100):
        d.line([(x * sx, 1000 * sy), (x * sx, 1500 * sy)], fill=(120, 112, 100), width=2)
    for y in range(1050, 1460, 100):
        d.line([(1150 * sx, y * sy), (1950 * sx, y * sy)], fill=(120, 112, 100), width=3 if y == 1250 else 2)
    d.line([(0, 1700 * sy), (3000 * sx, 1480 * sy)], fill=(60, 60, 60), width=2)
    d.text((10, 8), "COUNTY SURVEY  1:25 000", font=font(F_SEMI, 22), fill=(70, 64, 54))
    # circled in red: the farmhouse, the lake, the ridge, the station
    marks = [(470, 470, "?"), (2380, 560, ""), (2640, 240, "MAST"), (1600, 1228, "US")]
    for x, y, t in marks:
        r = 26
        d.ellipse((x * sx - r, y * sy - r, x * sx + r, y * sy + r), outline=RED, width=4)
        if t:
            d.text((x * sx + r + 4, y * sy - r), t, font=font(F_SEMI, 28), fill=RED)
    return img, [(x * sx, y * sy) for x, y, _ in marks]


def place(board, item, cx, cy, angle, pin=True, pin_col="red"):
    it = item.rotate(angle, resample=Image.BICUBIC, expand=True)
    sh = Image.new("RGBA", it.size, (0, 0, 0, 0))
    a = it.split()[3]
    sh.putalpha(a.point(lambda v: int(v * 0.45)))
    sh = sh.filter(ImageFilter.GaussianBlur(8))
    x, y = int(cx - it.width / 2), int(cy - it.height / 2)
    board.alpha_composite(sh, (x + 8, y + 10))
    board.alpha_composite(it, (x, y))
    idx = None
    if pin:
        py = cy - item.height * 0.5 + 18
        pins.append((cx / W, py / H, pin_col))
        idx = len(pins) - 1
    return idx


def main():
    board = Image.new("RGBA", (W, H), (110, 82, 54, 255))
    px = board.load()
    for y in range(H):
        for x in range(W):
            n = rnd.randint(-22, 22)
            r, g, b, a = px[x, y]
            px[x, y] = (r + n, g + n - 2, b + n - 4, 255)
    board = board.filter(ImageFilter.GaussianBlur(0.6))
    m, marks = region_map(640, 512)
    i_map = place(board, m, 760, 480, -1.5, True, "white")
    i_farm_news = place(board, clipping(380, 420, "THE COURIER  -  TUESDAY", "FARM FAMILY MISSING; LIGHTS LEFT BURNING", 1), 230, 290, 2.5)
    i_ticks = place(board, clipping(370, 300, "THE COURIER", "RADIO HAMS BAFFLED BY 'TICKING' SIGNAL", 2), 1390, 210, -2.0)
    i_council = place(board, clipping(360, 280, "THE COURIER", "COUNCIL: NO FAULT AT PINE RIDGE MAST", 3), 2440, 690, 3.0)
    i_dogs = place(board, clipping(330, 220, "LETTERS", "DOGS HOWL ALL NIGHT ON MILL ROAD", 4), 250, 780, -3.0)
    i_farm_photo = place(board, photo(320, 250, "farm"), 1190, 650, 4.0)
    i_mast = place(board, photo(260, 340, "mast"), 1740, 300, -3.0)
    i_lake = place(board, photo(300, 230, "lake"), 2070, 300, 2.0, True, "yellow")
    i_ring = place(board, photo(240, 300, "ring", "basement NE", True), 2400, 270, -5.0)
    i_trees = place(board, photo(280, 220, "trees", None), 1880, 720, -2.0, True, "yellow")
    i_log = place(board, log_sheet(380, 420), 1520, 660, 1.0)
    i_strip = place(board, strip_chart(440, 170), 980, 120, -1.0, True, "white")
    i_23 = place(board, card(300, 190, "SAME PATTERN EVERY 23 MIN", size=40), 2680, 330, 6.0, True, "yellow")
    i_brick = place(board, card(290, 200, "WHO BRICKED UP THE ROOM? WHEN?", size=38), 2650, 845, -4.0, True, "yellow")
    i_quarry = place(board, card(260, 160, "ask Harmon about the quarry", colour=(230, 228, 220), size=34), 470, 560, -6.0, True, "white")
    i_align = place(board, card(280, 170, "ALIGNMENT  30 NOV ?", colour=(230, 228, 220), size=44, ink=RED), 2200, 860, 2.0, True, "red")
    sketch = card(230, 230, "", colour=(232, 230, 222), lines=False)
    ds = ImageDraw.Draw(sketch)
    for r, wd in ((90, 5), (62, 3), (30, 2)):
        ds.ellipse((115 - r, 120 - r, 115 + r, 120 + r), outline=INK, width=wd)
    ds.line([(115, 20), (115, 220)], fill=INK, width=2)
    i_sketch = place(board, sketch, 2120, 580, -7.0, True, "white")
    # pins on the map's red circles
    mx0, my0 = 760 - 320, 480 - 256
    map_pins = []
    for (x, y) in marks:
        pins.append(((mx0 + x) / W, (my0 + y) / H, "red"))
        map_pins.append(len(pins) - 1)
    farm_pin, lake_pin, mast_pin, us_pin = map_pins
    threads.extend([
        (farm_pin, i_farm_news), (farm_pin, i_farm_photo), (i_farm_news, i_dogs), (i_quarry, i_map),
        (mast_pin, i_mast), (i_mast, i_council), (i_mast, i_log), (i_log, i_ticks), (i_log, i_23), (i_strip, i_log),
        (lake_pin, i_lake), (i_lake, i_trees), (i_ring, i_sketch), (i_sketch, i_brick), (i_sketch, i_align), (i_23, i_align),
        (us_pin, i_ring),
    ])
    os.makedirs(OUT, exist_ok=True)
    board.convert("RGB").save(os.path.join(OUT, "template_evidence_board.png"))
    gd = os.path.join(ROOT, "src/hq/evidence_pins.gd")
    with open(gd, "w") as f:
        f.write("class_name EvidencePins\nextends RefCounted\n")
        f.write("## Generated by tools/branding/make_evidence_board.py: where the pins sit on\n")
        f.write("## the evidence board texture (u, v from the top left) and which pins the\n")
        f.write("## red threads join. Regenerate together with the texture.\n\n")
        f.write("const PINS := [\n")
        for u, v, c in pins:
            f.write('\t[%.4f, %.4f, "%s"],\n' % (u, v, c))
        f.write("]\n\nconst THREADS := [\n")
        for a, b in threads:
            f.write("\t[%d, %d],\n" % (a, b))
        f.write("]\n")
    print("pins", len(pins), "threads", len(threads))


if __name__ == "__main__":
    main()
