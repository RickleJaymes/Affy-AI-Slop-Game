"""Draws the white symbols for skills and perks into assets/ui/glyphs/.
Run: python3 tools/art/glyphs.py   (needs pillow)"""
import math, os
from PIL import Image, ImageDraw
OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "ui", "glyphs")
N, S = 96, 8            # final size, supersampling
W = 255


class Pen:
    """Coordinates run 0..100 in both directions."""
    def __init__(self):
        self.im = Image.new("L", (N * S, N * S), 0)
        self.d = ImageDraw.Draw(self.im)
        self.k = N * S / 100

    def p(self, pts): return [(x * self.k, y * self.k) for x, y in pts]
    def poly(self, *pts, v=W): self.d.polygon(self.p(pts), fill=v)
    def disc(self, x, y, r, v=W): self.d.ellipse(self.p([(x - r, y - r), (x + r, y + r)]), fill=v)
    def oval(self, x0, y0, x1, y1, v=W): self.d.ellipse(self.p([(x0, y0), (x1, y1)]), fill=v)
    def box(self, x0, y0, x1, y1, r=0, v=W): self.d.rounded_rectangle(self.p([(x0, y0), (x1, y1)])[0] + self.p([(x0, y0), (x1, y1)])[1], r * self.k, fill=v)
    def line(self, *pts, w=8, v=W):
        self.d.line(self.p(pts), fill=v, width=int(w * self.k), joint="curve")
        for x, y in (pts[0], pts[-1]): self.disc(x, y, w / 2, v)
    def arc(self, x, y, r, a0, a1, w=8, v=W):
        n = 40
        self.line(*[(x + r * math.cos(math.radians(a0 + (a1 - a0) * i / n)), y + r * math.sin(math.radians(a0 + (a1 - a0) * i / n))) for i in range(n + 1)], w=w, v=v)


def star(q, x, y, r0, r1, n, v=W, turn=0.0):
    q.poly(*[(x + (r0 if i % 2 else r1) * math.cos(math.pi * i / n + turn), y + (r0 if i % 2 else r1) * math.sin(math.pi * i / n + turn)) for i in range(2 * n)], v=v)


def bullet(q):
    for x in (24, 50, 76):
        q.box(x - 9, 48, x + 9, 82, 2); q.poly((x - 9, 45), (x + 9, 45), (x + 7, 30), (x, 17), (x - 7, 30))
def target(q):
    q.arc(50, 50, 28, 0, 360, 7); q.disc(50, 50, 6)
    for a, b in (((50, 10), (50, 32)), ((50, 68), (50, 90)), ((10, 50), (32, 50)), ((68, 50), (90, 50))): q.line(a, b, w=7)
def reload(q):
    q.arc(50, 50, 31, -60, 215, 9); q.poly((50, 5), (50, 37), (75, 21))
def bolt(q): q.poly((58, 6), (20, 56), (45, 56), (38, 94), (80, 40), (54, 40))
def grenade(q):
    q.oval(25, 36, 73, 90); q.box(38, 20, 60, 34, 3); q.line((58, 20), (78, 28), (80, 52), w=6); q.arc(27, 22, 9, 0, 360, 5)
    for y in (52, 68): q.line((30, y), (68, y), w=3, v=0)
    q.line((49, 42), (49, 86), w=3, v=0)
def skull(q):
    q.oval(18, 12, 82, 72); q.box(33, 58, 67, 86, 5); q.disc(37, 45, 9.5, 0); q.disc(63, 45, 9.5, 0); q.poly((50, 54), (44, 66), (56, 66), v=0)
    for x in (43, 50, 57): q.line((x, 75), (x, 86), w=3, v=0)
def boot(q):
    q.poly((30, 12), (58, 12), (58, 50), (84, 62), (88, 76), (30, 76)); q.box(27, 80, 89, 88, 2)
    for y in (26, 38): q.line((46, y), (57, y), w=3, v=0)
