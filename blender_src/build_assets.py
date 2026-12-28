"""Build every low-poly model for "Ice Rink Rumble" in Blender and export GLB.

Run from the project root:
    blender --background --python blender_src/build_assets.py

The script is deterministic. It builds each asset in a clean scene, saves a
.blend source next to this file, and writes a .glb into assets/models/.
Units: 1 Blender unit = 1 metre. Characters look along -Y in Blender, which
becomes +Z after the glTF axis conversion (so +Z is "forward" in Godot).
"""
import math
import os
import random
import sys

import bpy
from mathutils import Euler, Matrix, Vector

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "models")
SRC = os.path.join(ROOT, "blender_src")
os.makedirs(OUT, exist_ok=True)
os.makedirs(SRC, exist_ok=True)

FPS = 24
random.seed(20261226)


# ---------------------------------------------------------------------------
# Generic helpers
# ---------------------------------------------------------------------------

def reset_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.fps = FPS
    scene.unit_settings.system = 'METRIC'
    scene.unit_settings.scale_length = 1.0


def rgba(hex_color, alpha=1.0):
    h = hex_color.lstrip('#')
    return (int(h[0:2], 16) / 255.0, int(h[2:4], 16) / 255.0,
            int(h[4:6], 16) / 255.0, alpha)


def make_mat(name, color, rough=0.55, metal=0.0, alpha=1.0, emission=None,
             emit_strength=0.0, double_sided=False):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = rgba(color, alpha)
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    bsdf.inputs["Alpha"].default_value = alpha
    if emission is not None:
        bsdf.inputs["Emission Color"].default_value = rgba(emission)
        bsdf.inputs["Emission Strength"].default_value = emit_strength
    if alpha < 1.0:
        for attr, val in (("blend_method", "BLEND"),
                          ("surface_render_method", "BLENDED")):
            try:
                setattr(mat, attr, val)
            except Exception:
                pass
    mat.use_backface_culling = not double_sided
    return mat


def apply_scale(obj):
    bpy.ops.object.select_all(action='DESELECT')
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    obj.select_set(False)


def apply_mod(obj, mod):
    bpy.ops.object.select_all(action='DESELECT')
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.modifier_apply(modifier=mod.name)
    obj.select_set(False)


def add_bevel(obj, width, segments=1):
    if width <= 0:
        return
    mod = obj.modifiers.new("Bevel", "BEVEL")
    mod.width = width
    mod.segments = segments
    mod.limit_method = 'ANGLE'
    mod.angle_limit = math.radians(40)
    apply_mod(obj, mod)


def set_smooth(obj, smooth=True):
    for p in obj.data.polygons:
        p.use_smooth = smooth


def finish(obj, mat, parts, bone=None, smooth=None):
    obj.data.materials.clear()
    if mat is not None:
        obj.data.materials.append(mat)
    if smooth is not None:
        set_smooth(obj, smooth)
    if parts is not None:
        parts.append((obj, bone))
    return obj


def sphere(name, loc, scale, mat, bone=None, parts=None, seg=12, rings=6,
           rot=(0, 0, 0), smooth=True):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=seg, ring_count=rings,
                                         radius=1.0, location=loc,
                                         rotation=rot)
    obj = bpy.context.object
    obj.name = name
    obj.scale = scale
    return finish(obj, mat, parts, bone, smooth)


def ico(name, loc, scale, mat, bone=None, parts=None, subdiv=1,
        rot=(0, 0, 0), smooth=False):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=subdiv, radius=1.0,
                                          location=loc, rotation=rot)
    obj = bpy.context.object
    obj.name = name
    obj.scale = scale
    return finish(obj, mat, parts, bone, smooth)


def cube(name, loc, dims, mat, bone=None, parts=None, rot=(0, 0, 0),
         bevel=0.0, segments=1, smooth=False):
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc, rotation=rot)
    obj = bpy.context.object
    obj.name = name
    obj.scale = dims
    apply_scale(obj)
    add_bevel(obj, bevel, segments)
    return finish(obj, mat, parts, bone, smooth)


def cone(name, loc, r1, r2, depth, mat, bone=None, parts=None, verts=6,
         rot=(0, 0, 0), smooth=False):
    bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r1, radius2=r2,
                                    depth=depth, location=loc, rotation=rot)
    obj = bpy.context.object
    obj.name = name
    return finish(obj, mat, parts, bone, smooth)


def cyl_between(name, p1, p2, r1, r2, mat, bone=None, parts=None, verts=8,
                smooth=True):
    p1 = Vector(p1)
    p2 = Vector(p2)
    delta = p2 - p1
    length = delta.length
    if length < 1e-6:
        return None
    bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r1, radius2=r2,
                                    depth=length, location=(p1 + p2) / 2.0)
    obj = bpy.context.object
    obj.name = name
    obj.rotation_mode = 'QUATERNION'
    obj.rotation_quaternion = Vector((0, 0, 1)).rotation_difference(delta.normalized())
    return finish(obj, mat, parts, bone, smooth)


def torus(name, loc, major, minor, mat, bone=None, parts=None,
          rot=(0, 0, 0), major_seg=12, minor_seg=6, smooth=True):
    bpy.ops.mesh.primitive_torus_add(major_radius=major, minor_radius=minor,
                                     major_segments=major_seg,
                                     minor_segments=minor_seg,
                                     location=loc, rotation=rot)
    obj = bpy.context.object
    obj.name = name
    return finish(obj, mat, parts, bone, smooth)


def mesh_from(name, verts, faces, mat, bone=None, parts=None, smooth=False,
              solid=0.0):
    mesh = bpy.data.meshes.new(name + "Mesh")
    mesh.from_pydata(verts, [], faces)
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    if solid > 0:
        mod = obj.modifiers.new("Solidify", "SOLIDIFY")
        mod.thickness = solid
        mod.offset = 0.0
        apply_mod(obj, mod)
    return finish(obj, mat, parts, bone, smooth)


def make_armature(name, bones):
    """bones: [(name, head, tail, parent_name_or_None), ...]"""
    arm_data = bpy.data.armatures.new(name + "Data")
    arm = bpy.data.objects.new(name, arm_data)
    bpy.context.collection.objects.link(arm)
    bpy.context.view_layer.objects.active = arm
    arm.select_set(True)
    bpy.ops.object.mode_set(mode='EDIT')
    created = {}
    for bname, head, tail, parent in bones:
        eb = arm_data.edit_bones.new(bname)
        eb.head = Vector(head)
        eb.tail = Vector(tail)
        eb.roll = 0.0
        if parent:
            eb.parent = created[parent]
            eb.use_connect = False
        created[bname] = eb
    bpy.ops.object.mode_set(mode='OBJECT')
    arm.select_set(False)
    for pb in arm.pose.bones:
        pb.rotation_mode = 'QUATERNION'
    return arm


def join_rigid(parts, name, arm, armature_name="Armature"):
    if arm is not None:
        for obj, bone in parts:
            vg = obj.vertex_groups.new(name=bone)
            vg.add(list(range(len(obj.data.vertices))), 1.0, 'REPLACE')
    bpy.ops.object.select_all(action='DESELECT')
    for obj, _ in parts:
        obj.select_set(True)
    base = parts[0][0]
    bpy.context.view_layer.objects.active = base
    bpy.ops.object.join()
    merged = bpy.context.object
    merged.name = name
    merged.data.name = name + "Mesh"
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    merged.select_set(False)
    if arm is not None:
        mod = merged.modifiers.new("Armature", "ARMATURE")
        mod.object = arm
        merged.parent = arm
        merged.matrix_parent_inverse = arm.matrix_world.inverted()
    return merged


class RigAnimator:
    def __init__(self, arm):
        self.arm = arm
        self.bones = [pb.name for pb in arm.pose.bones]
        arm.animation_data_create()
        self._prev_q = {}

    def reset_pose(self):
        for pb in self.arm.pose.bones:
            pb.rotation_mode = 'QUATERNION'
            pb.rotation_quaternion = (1, 0, 0, 0)
            pb.location = (0, 0, 0)
            pb.scale = (1, 1, 1)

    def new_action(self, name, start=1, end=25):
        self.reset_pose()
        act = bpy.data.actions.new(name)
        act.use_fake_user = True
        self.arm.animation_data.action = act
        self._prev_q = {}
        # Neutral keys on every bone make each exported clip self-contained
        # and pin the clip range to exactly [start, end].
        for pb in self.arm.pose.bones:
            self.key(pb.name, start, rot=(0, 0, 0), loc=(0, 0, 0))
            self.key(pb.name, end, rot=(0, 0, 0), loc=(0, 0, 0))
        return act

    def key(self, bone, frame, rot=None, loc=None, scale=None):
        """Key a pose delta expressed in armature-space axes (degrees, metres).

        rot=(pitch around X, roll around Y, yaw around Z); positive pitch leans
        a vertical body forward (toward -Y), positive roll leans to +X.
        scale is local (X, Y=along bone, Z), used only on vertical body bones.
        """
        pb = self.arm.pose.bones[bone]
        R = pb.bone.matrix_local.to_3x3()
        Ri = R.inverted()
        if rot is not None:
            rot_m = Euler(tuple(math.radians(a) for a in rot), 'XYZ').to_matrix()
            q = (Ri @ rot_m @ R).to_quaternion()
            prev = self._prev_q.get(bone)
            if prev is not None and prev.dot(q) < 0.0:
                q.negate()
            self._prev_q[bone] = q.copy()
            pb.rotation_quaternion = q
            pb.keyframe_insert('rotation_quaternion', frame=frame, group=bone)
        if loc is not None:
            pb.location = Ri @ Vector(loc)
            pb.keyframe_insert('location', frame=frame, group=bone)
        if scale is not None:
            pb.scale = Vector(scale)
            pb.keyframe_insert('scale', frame=frame, group=bone)


def count_tris(mesh_obj):
    mesh_obj.data.calc_loop_triangles()
    return len(mesh_obj.data.loop_triangles)


def export_glb(filename, objects, animated=False):
    path = os.path.join(OUT, filename)
    bpy.ops.object.select_all(action='DESELECT')
    for obj in objects:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = objects[0]
    kwargs = dict(
        filepath=path,
        export_format='GLB',
        use_selection=True,
        export_apply=True,
        export_yup=True,
        export_materials='EXPORT',
        export_animations=animated,
    )
    if animated:
        kwargs.update(dict(
            export_animation_mode='ACTIONS',
            export_force_sampling=True,
            export_frame_step=1,
            export_nla_strips=False,
            export_anim_single_armature=True,
            export_optimize_animation_size=False,
            export_anim_slide_to_zero=True,
        ))
    bpy.ops.export_scene.gltf(**kwargs)
    print("EXPORTED %s (%.1f KB)" % (path, os.path.getsize(path) / 1024.0))


