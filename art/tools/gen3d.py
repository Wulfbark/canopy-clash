"""Canopy Clash 3D asset generator (AMEND-Q, art/ART_PLAN_Q_3D.md). Original, scripted, deterministic.

Run (headless Blender 4.5 LTS):
  blender -b --factory-startup -P art/tools/gen3d.py -- --batch monkeys|rocks|trees|terrain|mud|all
  blender -b --factory-startup -P art/tools/gen3d.py -- --export-only path/to/hand_made.blend   (OQ-2 path)
Writes art/src3d/<kind>/<id>.blend + <id>.glb, art/src3d/palette_atlas.png, art/src3d/manifest_<batch>.json
(Blender-side tri counts) and <tmp>/canopy3d_silhouettes_monkeys.json (camera-view silhouette triangles for verify3d.py, not committed).
No randomness except random.Random(fixed seed). The .glb bytes are identical on rerun; .blend bytes are not
(Blender writes memory addresses into .blend files), so the .blend is checked by re-exporting it (--export-only).
Units: 1 WU = 1 Blender unit. Blender +X = facing (Godot root +x), Blender +Z = up; glTF export is +Y up.
"""
import bpy, bmesh, json, math, os, random, struct, sys, zlib
from mathutils import Vector, Matrix, Quaternion

ART = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
REPO = os.path.dirname(ART)
SRC = os.path.join(ART, "src3d")
PAL = json.load(open(os.path.join(ART, "palette.json")))
COLS = [c for c in PAL["colors"] if c["id"] != "transparent"]
CID = {c["id"]: i for i, c in enumerate(COLS)}
AW, AH = 16, 8                      # atlas: one texel per palette colour, row-major
HULL = 0.35                         # outline shell thickness (WU), plan section 1
FPS = 60
import tempfile
SIL_PATH = os.path.join(tempfile.gettempdir(), "canopy3d_silhouettes_monkeys.json")   # ~35 MB, not committed; verify3d.py reads it

# ---------------------------------------------------------------- palette atlas (pure-python PNG, byte-stable)
def write_atlas(path):
    rows = []
    for y in range(AH):
        row = b"\x00"
        for x in range(AW):
            i = y * AW + x
            h = COLS[i]["hex"][1:7] if i < len(COLS) else "000000"
            row += bytes.fromhex(h)
        rows.append(row)
    def chunk(t, d): return struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d) & 0xffffffff)
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", AW, AH, 8, 2, 0, 0, 0)) \
        + chunk(b"IDAT", zlib.compress(b"".join(rows), 9)) + chunk(b"IEND", b"")
    open(path, "wb").write(png)

def uv_of(cid):
    i = CID[cid]; x, y = i % AW, i // AW
    return ((x + 0.5) / AW, 1.0 - (y + 0.5) / AH)   # Blender UV origin is bottom-left

# ---------------------------------------------------------------- primitives -> (verts, tris) convex parts
def _orient(vs, tris, centre, outward=True):
    out = []
    for t in tris:
        a, b, c = (Vector(vs[k]) for k in t)
        n = (b - a).cross(c - a); m = (a + b + c) / 3
        good = n.dot(m - centre) >= 0
        out.append(t if good == outward else (t[0], t[2], t[1]))
    return out

def _tn(vs, t):
    a, b, c = (Vector(vs[k]) for k in t); return (b - a).cross(c - a)

def ellipsoid(c, r, u=8, v=5, M=None):
    c = Vector(c); M = M or Matrix.Identity(3); vs = []
    vs.append(c + M @ Vector((0, 0, r[2])))
    for i in range(1, v):
        ph = math.pi * i / v
        for j in range(u):
            th = 2 * math.pi * j / u + (math.pi / u if i % 2 else 0)
            vs.append(c + M @ Vector((r[0] * math.sin(ph) * math.cos(th), r[1] * math.sin(ph) * math.sin(th), r[2] * math.cos(ph))))
    vs.append(c + M @ Vector((0, 0, -r[2]))); bot = len(vs) - 1
    ring = lambda i, j: 1 + (i - 1) * u + (j % u)
    tris = [(0, ring(1, j), ring(1, j + 1)) for j in range(u)]
    for i in range(1, v - 1):
        for j in range(u):
            a, b, cc, d = ring(i, j), ring(i + 1, j), ring(i + 1, j + 1), ring(i, j + 1)
            tris += [(a, b, cc), (a, cc, d)]
    tris += [(bot, ring(v - 1, j + 1), ring(v - 1, j)) for j in range(u)]
    return vs, tris, c

def tube(p0, p1, r0, r1, n=5, caps=True):
    p0, p1 = Vector(p0), Vector(p1); ax = (p1 - p0).normalized()
    t = ax.cross(Vector((0, 0, 1)) if abs(ax.z) < 0.9 else Vector((1, 0, 0))).normalized(); b = ax.cross(t)
    vs, tris = [], []
    def ring(p, r): return [p + (t * math.cos(2 * math.pi * j / n) + b * math.sin(2 * math.pi * j / n)) * r for j in range(n)]
    A = ring(p0, r0) if r0 > 0 else [p0]; B = ring(p1, r1) if r1 > 0 else [p1]
    vs = A + B; na = len(A)
    if r0 > 0 and r1 > 0:
        for j in range(n):
            tris += [(j, (j + 1) % n, na + (j + 1) % n), (j, na + (j + 1) % n, na + j)]
        if caps:
            tris += [(0, j, j + 1) for j in range(1, n - 1)] + [(na, na + j, na + j + 1) for j in range(1, n - 1)]
    elif r1 > 0:
        tris += [(0, 1 + j, 1 + (j + 1) % n) for j in range(n)]
        if caps: tris += [(1, 1 + j, 1 + j + 1) for j in range(1, n - 1)]
    else:
        tris += [(j, (j + 1) % n, na) for j in range(n)]
        if caps: tris += [(0, j, j + 1) for j in range(1, n - 1)]
    return vs, tris, (p0 + p1) / 2

def box(c, s, M=None):
    c = Vector(c); M = M or Matrix.Identity(3)
    vs = [c + M @ Vector((sx * s[0] / 2, sy * s[1] / 2, sz * s[2] / 2)) for sx in (-1, 1) for sy in (-1, 1) for sz in (-1, 1)]
    q = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
    return vs, [t for a, b, cc, d in q for t in ((a, b, cc), (a, cc, d))], c

