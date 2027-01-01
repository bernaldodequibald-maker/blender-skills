"""Monta la escena de Blender con todas las animaciones.  Necesita Blender 5 (o `pip install bpy`).

  blender -b -P tools/blender/build.py -- mot_R15.json CombatVFX_R15.blend
  python3 tools/blender/build.py mot_R15.json CombatVFX_R15.blend [ORIGINAL]   (ORIGINAL: sin mejorar)

Dos personajes (Atacante y Victima), una acción por animación con marcas en cada golpe y
huesos con el nombre de las piezas de Roblox. 1 unidad = 1 stud. 60 fps.
"""
import json
import math
import os
import sys

import bpy
import numpy as np
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import polish  # noqa: E402

FPS = 60
X = np.array([[1, 0, 0, 0], [0, 0, -1, 0], [0, 1, 0, 0], [0, 0, 0, 1.0]])  # Roblox (Y arriba) -> Blender (Z arriba)
DOWN = np.diag([1, -1, -1, 1.0])
WEAPONS = ['Espada', 'Hacha', 'Daga', 'Lanza', 'Guantes', 'Guadaña', 'Bate']
TOLERANCE = {'rotation_quaternion': 0.0035, 'location': 0.008}
LOOSE = {'rotation_quaternion': 0.03, 'location': 0.04}  # eslabones: pequeños y muchos


# --- materiales y mallas --------------------------------------------------------------------
def material(name, color, metal=0.0, rough=0.6):
    m = bpy.data.materials.get(name)
    if not m:
        m = bpy.data.materials.new(name)
        m.diffuse_color = (*color, 1)
        m.metallic, m.roughness = metal, rough
        m.use_nodes = True
        p = m.node_tree.nodes.get('Principled BSDF')
        if p:
            p.inputs['Base Color'].default_value = (*color, 1)
            p.inputs['Metallic'].default_value = metal
            p.inputs['Roughness'].default_value = rough
    return m