def save_blend(name):
    path = os.path.join(SRC, name + ".blend")
    bpy.ops.wm.save_as_mainfile(filepath=path)
    print("SAVED %s" % path)


def export_character(name, arm, mesh, tris):
    print("ASSET %s: %d triangles" % (name, tris))
    save_blend(name)
    export_glb(name + ".glb", [arm, mesh], animated=True)


# ---------------------------------------------------------------------------
# HERO: humanised chibi penguin
# ---------------------------------------------------------------------------

def build_penguin():
    reset_scene()
    navy = make_mat("P_Navy", "#18243b", rough=0.5)
    navy_dark = make_mat("P_NavyDark", "#0f1728", rough=0.5)
    white = make_mat("P_White", "#f5f8ff", rough=0.62)
    orange = make_mat("P_Orange", "#ff9a2b", rough=0.42)
    orange_dark = make_mat("P_OrangeDark", "#e57b1c", rough=0.45)
    eye_mat = make_mat("P_Eye", "#080b12", rough=0.12)
    glint_mat = make_mat("P_Glint", "#ffffff", rough=0.2, emission="#ffffff", emit_strength=1.5)
    sleeve = make_mat("P_Sleeve", "#2f5286", rough=0.58)
    cuff = make_mat("P_Cuff", "#e8f3ff", rough=0.55)
    skin = make_mat("P_Hands", "#ffc495", rough=0.55)
    wood = make_mat("Gun_Wood", "#9c5b33", rough=0.62)
    wood_dark = make_mat("Gun_WoodDark", "#5c3824", rough=0.65)
    ice = make_mat("Gun_Ice", "#63cdf2", rough=0.18, metal=0.15)
    ice_light = make_mat("Gun_IceLight", "#c2f1ff", rough=0.15, emission="#61d5ff", emit_strength=0.35)
    steel = make_mat("Gun_Steel", "#3a6586", rough=0.32, metal=0.35)
    gold = make_mat("Gun_Gold", "#ffb43a", rough=0.28, metal=0.5)

    parts = []
    # --- body and belly
    sphere("Body", (0, 0, 0.66), (0.44, 0.38, 0.49), navy, "Spine", parts, seg=12, rings=6)
    sphere("Belly", (0, -0.275, 0.64), (0.31, 0.155, 0.36), white, "Spine", parts, seg=12, rings=6)
    # tiny tail at the back
    cone("Tail", (0, 0.39, 0.45), 0.15, 0.02, 0.34, navy_dark, "Spine", parts, verts=5,
         rot=(math.radians(-105), 0, 0), smooth=False)

    # --- big chibi head
    sphere("Head", (0, -0.02, 1.27), (0.49, 0.45, 0.44), navy, "Head", parts, seg=12, rings=6)
    sphere("FaceL", (-0.155, -0.39, 1.275), (0.205, 0.12, 0.24), white, "Head", parts, seg=10, rings=5)
    sphere("FaceR", (0.155, -0.39, 1.275), (0.205, 0.12, 0.24), white, "Head", parts, seg=10, rings=5)
    sphere("FaceLow", (0, -0.40, 1.16), (0.235, 0.115, 0.17), white, "Head", parts, seg=10, rings=5)

    for side in (-1, 1):
        x = 0.185 * side
        sphere("Eye", (x, -0.49, 1.335), (0.076, 0.055, 0.088), eye_mat, "Head", parts, seg=10, rings=5)
        sphere("Glint", (x - 0.022 * side, -0.537, 1.365), (0.025, 0.014, 0.029), glint_mat, "Head", parts, seg=6, rings=3)
        sphere("GlintSmall", (x + 0.028 * side, -0.536, 1.303), (0.011, 0.008, 0.012), glint_mat, "Head", parts, seg=6, rings=3)
        # determined little brows (inner ends lower)
        cube("Brow", (x, -0.505, 1.448), (0.155, 0.04, 0.042), navy_dark, "Head", parts,
             rot=(0, math.radians(16 * side), 0), bevel=0.012)
    # upper and lower beak: low-poly four-sided cones
    cone("BeakUpper", (0, -0.59, 1.205), 0.16, 0.0, 0.32, orange, "Head", parts, verts=4,
         rot=(math.radians(100), 0, 0), smooth=False)
    cone("BeakLower", (0, -0.545, 1.14), 0.105, 0.0, 0.21, orange_dark, "Head", parts, verts=4,
         rot=(math.radians(112), 0, 0), smooth=False)
    # feather tuft
    cone("TuftMid", (0, 0.0, 1.80), 0.075, 0.0, 0.24, navy, "Head", parts, verts=5,
         rot=(math.radians(-8), 0, 0))
    cone("TuftL", (-0.075, 0.02, 1.77), 0.065, 0.0, 0.20, navy, "Head", parts, verts=5,
         rot=(math.radians(-40), math.radians(24), 0))
    cone("TuftR", (0.075, 0.02, 1.77), 0.065, 0.0, 0.20, navy, "Head", parts, verts=5,
         rot=(math.radians(-40), math.radians(-24), 0))
    # cheek blush dots
    blush = make_mat("P_Blush", "#ff7f8e", rough=0.7)
    for side in (-1, 1):
        sphere("Blush", (0.355 * side, -0.385, 1.19), (0.055, 0.035, 0.035), blush, "Head", parts, seg=8, rings=4)

    # --- legs and feet
    for side, bone in ((-1, "LegL"), (1, "LegR")):
        x = 0.19 * side
        cyl_between("Leg", (x, 0.0, 0.38), (x, 0.0, 0.12), 0.09, 0.095, navy_dark, bone, parts, verts=8)
        sphere("Foot", (0.205 * side, -0.105, 0.075), (0.165, 0.255, 0.078), orange, bone, parts,
               seg=10, rings=4, rot=(0, 0, math.radians(9 * side)))
        # two toe bumps at the front
        for toe in (-1, 1):
            sphere("Toe", (0.205 * side + 0.075 * toe, -0.30, 0.065), (0.062, 0.085, 0.058), orange_dark,
                   bone, parts, seg=8, rings=4)

    # --- human arms with sleeves and bare hands
    # right arm (holds the trigger grip)
    shoulder_r = Vector((0.42, 0.0, 0.96))
    elbow_r = Vector((0.56, -0.18, 0.81))
    wrist_r = Vector((0.39, -0.40, 0.87))
    hand_r = Vector((0.315, -0.47, 0.885))
    sphere("ShoulderR", shoulder_r, (0.155, 0.155, 0.155), sleeve, "ArmR", parts, seg=10, rings=5)
    cyl_between("UpperArmR", shoulder_r, elbow_r, 0.11, 0.097, sleeve, "ArmR", parts, verts=8)
    sphere("ElbowR", elbow_r, (0.102, 0.102, 0.102), sleeve, "ArmR", parts, seg=8, rings=4)
    cyl_between("ForearmR", elbow_r, wrist_r, 0.098, 0.086, sleeve, "ArmR", parts, verts=8)
    cyl_between("CuffR", elbow_r.lerp(wrist_r, 0.82), elbow_r.lerp(wrist_r, 0.98), 0.102, 0.102, cuff, "ArmR", parts, verts=8)
    sphere("HandR", hand_r, (0.11, 0.11, 0.102), skin, "ArmR", parts, seg=10, rings=5)
    # thumb
    sphere("ThumbR", (0.285, -0.525, 0.925), (0.045, 0.06, 0.045), skin, "ArmR", parts, seg=8, rings=4)

    # left arm (supports the fore-end)
    shoulder_l = Vector((-0.42, 0.0, 0.96))
    elbow_l = Vector((-0.28, -0.31, 0.80))
    wrist_l = Vector((0.11, -0.57, 0.84))
    hand_l = Vector((0.20, -0.60, 0.845))
    sphere("ShoulderL", shoulder_l, (0.155, 0.155, 0.155), sleeve, "ArmL", parts, seg=10, rings=5)
    cyl_between("UpperArmL", shoulder_l, elbow_l, 0.11, 0.097, sleeve, "ArmL", parts, verts=8)
    sphere("ElbowL", elbow_l, (0.102, 0.102, 0.102), sleeve, "ArmL", parts, seg=8, rings=4)
    cyl_between("ForearmL", elbow_l, wrist_l, 0.098, 0.086, sleeve, "ArmL", parts, verts=8)
    cyl_between("CuffL", elbow_l.lerp(wrist_l, 0.84), elbow_l.lerp(wrist_l, 0.98), 0.102, 0.102, cuff, "ArmL", parts, verts=8)
    sphere("HandL", hand_l, (0.108, 0.108, 0.10), skin, "ArmL", parts, seg=10, rings=5)
    sphere("ThumbL", (0.23, -0.555, 0.91), (0.045, 0.055, 0.05), skin, "ArmL", parts, seg=8, rings=4)

    # --- "Fish Launcher" (Weapon bone, follows the right arm)
    gx = 0.31
    cube("GunStock", (gx, -0.365, 0.96), (0.205, 0.40, 0.205), wood, "Weapon", parts, bevel=0.04, segments=1)
    cube("GunButt", (gx, -0.165, 0.955), (0.235, 0.06, 0.24), navy_dark, "Weapon", parts, bevel=0.025)
    cube("GunGrip", (gx, -0.425, 0.79), (0.125, 0.15, 0.27), wood_dark, "Weapon", parts, rot=(math.radians(-14), 0, 0), bevel=0.03)
    cube("GunShroud", (gx, -0.64, 1.005), (0.235, 0.25, 0.225), steel, "Weapon", parts, bevel=0.035)
    cyl_between("GunBarrel", (gx, -0.72, 1.005), (gx, -1.19, 1.005), 0.105, 0.098, ice, "Weapon", parts, verts=10)
    torus("MuzzleRing", (gx, -1.20, 1.005), 0.125, 0.04, gold, "Weapon", parts,
          rot=(math.radians(90), 0, 0), major_seg=12, minor_seg=6)
    torus("BarrelBand", (gx, -0.90, 1.005), 0.11, 0.025, steel, "Weapon", parts,
          rot=(math.radians(90), 0, 0), major_seg=10, minor_seg=5)
    cube("GunRail", (gx, -0.77, 1.135), (0.055, 0.29, 0.035), steel, "Weapon", parts, bevel=0.012)
    cube("FrontSight", (gx, -1.10, 1.15), (0.035, 0.05, 0.095), orange, "Weapon", parts, bevel=0.012)
    cube("ForeGrip", (gx - 0.035, -0.63, 0.855), (0.11, 0.15, 0.14), wood_dark, "Weapon", parts, bevel=0.03)
    # little frozen fish mascot mounted on the rail
    sphere("CharmFish", (gx, -0.63, 1.235), (0.062, 0.16, 0.072), ice_light, "Weapon", parts, seg=8, rings=4)
    cyl_between("CharmTail", (gx, -0.50, 1.235), (gx, -0.385, 1.255), 0.072, 0.0, ice_light, "Weapon", parts, verts=4, smooth=False)
    sphere("CharmEye", (gx + 0.058, -0.745, 1.25), (0.02, 0.024, 0.024), eye_mat, "Weapon", parts, seg=6, rings=3)

    # --- armature: Root -> Pelvis -> Spine -> Head/Arms/Weapon, Pelvis -> Legs
    arm = make_armature("Rig", [
        ("Root", (0, 0, 0), (0, 0, 0.2), None),
        ("Pelvis", (0, 0, 0.36), (0, 0, 0.58), "Root"),
        ("Spine", (0, 0, 0.58), (0, 0, 1.0), "Pelvis"),
        ("Head", (0, 0, 1.0), (0, 0, 1.7), "Spine"),
        ("ArmL", (-0.42, 0, 0.96), (-0.28, -0.31, 0.80), "Spine"),
        ("ArmR", (0.42, 0, 0.96), (0.56, -0.18, 0.81), "Spine"),
        ("Weapon", (0.31, -0.44, 0.86), (0.31, -1.0, 0.98), "ArmR"),
        ("LegL", (-0.19, 0, 0.36), (-0.19, 0, 0.10), "Pelvis"),
        ("LegR", (0.19, 0, 0.36), (0.19, 0, 0.10), "Pelvis"),
    ])
    mesh = join_rigid(parts, "Penguin", arm)
    tris = count_tris(mesh)

    rig = RigAnimator(arm)

    # --- idle: soft breathing, 2 s loop
    rig.new_action("idle", 1, 49)
    for f, bob, roll, hx, hy in ((13, 0.022, 1.6, -2.0, 3.0), (25, 0.0, 0.0, 1.0, 0.0),
                                 (37, 0.018, -1.6, -1.5, -3.0)):
        rig.key("Pelvis", f, rot=(0, roll, 0), loc=(0, 0, bob))
        rig.key("Spine", f, rot=(1.0, 0, 0), scale=(1.0, 1.0 + bob, 1.0))
        rig.key("Head", f, rot=(hx, hy, 0))
        rig.key("ArmL", f, rot=(2.0, 0, 1.5))
        rig.key("ArmR", f, rot=(-1.5, 0, 0))
        rig.key("Weapon", f, loc=(0, 0, bob * 0.6))

    # --- run: brisk waddle, 1 s loop (two steps)
    rig.new_action("run", 1, 25)
    for f, phase, bob in ((1, 0, 0.0), (7, 1, 0.055), (13, 2, 0.0), (19, 3, 0.055), (25, 0, 0.0)):
        if phase in (0, 2):
            s = -1 if phase == 0 else 1
            rig.key("Pelvis", f, rot=(6, 8 * s, -8 * s), loc=(0, 0, bob))
            rig.key("Spine", f, rot=(4, 2 * s, 4 * s))
            rig.key("Head", f, rot=(-5, -7 * s, 7 * s))
            rig.key("LegL", f, rot=(-32 * s, 0, 0))
            rig.key("LegR", f, rot=(32 * s, 0, 0))
            rig.key("ArmL", f, rot=(10 * s, 0, -4 * s))
            rig.key("ArmR", f, rot=(-4 * s, 0, 0))
            rig.key("Weapon", f, rot=(3 * s, 0, 0), loc=(0, 0, 0.0))
        else:
            rig.key("Pelvis", f, rot=(6, 0, 0), loc=(0, 0, bob))
            rig.key("Spine", f, rot=(4, 0, 0))
            rig.key("Head", f, rot=(-5, 0, 0))
            rig.key("LegL", f, rot=(0, 0, 0))
            rig.key("LegR", f, rot=(0, 0, 0))
            rig.key("ArmL", f, rot=(0, 0, 0))
            rig.key("ArmR", f, rot=(0, 0, 0))
            rig.key("Weapon", f, rot=(0, 0, 0), loc=(0, 0, 0.025))
        rig.key("Root", f, rot=(0, 0, 0))

    # --- attack: recoil kick, 0.5 s
    rig.new_action("attack", 1, 13)
    rig.key("Spine", 3, rot=(-5, 0, 0))
    rig.key("Spine", 6, rot=(2.5, 0, 0))
    rig.key("Spine", 9, rot=(-0.5, 0, 0))
    rig.key("Head", 3, rot=(4, 0, 0))
    rig.key("Head", 6, rot=(-2, 0, 0))
    rig.key("Pelvis", 3, loc=(0, 0.025, -0.02))
    rig.key("Pelvis", 6, loc=(0, 0, 0.015))
    rig.key("ArmL", 3, rot=(-4, 0, 0))
    rig.key("ArmL", 6, rot=(2, 0, 0))
    rig.key("ArmR", 3, rot=(-6, 0, 0))
    rig.key("ArmR", 6, rot=(2, 0, 0))
    rig.key("Weapon", 3, rot=(-9, 0, 0), loc=(0, 0.13, 0.025))
    rig.key("Weapon", 6, rot=(3, 0, 0), loc=(0, 0.035, 0.0))
    rig.key("Weapon", 9, rot=(-1, 0, 0), loc=(0, 0.008, 0.0))

    # --- hit: quick flinch, 0.375 s
    rig.new_action("hit", 1, 9)
    rig.key("Pelvis", 2, rot=(0, 5, 0), loc=(0, 0.03, -0.05), scale=(1.06, 0.92, 1.06))
    rig.key("Pelvis", 5, rot=(0, -2, 0), loc=(0, 0, 0.0), scale=(0.98, 1.02, 0.98))
    rig.key("Spine", 2, rot=(-13, 0, 7))
    rig.key("Spine", 5, rot=(4, 0, -3))
    rig.key("Head", 2, rot=(-9, 0, 9))
    rig.key("Head", 5, rot=(3, 0, -4))
    rig.key("ArmL", 2, rot=(-12, 0, 0))
    rig.key("ArmR", 2, rot=(-9, 0, 0))
    rig.key("Weapon", 2, rot=(10, 0, 0), loc=(0, -0.03, -0.02))

    # --- death: falls on its back, 1 s (holds the last pose)
    rig.new_action("death", 1, 25)
    rig.key("Pelvis", 4, rot=(-12, 0, 0), loc=(0, 0.08, 0.02))
    rig.key("Head", 4, rot=(-10, 0, 0))
    rig.key("ArmL", 4, rot=(-25, 0, 0))
    rig.key("ArmR", 4, rot=(-20, 0, 0))
    rig.key("Weapon", 4, rot=(-10, 0, 0), loc=(0, 0.02, 0.03))
    rig.key("Pelvis", 12, rot=(-58, 0, 0), loc=(0, 0.30, -0.20), scale=(1.04, 0.94, 1.04))
    rig.key("Spine", 12, rot=(-12, 0, 0))
    rig.key("Head", 12, rot=(16, 0, 0))
    rig.key("LegL", 12, rot=(-25, 0, 0))
    rig.key("LegR", 12, rot=(-18, 0, 0))
    rig.key("ArmL", 12, rot=(-65, 0, 15))
    rig.key("ArmR", 12, rot=(-45, 0, -10))
    rig.key("Weapon", 12, rot=(25, 0, 0), loc=(0, -0.03, 0.05))
    rig.key("Pelvis", 20, rot=(-88, 0, 0), loc=(0, 0.46, -0.33), scale=(1.0, 1.0, 1.0))
    rig.key("Spine", 20, rot=(-6, 0, 0))
    rig.key("Head", 20, rot=(22, 0, 0))
    rig.key("LegL", 20, rot=(-38, 0, 0))
    rig.key("LegR", 20, rot=(-30, 0, 0))
    rig.key("ArmL", 20, rot=(-72, 0, 22))
    rig.key("ArmR", 20, rot=(-52, 0, -16))
    rig.key("Weapon", 20, rot=(30, 0, 0), loc=(0, -0.04, 0.07))
    # Hold the final pose on frame 25 (no return to neutral).
    rig.key("Pelvis", 25, rot=(-88, 0, 0), loc=(0, 0.46, -0.33), scale=(1.0, 1.0, 1.0))
    rig.key("Spine", 25, rot=(-6, 0, 0))
    rig.key("Head", 25, rot=(22, 0, 0))
    rig.key("LegL", 25, rot=(-38, 0, 0))
    rig.key("LegR", 25, rot=(-30, 0, 0))
    rig.key("ArmL", 25, rot=(-72, 0, 22))
    rig.key("ArmR", 25, rot=(-52, 0, -16))
    rig.key("Weapon", 25, rot=(30, 0, 0), loc=(0, -0.04, 0.07))

    arm.animation_data.action = bpy.data.actions["idle"]
    bpy.context.scene.frame_set(1)
    export_character("penguin", arm, mesh, tris)


