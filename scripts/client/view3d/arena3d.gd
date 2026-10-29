extends Node3D
## AMEND-Q 3D world view (milestone 1-2: placeholder primitives sized to the collision radii).
## Display only: reads Simulation state, never writes it. Height is cosmetic (Invariant Q1).
## Layers: 1 = gameplay world, 3 = proof-only platform copy (unshaded, top-down proof camera only).

const LAYER_WORLD := 1
const LAYER_PROOF := 4          # bit value of layer 3
const LAYER_SHORE := 8          # bit value of layer 4: water/foam proof copy (G1-AC39 shoreline frame only)
const MONKEY_H := 14.0          # cosmetic body height
const BAR_H := 24.0             # cosmetic height of the HP-bar anchor above the ground (G1-AC16)
const CANOPY_R := 30.0          # canopy art was 64 px wide
const CANOPY_Y := 34.0
const CANOPY_FADE_ALPHA := 0.45 # Q G1-AC22: <= 50% when a monkey is under or behind it
const SINK_TICKS := 20          # OBSTACLE sink display (2D: 2 frames x 10 ticks); collision ends on the server step tick (G1-AC21). Independent of the monkey splash clip (36 ticks), which plays after a monkey is eliminated; no shared rule.
const SUN_AZIMUTH := 135.0      # Q (owner 11:11): fixed sun, azimuth from north clockwise
const SUN_ELEVATION := 50.0

var sim: Simulation
var wm: WorldMap
var spec: Dictionary
var ui: Dictionary
var fur := {}
var platform: MeshInstance3D
var platform_proof: MeshInstance3D
var water: MeshInstance3D
var water_proof: MeshInstance3D
var monkeys := {}      # id -> {root, body (Art scene), ring}
var obstacles := {}    # obstacle id -> {root, top, canopy}
var sun: DirectionalLight3D
var canopy_faded := {} # obstacle id -> bool (logs)
var fx_log := []       # [tick, kind, where] (proof logs)
var _prev_r := -1.0
var _prev_alive := {}
var _prev_sunk := {}
const FOAM_HEX := "e6f4f1"     # palette foam
const EARTH_HEX := "7a5030"    # palette earth
const GRASS_HEX := "a8c060"    # palette grass

func setup(s: Simulation, world_map: WorldMap) -> void:
	sim = s
	wm = world_map
	spec = DataLoader.load_json("res://art/spec.json")
	ui = DataLoader.load_json("res://data/ui_layout.json")
	var pal: Dictionary = DataLoader.load_json("res://art/palette.json")
	for c in pal.colors:
		if String(c.id).ends_with("_fur"): fur[String(c.id).trim_suffix("_fur")] = Color(String(c.hex))
		if String(c.id).length() == 2 and String(c.id).begins_with("p"): pcol[String(c.id)] = Color(String(c.hex))
	_make_env()
	_make_platform()
	for p in sim.players: _make_monkey(p)
	for o in sim.obstacles: _make_obstacle(o)
	_make_tufts()
	spell_fx = SpellFx3D.new(); spell_fx.name = "SpellFx"; add_child(spell_fx); spell_fx.setup(sim)   # spec 2026-10-28

static func sun_direction() -> Vector3:
	## unit vector from the ground TOWARD the sun; north = -z, east = +x
	var a := deg_to_rad(SUN_AZIMUTH); var e := deg_to_rad(SUN_ELEVATION)
	return Vector3(sin(a) * cos(e), sin(e), -cos(a) * cos(e))

func _make_env() -> void:
	sun = DirectionalLight3D.new()
	sun.name = "Sun"
	sun.light_energy = 0.75
	sun.shadow_enabled = true      # Q-A5: one fixed directional sun shadow
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 900.0
	sun.light_cull_mask = LAYER_WORLD
	add_child(sun)
	sun.look_at_from_position(sun_direction(), Vector3.ZERO, Vector3.UP)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("1f4e6b")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1, 1, 1)
	env.ambient_light_energy = 0.35
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	we.environment = env
	add_child(we)

func _tex(path: String) -> Texture2D: return load("res://art/" + path)

