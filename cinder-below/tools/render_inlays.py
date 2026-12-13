"""Regenerate spr_inlays: uv run --with pillow python tools/render_inlays.py"""

import json
from math import cos, pi, sin, tau
from pathlib import Path
from random import Random
from uuid import NAMESPACE_URL, uuid5

from PIL import Image, ImageDraw


SPRITES = Path(__file__).resolve().parents[1] / "sprites"
W, H = 480, 270
INK = "#14131f"
SHADOW = "#09091a99"
BRASS = ("#31202a", "#553436", "#825038", "#b07a47", "#dca665")
STONE = ("#191822", "#272531", "#393440", "#524956", "#71616a")


def offset(points, dx, dy):
    return [(x + dx, y + dy) for x, y in points]


def arc(x, y, a, b, start=0, end=tau):
    n = int(max(a, b) * (end - start)) + 1
    return [(round(x + a * cos(start + (end - start) * i / n)),
             round(y + b * sin(start + (end - start) * i / n))) for i in range(n + 1)]


class Tile:
    def __init__(self, seed):
        self.image = Image.new("RGBA", (W, H))
        self.pen = ImageDraw.Draw(self.image)
        self.rng = Random(seed)
        self.rand = self.rng.randint
        self.pick = self.rng.choice

    def box(self, x, y, w, h, color):
        self.pen.rectangle((x, y, x + w - 1, y + h - 1), color)

    def oval(self, x, y, a, b, color):
        self.pen.ellipse((x - a, y - b, x + a, y + b), color)

    def path(self, points, color, width=1):
        self.pen.line(points, color, width=width, joint="curve")

    def poly(self, points, color, edge=None):
        self.pen.polygon(points, color, edge)

    def glow(self, x, y, a, b, color, alpha):
        # A few flat bands, no resampling or filtering of the pixel silhouettes.
        halo = Image.new("RGBA", (2 * a + 1, 2 * b + 1))
        pen = ImageDraw.Draw(halo)
        for i in range(12):
            u, v = a * i // 12, b * i // 12
            pen.ellipse((u, v, 2 * a - u, 2 * b - v), color + f"{alpha * (i+1)**2 // 144:02x}")
        self.image.alpha_composite(halo, (x - a, y - b))

    def sides(self, paint):
        for flip in (False, True):
            side = Tile(self.rand(0, 99999))
            paint(side)
            self.image.alpha_composite(side.image.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
                                       if flip else side.image)

    def finish(self):
        # Keep the gate cheeks and the HUD/shake gutters completely transparent.
        for bounds in [(0, 0, W, 31), (0, 244, W, H), (218, 36, 262, 66),
                       (218, 214, 262, 242), (30, 125, 61, 165), (418, 125, 448, 165)]:
            self.pen.rectangle(bounds, (0, 0, 0, 0))
        return self.image


def leaf(t, x, y, dx, dy, colors):
    a, b, c = colors
    u, v = x + dx // 2, y + dy // 2
    w, h = round(-dy * .28), round(dx * .28)
    t.poly([(x, y), (u+w, v+h), (x+dx, y+dy), (u-w, v-h)], a)
    t.poly([(x, y), (u+w, v+h), (x+dx, y+dy)], b)
    t.path([(x, y), (u, v)], c)


def moss(t, x, y, width):
    for i in range(width):
        h = t.rand(1, 3) + int(1 + sin(i * .55))
        t.box(x+i, y-h, 1, h + t.rand(1, 4), "#23352b")
        t.box(x+i, y-h, 1, h, t.pick(("#475636", "#586637", "#415638")))
        if t.rand(0, 2):
            t.box(x+i, y-h, 1, 1, t.pick(("#819045", "#a49556", "#697d46")))