# ---------------------------------------------------------------------------
# ENEMY 1: jelly slime
# ---------------------------------------------------------------------------

def build_slime():
    reset_scene()
    jelly = make_mat("Slime_Jelly", "#2fcb52", rough=0.16, alpha=0.86, emission="#16803a", emit_strength=0.3)
    core = make_mat("Slime_Core", "#137a39", rough=0.35)
    eye_w = make_mat("Slime_EyeWhite", "#fbfffb", rough=0.3)
    pupil = make_mat("Slime_Pupil", "#0b1a12", rough=0.15)
    mouth = make_mat("Slime_Mouth", "#146b37", rough=0.4)
    cheek = make_mat("Slime_Cheek", "#ff8fb0", rough=0.6, alpha=0.8)
    bubble = make_mat("Slime_Bubble", "#a8f4bb", rough=0.08, alpha=0.55)

    parts = []
    sphere("Jelly", (0, 0, 0.47), (0.55, 0.51, 0.47), jelly, "Body", parts, seg=12, rings=6)
    ico("Core", (0, 0.02, 0.40), (0.28, 0.26, 0.25), core, "Body", parts, subdiv=1, smooth=True)
    # a little crown-like blob on top
    sphere("Crown", (0.03, 0.03, 0.87), (0.21, 0.19, 0.14), jelly, "Body", parts, seg=10, rings=4)
    sphere("Bubble1", (-0.24, -0.05, 0.79), (0.085, 0.085, 0.085), bubble, "Body", parts, seg=8, rings=4)
    sphere("Bubble2", (0.27, 0.10, 0.68), (0.06, 0.06, 0.06), bubble, "Body", parts, seg=8, rings=4)
    for side in (-1, 1):
        sphere("EyeWhite", (0.195 * side, -0.435, 0.61), (0.135, 0.08, 0.155), eye_w, "Body", parts, seg=10, rings=5)
        sphere("Pupil", (0.185 * side, -0.505, 0.60), (0.07, 0.045, 0.088), pupil, "Body", parts, seg=8, rings=4)
        sphere("Glint", (0.165 * side, -0.548, 0.638), (0.024, 0.012, 0.026), eye_w, "Body", parts, seg=6, rings=3)
        sphere("Cheek", (0.365 * side, -0.36, 0.47), (0.075, 0.035, 0.042), cheek, "Body", parts, seg=8, rings=4)
    sphere("Mouth", (0, -0.49, 0.385), (0.10, 0.04, 0.055), mouth, "Body", parts, seg=10, rings=4)
    # smooth melted base: the slime has no legs, only one soft body blob
    sphere("BaseSkirt", (0, 0, 0.12), (0.63, 0.585, 0.13), jelly, "Body", parts, seg=14, rings=6)

    arm = make_armature("Rig", [("Root", (0, 0, 0), (0, 0, 0.2), None),
                                ("Body", (0, 0, 0.0), (0, 0, 0.9), "Root")])
    mesh = join_rigid(parts, "Slime", arm)
    tris = count_tris(mesh)
    rig = RigAnimator(arm)
    rig.new_action("idle", 1, 25)
    for f, bob, s, sz_up in ((7, -0.045, 1.10, 0.87), (13, 0.065, 0.93, 1.11), (19, -0.025, 1.05, 0.94)):
        rig.key("Body", f, loc=(0, 0, bob), scale=(s, sz_up, s))
        rig.key("Body", f, rot=(0, 0, math.sin(f * 0.7) * 5.0))
    export_character("slime", arm, mesh, tris)