func _platform_material(shader_path: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(shader_path)
	var fl: Dictionary = spec.floor
	m.set_shader_parameter("floor_tiles", _tex(fl.file))
	m.set_shader_parameter("floor_variants", (fl.cols_grass as Array).size())
	m.set_shader_parameter("floor_size", Vector2(fl.sheet[0], fl.sheet[1]))
	var pr: Dictionary = ui.platform
	var ws := Color(String(pr.wet_sand_hex))
	m.set_shader_parameter("wet_sand", Vector3(ws.r, ws.g, ws.b))
	m.set_shader_parameter("end_luma_frac", float(pr.telegraph_end_luma_frac))
	m.set_shader_parameter("wet_hue_mix", float(pr.telegraph_wet_sand_hue_mix))
	m.set_shader_parameter("rim_strip", _tex(spec.arena.rim_strip.file))
	m.set_shader_parameter("ring_fx", _tex(spec.arena.ring_fx.file))
	return m

func _make_platform() -> void:
	var pm: Mesh = mesh_of(MODELS.platform)    # Art ter_platform (r 336); the shader cuts it at the server radius
	platform = MeshInstance3D.new()
	platform.name = "Platform"
	platform.mesh = pm
	platform.position = WorldMap.to3(sim.rules.center)
	platform.material_override = _platform_material("res://scripts/client/view3d/platform3d.gdshader")
	platform.layers = LAYER_WORLD
	add_child(platform)
	platform_proof = MeshInstance3D.new()
	platform_proof.name = "PlatformProof"
	platform_proof.mesh = pm
	platform_proof.position = platform.position
	platform_proof.material_override = _platform_material("res://scripts/client/view3d/platform3d_proof.gdshader")
	platform_proof.layers = LAYER_PROOF
	platform_proof.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(platform_proof)
	# G1-AC39 (QA 0b18956): Art's ter_platform is split into 4 material surfaces whose shared edges are not welded,
	# so the rasteriser leaves pixel cracks (174 holes in the top-down proof, a ~150 px diagonal). A flat crack-filler
	# quad under each copy, same shader + material (texture is world-position based, so it is identical texel-for-
	# texel), shows through any crack. 0.05 units below y = 0: cosmetic only; Art's mesh stays the visible surface.
	for src in [platform, platform_proof]:
		var under := MeshInstance3D.new()
		var qm := PlaneMesh.new()
		var half := 336.0 + 8.0   # Art platform disc r 336 (+ margin); the shader cuts at the server radius
		qm.size = Vector2(half * 2.0, half * 2.0)
		under.name = String(src.name) + "Filler"
		under.mesh = qm
		under.position = src.position + Vector3(0, -0.05, 0)
		under.material_override = src.material_override
		under.layers = src.layers
		under.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(under)
	var wmesh: Mesh = mesh_of(MODELS.water)    # Art ter_water (2 tris, y -0.5); foam/colour from water3d shader
	water = MeshInstance3D.new()
	water.name = "Water"
	water.mesh = wmesh
	water.position = WorldMap.to3(sim.rules.center, -1.0)
	var wmat := ShaderMaterial.new()
	wmat.shader = load("res://scripts/client/view3d/water3d.gdshader")
	water.material_override = wmat
	water.layers = LAYER_WORLD
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)
	water_proof = MeshInstance3D.new()
	water_proof.name = "WaterProof"
	water_proof.mesh = wmesh
	water_proof.position = water.position
	var pmat := ShaderMaterial.new()
	pmat.shader = load("res://scripts/client/view3d/water3d_proof.gdshader")
	water_proof.material_override = pmat
	water_proof.layers = LAYER_SHORE
	water_proof.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water_proof)

func update_platform(m: ShaderMaterial) -> void:
	var t := sim.tick_n
	m.set_shader_parameter("radius", sim.arena.radius)
	m.set_shader_parameter("start_radius", sim.rules.start_radius(sim.players.size()))
	m.set_shader_parameter("center", sim.rules.center)
	m.set_shader_parameter("ring_w", sim.rules.ring_width)
	m.set_shader_parameter("telegraph_t", t - sim.arena.telegraph_start_tick if sim.arena.telegraphing(t) else -1)

