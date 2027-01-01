"""Mejora el movimiento exportado sin tocar los tiempos.

Entra y sale Motor6D.Transform a 60 fps. En los cuadros activos de cada golpe la mano del arma
vuelve exactamente a donde estaba, así que el daño y los efectos siguen cuadrando.
Todo se calcula en studs y ejes de Roblox, relativo al HumanoidRootPart.

  python3 tools/blender/polish.py mot_R15.json     (solo mide: antes y después)
"""
import json
import sys

import numpy as np

FPS = 60
DT = 1 / FPS
FLOOR = -3.0

NAMES = {
    'R15': dict(hips='LowerTorso', chest='UpperTorso', head='Head',
                R=dict(arm=('RightUpperArm', 'RightLowerArm', 'RightHand'), leg=('RightUpperLeg', 'RightLowerLeg', 'RightFoot')),
                L=dict(arm=('LeftUpperArm', 'LeftLowerArm', 'LeftHand'), leg=('LeftUpperLeg', 'LeftLowerLeg', 'LeftFoot'))),
    'R6': dict(hips='Torso', chest='Torso', head='Head',
               R=dict(arm=('Right Arm',), leg=('Right Leg',)), L=dict(arm=('Left Arm',), leg=('Left Leg',))),
}
TWO_HANDS = ('Hacha', 'Lanza', 'Guadaña', 'Bate')
# Lo que mide cada arma desde la mano: hacia atrás y hasta la punta (studs).
SIZE = {'Espada': (0.95, 4.3), 'Daga': (0.95, 1.9), 'Hacha': (1.4, 3.3), 'Lanza': (2.4, 5.6), 'Guantes': (0.3, 0.9), 'Guadaña': (2.4, 5.1), 'Bate': (0.95, 3.8)}


# --- cuentas -------------------------------------------------------------------------------
def mat(c):
    """GetComponents de Roblox (x y z r00..r22) -> 4x4. Admite cualquier forma [..., 12]."""
    c = np.asarray(c, float)
    m = np.zeros(c.shape[:-1] + (4, 4))
    m[..., :3, 3] = c[..., :3]
    m[..., :3, :3] = c[..., 3:].reshape(c.shape[:-1] + (3, 3))
    m[..., 3, 3] = 1
    return m


def comps(m):
    return np.concatenate([m[..., :3, 3], m[..., :3, :3].reshape(m.shape[:-2] + (9,))], -1)


def inv(m):
    r = np.swapaxes(m[..., :3, :3], -1, -2)
    o = np.zeros_like(m)
    o[..., :3, :3] = r
    o[..., :3, 3] = -np.einsum('...ij,...j->...i', r, m[..., :3, 3])
    o[..., 3, 3] = 1
    return o


def expm(v):
    """Vector de giro -> matriz 3x3."""
    v = np.asarray(v, float)
    a = np.linalg.norm(v, axis=-1)[..., None, None]
    k = np.zeros(v.shape[:-1] + (3, 3))
    k[..., 0, 1], k[..., 0, 2], k[..., 1, 0] = -v[..., 2], v[..., 1], v[..., 2]
    k[..., 1, 2], k[..., 2, 0], k[..., 2, 1] = -v[..., 0], -v[..., 1], v[..., 0]
    small = a < 1e-8
    a = np.where(small, 1, a)
    s = np.where(small, 1, np.sin(a) / a)
    c = np.where(small, 0.5, (1 - np.cos(a)) / a ** 2)
    return np.eye(3) + s * k + c * (k @ k)


def quat(r):
    """Matriz 3x3 -> cuaternión w x y z, sin saltos de signo a lo largo del primer eje."""
    m = r
    t = np.stack([1 + m[..., 0, 0] + m[..., 1, 1] + m[..., 2, 2], 1 + m[..., 0, 0] - m[..., 1, 1] - m[..., 2, 2],
                  1 - m[..., 0, 0] + m[..., 1, 1] - m[..., 2, 2], 1 - m[..., 0, 0] - m[..., 1, 1] + m[..., 2, 2]], -1)
    a, b, c = m[..., 2, 1] - m[..., 1, 2], m[..., 0, 2] - m[..., 2, 0], m[..., 1, 0] - m[..., 0, 1]
    d, e, f = m[..., 1, 0] + m[..., 0, 1], m[..., 0, 2] + m[..., 2, 0], m[..., 2, 1] + m[..., 1, 2]
    options = np.stack([np.stack([t[..., 0], a, b, c], -1), np.stack([a, t[..., 1], d, e], -1),
                        np.stack([b, d, t[..., 2], f], -1), np.stack([c, e, f, t[..., 3]], -1)], -2)
    best = np.argmax(t, -1)
    q = np.take_along_axis(options, best[..., None, None], -2)[..., 0, :]
    q /= np.linalg.norm(q, axis=-1, keepdims=True)
    if q.ndim == 2 and len(q) > 1:
        flips = np.sign(np.einsum('ij,ij->i', q[1:], q[:-1]))
        flips[flips == 0] = 1
        q[1:] *= np.cumprod(flips)[:, None]
    return q