def shield(q):
    q.poly((50, 8), (84, 20), (82, 52), (70, 76), (50, 92), (30, 76), (18, 52), (16, 20)); q.poly((50, 20), (72, 28), (71, 50), (62, 68), (50, 78), v=0)
def fist(q):
    for i, x in enumerate((24, 39, 54, 69)): q.box(x, 24 + (i == 0) * 4 + (i == 3) * 3, x + 13, 54, 5)
    q.box(24, 48, 82, 72, 8); q.box(18, 50, 56, 62, 6); q.box(33, 72, 74, 90, 3); q.line((26, 63, ), (56, 63), w=3, v=0)
def slam(q):
    q.poly((50, 56), (30, 34), (43, 34), (43, 8), (57, 8), (57, 34), (70, 34)); q.line((14, 84), (32, 70), w=7); q.line((86, 84), (68, 70), w=7); q.line((30, 90), (42, 74), w=7); q.line((70, 90), (58, 74), w=7); q.line((8, 66), (24, 60), w=7); q.line((92, 66), (76, 60), w=7)
def flame(q):
    q.poly((52, 5), (72, 34), (80, 58), (72, 80), (50, 94), (28, 80), (20, 58), (28, 40), (36, 50), (42, 28)); q.poly((52, 52), (62, 68), (60, 80), (50, 87), (40, 80), (39, 68), v=0)
def heart(q):
    q.disc(32, 36, 19); q.disc(68, 36, 19); q.poly((14.5, 43), (85.5, 43), (50, 86)); q.box(32, 30, 68, 44)
def arc(q):
    q.arc(28, 78, 58, -88, 2, 9); q.arc(28, 78, 40, -80, -8, 6); q.line((28, 78), (52, 54), w=9)
def leaf(q):
    q.poly((84, 14), (86, 46), (72, 70), (46, 78), (28, 66), (26, 44), (42, 24)); q.line((14, 90), (66, 34), w=5, v=0); q.line((14, 90), (30, 72), w=6)
def wrench(q):
    q.line((30, 72), (62, 38), w=15); q.disc(68, 32, 20); q.disc(27, 75, 14); q.poly((66, 32), (80, 4), (98, 22), v=0); q.disc(68, 31, 7, 0); q.disc(27, 75, 5, 0)
def wall(q):
    for r, y in enumerate((18, 40, 62)):
        for x in ((10, 38, 66) if r % 2 == 0 else (10, 24, 52, 80)):
            w = 24 if r % 2 == 0 else (10 if x in (10, 80) else 24)
            q.box(x, y, x + w, y + 18, 1.5)
def sentry(q):
    q.box(26, 26, 62, 50, 4); q.box(60, 30, 94, 36, 1); q.box(60, 40, 94, 46, 1); q.box(12, 28, 24, 48, 2); q.box(40, 50, 50, 62)
    for x in (18, 45, 72): q.line((45, 60), (x, 90), w=6)
def recycle(q):
    for t in range(3):
        a = 120 * t - 80
        q.arc(50, 52, 30, a, a + 72, 9)
        e = math.radians(a + 86); c, s = math.cos(e), math.sin(e); x, y = 50 + 30 * c, 52 + 30 * s
        f = math.radians(a + 74); bx, by = 50 + 30 * math.cos(f), 52 + 30 * math.sin(f)
        ox, oy = math.cos(f) * 13, math.sin(f) * 13
        q.poly((bx + ox, by + oy), (bx - ox, by - oy), (x + (x - bx) * .8, y + (y - by) * .8))
def backpack(q):
    q.box(22, 28, 78, 90, 12); q.arc(50, 26, 14, 180, 360, 7); q.box(32, 56, 68, 80, 4, 0); q.box(36, 60, 64, 76, 2); q.line((26, 45), (74, 45), w=4, v=0)
def spikes(q):
    q.box(8, 76, 92, 88, 2)
    for x in (20, 40, 60, 80): q.poly((x - 9, 74), (x + 9, 74), (x, 18 if x in (40, 60) else 32))
