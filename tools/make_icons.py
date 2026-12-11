"""Generates VeinKeeper node icons (64x64 32-bit TGA) plus a preview sheet."""
import math, random, sys, os
from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageChops

OUT = sys.argv[1]          # addon Icons folder
PREVIEW = sys.argv[2]      # preview png path
S = 256                    # draw size, downsampled to 64
os.makedirs(OUT, exist_ok=True)

# key: (label, ore color, highlight color, style, extra)
ORES = {
    "copper":       ("Copper Vein",            (205, 115, 55),  (255, 190, 120), "vein",    {}),
    "tin":          ("Tin Vein",               (150, 165, 175), (225, 235, 240), "vein",    {}),
    "silver":       ("Silver Vein",            (215, 225, 240), (255, 255, 255), "vein",    {"sparkle": 2}),
    "iron":         ("Iron Deposit",           (150, 80, 60),   (215, 140, 110), "deposit", {}),
    "gold":         ("Gold Vein",              (240, 190, 30),  (255, 240, 140), "vein",    {"sparkle": 3}),
    "mithril":      ("Mithril Deposit",        (70, 170, 150),  (170, 240, 220), "deposit", {}),
    "truesilver":   ("Truesilver Deposit",     (175, 140, 240), (235, 220, 255), "deposit", {"sparkle": 3}),
    "darkiron":     ("Dark Iron Deposit",      (110, 30, 30),   (255, 90, 40),   "deposit", {"glow": (255, 80, 20)}),
    "thorium_small":("Small Thorium Vein",     (60, 190, 110),  (170, 255, 200), "vein",    {}),
    "thorium_rich": ("Rich Thorium Vein",      (60, 200, 115),  (180, 255, 210), "rich",    {"sparkle": 3}),
    "thorium_hakkari":("Hakkari Thorium Vein", (60, 190, 110),  (255, 120, 120), "rich",    {"glow": (220, 40, 60)}),
    "incendicite":  ("Incendicite Mineral Vein",     (240, 90, 30),   (255, 210, 80),  "nodule",  {"glow": (255, 120, 30)}),
    "bloodstone":   ("Lesser Bloodstone Deposit",     (190, 25, 45),   (255, 110, 120), "nodule",  {}),
    "indurium":     ("Indurium Mineral Vein",     (95, 95, 190),   (180, 180, 255), "nodule",  {}),
    "obsidian":     ("Small Obsidian Chunk",     (55, 35, 80),    (180, 150, 230), "shard",   {}),
    # WoW Forever additions
    "copper_poor":  ("Poor Copper Vein",       (170, 105, 70),  (215, 160, 120), "poorvein", {}),
    "amber":        ("Chunk of Amber",         (235, 145, 25),  (255, 225, 130), "nodule",  {}),
    "amber_large":  ("Large Chunk of Amber",   (240, 155, 30),  (255, 235, 150), "nodule",  {"glow": (255, 170, 40), "sparkle": 2}),
    "thorium_heavy":("Heavy Thorium Vein",     (30, 115, 75),   (130, 255, 185), "rich",    {"glow": (60, 255, 140)}),
    "obsidian_large":("Large Obsidian Chunk",  (60, 38, 88),    (190, 160, 240), "shard",   {"sparkle": 2}),
    # Season of Discovery quest nodes that are still in Forever's data
    "coldiron":     ("Cold Iron Deposit",      (120, 170, 210), (220, 245, 255), "deposit", {"glow": (140, 200, 255)}),
    "foolsgold":    ("Fool's Gold Vein",       (175, 150, 60),  (225, 205, 120), "poorvein", {}),
    "starsilver":   ("Starsilver Vein",        (190, 210, 255), (255, 255, 255), "vein",    {"sparkle": 4, "glow": (150, 180, 255)}),
    "moonstone":    ("Greater Moonstone Formation",     (180, 200, 235), (250, 252, 255), "nodule",  {"glow": (170, 200, 255)}),
    "unknown":      ("Unknown Node",           (160, 160, 160), (230, 230, 230), "unknown", {}),
}
# treasure chests (VeinKeeper's chest category): wood colour, metal colour
CHESTS = {
    "chest":        ("Chest",                  (140, 90, 45),   (200, 170, 110), "chest",      {}),
    "chest_large":  ("Large Chest",            (120, 75, 40),   (215, 220, 230), "chest",      {"bands": 3}),
    "footlocker":   ("Footlocker",             (95, 100, 110),  (220, 190, 90),  "footlocker", {}),
}
# herbs (VeinKeeper's herb category): leaf colour, flower / cap colour
HERBS = {
    "herb":         ("Herb",                   (70, 160, 60),   (160, 230, 120), "herb",       {}),
    "herb_bloom":   ("Flowering Herb",         (60, 150, 55),   (235, 120, 200), "herb",       {"bloom": True}),
    "herb_root":    ("Root",                   (75, 150, 60),   (170, 120, 70),  "herb",       {"root": True}),
    "herb_mushroom":("Mushroom",               (215, 210, 190), (120, 170, 230), "mushroom",   {}),
    "herb_lotus":   ("Lotus",                  (60, 140, 70),   (170, 110, 230), "lotus",      {}),
}
# fishing pools: water colour, fish / object colour
POOLS = {
    "fish_school":  ("Fish School",            (40, 95, 150),   (220, 225, 235), "school",     {}),
    "fish_water":   ("Elemental Water",        (40, 95, 150),   (120, 210, 255), "school",     {"water": True}),
    "fish_wreckage":("Floating Wreckage",      (40, 95, 150),   (150, 110, 70),  "wreckage",   {}),
}
OOZE = ["silver", "gold", "mithril", "truesilver", "thorium_small", "thorium_rich"]  # matches Wowhead's Ooze Covered nodes