class Shape:
    """Acumula cajas y perfiles en una sola malla, cada cara con su material y su hueso."""

    def __init__(self):
        self.verts, self.faces, self.mats, self.groups, self.materials = [], [], [], {}, []

    def add(self, verts, faces, mat, bone):
        base = len(self.verts)
        self.verts += [tuple(v) for v in verts]
        self.faces += [tuple(base + i for i in f) for f in faces]
        if mat not in self.materials:
            self.materials.append(mat)
        self.mats += [self.materials.index(mat)] * len(faces)
        self.groups.setdefault(bone, []).extend(range(base, len(self.verts)))

    def box(self, frame, size, mat, bone, bevel=0.07):
        """Caja con cantos biselados. frame: 4x4 en ejes de Blender."""
        half = np.array(size, float) / 2
        b = min(bevel, half.min() * 0.6)
        verts, index = [], {}
        for sx in (-1, 1):
            for sy in (-1, 1):
                for sz in (-1, 1):
                    for axis in range(3):
                        p = np.array([sx, sy, sz]) * half
                        for k in range(3):
                            if k != axis:
                                p[k] -= np.array([sx, sy, sz])[k] * b
                        index[(sx, sy, sz, axis)] = len(verts)
                        verts.append((frame @ np.append(p, 1))[:3])
        faces = []
        order = [(-1, -1), (1, -1), (1, 1), (-1, 1)]
        for axis in range(3):
            u, v = (axis + 1) % 3, (axis + 2) % 3
            for s in (-1, 1):
                ring = []
                for cu, cv in order:
                    c = [0, 0, 0]
                    c[axis], c[u], c[v] = s, cu, cv
                    ring.append(index[(*c, axis)])
                faces.append(ring if s > 0 else ring[::-1])
            for cu, cv in order:  # cantos paralelos a este eje
                a, b_ = [0, 0, 0], [0, 0, 0]
                a[axis], b_[axis] = -1, 1
                a[u] = b_[u] = cu
                a[v] = b_[v] = cv
                q = [index[(*a, u)], index[(*b_, u)], index[(*b_, v)], index[(*a, v)]]
                faces.append(q if cu * cv < 0 else q[::-1])
        for sx in (-1, 1):
            for sy in (-1, 1):
                for sz in (-1, 1):
                    t = [index[(sx, sy, sz, k)] for k in range(3)]
                    faces.append(t if sx * sy * sz > 0 else t[::-1])
        self.add(verts, faces, mat, bone)

    def slab(self, frame, outline, thick, mat, bone, edge=0.0):
        """Perfil plano (y, x) extruido; edge afila el borde."""
        n = len(outline)
        pts = np.array(outline, float)
        mid = pts.mean(0)
        inner = mid + (pts - mid) * (1 - edge)
        verts = []
        for z, ring in ((thick / 2, inner), (0, pts), (-thick / 2, inner)):
            verts += [(frame @ np.array([p[0], p[1], z, 1]))[:3] for p in ring]
        faces = [list(range(n)), list(range(3 * n - 1, 2 * n - 1, -1))]
        for r in (0, n):
            for i in range(n):
                k = (i + 1) % n
                faces.append([r + i, r + n + i, r + n + k, r + k])
        self.add(verts, faces, mat, bone)

    def build(self, name, arm, smooth=False):
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata(self.verts, [], self.faces)
        for m in self.materials:
            mesh.materials.append(m)
        mesh.polygons.foreach_set('material_index', self.mats)
        mesh.validate()
        obj = bpy.data.objects.new(name, mesh)
        bpy.context.scene.collection.objects.link(obj)
        for bone, ids in self.groups.items():
            obj.vertex_groups.new(name=bone).add(ids, 1, 'REPLACE')
        obj.parent = arm
        obj.modifiers.new('Esqueleto', 'ARMATURE').object = arm
        # normales hacia fuera pase lo que pase con el orden de las caras
        import bmesh
        bm = bmesh.new()
        bm.from_mesh(mesh)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.to_mesh(mesh)
        bm.free()
        return obj