def unquat(q):
    q = q / np.linalg.norm(q, axis=-1, keepdims=True)
    w, x, y, z = np.moveaxis(q, -1, 0)
    return np.stack([1 - 2 * (y * y + z * z), 2 * (x * y - w * z), 2 * (x * z + w * y),
                     2 * (x * y + w * z), 1 - 2 * (x * x + z * z), 2 * (y * z - w * x),
                     2 * (x * z - w * y), 2 * (y * z + w * x), 1 - 2 * (x * x + y * y)], -1).reshape(q.shape[:-1] + (3, 3))


def logm(r):
    q = quat(r[None])[0] if r.ndim == 2 else quat(r)
    q = np.where(q[..., :1] < 0, -q, q)
    s = np.linalg.norm(q[..., 1:], axis=-1, keepdims=True)
    return q[..., 1:] * np.where(s < 1e-8, 2, 2 * np.arctan2(s, q[..., :1]) / np.where(s < 1e-8, 1, s))


def mix(a, b, w):
    """De a hacia b, cuadro a cuadro, por el camino corto."""
    w = np.broadcast_to(np.asarray(w, float), a.shape[:-2])
    o = a.copy()
    step = logm(np.swapaxes(a[..., :3, :3], -1, -2) @ b[..., :3, :3])
    o[..., :3, :3] = a[..., :3, :3] @ expm(step * w[..., None])
    o[..., :3, 3] = a[..., :3, 3] + (b[..., :3, 3] - a[..., :3, 3]) * w[..., None]
    return o


def swing(a, b):
    """Giro más corto que lleva la dirección a hasta la b."""
    a = a / np.maximum(np.linalg.norm(a, axis=-1, keepdims=True), 1e-9)
    b = b / np.maximum(np.linalg.norm(b, axis=-1, keepdims=True), 1e-9)
    axis = np.cross(a, b)
    s = np.linalg.norm(axis, axis=-1, keepdims=True)
    angle = np.arctan2(s, np.einsum('...i,...i->...', a, b)[..., None])
    return expm(axis / np.maximum(s, 1e-9) * angle)


def smooth(x, sigma):
    """Gaussiana a lo largo del tiempo; en los bordes se conserva el valor."""
    if len(x) < 3 or sigma <= 0:
        return x.copy()
    n = int(np.ceil(sigma * 3))
    k = np.exp(-0.5 * (np.arange(-n, n + 1) / sigma) ** 2)
    k /= k.sum()
    flat = x.reshape(len(x), -1)
    pad = np.concatenate([2 * flat[:1] - flat[np.minimum(np.arange(n, 0, -1), len(x) - 1)], flat,
                          2 * flat[-1:] - flat[np.maximum(len(x) - 1 - np.arange(1, n + 1), 0)]])
    return np.stack([np.convolve(pad[:, i], k, 'valid') for i in range(flat.shape[1])], -1).reshape(x.shape)


def step(x, a, b):
    s = np.clip((np.asarray(x, float) - a) / (b - a), 0, 1)
    return s * s * (3 - 2 * s)