func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 1.0
	return m

## Model scene paths: Art's AMEND-Q models (art/tools/gen3d.py, batches e7225e2 / 75e6a51 / fbf154f / 7383cb2),
## swapped in by path. Monkeys face -Z (glTF/Godot), modelled at their collision radius (no runtime scale); the
## identity (team tint) surface is tinted per player in the engine (palette p1..p8), everything else keeps Art's
## atlas materials. Rigged monkeys (Rig Lab, art/rig/out; Patch only so far) play their clips by tick (clip_pose);
## the others keep the procedural bob until their rigs land.
const MON_DIR := "res://art/src3d/monkey/mon_%s.glb"
const RIG_DIR := "res://art/rig/out/mon_%s.glb"
const RIGGED := ["patch"]
const LOOP_CLIPS := ["idle", "run"]    # Rig Lab: idle 60 / run 25 loop; crouch 12, splash 36, eliminate 36 once

## Rig clips loop flags (glTF carries none) and no free-running playback: the view seeks by tick.
static func prepare_rig(ap: AnimationPlayer) -> void:
	for c in ap.get_animation_list():
		ap.get_animation(c).loop_mode = Animation.LOOP_LINEAR if String(c) in LOOP_CLIPS else Animation.LOOP_NONE
	ap.speed_scale = 0.0

static func clip_ticks(ap: AnimationPlayer, clip: String) -> int:
	return roundi(ap.get_animation(clip).length * 60.0)

## Pose clip at tick k since the clip started (60 fps clips, 1 frame = 1 tick): loops wrap, one-shots hold the end.
static func clip_pose(ap: AnimationPlayer, clip: String, k: int) -> void:
	var n := clip_ticks(ap, clip)
	var f := posmod(k, n) if clip in LOOP_CLIPS else clampi(k, 0, n)
	if ap.current_animation != clip: ap.play(clip)
	ap.seek(f / 60.0, true)
	for skn in ap.get_node(ap.root_node).find_children("*", "Skeleton3D", true, false):
		(skn as Skeleton3D).force_update_all_bone_transforms()   # pose applied this frame, not deferred (AC53)
const MODELS := {
	"rock": "res://art/src3d/obstacle/obs_rock.glb",          # footprint r 10
	"big_boulder": "res://art/src3d/obstacle/obs_boulder.glb", # r 16 (Gate 2 pool)
	"trunk": "res://art/src3d/obstacle/obs_trunk.glb",        # footprint r 6
	"stump": "res://art/src3d/obstacle/obs_stump.glb",        # r 6
	"canopy": "res://art/src3d/obstacle/obs_canopy.glb",      # visual only, r 30, origin on the ground
	"palm": "res://art/src3d/obstacle/obs_palm.glb",          # r 5 (Gate 2 pool)
	"platform": "res://art/src3d/terrain/ter_platform.glb",   # r 336 disc, shader-cut at the server radius
	"water": "res://art/src3d/terrain/ter_water.glb",
	"tuft1": "res://art/src3d/terrain/ter_grass_tuft_1.glb",
	"tuft2": "res://art/src3d/terrain/ter_grass_tuft_2.glb",
}
const ROCK_HEX := "7a7a88"   # palette rock (sink-flash reference only)
const WOOD_HEX := "7d6233"   # palette wood
var pcol := {}               # "p1".."p8" -> Color (identity tint)

static func mesh_of(path: String) -> Mesh:
	var st: SceneState = (load(path) as PackedScene).get_state()
	for i in st.get_node_count():
		for j in st.get_node_property_count(i):
			if String(st.get_node_property_name(i, j)) == "mesh": return st.get_node_property_value(i, j)
	return null

## A static model as a single MeshInstance3D (imported materials kept).
func _model(kind: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh_of(MODELS[kind])
	mi.layers = LAYER_WORLD
	return mi

func _flash_overlay() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0, 0, 0, 0.35)
	return m