# ---------------------------------------------------------------------------
# ENEMY 2: vampire bat
# ---------------------------------------------------------------------------

def build_bat():
    reset_scene()
    purple = make_mat("Bat_Purple", "#7b3fe4", rough=0.42)
    purple_dark = make_mat("Bat_PurpleDark", "#472385", rough=0.5)
    membrane = make_mat("Bat_Membrane", "#a35af2", rough=0.45, double_sided=True)
    membrane_in = make_mat("Bat_MembraneInner", "#ff5fc8", rough=0.5, double_sided=True)
    ear_in = make_mat("Bat_EarInner", "#ff8ad8", rough=0.5)
    eye_m = make_mat("Bat_Eye", "#ffd84a", rough=0.2, emission="#ffb300", emit_strength=0.9)
    pupil = make_mat("Bat_Pupil", "#1a0b25", rough=0.2)
    fang = make_mat("Bat_Fang", "#fff8ee", rough=0.3)
    nose = make_mat("Bat_Nose", "#ff7fc4", rough=0.4)

    parts = []
    # torso tilted forward, bat hangs in flight
    sphere("Torso", (0, 0.05, 0.93), (0.24, 0.25, 0.30), purple, "Body", parts, seg=10, rings=5,
           rot=(math.radians(-12), 0, 0))
    sphere("Chest", (0, -0.10, 0.90), (0.17, 0.12, 0.20), purple_dark, "Body", parts, seg=10, rings=4)
    sphere("Head", (0, -0.06, 1.25), (0.225, 0.215, 0.205), purple, "Body", parts, seg=10, rings=5)
    # ears
    for side in (-1, 1):
        cone("Ear", (0.125 * side, -0.02, 1.49), 0.10, 0.0, 0.26, purple, "Body", parts, verts=4,
             rot=(math.radians(-8), math.radians(14 * side), 0), smooth=False)
        cone("EarInner", (0.12 * side, -0.085, 1.47), 0.058, 0.0, 0.17, ear_in, "Body", parts, verts=4,
             rot=(math.radians(-12), math.radians(14 * side), 0), smooth=False)
        sphere("Eye", (0.09 * side, -0.245, 1.29), (0.062, 0.04, 0.07), eye_m, "Body", parts, seg=8, rings=4)
        sphere("Pupil", (0.088 * side, -0.281, 1.29), (0.016, 0.02, 0.058), pupil, "Body", parts, seg=6, rings=3)
        # little fangs
        cone("Fang", (0.055 * side, -0.26, 1.105), 0.032, 0.0, 0.10, fang, "Body", parts, verts=4,
             rot=(math.radians(180), 0, 0), smooth=False)
        # feet
        cone("Foot", (0.10 * side, 0.06, 0.63), 0.045, 0.0, 0.15, purple_dark, "Body", parts, verts=4,
             rot=(math.radians(180), 0, 0), smooth=False)
    sphere("Nose", (0, -0.285, 1.19), (0.042, 0.035, 0.035), nose, "Body", parts, seg=8, rings=4)

    # wings: point list for the right wing (+X), mirrored for the left
    # the wing lies roughly in the XZ plane with a slight backward sweep (+Y)
    wing_pts = [
        (0.15, 0.08, 1.05),   # shoulder (root)
        (0.42, 0.08, 1.43),   # wrist / top joint
        (0.64, 0.12, 1.37),   # first finger
        (1.05, 0.20, 1.20),   # wing tip
        (0.90, 0.22, 0.96),   # outer scallop tip
        (0.78, 0.18, 1.06),   # notch
        (0.64, 0.16, 0.82),   # inner scallop tip
        (0.48, 0.12, 0.96),   # notch
        (0.32, 0.10, 0.77),   # bottom tip near body
        (0.24, 0.08, 0.92),   # inner
    ]
    wing_faces = [(0, 1, 2), (0, 2, 3), (3, 4, 5), (3, 5, 2), (5, 6, 7), (5, 7, 3), (7, 8, 9), (7, 9, 5), (0, 9, 7), (0, 7, 2), (0, 2, 1)]
    # simpler robust fan triangulation around root / inner points
    wing_faces = [
        (0, 1, 2), (0, 2, 3), (2, 4, 3), (2, 5, 4), (5, 6, 4), (5, 7, 6),
        (0, 3, 4), (0, 4, 5), (0, 5, 6), (0, 6, 7), (0, 7, 8), (0, 8, 9),
    ]
    # inner membrane: slightly inset, moved forward so it is visible from the front
    inner_pts = [
        (0.22, -0.005, 1.02), (0.44, -0.005, 1.33), (0.62, 0.005, 1.28),
        (0.92, 0.04, 1.17), (0.83, 0.05, 1.00), (0.74, 0.04, 1.07),
        (0.63, 0.03, 0.89), (0.50, 0.02, 1.00), (0.36, 0.01, 0.84), (0.29, 0.0, 0.94),
    ]
    for side, bone in ((1, "WingR"), (-1, "WingL")):
        verts = [(x * side, y, z) for (x, y, z) in wing_pts]
        faces = [tuple(reversed(f)) if side == -1 else f for f in wing_faces]
        mesh_from("Wing", verts, faces, membrane, bone, parts, smooth=True, solid=0.045)
        iverts = [(x * side, y, z) for (x, y, z) in inner_pts]
        ifaces = [tuple(reversed(f)) if side == -1 else f for f in wing_faces]
        mesh_from("WingInner", iverts, ifaces, membrane_in, bone, parts, smooth=True)
        # wing arm bones (thicker leading edge)
        cyl_between("WingArmA", (0.18 * side, 0.075, 1.06), (0.42 * side, 0.075, 1.42), 0.05, 0.042, purple_dark, bone, parts, verts=6)
        cyl_between("WingArmB", (0.42 * side, 0.075, 1.42), (1.03 * side, 0.19, 1.20), 0.042, 0.022, purple_dark, bone, parts, verts=6)

    arm = make_armature("Rig", [
        ("Root", (0, 0, 0), (0, 0, 0.2), None),
        ("Body", (0, 0, 0.85), (0, 0, 1.35), "Root"),
        ("WingL", (-0.18, 0.07, 1.05), (-0.85, 0.12, 1.15), "Body"),
        ("WingR", (0.18, 0.07, 1.05), (0.85, 0.12, 1.15), "Body"),
    ])
    mesh = join_rigid(parts, "Bat", arm)
    tris = count_tris(mesh)
    rig = RigAnimator(arm)
    rig.new_action("fly", 1, 13)
    # frame 1: wings raised; frame 7: wings lowered; frame 13 = frame 1
    for f, theta, bob, pitch, bank in ((1, 34, 0.05, -4, 0), (7, -28, -0.05, 5, 0), (13, 34, 0.05, -4, 0)):
        rig.key("WingR", f, rot=(0, -theta, 0))
        rig.key("WingL", f, rot=(0, theta, 0))
        rig.key("Body", f, rot=(pitch, bank, 0), loc=(0, 0, bob))
        rig.key("Root", f, loc=(0, 0, 0))
    export_character("bat", arm, mesh, tris)


# ---------------------------------------------------------------------------
# ENEMY 3: stone golem
# ---------------------------------------------------------------------------

