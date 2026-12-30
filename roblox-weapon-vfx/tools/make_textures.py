#!/usr/bin/env python3
"""Dibuja las texturas TX_* en assets/textures. Blanco sobre transparencia: el color lo
pone cada skin. Uso: python3 tools/make_textures.py [NOMBRE ...]   (numpy + Pillow)"""
import multiprocessing
import os
import sys

import numpy as np
from PIL import Image

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "textures")
SS = 2  # supermuestreo


def grid(n):
    s = (np.arange(n) + 0.5) / n * 2 - 1
    x, y = np.meshgrid(s, -s)
    return x, y


def noise(n, cells, octaves=4, seed=0):
    """Ruido de valor, 0..1, sin costuras."""
    rng = np.random.default_rng(seed)
    total, weight = np.zeros((n, n)), 0
    for o in range(octaves):
        f = cells * 2 ** o
        lat = rng.random((f, f))
        at = np.arange(n) * f / n
        i = np.floor(at).astype(int)
        t = at - i
        t = t * t * (3 - 2 * t)
        j = (i + 1) % f
        a = lat[np.ix_(i, i)] * (1 - t) + lat[np.ix_(i, j)] * t
        b = lat[np.ix_(j, i)] * (1 - t) + lat[np.ix_(j, j)] * t
        total += (a * (1 - t)[:, None] + b * t[:, None]) * 0.5 ** o
        weight += 0.5 ** o
    return total / weight


def edge(v, soft=0.012):
    t = np.clip(v / (2 * soft) + 0.5, 0, 1)
    return t * t * (3 - 2 * t)


def stroke(x, y, pts, widths):
    """Trazo de grosor variable; positivo dentro."""
    pts = np.asarray(pts, float)
    w = np.interp(np.linspace(0, 1, len(pts)), np.linspace(0, 1, len(widths)), widths)
    out = np.full(x.shape, -9.0)
    for a, b, wa, wb in zip(pts[:-1], pts[1:], w[:-1], w[1:]):
        d = b - a
        t = np.clip(((x - a[0]) * d[0] + (y - a[1]) * d[1]) / max(d @ d, 1e-9), 0, 1)
        out = np.maximum(out, (wa + (wb - wa) * t) / 2 - np.hypot(x - a[0] - d[0] * t, y - a[1] - d[1] * t))
    return out


def save(name, alpha, value=None, size=512):
    v = np.ones_like(alpha) if value is None else value
    rgba = np.dstack([v, v, v, np.clip(alpha, 0, 1)])
    img = Image.fromarray((rgba * 255 + 0.5).astype(np.uint8), "RGBA").resize((size, size), Image.LANCZOS)
    img.save(os.path.join(OUT, name + ".png"))


def impact_spiky(n):
    x, y = grid(n)
    r, a = np.hypot(x, y), np.arctan2(y, x)
    rng = np.random.default_rng(7)
    body = 0.24 - r
    for _ in range(23):
        ang, length, width = rng.uniform(-np.pi, np.pi), rng.uniform(0.35, 0.96), rng.uniform(0.07, 0.17)
        u = x * np.cos(ang) + y * np.sin(ang)
        v = np.abs(-x * np.sin(ang) + y * np.cos(ang))
        body = np.maximum(body, np.where(u > 0, width * np.clip(1 - u / length, 0, 1) ** 1.3 - v - 9 * np.clip(u - length * 0.97, 0, 1), -1))
    return edge(body)


def flare4(n):
    x, y = grid(n)
    ax, ay, r = np.abs(x), np.abs(y), np.hypot(x, y)
    arms = np.exp(-ay / (0.028 * np.clip(1 - ax, 0, 1) + 1e-4)) * np.clip(1 - ax, 0, 1) ** 1.6
    arms += np.exp(-ax / (0.028 * np.clip(1 - ay, 0, 1) + 1e-4)) * np.clip(1 - ay, 0, 1) ** 1.6
    return np.clip(arms + 1.2 * np.exp(-(r / 0.09) ** 2) + 0.28 * np.exp(-(r / 0.28) ** 2), 0, 1)


def glow(n):
    x, y = grid(n)
    r = np.clip(np.hypot(x, y), 0, 1)
    return (1 - r) ** 2.2


def shard(n):
    x, y = grid(n)
    pts = np.array([(0.02, 0.95), (0.2, 0.25), (0.11, -0.7), (-0.03, -0.92), (-0.17, -0.2)])
    d = np.full(x.shape, 9.0)
    for i in range(5):
        a, b = pts[i], pts[(i + 1) % 5]
        e = b - a
        d = np.minimum(d, ((x - a[0]) * e[1] - (y - a[1]) * e[0]) / np.hypot(*e))
    facet = np.where((x - 0.02) * 1.0 + (y - 0.95) * 0.03 > 0, 1.0, 0.68)
    return edge(d), facet


