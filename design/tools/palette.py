"""The one place that decides how strong the colours of nature are (Jose, Dec 26: stylized, clean, never muddy)."""
import colorsys

NATURE = {"grass", "leaves", "sand", "noise", "stone", "log", "snow", "ice", "ore", "soil", "planks"}


def vivid(h, more=1.0, lean=.262):
    """Clearer and lighter, the dark ones most, so that nothing turns into a black or grey mass. Greys stay grey."""
    r, g, b = (int(h[i:i + 2], 16) / 255 for i in (1, 3, 5))
    q, s, v = colorsys.rgb_to_hsv(r, g, b)
    if .18 < q < .42: q += (lean - q) * .35            # grass leans to a warm green, crowns to a cooler one, so a wood stands out from its meadow
    if q < .12 or q > .92: more *= .4                   # reds and oranges are loud enough
    s = s if s < .07 else min(max(s, .76), s * (1 + .2 * more))
    v = v ** (1 - .2 * more)
    if lean > .3: s, v = min(s, .74), min(v, .70) if .18 < q < .42 else v      # a green crown is never neon
    return "#%02x%02x%02x" % tuple(round(x * 255) for x in colorsys.hsv_to_rgb(q, s, v))


def blocks(B):
    """Applies it to the natural blocks in a list."""
    for b in B:
        more = {"grass": 1.0, "leaves": 1.0, "sand": .15, "planks": .35}.get(b["pattern"], .55)   # plants are the strongest, rock and soil stay behind them
        if b["pattern"] not in NATURE: continue
        for k in ("color", "color_top", "color_side"):
            if k in b: b[k] = vivid(b[k], .55 if k == "color_side" else more, .31 if b["pattern"] == "leaves" else .262)
    return B