def dome(c, r, h, u=10, v=4, rng=None, jit=0.0, rz=0.0):
    """Ground-sitting faceted dome: flat base ring of radius r at z=c.z, top at c.z+h."""
    c = Vector(c); vs = []
    for i in range(v):
        f = i / v; rr = r * math.cos(f * math.pi / 2) ** 0.8; z = h * math.sin(f * math.pi / 2)
        for j in range(u):
            th = 2 * math.pi * j / u + rz + (math.pi / u if i % 2 else 0)
            k = 1.0 + (rng.uniform(-jit, jit) if (rng and i > 0) else 0.0)
            vs.append(c + Vector((rr * k * math.cos(th), rr * k * math.sin(th), z * (1 + (rng.uniform(-jit, jit) * 0.5 if (rng and i > 0) else 0)))))
    vs.append(c + Vector((0, 0, h))); top = len(vs) - 1
    ring = lambda i, j: i * u + j % u
    tris = [(0, ring(0, j + 1), ring(0, j)) for j in range(1, u - 1)]          # base cap
    for i in range(v - 1):
        for j in range(u):
            a, b, cc, d = ring(i, j), ring(i, j + 1), ring(i + 1, j + 1), ring(i + 1, j)
            tris += [(a, b, cc), (a, cc, d)]
    tris += [(ring(v - 1, j), ring(v - 1, j + 1), top) for j in range(u)]
    return vs, tris, c + Vector((0, 0, h * 0.4))

# ---------------------------------------------------------------- mesh assembly
class Model:
    def __init__(self): self.vs, self.tris, self.col, self.bone, self.slot = [], [], [], [], []
    def add(self, prim, colour, bone=None, slot=None, hull=False, face_colour=None):
        vs, tris, centre = prim
        base = len(self.vs); self.vs += [tuple(v) for v in vs]
        for t in _orient(vs, tris, Vector(centre)):
            self.tris.append(tuple(base + k for k in t))
            col = face_colour([Vector(vs[k]) for k in t]) if face_colour else colour
            self.col.append(col); self.bone.append(bone); self.slot.append(slot or col)
        return self
    def add_hull(self, prim_fn, bone=None):
        vs, tris, centre = prim_fn(HULL)
        base = len(self.vs); self.vs += [tuple(v) for v in vs]
        for t in _orient(vs, tris, Vector(centre), outward=False):
            self.tris.append(tuple(base + k for k in t)); self.col.append("outline"); self.bone.append(bone); self.slot.append("outline")
        return self
    def part(self, fn, colour, bone=None, slot=None, hull=True):
        n0 = len(self.tris); self.add(fn(0.0), colour, bone, slot)
        if hull:
            n1 = len(self.tris); self.add_hull(fn, bone)
            # hull face k is the body face k pushed out by HULL: its winding must be the reverse (normal points inward)
            assert len(self.tris) - n1 == n1 - n0
            for k in range(n1 - n0):
                nb = _tn(self.vs, self.tris[n0 + k]); nh = _tn(self.vs, self.tris[n1 + k])
                assert nb.dot(nh) < 0, ("hull face not inward", k)
                self.hull_ok = getattr(self, "hull_ok", 0) + 1

_IMG = None
def atlas_image():
    global _IMG
    if _IMG is None:
        _IMG = bpy.data.images.load(os.path.join(SRC, "palette_atlas.png")); _IMG.name = "palette_atlas"
        _IMG.colorspace_settings.name = "sRGB"
    return _IMG

def material(name):
    m = bpy.data.materials.get(name)
    if m: return m
    m = bpy.data.materials.new(name); m.use_nodes = True; m.use_backface_culling = True
    nt = m.node_tree; bsdf = nt.nodes["Principled BSDF"]
    bsdf.inputs["Roughness"].default_value = 1.0; bsdf.inputs["Metallic"].default_value = 0.0
    tx = nt.nodes.new("ShaderNodeTexImage"); tx.image = atlas_image(); tx.interpolation = "Closest"
    nt.links.new(tx.outputs["Color"], bsdf.inputs["Base Color"])
    return m

def build_object(name, mdl):
    me = bpy.data.meshes.new(name)
    me.from_pydata(mdl.vs, [], mdl.tris); me.update()
    slots = []
    for s in mdl.slot:
        if s not in slots: slots.append(s)
    for s in slots: me.materials.append(material(s))
    uvl = me.uv_layers.new(name="UVMap")
    for p in me.polygons:
        p.material_index = slots.index(mdl.slot[p.index]); p.use_smooth = False
        u = uv_of(mdl.col[p.index])
        for li in p.loop_indices: uvl.data[li].uv = u
    ob = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(ob)
    return ob

def tri_count(ob):
    return sum(len(p.vertices) - 2 for p in ob.data.polygons)

def reset_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version = 0   # no .blend1 backups
    global _IMG; _IMG = None
    bpy.context.scene.render.fps = FPS

def save_and_export(path_noext, export_anim=False):
    os.makedirs(os.path.dirname(path_noext), exist_ok=True)
    img = atlas_image(); img.filepath = "//../palette_atlas.png"
    bpy.ops.wm.save_as_mainfile(filepath=path_noext + ".blend", compress=True, relative_remap=True)
    export(path_noext + ".glb", export_anim)

def export(glb, export_anim):
    kw = dict(filepath=glb, export_format="GLB", export_yup=True, export_apply=False, export_cameras=False,
              export_lights=False, export_extras=False, export_image_format="AUTO", export_texcoords=True,
              export_normals=True, export_materials="EXPORT", use_selection=False)
    if export_anim:
        kw.update(export_animations=True, export_animation_mode="ACTIONS", export_skins=True, export_force_sampling=True,
                  export_frame_step=1, export_def_bones=False, export_anim_single_armature=True)
    else:
        kw.update(export_animations=False)
    bpy.ops.export_scene.gltf(**kw)

# ---------------------------------------------------------------- monkeys (batch 1)
ROSTER = {  # r from spec.json roster; shapes from ROSTER_STYLE_SHEET.md pass-2 silhouettes, re-read for 56 deg
    "boulder": dict(r=9.0, leg=3.0, torso=("ball", 8.6, 8.6, 7.4), head=4.2, head_up=-1.0, sh=6.4, arm=(3.6, 3.4), arm_pose="down", tail=0.9, ear=1.2, scale_z=1.0),
    "brutus":  dict(r=8.5, leg=4.5, torso=("v", 5.4, 9.2, 6.0), head=3.8, head_up=0.0, sh=9.0, arm=(4.0, 4.0), arm_pose="wide", tail=0.8, ear=1.1, fist=2.8),
    "tuck":    dict(r=8.0, leg=3.6, torso=("box", 14.0, 15.0, 5.0), head=3.6, head_up=0.0, sh=6.2, arm=(3.4, 3.2), arm_pose="corner", tail=0.9, ear=1.0),
    "patch":   dict(r=7.0, leg=3.0, torso=("bell", 6.6, 3.6, 11.5), head=3.6, head_up=0.0, sh=3.6, arm=(3.0, 3.0), arm_pose="hidden", tail=1.0, ear=1.1, hunch=18),
    "cinder":  dict(r=7.0, leg=5.0, torso=("coat", 3.4, 3.0, 10.0), head=3.2, head_up=0.0, sh=4.0, arm=(5.8, 4.4), arm_pose="T", tail=1.0, ear=1.0),
    "sage":    dict(r=6.5, leg=6.0, torso=("slim", 3.4, 3.8, 7.5), head=3.9, head_up=1.2, sh=4.0, arm=(4.4, 4.2), arm_pose="down", tail=1.1, ear=1.2, hat=8.5),
    "flick":   dict(r=6.0, leg=8.0, torso=("flare", 2.6, 8.4, 7.0), head=3.2, head_up=0.0, sh=4.4, arm=(4.0, 3.8), arm_pose="back", tail=1.0, ear=1.0, crown=True),
    "kip":     dict(r=5.5, leg=2.6, torso=("ball", 3.8, 4.0, 4.0), head=3.8, head_up=0.0, sh=3.6, arm=(2.0, 1.8), arm_pose="down", tail=2.4, ear=2.6),
}
BUDGET = {"boulder": 1400, "brutus": 1440, "tuck": 1400, "patch": 1440, "cinder": 1440, "sage": 1320, "flick": 1440, "kip": 1320}
DEFORM = ["hips", "spine", "chest", "neck", "head", "ear.L", "ear.R", "jaw",
          "shoulder.L", "upper_arm.L", "forearm.L", "hand.L", "shoulder.R", "upper_arm.R", "forearm.R", "hand.R",
          "thigh.L", "shin.L", "foot.L", "thigh.R", "shin.R", "foot.R", "tail.01", "tail.02", "tail.03", "tail.04"]