def wisp(n):
    x, y = grid(n)
    w = (noise(n, 3, 3, 4) - 0.5) * 0.5
    out = np.zeros_like(x)
    for off, amp, width, k in ((0, 1, 0.1, 0), (0.16, 0.7, 0.05, 1), (-0.2, 0.55, 0.06, 2)):
        c = off + 0.16 * np.sin(y * 2.6 + k) + w * 0.5
        out = np.maximum(out, amp * np.exp(-((x - c) / width) ** 2) * np.clip(1 - y * y, 0, 1) ** 1.5)
    return np.clip(out, 0, 1)


def tear(n):
    x, y = grid(n)
    wx = x + (noise(n, 5, 3, 9) - 0.5) * 0.22
    s = stroke(wx, y, [(0.1, 0.95), (0.02, 0.5), (-0.12, 0.05), (0.02, -0.4), (0.1, -0.95)], [0, 0.2, 0.34, 0.2, 0])
    hole = stroke(wx, y, [(0.04, 0.35), (-0.1, 0.0), (0.0, -0.3)], [0, 0.15, 0])
    side = stroke(wx, y, [(-0.18, 0.3), (-0.34, -0.1), (-0.3, -0.5)], [0, 0.07, 0])
    return edge(np.maximum(np.minimum(s, -hole), side))


def ember(n):
    x, y = grid(n)
    r = np.hypot(x * 1.15, y * 0.92) + (noise(n, 4, 2, 3) - 0.5) * 0.22
    return np.clip(edge(0.42 - r, 0.05) + 0.35 * np.clip(1 - r, 0, 1) ** 3, 0, 1) * (np.hypot(x, y) < 0.98)


def square(n):
    x, y = grid(n)
    m = np.maximum(np.abs(x), np.abs(y))
    return np.maximum(edge(0.72 - m) * edge(m - 0.56), edge(0.34 - m))


def streak(n):
    """Tira vertical: el largo del Beam/Trail es el eje Y de la imagen; tilea en Y."""
    x, _ = grid(n)
    lanes = noise(n, 8, 3, 21)[0]            # ruido solo a lo ancho
    slow = noise(n, 2, 3, 5)
    a = np.clip(1.25 * lanes[None, :] + 0.6 * slow - 0.42, 0, 1) ** 1.3
    core = np.exp(-(x / 0.22) ** 2) * 0.75
    return np.clip(a + core, 0, 1) * np.clip(1 - np.abs(x) ** 3, 0, 1)


def pack(name, frame):
    """Empaqueta frame(t, x, y, i) -> (alfa, valor) en una hoja 4x4 de 1024."""
    cell = 256
    sheet = np.zeros((1024, 1024, 2))
    x, y = grid(cell * SS)
    border = np.clip((0.97 - np.maximum(np.abs(x), np.abs(y))) / 0.06, 0, 1)
    for i in range(16):
        alpha, value = frame(i / 15, x, y)
        small = [np.asarray(Image.fromarray(c.astype(np.float32)).resize((cell, cell), Image.LANCZOS)) for c in (alpha * border, value)]
        r, c = divmod(i, 4)
        sheet[r * cell:(r + 1) * cell, c * cell:(c + 1) * cell] = np.dstack(small)
    save(name, sheet[..., 0], np.clip(sheet[..., 1], 0, 1), 1024)


def puff_sheet(name, seed, lumps, soft, bottom, erode):
    """Crece con ease-out, gira un poco por dentro y se deshace en jirones."""
    big, fine = noise(256 * SS, 4, 5, seed), noise(256 * SS, 9, 4, seed + 1)
    rng = np.random.default_rng(seed)
    lobes = [(rng.uniform(0, 2 * np.pi), 0.52 * rng.uniform(0.1, 1) ** 0.5, rng.uniform(0.14, 0.3)) for _ in range(lumps)]

    def frame(t, x, y):
        grow = 0.45 + 0.55 * (1 - (1 - min(t * 1.8, 1)) ** 3)
        n1 = np.roll(big, int(t * 70), 0)
        px, py = x + (n1 - 0.5) * 0.42, y + (np.roll(big, 90, 1) - 0.5) * 0.42
        body, light = np.full(x.shape, -9.0), np.full(x.shape, -9.0)
        for ang, dist, rad in lobes:
            cx, cy = np.cos(ang + t * 0.5) * dist * grow, np.sin(ang + t * 0.5) * dist * grow
            body = np.maximum(body, rad * grow - np.hypot(px - cx, py - cy))
            light = np.maximum(light, rad * grow - np.hypot(px - cx + 0.09, py - cy - 0.11))
        body += (fine - 0.5) * 0.16
        eaten = edge(fine * 0.6 + n1 * 0.4 + body * 1.1 - 0.15 - (t ** 1.2) * erode + 0.12, 0.07)
        value = bottom + (1 - bottom) * np.clip(edge(light, 0.1) * 0.8 + (fine - 0.5) * 0.9 + 0.08, 0, 1)
        return edge(body, soft) * eaten, value

    pack(name, frame)


