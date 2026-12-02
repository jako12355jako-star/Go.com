#!/usr/bin/env python3
"""Desert Storm — original 3D models, built with REAL Blender 4.0.2 headless.

Run:  blender --background --python build_models.py -- [name ...]
      (no args = build everything)

Design targets (from ~/workspace/battle-royale/concept-art/):
  * main-menu.webp  — desert-camo soldier: tactical vest with pouches,
    backpack, helmet + goggles, scarf, knee pads, boots; golden-hour mesas.
  * gameplay.webp   — adobe/mud-brick houses, wooden doors, blue awnings,
    palms, river; soldier seen from behind with backpack + rifle.
  * shooting.webp   — soldier aiming a scoped rifle, muzzle flash, rocky canyon.
  * game-start.webp — cargo plane, blue/teal parachutes, adobe village by a river.
  * logo.webp       — gold falcon over sun + dunes on dark navy; palette
    gold #E8B04B / navy / sand drives the accent colours.

All models are ORIGINAL, built from Blender primitives + bevels in this
script. No branded cars, no copied game assets, no downloaded meshes.

Orientation (Blender Z-up; glTF exporter converts to Y-up for Godot):
  * Characters face Blender -Y  -> Godot +Z (player.gd: eyes/gun at +Z).
  * Vehicles nose toward Blender +Y -> Godot -Z (vehicle.gd forward = -Z).
  * Weapons muzzle toward Blender -Y -> Godot +Z (gun box at +Z).
  * Houses door toward Blender -Y -> Godot +Z (map.gd door at +depth/2).
  * Origin = ground centre (feet / wheel contact / floor) in every model.

Scale: 1 Blender unit = 1 metre, matching player.gd / vehicle.gd / map.gd.
"""
import bpy
import math
import os
import sys
from mathutils import Matrix, Vector

OUT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
PREVIEW_DIR = "/tmp/ds_previews"
os.makedirs(PREVIEW_DIR, exist_ok=True)

# ------------------------------------------------------------------ helpers
_MATS = {}

def mat(name, rgb, rough=0.8, metallic=0.0, alpha=1.0, emit=None):
    """Principled material, cached by full parameter tuple."""
    key = (name, tuple(rgb), rough, metallic, alpha, emit)
    if key in _MATS:
        return _MATS[key]
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (rgb[0], rgb[1], rgb[2], alpha)
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metallic
    if emit is not None:
        bsdf.inputs["Emission Color"].default_value = (emit[0], emit[1], emit[2], 1.0)
        bsdf.inputs["Emission Strength"].default_value = 1.5
    if alpha < 1.0:
        m.blend_method = "BLEND"
    _MATS[key] = m
    return m

def _finish(obj, material, parent, smooth=False, bevel=0.0, loc=None, rot=None):
    if material is not None:
        obj.data.materials.append(material)
    if smooth:
        for p in obj.data.polygons:
            p.use_smooth = True
    if bevel > 0:
        mod = obj.modifiers.new("Bevel", "BEVEL")
        mod.width = bevel
        mod.segments = 2
        mod.limit_method = "ANGLE"
    if parent is not None:
        # loc/rot given to the creators are LOCAL to the parent.
        # Parent first (identity inverse), then assign local transforms,
        # so limb parts stay glued to their pivot empties.
        obj.parent = parent
        obj.matrix_parent_inverse = Matrix.Identity(4)
        if loc is not None:
            obj.location = loc
        if rot is not None:
            obj.rotation_euler = rot
    return obj

def parent_to(obj, parent):
    """Parent while keeping the child's current world transform."""
    obj.parent = parent
    obj.matrix_parent_inverse = parent.matrix_world.inverted()

def box(name, loc, size, material=None, parent=None, bevel=0.0, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc, rotation=rot)
    o = bpy.context.active_object
    o.name = name
    o.scale = (size[0], size[1], size[2])
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return _finish(o, material, parent, bevel=bevel, loc=loc, rot=rot)

def cyl(name, loc, r, depth, material=None, parent=None, rot=(0, 0, 0),
        verts=24, r2=None, smooth=True):
    if r2 is None:
        bpy.ops.mesh.primitive_cylinder_add(radius=r, depth=depth, vertices=verts,
                                            location=loc, rotation=rot)
    else:
        bpy.ops.mesh.primitive_cone_add(radius1=r, radius2=r2, depth=depth,
                                        vertices=verts, location=loc, rotation=rot)
    o = bpy.context.active_object
    o.name = name
    return _finish(o, material, parent, smooth=smooth, loc=loc, rot=rot)

def sphere(name, loc, r, material=None, parent=None, scale=(1, 1, 1),
           segments=24, rings=16):
    bpy.ops.mesh.primitive_uv_sphere_add(radius=r, segments=segments,
                                         ring_count=rings, location=loc)
    o = bpy.context.active_object
    o.name = name
    o.scale = scale
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return _finish(o, material, parent, smooth=True, loc=loc)

def torus(name, loc, major, minor, material=None, parent=None,
          rot=(0, 0, 0), arc=math.tau):
    bpy.ops.mesh.primitive_torus_add(major_radius=major, minor_radius=minor,
                                     major_segments=32, minor_segments=10,
                                     location=loc, rotation=rot)
    o = bpy.context.active_object
    o.name = name
    return _finish(o, material, parent, smooth=True, loc=loc, rot=rot)

def prism(name, loc, w, h, d, material=None, parent=None):
    """Triangular prism: triangle in the XZ plane, extruded along Y.
    Apex at local +Z=h, base at Z=0. Used for house gables."""
    verts = [(-w / 2, -d / 2, 0), (w / 2, -d / 2, 0), (0, -d / 2, h),
             (-w / 2, d / 2, 0), (w / 2, d / 2, 0), (0, d / 2, h)]
    faces = [(0, 1, 2), (5, 4, 3), (0, 3, 4, 1), (1, 4, 5, 2), (2, 5, 3, 0)]
    me = bpy.data.meshes.new(name + "Mesh")
    me.from_pydata(verts, [], faces)
    me.update()
    o = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(o)
    o.location = loc
    return _finish(o, material, parent, loc=loc)

def gable(name, x, z0, width_y, height, material, parent):
    """Triangular gable end: base spans width_y along Y at height z0,
    apex at z0 + height, 0.3 m thick along X."""
    t = 0.15
    x0, x1 = x - t, x + t
    y0, y1 = -width_y / 2, width_y / 2
    verts = [(x0, y0, z0), (x0, y1, z0), (x0, 0, z0 + height),
             (x1, y0, z0), (x1, y1, z0), (x1, 0, z0 + height)]
    faces = [(0, 1, 2), (5, 4, 3), (0, 3, 4, 1), (1, 4, 5, 2), (2, 5, 3, 0)]
    me = bpy.data.meshes.new(name + "Mesh")
    me.from_pydata(verts, [], faces)
    me.update()
    o = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(o)
    o.location = (0, 0, 0)
    return _finish(o, material, parent)

def empty(name, loc, parent=None):
    bpy.ops.object.empty_add(type="PLAIN_AXES", location=loc)
    o = bpy.context.active_object
    o.name = name
    if parent is not None:
        parent_to(o, parent)
    return o

