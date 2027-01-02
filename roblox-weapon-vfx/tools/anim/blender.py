"""Pasa Battlegrounds15 a Blender, cuadro a cuadro y sin redondear nada (los cortes y holds son CONSTANT).

  BAKE=bg.json lune run tools/anim/battlegrounds15 R15
  python3 tools/anim/blender.py bg.json Battlegrounds15_R15.blend      (o: blender -b -P tools/anim/blender.py -- ...)
"""
import json
import os
import sys

import bpy
import numpy as np
from mathutils import Vector

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '../blender'))
import build  # noqa: E402
import polish  # noqa: E402


def main(source, target):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.fps = build.FPS
    data, body = polish.load(source)
    clip = data['clips'][0]
    arm, turn = build.character(body, 'Atacante', ((0.1, 0.24, 0.62), (0.07, 0.08, 0.14), (0.55, 0.58, 0.66)))
    build.floor()
    act = bpy.data.actions.new(clip['name'])
    act.use_fake_user = True
    slot = act.slots.new(id_type='OBJECT', name=arm.name)
    bag = act.layers.new('Base').strips.new(type='KEYFRAME').channelbag(slot, ensure=True)
    n, still = len(clip['frames']), set(clip['constant'])
    for part, move in polish.moves_of(body, clip).items():
        local = np.linalg.inv(turn[part]) @ move @ turn[part]
        for path, values in (('rotation_quaternion', polish.quat(local[:, :3, :3])), ('location', local[:, :3, 3])):
            if path == 'location' and np.abs(values).max() < 1e-4:
                continue
            for c in range(values.shape[1]):
                fc = bag.fcurves.new(f'pose.bones["{part}"].{path}', index=c, group_name=part)
                fc.keyframe_points.add(n)
                co = np.empty(n * 2, np.float32)
                co[0::2], co[1::2] = np.arange(n), values[:, c]
                fc.keyframe_points.foreach_set('co', co)
                for f, k in enumerate(fc.keyframe_points):
                    k.interpolation = 'CONSTANT' if f in still else 'LINEAR'
                fc.modifiers.new('CYCLES')
    for m in clip['markers']:
        act.pose_markers.new(m['name']).frame = round(m['t'] * build.FPS)
    act.use_frame_range, act.use_cyclic = True, True
    act.frame_start, act.frame_end = 0, n - 1
    build.show(arm, clip['name'])
    scene.frame_start, scene.frame_end = 0, n - 2  # el 900 es el 0: no se repite
    sun = bpy.data.objects.new('Sol', bpy.data.lights.new('Sol', 'SUN'))
    sun.rotation_euler, sun.data.energy = (0.66, -0.31, 2.6), 3.5
    scene.collection.objects.link(sun)
    cam = bpy.data.objects.new('Camara', bpy.data.cameras.new('Camara'))
    cam.location = (9, 11, 5.5)
    cam.rotation_euler = (Vector((1, 0, 2.6)) - cam.location).to_track_quat('-Z', 'Y').to_euler()
    scene.collection.objects.link(cam)
    scene.camera = cam
    scene.world = bpy.data.worlds.new('Mundo')
    joints = bpy.data.texts.new('articulaciones.json')  # lo lee tools/blender/to_roblox.py
    joints.write(json.dumps({'rig': body.kind, 'joints': [{k: j[k] for k in ('name', 'parent', 'part')} | {'c0': j['c0'].tolist(), 'c1': j['c1'].tolist()} for j in body.joints]}))
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(target), compress=True)
    print(f'{target}: {n} cuadros')


if __name__ == '__main__':
    main(*(sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else sys.argv[1:])[:2])