def smoke_sheet(name):
    """Humo suave, moteado y translúcido, con hebras; se estira y se rasga sin borde duro."""
    a, b = noise(256 * SS, 3, 6, 51), noise(256 * SS, 6, 5, 52)

    def frame(t, x, y):
        n1, n2 = np.roll(a, int(t * 90), 0), np.roll(b, int(-t * 60), 1)
        r = np.hypot(x + (n1 - 0.5) * 0.9, y + (n2 - 0.5) * 0.9)
        body = np.clip((0.55 + 0.25 * min(t * 2, 1) - r) / 0.45, 0, 1)
        veins = np.clip((n1 * 0.55 + n2 * 0.45 - 0.3 - 0.28 * t) * 3.4, 0, 1)
        return np.clip(body * veins * 1.7, 0, 1) * (1 - 0.35 * t), np.clip(0.55 + 1.3 * n2 * n1, 0, 1)

    pack(name, frame)


def shock_ring(n):
    """Anillo de choque humeante: borde interior definido, exterior deshilachado."""
    x, y = grid(n)
    r = np.hypot(x, y) + (noise(n, 5, 5, 61) - 0.5) * 0.13
    band = np.where(r < 0.74, np.exp(-((r - 0.74) / 0.05) ** 2), np.exp(-((r - 0.74) / 0.13) ** 2))
    return band * np.clip(0.25 + 1.3 * noise(n, 9, 4, 62), 0, 1) * np.clip((0.98 - np.hypot(x, y)) / 0.06, 0, 1)


def wind_arc(n):
    """Media luna ancha de aire, hecha de hebras concéntricas."""
    x, y = grid(n)
    r, a = np.hypot(x, y + 0.1), np.arctan2(y + 0.1, x)
    lanes = noise(n, 14, 3, 71)[(np.clip(r, 0, 0.999) * n).astype(int), 0]
    sweep = np.clip(np.sin(np.clip((a - 0.1) / 2.6, 0, 1) * np.pi), 0, 1) ** 1.3
    band = np.clip((r - 0.45) / 0.3, 0, 1) * np.clip((0.88 - r) / 0.05, 0, 1)
    return band * sweep * np.clip(lanes * 2.4 - 0.75, 0, 1)


def fire_sheet(name):
    """Lenguas dibujadas como trazos que suben, se afinan y se cortan por la base."""
    rng = np.random.default_rng(8)
    warp = noise(256 * SS, 4, 3, 40)
    tongues = [(rng.uniform(-0.42, 0.42), rng.uniform(0.55, 1), rng.uniform(0.22, 0.42), rng.uniform(-0.25, 0.25), rng.uniform(0, 0.25)) for _ in range(9)]

    def frame(t, x, y):
        n1 = np.roll(warp, int(t * 200), 0)
        px = x + (n1 - 0.5) * (0.3 + 0.35 * t)
        body, inner = np.full(x.shape, -9.0), np.full(x.shape, -9.0)
        for bx, height, width, bend, late in tongues:
            k = np.clip((t + 0.2 - late * 0.5) * 2, 0, 1)
            top = -0.8 + 1.7 * height * (1 - (1 - k) ** 2)
            low = -0.8 + 1.6 * np.clip((t - 0.38 - late) * 1.7, 0, 1) * height
            if top - low < 0.3 * (1 - t) + 0.12 or t > 0.93:
                continue
            u = np.linspace(0, 1, 9)
            pts = np.stack([bx * (1 - 0.35 * u) + bend * np.sin(u * 3), low + (top - low) * u], 1)
            fat = min(width * (1 - 0.75 * t), (top - low) * 0.45) * min(k * 2, 1)
            f = stroke(px, y, pts, [fat * 0.35, fat, fat * 0.8, fat * 0.35, 0])
            body, inner = np.maximum(body, f), np.maximum(inner, f - fat * 0.2)
        return edge(body), 0.55 + 0.45 * edge(inner)

    pack(name, frame)


