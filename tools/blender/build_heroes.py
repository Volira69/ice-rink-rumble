import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import style_common as sc
import bpy
COLORS = sc.load_palette()["colors"]

def build_and_export(name, builder):
    sc.reset_scene()
    builder()
    bpy.ops.object.select_all(action="SELECT")
    if not bpy.context.selected_objects:
        print("No objects for", name)
        return
    bpy.context.view_layer.objects.active = bpy.context.selected_objects[0]
    bpy.ops.object.join()
    obj = bpy.context.active_object
    obj.name = name
    sc.set_origin_bottom(obj)
    sc.apply_transforms(obj)
    out_path = os.path.join(sc.MODELS_DIR, name + ".glb")
    sc.export_glb(out_path)
    print("Exported", out_path)


def build_polar_bear():
    snow = COLORS["snow_white"]
    dark = COLORS["penguin_black"]
    sc.create_part("sphere", (0.9, 1.2, 0.85), (0.0, 0.6, 0.0), snow, name="body")
    sc.create_part("sphere", (0.65, 0.6, 0.6), (0.0, 1.35, 0.08), snow, name="head")
    sc.create_part("sphere", (0.35, 0.25, 0.3), (0.0, 1.3, 0.35), snow, name="snout")
    sc.create_part("sphere", (0.12, 0.1, 0.1), (0.0, 1.28, 0.5), dark, name="nose")
    for sx in [-1.0, 1.0]:
        sc.create_part("sphere", (0.18, 0.18, 0.18), (sx*0.28, 1.62, 0.05), snow, name="ear")
        sc.create_part("sphere", (0.1, 0.1, 0.1), (sx*0.28, 1.62, 0.12), dark, name="ear_inner")
        sc.create_part("sphere", (0.09, 0.09, 0.06), (sx*0.18, 1.42, 0.35), COLORS["snow_white"], name="eye")
        sc.create_part("sphere", (0.05, 0.05, 0.04), (sx*0.18, 1.42, 0.4), dark, name="pupil")
        sc.create_part("sphere", (0.22, 0.5, 0.28), (sx*0.55, 0.65, 0.05), snow, name="arm")
        sc.create_part("sphere", (0.2, 0.18, 0.35), (sx*0.3, 0.1, 0.15), snow, name="leg")
    sc.create_part("sphere", (0.5, 0.7, 0.45), (0.0, 0.55, 0.2), COLORS["snow_white"], name="belly")

def build_walrus():
    body_c = COLORS["deep_blue"]
    tusk_c = COLORS["snow_white"]
    gold_c = COLORS["gold"]
    sc.create_part("sphere", (0.95, 1.3, 0.8), (0.0, 0.65, 0.0), body_c, name="body")
    sc.create_part("sphere", (0.55, 0.5, 0.55), (0.0, 1.45, 0.1), body_c, name="head")
    for sx in [-1.0, 1.0]:
        sc.create_part("cone", (0.1, 0.6, 0.1), (sx*0.22, 1.15, 0.45), tusk_c, name="tusk", rotation=(1.0, 0.0, 0.0))
        sc.create_part("sphere", (0.08, 0.08, 0.06), (sx*0.2, 1.5, 0.35), COLORS["snow_white"], name="eye")
        sc.create_part("sphere", (0.04, 0.04, 0.04), (sx*0.2, 1.5, 0.4), COLORS["penguin_black"], name="pupil")
        sc.create_part("sphere", (0.2, 0.5, 0.25), (sx*0.55, 0.55, 0.05), body_c, name="flipper", rotation=(0,0,sx*0.3))
    sc.create_part("sphere", (0.25, 0.1, 0.25), (0.0, 1.85, 0.0), gold_c, name="crown")
    sc.create_part("sphere", (0.55, 0.75, 0.45), (0.0, 0.6, 0.2), COLORS["snow_white"], name="belly")

