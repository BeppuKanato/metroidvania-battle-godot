"""街を歩く紙人形の絵を作る。正面・横・後ろの3枚ずつ。使い方: python3 tools/make_paper_people.py art/paper"""
import sys, math
from PIL import Image, ImageDraw, ImageFilter, ImageChops

W, H, K = 384, 512, 3
OUT = sys.argv[1]
HEAD = (247, 243, 234)
DARK = (58, 48, 60)


def tone(c, f):
    return tuple(max(0, min(255, int(v * f) if f <= 1 else int(v + (255 - v) * (f - 1)))) for v in c)


class Paper:
    def __init__(self):
        self.im = Image.new("RGBA", (W * K, H * K), (0, 0, 0, 0))

    def shape(self, color, draw, shade=.16, light=.12):
        """べた塗りの上に、下が少し暗く左上が少し明るい、やわらかい陰をのせる"""
        mask = Image.new("L", self.im.size, 0)
        draw(ImageDraw.Draw(mask))
        box = mask.getbbox()
        if not box:
            return
        base = Image.new("RGBA", self.im.size, color + (255,))
        grad = Image.new("L", (1, 64))
        for i in range(64):
            grad.putpixel((0, i), int(255 * shade * max(0, (i / 63 - .35) / .65) ** 1.3))
        tall = grad.resize((box[2] - box[0], box[3] - box[1]))
        dark = Image.new("L", self.im.size, 0)
        dark.paste(tall, box[:2])
        base = Image.composite(Image.new("RGBA", self.im.size, tone(color, .55) + (255,)), base, dark)
        inner = ImageChops.subtract(mask, ImageChops.offset(mask, 9 * K, 10 * K)).filter(ImageFilter.GaussianBlur(5 * K)).point(lambda v: int(v * light * 2.2))
        base = Image.composite(Image.new("RGBA", self.im.size, tone(color, 1.7) + (255,)), base, inner)
        self.im.paste(base, (0, 0), mask)

    def poly(self, color, pts, r=8, **k):
        def d(dr):
            q = [(x * K, y * K) for x, y in pts]
            dr.polygon(q, fill=255)
            dr.line(q + q[:2], fill=255, width=r * 2 * K, joint="curve")
            for x, y in q:
                dr.ellipse((x - r * K, y - r * K, x + r * K, y + r * K), fill=255)
        self.shape(color, d, **k)

    def oval(self, color, x, y, a, b, **k):
        self.shape(color, lambda dr: dr.ellipse(((x - a) * K, (y - b) * K, (x + a) * K, (y + b) * K), fill=255), **k)

    def line(self, color, pts, w):
        def d(dr):
            q = [(x * K, y * K) for x, y in pts]
            dr.line(q, fill=255, width=w * K, joint="curve")
            for x, y in q:
                dr.ellipse(((x * 1.0 - w * K / 2), (y - w * K / 2), (x + w * K / 2), (y + w * K / 2)), fill=255)
        self.shape(color, d, 0, 0)

    def save(self, name):
        self.im.resize((W, H), Image.LANCZOS).save(f"{OUT}/{name}.png")


def curve(p0, p1, p2, n=14):
    return [((1 - t) ** 2 * p0[0] + 2 * t * (1 - t) * p1[0] + t * t * p2[0], (1 - t) ** 2 * p0[1] + 2 * t * (1 - t) * p1[1] + t * t * p2[1]) for t in [i / n for i in range(n + 1)]]