def clear_scene():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete()
    for block in list(bpy.data.meshes):
        if block.users == 0:
            bpy.data.meshes.remove(block)

def export_glb(name):
    path = os.path.join(OUT, name + ".glb")
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB",
                              export_yup=True, export_apply=True,
                              export_cameras=False, export_lights=False,
                              export_animations=False)
    print(f"EXPORTED {path}  ({os.path.getsize(path)} bytes)")
    return path

def look_at(obj, target):
    d = Vector(target) - obj.location
    obj.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()

def render_preview(name, cam_loc, cam_target, sun_rot=(0.9, 0.0, 0.6)):
    """EEVEE still of the current scene (model already built). Not exported."""
    if bpy.data.worlds:
        world = bpy.data.worlds[0]
    else:
        world = bpy.data.worlds.new("PreviewWorld")
    bpy.context.scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes["Background"]
    bg.inputs[0].default_value = (0.86, 0.78, 0.64, 1.0)  # warm desert sky
    bg.inputs[1].default_value = 1.0
    bpy.ops.object.light_add(type="SUN", location=(5, -4, 8))
    sun = bpy.context.active_object
    sun.data.energy = 3.5
    sun.rotation_euler = sun_rot
    bpy.ops.object.light_add(type="SUN", location=(-4, 3, 5))
    fill = bpy.context.active_object
    fill.data.energy = 1.0
    fill.rotation_euler = (0.9, 0.0, -2.2)
    ground = bpy.data.materials.new("PreviewGround")
    ground.use_nodes = True
    ground.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.72, 0.60, 0.42, 1.0)
    bpy.ops.mesh.primitive_plane_add(size=30, location=(0, 0, -0.001))
    g = bpy.context.active_object
    g.name = "PreviewGround"
    g.data.materials.append(ground)
    bpy.ops.object.camera_add(location=cam_loc)
    cam = bpy.context.active_object
    look_at(cam, cam_target)
    sc = bpy.context.scene
    sc.camera = cam
    sc.render.engine = "BLENDER_EEVEE"
    sc.eevee.taa_render_samples = 32
    sc.render.resolution_x = 512
    sc.render.resolution_y = 512
    sc.render.filepath = os.path.join(PREVIEW_DIR, name + ".png")
    sc.render.image_settings.file_format = "PNG"
    bpy.ops.render.render(write_still=True)
    print(f"PREVIEW {sc.render.filepath}")

# ------------------------------------------------------------------ palette
# Desert-camo + adobe palette taken from the concept art.
CAMO_TAN   = (0.72, 0.62, 0.45)
CAMO_OLIVE = (0.45, 0.45, 0.30)
CAMO_SAND  = (0.85, 0.76, 0.58)
VEST_OLIVE = (0.35, 0.36, 0.25)
DARK       = (0.12, 0.12, 0.13)
GUNMETAL   = (0.16, 0.16, 0.17)
GUN_TAN    = (0.62, 0.52, 0.36)
WOOD       = (0.40, 0.27, 0.15)
ADOBE      = (0.78, 0.66, 0.48)
TERRA      = (0.60, 0.25, 0.20)
ROOF_BLUE  = (0.25, 0.35, 0.55)
AWNING_BLUE= (0.25, 0.45, 0.65)
GLASS      = (0.45, 0.62, 0.75)
TIRE       = (0.08, 0.08, 0.09)
GOLD       = (0.91, 0.69, 0.29)

# player.gd VARIANTS (kept verbatim for identity: shirt/vest/accent/skin).
VARIANTS = {
    "falcon": {"height": 1.95, "width": 0.85,
               "skin": (0.85, 0.65, 0.45), "shirt": (0.20, 0.55, 0.25),
               "pants": (0.20, 0.20, 0.25), "vest": (0.13, 0.32, 0.16),
               "accent": (0.95, 0.85, 0.25), "hair": (0.08, 0.06, 0.04),
               "boots": (0.28, 0.20, 0.12), "headgear": "headband", "beard": False},
    "viper": {"height": 1.80, "width": 1.00,
              "skin": (0.65, 0.45, 0.30), "shirt": (0.75, 0.30, 0.15),
              "pants": (0.35, 0.30, 0.20), "vest": (0.22, 0.18, 0.14),
              "accent": (0.15, 0.15, 0.15), "hair": (0.12, 0.08, 0.05),
              "boots": (0.15, 0.12, 0.10), "headgear": "cap", "beard": False},
    "titan": {"height": 1.75, "width": 1.30,
              "skin": (0.90, 0.75, 0.60), "shirt": (0.15, 0.30, 0.60),
              "pants": (0.15, 0.15, 0.15), "vest": (0.10, 0.12, 0.18),
              "accent": (0.90, 0.60, 0.10), "hair": (0.35, 0.28, 0.20),
              "boots": (0.10, 0.10, 0.10), "headgear": "helmet", "beard": True},
}