def decal_frost(n):
    """Helechos de hielo que nacen en varios puntos y crecen hacia fuera; no un copo."""
    x, y = grid(n)
    r = np.hypot(x, y)
    rng = np.random.default_rng(12)
    f = np.full(x.shape, -9.0)
    for _ in range(15):
        ang = rng.uniform(0, 2 * np.pi)
        start = np.array([np.cos(ang), np.sin(ang)]) * rng.uniform(0.05, 0.5)
        head = ang + rng.uniform(-0.7, 0.7)
        length = min(rng.uniform(0.3, 0.6), 0.93 - np.hypot(*start))
        curve = rng.uniform(-0.6, 0.6)
        u = np.linspace(0, 1, 7)[:, None]
        dirs = np.concatenate([np.cos(head + curve * u), np.sin(head + curve * u)], 1)
        spine = start + dirs * u * length
        f = np.maximum(f, stroke(x, y, spine, [0, 0.032, 0.02, 0.012, 0]))
        for k in range(1, 6):
            for sgn in (-1, 1):
                b = head + curve * k / 6 + sgn * rng.uniform(0.6, 0.95)
                q = spine[k] + np.array([np.cos(b), np.sin(b)]) * length * rng.uniform(0.12, 0.38) * (1.1 - k / 7)
                f = np.maximum(f, stroke(x, y, [spine[k], q], [0.02, 0]))
    veil = np.clip(0.8 - r + (noise(n, 7, 5, 2) - 0.5) * 1.0, 0, 1) ** 1.3 * 0.8
    return np.maximum(edge(f, 0.008) * 0.95, veil) * np.clip((0.98 - r) / 0.05, 0, 1)


def decal_scorch(n):
    x, y = grid(n)
    r, a = np.hypot(x, y), np.arctan2(y, x)
    rays = noise(n, 9, 3, 31)[(a / (2 * np.pi) * n).astype(int) % n, 0]
    v = 0.62 + (rays - 0.5) * 0.85 - r + (noise(n, 10, 4, 8) - 0.5) * 0.35
    return np.clip(v * 2.4, 0, 1) * np.clip((0.98 - r) / 0.06, 0, 1)


def decal_cut(n):
    x, y = grid(n)
    rng = np.random.default_rng(5)
    f = np.full(x.shape, -9.0)
    for _ in range(9):
        a, off = rng.uniform(-0.5, 0.5), rng.uniform(-0.45, 0.45)
        d, p = np.array([np.cos(a), np.sin(a)]), np.array([-np.sin(a), np.cos(a)]) * off
        half = rng.uniform(0.4, 0.85) * np.sqrt(1 - off * off)
        f = np.maximum(f, stroke(x, y, [p - d * half, p, p + d * half * rng.uniform(0.3, 1)], [0, rng.uniform(0.05, 0.13), 0]))
    return edge(f, 0.008) * (np.hypot(x, y) < 0.98)


SINGLES = {"TX_Impact_Spiky": impact_spiky, "TX_Flare4": flare4, "TX_Glow": glow, "TX_Shard": shard, "TX_Wisp": wisp,
           "TX_Tear": tear, "TX_Ember": ember, "TX_Square": square, "TX_Streak": streak, "TX_ShockRing": shock_ring, "TX_WindArc": wind_arc,
           "TX_Decal_Frost": decal_frost, "TX_Decal_Scorch": decal_scorch, "TX_Decal_Cut": decal_cut}
SHEETS = {"TX_Fog_4x4": (3, 13, 0.16, 0.72, 0.95), "TX_Dust_4x4": (14, 17, 0.03, 0.42, 1.0), "TX_Fire_4x4": fire_sheet, "TX_Smoke_4x4": smoke_sheet}


def make(name):
    if name in SINGLES:
        out = SINGLES[name](512 * SS)
        save(name, *(out if isinstance(out, tuple) else (out,)))
    elif callable(SHEETS[name]):
        SHEETS[name](name)
    else:
        puff_sheet(name, *SHEETS[name])
    return name


def main():
    os.makedirs(OUT, exist_ok=True)
    names = sys.argv[1:] or [*SINGLES, *SHEETS]
    with multiprocessing.Pool(min(len(names), os.cpu_count() or 1)) as pool:
        done = pool.map(make, names, chunksize=1)
    print(len(done), "texturas en", os.path.normpath(OUT))


if __name__ == "__main__":
    main()
