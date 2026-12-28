"""ルカ（art/characters/flutter）の絵から、ノエル・ガルド・ネロの絵を作る。
輪郭線なし・べた塗り・丸い頭と三角の服、という同じ描き方のまま、色と持ち物だけを変える。
使い方: python3 tools/make_characters.py   （Pillow が必要）"""
import colorsys, os
from PIL import Image, ImageDraw

ART = os.path.join(os.path.dirname(__file__), "..", "art", "characters")
CLEAR = (0, 0, 0, 0)
SIZE = 96
FINE = 8 # 形は8倍で描いてから縮め、半分以上かかった点だけ塗る。境目がぼけない
# アニメーションごとの揺れ。大きいほど、布の先が後ろへ流れる
SWAY = {"idle": [0, 1, 2, 2, 1, 0], "walk": [2, 3, 5, 3, 2, 4], "fall": [3, 6, 9, 11, 9, 10]}


def shape(im, color, points=None, circle=None, over=True):
    """べた塗りの形を1つ重ねる。over=False なら絵の後ろに置く"""
    mask = Image.new("L", (SIZE * FINE, SIZE * FINE), 0)
    d = ImageDraw.Draw(mask)
    if points:
        d.polygon([(x * FINE, y * FINE) for x, y in points], fill=255)
    if circle:
        x, y, r = circle
        d.ellipse([(x - r) * FINE, (y - r) * FINE, (x + r) * FINE, (y + r) * FINE], fill=255)
    small = mask.resize((SIZE, SIZE), Image.BOX).point(lambda v: 255 if v >= 128 else 0)
    px, m = im.load(), small.load()
    for y in range(SIZE):
        for x in range(SIZE):
            if m[x, y] and (over or px[x, y][3] == 0):
                px[x, y] = color + (255,)


def curve(a, b, c, n=8):
    """a から c へ、b に引かれて曲がる線"""
    out = []
    for i in range(n + 1):
        t = i / n
        out.append(tuple((1 - t) ** 2 * p + 2 * t * (1 - t) * q + t * t * r for p, q, r in zip(a, b, c)))
    return out


def is_scarf(p):
    h, s, v = colorsys.rgb_to_hsv(*[c / 255 for c in p[:3]])
    return p[3] > 0 and (h < 0.085 or h > 0.97) and s > 0.17 and v > 0.6


def repaint(im, cloth, accent, tail):
    """服とマフラーの色を替える。tail=False なら、後ろへ流れる布を消す"""
    px = im.load()
    for y in range(SIZE):
        for x in range(SIZE):
            p = px[x, y]
            if not p[3]:
                continue
            if is_scarf(p):
                px[x, y] = accent + (255,) if tail or x >= 38 else CLEAR
            elif min(p[:3]) > 150:
                px[x, y] = cloth + (255,)


def spots(im):
    """頭の中心と半径、首の高さ"""
    px = im.load()
    top = next(y for y in range(SIZE) if sum(1 for x in range(40, 56) if px[x, y][3]) > 6)
    neck = next(y for y in range(top + 20, SIZE) if is_scarf(px[50, y]))
    return 48, top + 16.5, 17, neck


def noel(im, sway, fall, bare):
    cx, cy, r, neck = spots(im)
    blue, deep, gold = (62, 128, 184), (45, 100, 152), (246, 206, 104)
    repaint(im, (208, 230, 240), blue, False)
    shape(im, gold, circle=(cx + 0.5, neck + 4, 2.6))
    if bare:
        return
    # 大きなとんがり帽子。先は後ろへ折れて揺れる
    base = cy - 9
    tip = (cx - 22 - sway * 0.4, base - 7 - (sway if fall else -sway * 0.5))
    shape(im, blue, curve((cx - 14, base), (cx - 12, base - 17), (cx - 2, base - 19)) + curve((cx + 3, base - 18), (cx + 11, base - 12), (cx + 14, base)))
    shape(im, blue, curve((cx + 3, base - 18), (cx - 12, base - 21), tip) + curve(tip, (cx - 13, base - 10), (cx - 9, base - 7)))
    shape(im, gold, [(cx - 14.5, base - 5), (cx + 13.5, base - 5), (cx + 14.5, base), (cx - 15, base)])
    shape(im, deep, [(cx - 22, base + 1), (cx - 17, base - 1.5), (cx + 17, base - 1.5), (cx + 22, base + 1), (cx + 17, base + 2.5), (cx - 17, base + 2.5)])