# ------------------------------------------------------------------ character
def build_character(key):
    """Real humanoid soldier (concept-art: main-menu + shooting).
    Faces -Y (Godot +Z). Feet at Z=0. Limb pivots are Empty objects
    (ArmL/ArmR/LegL/LegR) so player.gd-style posing can rotate them."""
    v = VARIANTS[key]
    H = v["height"]; W = v["width"]
    skin = mat("skin", v["skin"], 0.65)
    shirt = mat("shirt", v["shirt"], 0.85)
    pants = mat("pants", v["pants"], 0.85)
    vestm = mat("vest", v["vest"], 0.85)
    accent = mat("accent", v["accent"], 0.7)
    hairm = mat("hair", v["hair"], 0.9)
    bootsm = mat("boots", v["boots"], 0.6)
    darkm = mat("dark", DARK, 0.7)
    camo = mat("camo", CAMO_TAN, 0.9)

    leg = 0.48 * H            # hip height
    torso_h = 0.34 * H
    head_d = 0.145 * H  # slightly large head reads better in-game
    head_r = head_d / 2
    neck_h = 0.05 * H
    shoulder_y = leg + torso_h
    head_c = leg + torso_h + neck_h + head_r
    tw = 0.46 * W             # torso width
    td = 0.28 * W             # torso depth
    sh_x = 0.25 * W           # shoulder pivot x (inside chest edge)
    hip_x = 0.11 * W

    root = empty("Root", (0, 0, 0))
    rig = empty("Rig", (0, 0, 0), parent=root)
    # --- pelvis + TAPERED torso: wide chest, narrower waist (no more box-man)
    box("Pelvis", (0, 0, leg - 0.02), (tw * 0.90, td * 0.88, 0.20), pants, rig, bevel=0.03)
    box("Waist", (0, 0, leg + torso_h * 0.28), (tw * 0.88, td * 0.88, torso_h * 0.55), shirt, rig, bevel=0.04)
    box("Chest", (0, 0, leg + torso_h * 0.72), (tw * 1.04, td * 1.0, torso_h * 0.5), shirt, rig, bevel=0.04)
    # --- tactical vest (concept-art main-menu): plates sit PROUD of the torso
    # (front face of torso is at -td/2, so plates/pouches must extend past it)
    box("Vest", (0, -(td / 2 + 0.035), leg + torso_h * 0.55), (tw * 0.98, 0.09, torso_h * 0.62), vestm, rig, bevel=0.02)
    box("VestBack", (0, td / 2 + 0.035, leg + torso_h * 0.55), (tw * 0.98, 0.09, torso_h * 0.62), vestm, rig, bevel=0.02)
    for sx in (-1, 1):
        box(f"VestPouch{'L' if sx < 0 else 'R'}", (sx * tw * 0.26, -(td / 2 + 0.10), leg + torso_h * 0.42),
            (tw * 0.30, 0.08, 0.20), vestm, rig, bevel=0.015)
    box("VestStripe", (0, -(td / 2 + 0.085), leg + torso_h * 0.84), (tw * 0.5, 0.02, 0.05), accent, rig)
    # --- belt + buckle (slightly larger than the waist so it reads)
    box("Belt", (0, 0, leg + 0.02), (tw * 0.94, td * 0.98, 0.08), darkm, rig, bevel=0.015)
    box("BeltBuckle", (0, -(td / 2 + 0.01), leg + 0.02), (0.09, 0.02, 0.06), accent, rig)
    # --- backpack (concept-art: big, with bedroll on top)
    box("Backpack", (0, td * 0.42, leg + torso_h * 0.55), (tw * 0.80, 0.22, torso_h * 0.68), vestm, rig, bevel=0.04)
    cyl("BackpackRoll", (0, td * 0.42, leg + torso_h * 0.95), 0.09, tw * 0.78, camo, rig,
        rot=(0, math.pi / 2, 0))
    box("BackpackPocket", (0, td * 0.56, leg + torso_h * 0.40), (tw * 0.5, 0.06, 0.22), vestm, rig, bevel=0.02)
    # --- shoulder pads
    for sx in (-1, 1):
        box(f"Shoulder{'L' if sx < 0 else 'R'}", (sx * sh_x, 0, shoulder_y + 0.03),
            (0.16 * W + 0.02, 0.20, 0.05), vestm, rig, bevel=0.02)
    # --- neck + scarf (concept-art main-menu: wrapped scarf)
    cyl("Neck", (0, 0, leg + torso_h + neck_h * 0.4), head_r * 0.55, neck_h, skin, rig)
    torus("Scarf", (0, 0, leg + torso_h + 0.03), head_r * 0.95, 0.045, camo, rig,
          rot=(math.pi / 2, 0, 0))
    # --- head: sphere + face (eyes/nose on -Y), hair, headgear per variant
    sphere("Head", (0, 0, head_c), head_r, skin, rig, scale=(0.95, 1.0, 1.08))
    for sx in (-1, 1):
        sphere(f"Eye{'L' if sx < 0 else 'R'}", (sx * head_r * 0.36, -head_r * 0.80, head_c + head_r * 0.10),
               head_r * 0.17, darkm, rig)
    box("Nose", (0, -head_r * 0.95, head_c - head_r * 0.05), (0.045, 0.05, 0.08), skin, rig, bevel=0.01)
    # hair cap sits ON the head (overlapping the skull, not floating above it)
    sphere("Hair", (0, head_r * 0.10, head_c + head_r * 0.34), head_r * 1.0, hairm, rig,
           scale=(1.0, 1.02, 0.62))
    if v["beard"]:
        box("Beard", (0, -head_r * 0.72, head_c - head_r * 0.42), (head_r * 1.1, 0.10, head_r * 0.7),
            hairm, rig, bevel=0.02)
    hg = v["headgear"]
    if hg == "headband":  # Falcon: accent headband
        torus("Headband", (0, 0, head_c + head_r * 0.38), head_r * 0.99, 0.030, accent, rig,
              rot=(math.pi / 2, 0, 0))
    elif hg == "cap":  # Viper: cap dome hugging the skull + short brim
        sphere("Cap", (0, 0, head_c + head_r * 0.30), head_r * 1.08, vestm, rig, scale=(1.02, 1.02, 0.75))
        box("CapBrim", (0, -head_r * 1.02, head_c + head_r * 0.28), (head_r * 1.5, 0.24, 0.03), vestm, rig, bevel=0.01)
    else:  # Titan: full helmet + goggles (concept-art shooting)
        sphere("Helmet", (0, 0, head_c + head_r * 0.10), head_r * 1.15, vestm, rig, scale=(1.0, 1.05, 0.95))
        box("HelmetVisor", (0, -head_r * 0.98, head_c + head_r * 0.14), (head_r * 1.5, 0.06, 0.10), accent, rig, bevel=0.01)
        torus("Goggles", (0, -head_r * 0.88, head_c + head_r * 0.20), head_r * 0.60, 0.025, darkm, rig,
              rot=(math.pi / 2, 0, 0))
    # --- arms on shoulder pivots: shoulder ball joints connect them to the torso
    for sx in (-1, 1):
        tag = "L" if sx < 0 else "R"
        sphere("ShoulderJoint" + tag, (sx * sh_x, 0, shoulder_y), 0.095 * W + 0.03, shirt, rig)
        piv = empty("Arm" + tag, (sx * sh_x, 0, shoulder_y), parent=rig)
        piv.rotation_euler = (0, 0, sx * -0.14)
        box("ArmUpper" + tag, (0, 0, -0.15), (0.16 * W + 0.03, 0.17, 0.30), shirt, piv, bevel=0.035)
        sphere("Elbow" + tag, (0, 0, -0.31), 0.068, shirt, piv)
        box("ArmFore" + tag, (0, 0, -0.46), (0.14 * W + 0.02, 0.15, 0.28), shirt, piv, bevel=0.035)
        sphere("Hand" + tag, (0, 0, -0.63), 0.062, darkm, piv, scale=(0.85, 1.0, 1.15))  # gloved hand
        box("Glove" + tag, (0, 0, -0.56), (0.12, 0.14, 0.08), darkm, piv, bevel=0.02)
    # --- legs on hip pivots, knee pads + boots (concept-art main-menu)
    for sx in (-1, 1):
        tag = "L" if sx < 0 else "R"
        piv = empty("Leg" + tag, (sx * hip_x, 0, leg), parent=rig)
        box("LegThigh" + tag, (0, 0, -0.19), (0.17 * W + 0.02, 0.19, 0.36), pants, piv, bevel=0.03)
        box("KneePad" + tag, (0, -0.10, -0.38), (0.16 * W + 0.02, 0.05, 0.13), vestm, piv, bevel=0.02)
        box("LegShin" + tag, (0, 0, -0.56), (0.15 * W + 0.02, 0.17, 0.34), pants, piv, bevel=0.03)
        box("Boot" + tag, (0, -0.045, -0.735), (0.16 * W + 0.02, 0.30, 0.10), bootsm, piv, bevel=0.02)
        box("BootSole" + tag, (0, -0.045, -0.79), (0.17 * W + 0.02, 0.32, 0.035), darkm, piv)
    # --- gun mount (where player.gd puts the held weapon: Godot (0.35,1.25,0.35))
    empty("GunMount", (0.35, -0.35, 1.25), parent=rig)
    return root