def weapon(arm, body, name, rest):
    """El arma sale hacia -Z de la mano (R15) o del extremo del brazo (R6), como un Tool."""
    r15 = body.kind == 'R15'
    bone = 'RightHand' if r15 else 'Right Arm'
    hand = rest[bone] @ polish.mat([0, 0 if r15 else -0.9, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1])
    # ejes del arma: Y = hacia la punta, X = filo (arriba), Z = grosor
    to = np.eye(4)
    to[:3, 0], to[:3, 1], to[:3, 2] = (0, 1, 0), (0, 0, -1), (-1, 0, 0)
    f = X @ hand @ to
    steel = material('Acero', (0.72, 0.77, 0.84), 0.8, 0.25)
    dark = material('Empunadura', (0.05, 0.05, 0.07), 0, 0.7)
    gold = material('Guarnicion', (0.75, 0.52, 0.16), 0.8, 0.35)
    wood = material('Madera', (0.2, 0.1, 0.05), 0, 0.7)
    s = Shape()

    def bar(y0, y1, wide, thick, mat):
        m = f.copy()
        m[:3, 3] = (f @ np.array([0, (y0 + y1) / 2, 0, 1]))[:3]
        s.box(m, (wide, y1 - y0, thick), mat, bone, 0.04)

    if name in ('Espada', 'Daga'):
        long, wide = (4.3, 0.2) if name == 'Espada' else (1.9, 0.17)
        bar(-0.75, 0.45, 0.2, 0.2, dark)
        bar(-0.95, -0.72, 0.3, 0.3, gold)
        bar(0.42, 0.62, 1.1 if name == 'Espada' else 0.7, 0.3, gold)
        s.slab(f, [(-wide, 0.6), (wide, 0.6), (wide * 0.8, long - 0.45), (0.0, long), (-wide * 0.8, long - 0.45)], 0.12, steel, bone, 0.45)
    elif name == 'Hacha':
        bar(-1.4, 3.3, 0.2, 0.2, wood)
        bar(2.2, 3.05, 0.36, 0.34, dark)
        s.slab(f, [(-0.15, 2.3), (-0.75, 1.75), (-1.35, 1.7), (-1.5, 2.6), (-1.35, 3.5), (-0.75, 3.45), (-0.15, 2.95)], 0.2, steel, bone, 0.25)
        s.slab(f, [(0.15, 2.4), (0.75, 2.62), (0.15, 2.85)], 0.16, steel, bone, 0.2)
    elif name == 'Guantes':
        red = material('Guante', (0.75, 0.04, 0.03), 0, 0.45)
        cuff = material('Puno', (0.92, 0.9, 0.84), 0, 0.7)
        for part in (bone, 'LeftHand' if r15 else 'Left Arm'):
            g = X @ rest[part] @ polish.mat([0, 0 if r15 else -0.9, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1])
            for (y, dims, mat, round_) in ((-0.1, (1.5, 1.45, 1.5), red, 0.5), (0.72, (1.15, 0.45, 1.15), cuff, 0.12)):
                m = g.copy()
                m[:3, 3] = (g @ np.array([0, y, 0, 1]))[:3]
                s.box(m, dims, mat, part, round_)
    elif name == 'Guadaña':
        bar(-2.4, 4.8, 0.2, 0.2, dark)
        bar(4.4, 4.9, 0.5, 0.45, gold)
        for quad in ([(-0.1, 4.4), (-0.1, 5.25), (-1.5, 5.15), (-1.5, 4.35)], [(-1.5, 4.35), (-1.5, 5.15), (-2.7, 4.7), (-2.6, 4.05)], [(-2.6, 4.05), (-2.7, 4.7), (-3.9, 3.1)]):
            s.slab(f, quad, 0.15, steel, bone, 0.2)
    elif name == 'Bate':
        bar(-0.95, -0.75, 0.48, 0.48, wood)
        bar(-0.8, 0.8, 0.3, 0.3, dark)
        bar(0.7, 1.75, 0.42, 0.42, wood)
        bar(1.65, 3.8, 0.66, 0.66, wood)
    else:
        bar(-2.4, 4.0, 0.17, 0.17, wood)
        bar(3.85, 4.1, 0.34, 0.34, gold)
        s.slab(f, [(-0.1, 4.05), (-0.36, 4.55), (0.0, 5.6), (0.36, 4.55), (0.1, 4.05)], 0.14, steel, bone, 0.45)
    obj = s.build(f'{arm.name}_{name}', arm)
    # La propiedad "Arma" del esqueleto (con clave en cada acción) decide cuál se ve.
    for path in ('hide_viewport', 'hide_render'):
        d = obj.driver_add(path).driver
        v = d.variables.new()
        v.name, v.type = 'a', 'SINGLE_PROP'
        v.targets[0].id, v.targets[0].data_path = arm, '["Arma"]'
        d.expression = f'a != {WEAPONS.index(name) + 1}'
    return obj


def links(arm, names):
    """Las cadenas que atacan solas: un hueso y una pieza por eslabón, colgados del HumanoidRootPart."""
    last = max(names)[-3:]
    tones = material('EslabonA', (0.72, 0.76, 0.81), 0.8, 0.3), material('EslabonB', (0.5, 0.54, 0.59), 0.8, 0.3)
    gold = material('Punta', (0.91, 0.72, 0.24), 0.8, 0.3)
    s = Shape()
    for n in names:
        tip = n.endswith(last)
        s.box(np.eye(4), (0.34, 1.3, 0.34) if tip else (0.17, 0.98, 0.52), gold if tip else tones[int(n[-2:]) % 2], n, 0.05)
    obj = s.build(f'{arm.name}_Cadenas', arm)
    arm['Cadenas'] = 0
    for path in ('hide_viewport', 'hide_render'):
        d = obj.driver_add(path).driver
        v = d.variables.new()
        v.name, v.type = 'a', 'SINGLE_PROP'
        v.targets[0].id, v.targets[0].data_path = arm, '["Cadenas"]'
        d.expression = 'a < 1'


