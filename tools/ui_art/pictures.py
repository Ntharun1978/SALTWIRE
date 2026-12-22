"""The grey drawings behind the engraved stamps. Tones run from 0 (ink) to 255 (paper)."""
import math
import numpy as np


def g(v): return f"rgb({v},{v},{v})"
def poly(pts, v): return f'<polygon points="{" ".join(f"{x:.1f},{y:.1f}" for x, y in pts)}" fill="{g(v)}"/>'
def rect(x, y, w, h, v, r=0): return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}" fill="{g(v)}"/>'
def disc(x, y, r, v): return f'<circle cx="{x}" cy="{y}" r="{r}" fill="{g(v)}"/>'
def path(d, v): return f'<path d="{d}" fill="{g(v)}"/>'
def line(d, v, w): return f'<path d="{d}" fill="none" stroke="{g(v)}" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round"/>'
def fade(id_, a, b): return f'<linearGradient id="{id_}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{g(a)}"/><stop offset="1" stop-color="{g(b)}"/></linearGradient>'
def svg(w, h, body, defs=""): return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {w} {h}"><defs>{defs}{fade("sky", 150, 245)}{fade("sea", 200, 70)}</defs>{body}</svg>'


SKY = '<rect width="320" height="400" fill="url(#sky)"/>'


def sea(y, seed=1):
    out = f'<rect x="0" y="{y}" width="320" height="{400 - y}" fill="url(#sea)"/>'
    r = np.random.default_rng(seed)
    for i in range(34):
        t = (i / 34) ** 1.3
        yy, x, l = y + 6 + t * (394 - y), r.uniform(-20, 300), 14 + 46 * t
        out += line(f"M{x:.0f} {yy:.0f}q{l / 4:.0f} {-3 - 4 * t:.0f} {l / 2:.0f} 0t{l / 2:.0f} 0", 245 if i % 3 else 40, 1.4 + 2.4 * t)
    return out


def cloud(x, y, s, v=250):
    return "".join(disc(x + dx * s, y + dy * s, r * s, v) for dx, dy, r in [(-34, 4, 15), (-14, -6, 21), (12, -9, 24), (34, 2, 16)]) + rect(x - 48 * s, y + 4 * s, 97 * s, 15 * s, v, 7 * s)


def sail(x, y, s, hull=50):
    return (path(f"M{x} {y - 92 * s}Q{x + 50 * s} {y - 60 * s} {x + 54 * s} {y - 16 * s}L{x} {y - 14 * s}Z", 246)
        + path(f"M{x - 5 * s} {y - 76 * s}Q{x - 36 * s} {y - 50 * s} {x - 40 * s} {y - 16 * s}L{x - 5 * s} {y - 14 * s}Z", 205)
        + line(f"M{x - 2 * s} {y - 98 * s}V{y}", 30, 3.4 * s)
        + path(f"M{x - 60 * s} {y - 8 * s}H{x + 66 * s}Q{x + 54 * s} {y + 20 * s} {x + 34 * s} {y + 21 * s}H{x - 34 * s}Q{x - 52 * s} {y + 18 * s} {x - 60 * s} {y - 8 * s}Z", hull)
        + line(f"M{x - 54 * s} {y + 1 * s}H{x + 60 * s}", 190, 2 * s))