# ------------------------------------------------------------------ vehicles
def _wheel(name, loc, parent):
    piv = empty(name, loc, parent=parent)
    tire = mat("tire", TIRE, 0.95)
    hubm = mat("hub", (0.55, 0.55, 0.58), 0.4, metallic=0.6)
    # cylinder axis is Z by default; rotate 90 deg about Y so the axle is X.
    cyl("Tire", (0, 0, 0), 0.36, 0.25, tire, piv, rot=(0, math.pi / 2, 0), verts=28)
    cyl("Hub", (0, 0, 0), 0.20, 0.27, hubm, piv, rot=(0, math.pi / 2, 0), verts=20)
    torus("RimRing", (0, 0.13, 0), 0.20, 0.02, hubm, piv, rot=(math.pi / 2, 0, 0))
    torus("RimRingOut", (0, -0.13, 0), 0.20, 0.02, hubm, piv, rot=(math.pi / 2, 0, 0))
    return piv

def build_vehicle(kind):
    """Original SUV / pickup. Nose toward +Y (Godot -Z, vehicle.gd forward).
    Wheels on named pivot empties (WheelFL/FR/RL/RR) at the exact
    vehicle.gd positions (+-0.95, +-1.35, 0.36), radius 0.36."""
    is_suv = (kind == "suv")
    body_c = (0.72, 0.18, 0.14) if is_suv else (0.78, 0.66, 0.42)  # dusty red / desert sand
    body = mat("body", body_c, 0.45, metallic=0.25)
    darkm = mat("dark", DARK, 0.7)
    glassm = mat("glass", GLASS, 0.15, metallic=0.1, alpha=0.65)
    tirem = mat("tire", TIRE, 0.95)
    lightm = mat("headlight", (1.0, 0.95, 0.75), 0.3, emit=(1.0, 0.9, 0.6))
    tailm = mat("taillight", (0.8, 0.1, 0.1), 0.3, emit=(0.9, 0.1, 0.1))
    chromem = mat("chrome", (0.7, 0.7, 0.72), 0.25, metallic=0.8)

    root = empty("Root", (0, 0, 0))
    body_root = empty("BodyRoot", (0, 0, 0), parent=root)
    # --- lower body with a sloped hood (front = +Y)
    box("BodyLower", (0, 0, 0.55), (1.9, 4.2, 0.55), body, body_root, bevel=0.08)
    box("Hood", (0, 1.55, 0.86), (1.7, 1.0, 0.10), body, body_root, bevel=0.04,
        rot=(0.10, 0, 0))
    box("Grille", (0, 2.11, 0.62), (1.2, 0.06, 0.22), darkm, body_root, bevel=0.02)
    # --- cabin + glasshouse
    box("Cabin", (0, -0.25, 1.18), (1.7, 2.1, 0.62), body, body_root, bevel=0.08)
    box("Roof", (0, -0.25, 1.52), (1.74, 2.2, 0.10), body, body_root, bevel=0.04)
    box("GlassSideL", (-0.86, -0.25, 1.18), (0.04, 1.9, 0.42), glassm, body_root)
    box("GlassSideR", (0.86, -0.25, 1.18), (0.04, 1.9, 0.42), glassm, body_root)
    box("Windshield", (0, 0.83, 1.20), (1.55, 0.05, 0.46), glassm, body_root, rot=(0.28, 0, 0))
    box("RearGlass", (0, -1.33, 1.20), (1.55, 0.05, 0.46), glassm, body_root, rot=(-0.15, 0, 0))
    # --- pillars between the glass (A/B/C) so the cabin reads as a real car
    for sx in (-1, 1):
        box(f"PillarB{'L' if sx < 0 else 'R'}", (sx * 0.84, -0.25, 1.18), (0.06, 0.10, 0.50), body, body_root)
    # --- bumpers, lights, mirrors, trim
    box("BumperFront", (0, 2.12, 0.42), (1.94, 0.18, 0.22), darkm, body_root, bevel=0.04)
    box("BumperRear", (0, -2.12, 0.42), (1.94, 0.18, 0.22), darkm, body_root, bevel=0.04)
    for sx in (-1, 1):
        box(f"Headlight{'L' if sx < 0 else 'R'}", (sx * 0.62, 2.10, 0.68), (0.42, 0.08, 0.16), lightm, body_root, bevel=0.02)
        box(f"Taillight{'L' if sx < 0 else 'R'}", (sx * 0.62, -2.11, 0.68), (0.42, 0.08, 0.16), tailm, body_root, bevel=0.02)
        box(f"Mirror{'L' if sx < 0 else 'R'}", (sx * 0.98, 0.75, 1.18), (0.12, 0.22, 0.10), darkm, body_root, bevel=0.02)
        # fender flares over the wheels
        box(f"FenderF{'L' if sx < 0 else 'R'}", (sx * 0.92, 1.35, 0.78), (0.14, 0.85, 0.10), body, body_root, bevel=0.03)
        box(f"FenderR{'L' if sx < 0 else 'R'}", (sx * 0.92, -1.35, 0.78), (0.14, 0.85, 0.10), body, body_root, bevel=0.03)
    box("SideTrimL", (-0.96, 0, 0.55), (0.04, 3.6, 0.08), chromem, body_root)
    box("SideTrimR", (0.96, 0, 0.55), (0.04, 3.6, 0.08), chromem, body_root)
    if is_suv:
        # roof rack + rear spare (concept-art game-start: expedition look)
        for sx in (-1, 1):
            box(f"RackRail{'L' if sx < 0 else 'R'}", (sx * 0.65, -0.25, 1.62), (0.06, 2.0, 0.06), darkm, body_root)
        for y in (-1.0, -0.25, 0.5):
            box("RackBar", (0, y, 1.62), (1.34, 0.06, 0.06), darkm, body_root)
        cyl("SpareTire", (0, -2.18, 1.05), 0.36, 0.18, tirem, body_root, rot=(math.pi / 2, 0, 0), verts=24)
    else:
        # pickup bed: walls + floor + roll bar + bed liner
        box("BedFloor", (0, -1.55, 0.88), (1.7, 1.2, 0.08), darkm, body_root)
        box("BedWallL", (-0.82, -1.55, 1.10), (0.08, 1.2, 0.42), body, body_root, bevel=0.02)
        box("BedWallR", (0.82, -1.55, 1.10), (0.08, 1.2, 0.42), body, body_root, bevel=0.02)
        box("BedTailgate", (0, -2.12, 1.10), (1.7, 0.08, 0.42), body, body_root, bevel=0.02)
        for sx in (-1, 1):
            cyl(f"RollBar{'L' if sx < 0 else 'R'}", (sx * 0.7, -1.05, 1.25), 0.05, 0.55, darkm, body_root)
        cyl("RollBarTop", (0, -1.05, 1.52), 0.05, 1.4, darkm, body_root, rot=(0, math.pi / 2, 0))
    # --- wheels on steering pivots (front two steer in vehicle.gd)
    _wheel("WheelFL", (-0.95, 1.35, 0.36), root)
    _wheel("WheelFR", (0.95, 1.35, 0.36), root)
    _wheel("WheelRL", (-0.95, -1.35, 0.36), root)
    _wheel("WheelRR", (0.95, -1.35, 0.36), root)
    return root