def character(body, name, colors, ropes=()):
    data = bpy.data.armatures.new(name)
    arm = bpy.data.objects.new(name, data)
    bpy.context.scene.collection.objects.link(arm)
    arm.location.z = 3  # altura del HumanoidRootPart sobre el suelo
    arm.show_in_front = True
    data.display_type = 'STICK'
    still = {j['part']: np.eye(4)[None] for j in body.joints}
    rest = {k: v[0] for k, v in body.fk(still).items()}
    bpy.context.view_layer.objects.active = arm
    arm.select_set(True)
    bpy.ops.object.mode_set(mode='EDIT')

    def bone(part, frame, length, parent):
        b = data.edit_bones.new(part)
        m = Matrix((X @ frame).tolist())
        b.head = m.translation
        b.tail = m.translation + m.to_3x3().col[1] * length
        b.align_roll(m.to_3x3().col[2])
        b.parent = data.edit_bones.get(parent) if parent else None

    root = np.eye(4)
    bone('HumanoidRootPart', root, 1, None)
    joints = {}
    for j in body.joints:
        frame = rest[j['parent']] @ j['c0']
        limb = any(w in j['part'] for w in ('Arm', 'Leg', 'Hand', 'Foot'))
        d = np.eye(4)
        d[:3, 3] = frame[:3, 3]
        if limb:
            d[:3, :3] = DOWN[:3, :3]
        joints[j['part']] = frame
        length = {'Hand': 0.3, 'Foot': 0.3}.get(next((w for w in ('Hand', 'Foot') if w in j['part']), ''), None)
        kids = [k for k in body.joints if k['parent'] == j['part'] and limb]
        if length is None:
            length = np.linalg.norm((rest[j['part']] @ kids[0]['c0'])[:3, 3] - frame[:3, 3]) if kids else (1.8 if limb else 0.9)
        bone(j['part'], d, float(length), j['parent'])
    for n in ropes:
        bone(n, root, 0.3, 'HumanoidRootPart')
    bpy.ops.object.mode_set(mode='OBJECT')
    turn = {}
    for part, frame in joints.items():
        turn[part] = np.linalg.inv(X @ frame) @ np.array(data.bones[part].matrix_local)
    turn['HumanoidRootPart'] = np.linalg.inv(X) @ np.array(data.bones['HumanoidRootPart'].matrix_local)
    for b in arm.pose.bones:
        b.rotation_mode = 'QUATERNION'
    if ropes:
        group = data.collections.new('Cadenas')
        for n in ropes:
            group.assign(data.bones[n])
            turn[n] = turn['HumanoidRootPart']
        group.is_visible = False  # se ven las piezas; los huesos, al activar esta colección
        links(arm, ropes)
    arm['Arma'] = 0

    skin = material('Piel', (0.92, 0.68, 0.5))
    shirt, trousers, shoe = (material(f'{name}_{k}', c) for k, c in zip(('Camisa', 'Pantalon', 'Bota'), colors))
    s = Shape()
    for j in body.joints:
        p, size = j['part'], j['size']
        mat = shirt
        if p == 'Head' or 'Hand' in p:
            mat = skin
        elif 'Leg' in p:
            mat = trousers
        elif 'Foot' in p:
            mat = shoe
        elif p == 'LowerTorso':
            mat = trousers
        f = X @ rest[p]
        frame = f @ np.linalg.inv(X)  # caja en ejes de Blender
        dims = (size[0], size[2], size[1])
        if p == 'Head':
            frame, dims = frame, (1.2, 1.2, 1.2)
        if body.kind == 'R6' and ('Arm' in p or 'Leg' in p):  # manga y mano, pernera y bota
            for (y, h, m) in ((0.3, 1.4, mat), (-0.7, 0.6, skin if 'Arm' in p else shoe)):
                k = frame.copy()
                k[:3, 3] = (frame @ np.array([0, 0, y, 1]))[:3]
                s.box(k, (0.98, 0.98, h), m, p)
        else:
            s.box(frame, tuple(d * 0.985 for d in dims), mat, p, 0.1 if p == 'Head' else 0.07)
        if p == 'Head':
            ink = material('Ojos', (0.02, 0.02, 0.03))
            for x in (-0.24, 0.24):
                k = frame.copy()
                k[:3, 3] = (frame @ np.array([x, 0.6, 0.08, 1]))[:3]
                s.box(k, (0.13, 0.06, 0.26), ink, p, 0.02)
            hair = material(f'{name}_Pelo', tuple(c * 0.35 for c in colors[0]))
            k = frame.copy()
            k[:3, 3] = (frame @ np.array([0, -0.1, 0.5, 1]))[:3]
            s.box(k, (1.3, 1.3, 0.5), hair, p, 0.12)
            k[:3, 3] = (frame @ np.array([0, -0.52, 0.12, 1]))[:3]
            s.box(k, (1.3, 0.42, 0.9), hair, p, 0.12)
    s.build(f'{name}_Cuerpo', arm)
    for w in WEAPONS:
        weapon(arm, body, w, rest)
    return arm, turn


