"""Template for a new low-poly model.

Usage:
    blender --background --python tools/blender/new_model.py -- <model_name>

Edit the PARTS list below: each entry is (shape, size, position, color_key).
color_key must be a key in config/palette.json colors.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import style_common as sc

# --- Edit this list for your model ---
PARTS = [
    # (shape, size, position, color_key)
    ("sphere", (0.3, 0.3, 0.3), (0.0, 0.6, 0.0), "snow_white"),
    ("cone", (0.12, 0.2, 0.12), (0.0, 0.1, 0.0), "beak_orange"),
]

MODEL_NAME = "example_model"


def main():
    # Allow overriding name from CLI: blender ... -- name
    name = MODEL_NAME
    if "--" in sys.argv:
        idx = sys.argv.index("--")
        if idx + 1 < len(sys.argv):
            name = sys.argv[idx + 1]
    palette = sc.load_palette()
    colors = palette["colors"]
    sc.reset_scene()
    for shape, size, pos, color_key in PARTS:
        color_hex = colors[color_key]
        sc.create_part(shape, size, pos, color_hex, name=color_key)
    # Join all meshes into one object.
    bpy.ops.object.select_all(action="SELECT")
    bpy.context.view_layer.objects.active = bpy.context.selected_objects[0]
    bpy.ops.object.join()
    obj = bpy.context.active_object
    obj.name = name
    sc.set_origin_bottom(obj)
    sc.apply_transforms(obj)
    out_path = os.path.join(sc.MODELS_DIR, name + ".glb")
    sc.export_glb(out_path)
    print("Exported", out_path)


if __name__ == "__main__":
    main()