# ------------------------------------------------------------------ house
def build_house():
    """Adobe house (concept-art gameplay + game-start): sand walls,
    real 1.2 m door opening with an open wooden door, framed windows,
    pitched terracotta roof, chimney, front porch with blue awning.
    Footprint 8 x 7 m, walls 3 m — matches map.gd _build_house defaults.
    Door faces -Y (Godot +Z)."""
    W, D = 8.0, 7.0
    wall_h, thick = 3.0, 0.3
    door_w = 1.2
    wall = mat("adobe", ADOBE, 0.95)
    floor_m = mat("floor", (0.60, 0.55, 0.45), 0.95)
    roofm = mat("roof", TERRA, 0.85)
    woodm = mat("wood", WOOD, 0.85)
    glassm = mat("glass", (0.12, 0.18, 0.28), 0.2, metallic=0.2)
    framem = mat("frame", (0.92, 0.88, 0.78), 0.8)
    awn = mat("awning", AWNING_BLUE, 0.9)
    brickm = mat("brick", (0.55, 0.30, 0.22), 0.9)

    root = empty("Root", (0, 0, 0))
    hw, hd = W / 2, D / 2
    # --- floor + rug + interior furniture (visible through the door)
    box("Floor", (0, 0, 0.08), (W, D, 0.15), floor_m, root, bevel=0.01)
    box("Rug", (0, 0, 0.17), (W * 0.5, D * 0.4, 0.02), mat("rug", (0.60, 0.25, 0.20), 0.95), root)
    box("Table", (-W / 4, -D / 4, 0.85), (1.6, 0.9, 0.10), woodm, root, bevel=0.02)
    for sx in (-1, 1):
        for sy in (-1, 1):
            box("TableLeg", (-W / 4 + sx * 0.7, -D / 4 + sy * 0.35, 0.42), (0.09, 0.09, 0.80), woodm, root)
    box("Bench", (0, -D / 2 + 0.55, 0.38), (1.8, 0.5, 0.45), woodm, root, bevel=0.02)
    # --- walls: front wall has a real door gap (two segments + lintel)
    seg = (W - door_w) / 2
    box("WallFrontL", (-(door_w / 2 + seg / 2), hd, wall_h / 2), (seg, thick, wall_h), wall, root)
    box("WallFrontR", (door_w / 2 + seg / 2, hd, wall_h / 2), (seg, thick, wall_h), wall, root)
    box("WallLintel", (0, hd, 2.2 + (wall_h - 2.2) / 2), (door_w, thick, wall_h - 2.2), wall, root)
    box("WallBack", (0, -hd, wall_h / 2), (W, thick, wall_h), wall, root)
    box("WallSideL", (-hw, 0, wall_h / 2), (thick, D, wall_h), wall, root)
    box("WallSideR", (hw, 0, wall_h / 2), (thick, D, wall_h), wall, root)
    # --- door frame + stone step + door panel swung open (70 deg)
    box("DoorPostL", (-0.68, hd + 0.16, 1.15), (0.15, 0.10, 2.3), woodm, root)
    box("DoorPostR", (0.68, hd + 0.16, 1.15), (0.15, 0.10, 2.3), woodm, root)
    box("DoorBeam", (0, hd + 0.16, 2.28), (1.5, 0.10, 0.15), woodm, root)
    box("DoorStep", (0, hd + 0.55, 0.06), (2.0, 0.8, 0.12), mat("stone", (0.62, 0.60, 0.55), 0.95), root, bevel=0.02)
    box("DoorPanel", (-0.62, hd - 0.55, 1.10), (0.08, 1.1, 2.15), woodm, root, bevel=0.01,
        rot=(0, 0, math.radians(65)))
    # --- windows: frame + glass + cross bars (front/back/sides)
    for sx in (-1, 1):
        wx = sx * (door_w / 2 + seg / 2)
        for sy, fy in ((1, hd), (-1, -hd)):
            box("WindowFrame", (wx, fy + sy * 0.14, 1.7), (1.3, 0.05, 1.2), framem, root)
            box("WindowGlass", (wx, fy + sy * 0.16, 1.7), (1.1, 0.06, 1.0), glassm, root)
            box("WindowBarV", (wx, fy + sy * 0.17, 1.7), (0.06, 0.02, 1.0), framem, root)
            box("WindowBarH", (wx, fy + sy * 0.17, 1.7), (1.1, 0.02, 0.06), framem, root)
        box("WindowGlassSide", (sx * (hw + 0.16), 0, 1.7), (0.06, 1.1, 1.0), glassm, root)
        box("WindowFrameSide", (sx * (hw + 0.14), 0, 1.7), (0.05, 1.3, 1.2), framem, root)
    # --- pitched roof: two sloped slabs + gable triangles + ridge cap
    slope_len = math.sqrt((D / 2 + 0.3) ** 2 + 1.2 ** 2)
    ang = math.atan2(1.2, D / 2 + 0.3)
    for sy in (-1, 1):
        # rotation about X: front slab (+Y) tilts down toward its outer
        # edge, back slab mirrors it — a real pitched roof, ridge at centre.
        box("RoofSlab", (0, sy * (D / 4 + 0.07), wall_h + 0.62),
            (W + 0.6, slope_len, 0.16), roofm, root, bevel=0.02,
            rot=(-sy * ang, 0, 0))
    # gable ends: triangles in the YZ plane at x = +-hw, closing the
    # triangular gap under the roof at each end of the house.
    for sx in (-1, 1):
        gable("Gable", sx * (hw - 0.15), wall_h, D, 1.2, wall, root)
    box("RidgeCap", (0, 0, wall_h + 1.28), (W + 0.7, 0.30, 0.14), roofm, root, bevel=0.02)
    # --- chimney + cap
    box("Chimney", (W / 4, -D / 4, wall_h + 1.0), (0.6, 0.6, 1.3), brickm, root, bevel=0.02)
    box("ChimneyCap", (W / 4, -D / 4, wall_h + 1.68), (0.8, 0.8, 0.12), brickm, root, bevel=0.02)
    # --- porch: slab + posts + blue awning (concept-art gameplay)
    box("PorchSlab", (0, hd + 0.75, 0.06), (2.6, 1.1, 0.12), mat("stone", (0.62, 0.60, 0.55), 0.95), root, bevel=0.02)
    for sx in (-1, 1):
        cyl("PorchPost", (sx * 1.15, hd + 1.15, 1.15), 0.07, 2.3, woodm, root, verts=12)
    box("Awning", (0, hd + 0.75, 2.42), (2.7, 1.5, 0.08), awn, root, bevel=0.02, rot=(0.25, 0, 0))
    # ORIENTATION FIX: the house was built with its door at Blender +Y,
    # which exports to Godot -Z — but map.gd puts every door at +Z.
    # Rotate the whole house 180 deg about Z (up) so the door ends up at
    # Blender -Y == Godot +Z, matching _build_house exactly.
    root.rotation_euler = (0, 0, math.pi)
    return root

# ------------------------------------------------------------------ weapons
def _gun_base(name, mats):
    root = empty("Root", (0, 0, 0))
    return root

