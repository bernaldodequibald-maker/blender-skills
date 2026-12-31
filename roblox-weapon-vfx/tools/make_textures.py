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


class Fluid:
    """Fluido 2D (advección semilagrangiana + proyección por FFT + vorticidad)."""

    def __init__(self, n, seed):
        self.n, self.rng = n, np.random.default_rng(seed)
        self.u, self.v = np.zeros((n, n)), np.zeros((n, n))
        self.yy, self.xx = np.meshgrid(np.arange(n), np.arange(n), indexing="ij")
        k = np.fft.fftfreq(n) * 2 * np.pi
        self.kx, self.ky = np.meshgrid(k, k)
        self.k2 = self.kx ** 2 + self.ky ** 2
        self.k2[0, 0] = 1

    def sample(self, f, x, y):
        n = self.n
        x, y = np.clip(x, 0, n - 1.001), np.clip(y, 0, n - 1.001)
        i, j = y.astype(int), x.astype(int)
        a, b = y - i, x - j
        return (f[i, j] * (1 - b) + f[i, j + 1] * b) * (1 - a) + (f[i + 1, j] * (1 - b) + f[i + 1, j + 1] * b) * a

    def step(self, fields, swirl=0.0, drag=1.0):
        """Avanza un paso; `fields` son densidades que viajan con el fluido."""
        w = np.gradient(self.v, axis=1) - np.gradient(self.u, axis=0)
        gy, gx = np.gradient(np.abs(w))
        m = np.hypot(gx, gy) + 1e-6
        self.u += swirl * gy / m * w
        self.v -= swirl * gx / m * w
        U, V = np.fft.fft2(self.u), np.fft.fft2(self.v)
        div = (self.kx * U + self.ky * V) / self.k2
        self.u = np.fft.ifft2(U - self.kx * div).real * drag
        self.v = np.fft.ifft2(V - self.ky * div).real * drag
        bx, by = self.xx - self.u, self.yy - self.v
        out = [self.sample(f, bx, by) for f in fields]
        self.u, self.v = self.sample(self.u, bx, by), self.sample(self.v, bx, by)
        return out


def sheet_from(name, frames, soft=False):
    """Une 16 cuadros (alfa, valor) de 256 px y desvanece el margen de cada celda."""
    n = 256
    x, y = grid(n)
    mask = np.clip((0.97 - np.maximum(np.abs(x), np.abs(y))) / 0.12, 0, 1)
    if soft:  # humo: que nunca se adivine el cuadrado
        mask = np.clip((1 - np.hypot(x, y)) / 0.35, 0, 1) ** 0.8
    alpha, value = np.zeros((n * 4, n * 4)), np.ones((n * 4, n * 4))
    for i, (a, v) in enumerate(frames):
        r, c = divmod(i, 4)
        alpha[r * n:r * n + n, c * n:c * n + n] = np.clip(a, 0, 1) * mask
        value[r * n:r * n + n, c * n:c * n + n] = np.clip(v, 0, 1)
    save(name, alpha, value, 1024)


def lit(d, low, gain):
    """Volumen falso: la luz entra por arriba a la izquierda y se apaga dentro del humo."""
    shade = np.zeros_like(d)
    for k in range(1, 15):
        shade += np.roll(np.roll(d, 2 * k, 0), k, 1)
    gy, gx = np.gradient(d)
    return low + (1 - low) * np.exp(-shade * gain) + np.clip((gy + gx * 0.5) * 5, -0.3, 0.3)