def build_golem():
    reset_scene()
    rock = make_mat("Golem_Rock", "#717d8b", rough=0.86)
    rock_l = make_mat("Golem_RockLight", "#8d99a7", rough=0.82)
    rock_d = make_mat("Golem_RockDark", "#485462", rough=0.88)
    ice = make_mat("Golem_Ice", "#5fc8f1", rough=0.16, metal=0.1, emission="#1f9fd6", emit_strength=0.45)
    glow = make_mat("Golem_Glow", "#8cecff", rough=0.2, emission="#2ec6ff", emit_strength=2.4)
    snow = make_mat("Golem_Snow", "#e5eff9", rough=0.8)

    parts = []
    # root / body
    cube("Torso", (0, 0.02, 1.25), (1.10, 0.82, 1.15), rock, "Body", parts, rot=(math.radians(-3), 0, math.radians(2)), bevel=0.14, segments=1)
    cube("ChestPlate", (0, -0.38, 1.34), (0.66, 0.18, 0.56), rock_l, "Body", parts, rot=(0, math.radians(3), 0), bevel=0.10)
    cube("Belly", (0, -0.03, 0.72), (0.86, 0.68, 0.36), rock_d, "Body", parts, bevel=0.10)
    # glowing ice crack in the chest
    cube("CrackV", (0.02, -0.49, 1.35), (0.09, 0.05, 0.40), glow, "Body", parts, rot=(0, math.radians(15), 0), bevel=0.02)
    cube("CrackH", (-0.08, -0.495, 1.30), (0.28, 0.045, 0.075), glow, "Body", parts, rot=(0, math.radians(-20), 0), bevel=0.02)
    # head block and brow
    cube("Head", (0, -0.10, 2.04), (0.68, 0.62, 0.56), rock_l, "Body", parts, rot=(0, 0, math.radians(-3)), bevel=0.12)
    cube("Brow", (0, -0.405, 2.16), (0.72, 0.20, 0.16), rock_d, "Body", parts, bevel=0.06)
    cube("Jaw", (0, -0.39, 1.83), (0.46, 0.16, 0.17), rock_d, "Body", parts, bevel=0.05)
    for side in (-1, 1):
        cube("Eye", (0.18 * side, -0.435, 2.035), (0.13, 0.055, 0.075), glow, "Body", parts, rot=(0, math.radians(-9 * side), 0), bevel=0.025)
    # ice crystals growing from the shoulders/back
    cone("CrystalBack", (0.12, 0.46, 1.95), 0.17, 0.0, 0.62, ice, "Body", parts, verts=5,
         rot=(math.radians(-22), math.radians(10), 0), smooth=False)
    cone("CrystalBack2", (-0.24, 0.42, 1.82), 0.12, 0.0, 0.42, ice, "Body", parts, verts=5,
         rot=(math.radians(-38), math.radians(-22), 0), smooth=False)
    # snow cap
    cube("SnowCap", (0, 0.02, 2.34), (0.58, 0.52, 0.10), snow, "Body", parts, rot=(0, 0, math.radians(4)), bevel=0.06)

    # arms: boulder shoulders, chunky forearms, big fists
    for side, bone in ((1, "ArmR"), (-1, "ArmL")):
        cube("Shoulder", (0.73 * side, 0.02, 1.62), (0.52, 0.58, 0.52), rock_l, bone, parts,
             rot=(0, math.radians(8 * side), math.radians(6 * side)), bevel=0.11)
        cube("UpperArm", (0.83 * side, 0.02, 1.23), (0.38, 0.44, 0.48), rock, bone, parts,
             rot=(0, math.radians(-6 * side), 0), bevel=0.10)
        cube("Forearm", (0.88 * side, -0.05, 0.82), (0.46, 0.52, 0.56), rock, bone, parts,
             rot=(math.radians(6), math.radians(-4 * side), 0), bevel=0.11)
        cube("Fist", (0.88 * side, -0.10, 0.47), (0.52, 0.56, 0.40), rock_d, bone, parts,
             rot=(0, math.radians(4 * side), math.radians(5 * side)), bevel=0.11)
        # knuckle ice studs
        cube("KnuckleL", (0.74 * side, -0.385, 0.48), (0.14, 0.08, 0.14), ice, bone, parts, bevel=0.03)
        cube("KnuckleR", (0.99 * side, -0.385, 0.48), (0.14, 0.08, 0.14), ice, bone, parts, bevel=0.03)
        cone("ShoulderCrystal", (0.80 * side, 0.14, 1.98), 0.11, 0.0, 0.36, ice, bone, parts, verts=5,
             rot=(math.radians(-14), math.radians(18 * side), 0), smooth=False)

    # legs
    for side, bone in ((1, "LegR"), (-1, "LegL")):
        cube("Leg", (0.31 * side, 0.08, 0.38), (0.43, 0.48, 0.62), rock, bone, parts,
             rot=(0, math.radians(2 * side), 0), bevel=0.10)
        cube("FootStone", (0.31 * side, -0.08, 0.12), (0.48, 0.64, 0.24), rock_d, bone, parts, bevel=0.09)
        cube("ToeStone", (0.31 * side, -0.40, 0.12), (0.14, 0.10, 0.15), rock_l, bone, parts, bevel=0.04)

    # broken chunks / pebbles attached to shoulders for a rocky silhouette
    ico("ChunkL", (0.92, 0.22, 1.73), (0.18, 0.20, 0.18), rock_d, "ArmR", parts, subdiv=1)
    ico("ChunkR", (-0.96, 0.20, 1.70), (0.17, 0.18, 0.17), rock_d, "ArmL", parts, subdiv=1)

    arm = make_armature("Rig", [
        ("Root", (0, 0, 0), (0, 0, 0.2), None),
        ("Body", (0, 0, 0.70), (0, 0, 1.75), "Root"),
        ("ArmL", (-0.73, 0.02, 1.62), (-0.88, -0.05, 0.75), "Body"),
        ("ArmR", (0.73, 0.02, 1.62), (0.88, -0.05, 0.75), "Body"),
        ("LegL", (-0.31, 0.08, 0.68), (-0.31, 0.08, 0.05), "Body"),
        ("LegR", (0.31, 0.08, 0.68), (0.31, 0.08, 0.05), "Body"),
    ])
    mesh = join_rigid(parts, "Golem", arm)
    tris = count_tris(mesh)
    rig = RigAnimator(arm)
    rig.new_action("walk", 1, 25)
    for f, phase, bob in ((1, 0, 0.0), (7, 1, 0.07), (13, 2, 0.0), (19, 3, 0.07), (25, 0, 0.0)):
        if phase in (0, 2):
            s = -1 if phase == 0 else 1
            rig.key("Body", f, rot=(5, 3 * s, 5 * s), loc=(0, 0, bob))
            rig.key("LegL", f, rot=(20 * s, 0, 0))
            rig.key("LegR", f, rot=(-20 * s, 0, 0))
            rig.key("ArmL", f, rot=(-13 * s, 0, 0))
            rig.key("ArmR", f, rot=(13 * s, 0, 0))
        else:
            rig.key("Body", f, rot=(5, 0, 0), loc=(0, 0, bob))
            rig.key("LegL", f, rot=(0, 0, 0))
            rig.key("LegR", f, rot=(0, 0, 0))
            rig.key("ArmL", f, rot=(0, 0, 0))
            rig.key("ArmR", f, rot=(0, 0, 0))
    export_character("golem", arm, mesh, tris)


# ---------------------------------------------------------------------------
# PROJECTILE: frozen fish
# ---------------------------------------------------------------------------

def build_fish():
    reset_scene()
    ice = make_mat("Fish_Ice", "#5cd2fc", rough=0.14, metal=0.08, emission="#1fa8e8", emit_strength=1.0)
    belly = make_mat("Fish_Belly", "#c6f3ff", rough=0.25, emission="#70dcff", emit_strength=0.4)
    fin = make_mat("Fish_Fin", "#2fa9e2", rough=0.2, emission="#1284c4", emit_strength=0.5, double_sided=True)
    eye = make_mat("Fish_Eye", "#0b2030", rough=0.1)
    glint = make_mat("Fish_Glint", "#ffffff", rough=0.2, emission="#ffffff", emit_strength=2.0)

    parts = []
    # points toward -Y (forward)
    sphere("FishBody", (0, 0, 0), (0.19, 0.40, 0.21), ice, parts=parts, seg=10, rings=5)
    sphere("FishBelly", (0, -0.03, -0.07), (0.145, 0.31, 0.16), belly, parts=parts, seg=10, rings=4)
    # tail fin: forked flat wedge in the XY plane (slightly thick)
    verts = [(0.0, 0.33, 0.0), (0.0, 0.58, 0.0), (-0.22, 0.76, 0.0), (-0.07, 0.54, 0.0), (0.07, 0.54, 0.0), (0.22, 0.76, 0.0)]
    faces = [(0, 1, 2), (0, 5, 1), (0, 2, 3), (0, 4, 5), (1, 3, 2), (1, 5, 4), (0, 3, 1), (0, 1, 4)]
    mesh_from("TailFin", [(x, y, 0.0) for x, y, _ in verts], faces, fin, parts=parts, solid=0.035)
    # dorsal fin
    verts2 = [(0.0, -0.15, 0.18), (0.0, 0.10, 0.36), (0.0, 0.24, 0.17)]
    mesh_from("DorsalFin", verts2, [(0, 2, 1)], fin, parts=parts, solid=0.03)
    # side fins (flippers)
    for side in (-1, 1):
        v = [(0.16 * side, -0.08, -0.02), (0.40 * side, 0.05, -0.10), (0.17 * side, 0.13, -0.02)]
        f = [(0, 1, 2)] if side == 1 else [(2, 1, 0)]
        mesh_from("SideFin", v, f, fin, parts=parts, solid=0.025)
        sphere("FishEye", (0.148 * side, -0.27, 0.035), (0.034, 0.042, 0.042), eye, parts=parts, seg=6, rings=3)
        sphere("FishEyeGlint", (0.175 * side, -0.285, 0.05), (0.012, 0.014, 0.014), glint, parts=parts, seg=5, rings=2)
    # ice spikes / frost scales on top
    for y, s in ((-0.08, 0.10), (0.06, 0.075)):
        cone("IceSpike", (0.0, y, 0.19), s, 0.0, s * 2.2, fin, parts=parts, verts=4)
    mesh = join_rigid(parts, "IceFish", None)
    tris = count_tris(mesh)
    print("ASSET fish: %d triangles" % tris)
    save_blend("fish")
    export_glb("fish.glb", [mesh], animated=False)


# ---------------------------------------------------------------------------
# ARENA: 30 x 30 m frozen arena with perimeter cliffs, trees, crystals, drifts
# ---------------------------------------------------------------------------