def build_seal():
    body_c = COLORS["ice_blue"]
    belly_c = COLORS["snow_white"]
    sc.create_part("sphere", (0.8, 1.1, 0.75), (0.0, 0.55, 0.0), body_c, name="body")
    sc.create_part("sphere", (0.5, 0.45, 0.5), (0.0, 1.25, 0.1), body_c, name="head")
    sc.create_part("sphere", (0.35, 0.3, 0.3), (0.0, 1.2, 0.3), belly_c, name="belly_face")
    for sx in [-1.0, 1.0]:
        sc.create_part("sphere", (0.08, 0.08, 0.06), (sx*0.16, 1.3, 0.3), COLORS["snow_white"], name="eye")
        sc.create_part("sphere", (0.04, 0.04, 0.04), (sx*0.16, 1.3, 0.35), COLORS["penguin_black"], name="pupil")
        sc.create_part("sphere", (0.15, 0.5, 0.2), (sx*0.45, 0.4, 0.05), body_c, name="flipper")
        sc.create_part("sphere", (0.18, 0.15, 0.3), (sx*0.2, 0.05, 0.15), body_c, name="foot")
    for sp in [(0.2,0.8,0.35), (-0.25,0.7,0.32), (0.15,0.5,0.38), (-0.1,0.9,0.3)]:
        sc.create_part("sphere", (0.06,0.06,0.04), sp, COLORS["deep_blue"], name="spot")

def build_owl():
    body_c = COLORS["snow_white"]
    wing_c = COLORS["ice_blue"]
    beak_c = COLORS["gold"]
    sc.create_part("sphere", (0.9, 1.5, 0.8), (0.0, 0.9, 0.0), body_c, name="body")
    sc.create_part("sphere", (0.75, 0.7, 0.7), (0.0, 1.45, 0.1), body_c, name="head")
    for sx in [-1.0, 1.0]:
        sc.create_part("sphere", (0.25, 0.25, 0.15), (sx*0.2, 1.5, 0.4), COLORS["gold"], name="eye")
        sc.create_part("sphere", (0.12, 0.12, 0.08), (sx*0.2, 1.5, 0.48), COLORS["penguin_black"], name="pupil")
        sc.create_part("cone", (0.12, 0.2, 0.12), (sx*0.28, 1.85, 0.05), body_c, name="tuft")
        sc.create_part("sphere", (0.15, 0.8, 0.4), (sx*0.5, 0.95, 0.0), wing_c, name="wing", rotation=(0,0,sx*0.2))
        sc.create_part("sphere", (0.18, 0.12, 0.3), (sx*0.2, 0.05, 0.2), body_c, name="foot")
    sc.create_part("cone", (0.15, 0.2, 0.15), (0.0, 1.38, 0.5), beak_c, name="beak", rotation=(1.57,0,0))
    sc.create_part("sphere", (0.5, 0.85, 0.4), (0.0, 0.85, 0.15), COLORS["snow_white"], name="belly")

def build_hare():
    fur = COLORS["snow_white"]
    pink = COLORS["beak_orange"]
    sc.create_part("sphere", (0.75, 1.0, 0.8), (0.0, 0.7, 0.0), fur, name="body")
    sc.create_part("sphere", (0.55, 0.5, 0.55), (0.0, 1.35, 0.15), fur, name="head")
    for sx in [-1.0, 1.0]:
        sc.create_part("sphere", (0.14, 0.6, 0.1), (sx*0.18, 1.8, 0.1), fur, name="ear")
        sc.create_part("sphere", (0.08, 0.45, 0.06), (sx*0.18, 1.8, 0.15), pink, name="ear_inner")
        sc.create_part("sphere", (0.08, 0.08, 0.06), (sx*0.16, 1.4, 0.38), COLORS["snow_white"], name="eye")
        sc.create_part("sphere", (0.04, 0.04, 0.04), (sx*0.16, 1.4, 0.42), COLORS["penguin_black"], name="pupil")
        sc.create_part("sphere", (0.3, 0.16, 0.56), (sx*0.25, 0.08, 0.2), fur, name="leg")
        sc.create_part("sphere", (0.12, 0.34, 0.16), (sx*0.2, 0.78, 0.38), fur, name="arm")
    sc.create_part("sphere", (0.1, 0.08, 0.08), (0.0, 1.32, 0.42), pink, name="nose")
    sc.create_part("sphere", (0.22, 0.22, 0.22), (0.0, 0.5, -0.45), COLORS["snow_white"], name="tail")
    sc.create_part("sphere", (0.45, 0.6, 0.4), (0.0, 0.65, 0.15), COLORS["snow_white"], name="belly")