assert len(DEFORM) == 26

def monkey_layout(name, P):
    """Joint positions (Blender space, facing +X) and the part list."""
    r = P["r"]; leg = P["leg"]; kind, tx, ty, tz = P["torso"]
    J = {}
    J["root"] = (Vector((0, 0, 0)), Vector((3, 0, 0)))
    hipz = leg + 1.2
    J["hips"] = (Vector((0, 0, hipz)), Vector((0, 0, hipz + tz * 0.3)))
    J["spine"] = (J["hips"][1], Vector((0, 0, hipz + tz * 0.6)))
    J["chest"] = (J["spine"][1], Vector((0, 0, hipz + tz)))
    hunch = math.radians(P.get("hunch", 0))
    neck_top = Vector((math.sin(hunch) * 2.0, 0, hipz + tz + 1.0 + P["head_up"]))
    J["neck"] = (J["chest"][1], neck_top)
    hc = neck_top + Vector((0.3 + math.sin(hunch) * 1.5, 0, P["head"] * 0.85))
    J["head"] = (neck_top, hc + Vector((0, 0, P["head"])))
    J["jaw"] = (hc, hc + Vector((P["head"] * 1.0, 0, -P["head"] * 0.35)))
    e = P["ear"]
    for s, sg in (("L", 1), ("R", -1)):
        eb = hc + Vector((0, sg * P["head"] * 0.85, P["head"] * 0.25))
        J["ear." + s] = (eb, eb + Vector((0, sg * e, e * 0.3)))
        shz = hipz + tz * 0.85
        sb = Vector((0, sg * 1.0, shz)); so = Vector((0, sg * P["sh"], shz))
        J["shoulder." + s] = (sb, so)
        a1, a2 = P["arm"]; pose = P["arm_pose"]
        if pose == "down":   el = so + Vector((0.4, sg * 0.6, -a1)); hd = el + Vector((0.8, 0, -a2))
        elif pose == "wide": el = so + Vector((0.6, sg * a1 * 0.8, -a1 * 0.6)); hd = el + Vector((0.8, sg * a2 * 0.5, -a2 * 0.8))
        elif pose == "corner": el = so + Vector((1.6, sg * 0.6, -a1)); hd = el + Vector((1.8, 0, -a2 * 0.7))
        elif pose == "hidden": el = so + Vector((1.6, -sg * 0.8, -a1 * 0.7)); hd = el + Vector((1.4, -sg * 1.0, -a2 * 0.3))
        elif pose == "T":    el = so + Vector((0, sg * a1, 0.3)); hd = el + Vector((0.3, sg * 0.4, a2))
        elif pose == "back": el = so + Vector((-1.4, sg * 0.8, -a1 * 0.8)); hd = el + Vector((-1.6, sg * 0.4, -a2 * 0.6))
        J["upper_arm." + s] = (so, el); J["forearm." + s] = (el, hd)
        J["hand." + s] = (hd, hd + (hd - el).normalized() * 1.6)
        hw = min(r * 0.42, 3.4) if kind != "box" else tx * 0.36
        hp = Vector((0 if kind != "box" else 0, sg * hw, hipz))
        kn = Vector((0.5 if kind != "box" else 0, sg * hw * (1.15 if kind == "box" else 1.0), hipz - leg * 0.55))
        if kind == "box": hp = Vector((sg * 0 + tx * 0.0, sg * hw, hipz))
        an = Vector((0, sg * hw * (1.25 if kind == "box" else 1.0), 1.2))
        J["thigh." + s] = (hp, kn); J["shin." + s] = (kn, an); J["foot." + s] = (an, an + Vector((2.2, 0, -0.6)))
    # tail: curls up behind (-X)
    T = P["tail"]; tb = Vector((-tx * 0.45 if kind not in ("box",) else -tx * 0.5, 0, hipz + 0.5)); pts = [tb]
    dirs = [Vector((-1, 0, 0.35)), Vector((-0.6, 0, 1.0)), Vector((0.3, 0, 1.0)), Vector((0.9, 0, 0.3))]
    for k, d in enumerate(dirs): pts.append(pts[-1] + d.normalized() * 2.2 * T)
    for k in range(4): J["tail.0%d" % (k + 1)] = (pts[k], pts[k + 1])
    top = J["head"][1].z + (2.6 if P.get("crown") else 0.0)
    J["socket_marker"] = (Vector((0, 0, top + 4.0)), Vector((0, 0, top + 6.0)))
    J["socket_hand.R"] = (J["hand.R"][1], J["hand.R"][1] + Vector((1.5, 0, 0)))
    return J

PARENT = {"hips": "root", "spine": "hips", "chest": "spine", "neck": "chest", "head": "neck", "jaw": "head", "ear.L": "head", "ear.R": "head",
          "shoulder.L": "chest", "upper_arm.L": "shoulder.L", "forearm.L": "upper_arm.L", "hand.L": "forearm.L",
          "shoulder.R": "chest", "upper_arm.R": "shoulder.R", "forearm.R": "upper_arm.R", "hand.R": "forearm.R",
          "thigh.L": "hips", "shin.L": "thigh.L", "foot.L": "shin.L", "thigh.R": "hips", "shin.R": "thigh.R", "foot.R": "shin.R",
          "tail.01": "hips", "tail.02": "tail.01", "tail.03": "tail.02", "tail.04": "tail.03",
          "socket_marker": "head", "socket_hand.R": "hand.R", "root": None}