def shade(c, f):
    return tuple(max(0, min(255, int(v * f))) for v in c)


def rock_polygon(rng, cx, cy, r, n=11):
    pts = []
    for i in range(n):
        a = 2 * math.pi * i / n + rng.uniform(-0.15, 0.15)
        rr = r * rng.uniform(0.82, 1.0)
        pts.append((cx + math.cos(a) * rr, cy + math.sin(a) * rr * 0.86 + 6))
    return pts


def crystal(d, cx, cy, size, ang, col, hi):
    # faceted diamond crystal
    ca, sa = math.cos(ang), math.sin(ang)
    def p(x, y):
        return (cx + x * ca - y * sa, cy + x * sa + y * ca)
    tip, left, right, base = p(0, -size), p(-size * 0.45, 0), p(size * 0.45, 0), p(0, size * 0.55)
    d.polygon([tip, left, base], fill=shade(col, 0.75))
    d.polygon([tip, right, base], fill=col)
    d.polygon([tip, p(-size * 0.12, -size * 0.1), p(size * 0.2, -size * 0.15)], fill=hi)
    d.line([tip, base], fill=shade(col, 0.55), width=2)


def sparkle(d, x, y, r):
    d.polygon([(x, y - r), (x + r * 0.22, y - r * 0.22), (x + r, y), (x + r * 0.22, y + r * 0.22),
               (x, y + r), (x - r * 0.22, y + r * 0.22), (x - r, y), (x - r * 0.22, y - r * 0.22)],
              fill=(255, 255, 255, 255))


def draw_chest(col, metal, style, extra):
    """A treasure chest (or a flatter footlocker) on the dark round backdrop."""
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    c = S / 2
    d.ellipse([6, 6, S - 6, S - 6], fill=(22, 20, 24, 235))
    w, top, lid, bottom = (96, 72, 112, 188) if style == "chest" else (104, 92, 124, 180)
    x0, x1 = c - w, c + w
    # body and lid, with an outline and a lighter top edge
    d.rounded_rectangle([x0, lid, x1, bottom], 10, fill=col, outline=shade(col, 0.45), width=6)
    if style == "chest":
        d.chord([x0, top - 30, x1, lid + 30], 180, 360, fill=shade(col, 1.15), outline=shade(col, 0.45), width=6)
        d.rectangle([x0 + 3, lid - 2, x1 - 3, lid + 4], fill=shade(col, 0.45))
    else:
        d.rounded_rectangle([x0, top, x1, lid + 4], 8, fill=shade(col, 1.15), outline=shade(col, 0.45), width=6)
    # wood planks
    for y in range(lid + 22, bottom - 10, 22):
        d.line([(x0 + 10, y), (x1 - 10, y)], fill=shade(col, 0.75), width=3)
    # metal bands and corners
    bands = extra.get("bands", 2)
    for i in range(bands):
        bx = x0 + (i + 1) * (2 * w) / (bands + 1)
        d.rectangle([bx - 8, (top - 26 if style == "chest" else top), bx + 8, bottom], fill=metal)
    for bx in (x0 + 4, x1 - 22):
        d.rectangle([bx, bottom - 22, bx + 18, bottom - 4], fill=metal)
    # lock plate
    d.rounded_rectangle([c - 18, lid - 10, c + 18, lid + 30], 5, fill=(240, 200, 70), outline=(110, 80, 20), width=4)
    d.ellipse([c - 6, lid + 2, c + 6, lid + 14], fill=(40, 30, 10))
    clip = Image.new("L", (S, S), 0)
    ImageDraw.Draw(clip).ellipse([6, 6, S - 6, S - 6], fill=255)
    img.putalpha(ImageChops.multiply(img.getchannel("A"), clip))
    return img.resize((64, 64), Image.LANCZOS)