# --- cuerpo --------------------------------------------------------------------------------
class Body:
    def __init__(self, data):
        self.kind = data['rig']
        self.names = NAMES[self.kind]
        todo, known = list(data['joints']), {'HumanoidRootPart'}
        self.joints = []
        while todo:  # padres antes que hijos
            j = next(j for j in todo if j['parent'] in known)
            todo.remove(j)
            known.add(j['part'])
            self.joints.append(dict(j, c0=mat(j['c0']), c1=mat(j['c1']), size=np.array(j['size'], float), index=data['joints'].index(j)))
        self.of = {j['part']: j for j in self.joints}

    def fk(self, moves):
        n = len(next(iter(moves.values())))
        world = {'HumanoidRootPart': np.broadcast_to(np.eye(4), (n, 4, 4))}
        for j in self.joints:
            world[j['part']] = world[j['parent']] @ j['c0'] @ moves[j['part']] @ inv(j['c1'])
        return world

    def pivot(self, world, part):
        j = self.of[part]
        return (world[j['parent']] @ j['c0'])[..., :3, 3]

    def place(self, moves, world, part, target):
        """Pone una pieza en un CFrame del mundo y devuelve el mundo recalculado."""
        j = self.of[part]
        moves[part] = inv(world[j['parent']] @ j['c0']) @ target @ j['c1']
        return self.fk(moves)

    def corners(self, world, part):
        s = self.of[part]['size'] / 2
        grid = np.array([[x, y, z] for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)]) * s
        return np.einsum('fij,kj->fki', world[part][:, :3, :3], grid) + world[part][:, None, :3, 3]

    def low(self, world, parts=None):
        return np.min([self.corners(world, p)[..., 1].min(1) for p in parts or [j['part'] for j in self.joints]], 0)

    def turn(self, moves, world, part, v):
        """Gira una pieza (y lo que cuelga) alrededor de su articulación, en ejes del mundo."""
        at = self.pivot(world, part) if part != self.names['hips'] else world[part][:, :3, 3]
        target = world[part].copy()
        r = expm(v)
        target[:, :3, :3] = r @ target[:, :3, :3]
        target[:, :3, 3] = at + np.einsum('fij,fj->fi', r, world[part][:, :3, 3] - at)
        return self.place(moves, world, part, target)

    def reach(self, moves, world, chain, goal, weight):
        """Lleva el extremo de un brazo o pierna hasta goal doblando lo mínimo. R6: gira y encoge."""
        end = chain[-1]
        want = mix(world[end], goal, weight)
        if len(chain) == 1:
            return self.place(moves, world, end, want)
        upper, lower = chain[0], chain[1]
        a = self.pivot(world, upper)
        b, c = self.pivot(world, lower), self.pivot(world, end)
        joint = self.of[end]
        t = (want @ joint['c1'])[:, :3, 3]
        la, lb = np.linalg.norm(b - a, axis=1), np.linalg.norm(c - b, axis=1)
        d = t - a
        far = np.linalg.norm(d, axis=1)
        reach = np.clip(far, np.abs(la - lb) + 0.05, (la + lb) * 0.999)
        u = d / np.maximum(far, 1e-6)[:, None]
        side = (b - a) - np.einsum('fi,fi->f', b - a, u)[:, None] * u  # el codo se queda del lado en que estaba
        side /= np.maximum(np.linalg.norm(side, axis=1), 1e-6)[:, None]
        along = (la ** 2 + reach ** 2 - lb ** 2) / (2 * reach)
        out = np.sqrt(np.maximum(la ** 2 - along ** 2, 0))
        knee = a + u * along[:, None] + side * out[:, None]
        for part, was, now in ((upper, b - a, knee - a), (lower, None, a + u * reach[:, None] - knee)):
            if was is None:
                was = self.pivot(world, end) - self.pivot(world, lower)
            target = world[part].copy()
            r = swing(was, now)
            at = self.pivot(world, part)
            target[:, :3, :3] = r @ target[:, :3, :3]
            target[:, :3, 3] = at + np.einsum('fij,fj->fi', r, world[part][:, :3, 3] - at)
            world = self.place(moves, world, part, target)
        # la mano o el pie conserva su orientación; el punto de giro es el que ha llegado
        last = want.copy()
        last[:, :3, 3] += self.pivot(world, end) - t
        return self.place(moves, world, end, last)


def shaft(body, world, name, count=15):
    """Puntos del arma en el mundo, de atrás a la punta, y su distancia a la mano."""
    hand = world[body.names['R']['arm'][-1]]
    back, tip = SIZE[name]
    s = np.linspace(-back, tip, count)
    grip = np.array([0, 0 if body.kind == 'R15' else -0.9, 0])
    local = grip + np.outer(s, [0, 0, -1])
    return np.einsum('fij,kj->fki', hand[:, :3, :3], local) + hand[:, None, :3, 3], s