# --- curvas ----------------------------------------------------------------------------------
def fit(values, tol, must):
    """Las menos claves posibles para que la curva Bézier no se separe más de tol."""
    n = len(values)
    if n < 3 or np.abs(values - values[0]).max() < tol * 0.2:
        return [0] if n and np.abs(values - values[0]).max() < tol * 0.2 else list(range(n)), np.zeros_like(values)
    slope = np.gradient(values, axis=0)
    keys = sorted({0, n - 1} | {k for k in must if 0 < k < n - 1})
    x = np.arange(n)
    while True:
        k = np.array(keys)
        i = np.clip(np.searchsorted(k, x, 'right') - 1, 0, len(k) - 2)
        a, b = k[i], k[i + 1]
        h = (b - a)[:, None]
        s = ((x - a) / (b - a))[:, None]
        got = ((2 * s ** 3 - 3 * s ** 2 + 1) * values[a] + (s ** 3 - 2 * s ** 2 + s) * h * slope[a]
               + (3 * s ** 2 - 2 * s ** 3) * values[b] + (s ** 3 - s ** 2) * h * slope[b])
        off = np.linalg.norm(got - values, axis=1)
        new = set()
        for j in range(len(k) - 1):  # el peor cuadro de cada tramo
            part = off[k[j]:k[j + 1] + 1]
            if part.max() > tol:
                new.add(int(k[j] + part.argmax()))
        if not new - set(keys):
            return keys, slope
        keys = sorted(set(keys) | new)


def write(bag, path, group, frames, values, slopes, cuts):
    """frames: cuadro de cada clave; cuts: índices de clave tras los que hay corte."""
    n = len(frames)
    for c in range(values.shape[1]):
        fc = bag.fcurves.new(path, index=c, group_name=group)
        fc.keyframe_points.add(n)
        co = np.empty(n * 2, np.float32)
        co[0::2], co[1::2] = frames, values[:, c]
        fc.keyframe_points.foreach_set('co', co)
        gap = np.diff(frames, append=frames[-1] + 3, prepend=frames[0] - 3) / 3
        for i, k in enumerate(fc.keyframe_points):
            k.interpolation = 'CONSTANT' if i in cuts else 'BEZIER'
            k.handle_left_type = k.handle_right_type = 'FREE' if (i in cuts or i - 1 in cuts) else 'ALIGNED'
            k.handle_left = (frames[i] - gap[i], values[i, c] - slopes[i, c] * gap[i])
            k.handle_right = (frames[i] + gap[i + 1], values[i, c] + slopes[i, c] * gap[i + 1])