def clock(q):
    q.disc(50, 50, 40); q.disc(50, 50, 31, 0); q.line((50, 50), (50, 28), w=7); q.line((50, 50), (66, 58), w=7)
def hand(q):
    for x, y in ((28, 26), (41, 16), (54, 18), (67, 28)): q.box(x, y, x + 10.5, 62, 5)
    q.box(28, 50, 77.5, 88, 14); q.line((22, 54), (36, 74), w=11)
def hood(q):
    q.poly((50, 6), (74, 22), (84, 54), (92, 92), (8, 92), (16, 54), (26, 22)); q.oval(29, 28, 71, 80, 0); q.disc(41, 52, 4.5); q.disc(59, 52, 4.5)
def speaker(q):
    q.poly((10, 38), (26, 38), (48, 18), (48, 82), (26, 62), (10, 62)); q.arc(48, 50, 18, -48, 48, 7); q.arc(48, 50, 34, -48, 48, 7)
def dagger(q):
    q.poly((84, 10), (80, 34), (44, 68), (32, 56), (66, 20)); q.line((24, 52), (48, 76), w=8); q.line((34, 66), (15, 85), w=11)
def clover(q):
    for x, y in ((36, 30), (64, 30), (36, 56), (64, 56)): q.disc(x, y, 17)
    q.line((50, 46), (58, 78), (70, 92), w=6)
def moon(q):
    q.disc(46, 52, 38); q.disc(62, 42, 33, 0); star(q, 74, 32, 4.5, 12, 4)


def crosshead(q):
    skull(q); q.arc(50, 45, 42, 0, 360, 5)
    for a, b in (((50, 0), (50, 14)), ((0, 45), (14, 45)), ((86, 45), (100, 45))): q.line(a, b, w=5)
def horn(q):
    q.poly((10, 42), (30, 40), (70, 16), (76, 78), (30, 60), (10, 58)); q.box(26, 58, 38, 86, 3); q.arc(72, 47, 18, -50, 50, 6)
def rush(q):
    q.disc(66, 18, 10); q.line((60, 34), (44, 58), w=14); q.line((44, 58), (62, 74), (56, 94), w=9); q.line((44, 58), (28, 74), (10, 72), w=9); q.line((58, 36), (78, 52), (92, 42), w=8); q.line((8, 30), (38, 30), w=5); q.line((4, 46), (28, 46), w=5)
def mine(q):
    q.poly((10, 70), (90, 70), (76, 46), (24, 46)); q.box(6, 72, 94, 82, 3); q.box(40, 32, 60, 46, 3); star(q, 50, 18, 5, 13, 5)
def knives(q):
    for a in (-32, 0, 32):
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
        f = lambda x, y: (50 + x * c - y * s, 96 + x * s + y * c)
        q.poly(f(-6, -38), f(6, -38), f(6, -72), f(0, -88), f(-6, -72)); q.line(f(0, -30), f(0, -16), w=8); q.line(f(-9, -36), f(9, -36), w=5)
def plus(q): q.box(38, 12, 62, 88, 4); q.box(12, 38, 88, 62, 4)
def crate(q):
    q.box(12, 26, 88, 86, 4); q.line((14, 46), (86, 46), w=4, v=0); q.box(42, 38, 58, 56, 2, 0); q.box(46, 41, 54, 52, 1); q.line((30, 26), (30, 16), (70, 16), (70, 26), w=6)
def drop(q): q.poly((50, 6), (76, 48), (24, 48)); q.disc(50, 60, 29); q.arc(50, 60, 18, 20, 80, 5, 0)
def star5(q): star(q, 50, 53, 19, 46, 5, turn=-math.pi / 2 + math.pi / 5)
def book(q):
    q.poly((8, 20), (46, 28), (46, 86), (8, 76)); q.poly((92, 20), (54, 28), (54, 86), (92, 76))
    for y in (40, 54): q.line((16, y - 4), (38, y + 1), w=3, v=0); q.line((84, y - 4), (62, y + 1), w=3, v=0)