def depth(body, world, name, margin=0.0):
    """Cuánto se mete el arma en el tronco: [cuadros, puntos] y el punto en ejes del pecho."""
    chest = world[body.names['chest']]
    half = body.of[body.names['chest']]['size'] / 2 + margin
    points, s = shaft(body, world, name)
    local = np.einsum('fji,fkj->fki', chest[:, :3, :3], points - chest[:, None, :3, 3])
    inside = (half - np.abs(local)).min(-1)
    return np.maximum(inside, 0), local, half, s


def clear(body, clip, moves, world, lock):
    """Aparta mano y mango del pecho. La punta, que es la que pega, se queda en su sitio."""
    name, arm = clip['weapon'], body.names['R']['arm']
    r15 = body.kind == 'R15'
    tip = SIZE[name][1]
    for _ in range(5):
        deep, local, half, s = depth(body, world, name, 0.16)
        if deep.max() < 0.02:
            break
        # Tres salidas: por delante, por la derecha o por la izquierda. La lanza va por la derecha.
        ways = np.stack([half[2] + local[..., 2], half[0] - local[..., 0], half[0] + local[..., 0]], -1)
        cost = np.where(deep[..., None] > 0, ways, 0).max(1)
        cost = cost * (np.array([1.6, 0.4, 3]) if name == 'Lanza' else np.array([1, 1, 1.3]))
        if name == 'Lanza' and r15:  # apartarla a lo largo de sí misma no sirve de nada
            along = local[:, -1] - local[:, 0]
            along = np.abs(along / np.linalg.norm(along, axis=1, keepdims=True))
            cost = cost / np.maximum(1 - along[:, [2, 0, 0]] ** 2, 0.05)
        pick = smooth(np.eye(3)[cost.argmin(1)] * (deep.max(1) > 0)[:, None], 2)
        pick /= np.maximum(pick.sum(1, keepdims=True), 1e-6)
        need = np.where(deep[..., None] > 0, ways / (1 - s / tip)[None, :, None].clip(0.35), 0).max(1)
        move = np.stack([pick[:, 1] * need[:, 1] - pick[:, 2] * need[:, 2], np.zeros(len(pick)), -pick[:, 0] * need[:, 0]], -1)
        spread = np.max([np.roll(np.pad(np.abs(move), ((4, 4), (0, 0))), k, 0)[4:-4] for k in range(-3, 4)], 0)
        sign = np.sign(smooth(move, 3))
        move = smooth(spread * sign, 1.6) * 0.8
        push = np.einsum('fij,fj->fi', world[body.names['chest']][:, :3, :3], move)
        hand = world[arm[-1]]
        if r15:
            blade = -hand[:, :3, 2]
            goal = hand.copy()
            goal[:, :3, 3] += push
            goal[:, :3, :3] = swing(blade, blade * tip - push) @ hand[:, :3, :3]
            world = body.reach(moves, world, arm, goal, 1.0)
        else:  # el arma va fija al brazo: solo se puede girar el hombro
            at = body.pivot(world, arm[0])
            grip = (hand @ np.array([0, -0.9, 0, 1]))[:, :3]
            turn = logm(swing(grip - at, grip + push - at)) * (1 - lock)[:, None]  # en el golpe manda el arco
            world = body.turn(moves, world, arm[0], turn * np.minimum(1, 0.16 / np.maximum(np.linalg.norm(turn, axis=1), 1e-6))[:, None])
    return world


# --- mejora --------------------------------------------------------------------------------
def spring(force, hz, damp, most):
    """Masa colgada de un muelle: se queda atrás y luego se pasa. Devuelve giros acotados."""
    k = (2 * np.pi * hz) ** 2
    c = 2 * damp * 2 * np.pi * hz
    x, v, out = np.zeros(3), np.zeros(3), np.zeros_like(force)
    for i, f in enumerate(force):
        for _ in range(4):
            v = v + (f - k * x - c * v) * DT / 4
            x = x + v * DT / 4
        out[i] = x
    size = np.linalg.norm(out, axis=1, keepdims=True)
    return out * most * np.tanh(size / most) / np.maximum(size, 1e-9)


def spans(flags):
    edge = np.diff(np.concatenate([[0], flags.astype(int), [0]]))
    return list(zip(np.where(edge == 1)[0], np.where(edge == -1)[0]))


def later(m, delay):
    """El mismo gesto, `delay` cuadros después (puede variar con el tiempo)."""
    n = len(m)
    at = np.clip(np.arange(n) - delay, 0, n - 1)
    i = np.minimum(at.astype(int), n - 2)
    return mix(m[i], m[i + 1], at - i)