def root(t, knots):
    # Taper all the way to the tip. Multiple independent veins follow the same
    # bent centreline but wander across it, like the grain around a burl.
    rings = []
    for (x, y, a), (u, v, b) in zip(knots, knots[1:]):
        n = max(abs(u-x), abs(v-y))
        for i in range(n):
            rings.append((round(x+(u-x)*i/n), round(y+(v-y)*i/n), round(a+(b-a)*i/n)))
    for k, color in enumerate((INK, "#422831", "#623a30", "#895139")):
        for x, y, a in rings:
            r = a - k
            if r >= 0:
                t.oval(x, y - k//2, r, r, color)
    for j, color in enumerate(("#b17a45", "#69382b", "#482632", "#a56738", "#5c302c")):
        for i, (x, y, a) in enumerate(rings):
            if a <= 2:
                continue
            d = j*.3 - .6 + .25 * sin(.23*i + j)
            t.box(x + round(d*a), y + round((d-.14)*a), t.rand(1, 2), 1, color)


def cap(t, x, y, r):
    h = round(.7*r)
    t.oval(x, y+4, r, 3, SHADOW)
    t.poly([(x-2, y), (x+2, y), (x+1, y+3), (x-3, y+6), (x-3, y+3)], "#a47050", "#482731")
    t.oval(x, y, r+1, h//2+1, INK)
    t.oval(x, y, r, h//2, "#8d473c")
    for i in range(-r+2, r-1, 3):
        t.path([(x+i, y), (x+i//2, y+h//2-1)], "#d48c53")
    t.pen.pieslice((x-r-1, y-h-1, x+r+1, y+h+1), 180, 360, "#391e2a")
    t.pen.pieslice((x-r, y-h, x+r, y+h), 180, 360, "#962e29")
    t.pen.pieslice((x-r+1, y-h, x+r-2, y+h-2), 180, 360, "#c34a28")
    t.oval(x-1, y-h+2, max(1, r//2), 1, "#e67735")
    for dx, dy, w in [(-.62, .4, 2), (-.16, .78, 3), (.39, .48, 2), (.64, .22, 1)]:
        t.box(x+round(dx*r), y-round(dy*h), w if r > 6 else 1, 2 if w > 1 else 1, "#ebc68b")


def root_wall(t):
    drift = t.rand(-5, 5)
    for x, y, a, b in [(53, 78, 17, 37), (92, 57, 33, 9), (62, 215, 31, 12), (47, 192, 12, 24)]:
        t.oval(x, y, a, b, SHADOW)
    root(t, [(39, 86, 6), (61, 78, 4), (77, 82, 3), (88, 79, 2),
             (105, 89, 1), (124, 92, 0)])
    root(t, [(54, 194, 5), (67, 200, 4), (84, 195, 2), (94, 184, 1), (119, 182, 0)])
    root(t, [(39, 41, 8), (76, 40, 6), (99, 49, 6), (134, 51, 4),
             (149, 59, 2), (175, 62, 1), (184, 67, 0)])
    root(t, [(79, 44, 6), (89, 58, 5), (86, 66, 4), (97, 75, 2), (117, 76, 0)])
    root(t, [(53, 38, 12), (42, 58, 8), (47, 76+drift, 11), (40, 96, 8),
             (49, 111, 6), (65, 114, 3), (76, 123, 0)])
    root(t, [(47, 33, 6), (63, 46, 9), (60, 65, 7), (47, 77, 5), (50, 94, 4),
             (62, 97, 3), (80, 91, 1), (88, 96, 0)])
    root(t, [(40, 120, 3), (49, 106, 4), (44, 96, 3), (39, 83, 0)])
    root(t, [(40, 171, 4), (50, 182, 6), (44, 202, 8), (55, 216, 11),
             (83, 226, 7), (101, 225, 5), (117, 232, 3), (152, 231, 0)])
    root(t, [(39, 237, 8), (58, 215, 6), (76, 214, 4), (90, 204, 2), (113, 203, 0)])
    root(t, [(44, 206, 6), (59, 187, 3), (75, 182, 1), (83, 170, 0)])
    for x, y, w in [(34, 62, 24), (55, 47, 17), (91, 52, 26), (36, 92, 18), (65, 82, 12),
                    (39, 188, 13), (61, 219, 26), (109, 230, 29), (158, 230, 20), (56, 197, 12)]:
        moss(t, x, y, w)
        for _ in range(3):
            leaf(t, x+t.rand(1, w), y, t.rand(-10, 10), -t.rand(5, 13),
                 ("#29382c", "#516631", "#869044"))
    for x, y, r in [(50, 61, 10), (64, 67, 7), (44, 77, 6), (55, 89, 9), (43, 100, 5),
                    (100, 48, 7), (111, 52, 4), (44, 182, 6), (51, 190, 9), (45, 199, 5),
                    (70, 216, 10), (83, 220, 6), (95, 217, 4), (137, 228, 6)]:
        cap(t, x, y+t.rand(-2, 2), r)


def mossjaw():
    t = Tile(491)
    for j in range(10):
        x, y = 47, 60 + j*17
        while x < 415:
            w = min(t.rand(24, 52), 432-x)
            if 0 < 432-x-w < 18:
                w = 432-x
            stones = [(4, 0), (w-6, 0), (w-2, 3), (w-1, 11), (w-5, 15),
                      (3, 15), (0, 12), (1, t.rand(2, 7))]
            pts = offset(stones, x, y)
            t.poly(offset(pts, 0, 2), "#171a22")
            t.poly(pts, t.pick(("#2b3131", "#282f32", "#292c31", "#252b30")), "#202529")
            t.path(pts[7:]+pts[:2], "#383e38")
            if t.rand(0, 2) == 0:
                t.path(offset([(6, 0), (11, 5), (8, 7), (15, 9)], x, y), "#191f24")
            if abs(x-220) > 82 and t.rand(0, 1):
                for _ in range(17):
                    t.box(x+t.rand(0, 16), y+t.rand(-2, 4), t.rand(1, 5), t.rand(1, 2),
                          t.pick(("#354132", "#28392c", "#3e4933")))
            x += w
    for y in (60, 213):
        for x in (195, 263):
            t.box(x, y, 22, 15, "#23292d")
            t.path([(x+2, y+14), (x+2, y+2), (x+19, y+2), (x+19, y+14)], "#384039")
            moss(t, x+2, y+5, 12)
    # Petrified fiddlehead with a segmented limestone rim.
    x, y = 240, 143
    t.oval(x, y, 91, 57, "#1b2329ab")
    for i in range(26):
        a, b = i*tau/26+.012, (i+1)*tau/26-.01
        band = arc(x, y, 90, 56, a, b) + arc(x, y, t.rand(79, 83), 50, a, b)[::-1]
        t.poly(band, t.pick(("#383f35", "#313931", "#303837")), "#1d2427")
        t.path(arc(x, y, 89, 55, a+.03, b-.05), "#484c3b")
    stem = []
    for i in range(311):
        a, r = i/32-.65, 3+i*.228
        stem.append((round(x+cos(a)*r), round(y+sin(a)*r*.62)))
    t.path(stem, "#182323", 7)
    t.path(stem, "#47503a", 4)
    t.path(offset(stem, 0, -1), "#586041")
    for i in range(102, 306, 13):
        a = i/32-.65
        dx, dy = round(-18*sin(a)-9*cos(a)), round(11*cos(a)-7*sin(a))
        leaf(t, *stem[i], dx, dy, ("#333f30", "#50583b", "#61654a"))
    # A broad serrated leaf, split with an engraved midrib.
    edge = [(193, 156), (183, 154), (174, 148), (178, 147), (170, 139), (171, 130),
            (176, 134), (177, 126), (182, 121), (182, 125), (194, 118), (203, 115), (216, 103)]
    t.poly(edge + [(211, 119), (212, 127), (207, 133), (211, 133), (205, 145),
                   (201, 147), (204, 147)], "#3e4734", "#202921")
    t.poly(edge + [(198, 128), (191, 141)], "#4a5239")
    t.path([(213, 174), (201, 167), (192, 154), (191, 141), (198, 128), (215, 105)], "#656644", 2)
    t.path([(175, 140), (191, 149), (204, 138)], "#333d2e")
    t.path([(184, 128), (193, 138), (208, 125)], "#333d2e")
    t.path([(177, 145), (187, 151), (191, 152)], "#595e3c")
    for _ in range(190):
        t.box(t.rand(165, 315), t.rand(94, 188), t.rand(1, 3), 1, "#252f2b")
    t.sides(root_wall)
    return t.finish()


def pool(t, x, y, a, b):
    # Uneven, stepped shore with broken caustics and reflected windows.
    for j in range(-b, b+1):
        w = round(a*(1-(abs(j)/b)**2)**.5)
        l = max(48, x-w+t.rand(-4, 4)+round(6*sin(j*.29)))
        r = min(431, x+w+t.rand(-3, 4)+round(5*cos(j*.32)))
        if l >= r or not 59 <= y+j <= 226:
            continue
        t.box(l, y+j, r-l+1, 1, "#10333dda" if abs(j) < b*.82 else "#19414aaf")
        t.box(r-2, y+j, 3, 1, t.pick(("#27515a", "#18333c", "#1c4349")))
        for _ in range((r-l)//15):
            k = t.rand(l, r)
            t.box(k, y+j, min(t.rand(2, 12), r-k+1), 1, t.pick(("#1b4852", "#102938", "#235158")))
        if j % 3 and l < x < r:
            t.box(x+t.rand(-9, 2), y+j, t.rand(3, 14), 1,
                  t.pick(("#2d5760", "#30686b", "#204c5c")))
    for _ in range(3):
        u, v = x+t.rand(-a//3, a//3), min(222, y+t.rand(0, b//2))
        t.path(arc(u, v, 10, 3, .2, 2.8), "#397277")
        t.path(arc(u, v, 14, 4, 3.7, 5.3), "#29565e")


def glass_wall(t):
    for x in (111, 180):
        t.oval(x, 53, 19, 17, "#0e1924")
        t.oval(x, 53, 17, 16, "#395055")
        t.oval(x, 53, 15, 14, "#143139")
        t.box(x-15, 51, 31, 15, "#143139")
        for j in range(14):
            t.box(x-10, 44+j, 21, 1, ("#26505a", "#316e71", "#408783", "#599d8e")[j//4])
        for k in (-15, -11, -4, 3, 10, 14):
            t.box(x+k, 43, 2, 16, "#132532")
        for k in (-11, -4, 3):
            t.path([(x+k, 49), (x+k+4, 44), (x+k+7, 49)], "#192e3b")
        t.box(x-18, 57, 37, 4, "#1c3034")
        t.box(x-19, 57, 39, 1, "#49706c")
        t.glow(x, 55, 29, 34, "#47dbc1", 44)
    for y in (80, 205):
        t.box(34, y-15, 14, 31, "#112230")
        t.box(36, y-14, 10, 29, "#397273")
        for i in range(6):
            t.box(35, y-14+i*5, 13, 2, "#142830")
            t.box(36, y-14+i*5, 1, 1, "#5eb7a6")
    for x, y, r in [(61, 91, 6), (72, 94, 5), (82, 90, 3), (103, 74, 5),
                    (161, 84, 6), (145, 81, 3), (67, 184, 6), (59, 190, 4),
                    (92, 215, 8), (81, 219, 5), (155, 204, 6), (163, 201, 3)]:
        t.oval(x, y+1, r, r//2, "#112736")
        t.oval(x, y, r, r//2, "#42735a")
        t.path([(x-r+2, y-r//2+1), (x+1, y-r//2+1)], "#699568")
        t.poly([(x, y), (x+r, y-1), (x+r, y+2)], "#1a4141")
        if r > 5:
            for dx in (-2, 0, 2):
                t.path([(x, y), (x+dx, y-4+abs(dx))], "#bb98aa", 2)
            t.box(x, y-3, 1, 2, "#ddc494")
    # Catenary vines loop over the arches; leaves gather at the anchors.
    for a, b in [(37, 83), (64, 144), (124, 165), (154, 204)]:
        t.path(arc((a+b)//2, 35, (b-a)//2, t.rand(16, 24), 0, pi), "#335535", 2)
    for x, end in [(41, 118), (49, 96), (56, 81), (63, 73), (89, 63), (99, 55),
                   (126, 72), (134, 60), (151, 49), (167, 57), (197, 70), (205, 54)]:
        phase = t.rand(1, 9)
        last = (x, 34)
        for y in range(34, end+t.rand(-6, 6), 4):
            u = x+round(sin(y*.17+phase)*4)
            t.path([last, (u, y)], "#152b27", 3)
            t.path([last, (u, y)], "#4c7850")
            last = (u, y)
            leaf(t, u, y, t.pick((-1, 1))*t.rand(3, 8), t.rand(5, 10),
                 t.pick((("#184032", "#336343", "#51864e"), ("#245345", "#47835c", "#81a45d"))))
        t.glow(*last, 13, 16, "#22e6c7", 82)
        t.box(last[0]-1, last[1], 2, 3, "#66cdb2")
    for x, y in [(46, 184), (49, 215), (61, 225), (91, 230), (133, 231), (186, 229)]:
        for _ in range(8):
            leaf(t, x, y, t.rand(-13, 15), -t.rand(5, 18),
                 ("#1b4238", "#37654a", "#619265"))
        t.glow(x, y-8, 17, 15, "#41f4cd", 58)
        for _ in range(6):
            t.box(x+t.rand(-7, 7), y-t.rand(4, 21), t.rand(1, 2), 1, "#6ccbb4")


def mossvault():
    t = Tile(229)
    t.box(48, 59, 384, 169, "#0b333b62")

    def water(t):
        for bounds in [(117, 69, 85, 17), (68, 98, 27, 32), (69, 190, 25, 30),
                       (139, 211, 74, 14), (94, 207, 51, 24), (152, 95, 23, 6)]:
            pool(t, *bounds)
        pool(t, 78, 143, 13, 30)
        for x, y in [(186, 184), (133, 154), (113, 113), (195, 107)]:
            pool(t, x+t.rand(-20, 20), y+t.rand(-6, 6), t.rand(12, 30), 4)
        glass_wall(t)

    t.sides(water)
    return t.finish()


def panel(t, x, y, w, h, colors):
    a, b, c, d, e = colors
    t.box(x-1, y-1, w+2, h+3, INK)
    t.box(x, y, w, h, b)
    t.box(x, y, w-1, h-2, c)
    t.box(x, y, w-1, 1, d)
    t.box(x, y, 1, h-2, d)
    t.box(x+1, y+1, w-3, 1, e)
    t.box(x+1, y+h-2, w-2, 1, a)


def grate(t, x, y, w, h, hot=False):
    panel(t, x, y, w, h, BRASS)
    t.box(x+2, y+2, w-4, h-5, "#592634" if hot else "#141422")
    for i in range(x+3, x+w-4, 4):
        if hot:
            t.box(i, y+6, 3, h-9, "#bd4a29")
            t.box(i, y+h-8, 3, 4, "#ed8b39")
        t.box(i, y+3, 2, h-6, "#31303c")
        t.box(i, y+3, 1, h-7, "#56515a")
    t.box(x+2, y+h//2-1, w-4, 2, "#312332")
    t.box(x+2, y+h//2-1, w-4, 1, "#69504a")


def blades(t, x, y, k, shade, gold):
    for sign in (-1, 1):
        def shape(points, color):
            t.poly([(x+sign*dx*k, y+dy*k) for dx, dy in points], color)

        shape([(-8, 6), (-7, 8), (7, -6), (8, -9), (5, -8)], shade)
        shape([(-4, 3), (-3, 4), (7, -6), (8, -9)], gold)
        shape([(-7, 2), (-6, 1), (-1, 6), (-2, 7)], gold)
        shape([(-9, 7), (-8, 6), (-6, 8), (-8, 9)], gold)


def pit_wall(t):
    # Heavy folds with a swallowtail cut and stitched double selvage.
    for x, w in [(55, 16), (113, 30), (180, 18)]:
        panel(t, x-w//2-4, 35, w+9, 5, BRASS)
        for i in range(w+1):
            u = x-w//2+i
            h = 15 + w//2 + abs(i-w//2)//2
            color = ("#501f30", "#802739", "#702031", "#5f1929", "#421927")[(i//2) % 5]
            t.box(u, 40, 1, h+3, SHADOW)
            t.box(u, 39, 1, h, color)
            t.box(u, 37, 1, 3, "#963a39")
            t.box(u, 40, 1, 2, "#481b29")
            t.box(u, 36+h, 1, 1, "#b47846")
            t.box(u, 34+h, 1, 1, "#984637")
            if i in (1, w-1):
                t.box(u, 39, 1, h, "#b47846")
        if w > 20:
            blades(t, x, 54, 1, "#ab784d", "#e5b870")
        else:
            t.path([(x, 42), (x-3, 48), (x, 53), (x+3, 48), (x, 42)], "#c88954")
    for y in (96, 191):
        for u in (y-16, y+15):
            t.box(38, u, 37, 3, "#33212c")
            t.box(38, u, 37, 1, "#976344")
            t.box(58, u-1, 4, 4, "#60403b")
        panel(t, 34, y-13, 15, 28, BRASS)
        for j in (-7, 0, 7):
            panel(t, 39, y+j-3, 14, 6, STONE)
            t.box(46, y+j-2, 8, 3, INK)
            t.box(46, y+j-2, 5, 1, "#795139")
            t.box(51, y+j-3, 2, 1, "#c58c52")
        grate(t, 62, y-11, 15, 24)
    for x in (69, 129):
        grate(t, x, 221, 43, 11)
    for y in (79, 207):
        grate(t, 129, y-6, 22, 12)
    for x in (51, 191):
        panel(t, x-7, 222, 15, 14, BRASS)
        t.oval(x, 228, 5, 4, INK)
        t.oval(x, 228, 3, 3, "#65403a")
        t.box(x-1, 226, 3, 1, "#c89057")


def pit(duel):
    t = Tile(88)
    # An engraved, chamfered track around the sunken arena.
    def rail(d):
        return [(158, 74+d), (322, 74+d), (390-d, 108), (390-d, 178),
                (322, 212-d), (158, 212-d), (90+d, 178), (90+d, 108), (158, 74+d)]

    t.poly(rail(0), "#271c27a8")
    for d, color, width in [(-2, "#191923", 4), (0, "#594039", 2), (1, "#886040", 1),
                            (5, "#493438", 6), (8, "#25202b", 2), (9, "#69453b", 1)]:
        t.path(rail(d), color, width)
    for x, y in rail(4)[:-1]:
        t.oval(x, y, 6, 5, "#261d27")
        t.oval(x, y, 5, 4, "#825537")
        t.oval(x, y, 4, 3, "#452a2f")
        t.oval(x, y, 2, 1, "#966643")
    for x in range(170, 316, 10):
        for y in (79, 207):
            t.path([(x-4, y-1), (x, y+1), (x+4, y-1)], "#80583e")
    for x in (95, 385):
        for y in range(117, 173, 7):
            t.box(x-1, y, 3, 2, "#85593e")
    for i in range(8):
        a = i*pi/4
        for r, color in [(76, "#1c1722"), (74, "#624137"), (68, "#51373a")]:
            t.path(arc(240, 143, r, r//2, a+.04, a+.74), color, 2 if r == 76 else 1)
    if duel:
        blades(t, 240, 143, 3, "#4a3538", "#68473d")
    else:
        # Three notched waves in the Gauntlet's seal.
        for x in (206, 240, 274):
            for sign in (-1, 1):
                t.poly([(x-10, 143+sign*7), (x, 143+sign*15), (x+10, 143+sign*7),
                        (x, 143+sign*10)], "#654133")
            t.oval(x, 143, 3, 2, "#523736")
    for _ in range(120):
        x, y = t.rand(116, 356), t.rand(89, 196)
        t.path([(x, y), (x+t.rand(1, 6), y-2)], t.pick(("#362932", "#211a26")))
    t.sides(pit_wall)
    return t.finish()


def candle(t, x, y, h):
    t.oval(x, y, 4, 1, "#331f2b")
    t.box(x-1, y-h, 4, h, "#90533c")
    t.box(x-1, y-h, 2, h-1, "#d7955b")
    t.box(x-1, y-h, 1, h//2, "#f3c683")
    t.box(x+1, y-h-1, 1, 2, "#593036")
    t.glow(x, y-h-3, 18, 18, "#ff7c2f", 84)
    t.poly([(x+1, y-h-7), (x+2, y-h-3), (x, y-h-2), (x-1, y-h-4)], "#ed8a36")
    t.box(x, y-h-4, 2, 2, "#ffdc88")


def lamp(t, x, y):
    # Lantern and sacred flame, worked into the weft rather than floating.
    ochre, silk = "#a96f45", "#dfb375"
    t.path([(x, y-20), (x-4, y-16), (x, y-12), (x+4, y-16), (x, y-20)], ochre, 2)
    t.poly(offset([(-14, -6), (0, -15), (14, -6), (10, -6), (7, 9),
                   (-7, 9), (-10, -6)], x, y), "#512235", silk)
    for j in (-7, -5, 9, 11):
        w = 12 if j < 0 else 10
        t.box(x-w, y+j, w*2+1, 1, silk)
    t.poly(offset([(0, 7), (-4, 3), (0, -4), (1, 1), (3, -1), (4, 3)], x, y), ochre)
    t.path([(x, y+5), (x, y+2)], silk, 2)
    for sign in (-1, 1):
        for j in (-5, 1, 7):
            t.path([(x+12*sign, y+1), (x+19*sign, y+j)], ochre)
        t.path([(x+sign*6, y+12), (x, y+16), (x, y+19)], silk)


def offerings(t):
    for y in (89, 202):
        t.oval(96, y+3, 23, 7, SHADOW)
        panel(t, 78, y-1, 36, 6, STONE)
        for x, h in [(81, 8), (86, 14), (90, 5), (107, 9)]:
            candle(t, x, y, h)
        # Gilded bowl of fruit and fallen petals.
        for x, j in [(95, -5), (99, -7), (103, -5), (98, -4)]:
            t.oval(x, y+j, 2, 2, "#933643")
            t.box(x-1, y+j-1, 2, 1, "#d26a50")
        t.poly([(91, y-4), (107, y-4), (103, y+1), (95, y+1)], "#8b523b")
        t.box(91, y-4, 17, 1, "#e0af60")
        t.box(96, y+1, 7, 1, "#b7874a")
        for _ in range(16):
            t.box(t.rand(69, 115), y+t.rand(6, 14), t.rand(1, 3), 1,
                  t.pick(("#90414a", "#703242", "#965343")))
    for y in (80, 204):
        panel(t, 40, y-10, 14, 22, STONE)
        t.oval(47, y, 4, 6, "#302233")
        t.oval(47, y, 2, 3, "#996842")
    for x in (108, 179):
        panel(t, x-14, 55, 29, 5, STONE)
        for dx in (-8, -3, 3, 8):
            candle(t, x+dx, 54, t.rand(5, 13))


def shrine():
    t = Tile(628)
    # Ashlar plinth with two low steps and a chamfer on each block.
    t.box(118, 79, 245, 136, SHADOW)
    t.box(120, 76, 241, 134, "#25222d")
    for y in (77, 199):
        for x in range(120, 354, 22):
            panel(t, x, y, 21, 10, STONE)
            t.box(x+8, y+4, 5, 1, "#ab7852")
    for x in (120, 350):
        for y in range(88, 199, 16):
            panel(t, x, y, 11, 15, STONE)
    t.box(134, 84, 215, 120, "#1e1624")
    for x in range(136, 346, 3):
        for y, s in [(83, -1), (198, 1)]:
            k = t.rand(3, 6)
            t.path([(x, y), (x, y+2*s), (x+t.rand(-1, 1), y+k*s)],
                   t.pick(("#9e5938", "#da9f54", "#743842")))
    t.box(136, 83, 209, 116, "#642039")
    for d, color in [(1, "#99613d"), (3, "#c99455"), (5, "#392439"), (14, "#321f34"),
                     (15, "#92543b"), (17, "#c78b53"), (19, "#4c1c35")]:
        t.pen.rectangle((136+d, 83+d, 344-d, 198-d), outline=color)
    for a in range(0, 193, 12):
        for y in (93, 188):
            t.path(offset([(-5, 0), (0, -4), (5, 0), (0, 4), (-5, 0)], 144+a, y), "#d9a760")
            t.box(143+a, y-1, 3, 3, "#a14b3b")
    for x in (146, 334):
        for y in range(103, 186, 8):
            t.path([(x-3, y+2), (x, y-2), (x+3, y+2)], "#bc874c", 2)
    for x in (183, 297):
        t.poly([(x-26, 141), (x, 106), (x+26, 141), (x, 176)], "#412036", "#976045")
        lamp(t, x, 141)
    t.poly([(202, 141), (240, 104), (278, 141), (240, 178)], "#462138", "#976045")
    for y in (112, 169):
        for x in (162, 206, 274, 318):
            t.path([(x-4, y), (x+4, y)], "#b16c45", 2)
            t.path([(x, y-4), (x, y+4)], "#b16c45", 2)
    # Broken threads, pile loss and horizontal warp lines.
    for y in range(83, 199, 2):
        for x in range(136+y%3, 344, 3):
            if t.rand(0, 3):
                t.box(x, y, t.rand(1, 2), 1, t.pick(("#501931", "#81313b", "#582037")))
    for _ in range(42):
        x, y = t.rand(141, 335), t.rand(88, 193)
        for _ in range(t.rand(2, 11)):
            t.box(x+t.rand(-5, 5), y+t.rand(-2, 2), t.rand(1, 4), 1, "#442039")
    t.sides(offerings)
    return t.finish()


RUNES = (
    [(-3, -2), (0, -4), (3, -2), (-2, 1), (0, 4), (2, 1), (-3, -2)],
    [(-2, -4), (-2, 4), (3, 0), (-2, -3)],
    [(-3, 0), (0, -3), (3, 0), (0, 3), (0, -4)],
    [(-3, -3), (-3, 0), (3, -3), (3, 0), (-2, 4)],
    [(-3, -4), (1, 0), (-3, 4), (-1, 0), (3, 0)],
    [(0, 4), (0, -4), (3, -1), (-3, 1), (-3, -3)],
)


def guardian(biome):
    t = Tile(1042+biome)
    dark, mid, light = [
        ("#314039", "#557249", "#aac875"), ("#4e3030", "#98533c", "#e8944d"),
        ("#3d3049", "#765384", "#c59bcc"), ("#293f48", "#417685", "#7abcc4"),
        ("#482c38", "#894353", "#d47465"),
    ][biome]
    x, y = 240, 143
    t.box(48, 59, 384, 169, "#10101c89")
    t.oval(x, y, 132, 65, "#181723da")
    # Distinct courses of basalt, missing voussoirs and cracked enamel.
    for i in range(36):
        a, b = i*tau/36+.007, (i+1)*tau/36-.007
        if i in (3, 14, 22, 30):
            continue
        outer = arc(x, y, 132, 65, a, b)
        inner = arc(x, y, 106, 51, a, b)
        t.poly(outer+inner[::-1], t.pick(("#2b2530", "#302831", "#252430")), "#13121c")
        for r, c in [(131, "#5b403a"), (126, dark), (108, "#634337")]:
            t.path(arc(x, y, r, r//2-1, a, b), c)
        u, v = round(x+118*cos((a+b)/2)), round(y+57*sin((a+b)/2))
        t.path(offset(RUNES[(i+biome)%6], u, v), t.pick((mid, "#80604a")))
        if i % 4 == 0:
            t.path([(u-7, v-5), (u+4, v), (u, v+2), (u+7, v+7)], "#161422")
    for k in range(2):
        pts = [(round(x+95*cos(i*tau/3+k*pi/3)), round(y+47*sin(i*tau/3+k*pi/3)))
               for i in range(4)]
        t.path(pts, "#453137")
        t.path(offset(pts, 0, 2), dark)
    for r in (97, 93, 44, 38):
        t.path(arc(x, y, r, r//2), "#523a37" if r % 2 else dark)
    t.poly([(x-29, y), (x, y-13), (x+29, y), (x, y+13)], "#292130", "#654239")
    t.path([(x+dx*3, y+dy*2) for dx, dy in RUNES[biome]], dark, 3)
    t.path([(x+dx*3, y+dy*2) for dx, dy in RUNES[biome]], "#695049")
    for i in (3, 14, 22, 30):
        a = (i+.5)*tau/36
        u, v = round(x+118*cos(a)), round(y+57*sin(a))
        for _ in range(13):
            p, q = u+t.rand(-10, 10), v+t.rand(-7, 7)
            t.poly([(p-3, q), (p+2, q-2), (p+4, q+1), (p, q+3)], "#3a3038", INK)
        t.path([(u, v), (u+3, v-6), (u+14, v-8), (u+20, v-14)], "#12111d", 2)

    def pylons(t):
        # Local material at the base of each chain ties the guardian to its stage.
        if biome in (0, 3):
            for y in (71, 217):
                pool(t, 107, y, 57, 12)
                if biome == 0:
                    moss(t, 88, y+6, 15)
                    for u in (88, 94, 98, 109, 114, 120):
                        leaf(t, u, y+7, t.rand(-9, 9), -t.rand(7, 14),
                             ("#18332d", "#426348", "#718058"))
        elif biome == 1:
            for y in (44, 222):
                grate(t, 94, y, 33, 13, True)
                t.glow(110, y+5, 34, 22, "#f86531", 60)
        elif biome == 2:
            for y in (47, 218):
                t.oval(109, y, 12, 10, mid)
                t.oval(113, y-2, 11, 9, "#241e34")
                for dx in (-20, 20):
                    t.path([(109+dx, y-7), (106+dx, y), (109+dx, y+7), (112+dx, y),
                            (109+dx, y-7)], mid)
        else:
            for y in (48, 216):
                t.poly(offset([(-16, -7), (-6, 0), (0, -11), (6, 0), (16, -7),
                               (12, 6), (-12, 6)], 109, y), "#632f3a", "#9e6c40")
                t.box(97, y+3, 25, 1, "#975d36")
                t.oval(109, y, 2, 2, "#bb7044")
        for j in (0, 1):
            base = (80, 232)[j]
            for k in range(16):
                u = 62+6*k
                v = base-19+round(11*sin(k*pi/15))
                t.pen.ellipse((u-4, v-2, u+4, v+2), outline="#14121f", width=2)
                t.path([(u-3, v), (u-1, v-1), (u+3, v-1)], "#755044")
            for u in (65, 151):
                h = 40 if u == 65 else 29
                v = base-h
                t.oval(u, base+1, 19, 5, SHADOW)
                panel(t, u-14, base-6, 29, 10, STONE)
                panel(t, u-11, base-9, 23, 6, BRASS)
                panel(t, u-8, v+7, 17, h-15, BRASS)
                t.box(u-5, v+8, 11, h-17, "#211b29")
                for i in range(v+13, base-11, 9):
                    t.path(offset(t.pick(RUNES), u, i), light)
                panel(t, u-10, v+4, 21, 6, BRASS)
                for sign in (-1, 1):
                    t.poly([(u+sign*10, v+6), (u+sign*12, v-6), (u+sign*4, v+4)], "#92613d", "#422937")
                t.poly([(u-5, v), (u, v-8), (u+5, v), (u, v+6)], mid, "#231e2b")
                t.path([(u-3, v), (u, v-5), (u, v+3)], light)
                t.glow(u, v, 19, 20, light, 54)
        for y in (100, 183):
            panel(t, 34, y-18, 13, 38, BRASS)
            t.box(36, y-16, 9, 33, dark)
            for i in range(-1, 2):
                t.path(offset(t.pick(RUNES), 40, y+i*10), light)

    t.sides(pylons)
    return t.finish()


def foundry_wall(t):
    for y in (45, 231):
        for j, c in enumerate((INK, "#593233", "#784233", "#a15b38", "#bd743b",
                               "#834336", "#633035", "#46222d", INK)):
            t.box(42, y-4+j, 157, 1, c)
        for u in (57, 93, 138, 189):
            panel(t, u, y-6, 6, 14, BRASS)
    # Recessed flywheels linked to the furnace stacks by elbow pipes.
    for y in (58, 215):
        x = 53
        for k in range(12):
            a = k*pi/6
            t.path([(x, y), (x+round(21*cos(a)), y+round(21*sin(a)))], INK, 7)
            t.path([(x, y), (x+round(20*cos(a)), y+round(20*sin(a)))], "#754239", 5)
        for r, c in [(18, "#452636"), (17, "#b06b3e"), (16, "#774338"),
                     (13, "#2b1926"), (11, "#161423"), (6, "#a45f38"), (4, "#402437")]:
            t.oval(x, y, r, r, c)
        for k in range(6):
            a = k*pi/3
            t.path([(x, y), (x+round(12*cos(a)), y+round(12*sin(a)))], "#764437", 3)
        t.oval(x, y, 3, 3, "#382132")
        t.box(x-1, y-2, 3, 1, "#c88349")
    for y in (103, 181):
        grate(t, 34, y-14, 17, 29, True)
        t.glow(44, y+6, 33, 28, "#f6511e", 72)
    for x in (109, 181):
        panel(t, x-20, 33, 41, 32, STONE)
        grate(t, x-16, 36, 33, 26, True)
        t.glow(x, 57, 42, 30, "#fd6327", 94)
        grate(t, x-16, 220, 33, 14, True)
        t.glow(x, 226, 40, 21, "#f86023", 67)
        for _ in range(17):
            t.box(x+t.rand(-14, 14), t.rand(206, 221), 1, 1, t.pick(("#aa522c", "#783637")))
        for j in range(11):
            w = 12-j
            t.box(x-w+t.rand(-2, 2), 65+j*2, w*2, 1, "#c04e2639")


def hollow_wall(t):
    # Torn mourning veils below a crescent clerestory.
    for x in (97, 167):
        for dx in range(-35, 36):
            n = round(10*(1-(dx/35)**2))
            h = 11+n*2+t.rand(0, 3)
            t.box(x+dx, 34, 1, h, ("#372744", "#483256", "#312440", "#533761")[(dx//3)%4])
            t.box(x+dx, 35+n*2, 1, 1, "#82597b")
            t.box(x+dx, 43+n*2, 1, 1, "#af8193")
        t.oval(x, 45, 9, 9, "#b699bc")
        t.oval(x+3, 43, 8, 8, "#392a53")
        for dx in (-26, 0, 26):
            u = x+dx
            y = 58 if dx else 70
            t.path([(u, y-8), (u, y+4)], "#987089")
            t.oval(u, y+4, 1, 2, "#d8afab")
    for x, y in [(52, 77), (44, 107), (49, 182), (58, 219), (125, 223), (186, 228)]:
        t.glow(x, y, 38, 28, "#9663e4", 72)
        for dx in (-10, 8, 0):
            u = x+dx
            h = t.rand(13, 23) if not dx else t.rand(6, 13)
            tip = (u+dx//2, y-h)
            t.poly([(u-6, y), (u-5, y-h//2), tip, (u+5, y-h//2), (u+4, y)], "#493361", INK)
            t.poly([(u-4, y-2), (u-4, y-h//2), tip, (u, y-h//2)], "#81599a")
            t.path([(u-4, y-h//2), tip, (u+2, y-h//2)], "#c099c1")
        for _ in range(8):
            t.box(x+t.rand(-14, 14), y+t.rand(-5, 2), t.rand(2, 5), 2, "#2c203f")
    for y in (82, 196):
        for j in range(4):
            t.path(arc(139, y, 61-j*7, 23-j*3, .4 if y == 82 else 3.6,
                       2.7 if y == 82 else 5.8), "#463250")


def biome_detail(depth):
    t = Tile(853)
    t.box(48, 59, 384, 169, "#61151a26" if depth == 3 else "#48215836")
    t.sides(foundry_wall if depth == 3 else hollow_wall)
    return t.finish()


def save_sprite(atlas):
    # Preserve the project's GameMaker sprite/sequence format and origin. Stable
    # UUIDs keep layer paths and the keyframe's channel reference reproducible.
    template = (SPRITES / "spr_arenas" / "spr_arenas.yy").read_text()
    doc = json.loads(template)
    frame = doc["frames"][0]["name"]
    layer = doc["layers"][0]["name"]
    key = doc["sequence"]["tracks"][0]["keyframes"]["Keyframes"][0]["id"]
    ids = {}
    for role, old in [("frame", frame), ("layer", layer), ("key", key)]:
        ids[role] = str(uuid5(NAMESPACE_URL, "cinder-below/spr_inlays/" + role))
        template = template.replace(old, ids[role])
    doc = json.loads(template.replace("spr_arenas", "spr_inlays"))
    doc.update(width=atlas.width, height=atlas.height,
               bbox_right=atlas.width-1, bbox_bottom=atlas.height-1)
    folder = SPRITES / "spr_inlays"
    layers = folder / "layers" / ids["frame"]
    layers.mkdir(parents=True, exist_ok=True)
    (folder / "spr_inlays.yy").write_text(json.dumps(doc, indent=2) + "\n")
    atlas.save(folder / (ids["frame"] + ".png"))
    atlas.save(layers / (ids["layer"] + ".png"))


if __name__ == "__main__":
    # Row-major indices shared with lk_draw_game. 7..11 are indexed by biome.
    tiles = [mossjaw(), mossvault(), pit(False), pit(True), shrine(),
             biome_detail(3), biome_detail(5), *(guardian(i) for i in range(5))]
    atlas = Image.new("RGBA", (4*W, 3*H))
    for index, tile in enumerate(tiles):
        atlas.paste(tile, ((index % 4)*W, (index // 4)*H))
    save_sprite(atlas)
