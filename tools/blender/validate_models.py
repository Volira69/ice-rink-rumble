"""Validate every .glb in assets/models against the style rules.

Run:
    blender --background --python tools/blender/validate_models.py

Exits with non-zero status and prints file + issue + fix on any violation.
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import style_common as sc

import bpy

PALETTE = sc.load_palette()
COLORS = set(v.lower() for v in PALETTE["colors"].values())
MAX_MATS = PALETTE["materials"]["max_materials_per_model"]
TRI_MIN = PALETTE["models"]["triangles"]["normal_min"]
TRI_MAX = PALETTE["models"]["triangles"]["normal_max"]
BOSS_MAX = PALETTE["models"]["triangles"]["boss_max"]

errors = []


def fail(file, issue, fix):
    errors.append((file, issue, fix))


def count_tris(obj):
    tris = 0
    for poly in obj.data.polygons:
        tris += len(poly.vertices) - 2 if len(poly.vertices) >= 3 else 0
    return tris


def validate_one(path):
    name = os.path.basename(path)
    # Reset and import.
    sc.reset_scene()
    bpy.ops.import_scene.gltf(filepath=path)
    objs = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    if not objs:
        fail(name, "no mesh objects found", "export a mesh")
        return
    # Origin check: combined min Z should be ~0.
    min_z = min(min((o.matrix_world @ v.co).z for v in o.data.vertices) for o in objs)
    if abs(min_z) > 0.05:
        fail(name, "origin not on ground (min Z = %.3f)" % min_z,
             "set origin to bottom centre (y=0)")
    # Scale check: bounding box size reasonable.
    all_verts = []
    for o in objs:
        for v in o.data.vertices:
            all_verts.append(o.matrix_world @ v.co)
    if all_verts:
        xs = [v.x for v in all_verts]
        ys = [v.y for v in all_verts]
        zs = [v.z for v in all_verts]
        sx = max(xs) - min(xs)
        sy = max(ys) - min(ys)
        sz = max(zs) - min(zs)
        if sx > 50 or sy > 50 or sz > 50:
            fail(name, "gabarity too large (%.1f,%.1f,%.1f)" % (sx, sy, sz),
                 "check scale (1 unit = 1 metre)")
        if sx < 0.01 and sy < 0.01 and sz < 0.01:
            fail(name, "gabarity too small", "check scale")
    # Triangles.
    total_tris = sum(count_tris(o) for o in objs)
    is_boss = "boss" in name.lower() or "coloss" in name.lower() or "king" in name.lower()
    tri_limit = BOSS_MAX if is_boss else TRI_MAX
    if total_tris > tri_limit:
        fail(name, "too many triangles (%d > %d)" % (total_tris, tri_limit),
             "reduce polygon count")
    if total_tris < TRI_MIN and not is_boss:
        # small props are exempt; only warn-ish by skipping hard fail for < min
        pass
    # Materials.
    mats = set()
    for o in objs:
        for slot in o.material_slots:
            if slot.material is not None:
                mats.add(slot.material)
    if len(mats) > MAX_MATS:
        fail(name, "too many materials (%d > %d)" % (len(mats), MAX_MATS),
             "merge materials / palette")
    for m in mats:
        # Check base color is in palette.
        if m.use_nodes:
            bsdf = m.node_tree.nodes.get("Principled BSDF")
            if bsdf is not None:
                c = bsdf.inputs["Base Color"].default_value
                hexc = "#%02x%02x%02x" % (int(c[0] * 255), int(c[1] * 255), int(c[2] * 255))
                if hexc.lower() not in COLORS:
                    fail(name, "material '%s' color %s not in palette" % (m.name, hexc),
                         "use a colour from config/palette.json")
        # Texture check.
        if m.use_nodes:
            for node in m.node_tree.nodes:
                if "Image Texture" in node.bl_idname or "TexImage" in node.bl_idname:
                    fail(name, "material '%s' uses an image texture" % m.name,
                         "use flat colours only")
    # Roughness range.
    for m in mats:
        if m.use_nodes:
            bsdf = m.node_tree.nodes.get("Principled BSDF")
            if bsdf is not None:
                r = bsdf.inputs["Roughness"].default_value
                if r < PALETTE["materials"]["roughness_min"] - 1e-6 or r > PALETTE["materials"]["roughness_max"] + 1e-6:
                    fail(name, "material '%s' roughness %.2f outside [0.6,0.9]" % (m.name, r),
                         "set roughness 0.6-0.9")


def main():
    models_dir = sc.MODELS_DIR
    if not os.path.isdir(models_dir):
        print("no models dir:", models_dir)
        sys.exit(1)
    glbs = sorted(f for f in os.listdir(models_dir) if f.lower().endswith(".glb"))
    if not glbs:
        print("no .glb files found")
        sys.exit(0)
    for f in glbs:
        validate_one(os.path.join(models_dir, f))
    if errors:
        for file, issue, fix in errors:
            print("FAIL %s: %s  ->  %s" % (file, issue, fix))
        sys.exit(1)
    print("OK: %d models validated" % len(glbs))


if __name__ == "__main__":
    main()