def locks(clip, n):
    """1 en los cuadros activos de cada golpe; sube y baja en 3 cuadros."""
    t = np.arange(n) * DT
    w = np.zeros(n)
    for a, b in clip['active'] or [(h - DT, h + DT) for h in clip['hits']]:
        w = np.maximum(w, step(t, a - 4 * DT, a - DT) * (1 - step(t, b + DT, b + 4 * DT)))
    return w


def improve(body, clip, moves, first=0):
    """Un tramo sin cortes de cámara. moves: {pieza: [cuadros, 4, 4]}."""
    N = body.names
    n = len(moves[N['hips']])
    if n < 6:
        return moves
    r15 = body.kind == 'R15'
    t = np.arange(n) * DT + first * DT
    src = {k: v.copy() for k, v in moves.items()}
    before = body.fk(src)
    victim = bool(clip.get('victim')) or clip['kind'] == 'extra'
    lock = locks(clip, first + n)[first:] if not victim else np.zeros(n)
    edge = step(np.arange(n), 0, 7) * step(n - 1 - np.arange(n), 0, 10)  # empieza y acaba como estaba

    # 1. Curvas limpias: fuera del golpe se quita el temblor de alta frecuencia.
    for part in moves:
        q = unquat(smooth(quat(src[part][:, :3, :3]), 1.5))
        soft = src[part].copy()
        soft[:, :3, :3] = q
        soft[:, :3, 3] = smooth(src[part][:, :3, 3], 1.2)
        moves[part] = mix(src[part], soft, (1 - lock) * edge)

    # 2. Muñecas y antebrazos llegan un poco tarde; en el golpe ya han llegado.
    for side, much in (('L', 2.2), ('R', 1.2)):
        chain = N[side]['arm']
        for k, part in enumerate(chain[1:], 1):
            moves[part] = later(moves[part], much * k / 2 * (1 - lock) * edge)
    world = body.fk(moves)

    # 3. Peso: tras cada impacto la cadera cede y se recupera, con los pies clavados.
    feet = [N[s]['leg'][-1] for s in 'RL']
    sole = np.stack([body.low(before, [f]) - FLOOR for f in feet])
    ground = 1 - step(sole.min(0), 0.08, 0.5)
    drop = np.zeros(n)
    events = [(at, 0.17) for at in ([w[1] for w in clip['active']] or clip['hits'])]
    if clip['kind'] in ('golpe', 'combo') and events and not victim and (clip['kind'] == 'combo' or clip['name'].endswith('4')):
        events[-1] = (events[-1][0], 0.3)
    for i in range(1, len(events)):  # en una ráfaga el cuerpo no bota con cada golpe
        if events[i][0] - events[i - 1][0] < 0.25:
            events[i] = (events[i][0], 0.04)
    fall = np.diff(sole.min(0), prepend=sole.min(0)[:1]) / DT
    air = 0
    for i in range(n):  # caídas de un salto
        if sole[:, i].min() > 0.5:
            air += 1
        elif sole[:, i].min() < 0.12:
            if air > 4:
                events.append((t[i], np.clip(-fall[max(i - 3, 0):i + 1].min() * 0.012, 0.12, 0.42)))
            air = 0
    for at, much in events:
        s = np.maximum(t - at, 0) / 0.075
        drop -= much * s * np.exp(1 - s) * np.cos(np.minimum(s * 0.55, np.pi))
    drop = np.clip(drop, -0.45, 0.1) * ground * edge

    # 4. Respira: nadie se queda congelado en una pausa.
    speed = np.zeros(n)
    for part in (N['hips'], N['chest'], N['R']['arm'][-1]):
        p = before[part][:, :3, 3]
        speed += np.linalg.norm(np.gradient(p, DT, axis=0), axis=1)
    calm = smooth(np.exp(-(speed / 4) ** 2), 6) * edge * (1 - lock)
    lying = 1 - step(np.abs(before[N['chest']][:, 1, 1]), 0.35, 0.7)
    breath = np.sin(2 * np.pi * 0.55 * t) * calm
    root = world[N['hips']].copy()
    root[:, 1, 3] += drop + breath * 0.03 * (1 - lying)
    root[:, 0, 3] += np.sin(2 * np.pi * 0.31 * t + 1) * calm * 0.035 * (1 - lying)
    world = body.place(moves, world, N['hips'], root)
    wide = world[N['chest']][:, :3, 0]
    if r15:
        world = body.turn(moves, world, N['chest'], wide * (breath * 0.03)[:, None] - wide * (np.maximum(-drop, 0) * 0.35)[:, None])

    # 5. Cabeza y brazos tienen masa: se quedan atrás cuando el pecho arranca y se pasan cuando frena.
    chest = before[N['chest']]
    spin = np.zeros((n, 3))
    spin[1:] = logm(chest[1:, :3, :3] @ np.swapaxes(chest[:-1, :3, :3], 1, 2)) / DT
    spin = smooth(spin, 1.5)
    push = smooth(np.gradient(spin, DT, axis=0), 1)
    shove = smooth(np.gradient(np.gradient(smooth(chest[:, :3, 3], 2), DT, axis=0), DT, axis=0), 1.5)
    shove = shove * np.minimum(1, 220 / np.maximum(np.linalg.norm(shove, axis=1), 1e-6))[:, None]
    heavy = clip.get('weapon') in TWO_HANDS
    for part, gain, pull, hz, most, w in (
            (N['head'], 0.22, 0.25, 3.0, 0.17, 1.0),
            (N['L']['arm'][0], 0.4, 0.8, 2.4, 0.42, 0.0 if heavy else 1.0),
            (N['R']['arm'][0], 0.2, 0.35, 3.2, 0.16, 1.0 if victim or not clip.get('weapon') else 0.6)):
        hang = world[part][:, :3, 3] - body.pivot(world, part)
        hang /= np.maximum(np.linalg.norm(hang, axis=1), 1e-6)[:, None]
        x = spring(-gain * push - pull * np.cross(hang, shove), hz, 0.42, most)
        free = edge * w * (1 - lock if part != N['L']['arm'][0] else 1)
        world = body.turn(moves, world, part, x * free[:, None])
        if r15 and part == N['L']['arm'][0]:  # y el codo, más tarde aún
            elbow = N['L']['arm'][1]
            axis = world[elbow][:, :3, 0]
            bend = np.einsum('fi,fi->f', spring(-0.35 * push, 2.8, 0.4, 0.4), axis)
            now = logm(moves[elbow][:, :3, :3])[:, 0]
            bend = np.maximum(bend, -np.maximum(now, 0) * 0.8)  # sin doblar al revés
            world = body.turn(moves, world, elbow, axis * (bend * free)[:, None])

    # 6. Pies: el apoyado no se mueve ni un pelo; al dar un paso despega el talón y cae de talón.
    for side in 'RL':
        chain, foot = N[side]['leg'], N[side]['leg'][-1]
        goal = before[foot].copy()
        point = np.array([0, -body.of[foot]['size'][1] / 2, 0, 1])
        at = (goal @ point)[:, :3]
        high = body.low(before, [foot]) - FLOOR
        flat = np.gradient(at, DT, axis=0)
        still = (high < 0.12) & (np.linalg.norm(flat[:, [0, 2]], axis=1) < 3.5)
        shift = np.zeros((n, 3))
        for a, b in spans(still):
            if b - a < 5:
                continue
            # Si el tramo toca el principio o el final, manda esa postura: ahí se enlaza con otra animación.
            spot = at[-1] if b == n else at[0] if a == 0 else np.median(at[a:b], 0)
            where = spot - at[a:b]
            if np.linalg.norm(where[:, [0, 2]], axis=1).max() > 0.7:  # de verdad se desplaza
                continue
            shift[a:b, 0], shift[a:b, 2] = where[:, 0], where[:, 2]
            for i in range(1, 5):  # entra y sale sin tirón
                f = 1 - step(i, 0, 5)
                if a - i >= 0 and not still[a - i]:
                    shift[a - i] = shift[a] * f
                if b - 1 + i < n and not still[b - 1 + i]:
                    shift[b - 1 + i] = shift[b - 1] * f
        goal[:, :3, 3] += shift
        near = 1 - step(high, 0.5, 1.1)
        up = before[foot][:, 1, 1]
        if r15:
            lift = smooth(np.gradient(high, DT), 1.5)
            travel = step(np.linalg.norm(flat[:, [0, 2]], axis=1), 1.5, 7)
            roll = np.clip(-lift * 0.085, -0.6, 0.4) * travel * near * step(up, 0.6, 0.9) * edge
            goal[:, :3, :3] = expm(goal[:, :3, 0] * roll[:, None]) @ goal[:, :3, :3]
        deep = np.maximum(np.maximum(high, 0) + FLOOR - body.low({foot: goal}, [foot]), 0)  # la suela pisa, no atraviesa
        goal[:, 1, 3] += smooth(deep, 1) if deep.max() > 0 else 0
        world = body.reach(moves, world, chain, goal, np.maximum(near * step(up, 0.3, 0.7), 0))

    # 7. Nada se hunde más que antes.
    for spread in (2, 1, 0):  # la última pasada es exacta
        sunk = np.maximum(FLOOR - body.low(world), 0)
        if sunk.max() < 0.02:
            break
        around = np.max([np.roll(np.pad(sunk, 2), k)[2:-2] for k in range(-spread, spread + 1)], 0)
        root = world[N['hips']].copy()
        root[:, 1, 3] += np.maximum(smooth(around, spread / 2), 0)
        world = body.place(moves, world, N['hips'], root)

    # 8. El arma corta exactamente por donde cortaba, y la segunda mano no la suelta.
    right = N['R']['arm']
    if not victim:
        world = body.reach(moves, world, right, before[right[-1]], lock)
        if clip.get('weapon'):
            world = clear(body, clip, moves, world, lock)
        if heavy:
            left = N['L']['arm']
            held = inv(before[right[-1]]) @ before[left[-1]]
            # Solo donde de verdad agarra el mango: cerca de la línea del arma.
            tip = held[:, :3, 3] if r15 else (held @ np.array([0, -1, 0, 1]))[:, :3] + np.array([0, 1, 0])
            away = np.hypot(tip[:, 0], tip[:, 1])
            hold = smooth(1 - step(away, 0.45, 1.1), 2)
            world = body.reach(moves, world, left, world[right[-1]] @ held, np.clip(hold, 0, 1))
    return moves