def monkey_model(name, P, J):
    m = Model(); k = name; r = P["r"]; kind, tx, ty, tz = P["torso"]
    fur, shade, skin, dom, acc = k + "_fur", k + "_fur_shade", "skin", k + "_dom", k + "_acc"
    hz = J["hips"][0].z; cz = (J["chest"][0].z + J["chest"][1].z) / 2
    H = lambda f: (lambda h: f(h))
    # ---- torso by silhouette kind
    if kind == "ball":
        m.part(lambda h: ellipsoid((0, 0, hz + tz * 0.45), (tx / 2 + h, ty / 2 + h, tz / 2 + 1.0 + h), 10, 6), fur, "spine")
        m.part(lambda h: ellipsoid((tx * 0.3, 0, hz + tz * 0.4), (tx * 0.22 + h, ty * 0.3 + h, tz * 0.32 + h), 6, 4), skin, "spine")
        m.part(lambda h: tube((0, 0, hz + tz * 0.15), (0, 0, hz + tz * 0.38), tx / 2 + 0.3 + h, tx / 2 + 0.3 + h, 10, caps=False), dom, "hips")
    elif kind == "v":
        m.part(lambda h: ellipsoid((0, 0, hz + tz * 0.75), (tx / 2 + h, ty / 2 + h, tz * 0.45 + h), 10, 5), dom, "chest")
        m.part(lambda h: ellipsoid((0, 0, hz + tz * 0.2), (tx * 0.35 + h, ty * 0.25 + h, tz * 0.35 + h), 8, 4), fur, "hips")
        for sg in (1, -1):
            m.part(lambda h, sg=sg: ellipsoid((0, sg * ty * 0.42, hz + tz * 1.0), (2.0 + h, 2.2 + h, 1.4 + h), 6, 3), acc, "chest")
    elif kind == "box":
        m.part(lambda h: box((0, 0, hz + tz * 0.5), (tx + 2 * h, ty + 2 * h, tz + 2 * h)), dom, "spine")
        m.part(lambda h: box((0, 0, hz + tz + 0.6), (tx * 0.8 + 2 * h, ty * 0.8 + 2 * h, 1.2 + 2 * h)), acc, "chest")
        m.part(lambda h: box((tx / 2, 0, hz + tz * 0.5), (0.8 + 2 * h, ty * 0.5 + 2 * h, tz * 0.6 + 2 * h)), fur, "spine")
    elif kind == "bell":
        hn = math.radians(P.get("hunch", 0))
        m.part(lambda h: tube((0.6, 0, hz + 0.6), (1.4, 0, hz + tz), tx + 0.8 + h, 1.6 + h, 9), dom, "spine")
        m.part(lambda h: tube((0.6, 0, hz + 0.6), (0.6, 0, hz + 1.8), tx + 1.2 + h, tx + 0.9 + h, 9, caps=False), acc, "hips")
    elif kind == "coat":
        m.part(lambda h: tube((0, 0, hz - 2.6), (0, 0, hz + tz), tx + h, tx * 0.8 + h, 7), dom, "spine")
        m.part(lambda h: tube((0, 0, hz + tz - 1.0), (0, 0, hz + tz + 1.4), tx * 1.1 + h, tx * 0.7 + h, 7), acc, "chest")
    elif kind == "slim":
        m.part(lambda h: ellipsoid((0, 0, hz + tz * 0.5), (tx / 2 + 0.6 + h, ty / 2 + h, tz * 0.55 + h), 8, 4), fur, "spine")
        m.part(lambda h: tube((0, 0, hz + tz * 0.2), (0, 0, hz + tz * 0.38), ty / 2 + 0.5 + h, ty / 2 + 0.5 + h, 8, caps=False), acc, "spine")
        m.part(lambda h: tube((0, 0, hz + tz * 0.38), (0, 0, hz + tz * 1.0), ty / 2 + 0.3 + h, ty / 2 - 0.2 + h, 8, caps=False), dom, "chest")
    elif kind == "flare":
        m.part(lambda h: tube((0, 0, hz - 0.5), (0, 0, hz + tz), 2.4 + h, ty / 2 + h, 8), dom, "chest")
        m.part(lambda h: tube((0, 0, hz + tz), (0, 0, hz + tz + 1.2), ty / 2 + h, 1.8 + h, 8, caps=False), acc, "chest")
    # ---- identity scarf band (team tint slot)
    nz = J["neck"][0].z
    sr = {"ball": 3.2, "v": 3.4, "box": 3.6, "bell": 2.4, "coat": 2.8, "slim": 2.4, "flare": 2.2}[kind]
    if kind == "ball" and name == "kip": sr = 2.6
    m.part(lambda h: tube(J["neck"][0] + Vector((0, 0, -0.4)), J["neck"][0] + Vector((0, 0, 1.0)), sr + 0.2 + h, sr - 0.4 + h, 8, caps=False), "p1", "neck", slot="identity")
    # ---- head
    hc = J["jaw"][0]; hr = P["head"]
    m.part(lambda h: ellipsoid(hc, (hr * 0.95 + h, hr + h, hr * 0.95 + h), 8, 6), fur, "head")
    m.part(lambda h: ellipsoid(hc + Vector((hr * 0.75, 0, -hr * 0.3)), (hr * 0.45 + h, hr * 0.6 + h, hr * 0.42 + h), 6, 4), skin, "jaw")
    for sg in (1, -1):
        m.add(box(hc + Vector((hr * 0.82, sg * hr * 0.36, hr * 0.22)), (0.6, 0.7, 0.9)), "outline", "head", slot="eyes")
    for s in ("L", "R"):
        a, b = J["ear." + s]; e = P["ear"]
        m.part(lambda h, a=a, b=b, e=e: ellipsoid((a + b) / 2, (0.5 + h, e * 0.75 + h, e * 0.75 + h), 6, 3), skin, "ear." + s)
    if P.get("hat"):   # Sage: wide flat straw-hat brim (accent), separates Sage from Flick/Cinder from above
        hb = hc + Vector((0, 0, hr * 0.7))
        m.part(lambda h, hb=hb: tube(hb, hb + Vector((0, 0, 0.8)), P["hat"] + h, P["hat"] - 0.6 + h, 10), acc, "head")
        m.part(lambda h, hb=hb: tube(hb + Vector((0, 0, 0.8)), hb + Vector((0, 0, 2.8)), 3.2 + h, 2.6 + h, 6), acc, "head")
    if P.get("crown"):
        for q in range(4):
            th = math.pi / 4 + q * math.pi / 2; base = hc + Vector((math.cos(th) * hr * 0.4, math.sin(th) * hr * 0.4, hr * 0.8))
            m.part(lambda h, base=base, th=th: tube(base, base + Vector((math.cos(th) * 1.6, math.sin(th) * 1.6, 3.2)), 1.0 + h, 0.0, 4), acc, "head")
    # ---- arms
    for s in ("L", "R"):
        if P["arm_pose"] != "hidden":
            m.part(lambda h, s=s: tube(J["upper_arm." + s][0], J["upper_arm." + s][1], 1.2 + h, 1.0 + h, 5), fur, "upper_arm." + s)
            m.part(lambda h, s=s: tube(J["forearm." + s][0], J["forearm." + s][1], 1.0 + h, 0.9 + h, 5), fur, "forearm." + s)
        else:
            m.part(lambda h, s=s: tube(J["forearm." + s][0], J["forearm." + s][1], 0.9 + h, 0.8 + h, 4), fur, "forearm." + s)
        f = P.get("fist", 1.3)
        m.part(lambda h, s=s, f=f: ellipsoid(J["hand." + s][0] + (J["hand." + s][1] - J["hand." + s][0]) * 0.3, (f + h, f + h, f + h), 6, 4), skin, "hand." + s)
    # ---- shoulder region (weighted to shoulder.L/R). Arms start at the shoulder tip by design; where the torso is
    # narrower than the shoulder span (boulder, brutus, sage) a short tube bridges the gap, and Patch's poncho gets
    # shoulder pads so the poncho can follow the shoulders. Tuck, cinder, flick, kip: torso already covers the bone.
    for s in ("L", "R"):
        sb, so = J["shoulder." + s]
        if name in ("boulder", "brutus", "sage"):
            m.part(lambda h, sb=sb, so=so: tube(sb, so, 1.3 + h, 1.2 + h, 5 if name != "sage" else 4), fur, "shoulder." + s)
        elif kind == "bell":
            c = (sb + so) / 2 + Vector((0.8, 0, -0.3))
            m.part(lambda h, c=c: ellipsoid(c, (1.9 + h, 1.6 + h, 1.3 + h), 6, 3), dom, "shoulder." + s)
    # ---- legs
    for s in ("L", "R"):
        if kind not in ("bell", "coat") or True:
            m.part(lambda h, s=s: tube(J["thigh." + s][0], J["thigh." + s][1], 1.3 + h, 1.1 + h, 5), shade, "thigh." + s)
            m.part(lambda h, s=s: tube(J["shin." + s][0], J["shin." + s][1], 1.1 + h, 0.9 + h, 5), shade, "shin." + s)
        a = J["foot." + s][0]
        fl = min(1.8, r * 0.22)
        m.part(lambda h, a=a, fl=fl: ellipsoid(a + Vector((fl * 0.5, 0, -0.4)), (fl + h, 1.0 + h, 0.8 + h), 6, 3), skin, "foot." + s)
    # ---- tail
    for q in range(1, 5):
        a, b = J["tail.0%d" % q]; w = 0.75 * P["tail"] ** 0.3
        m.part(lambda h, a=a, b=b, w=w, q=q: tube(a, b, w * (1.1 - q * 0.12) + h, w * (1.0 - q * 0.12) + h, 4), shade, "tail.0%d" % q)
    return m

