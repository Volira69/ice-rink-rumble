"""Shared helpers for Blender model scripts.

Reads config/palette.json, creates flat-colour parts, sets origin to the
bottom centre, applies transforms and exports to assets/models/.
"""
import json
import os
import bpy
from mathutils import Vector

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
PALETTE_PATH = os.path.join(ROOT, "config", "palette.json")
MODELS_DIR = os.path.join(ROOT, "assets", "models")


def load_palette():
    with open(PALETTE_PATH, "r", encoding="utf-8") as f:
        return json.load(f)


def hex_to_rgba(hex_color, alpha=1.0):
    h = hex_color.lstrip("#")
    return (int(h[0:2], 16) / 255.0, int(h[2:4], 16) / 255.0,
            int(h[4:6], 16) / 255.0, alpha)


def reset_scene():
    global _material_cache
    _material_cache = {}
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.unit_settings.system = "METRIC"
    scene.unit_settings.scale_length = 1.0


_material_cache = {}

def create_material(name, color_hex, roughness=0.75, emission=None,
                   emit_strength=0.0):
    key = color_hex.lower()
    # Check cache first.
    if key in _material_cache:
        return _material_cache[key]
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = hex_to_rgba(color_hex)
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = 0.0
    if emission is not None:
        bsdf.inputs["Emission Color"].default_value = hex_to_rgba(emission)
        bsdf.inputs["Emission Strength"].default_value = emit_strength
    _material_cache[key] = mat
    return mat


def create_part(shape, size, position, color_hex, name=None, rotation=(0, 0, 0),
                roughness=0.75, emission=None, emit_strength=0.0):
    """Create a basic mesh primitive.

    shape: 'cube', 'sphere', 'cylinder', 'cone', 'capsule'.
    size: tuple of dimensions in metres.
    """
    if shape == "cube":
        bpy.ops.mesh.primitive_cube_add(size=1.0, location=position, rotation=rotation)
    elif shape == "sphere":
        bpy.ops.mesh.primitive_uv_sphere_add(radius=0.5, location=position, rotation=rotation,
                                           segments=8, ring_count=6)
    elif shape == "cylinder":
        bpy.ops.mesh.primitive_cylinder_add(radius=0.5, depth=1.0, location=position,
                                          rotation=rotation, vertices=8)
    elif shape == "cone":
        bpy.ops.mesh.primitive_cone_add(radius1=0.5, radius2=0.0, depth=1.0,
                                       location=position, rotation=rotation, vertices=8)
    elif shape == "capsule":
        bpy.ops.mesh.primitive_uv_sphere_add(radius=0.5, location=position, rotation=rotation,
                                           segments=8, ring_count=6)
    else:
        raise ValueError("unknown shape: %s" % shape)

    obj = bpy.context.active_object
    if name:
        obj.name = name
    # Scale to requested size.
    if shape in ("cube",):
        sx, sy, sz = size
        obj.scale = (sx, sy, sz)
    elif shape in ("sphere", "capsule"):
        r = size[0]
        obj.scale = (r * 2, r * 2, r * 2) if len(size) == 1 else (size[0] * 2, size[1] * 2, size[2] * 2)
    elif shape in ("cylinder", "cone"):
        r = size[0]
        h = size[1] if len(size) > 1 else size[0]
        obj.scale = (r * 2, r * 2, h)
    mat = create_material((name or shape) + "_mat", color_hex, roughness=roughness,
                          emission=emission, emit_strength=emit_strength)
    if obj.data.materials:
        obj.data.materials[0] = mat
    else:
        obj.data.materials.append(mat)
    return obj


def set_origin_bottom(obj):
    bpy.context.view_layer.objects.active = obj
    # Shift mesh up so min Z = 0 (bottom on ground). Do NOT center X/Y:
    # centering moves the model away from its intended position and breaks
    # the hero's recognizable silhouette in the game.
    mesh = obj.data
    min_z = min(v.co.z for v in mesh.vertices)
    for v in mesh.vertices:
        v.co.z -= min_z
    # Set origin to (0, 0, 0) by moving the object.
    obj.location = (0, 0, 0)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)


def apply_transforms(obj):
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)


def export_glb(out_path, collection=None):
    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=out_path,
        export_format="GLB",
        use_selection=False,
        export_apply=True,
    )
    return out_path