def build_arctic_fox():
    fur = COLORS["snow_white"]
    blue = COLORS["ice_blue"]
    dark = COLORS["deep_blue"]
    sc.create_part("sphere", (0.7, 0.9, 0.85), (0.0, 0.75, 0.0), fur, name="body")
    sc.create_part("sphere", (0.5, 0.45, 0.5), (0.0, 1.3, 0.2), fur, name="head")
    sc.create_part("sphere", (0.25, 0.2, 0.25), (0.0, 1.28, 0.4), COLORS["snow_white"], name="snout")
    for sx in [-1.0, 1.0]:
        sc.create_part("cone", (0.15, 0.25, 0.15), (sx*0.2, 1.65, 0.15), fur, name="ear")
        sc.create_part("sphere", (0.07, 0.07, 0.05), (sx*0.15, 1.35, 0.4), COLORS["snow_white"], name="eye")
        sc.create_part("sphere", (0.035, 0.035, 0.03), (sx*0.15, 1.35, 0.43), dark, name="pupil")
        sc.create_part("sphere", (0.18, 0.4, 0.22), (sx*0.28, 0.15, 0.1), fur, name="leg")
    sc.create_part("sphere", (0.08, 0.06, 0.06), (0.0, 1.28, 0.48), dark, name="nose")
    sc.create_part("sphere", (0.25, 0.25, 0.6), (0.0, 0.55, -0.55), fur, name="tail", rotation=(0.5,0,0))
    sc.create_part("sphere", (0.2, 0.2, 0.25), (0.0, 0.75, -0.9), blue, name="tail_tip", rotation=(0.5,0,0))
    sc.create_part("sphere", (0.4, 0.5, 0.35), (0.0, 0.7, 0.12), COLORS["snow_white"], name="belly")

def build_beluga():
    body_c = COLORS["snow_white"]
    blue = COLORS["ice_blue"]
    sc.create_part("sphere", (0.85, 1.4, 0.75), (0.0, 0.85, 0.0), body_c, name="body")
    sc.create_part("sphere", (0.55, 0.4, 0.5), (0.0, 1.65, 0.1), body_c, name="head")
    sc.create_part("sphere", (0.4, 0.3, 0.35), (0.0, 1.8, 0.05), blue, name="melon")
    for sx in [-1.0, 1.0]:
        sc.create_part("sphere", (0.07, 0.07, 0.05), (sx*0.25, 1.6, 0.35), COLORS["snow_white"], name="eye")
        sc.create_part("sphere", (0.035, 0.035, 0.03), (sx*0.25, 1.6, 0.38), COLORS["deep_blue"], name="pupil")
        sc.create_part("sphere", (0.12, 0.35, 0.25), (sx*0.5, 0.8, 0.1), body_c, name="fin", rotation=(0,0,sx*0.5))
    sc.create_part("sphere", (0.2, 0.04, 0.06), (0.0, 1.5, 0.4), COLORS["deep_blue"], name="smile")
    sc.create_part("sphere", (0.3, 0.4, 0.3), (0.0, 0.3, -0.4), body_c, name="tail_stock")
    sc.create_part("sphere", (0.55, 0.1, 0.25), (0.0, 0.35, -0.65), body_c, name="fluke", rotation=(0,0,0.3))
    sc.create_part("sphere", (0.55, 0.1, 0.25), (0.0, 0.35, -0.65), body_c, name="fluke2", rotation=(0,0,-0.3))
    sc.create_part("sphere", (0.5, 0.8, 0.4), (0.0, 0.8, 0.15), COLORS["snow_white"], name="belly")