def puff_slice(seed, lobes, reach, push, swirl, dense, low):
    """Una rebanada del humo: bocanada que se abre, se enrolla y se deshace en hebras."""
    n = 256
    f = Fluid(n, seed)
    x, y = (f.xx - n / 2) / n, (f.yy - n / 2) / n
    d = np.zeros((n, n))
    for _ in range(lobes):
        a, r = f.rng.uniform(0, 2 * np.pi), reach * f.rng.uniform(0, 1) ** 0.6
        cx, cy, s = r * np.cos(a), r * np.sin(a), f.rng.uniform(0.035, 0.075)
        g = np.exp(-(((x - cx) ** 2 + (y - cy) ** 2) / s ** 2) ** 1.5)
        d = np.maximum(d, g * f.rng.uniform(0.6, 1))
        b = f.rng.uniform(0, 2 * np.pi)
        f.u += g * (np.cos(a) * 0.6 + np.cos(b)) * push
        f.v += g * (np.sin(a) * 0.6 + np.sin(b)) * push
    d *= 0.35 + 1.3 * noise(n, 10, 5, seed)
    f.u += (noise(n, 9, 4, seed + 1) - 0.5) * push * 2.2
    f.v += (noise(n, 9, 4, seed + 2) - 0.5) * push * 2.2
    frames = []
    for i in range(16):
        t = i / 15
        for _ in range(5):
            (d,) = f.step([d], swirl, 0.97)
            grow = 0.025 * (1 - t) ** 2.4 + 0.0012  # la expansión va aparte: la proyección la quita
            d = f.sample(d, f.xx - x * n * grow, f.yy - y * n * grow)
            f.u, f.v = (f.sample(q, f.xx - x * n * grow, f.yy - y * n * grow) for q in (f.u, f.v))
        body = np.clip(d - 0.95 * t ** 1.3 * noise(n, 7, 5, seed + 5) ** 1.5, 0, 9)
        frames.append((1 - np.exp(-body * dense * (1 - 0.35 * t)), lit(d, low, 0.05)))
    return frames


def puff_sim(name, seed, layers, *shape):
    """Apila rebanadas independientes: da volumen que una sola simulación 2D no tiene."""
    slices = [puff_slice(seed + 11 * k, *shape) for k in range(layers)]
    frames = []
    for i in range(16):
        a, v = np.zeros((256, 256)), np.zeros((256, 256))
        for s in slices:
            sa, sv = s[i]
            v = v * (1 - sa) + sv * sa
            a = a * (1 - sa) + sa
        frames.append((a * (1 - (i / 15) ** 4), v / np.maximum(a, 1e-3)))
    sheet_from(name, frames, True)


def smoke_sheet(name):
    puff_sim(name, 51, 4, 16, 0.15, 0.9, 0.16, 1.1, 0.4)


def dust_sheet(name):
    puff_sim(name, 14, 3, 13, 0.14, 1.0, 0.12, 2.6, 0.36)


def fog_sheet(name):
    puff_sim(name, 3, 3, 14, 0.15, 0.6, 0.08, 0.7, 0.7)


def fire_sheet(name):
    """Llamas: ruido estirado que sube y se muerde los bordes; se despega de la base al morir."""
    n = 512
    x, y = grid(n)
    h = (y + 0.92) / 1.8                                             # 0 base, 1 punta
    big, mid, fine = noise(n, 3, 3, 80), noise(n, 6, 3, 81), noise(n, 11, 4, 82)

    def pick(f, u, v):
        return f[(np.mod(v, 1) * n).astype(int) % n, (np.mod(u, 1) * n).astype(int) % n]

    frames = []
    for i in range(16):
        t = i / 15 * 0.72
        rise = t * 1.15
        sway = (pick(big, x * 0.3 + 0.2, y * 0.35 - rise * 0.8) - 0.5) * 0.75 * np.clip(h, 0, 1)
        px = x + sway + (pick(mid, x * 0.4, y * 0.3 - rise) - 0.5) * 0.3 * np.clip(h + 0.1, 0, 1)
        tongues = pick(mid, px * 0.85, y * 0.16 - rise * 0.7)        # vertical: lenguas largas
        lick = pick(fine, px * 0.8, y * 0.24 - rise * 1.1)
        tall = 0.62 + 0.5 * np.clip(t * 3.2, 0, 1)
        width = 0.8 * (1 - np.clip(h / tall, 0, 1) ** 1.3) + 0.05
        core = 1 - np.abs(px) / width
        base = np.clip((t - 0.36) * 1.75, 0, 1.2)                    # la base se apaga y sube
        body = np.minimum(core * 0.9, 1) - np.clip(h / tall, 0, 2) * 0.75
        body += (tongues - 0.5) * 1.75 + (lick - 0.5) * 1.5 + 0.02
        body -= np.clip(base - h * 0.75, 0, 1) * 2.4 + 0.9 * t ** 2.5
        body = np.minimum(body, (h - 0.16 * np.abs(px) - 0.25 * (lick - 0.45)) * 5 + 0.1)  # base redondeada
        al = edge(body, 0.07)
        val = 0.3 + 0.32 * edge(body - 0.2, 0.09) + 0.38 * edge(body - 0.52, 0.16)
        frames.append(tuple(np.asarray(Image.fromarray((q * 255).astype(np.uint8)).resize((256, 256), Image.LANCZOS)) / 255 for q in (al, val)))
    sheet_from(name, frames)