def build_arena():
    reset_scene()
    rng = random.Random(7319)
    snow = make_mat("Arena_Snow", "#bdd7ec", rough=0.88)
    snow_blue = make_mat("Arena_SnowBlue", "#9fc3df", rough=0.85)
    snow_bright = make_mat("Arena_SnowBright", "#e8f3fc", rough=0.8)
    ice_ground = make_mat("Arena_IceGround", "#57b5e0", rough=0.46)
    ice_center = make_mat("Arena_IceCenter", "#6fbde4", rough=0.40)
    ice_ring = make_mat("Arena_IceRing", "#e2f5ff", rough=0.62)
    rock = make_mat("Arena_Rock", "#46586b", rough=0.9)
    rock_l = make_mat("Arena_RockLight", "#637589", rough=0.88)
    rock_d = make_mat("Arena_RockDark", "#2f3f52", rough=0.92)
    crystal = make_mat("Arena_Crystal", "#41bce9", rough=0.12, metal=0.1, emission="#1689c0", emit_strength=0.42)
    crystal_b = make_mat("Arena_CrystalBright", "#92dfff", rough=0.1, emission="#46c3f5", emit_strength=0.6)
    trunk = make_mat("Arena_Trunk", "#4c352c", rough=0.9)
    pine = make_mat("Arena_Pine", "#123f49", rough=0.82)
    pine_l = make_mat("Arena_PineLight", "#1d606c", rough=0.8)
    pine_snow = make_mat("Arena_PineSnow", "#e4f1fb", rough=0.85)
    ice_deep = make_mat("Arena_IceDeep", "#2593c7", rough=0.15, emission="#0d75a8", emit_strength=0.25)

    parts = []

    def P(obj):
        parts.append((obj, None))
        return obj

    # --- ground: 30 x 30 slab with top at z = 0
    P(cube("Ground", (0, 0, -0.20), (30.0, 30.0, 0.40), snow, bevel=0.0))
    # extra deep base to hide the horizon edge
    P(cube("GroundBase", (0, 0, -0.75), (46.0, 46.0, 1.0), snow_blue))

    # --- decorative ice rink in the middle
    P(cyl_between("CenterIce", (0, 0, 0.0), (0, 0, 0.035), 6.0, 5.9, ice_center, verts=24, smooth=True))
    P(torus("CenterRing", (0, 0, 0.045), 6.15, 0.085, ice_ring, major_seg=32, minor_seg=4))
    P(torus("CenterRingInner", (0, 0, 0.04), 3.5, 0.055, ice_ring, major_seg=24, minor_seg=4))
    P(cyl_between("CenterEmblem", (0, 0, 0.035), (0, 0, 0.055), 1.1, 1.0, ice_ground, verts=12, smooth=True))
    # fish silhouette emblem (triangle) in the middle
    emblem_pts = [(-0.55, 0.0, 0.061), (0.35, 0.38, 0.061), (0.35, -0.38, 0.061)]
    P(mesh_from("CenterFishBody", emblem_pts, [(0, 1, 2)], ice_ring))
    P(mesh_from("CenterFishTail", [(0.32, 0.0, 0.061), (0.78, 0.34, 0.061), (0.78, -0.34, 0.061)], [(0, 1, 2)], ice_ring))
    # radial cracks / inlaid lines from center ring
    for ang in (0, 45, 135, 180, 225, 315):
        a = math.radians(ang)
        p1 = (6.3 * math.cos(a), 6.3 * math.sin(a), 0.036)
        p2 = (10.5 * math.cos(a), 10.5 * math.sin(a), 0.036)
        # thin flat ice strip
        dx = p2[0] - p1[0]
        dy = p2[1] - p1[1]
        length = math.hypot(dx, dy)
        cube("IceLine", ((p1[0] + p2[0]) / 2, (p1[1] + p2[1]) / 2, 0.03),
             (length, 0.07, 0.035), ice_ring, rot=(0, 0, math.atan2(dy, dx)), bevel=0.015)

    # --- frozen ponds in the quadrants (flat irregular polygons)
    for cx, cy, rx, ry, seed in ((-8.2, 6.2, 3.0, 1.8, 3), (8.5, -5.0, 3.2, 2.1, 7),
                                 (7.8, 8.0, 2.1, 1.4, 11), (-7.0, -8.4, 2.4, 1.5, 17)):
        r2 = random.Random(seed)
        n = 9
        pts = []
        for i in range(n):
            a = 2 * math.pi * i / n
            rr = 1.0 + r2.uniform(-0.18, 0.16)
            pts.append((cx + rx * rr * math.cos(a), cy + ry * rr * math.sin(a), 0.022))
        top = mesh_from("Pond", pts, [tuple(range(n))], ice_ground, smooth=False)
        P(top)
        # pale highlight rim shards
        for i in range(4):
            a = r2.uniform(0, 2 * math.pi)
            d = r2.uniform(0.25, 0.65)
            px, py = cx + rx * d * math.cos(a), cy + ry * d * math.sin(a)
            P(cube("PondGlint", (px, py, 0.032), (r2.uniform(0.5, 1.1), 0.06, 0.012), snow_bright,
                   rot=(0, 0, r2.uniform(0, 3.14)), bevel=0.0))

    # --- snow drifts in the corners and along the edges (non-blocking decor)
    drift_spots = [(-12.4, 12.0, 1.8, 1.1), (12.5, 11.9, 1.5, 0.9), (-12.2, -12.0, 2.0, 1.1),
                   (12.3, -12.3, 1.7, 1.0), (0.0, 13.4, 2.2, 0.75), (-4.2, -13.5, 1.9, 0.7),
                   (5.0, 13.6, 1.6, 0.65), (13.5, -2.5, 1.3, 0.65), (-13.6, 3.0, 1.45, 0.7),
                   (-13.5, -4.5, 1.2, 0.6), (13.4, 4.6, 1.35, 0.65), (3.0, -13.5, 1.55, 0.6)]
    for i, (cx, cy, s, h) in enumerate(drift_spots):
        P(sphere("Drift", (cx, cy, 0.03), (s, s * 0.72, h * 0.55), snow_bright, seg=10, rings=4))
        P(sphere("DriftBase", (cx + s * 0.45, cy - s * 0.20, 0.01), (s * 0.65, s * 0.5, h * 0.38), snow_blue, seg=10, rings=4))
        P(sphere("DriftBase2", (cx - s * 0.4, cy + s * 0.22, 0.01), (s * 0.6, s * 0.5, h * 0.32), snow, seg=10, rings=4))

    # small ice shards and snow mounds scattered for texture (outside the rink)
    for i in range(46):
        x = rng.uniform(-13.6, 13.6)
        y = rng.uniform(-13.6, 13.6)
        if math.hypot(x, y) < 7.2:
            continue
        kind = rng.random()
        if kind < 0.45:
            s = rng.uniform(0.16, 0.34)
            P(sphere("Mound", (x, y, 0.0), (s * 1.6, s * 1.25, s * 0.52), rng.choice([snow_bright, snow_blue]), seg=8, rings=3))
        elif kind < 0.8:
            h = rng.uniform(0.22, 0.55)
            P(cone("Shard", (x, y, h * 0.5), rng.uniform(0.08, 0.15), 0.0, h, rng.choice([crystal, crystal_b, ice_deep]), verts=4,
                   rot=(rng.uniform(-0.2, 0.2), rng.uniform(-0.2, 0.2), rng.uniform(0, 3.14))))
        else:
            P(ico("Pebble", (x, y, 0.08), (rng.uniform(0.12, 0.25), rng.uniform(0.12, 0.2), rng.uniform(0.1, 0.16)),
                  rng.choice([rock_l, snow_blue]), subdiv=0))

    # --- perimeter visual cliffs (around +/-15.7), covering all 4 sides
    def cliff_block(cx, cy, w, d, h, rotz=0.0):
        mat = rng.choice([rock, rock_l, rock_d, rock, ice_deep])
        b = P(cube("Cliff", (cx, cy, h * 0.5 - 0.05), (w, d, h), mat, rot=(rng.uniform(-0.06, 0.06), rng.uniform(-0.06, 0.06), rotz + rng.uniform(-0.10, 0.10)),
                   bevel=min(w, d, h) * 0.12, segments=1))
        # snow cap on top
        P(cube("CliffSnow", (cx, cy, h - 0.06), (w * 0.88, d * 0.88, 0.18), snow_bright,
               rot=(0, 0, rotz + rng.uniform(-0.1, 0.1)), bevel=0.10))
        return b

    edge = 15.75
    for side_pos in (-edge, edge):
        pos = -13.8
        while pos < 13.6:
            w = rng.uniform(1.8, 2.8)
            h = rng.uniform(0.95, 1.75)
            d = rng.uniform(1.1, 1.7)
            # north/south walls run along X
            cliff_block(pos + w * 0.5, side_pos, w * 1.04, d, h)
            # west/east walls run along Y
            cliff_block(side_pos, pos + w * 0.5, w * 1.04, d, h, rotz=math.radians(90))
            pos += w * 0.9

    # corner bastions, larger rocks and crystal clusters
    for sx, sy in ((-1, -1), (-1, 1), (1, -1), (1, 1)):
        cx, cy = 16.1 * sx, 16.1 * sy
        P(ico("CornerRock", (cx, cy, 1.45), (2.3, 2.1, 2.0), rock_d, subdiv=1, rot=(0.1, 0.2, sx * 0.4)))
        P(ico("CornerRockTop", (cx - 0.2 * sx, cy - 0.2 * sy, 3.05), (1.5, 1.35, 1.2), snow_bright, subdiv=1, rot=(0.2, 0, 0)))
        P(ico("CornerBoulder", (cx - 1.45 * sx, cy - 0.35 * sy, 0.75), (1.05, 1.15, 0.95), rock_l, subdiv=1, rot=(0.4, 0.2, 0.7)))

    crystal_clusters = [(-14.2, 12.6, 1.55, 7), (14.1, 12.9, 1.35, 9), (14.0, -12.6, 1.6, 13), (-14.2, -12.8, 1.45, 21),
                        (4.6, 14.2, 1.15, 5), (-5.2, -14.1, 1.1, 6), (14.1, 1.5, 1.05, 8), (-14.15, -1.8, 1.25, 12)]
    for cx, cy, scale, seed in crystal_clusters:
        r2 = random.Random(seed)
        P(ico("ClusterBase", (cx, cy, 0.3), (1.15 * scale, 1.0 * scale, 0.62 * scale), rock_d, subdiv=1,
              rot=(0, 0, r2.uniform(0, 3))))
        for j in range(5):
            a = r2.uniform(0, 2 * math.pi)
            dist = r2.uniform(0.1, 0.5) * scale
            h = r2.uniform(1.2, 2.5) * scale
            tilt = r2.uniform(0.12, 0.48)
            P(cone("Crystal", (cx + dist * math.cos(a), cy + dist * math.sin(a), h * 0.48 + 0.35),
                   r2.uniform(0.18, 0.30) * scale, 0.0, h, r2.choice([crystal, crystal_b, crystal]),
                   verts=5, rot=(tilt * math.sin(a), tilt * math.cos(a), r2.uniform(0, 3.14)), smooth=False))

    # --- frozen pine trees at the corners and along the outer edge
    tree_spots = [(-11.6, 15.9, 1.45), (-7.6, 16.2, 1.15), (8.3, 16.0, 1.5), (11.9, 15.7, 1.2),
                  (-16.0, 10.5, 1.35), (-15.9, 6.0, 1.05), (16.0, -10.4, 1.4), (16.1, -6.2, 1.1),
                  (-11.0, -16.0, 1.35), (-6.8, -16.2, 1.2), (7.2, -16.0, 1.45), (11.8, -15.9, 1.1),
                  (-16.2, -11.8, 1.25), (16.2, 10.8, 1.3)]
    for i, (tx, ty, s) in enumerate(tree_spots):
        r2 = random.Random(100 + i)
        # trunk
        P(cyl_between("TreeTrunk", (tx, ty, 0.0), (tx, ty, 1.05 * s), 0.22 * s, 0.14 * s, trunk, verts=6, smooth=False))
        # three snow-laden tiers
        z = 0.85 * s
        for tier, (rad, height) in enumerate(((1.15, 1.5), (0.92, 1.35), (0.66, 1.2))):
            mat = pine if tier % 2 == 0 else pine_l
            P(cone("TreeTier", (tx, ty, z + height * 0.5), rad * s, 0.06 * s, height * s, mat, verts=7,
                   rot=(0, 0, r2.uniform(0, 1.2)), smooth=False))
            # snow cap that sits on the tier like a smaller cone
            P(cone("TreeSnow", (tx, ty, z + height * 0.52 + 0.16 * s), rad * 0.72 * s, 0.03 * s, height * 0.62 * s, pine_snow, verts=7,
                   rot=(0, 0, r2.uniform(0, 1.2)), smooth=False))
            z += height * s * 0.58

    # --- big decorative boulders just outside the walking area
    boulder_spots = [(-9.4, 14.0, 0.8), (9.6, 14.0, 0.7), (14.0, -9.5, 0.85), (-14.0, -9.4, 0.75),
                     (14.0, 9.0, 0.62), (-14.0, 8.8, 0.66), (0.0, 16.4, 1.0), (-1.5, -16.4, 0.9)]
    for bx, by, bs in boulder_spots:
        P(ico("Boulder", (bx, by, bs * 0.55), (bs * 1.3, bs * 1.1, bs * 0.85), rock, subdiv=1,
              rot=(rng.uniform(-0.3, 0.3), rng.uniform(-0.3, 0.3), rng.uniform(0, 3))))
        P(sphere("BoulderSnow", (bx, by, bs * 1.13), (bs * 0.95, bs * 0.82, bs * 0.28), snow_bright, seg=8, rings=3))

    # --- ice archways at the north and south centre as landmarks
    for sy in (-16.6, 16.6):
        for sx in (-1, 1):
            P(cube("ArchPillar", (sx * 1.35, sy, 1.25), (0.85, 0.85, 2.6), rock_l, bevel=0.16,
                   rot=(0, 0, math.radians(8 * sx))))
            P(cube("ArchPillarTop", (sx * 1.35, sy, 2.62), (1.0, 0.95, 0.22), snow_bright, bevel=0.10))
        P(cube("ArchLintel", (0, sy, 2.78), (3.2, 0.78, 0.48), rock_d, bevel=0.14))
        P(cone("ArchCrystal", (0, sy, 3.5), 0.30, 0.0, 1.15, crystal_b, verts=5))
        P(cone("ArchCrystalL", (-0.68, sy, 3.25), 0.20, 0.0, 0.7, crystal, verts=5, rot=(0, math.radians(-22), 0)))
        P(cone("ArchCrystalR", (0.68, sy, 3.25), 0.20, 0.0, 0.7, crystal, verts=5, rot=(0, math.radians(22), 0)))

    mesh = join_rigid(parts, "Arena", None)
    tris = count_tris(mesh)
    print("ASSET arena: %d triangles" % tris)
    save_blend("arena")
    export_glb("arena.glb", [mesh], animated=False)