def dice(q):
    q.box(14, 14, 86, 86, 12)
    for x, y in ((32, 32), (68, 32), (50, 50), (32, 68), (68, 68)): q.disc(x, y, 7, 0)


def rage(q):
    q.disc(50, 54, 38); q.poly((22, 36), (46, 48), (44, 56), (24, 48), v=0); q.poly((78, 36), (54, 48), (56, 56), (76, 48), v=0)
    q.box(30, 66, 70, 82, 4, 0)
    for x in (40, 50, 60): q.line((x, 66), (x, 82), w=3)
    for x, y in ((14, 14), (50, 2), (86, 14)): q.line((x, y), (x + (50 - x) * .2, y + 11), w=6)
def controller(q):
    q.box(16, 32, 84, 60, 14); q.poly((16, 46), (36, 58), (20, 84), (6, 80)); q.poly((84, 46), (64, 58), (80, 84), (94, 80)); q.disc(13, 78, 8); q.disc(87, 78, 8)
    q.box(26, 43, 42, 48, 1, 0); q.box(31.5, 37.5, 36.5, 53.5, 1, 0); q.disc(64, 50, 4, 0); q.disc(73, 42, 4, 0); q.arc(50, 34, 16, 200, 340, 5)
def bunny(q):
    q.oval(28, 2, 46, 52); q.oval(54, 2, 72, 52); q.oval(33, 10, 41, 44, 0); q.oval(59, 10, 67, 44, 0); q.disc(50, 66, 29); q.disc(39, 60, 4.5, 0); q.disc(61, 60, 4.5, 0); q.poly((45, 71), (55, 71), (50, 77), v=0); q.line((50, 77), (50, 84), w=3, v=0)
def gas(q):
    q.box(16, 28, 76, 92, 8); q.line((28, 28), (28, 14), (60, 14), (60, 28), w=8); q.line((72, 32), (92, 12), w=10); q.line((28, 42), (64, 80), w=6, v=0); q.line((64, 42), (28, 80), w=6, v=0)
def eye(q):
    q.poly((2, 50), (26, 26), (50, 18), (74, 26), (98, 50), (74, 74), (50, 82), (26, 74)); q.disc(50, 50, 23, 0); q.disc(50, 50, 9)
def mute(q):
    q.disc(50, 48, 38); q.disc(37, 38, 5, 0); q.disc(63, 38, 5, 0); q.line((30, 62), (70, 62), w=5, v=0)
    for x in (36, 45.5, 55, 64): q.line((x, 55), (x, 69), w=3.5, v=0)
def curl(q):
    q.disc(50, 30, 24)
    for i, x in enumerate((20, 32, 68, 80)):
        for k in range(5 - (i in (1, 2))): q.disc(x + (3 if k % 2 else -3), 30 + k * 13, 8.5)
    q.oval(33, 24, 67, 74); q.oval(37, 32, 63, 72, 0); q.line((38, 46), (62, 46), w=9)
def ring(q):
    q.arc(50, 62, 26, 0, 360, 9); q.poly((50, 40), (30, 20), (38, 8), (62, 8), (70, 20)); q.line((30, 20), (70, 20), w=3, v=0); q.line((50, 38), (42, 20), (50, 9), w=2.5, v=0)
def suit(q):
    q.poly((30, 8), (70, 8), (94, 24), (86, 94), (14, 94), (6, 24)); q.poly((40, 8), (60, 8), (50, 58), v=0); q.poly((46, 12), (54, 12), (56, 38), (50, 50), (44, 38)); q.line((38, 8), (30, 30), (50, 62), (50, 92), w=3, v=0); q.line((62, 8), (70, 30), (50, 62), w=3, v=0); q.disc(57, 72, 3, 0); q.disc(57, 82, 3, 0)
def terminal(q):
    q.box(6, 14, 94, 86, 10); q.box(14, 28, 86, 78, 4, 0); q.disc(16, 21, 2.6, 0); q.disc(25, 21, 2.6, 0)
    q.line((24, 40), (40, 53), (24, 66), w=8); q.line((48, 67), (70, 67), w=8)
