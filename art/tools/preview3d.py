"""Camera-view previews for the Q 3D assets (headless Blender, Cycles CPU).
blender -b --factory-startup -P art/tools/preview3d.py -- monkeys|arena
Gameplay camera: 70 deg horizontal FOV, 56 deg pitch, distance 320/tan35; sun az 135 el 50.
Blender (x,y,z) == glTF/Godot (x,-z,y); WU (x,y) -> Godot (x,0,y) -> Blender (x,-y,0)."""
import bpy, sys, math, glob, os
from mathutils import Vector
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "art", "preview3d")
MONKEYS = ["boulder", "brutus", "tuck", "patch", "cinder", "sage", "flick", "kip"]
D = 320 / math.tan(math.radians(35))

def scene_base(samples=24):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"; sc.cycles.device = "CPU"; sc.cycles.samples = samples; sc.cycles.use_denoising = False
    sc.render.resolution_x, sc.render.resolution_y = 1920, 1080
    sc.view_settings.view_transform = "Standard"
    w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = (0.55, 0.6, 0.65, 1); w.node_tree.nodes["Background"].inputs[1].default_value = 0.6
    cd = bpy.data.cameras.new("cam"); cd.sensor_fit = "HORIZONTAL"; cd.angle = math.radians(70); cd.clip_end = 5000
    cam = bpy.data.objects.new("cam", cd); sc.collection.objects.link(cam); sc.camera = cam
    p = math.radians(56); cam.location = (0, -D * math.cos(p), D * math.sin(p)); cam.rotation_euler = (math.radians(90) - p, 0, 0)
    ld = bpy.data.lights.new("sun", "SUN"); ld.energy = 3.0; ld.angle = math.radians(2)
    sun = bpy.data.objects.new("sun", ld); sc.collection.objects.link(sun)
    a, e = math.radians(135), math.radians(50)
    to_sun = Vector((math.sin(a) * math.cos(e), math.cos(a) * math.cos(e), math.sin(e)))
    sun.rotation_euler = to_sun.to_track_quat("Z", "Y").to_euler()
    return sc

def imp(path, loc=(0, 0, 0), yaw=0.0):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=path)
    new = [o for o in bpy.data.objects if o not in before]
    for o in new:
        if o.parent is None:
            o.location = Vector(loc); o.rotation_mode = "XYZ"; o.rotation_euler = (0, 0, yaw)
    return new

def cull_backfaces():
    """Cycles ignores the material backface-culling flag (Godot and EEVEE honour it), so mimic it in the
    shader: back-facing samples become transparent. Without this the inverted outline hull covers the body."""
    for m in bpy.data.materials:
        if not m.use_nodes: continue
        nt = m.node_tree; out = next(n for n in nt.nodes if n.type == "OUTPUT_MATERIAL")
        src = out.inputs["Surface"].links[0].from_socket
        geo = nt.nodes.new("ShaderNodeNewGeometry"); tr = nt.nodes.new("ShaderNodeBsdfTransparent"); mx = nt.nodes.new("ShaderNodeMixShader")
        fac = geo.outputs["Backfacing"]
        if m.name.startswith("outline"):
            # the outline shell is camera-only: it must not shadow the body it encloses (Godot's shadow pass culls it
            # the same way; Cycles traces both sides, which is what turned the monkeys black)
            lp = nt.nodes.new("ShaderNodeLightPath"); inv = nt.nodes.new("ShaderNodeMath"); inv.operation = "SUBTRACT"; inv.inputs[0].default_value = 1.0
            nt.links.new(lp.outputs["Is Camera Ray"], inv.inputs[1])
            mxn = nt.nodes.new("ShaderNodeMath"); mxn.operation = "MAXIMUM"; nt.links.new(fac, mxn.inputs[0]); nt.links.new(inv.outputs[0], mxn.inputs[1]); fac = mxn.outputs[0]
        nt.links.new(fac, mx.inputs[0]); nt.links.new(src, mx.inputs[1]); nt.links.new(tr.outputs[0], mx.inputs[2])
        nt.links.new(mx.outputs[0], out.inputs["Surface"])

def measure(sc, name):
    """Mean luminance (0-255, Rec.709) of monkey pixels only: render again without ground on a transparent film."""
    import numpy as np
    for o in bpy.data.objects:
        if o.name.startswith("Plane"): o.hide_render = True
    sc.render.film_transparent = True; sc.render.image_settings.color_mode = "RGBA"
    tmp = "/tmp/_q3d_measure.png"; sc.render.filepath = tmp; bpy.ops.render.render(write_still=True)
    im = bpy.data.images.load(tmp); a = np.array(im.pixels[:]).reshape(-1, 4)
    msk = a[:, 3] > 0.99; lum = (a[msk, :3] @ np.array([0.2126, 0.7152, 0.0722]))
    print("Q3D_BRIGHTNESS %s %.1f px=%d" % (name, 255 * float(lum.mean()), int(msk.sum())))
    for o in bpy.data.objects:
        if o.name.startswith("Plane"): o.hide_render = False
    sc.render.film_transparent = False; sc.render.image_settings.color_mode = "RGB"