def place(clip, n):
    """Dónde está cada personaje en la escena: solo para verlo; Roblox no lo usa."""
    at = np.zeros((n, 3))
    turn = 0
    if clip.get('victim'):
        turn = math.pi
        at[:, 2] = -6 if clip['kind'] == 'ulti' else -5
        if clip.get('push'):  # el remate la lanza: 42 studs/s que se van frenando
            t = np.maximum(np.arange(n) / FPS - clip['push']['at'], 0)
            at[:, 2] -= 42 * 0.24 * (1 - np.exp(-t / 0.24))
    m = np.broadcast_to(np.eye(4), (n, 4, 4)).copy()
    m[:, :3, :3] = polish.expm(np.array([0, turn, 0]))
    m[:, :3, 3] = at
    return m


def animate(arm, turn, body, clip, moves):
    n = len(clip['frames'])
    act = bpy.data.actions.new(clip['name'])
    act.use_fake_user = True
    slot = act.slots.new(id_type='OBJECT', name=arm.name)
    bag = act.layers.new('Base').strips.new(type='KEYFRAME').channelbag(slot, ensure=True)
    marks = polish.cut_frames(clip, n, polish.moves_of(body, clip), body.names['hips'])
    must = set()
    for a, b in clip['active'] or [(h, h) for h in clip['hits']]:
        must |= {round(a * FPS), round(b * FPS)}
    count = 0
    todo = dict(moves)
    todo['HumanoidRootPart'] = place(clip, n)
    ropes = clip.get('ropes')
    if ropes:
        row = polish.mat(ropes['frames'])
        todo.update({name: row[:, i] for i, name in enumerate(ropes['names'])})
    for part, m in todo.items():
        q = turn[part]
        loose = part.startswith('Cadena')
        local = np.linalg.inv(q) @ (m if part != 'HumanoidRootPart' else m) @ q
        quats = polish.quat(local[:, :3, :3])
        if quats[0, 0] < 0:
            quats = -quats
        for path, values in (('rotation_quaternion', quats), ('location', local[:, :3, 3])):
            if path == 'location' and np.abs(values).max() < 0.004:
                continue
            frames, vals, slopes, cuts = [], [], [], set()
            for a, b in zip(marks, marks[1:]):
                keys, slope = fit(values[a:b], (LOOSE if loose else TOLERANCE)[path], [k - a for k in must])
                frames += [a + k for k in keys]
                vals += [values[a + k] for k in keys]
                slopes += [slope[k] for k in keys]
                if b < n:
                    cuts.add(len(frames) - 1)
            count += len(frames)
            write(bag, f'pose.bones["{part}"].{path}', part, np.array(frames, float), np.array(vals), np.array(slopes), cuts)
    fc = bag.fcurves.new('["Arma"]', index=0)
    fc.keyframe_points.insert(0, WEAPONS.index(clip['weapon']) + 1 if clip.get('weapon') else 0).interpolation = 'CONSTANT'
    if 'Cadenas' in arm:
        fc = bag.fcurves.new('["Cadenas"]', index=0)
        fc.keyframe_points.insert(0, 1 if ropes else 0).interpolation = 'CONSTANT'
    if clip.get('final'):
        act['final'] = clip['final']
    for m in clip['markers']:
        act.pose_markers.new(m['name']).frame = round(m['t'] * FPS)
    act.use_frame_range = True
    act.frame_start, act.frame_end = 0, n - 1
    return act, count


def show(arm, name):
    """Pone una acción en un personaje."""
    act = bpy.data.actions[name]
    data = arm.animation_data or arm.animation_data_create()
    data.action = act
    data.action_slot = act.slots[0]
    return act