## Art request (42cca41): the inverted-hull "outline" surface must not cast shadows (it darkened the body). Shadow
## casting is per instance, so the outline surface moves to a sibling MeshInstance3D (same skeleton/skin) with
## cast_shadow OFF; the body keeps every other surface. Surface overrides are carried over by surface name.
static func split_outline(mi: MeshInstance3D) -> MeshInstance3D:
	var m: Mesh = mi.mesh
	var body := ArrayMesh.new()
	var ol := ArrayMesh.new()
	var ovr := []
	for si in m.get_surface_count():
		var sm := m.surface_get_material(si)
		var is_ol: bool = sm != null and sm.resource_name == "outline"
		var dst: ArrayMesh = ol if is_ol else body
		var fmt: int = m.surface_get_format(si) & (Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS | Mesh.ARRAY_FLAG_USE_DYNAMIC_UPDATE)
		dst.add_surface_from_arrays(m.surface_get_primitive_type(si), m.surface_get_arrays(si), m.surface_get_blend_shape_arrays(si), {}, fmt)
		dst.surface_set_material(dst.get_surface_count() - 1, sm)
		if not is_ol: ovr.append(mi.get_surface_override_material(si))
	if ol.get_surface_count() == 0: return null
	mi.mesh = body
	for i in ovr.size(): mi.set_surface_override_material(i, ovr[i])
	var o := MeshInstance3D.new()
	o.name = String(mi.name) + "_outline"
	o.mesh = ol
	o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	o.layers = mi.layers
	o.transform = mi.transform
	mi.get_parent().add_child(o)
	o.skin = mi.skin
	o.skeleton = o.get_path_to(mi.get_node(mi.skeleton)) if mi.skeleton != NodePath() and mi.has_node(mi.skeleton) else NodePath()
	return o

## Monkey yaw for a -Z-forward model: -Z maps onto the WU facing (fx, 0, fy).
static func monkey_yaw(facing: Vector2) -> float:
	return atan2(-facing.x, -facing.y)

func _make_monkey(p: PlayerState) -> void:
	var root := Node3D.new()
	root.name = "Monkey%d" % p.id
	var idc: Color = pcol.get("p%d" % p.id, Color.WHITE)
	var rigged: bool = p.char_id in RIGGED
	var body: Node3D = (load((RIG_DIR if rigged else MON_DIR) % p.char_id) as PackedScene).instantiate()
	var ap: AnimationPlayer = body.find_child("AnimationPlayer", true, false) if rigged else null
	if ap != null: prepare_rig(ap)
	for mi in body.find_children("*", "MeshInstance3D", true, false):
		var m: Mesh = (mi as MeshInstance3D).mesh
		for si in m.get_surface_count():
			var sm := m.surface_get_material(si)
			if sm != null and sm.resource_name == "identity":
				var t := (sm as BaseMaterial3D).duplicate() as BaseMaterial3D
				t.albedo_texture = null
				t.albedo_color = idc
				(mi as MeshInstance3D).set_surface_override_material(si, t)
	for mi in body.find_children("*", "MeshInstance3D", true, false): split_outline(mi as MeshInstance3D)
	root.add_child(body)
	var ring := MeshInstance3D.new()   # identity ring on the ground (player colour), like the 2D ring sprite
	var tm := TorusMesh.new()
	tm.inner_radius = p.r + 1.0; tm.outer_radius = p.r + 2.5; tm.rings = 32
	ring.mesh = tm
	ring.scale.y = 0.15
	ring.position.y = 0.3
	ring.material_override = _mat(idc)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(ring)
	add_child(root)
	monkeys[p.id] = {"root": root, "body": body, "ring": ring, "ap": ap, "clip": "", "since": 0}

func _make_obstacle(o: Obstacle) -> void:
	var root := Node3D.new()
	root.name = "%s%d" % [o.kind.capitalize(), o.id]
	var e := {"root": root}
	if o.kind == "tree":
		var tr := _model("trunk")
		root.add_child(tr)
		e.top = tr
		var st := _model("stump")
		st.visible = false
		root.add_child(st)
		e.stump = st
		var cn := _model("canopy")
		root.add_child(cn)
		e.canopy = cn
		e.canopy_mats = _canopy_fade_mats(cn)
	else:
		var mi := _model(o.kind if MODELS.has(o.kind) else "rock")
		root.add_child(mi)
		e.top = mi
	e.flash = _flash_overlay()
	root.position = WorldMap.to3(o.pos)
	add_child(root)
	obstacles[o.id] = e