def slash_sheet(name):
    """Media luna de pincel: entra en 3 cuadros y se deshace en hebras desde la cola."""
    n = 512
    x, y = grid(n)
    r, a = np.hypot(x, y + 0.12), np.arctan2(y + 0.12, x)
    u = np.clip((a + 0.35) / (np.pi + 0.7), 0, 1)              # 0 cabeza, 1 cola
    ok = ((a + 0.35) >= 0) | (a < -np.pi + 0.35)
    u = np.where(a < -np.pi + 0.35, np.clip((a + 2 * np.pi + 0.35) / (np.pi + 0.7), 0, 1), u)
    belly = np.sin(np.pi * np.clip(u, 0, 1) ** 0.62) ** 1.25
    outer, thick = 0.86, 0.3 * belly
    lane = np.clip((outer - r) / np.maximum(thick, 1e-3), 0, 1)  # 0 filo exterior, 1 interior
    inside = edge(outer - r, 0.006) * edge(thick - (outer - r), 0.012) * ok
    strands = noise(n, 26, 3, 91)[(lane * 0.62 * (n - 1)).astype(int), (u * 0.05 * n).astype(int)]
    grain = noise(n, 9, 5, 92)
    frames = []
    for i in range(16):
        t = i / 15
        head = np.clip(1 - (i + 1) / 3, 0, 1)                   # barrido de entrada
        sweep = edge(u - head, 0.05) if i < 2 else 1
        wear = 0.02 + 1.15 * np.clip((i - 2.5) / 12, 0, 1) ** 0.85
        keep = strands * 0.62 + grain * 0.3 + 0.32 * (1 - lane) - 0.42 * u - 0.12 * lane
        body = edge(keep + 0.36 - wear * 0.95, 0.05)
        al = (inside * sweep * body)
        val = 0.72 + 0.28 * edge(keep - wear * 0.6, 0.12)
        img = [np.asarray(Image.fromarray((np.clip(q, 0, 1) * 255).astype(np.uint8)).resize((256, 256), Image.LANCZOS)) / 255 for q in (al, val)]
        frames.append((img[0], img[1]))
    sheet_from(name, frames)


def burst_sheet(name):
    """Estallido: púas que salen disparadas y se vacían desde el centro."""
    n = 512
    x, y = grid(n)
    r, a = np.hypot(x, y), np.arctan2(y, x)
    rng = np.random.default_rng(27)
    rays = [(rng.uniform(-np.pi, np.pi), rng.uniform(0.45, 0.97), rng.uniform(0.018, 0.075), rng.uniform(0, 0.25)) for _ in range(58)]
    grain = noise(n, 10, 5, 28)
    frames = []
    for i in range(16):
        t = i / 15
        body = 0.34 * (1 - t) ** 3 - r - 1.4 * np.clip(t - 0.05, 0, 1)
        for ang, length, width, late in rays:
            k = 1 - (1 - np.clip((t + 0.22 - late * 0.3) * 1.9, 0, 1)) ** 3
            tip, tail = length * k, length * np.clip((t - 0.1 - late) * 1.75, 0, 1) ** 0.8
            if tip - tail < 0.02:
                continue
            p = x * np.cos(ang) + y * np.sin(ang)
            q = np.abs(-x * np.sin(ang) + y * np.cos(ang))
            s = np.clip((p - tail) / (tip - tail), 0, 1)
            w = width * (1 - 0.7 * t) * np.sin(np.pi * s ** 0.55) ** 0.9
            body = np.maximum(body, np.where((p > tail) & (p < tip), w - q, -1))
        al = edge(body - 0.035 * t * grain, 0.008)
        frames.append((np.asarray(Image.fromarray((al * 255).astype(np.uint8)).resize((256, 256), Image.LANCZOS)) / 255, np.ones((256, 256))))
    sheet_from(name, frames)


