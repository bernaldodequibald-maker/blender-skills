"""Renderiza animaciones de un .blend.

  python3 tools/blender/render.py escena.blend <carpeta> <accion> [HOJA=12 | FPS=30 | FPS=60] [TAM=1280x720] [PARON=1]

HOJA=n saca n cuadros repartidos. PARON=1 repite cuadros en cada golpe: el hitstop del juego.
"""
import math
import os
import sys

import bpy
import numpy as np
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build  # noqa: E402

STOP = [3, 3, 4, 8]  # hitstop de cada golpe del combo, en cuadros a 60 fps


def look(cam, eye, at):
    cam.location = eye
    cam.rotation_euler = (Vector(at) - Vector(eye)).to_track_quat('-Z', 'Y').to_euler()


def main(path, folder, name, *rest):
    opt = dict(a.split('=') for a in rest)
    bpy.ops.wm.open_mainfile(filepath=os.path.abspath(path))
    os.makedirs(folder, exist_ok=True)
    scene = bpy.context.scene
    me, foe = bpy.data.objects['Atacante'], bpy.data.objects['Victima']
    lone = name + '_Victima' not in bpy.data.actions
    solo = foe if lone and name.startswith('Reaccion') else me
    act = build.show(solo, name)
    pair = [solo]
    if not lone:
        build.show(foe, name + '_Victima')
        pair.append(foe)
    else:
        for o in (foe if solo is me else me).children:
            for path_ in ('hide_viewport', 'hide_render'):
                o.driver_remove(path_)
            o.hide_render = True
    scene.render.engine = 'BLENDER_WORKBENCH'
    w, h = (int(v) for v in opt.get('TAM', '1280x720').split('x'))
    scene.render.resolution_x, scene.render.resolution_y = w, h
    s = scene.display.shading
    s.light, s.color_type = 'STUDIO', 'MATERIAL'
    scene.view_settings.exposure = 0.55
    s.show_shadows, s.shadow_intensity = True, 0.45
    s.show_cavity, s.cavity_type = True, 'WORLD'
    s.show_object_outline = False
    s.show_specular_highlight = True
    scene.display.light_direction = (0.5, -0.45, 0.74)
    scene.display.render_aa = 'FXAA'
    bpy.data.objects['Suelo'].display.show_shadows = False  # recibe sombras, pero no las echa
    scene.render.image_settings.file_format, scene.render.image_settings.quality = 'JPEG', 95
    s.background_type = 'WORLD'
    scene.world.color = (0.5, 0.62, 0.8)
    scene.view_settings.view_transform = 'Standard'
    cam = scene.camera
    cam.data.lens = 40

    n = int(act.frame_end) + 1
    chest = 'UpperTorso' if 'UpperTorso' in me.pose.bones else 'Torso'
    track = np.zeros((n, 2, 3))
    for f in range(n):
        scene.frame_set(f)
        for i, a in enumerate(pair):
            track[f, i] = a.matrix_world @ a.pose.bones[chest].head
        if len(pair) == 1:
            track[f, 1] = track[f, 0]
    gap = np.linalg.norm(track[:, 0] - track[:, 1], axis=1)
    both = 1 - np.clip((gap - 9) / 10, 0, 1)  # lejos: manda el atacante
    aim = track[:, 0] + (track[:, 1] - track[:, 0]) * 0.45 * both[:, None]
    wide = 10.8 + np.minimum(gap, 14) * 0.62
    if name.startswith('UL_'):  # caben los dos, el arma y las cadenas
        aim = track[:, 0] + (track[:, 1] - track[:, 0]) * 0.5 * both[:, None]
        wide = 15 + np.minimum(gap, 14) * 0.75
    if name.startswith('Combo'):  # cámara quieta: se ve si algo resbala
        aim = np.tile(np.array([0, 3.2, 2.9]), (n, 1))
        aim[:, 1] += np.clip(gap - 5, 0, 8) * 0.45
        wide = 13.4 + np.clip(gap - 5, 0, 8) * 0.6
    from polish import smooth
    aim, wide = smooth(aim, 2.5), smooth(wide[:, None], 9)[:, 0]

    order = list(range(n))
    if opt.get('PARON') == '1':
        hits = sorted(m.frame for m in act.pose_markers if m.name.startswith('Golpe'))
        order = []
        for f in range(n):
            order += [f] * (1 + (STOP[hits.index(f - 2)] if f - 2 in hits and hits.index(f - 2) < 4 else 0))
    if 'HOJA' in opt:
        order = [int(v) for v in np.linspace(0, len(order) - 1, int(opt['HOJA']))]
    elif 'CUADROS' in opt:
        order = [int(v) for v in opt['CUADROS'].split(',')]
    else:
        order = order[::60 // int(opt.get('FPS', 30))]
    last = None
    for k, f in enumerate(order):
        out = os.path.join(folder, f'{k:05d}.jpg')
        if f == last:  # cuadro parado
            import shutil
            shutil.copy(os.path.join(folder, f'{k - 1:05d}.jpg'), out)
            continue
        scene.frame_set(f)
        a = aim[f].copy()
        a[2] = max(a[2] + (0 if name.startswith('Combo') else 0.35), 1.9)
        d = wide[f]
        look(cam, (a[0] + d * 0.86, a[1] + d * 0.34, max(a[2] + d * 0.24, 1.2)), a)
        scene.render.filepath = out
        bpy.ops.render.render(write_still=True)
        last = f
    print(name, len(order), 'cuadros')


if __name__ == '__main__':
    main(*sys.argv[1:])