## Grass tufts (Art terrain batch): deterministic scatter (hash of a 24 WU grid, same idea as the floor variant hash),
## hidden once outside the current server radius minus 3 WU. Cosmetic only.
var tufts := []
func _make_tufts() -> void:
	var c := sim.rules.center
	var R := sim.rules.start_radius(sim.players.size())
	var meshes := [mesh_of(MODELS.tuft1), mesh_of(MODELS.tuft2)]
	var g := 24
	for gy in range(-int(R / g) - 1, int(R / g) + 2):
		for gx in range(-int(R / g) - 1, int(R / g) + 2):
			var h := absi((gx * 73856093) ^ (gy * 19349663))
			if h % 5 != 0: continue
			var w := c + Vector2(gx * g + (h / 5) % 17 - 8, gy * g + (h / 85) % 17 - 8)
			if w.distance_to(c) > R - 6.0: continue
			var mi := MeshInstance3D.new()
			mi.mesh = meshes[(h / 7) % 2]
			mi.position = WorldMap.to3(w)
			mi.rotation.y = float(h % 360) * PI / 180.0
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mi)
			tufts.append([mi, w])

## AMEND-Q FX (art plan section 3: splash <= 128 tris, debris chunk <= 40 tris). CPU particles, fixed seed and
## fixed 60 fps simulation so a capture at a given tick is the same on every run. Display only.
func _particles(name_: String, n: int, mesh: Mesh, c: Color, life: float, seed_: int) -> CPUParticles3D:
	var pt := CPUParticles3D.new()
	pt.name = name_
	pt.amount = n
	pt.one_shot = true
	pt.explosiveness = 1.0
	pt.lifetime = life
	pt.fixed_fps = 60
	pt.local_coords = false
	if "use_fixed_seed" in pt:
		pt.set("use_fixed_seed", true); pt.set("seed", seed_)
	pt.mesh = mesh
	var m := _mat(c)
	pt.material_override = m
	pt.gravity = Vector3(0, -160, 0)
	pt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pt.layers = LAYER_WORLD
	add_child(pt)
	return pt

## Water entry splash: a crown of foam droplets (8-tri boxes) thrown up and out from the entry point.
func splash(at: Vector2, seed_: int) -> void:
	var bm := BoxMesh.new(); bm.size = Vector3(1.5, 1.5, 1.5)    # 12 tris x 10 = 120 <= 128
	var pt := _particles("Splash", 10, bm, Color(FOAM_HEX), 0.7, seed_)
	pt.position = WorldMap.to3(at, 0.5)
	pt.direction = Vector3.UP; pt.spread = 35.0
	pt.initial_velocity_min = 40.0; pt.initial_velocity_max = 70.0
	pt.emitting = true
	fx_log.append([sim.tick_n, "splash", at])
	print("[fx] tick=%d splash at %s" % [sim.tick_n, at])
	get_tree().create_timer(1.5).timeout.connect(pt.queue_free)

## Shrink step: dirt and grass clods break off along the dropped band (old radius -> new radius) and fall.
func debris(r_old: float, r_new: float, seed_: int) -> void:
	for k in 2:
		var bm := BoxMesh.new(); bm.size = Vector3(4, 3, 4)      # 12 tris each <= 40; set 2 x 10 = 240 tris
		var pt := _particles("Debris%d" % k, 10, bm, Color(EARTH_HEX if k == 0 else GRASS_HEX), 1.0, seed_ + k)
		pt.position = WorldMap.to3(sim.rules.center, 0.5)
		pt.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
		pt.emission_ring_axis = Vector3.UP
		pt.emission_ring_radius = r_old
		pt.emission_ring_inner_radius = r_new
		pt.emission_ring_height = 0.0
		pt.direction = Vector3.UP; pt.spread = 60.0
		pt.initial_velocity_min = 15.0; pt.initial_velocity_max = 35.0
		pt.angular_velocity_min = -180.0; pt.angular_velocity_max = 180.0
		pt.emitting = true
		get_tree().create_timer(2.0).timeout.connect(pt.queue_free)
	fx_log.append([sim.tick_n, "debris", "%.1f->%.1f" % [r_old, r_new]])
	print("[fx] tick=%d debris ring %.1f->%.1f" % [sim.tick_n, r_old, r_new])