def leaf(d, cx, cy, length, width, angle, col, vein):
    """A pointed leaf from (cx, cy) along `angle` (radians, 0 = up)."""
    pts = []
    for k in range(13):
        t = k / 12
        w = math.sin(t * math.pi) * width
        pts.append((t * length, w))
    pts += [(t, -w) for t, w in reversed(pts)]
    ca, sa = math.cos(angle), math.sin(angle)
    poly = [(cx + w * ca + t * sa, cy - t * ca + w * sa) for t, w in pts]
    d.polygon(poly, fill=col)
    d.line([(cx, cy), (cx + length * 0.9 * sa, cy - length * 0.9 * ca)], fill=vein, width=4)


def draw_herb(col, hi, style, extra):
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    c = S / 2
    d.ellipse([6, 6, S - 6, S - 6], fill=(22, 20, 24, 235))
    base = c + 70
    # a mound of earth
    d.ellipse([c - 80, base - 22, c + 80, base + 26], fill=(85, 60, 40))
    if style == "mushroom":
        for dx, h, r in [(-38, 70, 34), (30, 100, 46)]:
            x = c + dx
            d.rounded_rectangle([x - 11, base - h, x + 11, base], 8, fill=col)
            d.pieslice([x - r, base - h - r, x + r, base - h + r], 180, 360, fill=hi)
            d.ellipse([x - r * 0.5, base - h - r * 0.7, x - r * 0.1, base - h - r * 0.35], fill=(240, 245, 255))
    else:
        dark = shade(col, 0.55)
        for a, ln, w in [(-0.9, 95, 26), (0.9, 95, 26), (-0.35, 125, 28), (0.35, 125, 28), (0, 140, 24)]:
            leaf(d, c, base - 6, ln, w, a, col, dark)
        if extra.get("root"):
            for dx in (-30, 0, 28):
                d.line([(c + dx, base), (c + dx * 1.4, base + 40)], fill=hi, width=9)
        if extra.get("bloom"):
            for (dx, dy) in [(-45, -95), (42, -100), (0, -140)]:
                x, y = c + dx, base + dy
                for k in range(5):
                    a = 2 * math.pi * k / 5
                    px, py = x + math.cos(a) * 14, y + math.sin(a) * 14
                    d.ellipse([px - 12, py - 12, px + 12, py + 12], fill=hi)
                d.ellipse([x - 8, y - 8, x + 8, y + 8], fill=(255, 225, 90))
        if style == "lotus":
            y = base - 120
            for a, r in [(-0.8, 70), (0.8, 70), (-0.4, 85), (0.4, 85), (0, 95)]:
                leaf(d, c, y + 60, r, 26, a, hi, shade(hi, 0.7))
            d.ellipse([c - 14, y + 30, c + 14, y + 58], fill=(255, 230, 120))
    clip = Image.new("L", (S, S), 0)
    ImageDraw.Draw(clip).ellipse([6, 6, S - 6, S - 6], fill=255)
    img.putalpha(ImageChops.multiply(img.getchannel("A"), clip))
    return img.resize((64, 64), Image.LANCZOS)