def cut_frames(clip, n, moves=None, hips=None):
    marks = {0, n}
    for c in clip['cuts']:
        marks.add(int(np.clip(np.ceil(c * FPS - 1e-6), 0, n)))
    if moves is not None:  # un salto que no se declara también corta
        jump = np.linalg.norm(np.diff(moves[hips][:, :3, 3], axis=0), axis=1)
        marks.update((np.where(jump > 7)[0] + 1).tolist())
    return sorted(marks)


def load(path):
    with open(path) as f:
        data = json.load(f)
    body = Body(data)
    return data, body


def moves_of(body, clip):
    all_ = mat(clip['frames'])
    return {j['part']: all_[:, j['index']] for j in body.joints}


def sculpted(clip):
    """Golpes, reacciones y ultis se animan en Strikes, Moves y Forms: aquí llegan terminados y no se tocan."""
    return clip['kind'] in ('golpe', 'combo') or clip['name'].startswith(('Reaccion', 'Ulti_', 'UL_'))


def run(body, clip):
    """Devuelve (antes, después) como {pieza: Transform}."""
    src = moves_of(body, clip)
    n = len(clip['frames'])
    marks = cut_frames(clip, n, src, body.names['hips'])
    out = {k: v.copy() for k, v in src.items()}
    if sculpted(clip):
        return src, out
    for a, b in zip(marks, marks[1:]):
        part = improve(body, clip, {k: v[a:b].copy() for k, v in src.items()}, a)
        for k in out:
            out[k][a:b] = part[k]
    return src, out