def make_armature(name, J):
    ad = bpy.data.armatures.new(name + "_rig"); ob = bpy.data.objects.new(name + "_rig", ad)
    bpy.context.scene.collection.objects.link(ob); bpy.context.view_layer.objects.active = ob
    bpy.ops.object.mode_set(mode="EDIT")
    order = ["root"] + DEFORM + ["socket_marker", "socket_hand.R"]
    for bn in order:
        eb = ad.edit_bones.new(bn); eb.head, eb.tail = J[bn]; eb.roll = 0.0
        eb.use_deform = bn in DEFORM
    for bn in order:
        if PARENT[bn]: ad.edit_bones[bn].parent = ad.edit_bones[PARENT[bn]]
    bpy.ops.object.mode_set(mode="OBJECT")
    return ob

def _qworld(pb, axis, deg):
    R = pb.bone.matrix_local.to_quaternion()
    return R.inverted() @ Quaternion(FACE @ Vector(axis).normalized(), math.radians(deg)) @ R

def _lworld(pb, v):
    return pb.bone.matrix_local.to_quaternion().inverted() @ (FACE @ Vector(v))

CLIPS = {  # name: (frames, loop, keyframes{frame: {bone: [("r", axis, deg) | ("l", vec)]}})
    "idle": (60, True, {1: {}, 31: {"chest": [("r", (0, 1, 0), 3)], "head": [("r", (0, 1, 0), -4)], "tail.02": [("r", (1, 0, 0), 12)], "tail.03": [("r", (1, 0, 0), 10)],
                                 "upper_arm.L": [("r", (1, 0, 0), 4)], "upper_arm.R": [("r", (1, 0, 0), -4)], "hips": [("l", (0, 0, -0.3))]}, 61: {}}),
    "run": (24, True, {1: {"thigh.L": [("r", (0, 1, 0), -35)], "thigh.R": [("r", (0, 1, 0), 35)], "shin.R": [("r", (0, 1, 0), 40)],
                           "upper_arm.L": [("r", (0, 1, 0), 30)], "upper_arm.R": [("r", (0, 1, 0), -30)], "chest": [("r", (0, 1, 0), 10)], "tail.01": [("r", (0, 1, 0), 15)]},
                       7: {"hips": [("l", (0, 0, 1.0))], "chest": [("r", (0, 1, 0), 10)], "shin.L": [("r", (0, 1, 0), 30)], "shin.R": [("r", (0, 1, 0), 30)], "tail.01": [("r", (0, 1, 0), 15)]},
                       13: {"thigh.L": [("r", (0, 1, 0), 35)], "thigh.R": [("r", (0, 1, 0), -35)], "shin.L": [("r", (0, 1, 0), 40)],
                            "upper_arm.L": [("r", (0, 1, 0), -30)], "upper_arm.R": [("r", (0, 1, 0), 30)], "chest": [("r", (0, 1, 0), 10)], "tail.01": [("r", (0, 1, 0), 15)]},
                       19: {"hips": [("l", (0, 0, 1.0))], "chest": [("r", (0, 1, 0), 10)], "shin.L": [("r", (0, 1, 0), 30)], "shin.R": [("r", (0, 1, 0), 30)], "tail.01": [("r", (0, 1, 0), 15)]},
                       25: "=1"}),
    "splash": (36, False, {1: {}, 7: {"hips": [("l", (0, 0, -2))], "upper_arm.L": [("r", (1, 0, 0), 60)], "upper_arm.R": [("r", (1, 0, 0), -60)]},
                           25: {"hips": [("l", (0, 0, -9))], "upper_arm.L": [("r", (1, 0, 0), 120)], "upper_arm.R": [("r", (1, 0, 0), -120)], "head": [("r", (0, 1, 0), -20)]},
                           37: {"hips": [("l", (0, 0, -18))], "upper_arm.L": [("r", (1, 0, 0), 140)], "upper_arm.R": [("r", (1, 0, 0), -140)], "head": [("r", (0, 1, 0), -25)]}}),
    "crouch": (12, False, {1: {}, 7: {"hips": [("l", (0, 0, -1.5))], "chest": [("r", (0, 1, 0), 10)], "thigh.L": [("r", (0, 1, 0), -25)], "thigh.R": [("r", (0, 1, 0), -25)],
                                      "shin.L": [("r", (0, 1, 0), 35)], "shin.R": [("r", (0, 1, 0), 35)]},
                           13: {"hips": [("l", (0, 0, -3.0))], "chest": [("r", (0, 1, 0), 22)], "thigh.L": [("r", (0, 1, 0), -45)], "thigh.R": [("r", (0, 1, 0), -45)],
                                "shin.L": [("r", (0, 1, 0), 65)], "shin.R": [("r", (0, 1, 0), 65)], "upper_arm.L": [("r", (1, 0, 0), -25)], "upper_arm.R": [("r", (1, 0, 0), 25)]}}),
    "eliminate": (36, False, {1: {}, 9: {"hips": [("l", (0, 0, 2.0)), ("r", (1, 0, 0), 25)], "upper_arm.L": [("r", (1, 0, 0), 90)], "upper_arm.R": [("r", (1, 0, 0), -90)], "head": [("r", (1, 0, 0), 20)]},
                              21: {"hips": [("l", (0, 0, -1.0)), ("r", (1, 0, 0), 80)], "upper_arm.L": [("r", (1, 0, 0), 120)], "upper_arm.R": [("r", (1, 0, 0), -60)], "head": [("r", (1, 0, 0), 30)]},
                              37: {"hips": [("l", (0, 0, -3.5)), ("r", (1, 0, 0), 90)], "upper_arm.L": [("r", (1, 0, 0), 100)], "upper_arm.R": [("r", (1, 0, 0), -40)], "head": [("r", (1, 0, 0), 30)], "tail.01": [("r", (0, 1, 0), -40)]}}),
}