def build_weapon(kind):
    """Original firearm, muzzle toward -Y (Godot +Z), grip near origin.
    Lengths ~0.7-0.95 m, matching player.gd's 0.7 m gun box."""
    gm = mat("gunmetal", GUNMETAL, 0.4, metallic=0.7)
    tan = mat("guntan", GUN_TAN, 0.8)
    darkm = mat("dark", DARK, 0.7)
    woodm = mat("wood", WOOD, 0.85)
    root = empty("Root", (0, 0, 0))
    if kind == "rifle":
        # receiver, barrel, handguard, stock, grip, mag, sight (shooting.webp)
        box("Receiver", (0, 0, 0), (0.09, 0.50, 0.13), gm, root, bevel=0.015)
        cyl("Barrel", (0, -0.42, 0.01), 0.018, 0.36, gm, root, rot=(math.pi / 2, 0, 0), verts=16)
        box("Handguard", (0, -0.28, 0), (0.10, 0.30, 0.14), tan, root, bevel=0.015)
        for i in range(3):
            box("Vent", (0, -0.20 - i * 0.08, 0.075), (0.104, 0.03, 0.02), darkm, root)
        box("Stock", (0, 0.33, -0.01), (0.08, 0.20, 0.12), tan, root, bevel=0.02)
        box("Buttpad", (0, 0.44, -0.01), (0.085, 0.03, 0.13), darkm, root, bevel=0.01)
        box("Grip", (0, 0.10, -0.10), (0.07, 0.09, 0.16), darkm, root, bevel=0.02, rot=(0.35, 0, 0))
        box("Magazine", (0, -0.06, -0.12), (0.06, 0.12, 0.20), gm, root, bevel=0.01, rot=(-0.15, 0, 0))
        torus("TriggerGuard", (0, 0.03, -0.10), 0.045, 0.012, darkm, root, rot=(0, math.pi / 2, 0))
        cyl("SightTube", (0, -0.05, 0.10), 0.025, 0.12, darkm, root, rot=(math.pi / 2, 0, 0), verts=16)
        box("SightPost", (0, -0.48, 0.09), (0.02, 0.02, 0.07), darkm, root)
        cyl("Muzzle", (0, -0.60, 0.01), 0.028, 0.08, darkm, root, rot=(math.pi / 2, 0, 0), verts=16)
        box("Rail", (0, -0.05, 0.085), (0.05, 0.42, 0.02), darkm, root)
    elif kind == "pistol":
        box("Slide", (0, -0.10, 0.03), (0.045, 0.26, 0.07), gm, root, bevel=0.01)
        box("Frame", (0, -0.06, -0.03), (0.04, 0.20, 0.06), darkm, root, bevel=0.01)
        box("Grip", (0, 0.06, -0.10), (0.045, 0.08, 0.15), darkm, root, bevel=0.015, rot=(0.30, 0, 0))
        cyl("BarrelTip", (0, -0.235, 0.03), 0.012, 0.03, gm, root, rot=(math.pi / 2, 0, 0), verts=12)
        torus("TriggerGuard", (0, 0.005, -0.055), 0.03, 0.008, darkm, root, rot=(0, math.pi / 2, 0))
        box("RearSight", (0, 0.02, 0.075), (0.03, 0.015, 0.015), darkm, root)
        box("FrontSight", (0, -0.21, 0.075), (0.015, 0.015, 0.015), darkm, root)
    elif kind == "shotgun":
        cyl("Barrel", (0, -0.38, 0.03), 0.024, 0.52, gm, root, rot=(math.pi / 2, 0, 0), verts=16)
        cyl("PumpTube", (0, -0.30, -0.03), 0.030, 0.34, woodm, root, rot=(math.pi / 2, 0, 0), verts=16)
        box("Receiver", (0, -0.02, 0), (0.09, 0.34, 0.13), gm, root, bevel=0.015)
        box("Stock", (0, 0.30, -0.01), (0.08, 0.28, 0.12), woodm, root, bevel=0.02)
        box("Grip", (0, 0.10, -0.10), (0.07, 0.09, 0.16), woodm, root, bevel=0.02, rot=(0.35, 0, 0))
        box("Forend", (0, -0.30, -0.03), (0.10, 0.22, 0.08), woodm, root, bevel=0.02)
        torus("TriggerGuard", (0, 0.03, -0.10), 0.045, 0.012, darkm, root, rot=(0, math.pi / 2, 0))
        sphere("BeadSight", (0, -0.63, 0.06), 0.012, darkm, root)
    elif kind == "smg":
        box("Receiver", (0, -0.02, 0), (0.09, 0.40, 0.12), gm, root, bevel=0.015)
        cyl("Barrel", (0, -0.30, 0.01), 0.016, 0.18, gm, root, rot=(math.pi / 2, 0, 0), verts=16)
        cyl("Suppressor", (0, -0.46, 0.01), 0.030, 0.16, darkm, root, rot=(math.pi / 2, 0, 0), verts=16)
        box("Magazine", (0, -0.08, -0.14), (0.055, 0.09, 0.26), gm, root, bevel=0.01, rot=(-0.08, 0, 0))
        box("Grip", (0, 0.08, -0.10), (0.07, 0.09, 0.15), darkm, root, bevel=0.02, rot=(0.35, 0, 0))
        box("Foregrip", (0, -0.22, -0.09), (0.06, 0.07, 0.12), darkm, root, bevel=0.015, rot=(0.25, 0, 0))
        box("StockFold", (0, 0.26, -0.01), (0.06, 0.14, 0.10), gm, root, bevel=0.015)
        box("SightDot", (0, -0.10, 0.085), (0.03, 0.06, 0.04), darkm, root)
    elif kind == "rocket":
        cyl("Tube", (0, 0, 0), 0.075, 0.95, gm, root, rot=(math.pi / 2, 0, 0), verts=24)
        cyl("Warhead", (0, -0.60, 0), 0.075, 0.16, tan, root, rot=(math.pi / 2, 0, 0), r2=0.01, verts=24)
        cyl("RearVent", (0, 0.52, 0), 0.075, 0.10, darkm, root, rot=(math.pi / 2, 0, 0), r2=0.05, verts=24)
        torus("TubeRingF", (0, -0.42, 0), 0.078, 0.012, darkm, root, rot=(0, 0, 0))
        torus("TubeRingR", (0, 0.42, 0), 0.078, 0.012, darkm, root, rot=(0, 0, 0))
        box("Grip", (0, 0.05, -0.11), (0.07, 0.09, 0.14), darkm, root, bevel=0.015, rot=(0.30, 0, 0))
        box("ShoulderPad", (0, 0.18, -0.09), (0.12, 0.16, 0.05), darkm, root, bevel=0.02)
        box("Sight", (0, -0.10, 0.10), (0.04, 0.10, 0.05), darkm, root)
    # muzzle reference for the integrator (muzzle flash / tracer start)
    mz = {"rifle": -0.64, "pistol": -0.25, "shotgun": -0.65, "smg": -0.54, "rocket": -0.68}[kind]
    empty("Muzzle", (0, mz, 0.01), parent=root)
    return root