def helmet(im, px, cx, cy, r, sway, fall, green, steel, shade):
    # 兜。目の上までの半球と、鼻当てのない前びさし
    for y in range(SIZE):
        for x in range(SIZE):
            if px[x, y][3] and y < cy - 8 and abs(x - cx) < 20:
                px[x, y] = steel + (255,)
            elif px[x, y][3] and y < cy + 7 and x < cx - 9 + (y - cy) * 0.1:
                px[x, y] = steel + (255,)
    shape(im, shade, [(cx - 17.5, cy - 10), (cx + 18, cy - 10), (cx + 18, cy - 7), (cx - 17.5, cy - 7)])
    # 羽根飾り
    shape(im, green, curve((cx + 3, cy - r + 1), (cx - 6, cy - r - 12), (cx - 21 - sway * 0.3, cy - r + (1 if not fall else -5))) + curve((cx - 21, cy - r + 6), (cx - 11, cy - r - 1), (cx - 7, cy - r + 3)))


def gard(im, sway, fall, bare):
    cx, cy, r, neck = spots(im)
    green, steel, shade = (70, 168, 98), (176, 190, 196), (132, 148, 156)
    repaint(im, (232, 236, 218), green, False)
    px = im.load()
    if not bare:
        helmet(im, px, cx, cy, r, sway, fall, green, steel, shade)
    # マント。首から後ろへ広がる
    hem = neck + 25 - (sway * 1.2 if fall else sway * 0.6)
    back = cx - 24 - sway * 1.2
    shape(im, green, [(cx - 8, neck), (cx + 2, neck)] + curve((cx - 10, neck + 20), (cx - 14, hem + 4), (back + 5, hem + 3)) + [(back, hem)] + curve((back, hem), (cx - 18, neck + 9), (cx - 10, neck)), over=False)
    # 丸い盾
    at = (cx + 13, neck + 17)
    shape(im, (150, 106, 72), circle=(*at, 8.5))
    shape(im, steel, circle=(*at, 3.2))


def nero(im, sway, fall, bare):
    cx, cy, r, neck = spots(im)
    purple, deep, gold = (122, 85, 181), (92, 62, 146), (246, 206, 104)
    repaint(im, (226, 214, 240), purple, True)
    px = im.load()
    # 顔だけ出したフード
    for y in range(SIZE if not bare else 0):
        for x in range(SIZE):
            if px[x, y][3] and y < neck and (x - cx) ** 2 + (y - cy) ** 2 < (r + 2) ** 2 and px[x, y][:3] != purple:
                if ((x - cx - 6.5) / 11.5) ** 2 + ((y - cy - 2) / 11.0) ** 2 > 1:
                    px[x, y] = deep + (255,)
    lift = sway * 0.7 if fall else sway * -0.2
    if not bare:
        shape(im, deep, curve((cx + 4, cy - r + 0.5), (cx - 10, cy - r - 5), (cx - 25, cy - r + 1 - lift)) + curve((cx - 25, cy - r + 1 - lift), (cx - 17, cy - 8), (cx - 16, cy + 1)))
    # 首から下げた鍵
    kx, ky = cx + 3, neck + 13
    shape(im, gold, circle=(kx, ky, 4))
    shape(im, (226, 214, 240), circle=(kx, ky, 1.6))
    shape(im, gold, [(kx - 1, ky + 3), (kx + 1, ky + 3), (kx + 1, ky + 12), (kx - 1, ky + 12)])
    for h in (7, 10):
        shape(im, gold, [(kx + 1, ky + h), (kx + 4, ky + h), (kx + 4, ky + h + 2), (kx + 1, ky + h + 2)])


def main():
    source = open(os.path.join(ART, "flutter", "frames.tres")).read()
    for dress in (noel, gard, nero):
        for bare in (False, True): # bare は、別の帽子をかぶるとき用の、頭に何もない絵
            name = dress.__name__ + ("_bare" if bare else "")
            os.makedirs(os.path.join(ART, name), exist_ok=True)
            for anim, sways in SWAY.items():
                sheet = Image.open(os.path.join(ART, "flutter", anim + ".png")).convert("RGBA")
                out = Image.new("RGBA", sheet.size, CLEAR)
                for i in range(6):
                    im = sheet.crop((i * SIZE, 0, (i + 1) * SIZE, SIZE))
                    dress(im, sways[i], anim == "fall", bare)
                    out.paste(im, (i * SIZE, 0))
                out.save(os.path.join(ART, name, anim + ".png"))
            text = source.replace("characters/flutter/", "characters/%s/" % name)
            with open(os.path.join(ART, name, "frames.tres"), "w") as f:
                f.write(text)


if __name__ == "__main__":
    main()
