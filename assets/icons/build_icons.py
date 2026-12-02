#!/usr/bin/env python3
"""Desert Storm — original icon set generator (PIL, vector-style).

Style guide (all icons share it):
  * Transparent background, line-icon style, rounded caps/joins.
  * Stroke width scales with size: 128px -> 9px, 256px -> 18px.
  * Palette: INK (warm off-white) for the main stroke, ACCENT (amber)
    for the highlight element, DANGER (red) only for close/health.
  * Corner radius: chunky rounded shapes; no sharp 90-degree corners
    except deliberate ones (e.g. crate planks).
  * All icons drawn programmatically from primitives — no external
    images, no copied art. 100% original.
"""
import math, os
from PIL import Image, ImageDraw

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "icons")
OUT = os.path.normpath(OUT)
INK = (242, 232, 213, 255)      # warm off-white
ACCENT = (255, 159, 28, 255)    # amber
TEAL = (46, 196, 182, 255)      # teal (secondary accent)
DANGER = (235, 64, 52, 255)     # red
DARK = (30, 42, 50, 255)        # dark slate (fills)

def canvas(size):
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    return img, ImageDraw.Draw(img)

def W(size):  # stroke width
    return max(4, size // 14)

def line(d, p1, p2, fill=INK, w=None, size=128):
    d.line([p1, p2], fill=fill, width=w or W(size), joint="curve")

def poly(d, pts, fill=INK, outline=None, w=None, size=128):
    d.polygon(pts, fill=fill, outline=outline)

def circle(d, cx, cy, r, fill=None, outline=INK, w=None, size=128):
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=fill,
              outline=outline, width=w or W(size))

def rrect(d, box, rad, fill=None, outline=None, w=None, size=128):
    # Only draw an outline when one is explicitly passed; a default
    # thick outline would swallow small filled rects (e.g. the "!"
    # bar in zone_warning, the "1" in winner).
    if outline is None:
        d.rounded_rectangle(box, radius=rad, fill=fill)
    else:
        d.rounded_rectangle(box, radius=rad, fill=fill, outline=outline,
                            width=w or W(size))

def arc(d, box, a0, a1, fill=INK, w=None, size=128):
    d.arc(box, a0, a1, fill=fill, width=w or W(size))

# ---------------------------------------------------------------- icons
def i_play(d, s):
    w = W(s); m = s * 0.16
    circle(d, s/2, s/2, s/2 - m, outline=INK, w=w)
    poly(d, [(s*0.40, s*0.32), (s*0.40, s*0.68), (s*0.72, s*0.50)], fill=ACCENT)

def i_settings(d, s):
    w = W(s); cx = cy = s/2; r = s*0.16
    circle(d, cx, cy, r, outline=INK, w=w)
    for k in range(8):
        a = math.radians(k * 45)
        x1 = cx + math.cos(a) * (r + w*0.6); y1 = cy + math.sin(a) * (r + w*0.6)
        x2 = cx + math.cos(a) * s*0.40; y2 = cy + math.sin(a) * s*0.40
        line(d, (x1, y1), (x2, y2), w=w)
    # accent dot in the middle
    circle(d, cx, cy, s*0.05, fill=ACCENT, outline=None)

def i_map(d, s):
    w = W(s); m = s*0.14
    pts = [(m, s*0.30), (s*0.38, s*0.18), (s*0.62, s*0.30), (s-m, s*0.18),
           (s-m, s*0.70), (s*0.62, s*0.82), (s*0.38, s*0.70), (m, s*0.82)]
    d.line(pts + [pts[0]], fill=INK, width=w, joint="curve")
    line(d, (s*0.38, s*0.18), (s*0.38, s*0.70), w=w)
    line(d, (s*0.62, s*0.30), (s*0.62, s*0.82), w=w)
    # route + pin
    d.line([(s*0.22, s*0.66), (s*0.45, s*0.50), (s*0.68, s*0.58)],
           fill=ACCENT, width=w, joint="curve")
    circle(d, s*0.68, s*0.58, s*0.05, fill=ACCENT, outline=None)

def i_character(d, s):
    w = W(s)
    circle(d, s/2, s*0.32, s*0.15, outline=INK, w=w)
    arc(d, [s*0.22, s*0.48, s*0.78, s*1.05], 180, 360, fill=INK, w=w)
    # accent chest stripe
    line(d, (s*0.38, s*0.62), (s*0.62, s*0.62), fill=ACCENT, w=w)

def i_team(d, s):
    w = W(s)
    circle(d, s*0.36, s*0.34, s*0.13, outline=INK, w=w)
    arc(d, [s*0.12, s*0.50, s*0.60, s*0.98], 180, 360, fill=INK, w=w)
    circle(d, s*0.70, s*0.38, s*0.11, outline=ACCENT, w=w)
    arc(d, [s*0.52, s*0.55, s*0.90, s*0.92], 180, 360, fill=ACCENT, w=w)

