"""AMEND-Q builder PLACEHOLDER models (not Art's gen3d.py, which replaces these at milestone 6 swap-in by path).
Run: blender -b --factory-startup --python art/tools/gen3d_ph.py
Writes art/src3d/ph/<id>_ph.blend + .glb. Every footprint equals the collision radius (G1-AC22):
monkey body radius 1 (scaled x/z by the character's r at runtime), rock 10, trunk 6. Colours = locked palette ids
(art/palette.json); the material name is the palette id. Deterministic: fixed vertex counts, no randomness."""
import bpy, json, os, math
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
PAL = {c["id"]: c["hex"] for c in json.load(open(os.path.join(ROOT, "art/palette.json")))["colors"]}
OUT = os.environ.get("GEN3D_OUT") or os.path.join(ROOT, "art/src3d/ph")

def mat(pid):
    m = bpy.data.materials.get(pid) or bpy.data.materials.new(pid)
    h = PAL[pid].lstrip("#")
    srgb = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    lin = [c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in srgb]
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*lin, 1.0); b.inputs["Roughness"].default_value = 1.0
    return m

def finish(obj, name, pid):
    obj.name = name; obj.data.name = name
    obj.data.materials.clear(); obj.data.materials.append(mat(pid))

def ellipsoid(name, r, hz, cz, pid, seg=16, rings=8):
    """UV ellipsoid built from explicit maths (bpy's sphere primitive is not byte-reproducible across runs)."""
    vs = [(0.0, 0.0, cz + hz)]
    for i in range(1, rings):
        t = math.pi * i / rings
        for j in range(seg):
            a = 2 * math.pi * j / seg
            vs.append((round(r * math.sin(t) * math.cos(a), 6), round(r * math.sin(t) * math.sin(a), 6), round(cz + hz * math.cos(t), 6)))
    vs.append((0.0, 0.0, cz - hz)); bot = len(vs) - 1
    fs = [(0, 1 + (j + 1) % seg, 1 + j) for j in range(seg)]
    for i in range(rings - 2):
        b0 = 1 + i * seg; b1 = b0 + seg
        fs += [(b0 + j, b0 + (j + 1) % seg, b1 + (j + 1) % seg, b1 + j) for j in range(seg)]
    b0 = 1 + (rings - 2) * seg
    fs += [(b0 + j, b0 + (j + 1) % seg, bot) for j in range(seg)]
    me = bpy.data.meshes.new(name); me.from_pydata(vs, [], fs); me.update()
    o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o)
    finish(o, name, pid); return o

def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)

def export(asset):
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, asset + ".blend"), compress=False)
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, asset + ".glb"), export_format="GLB", export_yup=True,
        export_apply=True, export_cameras=False, export_lights=False, export_animations=False, export_extras=False)

# Blender is Z-up; glTF export maps Blender (x, y, z) -> glTF (x, z, -y). Godot WU (x, y) = 3D (x, 0, y).
reset()   # monkey: body (footprint r = 1, height 14), nose cone along +x (facing), total << 1500 tris
bpy.ops.mesh.primitive_cylinder_add(vertices=24, radius=1.0, depth=14.0, location=(0, 0, 7.0)); finish(bpy.context.object, "body", "fur")
bpy.ops.mesh.primitive_cone_add(vertices=12, radius1=3.0, radius2=0.0, depth=6.0, location=(0, 0, 0), rotation=(0, math.pi / 2, 0))
finish(bpy.context.object, "nose", "fur_dark")
export("mon_ph")
reset()   # rock: footprint r 10, height 13
ellipsoid("body", 10.0, 6.5, 4.5, "rock")
export("obs_rock_ph")
reset()   # trunk: footprint r 6 at the ground, height 26
bpy.ops.mesh.primitive_cone_add(vertices=16, radius1=6.0, radius2=4.8, depth=26.0, location=(0, 0, 13.0)); finish(bpy.context.object, "body", "wood")
export("obs_trunk_ph")
reset()   # canopy: r 30 sphere (visual only, no collision), origin at its centre
ellipsoid("canopy", 30.0, 18.0, 0.0, "leaf")
export("obs_canopy_ph")