# ------------------------------------------------------------------ trees/props
def build_tree(kind):
    """Trunk + layered foliage. Matches map.gd tree scale (~2.2 m trunk,
    canopy r 1.4-2.2 at y 3.0)."""
    trunkm = mat("trunk", (0.40, 0.28, 0.15), 0.95)
    leaf1 = mat("leaf", (0.25, 0.50, 0.20), 0.9)
    leaf2 = mat("leaf2", (0.35, 0.55, 0.22), 0.9)
    root = empty("Root", (0, 0, 0))
    cyl("Trunk", (0, 0, 1.1), 0.28, 2.2, trunkm, root, r2=0.16, verts=12)
    if kind == "round":
        sphere("CanopyMain", (0, 0, 3.0), 1.7, leaf1, root, scale=(1.0, 1.0, 0.95), segments=20, rings=14)
        sphere("CanopyL", (-0.9, 0, 2.6), 1.0, leaf2, root, segments=16, rings=12)
        sphere("CanopyR", (0.9, 0.2, 2.7), 1.1, leaf2, root, segments=16, rings=12)
        sphere("CanopyTop", (0.2, -0.1, 3.9), 0.9, leaf1, root, segments=16, rings=12)
    else:  # pine: three stacked cones
        for i, (r, y) in enumerate(((1.6, 2.6), (1.25, 3.7), (0.85, 4.7))):
            cyl(f"Cone{i}", (0, 0, y), r, 2.0, leaf1 if i % 2 == 0 else leaf2,
                root, r2=0.05, verts=14)
        cyl("TopSpike", (0, 0, 5.6), 0.18, 0.7, leaf1, root, r2=0.02, verts=10)
    return root

def build_crate():
    woodm = mat("wood", (0.55, 0.40, 0.22), 0.9)
    darkm = mat("darkwood", (0.40, 0.27, 0.15), 0.9)
    root = empty("Root", (0, 0, 0))
    box("CrateBody", (0, 0, 0.45), (0.9, 0.9, 0.9), woodm, root, bevel=0.02)
    for y in (0.12, 0.45, 0.78):
        box("PlankF", (0, -0.46, y), (0.9, 0.03, 0.10), darkm, root)
        box("PlankB", (0, 0.46, y), (0.9, 0.03, 0.10), darkm, root)
        box("PlankL", (-0.46, 0, y), (0.03, 0.9, 0.10), darkm, root)
        box("PlankR", (0.46, 0, y), (0.03, 0.9, 0.10), darkm, root)
    for sx in (-1, 1):
        for sy in (-1, 1):
            box("CornerPost", (sx * 0.43, sy * 0.43, 0.45), (0.08, 0.08, 0.92), darkm, root)
    box("Lid", (0, 0, 0.91), (0.94, 0.94, 0.04), darkm, root, bevel=0.01)
    return root

def build_barrel():
    steel = mat("steel", (0.25, 0.28, 0.32), 0.5, metallic=0.5)
    rust = mat("rust", (0.45, 0.30, 0.18), 0.9)
    root = empty("Root", (0, 0, 0))
    cyl("BarrelBody", (0, 0, 0.45), 0.35, 0.9, steel, root, verts=24)
    torus("RibTop", (0, 0, 0.68), 0.35, 0.02, rust, root, rot=(0, 0, 0))
    torus("RibBottom", (0, 0, 0.22), 0.35, 0.02, rust, root, rot=(0, 0, 0))
    cyl("Lid", (0, 0, 0.91), 0.34, 0.03, rust, root, verts=24)
    return root

# ------------------------------------------------------------------ main
BUILDERS = {
    "character_falcon": (lambda: build_character("falcon"), (2.4, -3.0, 1.4), (0, 0, 1.0)),
    "character_viper": (lambda: build_character("viper"), (2.4, -3.0, 1.4), (0, 0, 1.0)),
    "character_titan": (lambda: build_character("titan"), (2.4, -3.0, 1.4), (0, 0, 1.0)),
    "vehicle_suv": (lambda: build_vehicle("suv"), (3.6, 3.6, 1.6), (0, 0, 0.7)),
    "vehicle_pickup": (lambda: build_vehicle("pickup"), (3.6, 3.6, 1.6), (0, 0, 0.7)),
    "house": (build_house, (7.0, -8.0, 4.5), (0, 0, 1.6)),
    "weapon_rifle": (lambda: build_weapon("rifle"), (0.9, -1.2, 0.35), (0, -0.1, 0.0)),
    "weapon_pistol": (lambda: build_weapon("pistol"), (0.7, -0.9, 0.25), (0, 0.0, 0.0)),
    "weapon_shotgun": (lambda: build_weapon("shotgun"), (0.9, -1.2, 0.35), (0, -0.1, 0.0)),
    "weapon_smg": (lambda: build_weapon("smg"), (0.9, -1.2, 0.35), (0, -0.1, 0.0)),
    "weapon_rocket": (lambda: build_weapon("rocket"), (0.9, -1.4, 0.35), (0, 0.0, 0.0)),
    "tree_round": (lambda: build_tree("round"), (4.5, -5.0, 3.0), (0, 0, 2.2)),
    "tree_pine": (lambda: build_tree("pine"), (4.5, -5.0, 3.0), (0, 0, 2.5)),
    "crate": (build_crate, (1.6, -2.0, 1.2), (0, 0, 0.45)),
    "barrel": (build_barrel, (1.6, -2.0, 1.2), (0, 0, 0.45)),
    "civilian_man": (lambda: build_civilian("man"), (2.4, -3.0, 1.4), (0, 0, 1.0)),
    "civilian_woman": (lambda: build_civilian("woman"), (2.4, -3.0, 1.4), (0, 0, 1.0)),
    "civilian_elder": (lambda: build_civilian("elder"), (2.4, -3.0, 1.4), (0, 0, 1.0)),
}

def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    names = argv if argv else list(BUILDERS.keys())
    for name in names:
        if name not in BUILDERS:
            print(f"UNKNOWN MODEL: {name} (known: {', '.join(BUILDERS)})")
            continue
        fn, cam_loc, cam_target = BUILDERS[name]
        clear_scene()
        fn()
        export_glb(name)
        render_preview(name, cam_loc, cam_target)
        # report mesh stats
        tris = sum(len(m.polygons) for m in bpy.data.meshes if m.users)
        print(f"STATS {name}: {tris} source faces (pre-bevel; GLB has more)")


# ------------------------------------------------------------------ civilians
CIVILIANS = {
    # Desert-village civilians (concept-art gameplay/game-start: adobe
    # village, ordinary clothes — NOT soldiers). Distinct builds/clothes.
    "man":    {"height": 1.78, "width": 1.00, "skin": (0.72, 0.55, 0.38),
               "robe": (0.92, 0.90, 0.84), "accent": (0.35, 0.30, 0.22),
               "head": "ghutra", "beard": True, "cane": False, "hunch": 0.0,
               "head_r": 0.145},
    "woman":  {"height": 1.65, "width": 0.92, "skin": (0.78, 0.60, 0.44),
               "robe": (0.16, 0.18, 0.28), "accent": (0.55, 0.35, 0.45),
               "head": "hijab", "beard": False, "cane": False, "hunch": 0.0,
               "head_r": 0.145},
    "elder":  {"height": 1.70, "width": 1.05, "skin": (0.80, 0.62, 0.45),
               "robe": (0.80, 0.72, 0.58), "accent": (0.45, 0.38, 0.28),
               "head": "cap", "beard": True, "cane": True, "hunch": 0.10,
               "head_r": 0.145},
}