# --- medidas -------------------------------------------------------------------------------
def measure(body, clip, src, new):
    N = body.names
    n = len(clip['frames'])
    marks = cut_frames(clip, n, src, N['hips'])
    a, b = body.fk(src), body.fk(new)
    lock = locks(clip, n) if not clip.get('victim') and clip['kind'] != 'extra' else np.zeros(n)
    hand = N['R']['arm'][-1]
    on = lock > 0.999
    if clip.get('weapon'):  # en los golpes cuenta la punta
        pa, pb = shaft(body, a, clip['weapon'])[0], shaft(body, b, clip['weapon'])[0]
        tipoff = np.linalg.norm(pa[:, -1] - pb[:, -1], axis=1)
        cross = [int((depth(body, w, clip['weapon'])[0].max(1) > 0.12).sum()) for w in (a, b)]
    else:
        tipoff, cross = np.linalg.norm(a[hand][:, :3, 3] - b[hand][:, :3, 3], axis=1), [0, 0]
    res = {'clava': cross, 'golpe': float(tipoff[on].max()) if on.any() else 0.0}
    inside = np.ones(n, bool)
    for m in marks:
        inside[max(m - 1, 0):m + 3] = False
    for tag, w in (('antes', a), ('despues', b)):
        jerk, skid, frozen = [], 0.0, 0
        for j in body.joints:
            r = w[j['part']][:, :3, :3]
            om = logm(r[1:] @ np.swapaxes(r[:-1], 1, 2)) / DT
            jk = np.linalg.norm(np.diff(om, 2, axis=0), axis=1) / DT ** 2
            jerk.append(jk[inside[3:]])
        for side in 'RL':
            foot = N[side]['leg'][-1]
            at = (w[foot] @ np.array([0, -body.of[foot]['size'][1] / 2, 0, 1]))[:, :3]
            v = np.linalg.norm(np.diff(at[:, [0, 2]], axis=0), axis=1)
            high = body.low(w, [foot]) - FLOOR
            down = (high[1:] < 0.06) & (high[:-1] < 0.06) & (v < 0.06) & inside[1:]
            skid += v[down].sum()
        moved = np.linalg.norm(np.diff(np.stack([w[p][:, :3, 3] for p in (N['chest'], N['head'])], 1), axis=0), axis=2).max(1)
        res[tag] = dict(jerk=float(np.mean(np.concatenate(jerk))), skid=float(skid), quieto=int((moved < 0.0004).sum()),
                        suelo=float((body.low(w) - FLOOR).min()),
                        salto=float(np.linalg.norm(np.diff(w[N['chest']][:, :3, 3], axis=0), axis=1)[inside[1:]].max()))
    res['final'] = float(max(np.abs(a[p][-1] - b[p][-1]).max() for p in a))
    return res