def person(name, cloth, hat, view, extra=None):
    p = Paper()
    cx, side, back = 192, view == "side", view == "back"
    hx = cx + (8 if side else 0)
    if extra == "scarf" and not back:
        p.poly((216, 74, 58), curve((150, 268), (90, 250), (52, 292)) + curve((62, 330), (100, 296), (152, 304)), 5)
    if extra == "hammer" and not back:
        p.line((150, 104, 70), [(88, 420), (140, 250)], 13)
        p.poly((150, 158, 176), [(104, 214), (166, 236), (152, 276), (90, 254)], 7)
    if extra == "bow" and not back:
        p.line((158, 108, 70), curve((112, 226), (52, 320), (108, 414)), 10)
    for s in ([-1, 1] if not side else [-.7, .8]):
        p.oval(DARK, cx + s * 34, 474, 25, 15)
    # 服。すそが少し丸い三角
    hem = curve((286, 452), (192, 480), (98, 452))
    p.poly(cloth, [(166, 262), (218, 262)] + hem, 12)
    if extra == "apron" and not back:
        ox = 20 if side else 0
        p.poly((252, 247, 236), [(164 + ox, 304), (220 + ox, 304), (244 + ox, 436), (140 + ox, 436)], 8)
    else:
        p.line(tone(cloth, .8), curve((112, 432), (192, 456), (272, 432)), 7)
    if extra == "shield" and not back:
        p.oval((172, 122, 80), 268, 366, 40, 46)
        p.oval((224, 188, 110), 268, 366, 14, 16)
    if extra == "hammer" and back:
        p.line((150, 104, 70), [(130, 430), (238, 270)], 13)
        p.poly((150, 158, 176), [(206, 226), (268, 268), (244, 302), (182, 262)], 7)
    # 頭
    p.oval(HEAD, hx, 184, 91, 86, shade=.13)
    if not back:
        off = 34 if side else 0
        for s in (-1, 1):
            ex = hx + off + s * (24 if side else 31)
            p.oval(DARK, ex, 190, 8.5, 13, shade=0, light=0)
            p.oval((255, 255, 255), ex + 2.5, 184, 3, 4, shade=0, light=0)
            blush = Image.new("RGBA", p.im.size, (0, 0, 0, 0))
            bx = ex + s * 17
            ImageDraw.Draw(blush).ellipse(((bx - 14) * K, 210 * K, (bx + 14) * K, 224 * K), fill=(240, 150, 140, 105))
            p.im.alpha_composite(blush.filter(ImageFilter.GaussianBlur(4 * K)))
    if extra == "scarf":
        p.poly((216, 74, 58), curve((122, 256), (192, 296), (262, 256)) + curve((258, 288), (192, 326), (126, 288)), 6)
        if back:
            p.poly((216, 74, 58), [(196, 292), (232, 290), (252, 388), (206, 394)], 6)
    kind, hc = hat
    if kind == "chef":
        for x, y in [(-48, 78), (0, 58), (48, 78)]:
            p.oval((255, 252, 244), hx + x, y, 46, 42, shade=.12)
        p.poly((250, 244, 232), [(hx - 62, 92), (hx + 62, 92), (hx + 66, 124), (hx - 66, 124)], 8)
    elif kind == "witch":
        p.poly(hc, [(hx - 70, 118), (hx + 70, 118), (hx + 26, 42), (hx + 50, 16)], 9)
        p.oval(hc, hx, 124, 118, 23)
        p.poly(tone(hc, .72), [(hx - 66, 100), (hx + 66, 100), (hx + 68, 114), (hx - 68, 114)], 5)
    elif kind == "hood":
        p.poly(hc, curve((hx - 92, 176), (hx - 92, 74), (hx, 78)) + curve((hx, 78), (hx + 92, 74), (hx + 92, 176)) + (curve((hx + 74, 156), (hx, 98), (hx - 74, 156)) if not back else curve((hx + 84, 236), (hx, 290), (hx - 84, 236))), 9)
        p.poly(hc, [(hx - 20, 84), (hx + 22, 84), (hx - 40, 42)], 9)
    elif kind == "ears":
        for s in (-1, 1):
            p.poly(hc, [(hx + s * 30, 104), (hx + s * 78, 120), (hx + s * 74, 48)], 9)
        p.poly(hc, curve((hx - 88, 150), (hx - 74, 82), (hx, 84)) + curve((hx, 84), (hx + 74, 82), (hx + 88, 150)) + curve((hx + 88, 150), (hx, 112), (hx - 88, 150)), 7)
    p.save(f"{name}_{view}")


for v in ("front", "side", "back"):
    person("hero", (238, 222, 192), ("none", None), v, "scarf")
    person("baker", (232, 164, 92), ("chef", None), v, "apron")
    person("blue", (92, 146, 200), ("witch", (62, 108, 170)), v, "hammer")
    person("green", (126, 176, 112), ("hood", (92, 146, 92)), v, "shield")
    person("violet", (170, 136, 200), ("ears", (128, 96, 172)), v, "bow")
