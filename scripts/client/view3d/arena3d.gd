extends Node3D
## AMEND-Q 3D world view (milestone 1-2: placeholder primitives sized to the collision radii).
## Display only: reads Simulation state, never writes it. Height is cosmetic (Invariant Q1).
## Layers: 1 = gameplay world, 3 = proof-only platform copy (unshaded, top-down proof camera only).

const LAYER_WORLD := 1
const LAYER_PROOF := 4          # bit value of layer 3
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
var monkeys := {}      # id -> {root, body, nose, ring}
var obstacles := {}    # obstacle id -> {root, top, canopy}
var sun: DirectionalLight3D
var canopy_faded := {} # obstacle id -> bool (logs)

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
	var wmat := StandardMaterial3D.new()
	wmat.albedo_color = Color("2a6f97")
	wmat.roughness = 0.35
	water.material_override = wmat
	water.layers = LAYER_WORLD
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)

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

func _make_monkey(p: PlayerState) -> void:
	var root := Node3D.new()
	root.name = "Monkey%d" % p.id
	var col: Color = fur.get(p.char_id, Color.WHITE)
	var body := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = p.r; cm.bottom_radius = p.r; cm.height = MONKEY_H; cm.radial_segments = 24
	body.mesh = cm
	body.position.y = MONKEY_H / 2.0
	body.material_override = _mat(col)
	root.add_child(body)
	var nose := MeshInstance3D.new()   # facing cue: cone pointing along +x of root, rotated to facing
	var nm := CylinderMesh.new()
	nm.top_radius = 0.0; nm.bottom_radius = 3.0; nm.height = 6.0; nm.radial_segments = 12
	nose.mesh = nm
	nose.rotation.z = -PI / 2.0
	nose.position = Vector3(p.r + 2.0, MONKEY_H * 0.7, 0)
	nose.material_override = _mat(col.darkened(0.45))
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
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = o.radius; sm.height = o.radius * 1.3; sm.radial_segments = 16; sm.rings = 8
		mi.mesh = sm
		mi.position.y = o.radius * 0.45
		mi.material_override = _mat(Color("7d7a72"))
		root.add_child(mi)
		e.top = mi
	else:
		var tr := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = o.radius * 0.8; cm.bottom_radius = o.radius; cm.height = TRUNK_H; cm.radial_segments = 16
		tr.mesh = cm
		tr.position.y = TRUNK_H / 2.0
		tr.material_override = _mat(Color("6b4a2f"))
		root.add_child(tr)
		e.top = tr
		var cn := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = CANOPY_R; sm.height = CANOPY_R * 1.2; sm.radial_segments = 16; sm.rings = 8
		cn.mesh = sm
		cn.position.y = CANOPY_Y
		var cmat := _mat(Color("3f8a3a"))
		cmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
		cn.material_override = cmat
		root.add_child(cn)
		e.canopy = cn
	root.position = WorldMap.to3(o.pos)
	add_child(root)
	obstacles[o.id] = e

func _process(_d: float) -> void:
	if sim == null: return
	sync()

## One display update from the current sim state (also called directly by proof fixtures).
func sync() -> void:
	var t := sim.tick_n
	update_platform(platform.material_override)
	update_platform(platform_proof.material_override)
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
		body.position.y = MONKEY_H / 2.0 + bob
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
		var base := Color("7d7a72") if o.kind == "rock" else Color("6b4a2f")
		mat.albedo_color = base.darkened(0.35) if tele and (t / 10) % 2 == 0 else base
		if o.kind == "tree":
			if o.is_stump():
				top.scale.y = 0.25; top.position.y = TRUNK_H * 0.125
				e.canopy.visible = false
			else:
				top.scale.y = 1.0; top.position.y = TRUNK_H / 2.0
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
	if cs.is_empty(): return Color("2a6f97")
	cs.sort_custom(func(a, b): return a.get_luminance() < b.get_luminance())
	return cs[cs.size() / 2]