# ---------------------------------------------------------------------------
# MINIBOSS 1: polar bear
# ---------------------------------------------------------------------------

def build_polar_bear():
    reset_scene()
    fur = make_mat("Bear_Fur", "#e6f0fb", rough=0.72)
    fur_shade = make_mat("Bear_FurShade", "#b4cbe0", rough=0.75)
    muzzle = make_mat("Bear_Muzzle", "#f0f6fd", rough=0.68)
    nose = make_mat("Bear_Nose", "#1d2a3d", rough=0.35)
    ice = make_mat("Bear_Ice", "#62c9f2", rough=0.16, metal=0.1, emission="#1f9fd6", emit_strength=0.5)
    glow = make_mat("Bear_Glow", "#a8f1ff", rough=0.2, emission="#3fd4ff", emit_strength=2.4)
    claw = make_mat("Bear_Claw", "#43566d", rough=0.45)
    inner_ear = make_mat("Bear_EarInner", "#8fdcff", rough=0.4)

    parts = []
    # chunky body
    sphere("Body", (0, 0.05, 1.12), (0.84, 1.16, 0.78), fur, "Body", parts, seg=12, rings=6)
    sphere("Chest", (0, -0.55, 1.2), (0.76, 0.72, 0.76), fur, "Body", parts, seg=12, rings=5)
    sphere("Rump", (0, 0.58, 1.08), (0.8, 0.72, 0.74), fur, "Body", parts, seg=12, rings=5)
    sphere("Belly", (0, 0.05, 0.9), (0.64, 0.95, 0.52), fur_shade, "Body", parts, seg=10, rings=5)
    sphere("Tail", (0, 1.38, 1.25), (0.2, 0.24, 0.2), fur, "Body", parts, seg=8, rings=4)

    # icy armor plates and crystals growing along the back
    for side in (-1, 1):
        ico("ShoulderPlate", (0.66 * side, -0.5, 1.69), (0.28, 0.44, 0.22), ice, "Body", parts,
            subdiv=1, rot=(0.2, 0.3 * side, 0.2 * side))
        ico("HipPlate", (0.65 * side, 0.55, 1.6), (0.24, 0.36, 0.18), ice, "Body", parts,
            subdiv=1, rot=(-0.2, 0.2 * side, 0.1 * side))
        cube("ArmorGlow", (0.82 * side, -0.5, 1.74), (0.05, 0.3, 0.06), glow, "Body", parts,
             rot=(0, 0, 0.5 * side), bevel=0.015)
    cone("BackCrystalA", (0.0, 0.18, 2.12), 0.18, 0.0, 0.78, ice, "Body", parts, verts=5,
         rot=(math.radians(18), 0, 0), smooth=False)
    cone("BackCrystalB", (-0.28, 0.34, 2.0), 0.13, 0.0, 0.52, ice, "Body", parts, verts=5,
         rot=(math.radians(28), math.radians(-18), 0), smooth=False)
    cone("BackCrystalC", (0.3, 0.38, 1.96), 0.12, 0.0, 0.46, ice, "Body", parts, verts=5,
         rot=(math.radians(32), math.radians(20), 0), smooth=False)
    # snow cap on the rump
    sphere("SnowCap", (0, 0.52, 1.7), (0.5, 0.42, 0.12), fur, "Body", parts, seg=10, rings=4)

    # head
    sphere("Head", (0, -1.25, 1.67), (0.63, 0.6, 0.56), fur, "Head", parts, seg=12, rings=6)
    sphere("Snout", (0, -1.72, 1.5), (0.32, 0.36, 0.24), muzzle, "Head", parts, seg=10, rings=5)
    sphere("Nose", (0, -2.02, 1.57), (0.12, 0.085, 0.09), nose, "Head", parts, seg=8, rings=4)
    sphere("Jaw", (0, -1.7, 1.34), (0.25, 0.27, 0.13), fur_shade, "Head", parts, seg=8, rings=4)
    for side in (-1, 1):
        sphere("Ear", (0.41 * side, -1.06, 2.12), (0.18, 0.13, 0.18), fur, "Head", parts, seg=8, rings=4)
        sphere("EarIn", (0.41 * side, -1.17, 2.12), (0.095, 0.055, 0.095), inner_ear, "Head", parts, seg=8, rings=4)
        sphere("EyeSocket", (0.27 * side, -1.72, 1.8), (0.115, 0.065, 0.105), fur_shade, "Head", parts, seg=8, rings=4)
        sphere("Eye", (0.27 * side, -1.775, 1.8), (0.075, 0.045, 0.068), glow, "Head", parts, seg=8, rings=4)
        cube("Brow", (0.28 * side, -1.74, 1.92), (0.26, 0.07, 0.07), fur, "Head", parts,
             rot=(0, math.radians(16 * side), 0), bevel=0.025)
        # icy cheek plates
        cone("CheekCrystal", (0.52 * side, -1.32, 1.9), 0.09, 0.0, 0.36, ice, "Head", parts, verts=5,
             rot=(math.radians(-20), math.radians(28 * side), 0), smooth=False)

    # four stocky legs with big paws
    leg_positions = [("LegFL", -0.48, -0.68), ("LegFR", 0.48, -0.68), ("LegBL", -0.48, 0.7), ("LegBR", 0.48, 0.7)]
    for bone, lx, ly in leg_positions:
        cyl_between("Leg", (lx, ly, 0.95), (lx, ly, 0.26), 0.27, 0.22, fur, bone, parts, verts=8)
        sphere("Paw", (lx, ly - 0.08, 0.17), (0.28, 0.38, 0.17), fur, bone, parts, seg=10, rings=4)
        for c in (-1, 0, 1):
            cone("Claw", (lx + 0.12 * c, ly - 0.39, 0.12), 0.045, 0.0, 0.14, claw, bone, parts, verts=4,
                 rot=(math.radians(95), 0, 0), smooth=False)

    arm = make_armature("Rig", [
        ("Root", (0, 0, 0), (0, 0, 0.2), None),
        ("Body", (0, 0, 0.95), (0, 0, 1.6), "Root"),
        ("Head", (0, -0.95, 1.5), (0, -1.35, 1.85), "Body"),
        ("LegFL", (-0.48, -0.68, 0.95), (-0.48, -0.68, 0.1), "Body"),
        ("LegFR", (0.48, -0.68, 0.95), (0.48, -0.68, 0.1), "Body"),
        ("LegBL", (-0.48, 0.7, 0.95), (-0.48, 0.7, 0.1), "Body"),
        ("LegBR", (0.48, 0.7, 0.95), (0.48, 0.7, 0.1), "Body"),
    ])
    mesh = join_rigid(parts, "PolarBear", arm)
    tris = count_tris(mesh)
    rig = RigAnimator(arm)
    rig.new_action("walk", 1, 25)
    for f, phase, bob in ((1, 0, 0.0), (7, 1, 0.07), (13, 2, 0.0), (19, 3, 0.07), (25, 0, 0.0)):
        if phase in (0, 2):
            s = -1 if phase == 0 else 1
            rig.key("Body", f, rot=(4, 3 * s, 4 * s), loc=(0, 0, bob))
            rig.key("Head", f, rot=(4, 0, -4 * s))
            rig.key("LegFL", f, rot=(-24 * s, 0, 0))
            rig.key("LegBR", f, rot=(-24 * s, 0, 0))
            rig.key("LegFR", f, rot=(24 * s, 0, 0))
            rig.key("LegBL", f, rot=(24 * s, 0, 0))
        else:
            rig.key("Body", f, rot=(6, 0, 0), loc=(0, 0, bob))
            rig.key("Head", f, rot=(2, 0, 0))
            rig.key("LegFL", f, rot=(0, 0, 0))
            rig.key("LegFR", f, rot=(0, 0, 0))
            rig.key("LegBL", f, rot=(0, 0, 0))
            rig.key("LegBR", f, rot=(0, 0, 0))
    export_character("polar_bear", arm, mesh, tris)


# ---------------------------------------------------------------------------
# MINIBOSS 2: Walrus King
# ---------------------------------------------------------------------------