def draw_pool(col, hi, style, extra):
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    c = S / 2
    d.ellipse([6, 6, S - 6, S - 6], fill=(22, 20, 24, 235))
    # water with ripples
    d.ellipse([22, 40, S - 22, S - 40], fill=col)
    for r in (95, 70, 45):
        d.ellipse([c - r, c - r * 0.55, c + r, c + r * 0.55], outline=shade(col, 1.6), width=4)
    if style == "school":
        if extra.get("water"):
            for dx, dy, r in [(-30, -10, 22), (25, -20, 18), (5, 22, 26)]:
                x, y = c + dx, c + dy
                d.ellipse([x - r, y - r, x + r, y + r], fill=hi)
                d.ellipse([x - r * 0.5, y - r * 0.6, x - r * 0.05, y - r * 0.2], fill=(240, 250, 255))
        else:
            for dx, dy, flip in [(-45, -18, 1), (20, -30, -1), (-5, 22, 1), (50, 18, -1)]:
                x, y = c + dx, c + dy
                d.ellipse([x - 26, y - 10, x + 26, y + 10], fill=hi)
                tail = x - 26 * flip
                d.polygon([(tail, y), (tail - 16 * flip, y - 12), (tail - 16 * flip, y + 12)], fill=hi)
                d.ellipse([x + 14 * flip - 3, y - 5, x + 14 * flip + 3, y + 1], fill=(30, 30, 40))
    else:
        # planks and a barrel
        for dx, dy, w, a in [(-40, -12, 90, 0.25), (15, 18, 100, -0.2)]:
            x, y = c + dx, c + dy
            ca, sa = math.cos(a), math.sin(a)
            pts = [(x + px * ca - py * sa, y + px * sa + py * ca) for px, py in [(-w / 2, -11), (w / 2, -11), (w / 2, 11), (-w / 2, 11)]]
            d.polygon(pts, fill=hi, outline=shade(hi, 0.6))
        d.ellipse([c + 30, c - 50, c + 70, c - 10], fill=shade(hi, 0.85), outline=shade(hi, 0.5), width=4)
    clip = Image.new("L", (S, S), 0)
    ImageDraw.Draw(clip).ellipse([6, 6, S - 6, S - 6], fill=255)
    img.putalpha(ImageChops.multiply(img.getchannel("A"), clip))
    return img.resize((64, 64), Image.LANCZOS)


def draw_icon(key, label, col, hi, style, extra, ooze=False):
    if style in ("school", "wreckage"):
        return draw_pool(col, hi, style, extra)
    if style in ("chest", "footlocker"):
        return draw_chest(col, hi, style, extra)
    if style in ("herb", "mushroom", "lotus"):
        return draw_herb(col, hi, style, extra)
    rng = random.Random(key)
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    c = S / 2

    # dark round backdrop so the icon reads on any map texture
    d.ellipse([6, 6, S - 6, S - 6], fill=(22, 20, 24, 235))

    # optional glow behind the rock
    if "glow" in extra:
        g = Image.new("RGBA", (S, S), (0, 0, 0, 0))
        ImageDraw.Draw(g).ellipse([40, 40, S - 40, S - 40], fill=extra["glow"] + (170,))
        img = Image.alpha_composite(img, g.filter(ImageFilter.GaussianBlur(22)))
        d = ImageDraw.Draw(img)

    # rock body with simple top-left lighting
    poly = rock_polygon(rng, c, c, 92)
    d.polygon(poly, fill=(92, 86, 82))
    light = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    ImageDraw.Draw(light).ellipse([40, 30, 170, 150], fill=(150, 142, 135, 255))
    light = light.filter(ImageFilter.GaussianBlur(30))
    mask = Image.new("L", (S, S), 0)
    ImageDraw.Draw(mask).polygon(poly, fill=255)
    img.paste(Image.alpha_composite(img, light), (0, 0), mask)
    d = ImageDraw.Draw(img)
    d.line(poly + [poly[0]], fill=(40, 36, 34), width=6)
    # a few cracks
    for _ in range(3):
        x0, y0 = c + rng.uniform(-50, 50), c + rng.uniform(-40, 50)
        d.line([(x0, y0), (x0 + rng.uniform(-25, 25), y0 + rng.uniform(10, 30))], fill=(55, 50, 48), width=3)

    if style in ("vein", "poorvein"):
        # jagged ore streaks running across the rock (a poor vein has just one)
        for i in ([1] if style == "poorvein" else range(3)):
            y = c - 40 + i * 38 + rng.uniform(-6, 6)
            pts = []
            for k in range(6):
                x = c - 70 + k * 28
                pts.append((x, y + rng.uniform(-10, 10) + (k - 2.5) * -6))
            d.line(pts, fill=shade(col, 0.6), width=26, joint="curve")
            d.line(pts, fill=col, width=17, joint="curve")
            d.line([(px, py - 4) for px, py in pts], fill=hi, width=5, joint="curve")
    elif style in ("deposit", "rich"):
        if style == "deposit":
            spots, size = [(-38, 18, -0.45), (2, -8, 0.0), (42, 22, 0.45)], 62
        else:
            spots, size = [(-46, 20, -0.5), (-14, -12, -0.15), (22, -16, 0.2), (48, 24, 0.5), (0, 40, 0.0)], 52
        for (dx, dy, a) in spots:
            crystal(d, c + dx, c + dy + 6, size, a, col, hi)
    elif style == "nodule":
        for (dx, dy, r) in [(-32, -14, 34), (34, -18, 28), (22, 34, 34), (-30, 40, 22)]:
            x, y = c + dx, c + dy + 6
            d.ellipse([x - r, y - r, x + r, y + r], fill=shade(col, 0.65))
            d.ellipse([x - r + 4, y - r + 3, x + r - 6, y + r - 6], fill=col)
            d.ellipse([x - r * 0.5, y - r * 0.6, x - r * 0.05, y - r * 0.2], fill=hi)
    elif style == "shard":
        for (dx, dy, a) in [(-30, 5, -0.4), (10, -20, 0.1), (35, 18, 0.5), (-5, 30, -0.1)]:
            crystal(d, c + dx, c + dy, 60, a, col, hi)
    elif style == "unknown":
        try:
            font = ImageFont.truetype("arialbd.ttf", 130)
        except OSError:
            font = ImageFont.load_default()
        d.text((c, c + 4), "?", fill=(230, 210, 120), font=font, anchor="mm")

    for i in range(extra.get("sparkle", 0)):
        sparkle(d, c + rng.uniform(-60, 60), c + rng.uniform(-60, 40), rng.uniform(14, 20))

    if ooze:
        # green slime dripping over the top
        g = (90, 200, 60)
        d.ellipse([c - 80, c - 85, c + 80, c - 25], fill=g)
        for dx, ln in [(-55, 40), (-15, 60), (30, 35), (62, 50)]:
            d.rounded_rectangle([c + dx - 9, c - 50, c + dx + 9, c - 50 + ln], 9, fill=g)
        d.ellipse([c - 50, c - 78, c - 10, c - 60], fill=(170, 255, 130))

    # clip to the round backdrop
    clip = Image.new("L", (S, S), 0)
    ImageDraw.Draw(clip).ellipse([6, 6, S - 6, S - 6], fill=255)
    a = img.getchannel("A")
    img.putalpha(ImageChops.multiply(a, clip))
    return img.resize((64, 64), Image.LANCZOS)