def quay():
    b = SKY + cloud(76, 74, 1.0) + cloud(262, 118, 0.8)
    b += disc(160, 150, 92, 60) + disc(160, 150, 82, 215) + disc(160, 150, 66, 90) + disc(160, 150, 58, 235)
    for i in range(12):
        a = i * math.tau / 12
        b += line(f"M{160 + 16 * math.cos(a):.1f} {150 + 16 * math.sin(a):.1f}L{160 + 88 * math.cos(a):.1f} {150 + 88 * math.sin(a):.1f}", 50, 6 if i % 3 == 0 else 3)
        b += disc(160 + 97 * math.cos(a), 150 + 97 * math.sin(a), 6, 70)
    b += disc(160, 150, 20, 55) + disc(160, 150, 11, 225)
    b += poly([(136, 300), (150, 160), (170, 160), (184, 300)], 70) + line("M143 250H177M147 215H173", 200, 3)
    for x, w, h, v in [(-6, 62, 92, 190), (52, 48, 118, 150), (96, 40, 80, 205), (188, 44, 98, 165), (230, 46, 128, 200), (274, 56, 86, 140)]:
        t = 300 - h
        b += rect(x, t, w, h, v) + poly([(x - 5, t), (x + w / 2, t - 30), (x + w + 5, t)], 65)
        for k in range(2):
            for j in range(int(h // 34)):
                b += rect(x + 9 + k * (w - 28), t + 12 + j * 32, 11, 16, 45, 5)
    b += rect(0, 296, 320, 14, 95) + sea(310, 3)
    b += "".join(rect(x, 306, 8, 40, 45) for x in range(14, 320, 42))
    return svg(320, 400, b + sail(236, 368, 0.62))


def tree():
    r = np.random.default_rng(7)
    b = SKY + disc(238, 84, 38, 252)
    b += path("M0 322Q60 276 130 292Q200 262 320 316V340H0Z", 120)
    b += path("M118 318Q146 260 142 150H178Q174 262 206 318Q186 306 172 318L160 300L148 318Q136 306 118 318Z", 62)
    b += line("M152 300Q158 230 154 160M166 296Q166 230 169 164", 170, 2.4)
    b += path("M18 158C26 74 96 34 160 34C224 34 294 74 302 158C272 142 254 146 236 160C214 142 192 142 176 158C164 146 152 146 142 158C124 142 104 142 86 160C66 146 46 146 18 158Z", 130)
    b += path("M40 134C56 84 104 52 158 50C130 70 108 96 100 136C80 126 60 126 40 134Z", 205)
    b += path("M168 50C214 56 262 86 282 134C262 126 240 128 224 138C216 100 198 74 168 50Z", 88)
    for i in range(9):
        x = 40 + i * 30
        b += line(f"M{160 + (x - 160) * 0.12:.0f} 52Q{160 + (x - 160) * 0.8:.0f} 74 {x} 146", 60, 2.6)
    for i in range(15):
        x = 26 + i * 19.4
        b += line(f"M{x:.0f} 160V{178 + r.integers(6, 34)}", 70, 2.4) + rect(x - 5, 186 + r.integers(0, 26), 10, 13, 235, 1)
    for i in range(46):
        x, y = r.uniform(8, 312), r.uniform(196, 306)
        if abs(x - 160) > 30:
            b += line(f"M{x:.0f} {y:.0f}v-13", 250 if i % 2 else 60, 2.4)
    return svg(320, 400, b + sea(330, 9) + sail(70, 366, 0.5))


def skiff():
    b = SKY + disc(222, 112, 46, 252) + cloud(80, 90, 1.1) + cloud(262, 170, 0.8)
    b += path("M0 236Q50 200 96 236Z", 175) + path("M214 236Q262 186 320 236Z", 160)
    b += sea(236, 5) + sail(150, 322, 1.62) + line("M40 158q9 -9 16 0q8 -9 17 0M84 136q7 -7 12 0q6 -7 13 0", 50, 3)
    b += path("M0 352Q40 330 80 350T160 350T240 350T320 350V400H0Z", 90) + line("M0 352Q40 330 80 350T160 350T240 350T320 350", 250, 4)
    return svg(320, 400, b)


def kiln():
    b = SKY + path("M0 316L44 268L92 296L150 250H230L286 290L320 262V340H0Z", 145)
    b += path("M92 320C92 230 118 210 126 130C128 112 140 104 160 104C180 104 192 112 194 130C202 210 228 230 228 320Z", 105)
    b += path("M104 320C106 240 130 214 138 132C140 118 146 112 154 110C142 190 132 250 138 320Z", 215)
    b += "".join(line(f"M{100 + i * 1.5:.0f} {y}Q160 {y + 13} {220 - i * 1.5:.0f} {y}", 55, 2.4) for i, y in enumerate([292, 264, 236, 208, 180, 152]))
    b += path("M134 320V286C134 262 186 262 186 286V320Z", 25) + path("M144 320V292C144 274 176 274 176 292V320Z", 250)
    glass = "M160 104C160 60 214 74 208 44C202 18 160 30 172 58C186 88 268 70 262 118C258 150 216 144 226 118C236 96 292 112 288 160"
    b += line(glass, 60, 15) + line(glass, 246, 9) + cloud(62, 92, 0.9) + sea(328, 4)
    for x, y in [(36, 300), (262, 306), (286, 312)]:
        b += path(f"M{x - 14} {y + 18}L{x - 9} {y - 12}Q{x} {y - 26} {x + 9} {y - 12}L{x + 14} {y + 18}Z", 60)
    return svg(320, 400, b)


def fold():
    b = SKY + disc(70, 76, 34, 252) + cloud(228, 62, 0.8)
    for x, y, s, v in [(96, 128, 1.15, 236), (232, 112, 0.8, 215), (206, 208, 1.35, 244), (62, 236, 0.8, 190), (280, 262, 0.7, 205)]:
        b += poly([(x, y - 46 * s), (x + 40 * s, y), (x, y + 60 * s), (x - 40 * s, y)], v) + poly([(x, y - 46 * s), (x + 40 * s, y), (x, y + 60 * s)], v - 92)
        b += line(f"M{x} {y - 46 * s}V{y + 60 * s}M{x - 40 * s} {y}H{x + 40 * s}", 40, 2.6)
        b += line(f"M{x} {y + 60 * s}Q{x - 16 * s} {y + 84 * s} {x + 4 * s} {y + 100 * s}T{x - 8 * s} 340", 70, 1.8)
        for k in range(2):
            yy = y + (76 + 20 * k) * s
            b += poly([(x - 14 * s, yy - 6 * s), (x + 10 * s, yy + 5 * s), (x + 12 * s, yy - 7 * s), (x - 12 * s, yy + 7 * s)], 50)
    return svg(320, 400, b + path("M0 330Q70 296 150 322Q230 292 320 330V346H0Z", 95) + sea(340, 8))


def lantern():
    b = SKY + cloud(70, 58, 0.8) + cloud(250, 84, 0.9) + path("M60 204Q110 172 160 178Q214 168 262 204Z", 90)
    b += poly([(138, 184), (146, 74), (174, 74), (182, 184)], 240) + poly([(160, 74), (174, 74), (182, 184), (164, 184)], 120)
    b += poly([(144, 104), (176, 104), (178, 126), (142, 126)], 60) + poly([(141, 146), (179, 146), (181, 168), (139, 168)], 60)
    b += rect(140, 62, 40, 12, 40) + rect(147, 40, 26, 24, 235) + poly([(142, 42), (160, 20), (178, 42)], 45)
    b += rect(0, 202, 320, 198, 28) + poly([(152, 206), (168, 206), (268, 400), (52, 400)], 150) + poly([(155, 206), (165, 206), (214, 400), (106, 400)], 246)
    b += line("M0 204q20 -8 40 0t40 0t40 0t40 0t40 0t40 0t40 0t40 0", 250, 4)
    b += rect(138, 316, 44, 66, 40, 20) + rect(145, 324, 30, 58, 225, 14) + disc(168, 354, 3.4, 30)
    for x, y, s in [(74, 270, 1), (250, 292, 1.2), (226, 246, 0.7), (92, 344, 0.8)]:
        b += path(f"M{x - 18 * s} {y}Q{x} {y - 12 * s} {x + 14 * s} {y}Q{x} {y + 12 * s} {x - 18 * s} {y}ZM{x + 12 * s} {y}l{11 * s} {-8 * s}v{16 * s}Z", 200)
    return svg(320, 400, b)


def bellwake():
    b = SKY + cloud(160, 250, 2.2, 252) + line("M96 60H224M108 60V236M212 60V236", 50, 11)
    b += path("M160 78C124 80 126 118 122 152C120 178 106 186 102 200H218C214 186 200 178 198 152C194 118 196 80 160 78Z", 110)
    b += path("M150 84C132 92 134 124 130 156C128 178 118 188 114 198H140C138 160 140 112 150 84Z", 225) + line("M112 186H208M126 148H194", 40, 3)
    b += disc(160, 210, 13, 45) + rect(152, 62, 16, 18, 45) + sea(290, 6)
    return svg(320, 400, b + sail(74, 340, 0.72) + sail(238, 352, 0.86, 80) + sail(164, 318, 0.42))


def shuttle():
    b = '<g transform="rotate(-28 160 100)"><path d="M8 100C56 54 112 44 160 44C208 44 264 54 312 100C264 146 208 156 160 156C112 156 56 146 8 100Z" fill="url(#w)"/>'
    b += path("M84 78H236Q246 78 246 88V112Q246 122 236 122H84Q74 122 74 112V88Q74 78 84 78Z", 25)
    b += '<rect x="96" y="80" width="126" height="40" rx="12" fill="url(#t)"/>' + "".join(line(f"M{x} 82L{x - 8} 118", 60, 2) for x in range(110, 220, 9))
    b += line("M80 100H100M220 100H242", 230, 5) + poly([(8, 100), (44, 74), (44, 126)], 60) + poly([(312, 100), (276, 74), (276, 126)], 40) + "</g>"
    return svg(320, 200, b + line("M250 46C286 8 300 60 312 26", 40, 2.6), fade("w", 235, 70) + fade("t", 250, 120))


def needles():
    def one(a, id_):
        return (f'<g transform="rotate({a} 160 100)"><path d="M20 100L60 91H270C292 88 304 92 304 100C304 108 292 112 270 109H60Z" fill="url(#{id_})"/>'
            + path("M262 100C268 95 288 95 294 100C288 105 268 105 262 100Z", 20) + line("M92 91V109M100 91V109M108 91V109M116 91V109", 40, 3) + "</g>")
    b = one(-30, "n") + one(210, "m") + line("M268 34C300 20 306 60 280 70C250 84 240 110 262 126C284 140 306 120 298 104", 50, 3)
    return svg(320, 200, b, fade("n", 250, 60) + fade("m", 60, 235))


def spool():
    d = '<linearGradient id="c" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#3c3c3c"/><stop offset="0.3" stop-color="#fafafa"/><stop offset="1" stop-color="#303030"/></linearGradient>'
    b = '<rect x="104" y="30" width="112" height="140" fill="url(#c)"/>' + "".join(line(f"M104 {y}Q160 {y + 9} 216 {y - 3}", 40, 2.6) for y in range(40, 166, 9))
    for y in (18, 158):
        b += f'<rect x="78" y="{y}" width="164" height="24" rx="8" fill="url(#c)"/>' + line(f"M82 {y + 12}H238", 40, 2.4)
    return svg(320, 200, b + line("M216 120C262 124 250 176 292 160C312 150 304 126 288 134", 40, 3) + rect(150, 6, 20, 14, 60, 4), d)


PICTURES = {
    "stamp_H": (quay, 320, 400), "stamp_A": (tree, 320, 400), "stamp_SEA": (skiff, 320, 400),
    "stamp_B": (kiln, 320, 400), "stamp_C": (fold, 320, 400), "stamp_D": (lantern, 320, 400), "stamp_E": (bellwake, 320, 400),
    "arm_shuttle": (shuttle, 320, 200), "arm_needles": (needles, 320, 200), "arm_spool": (spool, 320, 200),
}
