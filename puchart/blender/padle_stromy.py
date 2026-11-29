"""Padlé stromy kmen = padly_strom_1/2 (byliny.json pozn_padle_stromy, Míša 13. 11.: „mají to být popadané stromy, ne
pokácené“) z Poly Haven dead_tree_trunk a dead_tree_trunk_02 (CC0, glTF 1k; stáhne nastroje/stahni_dreviny.sh do
build/padle_stromy/). Původní převod (build/padle_stromy/skripty/preved.py) nebyl v gitu – 29. 11. obnoven podle dat:
délka podle byliny.json meritko_druh.pozn (modely 4,9 a 5,6 m), osa X po zemi (byliny.gd _lezici), pata y = 0, střed
v počátku, decimace na ~2,5 tis. troj. (jako špalky kmen_1–3), materiál game_<model>, textury jpeg ≤ 1024.

  /opt/bl/bin/python blender/padle_stromy.py <koren_puchartu>
Výstup: hra/modely/rostliny/padly_strom_{1,2}.glb"""
import os
import sys

import bpy
from mathutils import Vector

K = sys.argv[-1] if len(sys.argv) > 1 and os.path.isdir(sys.argv[-1]) else os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ZDROJ = {"padly_strom_1": ("dead_tree_trunk", 4.9), "padly_strom_2": ("dead_tree_trunk_02", 5.6)}
CIL_TROJ = 2500

for model, (ph, delka) in ZDROJ.items():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=os.path.join(K, "build/padle_stromy", ph, ph + ".gltf"))
    sit = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    bpy.ops.object.select_all(action="DESELECT")
    for o in sit:
        o.select_set(True)
    bpy.context.view_layer.objects.active = sit[0]
    if len(sit) > 1:
        bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active
    o.parent = None
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    # nejdelší vodorovný rozměr na osu X (Blender X/Y vodorovně, Z nahoru)
    bb = [Vector(v.co) for v in o.data.vertices]
    sx = max(v.x for v in bb) - min(v.x for v in bb); sy = max(v.y for v in bb) - min(v.y for v in bb)
    if sy > sx:
        o.rotation_euler = (0, 0, 1.5708047); bpy.ops.object.transform_apply(rotation=True)
        sx = sy
    s = delka / sx
    o.scale = (s, s, s); bpy.ops.object.transform_apply(scale=True)
    bb = [Vector(v.co) for v in o.data.vertices]
    c = Vector(((max(v.x for v in bb) + min(v.x for v in bb)) / 2, (max(v.y for v in bb) + min(v.y for v in bb)) / 2, min(v.z for v in bb)))
    for v in o.data.vertices:
        v.co -= c
    troj = sum(len(p.vertices) - 2 for p in o.data.polygons)
    if troj > CIL_TROJ:
        m = o.modifiers.new("dec", "DECIMATE"); m.ratio = CIL_TROJ / troj
        bpy.ops.object.modifier_apply(modifier="dec")
    o.name = o.data.name = model
    for i, mt in enumerate(o.data.materials):
        mt.name = "game_" + model + ("" if i == 0 else "_%d" % i)
    for im in bpy.data.images:
        if max(im.size) > 1024:
            im.scale(1024, 1024 * im.size[1] // im.size[0])
    out = os.path.join(K, "hra/modely/rostliny", model + ".glb")
    bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", export_yup=True, export_image_format="JPEG", export_apply=True)
    print("PADLY", model, "troj", sum(len(p.vertices) - 2 for p in o.data.polygons), "delka", round(delka, 2))