def pose(objs, frame_name="idle", frame=0):
    for o in objs:
        if o.type == "ARMATURE" and o.animation_data is not None:
            act = bpy.data.actions.get(frame_name) or next((a for a in bpy.data.actions if a.name.startswith(frame_name)), None)
            if act: o.animation_data.action = act
    bpy.context.scene.frame_set(frame)

def ground(size=900, col=(0.36, 0.55, 0.27, 1)):
    bpy.ops.mesh.primitive_plane_add(size=size, location=(0, 0, -0.01))
    m = bpy.data.materials.new("g"); m.use_nodes = True
    m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = col
    m.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 1
    bpy.context.object.data.materials.append(m)

def render(sc, name, border=None):
    if border:
        sc.render.use_border = True; sc.render.use_crop_to_border = True
        sc.render.border_min_x, sc.render.border_max_x, sc.render.border_min_y, sc.render.border_max_y = border
    sc.render.image_settings.color_mode = "RGB"; sc.render.filepath = os.path.join(OUT, name); bpy.ops.render.render(write_still=True)

def monkeys():
    # Lineup at the gameplay camera, facing the camera (glTF -Z == Blender +Y, so yaw 180 faces -Y/camera)
    sc = scene_base(); ground()
    for i, n in enumerate(MONKEYS):
        imp(os.path.join(ROOT, "art/src3d/monkey/mon_%s.glb" % n), (-196 + 56 * i, 0, 0), math.pi)
    pose(bpy.data.objects)
    if "--no-cull" not in sys.argv: cull_backfaces()
    if "--measure" in sys.argv: measure(sc, "lineup"); return
    render(sc, "q3d_monkeys_lineup_camera.png", (0.06, 0.94, 0.38, 0.62))
    # Turnaround: 8 yaws (45 deg steps) per row, rendered as 8 lineups stacked by the compositor script below
    for k in range(8):
        for o in bpy.data.objects:
            if o.parent is None and o.type in ("ARMATURE", "MESH", "EMPTY") and o.name != "Plane":
                o.rotation_euler = (0, 0, math.pi + k * math.pi / 4)
        render(sc, "_turn_%d.png" % k, (0.06, 0.94, 0.40, 0.60))

def arena():
    sc = scene_base(32)
    for f in ("ter_water", "ter_platform", "ter_rim"):
        imp(os.path.join(ROOT, "art/src3d/terrain/%s.glb" % f))
    import random; rnd = random.Random(7)
    for i in range(40):
        a = rnd.random() * 2 * math.pi; r = 40 + rnd.random() * 280
        imp(os.path.join(ROOT, "art/src3d/terrain/ter_grass_tuft_%d.glb" % (1 + i % 2)), (r * math.cos(a), r * math.sin(a), 0), a)
    imp(os.path.join(ROOT, "art/src3d/terrain/ter_mud_blob_k4.glb"), (-120, 60, 0))
    imp(os.path.join(ROOT, "art/src3d/terrain/ter_mud_disc.glb"), (90, -150, 0))
    for o in bpy.data.objects:
        if o.name.startswith("ter_mud_disc") and o.parent is None: o.scale = (22, 22, 1)
    for nm, loc in (("obs_rock", (-60, -40)), ("obs_boulder", (140, 80)), ("obs_rock", (200, -60)), ("obs_palm", (-200, -100)), ("obs_palm", (60, 200))):
        imp(os.path.join(ROOT, "art/src3d/obstacle/%s.glb" % nm), (*loc, 0))
    for loc in ((-150, 150), (180, -170)):
        imp(os.path.join(ROOT, "art/src3d/obstacle/obs_trunk.glb"), (*loc, 0)); imp(os.path.join(ROOT, "art/src3d/obstacle/obs_canopy.glb"), (*loc, 0))
    imp(os.path.join(ROOT, "art/src3d/obstacle/obs_stump.glb"), (20, 120, 0))
    for i, n in enumerate(MONKEYS):
        a = 2 * math.pi * i / 8; imp(os.path.join(ROOT, "art/src3d/monkey/mon_%s.glb" % n), (110 * math.cos(a), 110 * math.sin(a), 0), a + math.pi / 2)
    pose(bpy.data.objects); cull_backfaces()
    render(sc, "q3d_arena_camera.png")

{"monkeys": monkeys, "arena": arena}[sys.argv[sys.argv.index("--") + 1]]()