def small(q):
    return np.asarray(Image.fromarray((np.clip(q, 0, 1) * 255).astype(np.uint8)).resize((256, 256), Image.LANCZOS)) / 255


def ink_sheet(name):
    """Mancha de tinta: revienta en brazos con gota en la punta y se abre en agujeros."""
    n = 512
    x, y = grid(n)
    wob = noise(n, 4, 4, 141) - 0.5
    x, y = x + wob * 0.05, y + (noise(n, 4, 4, 142) - 0.5) * 0.05
    r = np.hypot(x, y)
    rng = np.random.default_rng(143)
    arms = [(rng.uniform(0, 2 * np.pi), 0.34 + 0.6 * rng.random() ** 1.7, rng.uniform(0.03, 0.13), rng.uniform(0.008, 0.04)) for _ in range(30)]
    drops = [(rng.uniform(0, 2 * np.pi), rng.uniform(0.45, 0.92), rng.uniform(0.008, 0.028)) for _ in range(46)]
    grain = noise(n, 7, 5, 144)
    frames = []
    for i in range(16):
        t = i / 15
        k = 1 - (1 - np.clip(t * 2.4 + 0.22, 0, 1)) ** 3
        f = 0.06 + 0.2 * k + wob * 0.6 - np.hypot(x * 0.86 + y * 0.3, y * 1.12)
        for ang, length, width, bead in arms:
            tip = length * k
            p, q = x * np.cos(ang) + y * np.sin(ang), np.abs(-x * np.sin(ang) + y * np.cos(ang))
            s = np.clip(p / tip, 0, 1)
            thin = width * (1.9 * (1 - s) ** 2 + 0.35) * (1 - 0.55 * t)
            f = np.maximum(f, np.where((p > 0) & (p < tip), thin - q, -1))
            f = np.maximum(f, bead * (1 - 0.4 * t) - np.hypot(p - tip, q))
        for ang, far, size in drops:
            d = far * (0.35 + 0.65 * k)
            f = np.maximum(f, size * (1 - 0.5 * t) - np.hypot(x - np.cos(ang) * d, y - np.sin(ang) * d))
        gone = 1.15 * np.clip((t - 0.2) / 0.8, 0, 1) ** 0.9
        al = edge(f, 0.007) * edge(grain + 0.5 * r + 0.1 - gone, 0.03)
        frames.append((small(al), small(0.55 + 0.45 * edge(0.02 - f, 0.012))))
    sheet_from(name, frames)