def headset(q):
    q.arc(50, 48, 36, 180, 360, 9); q.box(8, 46, 26, 76, 7); q.box(74, 46, 92, 76, 7); q.line((84, 74), (78, 88), (60, 91), w=6); q.disc(55, 91, 6.5)
def drone(q):
    q.box(34, 44, 66, 64, 7); q.line((36, 50), (18, 36), w=7); q.line((64, 50), (82, 36), w=7)
    for x in (18, 82): q.line((x, 40), (x, 26), w=6); q.oval(x - 18, 20, x + 18, 28)
    q.disc(50, 68, 8); q.line((40, 62), (32, 80), w=5); q.line((60, 62), (68, 80), w=5); q.line((22, 81), (42, 81), w=5); q.line((58, 81), (78, 81), w=5)
def firewall(q):
    for r in range(3):
        for c in range(-1, 3):
            x = 8 + c * 30 + (15 if r % 2 else 0); a, b = max(x, 8), min(x + 26, 92)
            if b - a > 6: q.box(a, 50 + r * 15, b, 61 + r * 15, 2)
    q.poly((50, 2), (66, 20), (64, 30), (72, 24), (76, 38), (70, 46), (30, 46), (24, 36), (30, 20), (38, 28)); q.poly((50, 24), (58, 36), (54, 46), (45, 46), (42, 36), v=0)
def undo(q):
    q.arc(54, 56, 30, -120, 150, 11); q.poly((8, 34), (46, 12), (44, 52))
def coffee(q):
    q.box(16, 40, 70, 88, 9); q.arc(72, 60, 15, -90, 90, 7); q.box(12, 90, 76, 96, 3)
    for x in (30, 43, 56): q.line((x, 32), (x + 4, 24), (x - 2, 16), (x + 3, 6), w=5)
def bug(q):
    q.oval(28, 30, 72, 92); q.disc(50, 24, 14); q.line((50, 36), (50, 88), w=3.5, v=0); q.line((42, 14), (34, 4), w=4); q.line((58, 14), (66, 4), w=4)
    for y, d in ((44, -12), (60, 0), (76, 12)): q.line((32, y), (10, y + d), w=6); q.line((68, y), (90, y + d), w=6)
def servers(q):
    for y in (12, 39, 66): q.box(12, y, 88, y + 22, 5); q.disc(24, y + 11, 4, 0); q.disc(36, y + 11, 4, 0); q.box(52, y + 8, 80, y + 14, 2, 0)


def plate(q):
    q.box(6, 74, 94, 84, 4); q.poly(*[(50 + 38 * math.cos(math.radians(a)), 70 + 42 * math.sin(math.radians(a))) for a in range(180, 361, 6)]); q.disc(50, 24, 6)
    for x in (34, 66): q.line((x, 18), (x - 4, 10), (x + 2, 2), w=4)


def main():
    os.makedirs(OUT, exist_ok=True)
    tiles = []
    for f in (bullet, target, reload, bolt, grenade, skull, boot, shield, fist, slam, flame, heart, arc, leaf, wrench, wall, sentry, recycle, backpack, spikes, clock, hand, hood, speaker, dagger, clover, moon, crosshead, horn, rush, mine, knives, plus, crate, drop, star5, book, dice, rage, controller, bunny, gas, eye, mute, curl, ring, suit, plate, terminal, headset, drone, firewall, undo, coffee, bug, servers):
        q = Pen(); f(q)
        a = q.im.resize((N, N), Image.LANCZOS)
        im = Image.new("RGBA", (N, N), (255, 255, 255, 0)); im.putalpha(a)
        im.save(os.path.join(OUT, f.__name__ + ".png")); tiles.append(a)
    if os.environ.get("SHEET"):
        s = Image.new("L", (10 * 104, 6 * 104), 30)
        for i, t in enumerate(tiles): s.paste(255, (i % 10 * 104 + 4, i // 10 * 104 + 4), t)
        s.save(os.environ["SHEET"])


main()