if __name__ == '__main__':
    data, body = load(sys.argv[1])
    total = []
    for clip in data['clips']:
        src, new = run(body, clip)
        m = measure(body, clip, src, new)
        total.append(m)
        x, y = m['antes'], m['despues']
        print(f"{clip['name']:<22} golpe {m['golpe']:.3f}  sacudida {x['jerk']:7.0f} > {y['jerk']:7.0f}  patina {x['skid']:.2f} > {y['skid']:.2f}  "
              f"clava {m['clava'][0]:3d} > {m['clava'][1]:3d}  congelado {x['quieto']:3d} > {y['quieto']:3d}  suelo {x['suelo']:.2f} > {y['suelo']:.2f}  salto {x['salto']:.2f} > {y['salto']:.2f}  fin {m['final']:.3f}")
    bad = []
    for clip, m in zip(data['clips'], total):
        x, y = m['antes'], m['despues']
        # En el combo la punta manda; en R15 puede correrse un poco al apartar el mango del pecho.
        most = 0.05 if body.kind == 'R6' else 1.5 if clip.get('weapon') == 'Lanza' else 0.6
        if clip['kind'] in ('golpe', 'combo') and m['golpe'] > most:
            bad.append(f"{clip['name']}: la punta se va {m['golpe']:.2f} studs en el golpe")
        if y['skid'] > x['skid'] + 0.15:
            bad.append(f"{clip['name']}: patina más que antes")
        if y['suelo'] < (-0.45 if sculpted(clip) else min(-0.12, x['suelo'] * 0.5)):  # un puño contra el suelo sí entra un poco
            bad.append(f"{clip['name']}: se hunde {-y['suelo']:.2f} studs")
        if m['final'] > max(0.2, -x['suelo'] + 0.05):  # si el pie estaba enterrado, ha tenido que subir
            bad.append(f"{clip['name']}: no acaba en la postura de siempre ({m['final']:.2f})")
        if not np.isfinite([y['jerk'], y['salto'], m['golpe']]).all():
            bad.append(f"{clip['name']}: hay valores rotos")
    print('clava', sum(m['clava'][0] for m in total), '>', sum(m['clava'][1] for m in total))
    for key in ('jerk', 'skid', 'quieto'):
        print(key, round(sum(m['antes'][key] for m in total), 1), '>', round(sum(m['despues'][key] for m in total), 1))
    print('\n'.join(bad) or 'Todo en verde')
    sys.exit(1 if bad else 0)