def floor():
    mesh = bpy.data.meshes.new('Suelo')
    size, far = 4, 40
    verts, faces, mats = [], [], []
    for i in range(-far, far):
        for j in range(-far, far):
            b = len(verts)
            verts += [(i * size, j * size, 0), ((i + 1) * size, j * size, 0), ((i + 1) * size, (j + 1) * size, 0), (i * size, (j + 1) * size, 0)]
            faces.append((b, b + 1, b + 2, b + 3))
            mats.append((i + j) % 2)
    far = 4000  # hasta el horizonte
    verts += [(-far, -far, -0.05), (far, -far, -0.05), (far, far, -0.05), (-far, far, -0.05)]
    faces.append(tuple(range(len(verts) - 4, len(verts))))
    mats.append(0)
    mesh.from_pydata(verts, [], faces)
    mesh.materials.append(material('SueloA', (0.36, 0.39, 0.46)))
    mesh.materials.append(material('SueloB', (0.43, 0.46, 0.54)))
    mesh.polygons.foreach_set('material_index', mats)
    obj = bpy.data.objects.new('Suelo', mesh)
    bpy.context.scene.collection.objects.link(obj)
    obj.hide_select = True


def main(source, target, raw=None):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.fps = FPS
    data, body = polish.load(source)
    ropes = next((c['ropes']['names'] for c in data['clips'] if c.get('ropes')), ())
    me = character(body, 'Atacante', ((0.1, 0.24, 0.62), (0.07, 0.08, 0.14), (0.55, 0.58, 0.66)), ropes)
    foe = character(body, 'Victima', ((0.72, 0.1, 0.08), (0.17, 0.07, 0.07), (0.3, 0.24, 0.24)))
    floor()
    total = baked = 0
    for clip in data['clips']:
        who = foe if clip.get('victim') else me
        before, moves = polish.run(body, clip)
        act, count = animate(who[0], who[1], body, clip, before if raw == 'ORIGINAL' else moves)
        total += count
        baked += len(clip['frames']) * (len(moves) + 1)
    show(me[0], 'Combo_Espada')
    show(foe[0], 'Combo_Espada_Victima')
    scene.frame_start, scene.frame_end = 0, int(bpy.data.actions['Combo_Espada'].frame_end)
    sun = bpy.data.objects.new('Sol', bpy.data.lights.new('Sol', 'SUN'))
    sun.rotation_euler = (math.radians(38), math.radians(-18), math.radians(25))
    sun.data.energy = 3.5
    scene.collection.objects.link(sun)
    cam = bpy.data.objects.new('Camara', bpy.data.cameras.new('Camara'))
    cam.data.clip_end = 3000
    cam.location = (17, 1.5, 6)
    cam.rotation_euler = (Vector((0, 2.5, 2.8)) - cam.location).to_track_quat('-Z', 'Y').to_euler()
    scene.collection.objects.link(cam)
    scene.camera = cam
    world = bpy.data.worlds.new('Mundo')
    world.color = (0.05, 0.06, 0.09)
    scene.world = world
    joints = bpy.data.texts.new('articulaciones.json')  # lo lee to_roblox.py
    joints.write(json.dumps({'rig': body.kind, 'joints': [{k: j[k] for k in ('name', 'parent', 'part')} | {'c0': j['c0'].tolist(), 'c1': j['c1'].tolist()} for j in body.joints]}))
    text = bpy.data.texts.new('LEEME')
    text.write(f"""{body.kind}: {len(data['clips'])} animaciones a 60 fps. 1 unidad = 1 stud.

Para ver otra: elige Atacante o Victima, abre el Action Editor y cambia la accion.
Cada ulti y cada combo tiene su pareja con el sufijo _Victima.
Las marcas (Golpe, FinActivo, Cancelable) son los tiempos del juego: no muevas las claves de ahi.
El hueso HumanoidRootPart solo coloca al personaje en la escena; no se exporta.
Para volver a Roblox: tools/blender/to_roblox.py y tools/blender/pack.luau
""")
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(target), compress=True)
    print(f'{body.kind}: {len(data["clips"])} acciones, {total} claves (de {baked} cuadros)')


if __name__ == '__main__':
    args = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else sys.argv[1:]
    main(*args[:3])
