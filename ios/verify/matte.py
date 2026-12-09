"""Remove the flat grey background from Figma renders of Mimi's empty-state illustrations.

Usage: python3 -I matte.py <out_dir> name=src.png [name=src.png ...]
Writes <out_dir>/<name>.png (transparent, source size), <name>@2x.png (224) and <name>@3x.png (336),
plus <name>-check.png (on cream and on espresso, side by side) for review.

The art is flat colour with thick outlines on a uniform grey (229,229,229). Background is every
pixel within reach of pure grey through near-grey pixels (so enclosed grey, like the inside of an
outlined heart, goes too). The 2px anti-aliased band around it is un-blended against the nearest
solid colour, so edges stay smooth with no grey halo.
"""
import sys
import numpy as np
from PIL import Image

GREY = np.array([229, 229, 229], dtype=np.float64)


def shift(mask, dy, dx):
    out = np.zeros_like(mask)
    h, w = mask.shape[:2]
    ys, yd = (slice(0, h - dy), slice(dy, h)) if dy >= 0 else (slice(-dy, h), slice(0, h + dy))
    xs, xd = (slice(0, w - dx), slice(dx, w)) if dx >= 0 else (slice(-dx, w), slice(0, w + dx))
    out[yd, xd] = mask[ys, xs]
    return out


NEIGHBOURS = [(-1, 0), (1, 0), (0, -1), (0, 1), (-1, -1), (-1, 1), (1, -1), (1, 1)]


def dilate(mask):
    out = mask.copy()
    for dy, dx in NEIGHBOURS:
        out |= shift(mask, dy, dx)
    return out


def matte(src):
    rgb = np.asarray(Image.open(src).convert("RGB")).astype(np.float64)
    dist = np.linalg.norm(rgb - GREY, axis=2)

    # Background core: pure grey, grown through near-grey pixels.
    core = dist < 6
    passable = dist < 22
    while True:
        grown = dilate(core) & passable
        if (grown == core).all():
            break
        core = grown

    band = core.copy()
    for _ in range(2):
        band = dilate(band)
    band &= ~core
    solid = ~(core | band)

    # Spread each solid pixel's colour outward into the band (nearest solid colour).
    colour = np.where(solid[..., None], rgb, 0.0)
    known = solid.copy()
    for _ in range(6):
        if known[band].all():
            break
        add_c = np.zeros_like(colour)
        add_n = np.zeros(known.shape)
        for dy, dx in NEIGHBOURS:
            k = shift(known, dy, dx)
            add_c += np.where(k[..., None], shift(colour, dy, dx), 0)
            add_n += k
        fresh = (~known) & (add_n > 0)
        colour[fresh] = add_c[fresh] / add_n[fresh][:, None]
        known |= fresh

    alpha = np.ones(dist.shape)
    alpha[core] = 0.0
    d = colour - GREY
    denom = (d * d).sum(axis=2)
    proj = ((rgb - GREY) * d).sum(axis=2) / np.maximum(denom, 1e-6)
    b = band & known & (denom > 400)
    alpha[b] = np.clip(proj[b], 0.0, 1.0)
    # Band pixels with no usable solid colour nearby are treated as background.
    alpha[band & ~b] = 0.0

    out_rgb = np.where(band[..., None] & known[..., None], colour, rgb)
    rgba = np.dstack([np.clip(out_rgb, 0, 255), alpha * 255]).round().astype(np.uint8)
    return Image.fromarray(rgba, "RGBA")


def check(img):
    w, h = img.size
    sheet = Image.new("RGB", (w * 2, h))
    sheet.paste(Image.new("RGB", (w, h), (0xFF, 0xF6, 0xEA)), (0, 0))
    sheet.paste(Image.new("RGB", (w, h), (0x14, 0x0E, 0x0B)), (w, 0))
    sheet.paste(img, (0, 0), img)
    sheet.paste(img, (w, 0), img)
    return sheet


def main():
    out = sys.argv[1]
    for arg in sys.argv[2:]:
        name, src = arg.split("=", 1)
        img = matte(src)
        img.save(f"{out}/{name}.png")
        for scale, px in (("@2x", 224), ("@3x", 336)):
            img.resize((px, px), Image.LANCZOS).save(f"{out}/{name}{scale}.png", optimize=True)
        check(img).save(f"{out}/{name}-check.png")
        a = np.asarray(img)[..., 3]
        print(name, img.size, "transparent", f"{(a == 0).mean():.0%}", "partial", int(((a > 0) & (a < 255)).sum()))


if __name__ == "__main__":
    main()