def crane_sheet(name):
    """Grulla de tinta de frente: alas arriba, aletazo y se deshace."""
    n = 512
    x, y = grid(n)
    grain, wob = noise(n, 9, 5, 151), noise(n, 5, 4, 152) - 0.5
    frames = []
    for i in range(16):
        t = i / 15
        beat = 1 - (1 - np.clip((i - 2) / 7, 0, 1)) ** 3
        lift = np.radians(62 - 74 * beat)
        dx, dy = x + wob * (0.02 + 0.12 * t * t), y + wob * 0.04
        f = 1 - np.hypot(dx / 0.1, (dy + 0.12) / 0.24)
        f = f * 0.1
        f = np.maximum(f, stroke(dx, dy, [(0, 0.04), (0.045, 0.2), (-0.03, 0.34), (0.01, 0.46), (0.05, 0.47)], [0.09, 0.05, 0.036, 0.034, 0.06]))
        f = np.maximum(f, stroke(dx, dy, [(0.05, 0.47), (0.2, 0.42)], [0.045, 0.002]))
        for s in (-0.03, 0.03):
            f = np.maximum(f, stroke(dx, dy, [(s, -0.3), (s * 1.8, -0.62), (s * 1.2, -0.92)], [0.026, 0.016, 0.004]))
        for side in (-1, 1):
            elbow = np.array([0.07 + 0.3 * np.cos(lift), 0.02 + 0.3 * np.sin(lift)])
            tipa = lift * 0.75 - 0.1
            wrist = elbow + 0.22 * np.array([np.cos(tipa), np.sin(tipa)])
            arm = [np.array([0.05, 0.0]), elbow, wrist]
            f = np.maximum(f, stroke(dx * side, dy, arm, [0.12, 0.1, 0.05]))
            for q in range(13):
                u = q / 12
                at = arm[0] + (elbow - arm[0]) * u * 2 if u < 0.5 else elbow + (wrist - elbow) * (u - 0.5) * 2
                ang = -1.75 + (tipa + 1.72) * u ** 1.5
                length = 0.2 + 0.24 * u ** 0.8
                end = at + length * np.array([np.cos(ang), np.sin(ang)])
                bend = (at + end) / 2 + 0.03 * np.array([-np.sin(ang), np.cos(ang)])
                f = np.maximum(f, stroke(dx * side, dy, [at, bend, end], [0.05, 0.062, 0.004]))
        gone = 1.2 * np.clip((t - 0.5) / 0.5, 0, 1)
        al = edge(f, 0.006) * edge(grain + 0.14 - gone, 0.04)
        frames.append((small(al), small(0.6 + 0.4 * edge(0.012 - f, 0.01))))
    sheet_from(name, frames)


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


def speed_lines(n):
    """Lineas de velocidad: cunas finas que nacen en el borde y mueren cerca del centro."""
    x, y = grid(n)
    r, a = np.hypot(x, y), np.arctan2(y, x)
    rng = np.random.default_rng(41)
    out = np.zeros((n, n))
    for _ in range(330):
        at, start = rng.uniform(-np.pi, np.pi), rng.uniform(0.2, 0.62)
        wide = rng.choice([0.004, 0.009, 0.022], p=[0.55, 0.33, 0.12]) * rng.uniform(0.6, 1.4)
        d = np.abs((a - at + np.pi) % (2 * np.pi) - np.pi)
        w = wide * np.clip((r - start) / 0.5, 0, 1) ** 0.8
        out = np.maximum(out, edge(w - d, 0.0025) * (r > start))
    return out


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
           "TX_Tear": tear, "TX_Ember": ember, "TX_Square": square, "TX_Streak": streak, "TX_ShockRing": shock_ring, "TX_WindArc": wind_arc, "TX_SpeedLines": speed_lines,
           "TX_Decal_Frost": decal_frost, "TX_Decal_Scorch": decal_scorch, "TX_Decal_Cut": decal_cut}
SHEETS = {"TX_Fog_4x4": fog_sheet, "TX_Dust_4x4": dust_sheet, "TX_Fire_4x4": fire_sheet, "TX_Smoke_4x4": smoke_sheet,
          "TX_Slash_4x4": slash_sheet, "TX_Burst_4x4": burst_sheet, "TX_Ink_4x4": ink_sheet, "TX_Crane_4x4": crane_sheet}


def make(name):
    if name in SINGLES:
        size = 1024 if name == "TX_SpeedLines" else 512  # va a pantalla completa
        out = SINGLES[name](size * SS)
        save(name, *(out if isinstance(out, tuple) else (out, None)), size)
    else:
        SHEETS[name](name)
    return name


def main():
    os.makedirs(OUT, exist_ok=True)
    names = sys.argv[1:] or [*SINGLES, *SHEETS]
    with multiprocessing.Pool(min(len(names), os.cpu_count() or 1)) as pool:
        done = pool.map(make, names, chunksize=1)
    print(len(done), "texturas en", os.path.normpath(OUT))


if __name__ == "__main__":
    main()
