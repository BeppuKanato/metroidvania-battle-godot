"""キャラの絵を、同じ描き方（黒い輪郭線・細い手足）にそろえて作る。
元の絵（adventurer, knight）から、描き込まれた剣を外し、色と持ち物を変えて art/characters/ に書き出す。
使い方: python3 tools/make_characters.py   （Pillow が必要）"""
import colorsys, math, os
from PIL import Image

ART = os.path.join(os.path.dirname(__file__), "..", "art", "characters")
LINE = (42, 26, 27, 255)
CLEAR = (0, 0, 0, 0)
SIZE = 96


def hsv(p):
    return colorsys.rgb_to_hsv(p[0] / 255, p[1] / 255, p[2] / 255)


def is_dark(p):
    return p[3] > 0 and max(p[:3]) < 80


def is_steel(p):
    h, s, v = hsv(p)
    return p[3] > 0 and s < 0.2 and v > 0.4


def is_gold(p):
    h, s, v = hsv(p)
    return p[3] > 0 and 0.07 < h < 0.16 and s > 0.45 and v > 0.78


def is_scarf(p):
    h, s, v = hsv(p)
    return p[3] > 0 and 0.09 < h < 0.15 and s > 0.6 and v > 0.6


def around(x, y, r):
    for dy in range(-r, r + 1):
        for dx in range(-r, r + 1):
            if 0 <= x + dx < SIZE and 0 <= y + dy < SIZE:
                yield x + dx, y + dy


