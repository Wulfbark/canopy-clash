extends Node3D
## AMEND-Q 3D world view (milestone 1-2: placeholder primitives sized to the collision radii).
## Display only: reads Simulation state, never writes it. Height is cosmetic (Invariant Q1).
## Layers: 1 = gameplay world, 3 = proof-only platform copy (unshaded, top-down proof camera only).

const LAYER_WORLD := 1
const LAYER_PROOF := 4          # bit value of layer 3
const LAYER_SHORE := 8          # bit value of layer 4: water/foam proof copy (G1-AC39 shoreline frame only)
const MONKEY_H := 14.0          # cosmetic body height
const BAR_H := 24.0             # cosmetic height of the HP-bar anchor above the ground (G1-AC16)
const TRUNK_H := 26.0
const CANOPY_R := 30.0          # canopy art was 64 px wide
const CANOPY_Y := 34.0
const CANOPY_FADE_ALPHA := 0.45 # Q G1-AC22: <= 50% when a monkey is under or behind it
const SINK_TICKS := 20          # 2D sink animation was 2 frames x 10 ticks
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
var monkeys := {}      # id -> {root, body, nose, ring}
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
	_make_env()
	_make_platform()
	for p in sim.players: _make_monkey(p)
	for o in sim.obstacles: _make_obstacle(o)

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
	var half := sim.rules.map_bound(sim.players.size()) + 400.0
	var pm := PlaneMesh.new()
	pm.size = Vector2(half * 2.0, half * 2.0)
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
	var wmesh := PlaneMesh.new()
	wmesh.size = pm.size * 2.0
	water = MeshInstance3D.new()
	water.name = "Water"
	water.mesh = wmesh
	water.position = WorldMap.to3(sim.rules.center, -1.5)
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

## Model scene paths (Q art plan section 3: milestone 6 swaps Art's models in by path). Builder placeholders
## (_ph, art/tools/gen3d_ph.py) until then; every footprint equals the collision radius (G1-AC22).
const MODELS := {
	"monkey": "res://art/src3d/ph/mon_ph.glb",       # body footprint r 1, scaled x/z by the character's r
	"rock": "res://art/src3d/ph/obs_rock_ph.glb",     # footprint r 10
	"trunk": "res://art/src3d/ph/obs_trunk_ph.glb",   # footprint r 6
	"canopy": "res://art/src3d/ph/obs_canopy_ph.glb", # visual only, r 30
}
const ROCK_HEX := "7a7a88"   # palette rock
const WOOD_HEX := "7d6233"   # palette wood
const LEAF_HEX := "4f8a3a"   # palette leaf

## Instance a model scene and return its named mesh (palette-coloured override so flashes/fades stay per-instance).
func _model(kind: String, part: String, c: Color) -> MeshInstance3D:
	var root: Node3D = (load(MODELS[kind]) as PackedScene).instantiate()
	var mi: MeshInstance3D = root.find_child(part, true, false)
	mi.get_parent().remove_child(mi)
	root.free()
	mi.transform = Transform3D.IDENTITY
	mi.material_override = _mat(c)
	return mi

func _make_monkey(p: PlayerState) -> void:
	var root := Node3D.new()
	root.name = "Monkey%d" % p.id
	var col: Color = fur.get(p.char_id, Color.WHITE)
	var body := _model("monkey", "body", col)
	body.scale = Vector3(p.r, 1.0, p.r)      # footprint = collision radius
	root.add_child(body)
	var nose := _model("monkey", "nose", col.darkened(0.45))  # facing cue along +x of root
	nose.position = Vector3(p.r + 2.0, MONKEY_H * 0.7, 0)
	nose.rotation.z = -PI / 2.0
	root.add_child(nose)
	var ring := MeshInstance3D.new()   # identity ring on the ground (player colour), like the 2D ring sprite
	var tm := TorusMesh.new()
	tm.inner_radius = p.r + 1.0; tm.outer_radius = p.r + 2.5; tm.rings = 32
	ring.mesh = tm
	ring.scale.y = 0.15
	ring.position.y = 0.3
	ring.material_override = _mat(col.lightened(0.35))
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(ring)
	add_child(root)
	monkeys[p.id] = {"root": root, "body": body, "nose": nose, "ring": ring}

func _make_obstacle(o: Obstacle) -> void:
	var root := Node3D.new()
	root.name = "%s%d" % [o.kind.capitalize(), o.id]
	var e := {"root": root}
	if o.kind == "rock":
		var mi := _model("rock", "body", Color(ROCK_HEX))
		root.add_child(mi)
		e.top = mi
	else:
		var tr := _model("trunk", "body", Color(WOOD_HEX))
		root.add_child(tr)
		e.top = tr
		var cn := _model("canopy", "canopy", Color(LEAF_HEX))
		cn.position.y = CANOPY_Y
		(cn.material_override as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
		root.add_child(cn)
		e.canopy = cn
	root.position = WorldMap.to3(o.pos)
	add_child(root)
	obstacles[o.id] = e

func _process(_d: float) -> void:
	if sim == null: return
	sync()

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
func sync() -> void:
	var t := sim.tick_n
	_fx_events()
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
		root.rotation.y = -p.facing.angle()   # WU angle (x right, y south) -> yaw about +Y
		var body: MeshInstance3D = m.body
		if not p.alive:
			var k := clampf((sim.tick_n - p.eliminated_tick) / 40.0, 0.0, 1.0)   # splash/eliminate: sink
			root.position.y = -MONKEY_H * k
			root.visible = k < 1.0
			continue
		root.visible = true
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
		var mat: StandardMaterial3D = top.material_override
		var base := Color(ROCK_HEX) if o.kind == "rock" else Color(WOOD_HEX)
		mat.albedo_color = base.darkened(0.35) if tele and (t / 10) % 2 == 0 else base
		if o.kind == "tree":
			if o.is_stump():
				top.scale.y = 0.25
				e.canopy.visible = false
			else:
				top.scale.y = 1.0
				e.canopy.visible = true
				var faded := _canopy_should_fade(o)
				canopy_faded[o.id] = faded
				(e.canopy.material_override as StandardMaterial3D).albedo_color.a = CANOPY_FADE_ALPHA if faded else 1.0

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