def add_clips(arm):
    arm.animation_data_create()
    for cname, (n, loop, keys) in CLIPS.items():
        act = bpy.data.actions.new(cname); act.use_fake_user = True; act.use_frame_range = True
        act.frame_start, act.frame_end = 1, n + 1; act.use_cyclic = loop
        arm.animation_data.action = act
        for fr in sorted(keys):
            kd = keys[keys[fr][1:] and int(keys[fr][1:])] if isinstance(keys[fr], str) else keys[fr]
            for pb in arm.pose.bones:
                pb.rotation_mode = "QUATERNION"; q = Quaternion(); l = Vector()
                for op in kd.get(pb.name, []):
                    if op[0] == "r": q = _qworld(pb, op[1], op[2]) @ q
                    else: l = _lworld(pb, op[1])
                pb.rotation_quaternion = q; pb.location = l
                if pb.name in DEFORM:
                    pb.keyframe_insert("rotation_quaternion", frame=fr); pb.keyframe_insert("location", frame=fr)
        for fc in act.fcurves:
            for kp in fc.keyframe_points: kp.interpolation = "LINEAR"
    arm.animation_data.action = bpy.data.actions["idle"]
    for pb in arm.pose.bones: pb.rotation_quaternion = Quaternion(); pb.location = Vector()

FACE = Matrix.Rotation(math.radians(90), 3, "Z")   # authored facing +X -> exported facing glTF -Z (Godot forward)

def build_monkey(name):
    reset_scene(); P = ROSTER[name]; J = monkey_layout(name, P)
    mdl = monkey_model(name, P, J)
    mdl.vs = [tuple(FACE @ Vector(v)) for v in mdl.vs]
    J = {k: (FACE @ a, FACE @ b) for k, (a, b) in J.items()}
    arm = make_armature("mon_" + name, J)
    ob = build_object("mon_" + name, mdl)
    for bn in DEFORM: ob.vertex_groups.new(name=bn)
    for ti, t in enumerate(mdl.tris):
        for k in t: ob.vertex_groups[mdl.bone[ti]].add([k], 1.0, "REPLACE")
    ob.parent = arm; mod = ob.modifiers.new("Armature", "ARMATURE"); mod.object = arm
    add_clips(arm)
    tris = tri_count(ob); hull = sum(1 for c in mdl.slot if c == "outline")
    assert mdl.hull_ok == hull, (name, mdl.hull_ok, hull)   # every outline face checked (eyes use the outline colour but slot "eyes")
    assert tris <= BUDGET[name] <= 1500, (name, tris, BUDGET[name])
    path = os.path.join(SRC, "monkey", "mon_" + name)
    save_and_export(path, export_anim=True)
    return {"id": "mon_" + name, "kind": "monkey", "tris_blender": tris, "outline_tris": hull, "hull_faces_inward": mdl.hull_ok, "budget": BUDGET[name],
            "collision_radius_wu": P["r"], "forward": "-Z (glTF/Godot)", "bones": len(arm.data.bones), "deform_bones": sum(1 for b in arm.data.bones if b.use_deform),
            "clips": {c: CLIPS[c][0] for c in CLIPS}, "top_z": round(max(v[2] for v in mdl.vs), 3),
            "socket_marker_z": round(J["socket_marker"][0].z, 3)}, (arm, ob)

# ---------------------------------------------------------------- camera-view silhouettes (Godot world_map.gd math)
VIEW = (640, 360); FOV_H = 70.0; PITCH = 56.0; SCALE = 3
def cam_model():
    th = math.tan(math.radians(FOV_H) / 2) * VIEW[1] / VIEW[0]
    dist = (VIEW[0] / 2) / (th * VIEW[0] / VIEW[1]); p = math.radians(PITCH)
    fwd = Vector((0, -math.sin(p), -math.cos(p))); by = Vector((0, math.cos(p), -math.sin(p))); bx = Vector((1, 0, 0))
    return th, dist, fwd, bx, by

def project(pg, look=Vector((0, 0, 0))):
    th, dist, fwd, bx, by = cam_model(); cam = look - fwd * dist; v = pg - cam; z = max(v.dot(fwd), 1e-3)
    ppu = (VIEW[1] / 2) / th
    return ((VIEW[0] / 2 + v.dot(bx) / z * ppu) * SCALE, (VIEW[1] / 2 - v.dot(by) / z * ppu) * SCALE)

def unproject(sx, sy):
    th, dist, fwd, bx, by = cam_model(); cam = -fwd * dist; ppu = (VIEW[1] / 2) / th
    d = (fwd + bx * ((sx - VIEW[0] / 2) / ppu) + by * (-(sy - VIEW[1] / 2) / ppu))
    t = -cam.y / d.y; return cam + d * t

POSITIONS = {"centre": (320, 180), "top_left": (80, 50), "top_right": (560, 50), "bottom_left": (80, 310), "bottom_right": (560, 310)}

def silhouettes(arm, ob):
    out = {}
    dg = bpy.context.evaluated_depsgraph_get()
    for clip, frame in (("idle", 1), ("run", 7)):
        arm.animation_data.action = bpy.data.actions[clip]; bpy.context.scene.frame_set(frame); dg.update()
        ev = ob.evaluated_get(dg); me = ev.to_mesh()
        pts = [ev.matrix_world @ v.co for v in me.vertices]; tris = [tuple(p.vertices) for p in me.polygons]
        ev.to_mesh_clear()
        for pos, (sx, sy) in POSITIONS.items():
            g = unproject(sx, sy)
            for yi in range(8):
                yaw = yi * math.pi / 4; c, s = math.cos(yaw), math.sin(yaw)
                # Blender (x,y,z) -> Godot (x, z, -y); yaw about up; place at ground point g
                # Blender (x,y,z) -> Godot local (x, z, -y); yaw about Godot up; then place at ground point g
                scr = [project(Vector((g.x + c * p.x + s * (-p.y), p.z, g.z - s * p.x + c * (-p.y)))) for p in pts]
                out["%s|%d|%s|%d" % (clip, frame, pos, yi * 45)] = [[round(scr[k][0], 2), round(scr[k][1], 2)] for t in tris for k in t]
    return out