def ring():
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.ellipse([2, 2, S - 2, S - 2], fill=(255, 255, 255, 255))
    d.ellipse([26, 26, S - 26, S - 26], fill=(0, 0, 0, 0))
    return img.resize((64, 64), Image.LANCZOS)


icons = []
for key, (label, col, hi, style, extra) in list(ORES.items()) + list(CHESTS.items()) + list(HERBS.items()) + list(POOLS.items()):
    im = draw_icon(key, label, col, hi, style, extra)
    im.save(os.path.join(OUT, key + ".tga"))
    icons.append((label, im))
for key in OOZE:
    label, col, hi, style, extra = ORES[key]
    im = draw_icon(key, label, col, hi, style, extra, ooze=True)
    im.save(os.path.join(OUT, "ooze_" + key + ".tga"))
    icons.append(("Ooze " + label, im))
ring().save(os.path.join(OUT, "ring.tga"))

# preview sheet: each icon big, plus how it looks at pin size with a ring
cols = 7
cell = 150
rows = (len(icons) + cols - 1) // cols
sheet = Image.new("RGBA", (cols * cell, rows * cell), (48, 44, 38, 255))
sd = ImageDraw.Draw(sheet)
try:
    f = ImageFont.truetype("arial.ttf", 13)
except OSError:
    f = ImageFont.load_default()
rimg = ring()
for i, (label, im) in enumerate(icons):
    x, y = (i % cols) * cell, (i // cols) * cell
    sheet.alpha_composite(im.resize((96, 96), Image.LANCZOS), (x + 10, y + 12))
    small = im.resize((20, 20), Image.LANCZOS)
    sheet.alpha_composite(small, (x + 116, y + 30))
    rr = rimg.resize((24, 24), Image.LANCZOS)
    tint = Image.new("RGBA", rr.size, (60, 255, 60, 255))
    tint.putalpha(rr.getchannel("A"))
    sheet.alpha_composite(small, (x + 116, y + 70))
    sheet.alpha_composite(tint, (x + 114, y + 68))
    sd.text((x + cell / 2, y + 128), label, fill=(240, 230, 210), font=f, anchor="mm")
sheet.save(PREVIEW)
print(len(icons), "icons")