def _gun_body(d, s, barrel_len, stock=True):
    w = W(s)
    # barrel
    line(d, (s*0.18, s*0.50), (s*0.18 + barrel_len, s*0.50), w=w)
    # receiver
    rrect(d, [s*0.30, s*0.44, s*0.62, s*0.56], s*0.03, fill=INK)
    # grip
    line(d, (s*0.44, s*0.56), (s*0.40, s*0.72), w=w)
    # trigger guard
    arc(d, [s*0.46, s*0.56, s*0.58, s*0.68], 0, 180, fill=INK, w=max(3, w//2))
    if stock:
        poly(d, [(s*0.30, s*0.44), (s*0.14, s*0.40), (s*0.14, s*0.60), (s*0.30, s*0.56)], fill=INK)

def i_weapon_gun(d, s):
    _gun_body(d, s, s*0.55)
    circle(d, s*0.80, s*0.50, s*0.045, fill=ACCENT, outline=None)

def i_rifle(d, s):
    w = W(s)
    _gun_body(d, s, s*0.62)
    line(d, (s*0.50, s*0.44), (s*0.50, s*0.34), fill=ACCENT, w=w)  # sight post
    line(d, (s*0.46, s*0.34), (s*0.54, s*0.34), fill=ACCENT, w=w)
    line(d, (s*0.56, s*0.56), (s*0.60, s*0.70), fill=ACCENT, w=w)  # magazine

def i_pistol(d, s):
    w = W(s)
    rrect(d, [s*0.24, s*0.34, s*0.76, s*0.46], s*0.04, fill=INK)   # slide
    line(d, (s*0.42, s*0.46), (s*0.38, s*0.70), w=w)               # grip
    line(d, (s*0.30, s*0.34), (s*0.30, s*0.26), fill=ACCENT, w=w)  # front sight
    circle(d, s*0.82, s*0.40, s*0.04, fill=ACCENT, outline=None)   # muzzle

def i_shotgun(d, s):
    w = W(s)
    line(d, (s*0.12, s*0.46), (s*0.86, s*0.46), w=w)               # long barrel
    line(d, (s*0.12, s*0.58), (s*0.86, s*0.58), w=w)               # pump tube
    rrect(d, [s*0.34, s*0.42, s*0.60, s*0.62], s*0.03, fill=INK)   # receiver
    line(d, (s*0.44, s*0.62), (s*0.40, s*0.76), fill=ACCENT, w=w)  # grip
    poly(d, [(s*0.34, s*0.42), (s*0.20, s*0.40), (s*0.20, s*0.62), (s*0.34, s*0.62)], fill=INK)

def i_smg(d, s):
    w = W(s)
    _gun_body(d, s, s*0.48, stock=False)
    line(d, (s*0.56, s*0.56), (s*0.60, s*0.74), fill=ACCENT, w=w)  # long mag
    line(d, (s*0.52, s*0.44), (s*0.52, s*0.36), fill=ACCENT, w=w)  # sight
    rrect(d, [s*0.16, s*0.42, s*0.26, s*0.58], s*0.02, fill=INK)   # suppressor-ish muzzle

def i_rocket(d, s):
    w = W(s)
    line(d, (s*0.14, s*0.50), (s*0.84, s*0.50), w=w)               # tube
    circle(d, s*0.84, s*0.50, s*0.07, outline=INK, w=w)            # muzzle ring
    poly(d, [(s*0.14, s*0.44), (s*0.06, s*0.50), (s*0.14, s*0.56)], fill=ACCENT)  # warhead
    line(d, (s*0.44, s*0.56), (s*0.40, s*0.72), fill=ACCENT, w=w)  # grip
    arc(d, [s*0.56, s*0.40, s*0.72, s*0.60], 270, 90, fill=INK, w=max(3, w//2))

def i_health(d, s):
    w = W(s)
    rrect(d, [s*0.14, s*0.14, s*0.86, s*0.86], s*0.14, outline=INK, w=w)
    poly(d, [(s*0.44, s*0.32), (s*0.56, s*0.32), (s*0.56, s*0.44), (s*0.68, s*0.44),
             (s*0.68, s*0.56), (s*0.56, s*0.56), (s*0.56, s*0.68), (s*0.44, s*0.68),
             (s*0.44, s*0.56), (s*0.32, s*0.56), (s*0.32, s*0.44), (s*0.44, s*0.44)],
          fill=DANGER)

def i_shield(d, s):
    w = W(s)
    pts = [(s*0.50, s*0.10), (s*0.80, s*0.22), (s*0.80, s*0.52),
           (s*0.50, s*0.88), (s*0.20, s*0.52), (s*0.20, s*0.22)]
    d.line(pts + [pts[0]], fill=INK, width=w, joint="curve")
    poly(d, [(s*0.50, s*0.34), (s*0.58, s*0.46), (s*0.42, s*0.62)], fill=ACCENT)

def i_grenade(d, s):
    w = W(s)
    circle(d, s*0.46, s*0.60, s*0.24, outline=INK, w=w)
    line(d, (s*0.30, s*0.60), (s*0.62, s*0.60), fill=ACCENT, w=max(3, w//2))
    line(d, (s*0.46, s*0.36), (s*0.46, s*0.28), w=w)
    circle(d, s*0.46, s*0.24, s*0.06, outline=INK, w=max(3, w//2))
    arc(d, [s*0.52, s*0.14, s*0.78, s*0.34], 270, 60, fill=ACCENT, w=max(3, w//2))

def i_ammo(d, s):
    w = W(s)
    for i, x in enumerate((0.30, 0.50, 0.70)):
        poly(d, [(s*(x-0.07), s*0.78), (s*(x-0.07), s*0.48), (s*x, s*0.30),
                 (s*(x+0.07), s*0.48), (s*(x+0.07), s*0.78)], fill=INK if i != 1 else ACCENT)

def i_zone(d, s):
    w = W(s)
    circle(d, s/2, s/2, s*0.36, outline=INK, w=w)
    arc(d, [s*0.10, s*0.10, s*0.90, s*0.90], 200, 340, fill=ACCENT, w=w)
    circle(d, s/2, s/2, s*0.07, fill=ACCENT, outline=None)
    # dashed outer ring
    for k in range(12):
        a = math.radians(k * 30 + 15)
        x1 = s/2 + math.cos(a) * s*0.44; y1 = s/2 + math.sin(a) * s*0.44
        x2 = s/2 + math.cos(a) * s*0.47; y2 = s/2 + math.sin(a) * s*0.47
        line(d, (x1, y1), (x2, y2), w=max(3, w//2))

def i_minimap(d, s):
    w = W(s)
    rrect(d, [s*0.12, s*0.12, s*0.88, s*0.88], s*0.10, outline=INK, w=w)
    d.line([(s*0.12, s*0.60), (s*0.40, s*0.45), (s*0.62, s*0.55), (s*0.88, s*0.38)],
           fill=TEAL, width=max(3, w//2), joint="curve")
    circle(d, s*0.50, s*0.50, s*0.13, outline=ACCENT, w=max(3, w//2))
    poly(d, [(s*0.50, s*0.42), (s*0.56, s*0.56), (s*0.44, s*0.56)], fill=ACCENT)

def i_mic(d, s):
    w = W(s)
    rrect(d, [s*0.38, s*0.14, s*0.62, s*0.52], s*0.10, outline=INK, w=w)
    line(d, (s*0.50, s*0.52), (s*0.50, s*0.68), w=w)
    arc(d, [s*0.30, s*0.44, s*0.70, s*0.78], 0, 180, fill=INK, w=w)
    line(d, (s*0.38, s*0.82), (s*0.62, s*0.82), fill=ACCENT, w=w)

def i_chat(d, s):
    w = W(s)
    rrect(d, [s*0.14, s*0.18, s*0.86, s*0.62], s*0.12, outline=INK, w=w)
    poly(d, [(s*0.30, s*0.62), (s*0.30, s*0.80), (s*0.46, s*0.62)], fill=INK)
    for i, y in enumerate((0.32, 0.42)):
        line(d, (s*0.28, s*y), (s*0.72, s*y), fill=ACCENT if i == 0 else INK, w=max(3, w//2))

def i_close(d, s):
    w = W(s); m = s*0.24
    line(d, (m, m), (s-m, s-m), fill=DANGER, w=w)
    line(d, (s-m, m), (m, s-m), fill=DANGER, w=w)

def i_back(d, s):
    w = W(s)
    line(d, (s*0.72, s*0.20), (s*0.34, s*0.50), w=w)
    line(d, (s*0.34, s*0.50), (s*0.72, s*0.80), w=w)
    line(d, (s*0.34, s*0.50), (s*0.80, s*0.50), fill=ACCENT, w=w)

def i_pause(d, s):
    w = W(s)
    rrect(d, [s*0.30, s*0.22, s*0.44, s*0.78], s*0.04, fill=INK)
    rrect(d, [s*0.56, s*0.22, s*0.70, s*0.78], s*0.04, fill=ACCENT)

def i_home(d, s):
    w = W(s)
    poly(d, [(s*0.50, s*0.14), (s*0.86, s*0.44), (s*0.80, s*0.44), (s*0.80, s*0.82),
             (s*0.20, s*0.82), (s*0.20, s*0.44), (s*0.14, s*0.44)], fill=INK)
    rrect(d, [s*0.42, s*0.56, s*0.58, s*0.82], s*0.02, fill=ACCENT)

def i_plus(d, s):
    w = W(s)
    line(d, (s*0.50, s*0.20), (s*0.50, s*0.80), fill=ACCENT, w=w)
    line(d, (s*0.20, s*0.50), (s*0.80, s*0.50), fill=ACCENT, w=w)

def i_search(d, s):
    w = W(s)
    circle(d, s*0.44, s*0.44, s*0.24, outline=INK, w=w)
    line(d, (s*0.62, s*0.62), (s*0.82, s*0.82), fill=ACCENT, w=w)

def i_host(d, s):
    w = W(s)
    # broadcast tower
    line(d, (s*0.50, s*0.82), (s*0.50, s*0.44), w=w)
    circle(d, s*0.50, s*0.40, s*0.07, fill=ACCENT, outline=None)
    arc(d, [s*0.28, s*0.18, s*0.72, s*0.62], 200, 340, fill=INK, w=w)
    arc(d, [s*0.16, s*0.06, s*0.84, s*0.74], 200, 340, fill=INK, w=max(3, w//2))
    line(d, (s*0.34, s*0.82), (s*0.66, s*0.82), fill=ACCENT, w=w)

def i_join(d, s):
    w = W(s)
    circle(d, s*0.38, s*0.50, s*0.22, outline=INK, w=w)
    line(d, (s*0.62, s*0.50), (s*0.84, s*0.50), fill=ACCENT, w=w)
    line(d, (s*0.74, s*0.40), (s*0.84, s*0.50), fill=ACCENT, w=w)
    line(d, (s*0.74, s*0.60), (s*0.84, s*0.50), fill=ACCENT, w=w)

def i_solo(d, s):
    w = W(s)
    circle(d, s/2, s*0.30, s*0.14, outline=INK, w=w)
    arc(d, [s*0.24, s*0.46, s*0.76, s*1.02], 180, 360, fill=INK, w=w)
    circle(d, s*0.50, s*0.68, s*0.05, fill=ACCENT, outline=None)

def i_bot(d, s):
    w = W(s)
    rrect(d, [s*0.22, s*0.24, s*0.78, s*0.72], s*0.10, outline=INK, w=w)
    circle(d, s*0.38, s*0.46, s*0.05, fill=ACCENT, outline=None)
    circle(d, s*0.62, s*0.46, s*0.05, fill=ACCENT, outline=None)
    line(d, (s*0.40, s*0.60), (s*0.60, s*0.60), w=max(3, w//2))
    line(d, (s*0.50, s*0.24), (s*0.50, s*0.14), w=max(3, w//2))
    circle(d, s*0.50, s*0.12, s*0.035, fill=ACCENT, outline=None)
    line(d, (s*0.22, s*0.44), (s*0.12, s*0.44), w=max(3, w//2))
    line(d, (s*0.78, s*0.44), (s*0.88, s*0.44), w=max(3, w//2))

def i_car(d, s):
    w = W(s)
    # body
    rrect(d, [s*0.14, s*0.52, s*0.86, s*0.72], s*0.06, outline=INK, w=w)
    # cabin
    poly(d, [(s*0.30, s*0.52), (s*0.38, s*0.34), (s*0.62, s*0.34), (s*0.70, s*0.52)], fill=INK)
    # wheels
    circle(d, s*0.30, s*0.74, s*0.09, fill=DARK, outline=INK, w=max(3, w//2))
    circle(d, s*0.70, s*0.74, s*0.09, fill=DARK, outline=INK, w=max(3, w//2))
    # headlight
    circle(d, s*0.82, s*0.60, s*0.035, fill=ACCENT, outline=None)

def i_parachute(d, s):
    w = W(s)
    arc(d, [s*0.12, s*0.10, s*0.88, s*0.62], 180, 360, fill=INK, w=w)
    d.line([(s*0.12, s*0.36), (s*0.50, s*0.36)], fill=INK, width=w)
    d.line([(s*0.50, s*0.36), (s*0.88, s*0.36)], fill=INK, width=w)
    line(d, (s*0.12, s*0.36), (s*0.42, s*0.66), w=max(3, w//2))
    line(d, (s*0.50, s*0.36), (s*0.50, s*0.66), w=max(3, w//2))
    line(d, (s*0.88, s*0.36), (s*0.58, s*0.66), w=max(3, w//2))
    rrect(d, [s*0.40, s*0.66, s*0.60, s*0.86], s*0.04, fill=ACCENT)

def i_loot(d, s):
    w = W(s)
    rrect(d, [s*0.16, s*0.26, s*0.84, s*0.78], s*0.06, outline=INK, w=w)
    line(d, (s*0.16, s*0.44), (s*0.84, s*0.44), w=max(3, w//2))
    line(d, (s*0.50, s*0.26), (s*0.50, s*0.78), w=max(3, w//2))
    rrect(d, [s*0.42, s*0.38, s*0.58, s*0.54], s*0.02, fill=ACCENT)

def i_volume(d, s):
    w = W(s)
    poly(d, [(s*0.16, s*0.42), (s*0.38, s*0.42), (s*0.58, s*0.24),
             (s*0.58, s*0.76), (s*0.38, s*0.58), (s*0.16, s*0.58)], fill=INK)
    arc(d, [s*0.60, s*0.34, s*0.76, s*0.66], 300, 60, fill=ACCENT, w=w)
    arc(d, [s*0.70, s*0.24, s*0.90, s*0.76], 300, 60, fill=ACCENT, w=max(3, w//2))

def i_star(d, s):
    pts = []
    cx = cy = s/2; R = s*0.38; r = s*0.16
    for k in range(10):
        a = math.radians(-90 + k * 36)
        rad = R if k % 2 == 0 else r
        pts.append((cx + math.cos(a)*rad, cy + math.sin(a)*rad))
    poly(d, pts, fill=ACCENT)

def i_crosshair(d, s):
    w = W(s)
    circle(d, s/2, s/2, s*0.26, outline=INK, w=w)
    for (x1, y1, x2, y2) in [(s/2, s*0.08, s/2, s*0.24), (s/2, s*0.76, s/2, s*0.92),
                             (s*0.08, s/2, s*0.24, s/2), (s*0.76, s/2, s*0.92, s/2)]:
        line(d, (x1, y1), (x2, y2), fill=ACCENT, w=w)
    circle(d, s/2, s/2, s*0.04, fill=ACCENT, outline=None)

def i_trophy(d, s):
    w = W(s)
    rrect(d, [s*0.36, s*0.16, s*0.64, s*0.56], s*0.06, outline=INK, w=w)
    arc(d, [s*0.16, s*0.20, s*0.38, s*0.48], 90, 270, fill=INK, w=max(3, w//2))
    arc(d, [s*0.62, s*0.20, s*0.84, s*0.48], 270, 90, fill=INK, w=max(3, w//2))
    line(d, (s*0.50, s*0.56), (s*0.50, s*0.70), w=w)
    line(d, (s*0.34, s*0.78), (s*0.66, s*0.78), fill=ACCENT, w=w)

# ------------------------------------------------- checklist round 2 (§5)
def i_profile(d, s):
    w = W(s)
    circle(d, s/2, s/2, s*0.40, outline=INK, w=w)
    circle(d, s/2, s*0.40, s*0.13, outline=INK, w=max(3, w//2))
    arc(d, [s*0.30, s*0.54, s*0.70, s*0.90], 180, 360, fill=ACCENT, w=max(3, w//2))

def i_friends(d, s):
    w = W(s)
    circle(d, s*0.38, s*0.36, s*0.13, outline=INK, w=w)
    arc(d, [s*0.14, s*0.52, s*0.62, s*0.96], 180, 360, fill=INK, w=w)
    line(d, (s*0.74, s*0.30), (s*0.74, s*0.52), fill=ACCENT, w=w)
    line(d, (s*0.63, s*0.41), (s*0.85, s*0.41), fill=ACCENT, w=w)

def i_mail(d, s):
    w = W(s)
    rrect(d, [s*0.14, s*0.26, s*0.86, s*0.74], s*0.08, outline=INK, w=w)
    line(d, (s*0.16, s*0.30), (s*0.50, s*0.56), w=max(3, w//2))
    line(d, (s*0.84, s*0.30), (s*0.50, s*0.56), w=max(3, w//2))
    line(d, (s*0.16, s*0.30), (s*0.50, s*0.56), fill=ACCENT, w=max(3, w//2))

def i_coins(d, s):
    w = W(s)
    # stacked coins: three ellipses
    for i, y in enumerate((0.62, 0.46, 0.30)):
        fill = ACCENT if i == 2 else None
        d.ellipse([s*0.28, s*y, s*0.72, s*(y+0.16)], fill=fill, outline=INK, width=w)
    line(d, (s*0.50, s*0.34), (s*0.50, s*0.42), fill=DARK, w=max(3, w//2))

def i_missions(d, s):
    w = W(s)
    rrect(d, [s*0.20, s*0.14, s*0.80, s*0.86], s*0.08, outline=INK, w=w)
    line(d, (s*0.34, s*0.14), (s*0.66, s*0.14), w=w)  # clipboard clip
    for y in (0.34, 0.52, 0.70):
        # checkbox + tick
        rrect(d, [s*0.28, s*(y-0.05), s*0.40, s*(y+0.05)], s*0.02, outline=ACCENT, w=max(3, w//2))
        line(d, (s*0.48, s*y), (s*0.70, s*y), w=max(3, w//2))

def i_backpack(d, s):
    w = W(s)
    rrect(d, [s*0.26, s*0.28, s*0.74, s*0.84], s*0.12, outline=INK, w=w)
    arc(d, [s*0.40, s*0.14, s*0.60, s*0.34], 180, 360, fill=INK, w=w)
    rrect(d, [s*0.34, s*0.50, s*0.66, s*0.70], s*0.04, fill=ACCENT)
    line(d, (s*0.26, s*0.50), (s*0.26, s*0.62), w=max(3, w//2))
    line(d, (s*0.74, s*0.50), (s*0.74, s*0.62), w=max(3, w//2))

def i_help(d, s):
    w = W(s)
    circle(d, s/2, s/2, s*0.38, outline=INK, w=w)
    # question mark: arc + dot
    arc(d, [s*0.36, s*0.26, s*0.64, s*0.54], 200, 90, fill=ACCENT, w=w)
    line(d, (s*0.50, s*0.54), (s*0.50, s*0.62), fill=ACCENT, w=w)
    circle(d, s*0.50, s*0.70, s*0.035, fill=ACCENT, outline=None)

def i_bootcamp(d, s):
    w = W(s)
    circle(d, s/2, s/2, s*0.36, outline=INK, w=w)
    circle(d, s/2, s/2, s*0.22, outline=ACCENT, w=max(3, w//2))
    circle(d, s/2, s/2, s*0.07, fill=ACCENT, outline=None)
    line(d, (s*0.50, s*0.06), (s*0.50, s*0.16), fill=INK, w=w)
    line(d, (s*0.50, s*0.84), (s*0.50, s*0.94), fill=INK, w=w)
    line(d, (s*0.06, s*0.50), (s*0.16, s*0.50), fill=INK, w=w)
    line(d, (s*0.84, s*0.50), (s*0.94, s*0.50), fill=INK, w=w)

def i_door(d, s):
    w = W(s)
    rrect(d, [s*0.24, s*0.14, s*0.68, s*0.86], s*0.06, outline=INK, w=w)
    circle(d, s*0.58, s*0.52, s*0.04, fill=ACCENT, outline=None)
    line(d, (s*0.74, s*0.34), (s*0.90, s*0.34), fill=ACCENT, w=w)
    line(d, (s*0.82, s*0.26), (s*0.90, s*0.34), fill=ACCENT, w=w)
    line(d, (s*0.82, s*0.42), (s*0.90, s*0.34), fill=ACCENT, w=w)

def i_joystick(d, s):
    w = W(s)
    circle(d, s/2, s/2, s*0.38, outline=INK, w=w)
    circle(d, s*0.42, s*0.42, s*0.16, fill=ACCENT, outline=None)
    line(d, (s*0.42, s*0.42), (s*0.42, s*0.58), fill=INK, w=max(3, w//2))

def i_fire(d, s):
    w = W(s)
    circle(d, s/2, s/2, s*0.38, fill=DANGER)
    # bullet pictogram
    poly(d, [(s*0.50, s*0.28), (s*0.58, s*0.44), (s*0.58, s*0.66), (s*0.42, s*0.66),
             (s*0.42, s*0.44)], fill=(255, 255, 255, 255))
    rrect(d, [s*0.40, s*0.66, s*0.60, s*0.74], s*0.02, fill=(255, 255, 255, 255))

def i_jump(d, s):
    w = W(s)
    line(d, (s*0.50, s*0.14), (s*0.50, s*0.60), fill=ACCENT, w=w)
    line(d, (s*0.50, s*0.14), (s*0.30, s*0.36), fill=ACCENT, w=w)
    line(d, (s*0.50, s*0.14), (s*0.70, s*0.36), fill=ACCENT, w=w)
    line(d, (s*0.28, s*0.80), (s*0.72, s*0.80), w=w)

def i_crouch(d, s):
    w = W(s)
    circle(d, s*0.42, s*0.28, s*0.11, outline=INK, w=w)
    # bent torso + folded legs
    line(d, (s*0.42, s*0.40), (s*0.55, s*0.58), w=w)
    line(d, (s*0.55, s*0.58), (s*0.38, s*0.72), fill=ACCENT, w=w)
    line(d, (s*0.38, s*0.72), (s*0.60, s*0.72), fill=ACCENT, w=w)
    line(d, (s*0.55, s*0.58), (s*0.72, s*0.68), w=max(3, w//2))

def i_prone(d, s):
    w = W(s)
    circle(d, s*0.24, s*0.48, s*0.10, outline=INK, w=w)
    line(d, (s*0.34, s*0.50), (s*0.72, s*0.50), w=w)
    line(d, (s*0.72, s*0.50), (s*0.84, s*0.62), fill=ACCENT, w=w)
    line(d, (s*0.40, s*0.50), (s*0.30, s*0.66), w=max(3, w//2))
    line(d, (s*0.16, s*0.66), (s*0.86, s*0.66), fill=ACCENT, w=max(3, w//2))

def i_reload(d, s):
    w = W(s)
    arc(d, [s*0.18, s*0.18, s*0.82, s*0.82], 40, 320, fill=INK, w=w)
    poly(d, [(s*0.82, s*0.10), (s*0.88, s*0.30), (s*0.66, s*0.26)], fill=ACCENT)
    rrect(d, [s*0.42, s*0.42, s*0.58, s*0.62], s*0.03, fill=ACCENT)

def i_sprint(d, s):
    w = W(s)
    circle(d, s*0.42, s*0.24, s*0.10, outline=INK, w=w)
    line(d, (s*0.42, s*0.34), (s*0.56, s*0.52), w=w)          # torso leaning
    line(d, (s*0.56, s*0.52), (s*0.34, s*0.66), fill=ACCENT, w=w)  # back leg
    line(d, (s*0.56, s*0.52), (s*0.76, s*0.68), w=w)          # front leg
    line(d, (s*0.48, s*0.40), (s*0.68, s*0.32), w=max(3, w//2))     # arm
    line(d, (s*0.14, s*0.44), (s*0.26, s*0.44), fill=ACCENT, w=max(3, w//2))  # speed lines
    line(d, (s*0.12, s*0.58), (s*0.24, s*0.58), fill=ACCENT, w=max(3, w//2))

def i_eye(d, s):
    w = W(s)
    # eye outline
    d.arc([s*0.14, s*0.32, s*0.86, s*0.68], 200, 340, fill=INK, width=w)
    d.arc([s*0.14, s*0.32, s*0.86, s*0.68], 20, 160, fill=INK, width=w)
    circle(d, s/2, s/2, s*0.13, outline=ACCENT, w=max(3, w//2))
    circle(d, s/2, s/2, s*0.05, fill=ACCENT, outline=None)

def i_compass(d, s):
    w = W(s)
    circle(d, s/2, s/2, s*0.38, outline=INK, w=w)
    poly(d, [(s*0.50, s*0.18), (s*0.60, s*0.50), (s*0.50, s*0.44), (s*0.40, s*0.50)], fill=ACCENT)
    poly(d, [(s*0.50, s*0.82), (s*0.60, s*0.50), (s*0.50, s*0.56), (s*0.40, s*0.50)], fill=INK)
    circle(d, s/2, s/2, s*0.05, fill=DARK, outline=INK, w=max(3, w//2))

def i_skull(d, s):
    w = W(s)
    # cranium
    d.ellipse([s*0.24, s*0.14, s*0.76, s*0.62], outline=INK, width=w)
    rrect(d, [s*0.36, s*0.52, s*0.64, s*0.78], s*0.05, outline=INK, w=w)
    circle(d, s*0.38, s*0.40, s*0.07, fill=INK, outline=None)
    circle(d, s*0.62, s*0.40, s*0.07, fill=INK, outline=None)
    poly(d, [(s*0.50, s*0.46), (s*0.55, s*0.56), (s*0.45, s*0.56)], fill=ACCENT)
    line(d, (s*0.44, s*0.62), (s*0.44, s*0.74), w=max(3, w//2))
    line(d, (s*0.56, s*0.62), (s*0.56, s*0.74), w=max(3, w//2))

def i_steering(d, s):
    w = W(s)
    circle(d, s/2, s/2, s*0.36, outline=INK, w=w)
    circle(d, s/2, s/2, s*0.10, outline=ACCENT, w=max(3, w//2))
    for a in (210, 330, 90):
        ar = math.radians(a)
        x2 = s/2 + math.cos(ar) * s*0.36; y2 = s/2 + math.sin(ar) * s*0.36
        line(d, (s/2, s/2), (x2, y2), w=max(3, w//2))

def i_seat(d, s):
    w = W(s)
    # seat: backrest + cushion
    rrect(d, [s*0.26, s*0.16, s*0.48, s*0.56], s*0.06, outline=INK, w=w)
    rrect(d, [s*0.26, s*0.56, s*0.74, s*0.74], s*0.06, outline=INK, w=w)
    line(d, (s*0.32, s*0.74), (s*0.32, s*0.86), w=max(3, w//2))
    line(d, (s*0.68, s*0.74), (s*0.68, s*0.86), w=max(3, w//2))
    line(d, (s*0.52, s*0.30), (s*0.52, s*0.42), fill=ACCENT, w=max(3, w//2))

def i_revive(d, s):
    w = W(s)
    # hand + cross
    rrect(d, [s*0.18, s*0.42, s*0.82, s*0.82], s*0.10, outline=INK, w=w)
    line(d, (s*0.30, s*0.62), (s*0.44, s*0.62), w=max(3, w//2))
    line(d, (s*0.56, s*0.62), (s*0.70, s*0.62), w=max(3, w//2))
    poly(d, [(s*0.46, s*0.20), (s*0.54, s*0.20), (s*0.54, s*0.28), (s*0.62, s*0.28),
             (s*0.62, s*0.36), (s*0.54, s*0.36), (s*0.54, s*0.44), (s*0.46, s*0.44),
             (s*0.46, s*0.36), (s*0.38, s*0.36), (s*0.38, s*0.28), (s*0.46, s*0.28)],
          fill=ACCENT)

def i_plane(d, s):
    w = W(s)
    # top-down plane silhouette
    poly(d, [(s*0.50, s*0.10), (s*0.58, s*0.34), (s*0.56, s*0.70), (s*0.62, s*0.86),
             (s*0.52, s*0.82), (s*0.48, s*0.82), (s*0.38, s*0.86), (s*0.44, s*0.70),
             (s*0.42, s*0.34)], fill=INK)
    poly(d, [(s*0.42, s*0.40), (s*0.14, s*0.52), (s*0.20, s*0.60), (s*0.42, s*0.52)], fill=INK)
    poly(d, [(s*0.58, s*0.40), (s*0.86, s*0.52), (s*0.80, s*0.60), (s*0.58, s*0.52)], fill=INK)
    circle(d, s*0.50, s*0.30, s*0.04, fill=ACCENT, outline=None)

def i_clock(d, s):
    w = W(s)
    circle(d, s/2, s/2, s*0.36, outline=INK, w=w)
    line(d, (s*0.50, s*0.50), (s*0.50, s*0.28), fill=ACCENT, w=w)
    line(d, (s*0.50, s*0.50), (s*0.66, s*0.58), fill=ACCENT, w=w)
    line(d, (s*0.50, s*0.12), (s*0.50, s*0.06), w=max(3, w//2))
    line(d, (s*0.50, s*0.88), (s*0.50, s*0.94), w=max(3, w//2))

def i_pickup(d, s):
    w = W(s)
    # open hand: palm + fingers
    rrect(d, [s*0.30, s*0.46, s*0.62, s*0.80], s*0.08, outline=INK, w=w)
    for x in (0.34, 0.42, 0.50, 0.58):
        line(d, (s*x, s*0.46), (s*x, s*0.24), w=max(3, w//2))
    line(d, (s*0.62, s*0.56), (s*0.78, s*0.40), fill=ACCENT, w=max(3, w//2))
    line(d, (s*0.30, s*0.80), (s*0.26, s*0.88), w=max(3, w//2))

def i_quickmsg(d, s):
    w = W(s)
    rrect(d, [s*0.14, s*0.18, s*0.86, s*0.62], s*0.12, outline=INK, w=w)
    poly(d, [(s*0.30, s*0.62), (s*0.30, s*0.80), (s*0.46, s*0.62)], fill=INK)
    poly(d, [(s*0.54, s*0.24), (s*0.42, s*0.44), (s*0.50, s*0.44),
             (s*0.44, s*0.56), (s*0.58, s*0.36), (s*0.50, s*0.36)], fill=ACCENT)

def i_ping(d, s):
    w = W(s)
    poly(d, [(s*0.50, s*0.14), (s*0.78, s*0.42), (s*0.50, s*0.70), (s*0.22, s*0.42)], fill=INK)
    circle(d, s*0.50, s*0.42, s*0.07, fill=ACCENT, outline=None)
    line(d, (s*0.50, s*0.70), (s*0.50, s*0.88), fill=ACCENT, w=w)

def i_emote(d, s):
    w = W(s)
    circle(d, s/2, s/2, s*0.38, outline=INK, w=w)
    circle(d, s*0.37, s*0.40, s*0.045, fill=INK, outline=None)
    circle(d, s*0.63, s*0.40, s*0.045, fill=INK, outline=None)
    arc(d, [s*0.32, s*0.48, s*0.68, s*0.74], 20, 160, fill=ACCENT, w=w)

def i_parachute_open(d, s):
    w = W(s)
    # wide open canopy with scalloped edge
    d.pieslice([s*0.08, s*0.06, s*0.92, s*0.60], 180, 360, fill=INK)
    for x in (0.16, 0.34, 0.50, 0.66, 0.84):
        line(d, (s*x, s*0.33), (s*0.50, s*0.62), fill=DARK, w=max(3, w//2))
    line(d, (s*0.16, s*0.33), (s*0.42, s*0.64), w=max(3, w//2))
    line(d, (s*0.84, s*0.33), (s*0.58, s*0.64), w=max(3, w//2))
    rrect(d, [s*0.42, s*0.64, s*0.58, s*0.86], s*0.04, fill=ACCENT)

def i_zone_warning(d, s):
    w = W(s)
    poly(d, [(s*0.50, s*0.12), (s*0.90, s*0.80), (s*0.10, s*0.80)], fill=INK)
    rrect(d, [s*0.46, s*0.36, s*0.54, s*0.60], s*0.02, fill=DANGER)
    circle(d, s*0.50, s*0.70, s*0.04, fill=DANGER, outline=None)

def i_final_circle(d, s):
    w = W(s)
    circle(d, s/2, s/2, s*0.38, outline=INK, w=w)
    circle(d, s/2, s/2, s*0.24, outline=ACCENT, w=max(3, w//2))
    circle(d, s/2, s/2, s*0.10, outline=TEAL, w=max(3, w//2))
    circle(d, s/2, s/2, s*0.03, fill=TEAL, outline=None)

def i_winner(d, s):
    w = W(s)
    # trophy on the left
    rrect(d, [s*0.14, s*0.10, s*0.50, s*0.46], s*0.05, outline=INK, w=w)
    arc(d, [s*0.02, s*0.14, s*0.16, s*0.38], 90, 270, fill=INK, w=max(3, w//2))
    arc(d, [s*0.48, s*0.14, s*0.62, s*0.38], 270, 90, fill=INK, w=max(3, w//2))
    line(d, (s*0.32, s*0.46), (s*0.32, s*0.58), w=w)
    line(d, (s*0.20, s*0.64), (s*0.44, s*0.64), fill=ACCENT, w=w)
    # gold "#1" badge on the right
    circle(d, s*0.70, s*0.68, s*0.22, fill=ACCENT, outline=None)
    line(d, (s*0.70, s*0.54), (s*0.70, s*0.82), fill=(255, 255, 255, 255), w=w)
    line(d, (s*0.70, s*0.54), (s*0.62, s*0.62), fill=(255, 255, 255, 255), w=max(3, w//2))

def i_placement(d, s):
    w = W(s)
    circle(d, s/2, s*0.40, s*0.26, outline=INK, w=w)
    poly(d, [(s*0.50, s*0.24), (s*0.54, s*0.36), (s*0.66, s*0.36), (s*0.57, s*0.44),
             (s*0.60, s*0.56), (s*0.50, s*0.49), (s*0.40, s*0.56), (s*0.43, s*0.44),
             (s*0.34, s*0.36), (s*0.46, s*0.36)], fill=ACCENT)
    line(d, (s*0.36, s*0.62), (s*0.28, s*0.84), fill=ACCENT, w=w)
    line(d, (s*0.64, s*0.62), (s*0.72, s*0.84), fill=ACCENT, w=w)

def i_play_again(d, s):
    w = W(s)
    arc(d, [s*0.18, s*0.18, s*0.82, s*0.82], 40, 320, fill=INK, w=w)
    poly(d, [(s*0.82, s*0.10), (s*0.88, s*0.30), (s*0.66, s*0.26)], fill=ACCENT)
    poly(d, [(s*0.40, s*0.38), (s*0.40, s*0.62), (s*0.66, s*0.50)], fill=ACCENT)

# ------------------------------------------------- round 3 (F2 Stage 1):
# icons the HUD/vehicle spec needs that the set lacked:
# fuel + wrench (vehicle panel, inside-03/11), medkit (loot/HUD,
# inside-02/07), knife (melee, inside-14/18), swim (river,
# inside-14), cannon (tank fire, inside-11), flame (fire button
# variant, inside-16), storm (final-circle banner, inside-20),
# gauge (speed, inside-03/11).
def i_fuel(d, s):
    w = W(s)
    # pump body + nozzle + hose
    rrect(d, [s*0.20, s*0.22, s*0.60, s*0.82], s*0.06, outline=INK, w=w)
    rrect(d, [s*0.28, s*0.34, s*0.52, s*0.52], s*0.04, fill=ACCENT)
    line(d, (s*0.40, s*0.52), (s*0.40, s*0.70), w=max(3, w//2))
    line(d, (s*0.60, s*0.30), (s*0.78, s*0.30), w=w)
    line(d, (s*0.78, s*0.30), (s*0.78, s*0.58), fill=ACCENT, w=w)
    line(d, (s*0.78, s*0.58), (s*0.70, s*0.66), fill=ACCENT, w=w)

def i_wrench(d, s):
    w = W(s)
    # open-end wrench, diagonal
    arc(d, [s*0.14, s*0.10, s*0.50, s*0.46], 100, 340, fill=INK, w=w)
    line(d, (s*0.36, s*0.40), (s*0.78, s*0.82), w=w)
    line(d, (s*0.44, s*0.34), (s*0.84, s*0.74), w=max(3, w//2))
    circle(d, s*0.78, s*0.82, s*0.06, fill=ACCENT, outline=None)

def i_medkit(d, s):
    w = W(s)
    rrect(d, [s*0.16, s*0.30, s*0.84, s*0.80], s*0.08, outline=INK, w=w)
    arc(d, [s*0.38, s*0.18, s*0.62, s*0.38], 180, 360, fill=INK, w=w)
    poly(d, [(s*0.44, s*0.42), (s*0.56, s*0.42), (s*0.56, s*0.50), (s*0.64, s*0.50),
             (s*0.64, s*0.62), (s*0.56, s*0.62), (s*0.56, s*0.70), (s*0.44, s*0.70),
             (s*0.44, s*0.62), (s*0.36, s*0.62), (s*0.36, s*0.50), (s*0.44, s*0.50)],
          fill=ACCENT)

def i_knife(d, s):
    w = W(s)
    # combat knife, diagonal: blade + guard + grip
    poly(d, [(s*0.16, s*0.78), (s*0.68, s*0.26), (s*0.80, s*0.22), (s*0.74, s*0.38),
             (s*0.30, s*0.82)], fill=INK)
    line(d, (s*0.58, s*0.52), (s*0.72, s*0.66), fill=ACCENT, w=w)
    line(d, (s*0.30, s*0.82), (s*0.16, s*0.92), w=w)
    line(d, (s*0.16, s*0.92), (s*0.10, s*0.86), w=max(3, w//2))

def i_swim(d, s):
    w = W(s)
    # swimmer: head + arm stroke over two wave lines (teal water)
    circle(d, s*0.34, s*0.34, s*0.11, outline=INK, w=w)
    line(d, (s*0.34, s*0.46), (s*0.58, s*0.52), w=w)
    line(d, (s*0.58, s*0.52), (s*0.76, s*0.38), fill=ACCENT, w=w)
    line(d, (s*0.46, s*0.50), (s*0.62, s*0.66), w=max(3, w//2))
    d.line([(s*0.14, s*0.76), (s*0.34, s*0.70), (s*0.52, s*0.76), (s*0.70, s*0.70),
            (s*0.86, s*0.76)], fill=TEAL, width=max(3, w//2), joint="curve")
    d.line([(s*0.14, s*0.88), (s*0.34, s*0.82), (s*0.52, s*0.88), (s*0.70, s*0.82),
            (s*0.86, s*0.88)], fill=TEAL, width=max(3, w//2), joint="curve")

def i_cannon(d, s):
    w = W(s)
    # tank cannon: long barrel + wheel + carriage
    line(d, (s*0.14, s*0.34), (s*0.86, s*0.34), w=w)
    circle(d, s*0.86, s*0.34, s*0.05, fill=ACCENT, outline=None)
    circle(d, s*0.30, s*0.62, s*0.16, outline=INK, w=w)
    circle(d, s*0.30, s*0.62, s*0.05, fill=ACCENT, outline=None)
    line(d, (s*0.30, s*0.46), (s*0.30, s*0.34), w=w)
    line(d, (s*0.46, s*0.62), (s*0.78, s*0.74), fill=ACCENT, w=w)
    line(d, (s*0.14, s*0.78), (s*0.86, s*0.78), w=max(3, w//2))

def i_flame(d, s):
    w = W(s)
    # flame teardrop: outer ink, inner accent flame
    poly(d, [(s*0.50, s*0.08), (s*0.68, s*0.38), (s*0.82, s*0.52), (s*0.78, s*0.78),
             (s*0.50, s*0.90), (s*0.22, s*0.78), (s*0.18, s*0.52), (s*0.32, s*0.38)],
          fill=INK)
    poly(d, [(s*0.50, s*0.40), (s*0.60, s*0.56), (s*0.62, s*0.72), (s*0.50, s*0.80),
             (s*0.38, s*0.72), (s*0.40, s*0.56)], fill=ACCENT)

def i_storm(d, s):
    w = W(s)
    # storm cloud + lightning bolt
    circle(d, s*0.38, s*0.40, s*0.16, outline=INK, w=w)
    circle(d, s*0.60, s*0.36, s*0.20, outline=INK, w=w)
    circle(d, s*0.66, s*0.52, s*0.14, outline=INK, w=w)
    line(d, (s*0.24, s*0.52), (s*0.80, s*0.52), w=max(3, w//2))
    poly(d, [(s*0.52, s*0.52), (s*0.40, s*0.74), (s*0.50, s*0.74), (s*0.42, s*0.92),
             (s*0.62, s*0.64), (s*0.52, s*0.64)], fill=ACCENT)

def i_gauge(d, s):
    w = W(s)
    # speedometer: dial arc + needle + ticks
    arc(d, [s*0.14, s*0.18, s*0.86, s*0.90], 180, 360, fill=INK, w=w)
    line(d, (s*0.14, s*0.54), (s*0.86, s*0.54), w=w)
    line(d, (s*0.50, s*0.54), (s*0.74, s*0.30), fill=ACCENT, w=w)
    circle(d, s*0.50, s*0.54, s*0.07, fill=ACCENT, outline=None)
    for x in (0.26, 0.50, 0.74):
        line(d, (s*x, s*0.54), (s*x, s*0.62), w=max(3, w//2))

def i_speaker_muted(d, s):
    w = W(s)
    poly(d, [(s*0.16, s*0.42), (s*0.38, s*0.42), (s*0.58, s*0.24),
             (s*0.58, s*0.76), (s*0.38, s*0.58), (s*0.16, s*0.58)], fill=INK)
    line(d, (s*0.64, s*0.36), (s*0.84, s*0.64), fill=DANGER, w=w)
    line(d, (s*0.84, s*0.36), (s*0.64, s*0.64), fill=DANGER, w=w)

def i_mic_muted(d, s):
    w = W(s)
    rrect(d, [s*0.38, s*0.14, s*0.62, s*0.52], s*0.10, outline=INK, w=w)
    line(d, (s*0.50, s*0.52), (s*0.50, s*0.68), w=w)
    arc(d, [s*0.30, s*0.44, s*0.70, s*0.78], 0, 180, fill=INK, w=w)
    line(d, (s*0.28, s*0.20), (s*0.76, s*0.82), fill=DANGER, w=w)

ICONS = {
    "play": i_play, "settings": i_settings, "map": i_map, "character": i_character,
    "team": i_team, "weapon": i_weapon_gun, "rifle": i_rifle, "pistol": i_pistol,
    "shotgun": i_shotgun, "smg": i_smg, "rocket": i_rocket, "health": i_health,
    "shield": i_shield, "grenade": i_grenade, "ammo": i_ammo, "zone": i_zone,
    "minimap": i_minimap, "mic": i_mic, "chat": i_chat, "close": i_close,
    "back": i_back, "pause": i_pause, "home": i_home, "plus": i_plus,
    "search": i_search, "host": i_host, "join": i_join, "solo": i_solo,
    "bot": i_bot, "car": i_car, "parachute": i_parachute, "loot": i_loot,
    "volume": i_volume, "star": i_star, "crosshair": i_crosshair, "trophy": i_trophy,
    # --- round 2: reference-summary §5 54-icon checklist ---
    "profile": i_profile, "friends": i_friends, "mail": i_mail, "coins": i_coins,
    "missions": i_missions, "backpack": i_backpack, "help": i_help,
    "bootcamp": i_bootcamp, "exit": i_door, "door": i_door,
    "joystick": i_joystick, "fire": i_fire, "jump": i_jump, "crouch": i_crouch,
    "prone": i_prone, "reload": i_reload, "sprint": i_sprint, "eye": i_eye,
    "compass": i_compass, "skull": i_skull, "steering": i_steering, "seat": i_seat,
    "revive": i_revive, "plane": i_plane, "clock": i_clock, "pickup": i_pickup,
    "quickmsg": i_quickmsg, "ping": i_ping, "emote": i_emote,
    "parachute_open": i_parachute_open, "zone_warning": i_zone_warning,
    "final_circle": i_final_circle, "winner": i_winner, "placement": i_placement,
    "play_again": i_play_again, "speaker_muted": i_speaker_muted,
    "mic_muted": i_mic_muted,
    # --- round 3 (F2 Stage 1): HUD/vehicle spec gaps ---
    "fuel": i_fuel, "wrench": i_wrench, "medkit": i_medkit,
    "knife": i_knife, "swim": i_swim, "cannon": i_cannon,
    "flame": i_flame, "storm": i_storm, "gauge": i_gauge,
}
# Main-menu icons also rendered at 256x256.
MENU_256 = ["play", "settings", "map", "character", "team", "host", "join", "solo", "home",
            "profile", "friends", "mail", "coins", "missions", "backpack", "help",
            "bootcamp", "exit", "trophy", "winner"]

def main():
    os.makedirs(OUT, exist_ok=True)
    for name, fn in ICONS.items():
        for size in (128, 256) if name in MENU_256 else (128,):
            img, d = canvas(size)
            fn(d, size)
            path = os.path.join(OUT, f"{name}.png" if size == 128 else f"{name}_256.png")
            img.save(path, "PNG")
            print(f"{path}  {os.path.getsize(path)} B")
    print(f"Done: {len(ICONS)} icons (+{len(MENU_256)} at 256px)")

if __name__ == "__main__":
    main()
