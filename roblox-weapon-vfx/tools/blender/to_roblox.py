"""Lee las acciones de un .blend (también las que hayas retocado) y las deja listas para pack.luau.

  python3 tools/blender/to_roblox.py CombatVFX_R15.blend salida.json
"""
import json
import os
import sys

import bpy
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import polish  # noqa: E402

FPS = 60
X = np.array([[1, 0, 0, 0], [0, 0, -1, 0], [0, 1, 0, 0], [0, 0, 0, 1.0]])
TURN, MOVE = 0.012, 0.012  # radianes y studs que se puede apartar entre dos claves


def curves(action):
    for layer in action.layers:
        for strip in layer.strips:
            for bag in strip.channelbags:
                yield from bag.fcurves


CHAIN = 0.12, 0.09  # lo mismo para los eslabones de las cadenas


def frames(part_values, n, cuts, must, turn=TURN, move=MOVE):
    """Claves comunes a todo el cuerpo: Roblox interpola en línea recta entre ellas."""
    quats = np.stack([q for q, _ in part_values], 1)
    moves = np.stack([m for _, m in part_values], 1)
    keys = sorted({0, n - 1} | must | set(cuts) | {c - 1 for c in cuts if c > 0})
    x = np.arange(n)
    while True:
        k = np.array(keys)
        i = np.clip(np.searchsorted(k, x, 'right') - 1, 0, len(k) - 2)
        a, b = k[i], k[i + 1]
        s = ((x - a) / (b - a))[:, None, None]
        side = np.where((quats[a] * quats[b]).sum(2, keepdims=True) < 0, -1, 1)  # Roblox va siempre por el lado corto
        q = quats[a] * (1 - s) + quats[b] * side * s
        q /= np.maximum(np.linalg.norm(q, axis=2, keepdims=True), 1e-9)
        spin = 2 * np.arccos(np.clip(np.abs((q * quats).sum(2)), 0, 1)).max(1)
        far = np.linalg.norm(moves[a] * (1 - s) + moves[b] * s - moves, axis=2).max(1)
        off = np.maximum(spin / turn, far / move)
        new = {int(k[j] + off[k[j]:k[j + 1] + 1].argmax()) for j in range(len(k) - 1) if off[k[j]:k[j + 1] + 1].max() > 1}
        if not new - set(keys):
            return keys
        keys = sorted(set(keys) | new)


def main(source, target):
    bpy.ops.wm.open_mainfile(filepath=os.path.abspath(source))
    info = json.loads(bpy.data.texts['articulaciones.json'].as_string())
    joints = info['joints']
    rest = {'HumanoidRootPart': np.eye(4)}
    turn = {}
    bones = bpy.data.objects['Atacante'].data.bones
    for j in joints:
        frame = rest[j['parent']] @ np.array(j['c0'])
        rest[j['part']] = frame @ np.linalg.inv(np.array(j['c1']))
        turn[j['part']] = np.linalg.inv(X @ frame) @ np.array(bones[j['part']].matrix_local)
    out = {'rig': info['rig'], 'fps': FPS, 'joints': [{k: j[k] for k in ('name', 'parent', 'part')} for j in joints], 'clips': []}
    for act in bpy.data.actions:
        n = int(round(act.frame_end)) + 1
        data = {}
        cuts = set()
        for fc in curves(act):
            if fc.data_path.startswith('pose.bones'):
                bone, path = fc.data_path.split('"')[1], fc.data_path.rsplit('.', 1)[1]
                data[bone, path, fc.array_index] = np.array([fc.evaluate(f) for f in range(n)])
                if bone != 'HumanoidRootPart':
                    points = fc.keyframe_points
                    cuts |= {int(round(points[i + 1].co.x)) for i in range(len(points) - 1) if points[i].interpolation == 'CONSTANT'}
        moves, parts = [], []
        ropes = sorted({b for b, _, _ in data if b.startswith('Cadena')})
        for p in ropes:
            turn[p] = np.linalg.inv(X) @ np.array(bones[p].matrix_local)
        for p in [j['part'] for j in joints] + ropes:
            q = np.stack([data.get((p, 'rotation_quaternion', i), np.full(n, float(i == 0))) for i in range(4)], 1)
            m = np.tile(np.eye(4), (n, 1, 1))
            m[:, :3, :3] = polish.unquat(q)
            m[:, :3, 3] = np.stack([data.get((p, 'location', i), np.zeros(n)) for i in range(3)], 1)
            t = turn[p] @ m @ np.linalg.inv(turn[p])
            moves.append(polish.comps(t))
            parts.append((polish.quat(t[:, :3, :3]), t[:, :3, 3]))
        body = len(joints)
        keys = frames(parts[:body], n, cuts, {m.frame for m in act.pose_markers if 0 <= m.frame < n})
        # Las cadenas llevan sus propias claves, menos: una clave puede traer solo el cuerpo, solo la cadena o todo.
        loose = set(frames(parts[body:], n, cuts, set(), *CHAIN)) if ropes else set()
        solid = set(keys)
        clip = {'name': act.name, 'marks': [{'name': m.name, 'frame': m.frame} for m in act.pose_markers], 'keys': []}
        for k in sorted(solid | loose):
            key = {'t': k / FPS, 'cf': [np.round(m[k], 5).tolist() for m in moves[:body]] if k in solid else []}
            if k in loose:
                key['ropes'] = [np.round(m[k], 4).tolist() for m in moves[body:]]
            clip['keys'].append(key)
        if ropes:
            clip['ropes'] = ropes
        if 'final' in act:
            clip['final'] = list(act['final'])
        out['clips'].append(clip)
    with open(target, 'w') as f:
        json.dump(out, f)
    print(info['rig'], len(out['clips']), 'animaciones,', sum(len(c['keys']) for c in out['clips']), 'claves')


if __name__ == '__main__':
    args = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else sys.argv[1:]
    main(*args[:2])