def build_civilian(kind):
    """Civilian villager. Faces -Y (Godot +Z), feet at Z=0.
    Limb pivots (ArmL/ArmR/LegL/LegR) exposed for the civilian system.
    No vest, no backpack, no weapons — ordinary clothes only.
    Adults only — no children exist in this game."""
    v = CIVILIANS[kind]
    H = v["height"]; W = v["width"]
    skin = mat("skin", v["skin"], 0.65)
    darkm = mat("dark", DARK, 0.7)
    whitem = mat("whitecloth", (0.93, 0.92, 0.88), 0.9)
    woodm = mat("wood", WOOD, 0.85)
    leg = 0.48 * H
    torso_h = 0.34 * H
    head_r = v["head_r"] * H / 2
    neck_h = 0.05 * H
    shoulder_y = leg + torso_h
    head_c = leg + torso_h + neck_h + head_r
    tw = 0.44 * W
    td = 0.27 * W
    sh_x = 0.24 * W
    hip_x = 0.11 * W
    hunch = v["hunch"]

    root = empty("Root", (0, 0, 0))
    rig = empty("Rig", (0, 0, 0), parent=root)
    if hunch:
        rig.rotation_euler = (hunch, 0, 0)  # elder stoop
    if v["robe"] is not None:
        robe = mat("robe", v["robe"], 0.9)
        acc = mat("civilaccent", v["accent"], 0.85)
        # long robe: tapered elliptical tube, shoulders -> ankles
        cyl("Robe", (0, 0, leg * 0.55), 0.30 * W, leg * 1.05, robe, rig,
            r2=0.22 * W, verts=16)
        # flatten the tube so it reads as a garment, not a pipe
        robe_obj = bpy.context.active_object
        robe_obj.scale = (1.25, 0.85, 1.0)
        bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
        # chest + shoulders above the robe
        box("Chest", (0, 0, leg + torso_h * 0.72), (tw * 1.02, td, torso_h * 0.5), robe, rig, bevel=0.04)
        box("Collar", (0, -td * 0.30, leg + torso_h * 0.92), (tw * 0.5, 0.06, 0.08), acc, rig, bevel=0.01)
        box("RobeBelt", (0, 0, leg + torso_h * 0.18), (tw * 0.95, td * 1.02, 0.07), acc, rig, bevel=0.015)
        # sandals peeking under the robe hem
        for sx in (-1, 1):
            box("Sandal", (sx * hip_x, -0.03, 0.03), (0.13, 0.26, 0.05), woodm, rig, bevel=0.01)
    # --- neck + head + face
    cyl("Neck", (0, 0, leg + torso_h + neck_h * 0.4), head_r * 0.55, neck_h, skin, rig)
    sphere("Head", (0, 0, head_c), head_r, skin, rig, scale=(0.95, 1.0, 1.08))
    for sx in (-1, 1):
        sphere(f"Eye{'L' if sx < 0 else 'R'}", (sx * head_r * 0.36, -head_r * 0.80, head_c + head_r * 0.10),
               head_r * 0.17, darkm, rig)
    box("Nose", (0, -head_r * 0.95, head_c - head_r * 0.05), (0.04, 0.05, 0.07), skin, rig, bevel=0.01)
    if v["beard"]:
        # white/grey beard for the elder, dark for the man
        beard_c = (0.85, 0.83, 0.78) if kind == "elder" else (0.12, 0.09, 0.06)
        beardm = mat("beard", beard_c, 0.95)
        box("Beard", (0, -head_r * 0.70, head_c - head_r * 0.45), (head_r * 1.15, 0.12, head_r * 0.75),
            beardm, rig, bevel=0.02)
        if kind == "elder":
            # grey moustache + bushy brows
            box("Moustache", (0, -head_r * 0.80, head_c - head_r * 0.08), (head_r * 0.9, 0.08, 0.12), beardm, rig, bevel=0.01)
    hd = v["head"]
    if hd == "ghutra":  # man: white headcloth + black band
        sphere("Ghutra", (0, head_r * 0.10, head_c + head_r * 0.30), head_r * 1.06, whitem, rig,
               scale=(1.0, 1.05, 0.70))
        box("GhutraDrape", (0, head_r * 0.55, head_c - head_r * 0.25), (head_r * 1.5, 0.22, head_r * 1.3), whitem, rig, bevel=0.03)
        torus("Agal", (0, 0, head_c + head_r * 0.42), head_r * 1.0, 0.028, darkm, rig, rot=(math.pi / 2, 0, 0))
    elif hd == "hijab":  # woman: headscarf framing the face, draped to shoulders
        # headscarf framing the face: cap over the top/back + drape to the
        # shoulders. The Head sphere underneath IS the face (eyes already placed).
        sphere("Hijab", (0, head_r * 0.08, head_c + head_r * 0.22), head_r * 1.10, mat("hijab", v["accent"], 0.9), rig,
               scale=(1.0, 1.05, 0.85))
        box("HijabDrape", (0, head_r * 0.35, head_c - head_r * 0.55), (head_r * 1.7, 0.30, head_r * 1.6),
            mat("hijab", v["accent"], 0.9), rig, bevel=0.03)
    elif hd == "cap":  # elder: plain white cap (neutral head covering)
        sphere("Cap", (0, 0, head_c + head_r * 0.32), head_r * 1.04, whitem, rig, scale=(1.0, 1.02, 0.60))
    # --- arms (long robe sleeves)
    sleeve = mat("robe", v["robe"], 0.9)
    for sx in (-1, 1):
        tag = "L" if sx < 0 else "R"
        sphere("ShoulderJoint" + tag, (sx * sh_x, 0, shoulder_y), 0.085 * W + 0.03, sleeve, rig)
        piv = empty("Arm" + tag, (sx * sh_x, 0, shoulder_y), parent=rig)
        piv.rotation_euler = (0, 0, sx * -0.12)
        box("ArmUpper" + tag, (0, 0, -0.14), (0.13 * W + 0.02, 0.14, 0.27), sleeve, piv, bevel=0.03)
        box("ArmFore" + tag, (0, 0, -0.42), (0.12 * W + 0.02, 0.13, 0.25), sleeve, piv, bevel=0.03)
        sphere("Hand" + tag, (0, 0, -0.58), 0.055, skin, piv, scale=(0.85, 1.0, 1.15))
    # --- legs (robe hides them; empty pivots kept for the walk pose)
    for sx in (-1, 1):
        tag = "L" if sx < 0 else "R"
        empty("Leg" + tag, (sx * hip_x, 0, leg * 0.4), parent=rig)
    # --- elder's walking cane in the right hand
    if v["cane"]:
        cyl("Cane", (sh_x + 0.02, 0, 0.55), 0.025, 1.05, woodm, rig, verts=10)
        sphere("CaneKnob", (sh_x + 0.02, 0, 1.08), 0.045, woodm, rig)
    return root

if __name__ == "__main__":
    main()