def outline(im):
    """色のついた所が透明とじかに接していたら、輪郭線で閉じる"""
    px = im.load()
    add = []
    for y in range(1, SIZE - 1):
        for x in range(1, SIZE - 1):
            if px[x, y][3] == 0 and any(px[x + dx, y + dy][3] and not is_dark(px[x + dx, y + dy]) for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                add.append((x, y))
    for at in add:
        px[at] = LINE


def drop_sword(im):
    px = im.load()
    steel = {(x, y) for y in range(60, 88) for x in range(18, 46) if is_steel(px[x, y])}
    # 刃とつながっている塊だけ。ほかの銀色（鎧）は残す
    low = [p for p in steel if p[1] >= 68 and p[0] <= 36]
    blade, todo = set(low), list(low)
    while todo:
        x, y = todo.pop()
        for q in around(x, y, 1):
            if q in steel and q not in blade:
                blade.add(q)
                todo.append(q)
    if not blade:
        return
    top = min(y for _, y in blade)
    guard = {(x, y) for y in range(top - 5, top + 5) for x in range(24, 44) if is_gold(px[x, y]) and any(q in blade for q in around(x, y, 5))}
    gone = blade | guard
    for x, y in list(gone):
        for q in around(x, y, 1 if (x, y) in guard else 2):
            p = px[q]
            h, s, v = hsv(p)
            if p[3] and (is_dark(p) or q in gone or (p[1] and v < 0.62 and s < 0.45)):
                gone.add(q)
    for q in gone:
        px[q] = CLEAR
    # 手のまわりに残った、つばの切れ端を消す
    near = {q for g in guard for q in around(g[0], g[1], 4) if q[1] >= top - 6}
    for _ in range(3):
        thin = [q for q in near if px[q][3] and not is_dark(px[q]) and sum(1 for n in around(q[0], q[1], 1) if px[n][3] and not is_dark(px[n])) <= 4]
        for q in thin:
            px[q] = CLEAR
    for q in near:
        if is_dark(px[q]) and not any(px[n][3] and not is_dark(px[n]) for n in around(q[0], q[1], 1)):
            px[q] = CLEAR
    outline(im)


def head_of(im):
    """頭の丸の、中心と半径（輪郭線の内側）"""
    px = im.load()
    top = next(y for y in range(SIZE) if any(px[x, y][3] for x in range(36, 60)))
    xs = [x for y in range(top + 8, top + 16) for x in range(30, 68) if px[x, y][3]]
    r = (max(xs) - min(xs) + 1) / 2
    return (min(xs) + max(xs)) / 2, top + r - 0.5, r - 1


def tint(p, color):
    """明るさの差を残したまま、色を替える"""
    v = max(p[:3]) / 255
    return tuple(min(255, int(c * (0.35 + 0.65 * v) * 1.02)) for c in color) + (p[3],)


def recolor_scarf(im, color):
    px = im.load()
    for y in range(36, 60):
        for x in range(18, 60):
            if is_scarf(px[x, y]):
                px[x, y] = tint(px[x, y], color)


def cut_tail(im):
    """マフラーの、後ろへ流れている所を切り離す"""
    cx, cy, r = head_of(im)
    edge = int(cx - 9)
    tail = Image.new("RGBA", (SIZE, SIZE), CLEAR)
    t, px = tail.load(), im.load()
    for y in range(int(cy + r - 3), int(cy + r + 15)):
        for x in range(16, edge):
            if (x - cx) ** 2 + (y - cy) ** 2 > (r + 1.5) ** 2 and px[x, y][3]:
                t[x, y] = px[x, y]
                px[x, y] = CLEAR
    return tail, (edge + 1, int(cy + r + 5))


def green_cape(im):
    """ガルド。ルカの赤と見分けがつくように、マントを緑にする"""
    px = im.load()
    for y in range(40, 80):
        for x in range(SIZE):
            h, s, v = hsv(px[x, y])
            if px[x, y][3] and (h < 0.03 or h > 0.92) and s > 0.36 and v > 0.26:
                px[x, y] = (int(px[x, y][0] * 0.42), int(px[x, y][0] * 1.08), int(px[x, y][0] * 0.62), px[x, y][3])


def biggest(im):
    """いちばん大きい塊だけ残す"""
    px = im.load()
    left = {(x, y) for y in range(SIZE) for x in range(SIZE) if px[x, y][3]}
    best = set()
    while left:
        first = left.pop()
        part, todo = {first}, [first]
        while todo:
            at = todo.pop()
            for q in around(at[0], at[1], 1):
                if q in left:
                    left.remove(q)
                    part.add(q)
                    todo.append(q)
        best = max(best, part, key=len)
    for y in range(SIZE):
        for x in range(SIZE):
            if px[x, y][3] and (x, y) not in best:
                px[x, y] = CLEAR


def goggles(im):
    """ルカ。額に上げた探検用のゴーグル"""
    cx, cy, r = head_of(im)
    px = im.load()
    for y in range(SIZE):
        for x in range(SIZE):
            dx, dy = x - cx, y - cy
            if dx * dx + dy * dy > r * r or not px[x, y][3]:
                continue
            band = dy + 0.10 * dx + r * 0.62 # 少し前下がりの帯
            if -1.6 <= band <= 1.6:
                px[x, y] = (126, 78, 44, 255) if band < 0.6 else (92, 54, 32, 255)
            elif 1.6 < band <= 2.6:
                px[x, y] = LINE
    for ox in (0.12, 0.62):
        gx, gy = round(cx + r * ox), round(cy - r * 0.64)
        for y in range(gy - 5, gy + 6):
            for x in range(gx - 5, gx + 6):
                d = math.hypot((x - gx) * 1.1, y - gy)
                if d <= 2.4:
                    px[x, y] = (214, 244, 250, 255) if x - gx + y - gy < -1 else (112, 190, 214, 255)
                elif d <= 3.4:
                    px[x, y] = (222, 170, 84, 255)
                elif d <= 4.4:
                    px[x, y] = LINE


def hood(im):
    """ネロ。顔だけ出したフードと、腰の鍵束"""
    cx, cy, r = head_of(im)
    px = im.load()
    dark, mid, light = (58, 42, 86, 255), (78, 58, 116, 255), (112, 86, 158, 255)
    for y in range(SIZE):
        for x in range(SIZE):
            dx, dy = x - cx, y - cy
            if dx * dx + dy * dy > (r + 1.2) ** 2 or not px[x, y][3] or is_dark(px[x, y]) and dx * dx + dy * dy > (r - 0.5) ** 2:
                continue
            face = ((dx - r * 0.26) / (r * 0.72)) ** 2 + ((dy - r * 0.14) / (r * 0.70)) ** 2
            if face > 1.0:
                px[x, y] = LINE if face < 1.22 else light if dy < -r * 0.45 and dx > -r * 0.5 else mid if dx > -r * 0.6 else dark
            elif not is_dark(px[x, y]) and hsv(px[x, y])[2] > 0.6:
                px[x, y] = tint(px[x, y], (232, 214, 232))
    # 後ろへ垂れる、とがった先
    for i in range(11):
        half = 4.2 * (1 - i / 11) + 0.6
        mx, my = cx - r * 0.72 - i * 0.95, cy - r * 0.62 + i * 0.55 - 1.5
        for y in range(int(my - half - 1), int(my + half + 2)):
            x = round(mx)
            if abs(y - my) <= half:
                for q in ((x, y), (x + 1, y)):
                    if px[q][3] == 0 or is_dark(px[q]):
                        px[q] = mid if y < my else dark
    outline(im)
    # 腰に下げた鍵束。金の輪と鍵2本
    kx, ky = round(cx - 6), round(cy + r + 20)
    gold, shade = (255, 214, 104, 255), (206, 146, 52, 255)
    art = [" ooo ", "o   o", "o   o", " ooo ", " o  o", " o  o", " oo o", " o  oo", " oo o"]
    cells = [(kx + i, ky + j) for j, row in enumerate(art) for i, c in enumerate(row) if c == "o"]
    for x, y in cells:
        for q in around(x, y, 1):
            px[q] = LINE
    for i, q in enumerate(cells):
        px[q] = shade if q[0] > kx + 3 else gold


def frames(name, anim):
    sheet = Image.open(os.path.join(ART, name, anim + ".png")).convert("RGBA")
    return [sheet.crop((i * SIZE, 0, (i + 1) * SIZE, SIZE)) for i in range(6)]


def save(name, anim, list_of):
    sheet = Image.new("RGBA", (SIZE * 6, SIZE), CLEAR)
    for i, im in enumerate(list_of):
        sheet.paste(im, (i * SIZE, 0))
    os.makedirs(os.path.join(ART, name), exist_ok=True)
    sheet.save(os.path.join(ART, name, anim + ".png"))


def write_frames(name, anims):
    """Godotの SpriteFrames"""
    out = ['[gd_resource type="SpriteFrames" load_steps=%d format=3]\n' % (len(anims) * 7 + 1)]
    for a in anims:
        out.append('[ext_resource type="Texture2D" path="res://art/characters/%s/%s.png" id="%s"]' % (name, a, a))
    for a in anims:
        for i in range(6):
            out.append('\n[sub_resource type="AtlasTexture" id="%s_%d"]\natlas = ExtResource("%s")\nregion = Rect2(%d, 0, 96, 96)' % (a, i, a, i * SIZE))
    rows = []
    for a in anims:
        cells = ", ".join('{"duration": 1.0, "texture": SubResource("%s_%d")}' % (a, i) for i in range(6))
        rows.append('{"frames": [%s], "loop": %s, "name": &"%s", "speed": %s}' % (cells, "false" if a == "fall" else "true", a, {"idle": 5.0}.get(a, 8.0)))
    out.append("\n[resource]\nanimations = [%s]\n" % ", ".join(rows))
    with open(os.path.join(ART, name, "frames.tres"), "w") as f:
        f.write("\n".join(out))


def main():
    for name, scarf, dress in [("luka", (238, 88, 58), goggles), ("nero", (150, 92, 210), hood)]:
        for anim in ("idle", "walk"):
            done = []
            for im in frames("adventurer", anim):
                drop_sword(im)
                recolor_scarf(im, scarf)
                dress(im)
                done.append(im)
            save(name, anim, done)
        falls = []
        for angle in (18, 42, 62, 70, 58, 66):
            im = frames("adventurer", "walk")[2]
            drop_sword(im)
            recolor_scarf(im, scarf)
            tail, pivot = cut_tail(im)
            tail = tail.rotate(-angle, Image.NEAREST, center=pivot) # 落ちるとき、端が上へなびく
            biggest(tail)
            outline(tail)
            dress(im)
            tail.alpha_composite(im)
            falls.append(tail)
        save(name, "fall", falls)
        write_frames(name, ["idle", "walk", "fall"])
    for anim in ("idle", "walk"):
        done = []
        for im in frames("knight", anim):
            drop_sword(im)
            green_cape(im)
            done.append(im)
        save("gard", anim, done)
    write_frames("gard", ["idle", "walk"])


if __name__ == "__main__":
    main()