# ---------------------------------------------------------------- static assets (batches 2-5)
def static_asset(aid, kind, mdl, budget, extra=None):
    ob = build_object(aid, mdl); tris = tri_count(ob)
    assert tris <= budget, (aid, tris, budget)
    save_and_export(os.path.join(SRC, kind, aid))
    d = {"id": aid, "kind": kind, "tris_blender": tris, "budget": budget}
    d.update(extra or {}); return d

def band(colours, z0, z1):
    def f(tri):
        z = sum(v.z for v in tri) / 3; t = (z - z0) / max(z1 - z0, 1e-6)
        return colours[min(len(colours) - 1, max(0, int(t * len(colours))))]
    return f

def batch_rocks():
    res = []
    reset_scene(); rng = random.Random(1001); m = Model()
    m.add(dome((0, 0, 0), 10.0, 8.0, 12, 4, rng, 0.10), None, face_colour=band(["rock_dark", "rock", "rock_light"], 0, 8))
    m.add(dome((3.0, -3.5, 5.5), 4.0, 3.5, 7, 3, rng, 0.12), None, face_colour=band(["rock", "rock_light"], 5.5, 9))
    m.add(dome((-5.0, 3.5, 0), 3.0, 3.0, 7, 3, rng, 0.12), None, face_colour=band(["rock_dark", "rock"], 0, 3))
    res.append(static_asset("obs_rock", "obstacle", m, 400, {"collision_radius_wu": 10}))
    reset_scene(); rng = random.Random(1002); m = Model()
    m.add(dome((0, 0, 0), 16.0, 13.0, 16, 6, rng, 0.08), None, face_colour=band(["rock_dark", "rock", "rock", "rock_light"], 0, 13))
    m.add(dome((5.0, 4.0, 9.5), 5.5, 4.5, 9, 3, rng, 0.10), None, face_colour=band(["rock", "rock_light", "moss"], 9.5, 14))
    m.add(dome((-9.0, -10.0, 0), 4.0, 3.5, 8, 3, rng, 0.12), None, face_colour=band(["rock_dark", "rock"], 0, 3.5))
    res.append(static_asset("obs_boulder", "obstacle", m, 600, {"collision_radius_wu": 16}))
    return res

def batch_trees():
    res = []
    TRUNK_H, CANOPY_R, CANOPY_Y = 26.0, 30.0, 34.0
    reset_scene(); m = Model()
    rs = [6.0, 5.2, 4.7, 4.2]; zs = [0, 8, 17, TRUNK_H]
    for i in range(3):
        m.add(tube((0, 0, zs[i]), (0.3 * i, 0, zs[i + 1]), rs[i], rs[i + 1], 8, caps=(i in (0, 2))), "wood" if i % 2 == 0 else "wood_dark")
    for q in range(4):
        th = q * math.pi / 2 + 0.4
        m.add(tube((math.cos(th) * 4.5, math.sin(th) * 4.5, 2.5), (math.cos(th) * 6.0, math.sin(th) * 6.0, 0), 1.4, 0.6, 4), "wood_dark")
    res.append(static_asset("obs_trunk", "obstacle", m, 300, {"collision_radius_wu": 6, "height": TRUNK_H}))
    reset_scene(); m = Model()
    m.add(tube((0, 0, 0), (0, 0, 6.5), 6.0, 5.6, 9), None, face_colour=lambda t: "edge_light" if min(v.z for v in t) > 6.4 else "wood")
    m.add(tube((0, 0, 6.5), (0, 0, 6.6), 3.4, 3.4, 7), "wood_dark")
    res.append(static_asset("obs_stump", "obstacle", m, 200, {"collision_radius_wu": 6}))
    reset_scene(); m = Model(); rng = random.Random(1003)
    blobs = [((0, 0, CANOPY_Y), (22, 22, 10), "leaf"), ((12, 9, CANOPY_Y + 2), (14, 13, 8), "leaf_light"),
             ((-11, 8, CANOPY_Y - 1), (13, 13, 8), "leaf_dark"), ((-4, -13, CANOPY_Y + 1), (14, 12, 8), "leaf"), ((10, -10, CANOPY_Y - 1), (12, 11, 7), "leaf_dark")]
    for c, rr, col in blobs:
        m.add(ellipsoid(c, rr, 9, 5), col)
    res.append(static_asset("obs_canopy", "obstacle", m, 500, {"canopy_radius_wu": CANOPY_R, "canopy_y": CANOPY_Y}))
    reset_scene(); m = Model()
    pts = [Vector((0, 0, 0))]
    for i in range(6): pts.append(pts[-1] + Vector((0.9 + i * 0.25, 0, 5.2)))
    for i in range(6):
        m.add(tube(pts[i], pts[i + 1], 5.0 - i * 0.45, 4.6 - i * 0.45, 7, caps=(i in (0, 5))), "wood" if i % 2 == 0 else "wood_dark")
    top = pts[-1]
    for f in range(6):
        th = f * math.pi / 3 + 0.3; d = Vector((math.cos(th), math.sin(th), 0)); side = Vector((-d.y, d.x, 0))
        prev = top; L = 20.0
        for sgm in range(5):
            t0, t1 = sgm / 5, (sgm + 1) / 5
            p0 = top + d * L * t0 + Vector((0, 0, 3.5 * math.sin(math.pi * t0 * 0.9) - 6 * t0 * t0))
            p1 = top + d * L * t1 + Vector((0, 0, 3.5 * math.sin(math.pi * t1 * 0.9) - 6 * t1 * t1))
            w0, w1 = 3.6 * math.sin(math.pi * (0.15 + t0 * 0.8)), 3.6 * math.sin(math.pi * (0.15 + t1 * 0.8))
            vs = [p0 + side * w0 + Vector((0, 0, -0.6)), p0, p0 - side * w0 + Vector((0, 0, -0.6)), p1 + side * w1 + Vector((0, 0, -0.6)), p1, p1 - side * w1 + Vector((0, 0, -0.6))]
            tr = [(0, 1, 4), (0, 4, 3), (1, 2, 5), (1, 5, 4)]
            col = "leaf" if f % 2 == 0 else "leaf_dark"
            for back in (0, 1):
                base = len(m.vs); m.vs += [tuple(v) for v in vs]
                for t in tr:
                    tt = t if back == 0 else (t[0], t[2], t[1])
                    m.tris.append(tuple(base + k for k in tt)); m.col.append(col); m.bone.append(None); m.slot.append(col)
    for q in range(3):
        th = q * 2.1
        m.add(ellipsoid(top + Vector((math.cos(th) * 2.2, math.sin(th) * 2.2, -1.8)), (1.6, 1.6, 1.8), 6, 4), "wood_dark")
    res.append(static_asset("obs_palm", "obstacle", m, 1200, {"collision_radius_wu": 5}))
    return res