func _fx_events() -> void:
	var r := sim.arena.radius
	if _prev_r >= 0.0 and r < _prev_r - 0.01 and is_inside_tree(): debris(_prev_r, r, 7000 + sim.tick_n)
	_prev_r = r
	for p in sim.players:
		var was: bool = _prev_alive.get(p.id, true)
		if was and not p.alive and is_inside_tree(): splash(p.pos, 100 + p.id)
		_prev_alive[p.id] = p.alive
	for o in sim.obstacles:
		var ws: bool = _prev_sunk.get(o.id, false)
		if not ws and o.sunk and not o.is_stump() and is_inside_tree(): splash(o.pos, 500 + o.id)
		_prev_sunk[o.id] = o.sunk

## One display update from the current sim state (also called directly by proof fixtures).
## Display-only death timing (data/ui_layout.json elimination_view); never read by the sim.
static var _ev := {}
static func elim_view() -> Dictionary:
	if _ev.is_empty(): _ev = DataLoader.load_json("res://data/ui_layout.json").elimination_view
	return _ev

var spell_fx: SpellFx3D
var frozen := false   # proof capture hold (game.gd --shot-tick)
func _process(_d: float) -> void:
	if sim == null or frozen: return
	sync()

func sync() -> void:
	var t := sim.tick_n
	_fx_events()
	if spell_fx: spell_fx.sync()
	update_platform(platform.material_override)
	update_platform(platform_proof.material_override)
	for wm_ in [water.material_override, water_proof.material_override]:
		wm_.set_shader_parameter("center", sim.rules.center)
		wm_.set_shader_parameter("radius", sim.arena.radius)
		wm_.set_shader_parameter("tick", sim.global_tick)
	var secs := sim.global_tick / float(sim.rules.hz)
	for p in sim.players:
		var m: Dictionary = monkeys[p.id]
		var root: Node3D = m.root
		root.position = WorldMap.to3(p.pos)
		root.rotation.y = monkey_yaw(p.facing)   # model forward -Z -> WU facing
		var body: Node3D = m.body
		var ap: AnimationPlayer = m.ap
		if not p.alive:
			# Gate 1 deaths are water deaths: rigged -> splash clip (36 ticks), then sink over the same clip length;
			# eliminate (36) for a non-water death. Unrigged: 40-tick sink (bob era value, visual only).
			var dt := sim.tick_n - p.eliminated_tick
			var ev := elim_view()
			var sink_n := float(ev.unrigged_sink_ticks)
			if ap != null:
				var c := String(ev.rigged_water_clip) if p.in_water else String(ev.rigged_other_clip)
				clip_pose(ap, c, dt)
				var cn := clip_ticks(ap, c)
				if String(ev.rigged_sink_ticks) == "clip_length": sink_n = cn
				if ev.rigged_sink_after_clip: dt -= cn    # sink after the clip
			var k := clampf(dt / sink_n, 0.0, 1.0)
			root.position.y = -MONKEY_H * k
			root.visible = k < 1.0
			continue
		root.visible = true
		if ap != null:
			var clip := "run" if p.walk.length() > 1e-6 else "idle"
			m.clip = clip
			clip_pose(ap, clip, sim.global_tick)   # loop phase from the sim tick only: same pose on every run (AC53)
			root.position.y = (-4.0 if p.in_water else 0.0)
			continue
		var bob := 0.0
		if p.walk.length() > 1e-6: bob = absf(sin(secs * TAU * 2.0)) * 2.0    # run
		else: bob = sin(secs * TAU * 0.5) * 0.5                                 # idle
		root.position.y = (-4.0 if p.in_water else 0.0)                       # wading
		body.position.y = bob
	for o in sim.obstacles:
		var e: Dictionary = obstacles[o.id]
		var root: Node3D = e.root
		var tele := sim.arena.telegraphing(t) and sim.obstacle_will_sink(o)
		if o.sunk:
			var k := clampf((t - o.sunk_tick) / float(SINK_TICKS), 0.0, 1.0)
			root.position.y = -30.0 * k
			root.visible = k < 1.0 and not o.is_stump()
			continue
		root.position.y = 0.0
		var top: MeshInstance3D = e.top
		var fl: bool = tele and (t / 10) % 2 == 0
		top.material_overlay = e.flash if fl else null
		if o.kind == "tree":
			var stump: bool = o.is_stump()
			top.visible = not stump
			e.stump.visible = stump
			e.stump.material_overlay = e.flash if fl else null
			e.canopy.visible = not stump
			if not stump:
				var faded := _canopy_should_fade(o)
				canopy_faded[o.id] = faded
				_set_canopy_fade(e, faded)
	for tf in tufts: tf[0].visible = (tf[1] as Vector2).distance_to(sim.rules.center) < sim.arena.radius - 3.0