def build_narwhal():
    body_c = COLORS["ice_blue"]
    tusk_c = COLORS["snow_white"]
    sc.create_part("sphere", (0.85, 1.4, 0.75), (0.0, 0.85, 0.0), body_c, name="body")
    sc.create_part("sphere", (0.5, 0.35, 0.45), (0.0, 1.6, 0.1), body_c, name="head")
    sc.create_part("cone", (0.15, 1.0, 0.15), (0.0, 1.9, 0.4), tusk_c, name="tusk", rotation=(1.3, 0, 0))
    for sx in [-1.0, 1.0]:
        sc.create_part("sphere", (0.07, 0.07, 0.05), (sx*0.2, 1.6, 0.3), COLORS["snow_white"], name="eye")
        sc.create_part("sphere", (0.035, 0.035, 0.03), (sx*0.2, 1.6, 0.33), COLORS["deep_blue"], name="pupil")
        sc.create_part("sphere", (0.12, 0.35, 0.25), (sx*0.5, 0.8, 0.1), body_c, name="fin", rotation=(0,0,sx*0.5))
    sc.create_part("sphere", (0.18, 0.04, 0.06), (0.0, 1.5, 0.38), COLORS["deep_blue"], name="smile")
    sc.create_part("sphere", (0.3, 0.4, 0.3), (0.0, 0.3, -0.4), body_c, name="tail_stock")
    sc.create_part("sphere", (0.55, 0.1, 0.25), (0.0, 0.35, -0.65), body_c, name="fluke", rotation=(0,0,0.3))
    sc.create_part("sphere", (0.55, 0.1, 0.25), (0.0, 0.35, -0.65), body_c, name="fluke2", rotation=(0,0,-0.3))
    sc.create_part("sphere", (0.5, 0.8, 0.4), (0.0, 0.8, 0.15), COLORS["snow_white"], name="belly")

def build_snow_leopard():
    body_c = COLORS["snow_white"]
    spot_c = COLORS["deep_blue"]
    pupil_c = COLORS["penguin_black"]
    sc.create_part("sphere", (0.8, 1.2, 0.9), (0.0, 0.9, 0.0), body_c, name="body")
    sc.create_part("sphere", (0.6, 0.55, 0.6), (0.0, 1.5, 0.1), body_c, name="head")
    for sx in [-1.0, 1.0]:
        sc.create_part("sphere", (0.08, 0.08, 0.06), (sx*0.18, 1.5, 0.3), body_c, name="eye")
        sc.create_part("sphere", (0.04, 0.04, 0.04), (sx*0.18, 1.5, 0.35), pupil_c, name="pupil")
        sc.create_part("sphere", (0.15, 0.4, 0.12), (sx*0.35, 1.5, 0.0), body_c, name="ear", rotation=(0,0,sx*0.3))
        sc.create_part("sphere", (0.06, 0.06, 0.04), (sx*0.25, 0.9, 0.4), spot_c, name="spot")
    sc.create_part("sphere", (0.5, 0.75, 0.4), (0.0, 0.85, 0.15), body_c, name="belly")
    sc.create_part("cylinder", (0.15, 0.6, 0.15), (0.0, 0.5, -0.5), body_c, name="tail", rotation=(0.3,0,0))

def build_yeti():
    body_c = COLORS["snow_white"]
    pupil_c = COLORS["penguin_black"]
    sc.create_part("sphere", (1.0, 1.4, 1.0), (0.0, 1.0, 0.0), body_c, name="body")
    sc.create_part("sphere", (0.7, 0.65, 0.7), (0.0, 1.8, 0.1), body_c, name="head")
    for sx in [-1.0, 1.0]:
        sc.create_part("sphere", (0.08, 0.08, 0.06), (sx*0.2, 1.85, 0.35), body_c, name="eye")
        sc.create_part("sphere", (0.04, 0.04, 0.04), (sx*0.2, 1.85, 0.4), pupil_c, name="pupil")
        sc.create_part("sphere", (0.3, 0.4, 0.25), (sx*0.4, 1.0, 0.0), body_c, name="arm", rotation=(0,0,sx*0.3))
        sc.create_part("sphere", (0.2, 0.2, 0.2), (sx*0.25, 0.35, 0.1), body_c, name="foot")
    sc.create_part("sphere", (0.55, 0.8, 0.45), (0.0, 1.75, 0.15), body_c, name="belly")

heroes = {
    "polar_bear": build_polar_bear,
    "walrus": build_walrus,
    "seal": build_seal,
    "snow_leopard": build_snow_leopard,
    "owl": build_owl,
    "hare": build_hare,
    "arctic_fox": build_arctic_fox,
    "beluga": build_beluga,
    "narwhal": build_narwhal,
    "yeti": build_yeti,
}

for name, builder in heroes.items():
    print("\n=== Building", name, "===")
    build_and_export(name, builder)

print("\nAll heroes built!")