def build_walrus_king():
    reset_scene()
    hide = make_mat("Walrus_Hide", "#58658f", rough=0.62)
    hide_dark = make_mat("Walrus_HideDark", "#3d496f", rough=0.66)
    belly = make_mat("Walrus_Belly", "#9aa9cd", rough=0.58)
    muzzle = make_mat("Walrus_Muzzle", "#e9ddd0", rough=0.6)
    tusk = make_mat("Walrus_Tusk", "#fff6df", rough=0.28)
    nose = make_mat("Walrus_Nose", "#2a2033", rough=0.35)
    eye = make_mat("Walrus_Eye", "#12202e", rough=0.15)
    glow = make_mat("Walrus_Glow", "#a8f1ff", rough=0.2, emission="#4ad7ff", emit_strength=2.0)
    gold = make_mat("Walrus_Gold", "#ffc13d", rough=0.26, metal=0.55, emission="#c47a12", emit_strength=0.25)
    gem = make_mat("Walrus_Gem", "#ff5f7a", rough=0.12, emission="#ff2f55", emit_strength=0.8)
    gem_blue = make_mat("Walrus_GemBlue", "#6fdcff", rough=0.12, emission="#2fbcff", emit_strength=0.8)
    sash = make_mat("Walrus_Sash", "#355fc4", rough=0.55)

    parts = []
    # pear-shaped body
    sphere("Body", (0, 0.02, 1.06), (0.96, 0.84, 1.02), hide, "Body", parts, seg=12, rings=6)
    sphere("Belly", (0, -0.42, 0.98), (0.68, 0.45, 0.8), belly, "Body", parts, seg=12, rings=5)
    sphere("Tail", (0, 0.8, 0.38), (0.34, 0.38, 0.24), hide_dark, "Body", parts, seg=8, rings=4)

    # royal sash and medallion
    cube("Sash", (0, -0.62, 1.22), (1.46, 0.1, 0.24), sash, "Body", parts,
         rot=(0, math.radians(34), 0), bevel=0.03)
    sphere("Medallion", (0.02, -0.87, 1.27), (0.17, 0.065, 0.17), gold, "Body", parts, seg=10, rings=4)
    sphere("MedallionGem", (0.02, -0.935, 1.27), (0.085, 0.045, 0.085), gem_blue, "Body", parts, seg=8, rings=4)

    # side flippers
    for side, bone in ((1, "FlipperR"), (-1, "FlipperL")):
        sphere("Flipper", (0.98 * side, -0.04, 0.86), (0.23, 0.4, 0.7), hide_dark, bone, parts, seg=10, rings=5,
               rot=(0.18, math.radians(16 * side), math.radians(18 * side)))
        sphere("FlipperTip", (1.06 * side, -0.16, 0.32), (0.18, 0.3, 0.22), hide, bone, parts, seg=8, rings=4)

    # head and muzzle
    sphere("Head", (0, -0.14, 2.02), (0.7, 0.63, 0.62), hide, "Head", parts, seg=12, rings=6)
    for side in (-1, 1):
        sphere("MuzzleLobe", (0.23 * side, -0.62, 1.9), (0.32, 0.34, 0.27), muzzle, "Head", parts, seg=10, rings=5)
        sphere("Eye", (0.3 * side, -0.61, 2.27), (0.075, 0.05, 0.07), eye, "Head", parts, seg=8, rings=4)
        sphere("EyeGlow", (0.29 * side, -0.655, 2.285), (0.032, 0.024, 0.03), glow, "Head", parts, seg=6, rings=3)
        cube("Brow", (0.31 * side, -0.64, 2.4), (0.3, 0.08, 0.075), hide_dark, "Head", parts,
             rot=(0, math.radians(-14 * side), 0), bevel=0.025)
        # long ivory tusks, two segments each for a slight curve
        cyl_between("TuskUpper", (0.28 * side, -0.8, 1.8), (0.35 * side, -1.02, 1.5), 0.115, 0.08, tusk, "Head", parts, verts=8)
        cyl_between("TuskLower", (0.35 * side, -1.02, 1.5), (0.37 * side, -1.12, 1.1), 0.08, 0.015, tusk, "Head", parts, verts=8)
        # whiskers
        for w, wz in ((-0.02, 1.88), (0.03, 1.82)):
            cyl_between("Whisker", (0.36 * side, -0.88, wz), (0.74 * side, -0.9, wz + w), 0.02, 0.008, nose, "Head", parts, verts=5)
    sphere("Chin", (0, -0.55, 1.69), (0.4, 0.3, 0.24), muzzle, "Head", parts, seg=10, rings=4)
    sphere("Nose", (0, -0.91, 2.05), (0.14, 0.1, 0.1), nose, "Head", parts, seg=8, rings=4)

    # golden crown with jewels
    crown_z = 2.58
    torus("CrownBand", (0, -0.06, crown_z), 0.37, 0.075, gold, "Head", parts, major_seg=14, minor_seg=6)
    torus("CrownRim", (0, -0.06, crown_z + 0.08), 0.39, 0.035, gold, "Head", parts, major_seg=14, minor_seg=5)
    for i in range(6):
        a = 2 * math.pi * i / 6
        px, py = 0.34 * math.cos(a), -0.06 + 0.34 * math.sin(a)
        cone("CrownSpike", (px, py, crown_z + 0.25), 0.095, 0.0, 0.3, gold, "Head", parts, verts=4)
        sphere("CrownTip", (px, py, crown_z + 0.42), (0.05, 0.05, 0.05), glow if i % 2 == 0 else gem, "Head", parts, seg=6, rings=3)
    sphere("CrownGem", (0, -0.455, crown_z + 0.02), (0.1, 0.055, 0.1), gem, "Head", parts, seg=8, rings=4)

    arm = make_armature("Rig", [
        ("Root", (0, 0, 0), (0, 0, 0.2), None),
        ("Body", (0, 0, 0.6), (0, 0, 1.8), "Root"),
        ("Head", (0, -0.1, 1.85), (0, -0.1, 2.65), "Body"),
        ("FlipperL", (-0.9, 0.02, 1.3), (-1.06, 0.02, 0.4), "Body"),
        ("FlipperR", (0.9, 0.02, 1.3), (1.06, 0.02, 0.4), "Body"),
    ])
    mesh = join_rigid(parts, "WalrusKing", arm)
    tris = count_tris(mesh)
    rig = RigAnimator(arm)
    rig.new_action("walk", 1, 25)
    for f, phase, bob in ((1, 0, 0.0), (7, 1, 0.07), (13, 2, 0.0), (19, 3, 0.07), (25, 0, 0.0)):
        if phase in (0, 2):
            s = -1 if phase == 0 else 1
            rig.key("Body", f, rot=(3, 7 * s, 4 * s), loc=(0, 0, bob))
            rig.key("Head", f, rot=(-2, -5 * s, -2 * s))
            rig.key("FlipperL", f, rot=(-16 * s, 0, 0))
            rig.key("FlipperR", f, rot=(16 * s, 0, 0))
        else:
            rig.key("Body", f, rot=(5, 0, 0), loc=(0, 0, bob))
            rig.key("Head", f, rot=(3, 0, 0))
            rig.key("FlipperL", f, rot=(0, 0, 0))
            rig.key("FlipperR", f, rot=(0, 0, 0))
    export_character("walrus_king", arm, mesh, tris)


# ---------------------------------------------------------------------------
# CHEST: low-poly treasure chest with an opening lid
# ---------------------------------------------------------------------------

def build_chest():
    reset_scene()
    wood = make_mat("Chest_Wood", "#8d5632", rough=0.62)
    wood_dark = make_mat("Chest_WoodDark", "#5e3620", rough=0.68)
    gold = make_mat("Chest_Gold", "#ffc247", rough=0.28, metal=0.5, emission="#b87512", emit_strength=0.2)
    steel = make_mat("Chest_Steel", "#3d4757", rough=0.4, metal=0.3)
    ice = make_mat("Chest_Ice", "#7fe3ff", rough=0.15, emission="#2fbcff", emit_strength=1.2)

    parts = []
    # base body
    cube("Base", (0, 0, 0.28), (1.02, 0.7, 0.52), wood, "Root", parts, bevel=0.06)
    cube("BaseTrimBottom", (0, 0, 0.08), (1.08, 0.76, 0.12), wood_dark, "Root", parts, bevel=0.03)
    for side in (-1, 1):
        cube("BandBase", (0.31 * side, 0, 0.29), (0.13, 0.74, 0.56), gold, "Root", parts, bevel=0.025)
        cube("Foot", (0.38 * side, -0.27, 0.06), (0.18, 0.18, 0.12), steel, "Root", parts, bevel=0.025)
        cube("FootBack", (0.38 * side, 0.27, 0.06), (0.18, 0.18, 0.12), steel, "Root", parts, bevel=0.025)
        cube("Gem", (0.31 * side, -0.375, 0.42), (0.075, 0.04, 0.075), ice, "Root", parts,
             rot=(0, 0, math.radians(45)), bevel=0.015)
    cube("LockPlate", (0, -0.365, 0.35), (0.22, 0.06, 0.24), gold, "Root", parts, bevel=0.03)
    cube("Keyhole", (0, -0.4, 0.35), (0.055, 0.03, 0.11), steel, "Root", parts, bevel=0.012)
    cube("KeyholeTop", (0, -0.4, 0.39), (0.085, 0.03, 0.045), steel, "Root", parts, bevel=0.012)

    # lid (hinged at the back edge, y = +0.34, z = 0.52)
    cube("LidBase", (0, 0, 0.58), (1.06, 0.74, 0.18), wood_dark, "Lid", parts, bevel=0.06)
    cyl_between("LidArch", (-0.5, 0, 0.6), (0.5, 0, 0.6), 0.29, 0.29, wood, "Lid", parts, verts=12)
    for side in (-1, 1):
        torus("LidBand", (0.31 * side, 0, 0.62), 0.3, 0.055, gold, "Lid", parts, rot=(0, math.radians(90), 0), major_seg=12, minor_seg=5)
    cube("LidClasp", (0, -0.375, 0.56), (0.2, 0.06, 0.16), gold, "Lid", parts, bevel=0.025)
    cube("LidCrystal", (0, 0.02, 0.9), (0.13, 0.16, 0.16), ice, "Lid", parts, rot=(0, 0, math.radians(45)), bevel=0.025)

    arm = make_armature("Rig", [
        ("Root", (0, 0, 0), (0, 0, 0.2), None),
        ("Lid", (0, 0.34, 0.52), (0, 0.34, 0.85), "Root"),
    ])
    mesh = join_rigid(parts, "Chest", arm)
    tris = count_tris(mesh)
    rig = RigAnimator(arm)
    rig.new_action("closed", 1, 2)
    rig.new_action("open", 1, 13)
    rig.key("Lid", 5, rot=(-24, 0, 0))
    rig.key("Lid", 9, rot=(-58, 0, 0))
    rig.key("Lid", 13, rot=(-82, 0, 0))
    arm.animation_data.action = bpy.data.actions["closed"]
    bpy.context.scene.frame_set(1)
    export_character("chest", arm, mesh, tris)


# ---------------------------------------------------------------------------
# Main
# ---------------------------------------------------------------------------


def main():
    build_penguin()
    build_slime()
    build_bat()
    build_golem()
    build_fish()
    build_arena()
    build_polar_bear()
    build_walrus_king()
    build_chest()
    print("ALL ASSETS BUILT")



if __name__ == "__main__":
    # Optional filter: blender --background --python build_assets.py -- slime
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    if argv:
        builders = {
            "penguin": build_penguin, "slime": build_slime, "bat": build_bat,
            "golem": build_golem, "fish": build_fish, "arena": build_arena,
            "polar_bear": build_polar_bear, "walrus_king": build_walrus_king,
            "chest": build_chest,
        }
        for chosen in argv:
            if chosen in builders:
                builders[chosen]()
    else:
        main()