## G1-AC22 (QA 0b18956): GeometryInstance3D.transparency does nothing under Compatibility, so the fade is done in the
## material: per-instance copies of the canopy's surface materials; faded = alpha blend at CANOPY_FADE_ALPHA, no depth
## write (the monkey below/behind stays visible), unfaded = Art's opaque material. Shadow casting unchanged.
func _canopy_fade_mats(cn: MeshInstance3D) -> Array:
	var out := []
	for si in cn.mesh.get_surface_count():
		var src := cn.mesh.surface_get_material(si) as BaseMaterial3D
		var f: BaseMaterial3D = (src.duplicate() if src != null else StandardMaterial3D.new()) as BaseMaterial3D
		f.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		f.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		f.albedo_color.a = CANOPY_FADE_ALPHA
		out.append(f)
	return out

func _set_canopy_fade(e: Dictionary, faded: bool) -> void:
	var cn: MeshInstance3D = e.canopy
	for si in e.canopy_mats.size(): cn.set_surface_override_material(si, e.canopy_mats[si] if faded else null)

## Canopy disc on screen in logical px (centre, radius), for the AC22 pixel-diff proof log.
func canopy_screen(o: Obstacle) -> Array:
	var cs := wm.project(o.pos, CANOPY_Y)
	return [cs, cs.distance_to(wm.project(o.pos + Vector2(CANOPY_R, 0), CANOPY_Y))]

## G1-AC22 (Q): fade when a monkey is under the canopy (ground distance) or behind it from the camera
## (its projected body overlaps the canopy's projected disc).
func _canopy_should_fade(o: Obstacle) -> bool:
	var cs := wm.project(o.pos, CANOPY_Y)
	var edge := wm.project(o.pos + Vector2(CANOPY_R, 0), CANOPY_Y)
	var rad := cs.distance_to(edge)
	for p in sim.players:
		if not p.alive: continue
		if p.pos.distance_to(o.pos) <= CANOPY_R + p.r: return true
		if wm.depth(WorldMap.to3(p.pos)) > wm.depth(WorldMap.to3(o.pos, CANOPY_Y)) and wm.project(p.pos, MONKEY_H / 2.0).distance_to(cs) <= rad: return true
	return false

## Water colour as rendered in this frame (median of samples 30 WU outside the radius that are on screen).
func water_color_on_screen(img: Image, sc: Vector2) -> Color:
	var cs := []
	for k in 72:
		var w := sim.rules.center + Vector2.from_angle(deg_to_rad(k * 5)) * (sim.arena.radius + 30.0)
		if not wm.on_screen(w): continue
		var sp := wm.project(w) * sc
		if sp.x < img.get_width() and sp.y < img.get_height(): cs.append(img.get_pixelv(Vector2i(sp)))
	if cs.is_empty(): return Color("2a6a9a")
	cs.sort_custom(func(a, b): return a.get_luminance() < b.get_luminance())
	return cs[cs.size() / 2]