def batch_terrain():
    res = []
    R = 336.0; SEG = 128; RINGS = 7
    reset_scene(); m = Model(); rng = random.Random(1004)
    grass = ["grass", "grass", "grass_shade", "grass_light", "grass", "grass_dry"]
    vs = [(0, 0, 0)]
    for i in range(1, RINGS + 1):
        rr = R * (i / RINGS) ** 0.85
        for j in range(SEG): th = 2 * math.pi * j / SEG; vs.append((rr * math.cos(th), rr * math.sin(th), 0))
    ring = lambda i, j: 1 + (i - 1) * SEG + j % SEG
    tris = []; cols = []
    seg_inner = 16
    for j in range(SEG):
        tris.append((0, ring(1, j), ring(1, j + 1)))
    for i in range(1, RINGS):
        for j in range(SEG):
            a, b, c, d = ring(i, j), ring(i + 1, j), ring(i + 1, j + 1), ring(i, j + 1)
            tris += [(a, b, c), (a, c, d)]
    base = 0; m.vs = vs
    for t in tris:
        tt = t if Vector(vs[t[1]]) .__sub__(Vector(vs[t[0]])).cross(Vector(vs[t[2]]) - Vector(vs[t[0]])).z > 0 else (t[0], t[2], t[1])
        c = grass[rng.randrange(len(grass))]
        m.tris.append(tt); m.col.append(c); m.bone.append(None); m.slot.append(c)
    res.append(static_asset("ter_platform", "terrain", m, 2000, {"radius_wu": R, "note": "builder shader-cuts at the server radius"}))
    reset_scene(); m = Model(); W = [(R - 10, "sand"), (R - 3, "wet_sand"), (R + 1, None)]
    vs = []
    for rr, _ in W:
        for j in range(SEG): th = 2 * math.pi * j / SEG; vs.append((rr * math.cos(th), rr * math.sin(th), 0.05))
    m.vs = vs
    for b in range(2):
        for j in range(SEG):
            a, bb, c, d = b * SEG + j, (b + 1) * SEG + j, (b + 1) * SEG + (j + 1) % SEG, b * SEG + (j + 1) % SEG
            for t in ((a, bb, c), (a, c, d)):
                tt = t if (Vector(vs[t[1]]) - Vector(vs[t[0]])).cross(Vector(vs[t[2]]) - Vector(vs[t[0]])).z > 0 else (t[0], t[2], t[1])
                m.tris.append(tt); m.col.append(W[b][1]); m.bone.append(None); m.slot.append(W[b][1])
    res.append(static_asset("ter_rim", "terrain", m, 512, {"radius_wu": R, "width_wu": 11}))
    reset_scene(); m = Model(); m.vs = [(-1200, -1200, -0.5), (1200, -1200, -0.5), (1200, 1200, -0.5), (-1200, 1200, -0.5)]
    for t in ((0, 1, 2), (0, 2, 3)): m.tris.append(t); m.col.append("water"); m.bone.append(None); m.slot.append("water")
    res.append(static_asset("ter_water", "terrain", m, 2))
    for vi, col in enumerate(("grass_shade", "grass_light")):
        reset_scene(); m = Model(); rng = random.Random(1010 + vi)
        for bl in range(4):
            th = bl * math.pi / 2 + rng.uniform(-0.4, 0.4); d = Vector((math.cos(th), math.sin(th), 0)); s = Vector((-d.y, d.x, 0))
            b0 = d * 0.6; vs = [b0 - s * 0.7, b0 + s * 0.7, b0 + d * 1.6 + Vector((0, 0, 3.0 + rng.uniform(0, 1.2)))]
            for tt in ((0, 1, 2), (0, 2, 1)):
                base = len(m.vs); m.vs += [tuple(v) for v in vs]
                m.tris.append(tuple(base + k for k in tt)); m.col.append(col); m.bone.append(None); m.slot.append(col)
        res.append(static_asset("ter_grass_tuft_%d" % (vi + 1), "terrain", m, 24))
    return res

def batch_mud():
    res = []
    reset_scene(); m = Model()
    m.vs = [(math.cos(2 * math.pi * j / 24), math.sin(2 * math.pi * j / 24), 0.02) for j in range(24)]
    for j in range(1, 23): m.tris.append((0, j, j + 1)); m.col.append("mud"); m.bone.append(None); m.slot.append("mud")
    res.append(static_asset("ter_mud_disc", "terrain", m, 64, {"note": "unit-radius disc; builder places one per circle, scaled to r"}))
    lay = json.load(open(os.path.join(REPO, "proposals", "O-reference-fallback-layouts.json")))["layouts"]
    picked = {}
    for key in sorted(lay):
        for e in lay[key]:
            if e["kind"] == "mud" and e["circles_k"] not in picked: picked[e["circles_k"]] = (key, e)
    for k in sorted(picked):
        key, e = picked[k]; reset_scene(); m = Model()
        for ci, c in enumerate(e["circles"]):
            cx, cy = c["x"] - e["x"], -(c["y"] - e["y"])     # WU y (south) -> Blender -y
            n = 20 if c["r"] > 12 else 14          # top-only fans (decal on the ground)
            for rr, nn, col, dz, ox in ((c["r"], n, "mud", 0.02, 0.0), (c["r"] * 0.55, 8, "mud_dark", 0.035, c["r"] * 0.15)):
                base = len(m.vs)
                m.vs += [(cx + ox + rr * math.cos(2 * math.pi * j / nn), cy + rr * math.sin(2 * math.pi * j / nn), dz + 0.002 * ci) for j in range(nn)]
                for j in range(1, nn - 1): m.tris.append((base, base + j, base + j + 1)); m.col.append(col); m.bone.append(None); m.slot.append(col)
        res.append(static_asset("ter_mud_blob_k%d" % k, "terrain", m, 300, {"layout": key, "anchor_wu": [e["x"], e["y"]], "length_wu": e["length_wu"], "circles": e["circles"]}))
    return res

# ---------------------------------------------------------------- main
def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    if argv[:1] == ["--export-only"]:
        bpy.ops.wm.open_mainfile(filepath=argv[1]); out = argv[2] if len(argv) > 2 else argv[1][:-6] + ".glb"
        export(out, any(o.type == "ARMATURE" for o in bpy.data.objects)); return
    batch = argv[argv.index("--batch") + 1] if "--batch" in argv else "all"
    os.makedirs(SRC, exist_ok=True); write_atlas(os.path.join(SRC, "palette_atlas.png"))
    batches = ["monkeys", "rocks", "trees", "terrain", "mud"] if batch == "all" else [batch]
    for b in batches:
        if b == "monkeys":
            man, sil = [], {}
            for n in ROSTER:
                d, (arm, ob) = build_monkey(n); man.append(d); sil[n] = silhouettes(arm, ob)
            json.dump(sil, open(SIL_PATH, "w"), separators=(",", ":"), sort_keys=True)
        else:
            man = {"rocks": batch_rocks, "trees": batch_trees, "terrain": batch_terrain, "mud": batch_mud}[b]()
        json.dump({"batch": b, "blender": bpy.app.version_string, "assets": man}, open(os.path.join(SRC, "manifest_%s.json" % b), "w"), indent=1, sort_keys=True)
        print("GEN3D_DONE", b, [(a["id"], a["tris_blender"]) for a in man])

main()
