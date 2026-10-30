class_name SpellFx3D
extends Node3D
## 3D spell VFX per Game Art Director spec art/SPELL_VFX_SPEC_2026-10-28.md (Coconut -> Fireball, AMEND-S S5).
## Display only: reads sim.spells (projectiles, casts, crouches, fx events, mud) and never writes the sim.
## Every cosmetic number is in data/spell_vfx.json; gameplay sizes come from ability_data.json / the server fx list.
## Two unshaded shaders (fx_unshaded[_opaque].gdshader = spec Shader A, fx_ring.gdshader = spec Shader B),
## CPUParticles3D only (fixed_fps 60, use_fixed_seed, seed = fx tick), no glow, no trails, no FX shadows.
## Effects are aged by the sim tick, so a frozen proof capture shows a fixed frame.
## Spec telegraphs that belong to reticle aiming (aim line, Lightning reach line, banana curve dots, teleport
## destination ring) are not built: reticle mode was removed by the owner (quick-cast, AMEND-S S5).

const SH_A := "res://scripts/client/view3d/fx_unshaded.gdshader"
const SH_OP := "res://scripts/client/view3d/fx_unshaded_opaque.gdshader"
const SH_RING := "res://scripts/client/view3d/fx_ring.gdshader"
var sim
var V: Dictionary
var pal := {}
var bead_mm: Array = []; var bead_q: Array = []
var sh_ring_nd: Shader; var sh_a_nd: Shader; var sh_a: Shader; var sh_op: Shader; var sh_hull: Shader; var sh_ring: Shader
var events: Array = []      # {key, start, life, root: Node3D, upd: Callable(age)}
var seen := {}
var proj := {}              # projectile id -> {root, kind, ...}
var tele := {}              # player id -> {kind, root, upd}
var mud_key := ""
var mud_root: Node3D
var log_lines: Array[String] = []

func setup(s) -> void:
	sim = s
	V = DataLoader.load_json("res://data/spell_vfx.json")
	for c in DataLoader.load_json("res://art/palette.json").colors: pal[String(c.id)] = Color(String(c.hex))
	sh_a = load(SH_A); sh_op = load(SH_OP); sh_ring = load(SH_RING)
	sh_ring_nd = Shader.new(); sh_ring_nd.code = sh_ring.code.replace("depth_draw_never", "depth_draw_never, depth_test_disabled")
	sh_a_nd = Shader.new(); sh_a_nd.code = sh_a.code.replace("depth_draw_never", "depth_draw_never, depth_test_disabled")
	sh_hull = Shader.new(); sh_hull.code = sh_op.code.replace("cull_back", "cull_front")

func col(id: String) -> Color: return pal[id]

func _kill(n: Node) -> void:   # out of the tree now (budget counts and the next frame never see it), freed later
	if n.get_parent(): n.get_parent().remove_child(n)
	n.queue_free()

# ---------- materials / primitives ----------
func mat_a(c: Color, alpha := 1.0, prio := 1, vcol := false, billboard := false) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = sh_a
	m.set_shader_parameter("col", c); m.set_shader_parameter("alpha", alpha)
	m.set_shader_parameter("use_vertex_color", vcol); m.set_shader_parameter("billboard", billboard)
	m.render_priority = prio
	return m
func mat_nd(c: Color, prio := 1, billboard := false) -> ShaderMaterial:   # no depth test (bead, star cards)
	var m := mat_a(c, 1.0, prio, false, billboard); m.shader = sh_a_nd; return m
func mat_op(c: Color, vcol := false) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = sh_op
	m.set_shader_parameter("col", c); m.set_shader_parameter("use_vertex_color", vcol)
	return m
func mat_hull(c: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = sh_hull; m.set_shader_parameter("col", c); return m
func mat_ring(c: Color, thickness := 1.0, dashes := 0.0, alpha := 1.0, prio := -2) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = sh_ring
	m.set_shader_parameter("col", c); m.set_shader_parameter("rim", col("outline"))
	m.set_shader_parameter("thickness", thickness); m.set_shader_parameter("dashes", dashes); m.set_shader_parameter("alpha", alpha)
	m.render_priority = prio
	return m

func _geo(g: GeometryInstance3D, parent: Node) -> void:
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.layers = 1
	parent.add_child(g)

func mi(mesh: Mesh, m: Material, parent: Node, at := Vector3.ZERO) -> MeshInstance3D:
	var n := MeshInstance3D.new(); n.mesh = mesh; n.material_override = m; n.position = at
	_geo(n, parent)
	return n

func sphere(r: float, m: Material, parent: Node, at := Vector3.ZERO) -> MeshInstance3D:
	var sm := SphereMesh.new(); sm.radius = r; sm.height = 2.0 * r; sm.radial_segments = 12; sm.rings = 6
	return mi(sm, m, parent, at)

## Shader-B ground disk/ring: PlaneMesh 2 x rmax, r_outer = r / rmax (so r_outer 1.0 = rmax exactly).
func ring(parent: Node, at: Vector2, rmax: float, m: ShaderMaterial, y: float) -> MeshInstance3D:
	var pm := PlaneMesh.new(); pm.size = Vector2(2.0 * rmax, 2.0 * rmax)
	var n := mi(pm, m, parent, WorldMap.to3(at, y))
	n.set_meta("rmax", rmax)
	return n
func ring_r(n: MeshInstance3D, r: float) -> void:
	(n.material_override as ShaderMaterial).set_shader_parameter("r_outer", clampf(r / float(n.get_meta("rmax")), 0.0, 1.0))
func setp(n: GeometryInstance3D, k: String, v) -> void:
	(n.material_override as ShaderMaterial).set_shader_parameter(k, v)

func _ramp(ids: Array, alpha_end := -1.0) -> Gradient:
	var g := Gradient.new()
	var cs := PackedColorArray(); var off := PackedFloat32Array()
	for i in ids.size():
		var c := col(String(ids[i]))
		if alpha_end >= 0.0 and i == ids.size() - 1: c.a = alpha_end
		cs.append(c); off.append(float(i) / maxf(1.0, ids.size() - 1))
	g.colors = cs; g.offsets = off
	return g

## CPUParticles3D, 1 draw call: billboard QuadMesh through Shader A (vertex colour = colour ramp).
func parts(parent: Node, at: Vector3, n: int, life_s: float, ramp: Gradient, seed_: int, vel: Array, gravity: float,
		spread := 180.0, dir := Vector3.UP, scale := [1.0, 1.0], one_shot := true, emit_r := 0.0, lod := 2) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = n; p.lifetime = life_s; p.one_shot = one_shot; p.explosiveness = 1.0 if one_shot else 0.0
	p.fixed_fps = 60; p.local_coords = false
	if "use_fixed_seed" in p: p.set("use_fixed_seed", true); p.set("seed", seed_)
	var q := QuadMesh.new(); q.size = Vector2.ONE
	p.mesh = q
	p.material_override = mat_a(Color.WHITE, 1.0, 1, true, true)
	(p.material_override as ShaderMaterial).set_shader_parameter("circle", true)
	p.direction = dir; p.spread = spread
	p.initial_velocity_min = float(vel[0]); p.initial_velocity_max = float(vel[vel.size() - 1])
	p.gravity = Vector3(0, gravity, 0)
	p.color_ramp = ramp
	p.scale_amount_min = 1.0; p.scale_amount_max = 1.0
	var cv := Curve.new(); cv.max_value = maxf(float(scale[0]), float(scale[1]))
	cv.add_point(Vector2(0, float(scale[0]))); cv.add_point(Vector2(1, float(scale[1])))
	p.scale_amount_curve = cv
	if emit_r > 0.0: p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; p.emission_sphere_radius = emit_r
	p.position = at
	p.set_meta("lod", lod)
	_geo(p, parent)
	p.emitting = true
	return p

## Stepped (constant) particle look: no colour/alpha lerp, flat size steps.
func step_parts(pn: CPUParticles3D, steps: Array) -> CPUParticles3D:
	(pn.color_ramp as Gradient).interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	var cv := Curve.new(); var mx := 0.0
	for s_ in steps: mx = maxf(mx, float(s_[1]))
	cv.max_value = mx
	for i in steps.size():
		var x0 := float(steps[i][0]); var x1 := float(steps[i + 1][0]) - 0.001 if i + 1 < steps.size() else 1.0
		cv.add_point(Vector2(x0, float(steps[i][1]))); cv.add_point(Vector2(x1, float(steps[i][1])))
	pn.scale_amount_curve = cv
	return pn

func _star_mesh(r: float) -> ArrayMesh:   # 4-point star card (billboarded by Shader A)
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 4:
		var a := k * PI / 2.0
		var tip := Vector3(cos(a), sin(a), 0) * r
		var l := Vector3(cos(a + PI / 4), sin(a + PI / 4), 0) * r * 0.22
		var rr := Vector3(cos(a - PI / 4), sin(a - PI / 4), 0) * r * 0.22
		st.add_vertex(Vector3.ZERO); st.add_vertex(rr); st.add_vertex(tip)
		st.add_vertex(Vector3.ZERO); st.add_vertex(tip); st.add_vertex(l)
	return st.commit()

func star(parent: Node, at: Vector3, r: float, c: Color) -> MeshInstance3D:
	var n := mi(_star_mesh(r), mat_nd(c, 3, true), parent, at)
	n.set_meta("lod", 1)
	return n

func star_rim(parent: Node, at: Vector3, r: float, c: Color, rim: Color, k: float) -> MeshInstance3D:   # A4.4 star with outline rim
	var n := star(parent, at, r, c)
	var o := mi(_star_mesh(r * k), mat_nd(rim, 2, true), n)
	o.set_meta("lod", 1)
	return n

## Bananarang (A/B look, Addendum E7.1 revert): rounded crescent, fx_banana body, earth_dark tips. pad > 0 = outline hull.
func _banana_mesh(R: float, pad := 0.0) -> ArrayMesh:
	var B: Dictionary = V.bananarang
	var n := int(B.segments); var arc := deg_to_rad(float(B.arc_deg))
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in n + 1:
		var u := float(i) / n
		var a := -arc / 2.0 + arc * u
		var w := lerpf(float(B.tube_w[1]), float(B.tube_w[0]), 1.0 - absf(u * 2.0 - 1.0)) + 2.0 * pad
		var tip := absf(u * 2.0 - 1.0) * arc * R / 2.0 > arc * R / 2.0 - float(B.tip_wu)
		st.set_color(col(String(B.tip_col)) if tip else col(String(B.col)))
		st.add_vertex(Vector3(cos(a), 0, sin(a)) * (R + pad))
		st.set_color(col(String(B.tip_col)) if tip else col(String(B.col)))
		st.add_vertex(Vector3(cos(a), 0, sin(a)) * (R + pad - w))
	return st.commit()


# ---------- per-frame sync ----------
func sync() -> void:
	if sim == null or sim.spells == null: return
	var t: int = sim.tick_n
	_sync_mud()
	_sync_telegraphs(t)
	_sync_projectiles(t)
	for f in sim.spells.fx:
		var key := "%s|%d|%s" % [f.kind, f.tick, f.a]
		if seen.has(key): continue
		seen[key] = true
		_spawn(f)
	for k in seen.keys():   # sim prunes fx after 60 ticks; keep keys longer so an expired effect never respawns
		if int(String(k).split("|")[1]) < t - 240: seen.erase(k)
	for e in events.duplicate():
		var age: int = t - int(e.start)
		if age > int(e.life) or age < 0:
			if e.has("cleanup"): e.cleanup.call()
			_kill(e.root); events.erase(e)
			continue
		e.upd.call(age)
	_sync_pools(t)
	_govern()

func _event(f: Dictionary, life: int) -> Dictionary:
	var root := Node3D.new(); add_child(root)
	var e := {"key": "%s|%d|%s" % [f.kind, f.tick, f.a], "start": int(f.tick), "life": life, "root": root, "upd": func(_a): pass}
	events.append(e)
	log_lines.append("[vfx] tick=%d %s at=(%.2f,%.2f)" % [int(f.tick), f.kind, f.a.x, f.a.y])
	return e

func _ticks(s: float) -> int: return int(ceil(s * 60.0))

func _spawn(f: Dictionary) -> void:
	match String(f.kind):
		"scorch": _fireball_impact(f, true)
		"fireball_end": _fireball_impact(f, false)
		"lightning": _lightning(f)
		"bomb": _bomb(f)
		"slam": _slam(f)
		"teleport": _teleport(f)
		"bananarang_hit", "bananarang_bounce": _banana_event(f)
		"bananarang_catch": _banana_catch(f)

# ---------- Addendum E shared pools ----------
## Every soft effect is an instance in one of four MultiMeshes (fx_soft.gdshader), so cost is fixed in draws:
##   sphere_mm: fireball swirl spheres + impact bursts (1 draw)
##   soft_mm:   camera-facing soft quads: smoke (first, under), halos, flame tongues, embers, sparks (1 draw)
##   ground_mm: flat ground quads: scorch trail, craters, trench, ember flecks, ground glow, slam cracks (1 draw)
##   bolt_mi:   one ribbon mesh with every live lightning channel/braid/branch (1 draw)
## Pool "particles" (smoke, embers, sparks, tongues) are counted in budget().particles like CPUParticles3D.
## Deterministic: spawned from the sim tick with seeded RNGs, aged by the sim tick.
const SH_SOFT := "res://scripts/client/view3d/fx_soft.gdshader"
const SH_SLAM := "res://scripts/client/view3d/fx_slam_ring.gdshader"
var sphere_mm: MultiMeshInstance3D
var soft_mm: MultiMeshInstance3D
var soft_nd_mm: MultiMeshInstance3D   # F2.6 lightning halos/sparks: no depth test, above grass tufts (1 draw)
var ground_mm: MultiMeshInstance3D
var bolt_mi: MeshInstance3D
var puffs: Array = []     # {t0, life, p0, v, g, s, cols, a, mode, z, kind}
var decals: Array = []    # {t0, life, p, r, ang, col, a, mode, seed, z, kind}
var bursts: Array = []    # {t0, life, at, r0, r1}
var bolts: Array = []     # {f, start}
var pool_t := -1
var pool_particles := 0

func _soft_mat(billboard: bool, prio: int) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load(SH_SOFT)
	m.set_shader_parameter("billboard", billboard); m.render_priority = prio
	return m

func _mm(mesh: Mesh, m: Material, cap: int) -> MultiMeshInstance3D:
	var n := MultiMeshInstance3D.new()
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = mesh; mm.instance_count = cap; mm.visible_instance_count = 0
	n.multimesh = mm; n.material_override = m
	_geo(n, self)
	return n

func _pool_mm(mesh: Mesh, m: Material, cap: int) -> MultiMeshInstance3D:
	var n := MultiMeshInstance3D.new()
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true
	mm.mesh = mesh; mm.instance_count = cap; mm.visible_instance_count = 0
	n.multimesh = mm; n.material_override = m
	_geo(n, self); n.visible = false
	return n

func _pools() -> void:
	if soft_mm: return
	var B: Dictionary = V.fireball.body
	var q := QuadMesh.new(); q.size = Vector2(2, 2)
	var sm := _soft_mat(true, 2)
	sm.set_shader_parameter("rim_alpha", float(B.rim_alpha)); sm.set_shader_parameter("rim", col(String(B.rim_col)))   # I2 no outline on the fireball
	sm.set_shader_parameter("soft_edge", float(B.soft_edge)); sm.set_shader_parameter("core_heat", float(B.core_heat))
	_fire_params(sm, B)
	sm.set_shader_parameter("swirl_bands", float(B.swirl_bands)); sm.set_shader_parameter("core_off", Vector2(float(B.core_off[0]), float(B.core_off[1])))
	sm.set_shader_parameter("core_r", float(B.core_r)); sm.set_shader_parameter("edge_lick", float(B.edge_lick))
	sphere_mm = _pool_mm(q, sm, int(V.budget.max_projectiles) * 2)
	var qm := _soft_mat(true, 1); _fire_params(qm, B)
	qm.set_shader_parameter("tongue_w", float(B.tongue_width_k)); qm.set_shader_parameter("tongue_lobes", float(B.tongue_lobes))
	qm.set_shader_parameter("tongue_wave", float(B.tongue_wave)); qm.set_shader_parameter("tongue_curve", float(B.tongue_curve)); qm.set_shader_parameter("white_k", float(B.tongue_white_k))
	soft_mm = _pool_mm(q, qm, int(V.budget.soft_cap))
	var nd := _soft_mat(true, int(V.lightning.render_priority))
	var shn := Shader.new(); shn.code = (load(SH_SOFT) as Shader).code.replace("depth_draw_never", "depth_draw_never, depth_test_disabled")
	nd.shader = shn; nd.set_shader_parameter("billboard", true)
	soft_nd_mm = _pool_mm(q, nd, int(V.budget.ember_cap) + 64)
	var pm := PlaneMesh.new(); pm.size = Vector2(2, 2)
	var gm := _soft_mat(false, -2); gm.set_shader_parameter("rim", col("outline"))
	ground_mm = _pool_mm(pm, gm, int(V.budget.ground_cap))
	var bm := mat_a(Color.WHITE, 1.0, int(V.lightning.render_priority) + 1, true); bm.shader = sh_a_nd   # F2.6 no depth test: tufts never cut the bolt
	bolt_mi = mi(ArrayMesh.new(), bm, self); bolt_mi.visible = false

func _fire_params(m: ShaderMaterial, B: Dictionary) -> void:
	m.set_shader_parameter("c_core", col(String(B.core_col))); m.set_shader_parameter("c_mid", col(String(B.mid_col))); m.set_shader_parameter("c_edge", col(String(B.edge_col)))

func _rng(a: int, b: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new(); r.seed = hash([a, b]); return r

func _puff(t0: int, life: int, p0: Vector3, v: Vector3, s: Array, cols: Array, a: float, kind: String, z := 1.5, g := 0.0) -> void:
	puffs.append({"t0": t0, "life": life, "p0": p0, "v": v, "g": g, "s": s, "cols": cols, "a": a, "mode": 0, "z": z, "kind": kind})

func _decal(t0: int, life: int, p: Vector2, r: Vector2, ang: float, c: Color, a: float, mode: int, seed_: float, z := 0.0, kind := "decal", y := 0.0, hold := 0) -> void:
	decals.append({"t0": t0, "life": life, "p": p, "r": r, "ang": ang, "col": c, "a": a, "mode": mode, "seed": seed_, "z": z, "kind": kind, "y": y, "hold": hold})
	var cap := int(V.budget.ground_cap)
	var trail := decals.filter(func(d): return d.kind == "trail")
	if trail.size() > int(V.fireball.body.trail_pool): decals.erase(trail[0])   # E2.5 pool 24, oldest recycled
	while decals.size() > cap: decals.pop_front()

## Per-tick spawns from live fireballs (embers, scorch trail + flecks, smoke).
func _spawn_fireball_pool(t: int) -> void:
	var B: Dictionary = V.fireball.body
	var h := float(V.fireball.height_wu)
	for c in sim.spells.projectiles:
		if c.kind != "fireball": continue
		var rng := _rng(int(c.id), t)
		var d: Vector2 = c.dir
		var back := WorldMap.to3(c.pos - d * float(sim.spells.A.fireball.hit_radius_wu), h)
		if t % int(B.ember_every_ticks) == 0:   # F2.3 embers drift up and back beside the tongues, >= 0.5 WU and a px floor
			var ew := maxf(float(B.ember_wu), float(B.ember_min_px) * 0.5 / ppw())
			var er := float(sim.spells.A.fireball.hit_radius_wu) * min_scale(Vector3.ZERO, 2.0 * float(sim.spells.A.fireball.hit_radius_wu), float(V.min_size.projectile_px))   # rendered ball radius: embers sit just outside the halo
			var sd := Vector2(-d.y, d.x) * rng.randf_range(-1, 1) * float(B.ember_side)
			_puff(t, int(B.ember_life_ticks), WorldMap.to3(c.pos - d * rng.randf_range(0.3, 2.2) * er + Vector2(-d.y, d.x) * (rng.randf_range(0.7, 1.6) * er * (1.0 if rng.randf() < 0.5 else -1.0)), h + rng.randf_range(-0.3, 0.9) * er),
				WorldMap.to3(d * float(sim.spells.A.fireball.speed_wu_per_tick) * float(B.ember_follow_k) - d * float(B.ember_back) + sd) + Vector3(0, float(B.ember_rise), 0), [ew, ew * 0.7],
				[col(String(B.ember_cols[t / int(B.ember_every_ticks) % 2]))], 1.0, "ember", 0.15)
		# Owner steer: no ground scar/strip/line under the fireball; only a small soft shadow right under the ball
		var shr := float(sim.spells.A.fireball.hit_radius_wu) * min_scale(Vector3.ZERO, 2.0 * float(sim.spells.A.fireball.hit_radius_wu), float(V.min_size.projectile_px)) * float(B.shadow_r_k)   # scaled to the rendered ball so it reads
		_decal(t, 2, c.pos, Vector2.ONE * shr, 0.0, col(String(B.shadow_col)), float(B.shadow_alpha), 0, 0.0, float(B.shadow_falloff), "shadow", 0.02, 2)
		# Owner steer P: no flight smoke either (it read as a dotted grey trail on the floor)

func _screen_angle(d: Vector2) -> float:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam == null: return atan2(d.y, d.x)
	var a := cam.unproject_position(Vector3.ZERO); var b := cam.unproject_position(WorldMap.to3(d * 10.0))
	var s := b - a
	return atan2(-s.y, s.x)   # UV y points down the quad, screen y points down

func _stepped(cols: Array, k: float) -> Color:
	return cols[mini(int(k * cols.size()), cols.size() - 1)]

func _sync_pools(t: int) -> void:
	_pools()
	if t != pool_t:
		if t > pool_t and pool_t >= 0:
			for tt in range(maxi(pool_t + 1, t - 3), t + 1): _spawn_fireball_pool(tt)
		else: _spawn_fireball_pool(t)
		pool_t = t
	var B: Dictionary = V.fireball.body
	var h := float(V.fireball.height_wu)
	var hr := float(sim.spells.A.fireball.hit_radius_wu)
	var ms := min_scale(Vector3.ZERO, 2.0 * hr, float(V.min_size.projectile_px))
	var spin := float(t) / 60.0 * deg_to_rad(float(B.spin_deg_s))
	puffs = puffs.filter(func(p): return t - int(p.t0) < int(p.life) and t >= int(p.t0))
	decals = decals.filter(func(d): return t - int(d.t0) < int(d.life) and t >= int(d.t0))
	bursts = bursts.filter(func(b): return t - int(b.t0) < int(b.life) and t >= int(b.t0))
	# caps (E4): smoke first, then embers/sparks, oldest dropped
	var smoke := puffs.filter(func(p): return p.kind == "smoke" or p.kind == "wisp")
	while smoke.size() > int(V.budget.smoke_cap): puffs.erase(smoke.pop_front())
	var emb := puffs.filter(func(p): return p.kind == "ember" or p.kind == "spark")
	while emb.size() > int(V.budget.ember_cap): puffs.erase(emb.pop_front())
	# spheres
	var smm := sphere_mm.multimesh; var ns := 0
	var soft := []   # [pos, scale, color, custom]
	for c in sim.spells.projectiles:
		if c.kind != "fireball" or ns >= smm.instance_count: continue
		var at := WorldMap.to3(c.pos, h)
		var r := hr * ms
		smm.set_instance_transform(ns, Transform3D(Basis().scaled(Vector3.ONE * r), at)); smm.set_instance_color(ns, Color.WHITE)
		smm.set_instance_custom_data(ns, Color(1, spin + float(c.id), 0, 0)); ns += 1
		for hl in B.halo:
			soft.append([at, r * float(hl[1]), Color(col(String(hl[0])), float(hl[2])), Color(0, 0, float(hl[3]), 0), 1])
		var d: Vector2 = c.dir
		var ang := _screen_angle(-d)
		var nt := int(B.tongues); var tl := int(B.tongue_life_ticks)
		var D := 2.0 * r
		for i in nt:   # Steer P: 6 distinct licks fanned behind the ball, rooted AT the ball centre (quad centre = ball), alternating S-bend
			var ph := float((t + i * tl / nt) % tl) / float(tl)
			var fan := (float(i) / float(nt - 1) - 0.5) * 2.0 * float(B.tongue_spread_rad) + 0.12 * sin(ph * TAU + float(i))
			var dd := (-d).rotated(fan)
			var lk: float = float(B.tongue_len_k[i % B.tongue_len_k.size()])
			var ln := float(B.tongue_len_diam[1]) * D * lk * (0.8 + 0.2 * sin(ph * PI))
			var cc := Color(1, 1, 1, float(B.tongue_alpha) * (1.0 - ph * ph))
			soft.append([WorldMap.to3(c.pos, h + ph * 0.6), ln, cc, Color(3, float(i) * 2.1 + ph * 3.0, ph + float(i % 2) * 2.0, _screen_angle(dd)), 2])
	for b in bursts:
		if ns >= smm.instance_count: break
		var k := float(t - int(b.t0)) / float(b.life)
		smm.set_instance_transform(ns, Transform3D(Basis().scaled(Vector3.ONE * lerpf(float(b.r0), float(b.r1), k)), b.at)); smm.set_instance_color(ns, Color(1, 1, 1, 1.0 - k * k))   # I2 swirl burst fades
		smm.set_instance_custom_data(ns, Color(1, spin, 0, 0)); ns += 1
	smm.visible_instance_count = ns; sphere_mm.visible = ns > 0
	# soft quads: smoke first (drawn under), then halos/glows, tongues, embers/sparks
	var order := []
	var np := 0
	for p in puffs:
		var dl := int(p.get("delay", 0))   # steer Q: staggered start (wisps); life includes the delay
		if t - int(p.t0) < dl: continue
		var age := float(t - int(p.t0) - dl); var k := age / float(int(p.life) - dl)
		var pos: Vector3 = p.p0 + p.v * age + Vector3(0, -0.5 * float(p.g) * age * age, 0)
		if p.kind == "wisp": pos.x += float(V.lightning.wisp_sway_wu) * sin(age * 0.2 + float(p.t0) + float(p.delay))   # steer R sideways sway
		var s_ := lerpf(float(p.s[0]), float(p.s[p.s.size() - 1]), k)
		var cc := _stepped(p.cols, k)
		if p.kind == "wisp": cc.a = float(p.a) * minf(1.0, k / 0.15) * (1.0 - smoothstep(0.6, 1.0, k))   # fade in, hold at peak, fade out over last 40%
		elif p.kind == "ember": cc.a = float(p.a) * (1.0 - k * k * k)   # steer Q: embers stay bright most of their life
		else: cc.a = float(p.a) * (1.0 - k)
		order.append([pos, s_, cc, Color(6 if p.kind == "wisp" else 0, 0, float(p.z), 0), 0 if p.kind == "smoke" or p.kind == "wisp" else 3, p.kind == "halo" or p.kind == "spark"])
		if p.kind != "halo": np += 1
	order.append_array(soft)
	order.sort_custom(func(x, y): return int(x[4]) < int(y[4]))
	for pool: MultiMeshInstance3D in [soft_mm, soft_nd_mm]:
		var qmm: MultiMesh = pool.multimesh; var n := 0
		for o in order:
			if (o.size() > 5 and o[5]) != (pool == soft_nd_mm) or n >= qmm.instance_count: continue
			qmm.set_instance_transform(n, Transform3D(Basis().scaled(Vector3.ONE * maxf(float(o[1]), 0.001)), o[0]))
			qmm.set_instance_color(n, o[2]); qmm.set_instance_custom_data(n, o[3]); n += 1
		qmm.visible_instance_count = n; pool.visible = n > 0
	var tongues := soft.filter(func(o): return int(o[4]) == 2).size()
	pool_particles = np + tongues
	# ground quads
	var gmm := ground_mm.multimesh; var ng := 0
	var gd := decals.duplicate(); gd.sort_custom(func(x, y): return float(x.y) < float(y.y))
	for d in gd:
		if ng >= gmm.instance_count: break
		var k := float(t - int(d.t0)) / float(d.life)
		var hk := float(d.get("hold", 0)) / float(d.life)
		var cc: Color = d.col; cc.a = float(d.a) * (1.0 if k < hk else 1.0 - (k - hk) / maxf(1.0 - hk, 1e-4))
		var bas := Basis(Vector3.UP, float(d.ang)) * Basis.from_scale(Vector3(d.r.x, 1, d.r.y))
		gmm.set_instance_transform(ng, Transform3D(bas, WorldMap.to3(d.p, float(V.ground_y.decal) + float(d.y))))
		gmm.set_instance_color(ng, cc); gmm.set_instance_custom_data(ng, Color(float(d.mode), float(d.seed), float(d.z), 0)); ng += 1
	gmm.visible_instance_count = ng; ground_mm.visible = ng > 0
	_sync_bolts(t)

# ---------- 1 Fireball ----------
func _fireball_impact(f: Dictionary, hit: bool) -> void:
	var I: Dictionary = V.fireball.impact_e
	var B: Dictionary = V.fireball.body
	var hr := float(sim.spells.A.fireball.hit_radius_wu)
	var h := float(V.fireball.height_wu)
	var t := int(f.tick)
	var at3 := WorldMap.to3(f.a, h)
	var rng := _rng(t, 77)
	var ne := int(I.embers) if hit else int(I.fizzle_embers)
	for k in ne:
		var dv := Vector3(rng.randf_range(-1, 1), rng.randf_range(0.2, 1.0), rng.randf_range(-1, 1)).normalized() * float(I.ember_vel)
		_puff(t, int(B.ember_life_ticks), at3, dv, [float(B.ember_wu), float(B.ember_wu) * 0.5], [col(String(B.ember_cols[k % 2]))], 1.0, "ember", 0.6, 0.004)
	for k in (int(B.smoke_count) * 2 if hit else int(I.fizzle_smoke)):
		_puff(t, int(B.smoke_life_ticks), at3 + Vector3(rng.randf_range(-2, 2), 0, rng.randf_range(-2, 2)), Vector3(0, float(B.smoke_rise), 0), B.smoke_r, [col(String(B.smoke_col))], float(B.smoke_alpha), "smoke", 1.2)
	if not hit: return
	var ms := min_scale(Vector3.ZERO, 2.0 * hr, float(V.min_size.projectile_px))
	bursts.append({"t0": t, "life": int(I.burst_ticks), "at": at3, "r0": hr * ms * float(I.burst_k[0]), "r1": hr * ms * float(I.burst_k[1])})
	# owner steer: no impact scorch / flecks on the arena floor
	_event(f, int(I.burst_ticks))   # log + key only; the burst lives in the sphere pool

## A2 + Addendum B1 min-screen-size rule (display only): px/WU is the TOP-EDGE value for the whole view
## (viewport width / 640 x 0.73 = 1.46 at 1280x720), so the size holds anywhere on screen. 1.0 with no camera.
func min_scale(_at: Vector3, wu: float, min_px: float) -> float:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam == null: return 1.0
	return clampf(min_px / (wu * ppw()), 1.0, float(V.min_size.cap))

func ppw() -> float:
	var M: Dictionary = V.min_size
	var w := float(get_viewport().get_visible_rect().size.x) if is_inside_tree() else 1280.0
	return w / float(M.view_wu) * float(M.top_edge_k)

## B3: banana visual scale = max(x1.6, min-size on the on-screen long axis), capped at 2.5. Hit radius unchanged.
func banana_scale(min_px: float) -> float:
	var B: Dictionary = V.bananarang
	return minf(maxf(float(B.mesh_scale), min_scale(Vector3.ZERO, float(B.long_axis_wu) * float(B.foreshorten_k), min_px)), float(V.min_size.cap))

# ---------- 3 Bananarang body ----------
func _empty_root() -> Node3D:   # fireball bodies live in the sphere/soft pools; the root only tracks the id
	var r := Node3D.new(); add_child(r); return r

func _banana_body(c: Dictionary) -> Dictionary:
	var B: Dictionary = V.bananarang
	var hr := float(sim.spells.A.bananarang.hit_radius_wu)
	var root := Node3D.new(); add_child(root)
	var spin := Node3D.new(); spin.position.y = float(B.height_wu); spin.rotation.x = deg_to_rad(float(B.tilt_deg)); root.add_child(spin)
	spin.scale = Vector3.ONE * float(B.mesh_scale)
	var hull := mi(_banana_mesh(hr, float(B.hull_wu)), mat_a(col(String(B.hull_col)), 1.0, 0), spin, Vector3(0, -0.05, 0))
	mi(_banana_mesh(hr), mat_a(Color.WHITE, 1.0, 1, true), spin)
	# I4 dotted trail out: a fixed line of round dots behind the banana (screen-px floor, no depth test)
	var dot := maxf(1.0, float(B.trail_dot_px) / ppw())
	var tr := MultiMeshInstance3D.new()
	var tmm := MultiMesh.new(); tmm.transform_format = MultiMesh.TRANSFORM_3D
	var dq := QuadMesh.new(); dq.size = Vector2.ONE * dot
	tmm.mesh = dq; tmm.instance_count = int(B.trail_dots); tmm.visible_instance_count = 0
	tr.multimesh = tmm
	var dm := mat_nd(col(String(B.trail_col)), 3, true); dm.set_shader_parameter("circle", true); dm.set_shader_parameter("alpha", float(B.trail_alpha))
	tr.material_override = dm; tr.set_meta("dots", 1)
	_geo(tr, self)
	var chev := MultiMeshInstance3D.new()
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D
	var cm := _star_mesh(maxf(float(B.chevron_wu), float(B.chevron_min_px) / ppw()) / 2.0)   # F2.9 12 px floor
	mm.mesh = cm; mm.instance_count = int(B.chevrons)
	chev.multimesh = mm; chev.material_override = mat_nd(col(String(B.chevron_col)), 3, true)
	_geo(chev, root); chev.visible = false
	return {"root": root, "kind": "bananarang", "spin": spin, "trail": tr, "chev": chev, "hull": hull}


func _sync_projectiles(t: int) -> void:
	var live := {}
	for c in sim.spells.projectiles:
		live[c.id] = true
		if not proj.has(c.id): proj[c.id] = {"root": _empty_root(), "kind": "fireball"} if c.kind == "fireball" else _banana_body(c)
		var v: Dictionary = proj[c.id]
		v.root.position = WorldMap.to3(c.pos)
		if v.kind == "bananarang":
			var B2: Dictionary = V.bananarang
			v.spin.scale = Vector3.ONE * banana_scale(float(V.min_size.projectile_px))
			v.spin.rotation.y = float((int(c.age) / int(B2.spin_step_ticks)) % int(B2.spin_steps)) * TAU / float(B2.spin_steps)
			var back: bool = c.leg != "out"
			if not v.has("from"): v["from"] = c.pos
			var od: Vector2 = c.dir if "dir" in c else Vector2.RIGHT
			var trav: float = (c.pos as Vector2).distance_to(v.from)
			var tmm: MultiMesh = v.trail.multimesh; var nd := 0
			if not back:
				for k in int(B2.trail_dots):
					var dd := float(B2.trail_gap_wu) * (k + 1)
					if dd > trav: break
					tmm.set_instance_transform(nd, Transform3D(Basis(), WorldMap.to3(c.pos - od.normalized() * dd, float(B2.height_wu)))); nd += 1
			tmm.visible_instance_count = nd; v.trail.visible = nd > 0
			v.chev.visible = back
			if back:
				var to: Vector2 = (c.owner.pos - c.pos)
				var d := to.normalized() if to.length() > 1e-6 else Vector2.RIGHT
				for k in int(B2.chevrons):
					var off := -d * float(B2.chevron_gap_wu) * (k + 1)
					v.chev.multimesh.set_instance_transform(k, Transform3D(Basis(), WorldMap.to3(off, float(B2.height_wu))))
	for id in proj.keys():
		if not live.has(id):
			_kill(proj[id].root)
			if proj[id].has("trail"): _kill(proj[id].trail)
			proj.erase(id)


# ---------- cast / crouch telegraphs ----------
func _sync_telegraphs(t: int) -> void:
	bead_q.clear()
	_sync_tele_players(t)
	for li in bead_mm.size():
		var mm: MultiMesh = bead_mm[li].multimesh
		for i in bead_q.size():
			var r: float = bead_q[i][2] if li == 0 else float(bead_q[i][1]) * float(bead_mm[li].get_meta("k"))
			mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * r), bead_q[i][0]))
		mm.visible_instance_count = bead_q.size(); bead_mm[li].visible = bead_q.size() > 0

func _sync_tele_players(t: int) -> void:
	for p in sim.players:
		var want := ""
		if p.alive and not p.cast.is_empty(): want = String(p.cast.ability)
		elif p.alive and p.crouch_end >= 0: want = "slam"
		var cur = tele.get(p.id)
		if cur != null and cur.kind != want:
			_kill(cur.root); tele.erase(p.id); cur = null
		if want == "": continue
		if cur == null:
			cur = _make_tele(p, want); tele[p.id] = cur
		cur.upd.call(p, t)

func _hand(p) -> Vector2:
	var f: Vector2 = p.facing if p.facing != Vector2.ZERO else Vector2.RIGHT
	if not p.cast.is_empty() and p.cast.has("dir"): f = p.cast.dir
	return p.pos + f * p.r * 0.8

func _make_tele(p, kind: String) -> Dictionary:
	var root := Node3D.new(); add_child(root)
	var d := {"kind": kind, "root": root, "upd": func(_p, _t): pass}
	match kind:
		"fireball":
			var T: Dictionary = V.fireball.telegraph
			var rp := int(T.render_priority)
			if bead_mm.is_empty():   # C: bead layers batched (1 draw per layer for every caster; never dropped)
				var defs := [[String(T.outline_col), 1.0], [String(T.col), 1.0], [String(T.inner_col), float(T.inner_k)], [String(T.core_col), float(T.core_r) / float(T.bead_r_max)]]
				for li in defs.size():
					var sm := SphereMesh.new(); sm.radius = 1.0; sm.height = 2.0; sm.radial_segments = 12; sm.rings = 6
					var mmi := _mm(sm, mat_nd(col(String(defs[li][0])), rp + li), sim.players.size())
					mmi.set_meta("k", float(defs[li][1])); bead_mm.append(mmi)
			var sp := parts(root, Vector3.ZERO, int(T.spark_amount), float(T.spark_life_s), _ramp([T.spark_col, T.spark_col], 0.0), int(p.cast.end), [10.0, 20.0], 0.0, 25.0, Vector3.UP, [1.0, 0.5], false, 0.0, 0)
			d.upd = func(q, t: int) -> void:
				var ct := int(sim.spells.A.fireball.cast_time_ticks)
				var k := clampf(1.0 - float(int(q.cast.end) - t) / float(ct), 0.0, 1.0)
				root.position = WorldMap.to3(_hand(q), float(V.fireball.height_wu) + float(T.lift_wu))
				var r0 := float(T.bead_r_max) * k
				var r := maxf(0.01, r0 * min_scale(root.position, maxf(2.0 * r0, 0.01), float(V.min_size.telegraph_px)))
				bead_q.append([root.position, r, r + float(T.outline_wu)])
				sp.position = Vector3.ZERO
		"bananarang":
			var B: Dictionary = V.bananarang
			var m := mi(_banana_mesh(float(sim.spells.A.bananarang.hit_radius_wu)), mat_a(Color.WHITE, 1.0, 1, true), root)
			m.scale = Vector3.ONE * float(B.hand_scale) * banana_scale(float(V.min_size.telegraph_px))
			d.upd = func(q, _t: int) -> void:
				root.position = WorldMap.to3(_hand(q), float(B.height_wu))
		"slam":
			var rg := _slam_ring(root, Vector2.ZERO, slam_radius(p))
			d.upd = func(q, t: int) -> void:
				root.position = WorldMap.to3(q.pos)
				_slam_ring_a(rg, float(V.canopy_slam.ring.under_a), float(V.canopy_slam.ring.gold_a), t)
	return d

# ---------- 2 Lightning (Addendum E3) ----------
func _cam_fwd() -> Vector3:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	return -cam.global_transform.basis.z if cam else Vector3(0, -0.83, -0.56)

## Midpoint displacement: `subdiv` levels, each midpoint pushed sideways by +-jitter_k x segment length.
func _mpd(a: Vector2, b: Vector2, levels: int, jk: float, rng: RandomNumberGenerator) -> Array:
	var pts := [a, b]
	for l in levels:
		var nx := [pts[0]]
		for i in pts.size() - 1:
			var p: Vector2 = pts[i]; var q: Vector2 = pts[i + 1]
			var d := q - p
			var n := Vector2(-d.y, d.x).normalized() if d.length() > 1e-6 else Vector2.ZERO
			nx.append((p + q) * 0.5 + n * rng.randf_range(-jk, jk) * d.length()); nx.append(q)
		pts = nx
	return pts

## The strands of one bolt at one flicker step: [{pts: Array[Vector2], w: width scale, tip: bool}]
func bolt_strands(a: Vector2, b: Vector2, seed_: int) -> Array:
	var L: Dictionary = V.lightning
	var rng := _rng(seed_, 4242)
	var main := _mpd(a, b, int(L.subdiv), float(L.jitter_k), rng)
	var out := [{"pts": main, "w": 1.0, "tip": false}]
	if bool(L.braid): out.append({"pts": _mpd(a, b, int(L.subdiv), float(L.jitter_k), rng), "w": float(L.braid_w_k), "tip": false})
	# M1 braid: braid_strands extra thin strands of the SAME jagged path, weaving across it inside the sheath
	# (offset <= braid_amp_wu, so strand + core stay within sheath_max_wu); drawn in the core pass only
	for k in int(L.get("braid_strands", 0)):
		var ph := rng.randf() * TAU
		var bs := []
		for i in main.size():
			var nrm := Vector2.ZERO
			if i > 0 and i < main.size() - 1: nrm = ((main[i + 1] as Vector2) - (main[i - 1] as Vector2)).normalized().orthogonal()
			bs.append((main[i] as Vector2) + nrm * float(L.braid_amp_wu) * sin(ph + float(i) * float(L.braid_twist) + float(k) * PI))
		out.append({"pts": bs, "w": float(L.braid_w_k), "tip": false, "braid": true})
	var nb := rng.randi_range(int(L.branches[0]), int(L.branches[1]))
	var total := a.distance_to(b)
	for k in nb:
		var u := rng.randf_range(float(L.branch_at[0]), float(L.branch_at[1]))
		var i := clampi(int(u * (main.size() - 1)), 1, main.size() - 2)
		var p0: Vector2 = main[i]
		var dir := ((main[i + 1] as Vector2) - (main[i - 1] as Vector2)).normalized()
		var ang := deg_to_rad(rng.randf_range(float(L.branch_deg[0]), float(L.branch_deg[1]))) * (1.0 if rng.randf() < 0.5 else -1.0)
		var p1 := p0 + dir.rotated(ang) * total * rng.randf_range(float(L.branch_len_k[0]), float(L.branch_len_k[1]))
		var bp := _mpd(p0, p1, int(L.branch_subdiv), float(L.jitter_k), rng)
		out.append({"pts": bp, "w": float(L.branch_w_k), "tip": true})
		for k2 in rng.randi_range(int(L.sub_branches[0]), int(L.sub_branches[1])):   # F2.5 tiny sub-branches
			var j := clampi(rng.randi_range(1, bp.size() - 2), 1, bp.size() - 2)
			var q0: Vector2 = bp[j]
			var bd := ((bp[j + 1] as Vector2) - (bp[j - 1] as Vector2)).normalized()
			var sa := deg_to_rad(rng.randf_range(float(L.branch_deg[0]), float(L.branch_deg[1]))) * (1.0 if rng.randf() < 0.5 else -1.0)
			var q1 := q0 + bd.rotated(sa) * p0.distance_to(p1) * rng.randf_range(float(L.sub_len_k[0]), float(L.sub_len_k[1]))
			out.append({"pts": _mpd(q0, q1, 2, float(L.jitter_k), rng), "w": float(L.sub_w_k), "tip": true})
	return out

func _strip(st: SurfaceTool, pts3: Array, w0: float, w1: float, c0: Color, c1: Color, fwd: Vector3) -> void:
	for i in pts3.size() - 1:
		var a: Vector3 = pts3[i]; var b: Vector3 = pts3[i + 1]
		var ka := float(i) / (pts3.size() - 1); var kb := float(i + 1) / (pts3.size() - 1)
		var s := (b - a).cross(fwd).normalized()
		var sa := s * lerpf(w0, w1, ka) * 0.5; var sb := s * lerpf(w0, w1, kb) * 0.5
		var ca := c0.lerp(c1, 0.0 if ka < 0.6 else 1.0); var cb := c0.lerp(c1, 0.0 if kb < 0.6 else 1.0)   # stepped to the tip colour
		for v in [[a + sa, ca], [b + sb, cb], [b - sb, cb], [a + sa, ca], [b - sb, cb], [a - sa, ca]]:
			st.set_color(v[1]); st.add_vertex(v[0])

## Owner steer O: the stroke is a straight line from the caster's hand height down to the strike point on the ground
func _bolt_h(f: Dictionary, p: Vector2, h: float) -> float:
	var ab: Vector2 = f.b - f.a
	var u := clampf((p - (f.a as Vector2)).dot(ab) / maxf(ab.length_squared(), 1e-6), 0.0, 1.0)
	return lerpf(h, float(V.lightning.impact_h), u)

func _sync_bolts(t: int) -> void:
	var L: Dictionary = V.lightning
	bolts = bolts.filter(func(b): return t - int(b.start) < int(L.life_ticks) and t >= int(b.start))
	if bolts.is_empty():
		bolt_mi.visible = false; return
	var fwd := _cam_fwd()
	# F1.2 px floors are minimums, but the sheath never exceeds sheath_max_wu (total width incl. the edge pass)
	var sheath_w := minf(maxf(float(L.sheath_wu), float(L.sheath_min_px) / ppw()), float(L.sheath_max_wu))
	var core_w := minf(maxf(float(L.core_wu), float(L.core_min_px) / ppw()), sheath_w * float(L.core_max_k))
	var inner_k := float(L.sheath_inner_k)
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var h := float(L.height_wu)
	var sc := col(String(L.sheath_col)); sc.a = float(L.sheath_alpha)
	var se := col(String(L.sheath_edge_col)); se.a = float(L.sheath_alpha)
	var tipc := col(String(L.tip_col))
	for b in bolts:
		var f: Dictionary = b.f
		var age := t - int(b.start)
		var strands := bolt_strands(f.a, f.b, int(f.tick) * 31 + age / int(L.rejitter_every))
		for pass_ in 3:   # outer sheath edge, sheath, white core (painter's order inside one mesh)
			for s in strands:
				var p3 := (s.pts as Array).map(func(p): return WorldMap.to3(p, _bolt_h(f, p, h)))
				var w := float(s.w)
				if s.get("braid", false):   # M1 braided strand: thin bright line inside the sheath, core pass only
					if pass_ == 2: _strip(st, p3, core_w * w, core_w * w, col(String(L.braid_col)), col(String(L.braid_col)), fwd)
					continue
				var tn := float(L.taper_near_k) if not s.tip else 1.0   # M2 near end tapers, impact end full width (brighter/thicker)
				match pass_:
					0: _strip(st, p3, sheath_w * w * tn, sheath_w * w * (0.2 if s.tip else 1.0), se, tipc if s.tip else se, fwd)
					1: _strip(st, p3, sheath_w * inner_k * w * tn, sheath_w * inner_k * w * (0.2 if s.tip else 1.0), sc, tipc if s.tip else sc, fwd)
					2:
						if not s.tip or w >= 0.6: _strip(st, p3, core_w * w * tn, core_w * w * (0.3 if s.tip else 1.0), col(String(L.core_col)), col(String(L.core_col)) if not s.tip else tipc, fwd)
	bolt_mi.mesh = st.commit(); bolt_mi.visible = true

func _lightning(f: Dictionary) -> void:
	var L: Dictionary = V.lightning
	var t := int(f.tick)
	var hit: bool = f.get("hit", false)
	bolts.append({"f": f, "start": t})
	var e := _event(f, int(L.glow_ticks))
	var rng := _rng(t, 911)
	var h := float(L.height_wu)
	var line: Vector2 = f.b - f.a
	var dist := line.length()
	var dir := line.normalized() if dist > 1e-6 else Vector2.RIGHT
	# halo along the channel + caster flash (soft pool, transient: live for glow_ticks)
	var n := int(ceil(dist / float(L.halo_step_wu)))
	for i in n + 1:
		_puff(t, int(L.life_ticks), WorldMap.to3(f.a + line * float(i) / maxf(1.0, n), h), Vector3.ZERO, [float(L.halo_r), float(L.halo_r)], [col(String(L.halo_col))], float(L.halo_alpha), "halo", 1.0)
	_puff(t, int(L.caster_flash_ticks), WorldMap.to3(f.a + dir * 3.0, h), Vector3.ZERO, [float(L.caster_flash_r), float(L.caster_flash_r)], [col("fx_arc_light")], 0.9, "halo", 1.0)
	# Owner steer P: the strike TERMINATES at the impact. No floor decals at all (no glow puddle, strip, trench,
	# crater or circle). Termination = airborne blue-white glow halo + white flare pop + rising grey smoke wisps.
	var at3 := WorldMap.to3(f.b, float(L.impact_h))
	_puff(t, int(L.term_glow_ticks), at3, Vector3.ZERO, [float(L.term_glow_r), float(L.term_glow_r) * 0.6], [col(String(L.glow_col))], float(L.term_glow_alpha), "halo", float(L.term_glow_falloff))
	for k in int(L.wisps):   # steer Q: discrete vertical teardrop wisps, staggered starts, rising wisp_rise_wu over life
		var wo := Vector2.RIGHT.rotated(TAU * (float(k) + rng.randf_range(-0.2, 0.2)) / float(L.wisps)) * float(L.wisp_spread_wu) * rng.randf_range(0.6, 1.0)
		var dl := k * int(L.wisp_stagger_ticks)
		var wv := Vector3(rng.randf_range(-0.01, 0.01), float(L.wisp_rise_wu) / float(L.wisp_life_ticks), rng.randf_range(-0.01, 0.01))
		var w := {"t0": t, "life": int(L.wisp_life_ticks) + dl, "delay": dl, "p0": WorldMap.to3(f.b + wo, float(L.impact_h) + float(L.wisp_y)), "v": wv, "g": 0.0, "s": L.wisp_r, "cols": [col("fx_smoke")], "a": float(L.wisp_alpha), "mode": 0, "z": 0.0, "kind": "wisp"}
		puffs.append(w)
	# M2 impact-end flare (brighter end) + M3 sparks along the stroke, within spark_near_wu of the bolt
	_puff(t, int(L.flare_ticks), at3, Vector3.ZERO, [float(L.flare_r), float(L.flare_r)], [col("fx_white")], float(L.flare_alpha), "halo", float(L.flare_falloff))
	for k in int(L.stroke_sparks):
		var u := rng.randf_range(0.3, 1.0)
		var off := Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)).limit_length(float(L.spark_near_wu))
		_puff(t, int(L.stroke_spark_ticks), WorldMap.to3(f.a + line * u + off, lerpf(h, float(L.impact_h), u) + rng.randf_range(-0.5, 0.5)), Vector3.ZERO, [float(L.spark_wu), float(L.spark_wu) * 0.5], [col(String(L.spark_col))], 1.0, "spark", 0.6)
	for k in int(L.sparks):
		var dv := Vector3(rng.randf_range(-1, 1), rng.randf_range(0.3, 1.0), rng.randf_range(-1, 1)).normalized() * float(L.spark_vel)
		_puff(t, int(L.spark_life_ticks), at3, dv, [float(L.spark_wu), float(L.spark_wu) * 0.5], [col(String(L.spark_col))], 1.0, "spark", 0.6, 0.01)
	# proof only (debug builds, --wu-ruler): log the screen px of a 1 WU ground grid around the strike point so the
	# shot overlay / measurements use the real camera projection (tools/wu_ruler.py)
	if OS.is_debug_build() and OS.get_cmdline_user_args().has("--wu-ruler") and is_inside_tree():
		var cam := get_viewport().get_camera_3d()
		if cam != null:
			var mid: Vector2 = f.a + line * 0.5; var nn := dir.orthogonal()
			var hm := lerpf(h, float(L.impact_h), 0.5)
			var m0 := cam.unproject_position(WorldMap.to3(mid, hm)); var m1 := cam.unproject_position(WorldMap.to3(mid + nn * 10.0, hm))
			print("[wu-ruler-h] vp=%d mid_px=%.2f,%.2f across_px_per_wu=%.3f dir_px=%.4f,%.4f" % [int(get_viewport().get_visible_rect().size.x), m0.x, m0.y, m0.distance_to(m1) / 10.0, (m1 - m0).normalized().x, (m1 - m0).normalized().y])
			print("[wu-ruler] tick=%d impact=%.2f,%.2f dir=%.4f,%.4f vp=%d" % [t, f.b.x, f.b.y, dir.x, dir.y, int(get_viewport().get_visible_rect().size.x)])
			for iy in range(-12, 13):
				for ix in range(-12, 13):
					var sp: Vector2 = cam.unproject_position(WorldMap.to3((f.b as Vector2) + Vector2(ix, iy), float(V.ground_y.decal)))
					print("[wu-ruler] %d %d %.2f %.2f" % [ix, iy, sp.x, sp.y])

# ---------- 6 Fireball Bomb ----------
func _bomb(f: Dictionary) -> void:
	# Addendum I5: no dark outlines and no opaque filled rings. Soft radial ground glow (orange outer -> yellow inner,
	# alpha -> 0), a short white thunderclap flash billboard, one faint dashed fx_swipe outline ring for the blast area.
	var B: Dictionary = V.fireball_bomb
	var R := float(f.r)
	var t := int(f.tick)
	var e := _event(f, int(B.life_ticks))
	var h := float(V.fireball.height_wu)
	var i := 0
	for gl in B.glow:   # [col, r_k of R, alpha, ticks, falloff]
		_decal(t, int(gl[3]), f.a, Vector2.ONE * R * float(gl[1]), 0.0, col(String(gl[0])), float(gl[2]), 0, 0.0, float(gl[4]), "glow", 0.03 + 0.005 * i); i += 1
	_decal(t, int(B.scorch_ticks), f.a, Vector2.ONE * float(B.scorch_r), 0.0, col(String(B.scorch_col)), float(B.scorch_alpha), 0, 0.0, 1.0, "scorch", 0.0)
	var fc: Array = (B.flash_cols as Array).map(func(c): return col(String(c)))
	_puff(t, int(B.flash_ticks), WorldMap.to3(f.a, h), Vector3.ZERO, [float(B.flash_r[0]), float(B.flash_r[1])], fc, float(B.flash_alpha), "halo", float(B.flash_falloff))
	var rc := col(String(B.ring_col))
	var wave := ring(e.root, f.a, R, mat_ring(rc, float(B.ring_thickness), float(B.ring_dashes), float(B.ring_alpha), -2), float(V.ground_y.decal) + 0.04)
	setp(wave, "rim", rc)   # no dark rim
	var emb := parts(e.root, WorldMap.to3(f.a, h), int(B.ember_amount), float(B.ember_life_s), _ramp(B.ember_ramp), t, B.ember_vel, float(B.ember_gravity), 90.0, Vector3.UP, [B.ember_scale, B.ember_scale])
	var smk := parts(e.root, WorldMap.to3(f.a, h), int(B.smoke_amount), float(B.smoke_life_s), _ramp([B.smoke_col, B.smoke_col], 0.0), t, [float(B.smoke_rise) / float(B.smoke_life_s)], 0.0, 30.0, Vector3.UP, B.smoke_scale, true, 0.0, 3)
	(smk.color_ramp as Gradient).set_color(0, Color(col(String(B.smoke_col)), float(B.smoke_alpha)))
	e.upd = func(age: int) -> void:
		var life := int(B.life_ticks)
		var rt := int(B.ring_ticks)
		wave.visible = age <= life
		ring_r(wave, lerpf(float(B.ring_r_from), R, minf(1.0, float(age) / float(rt))))
		setp(wave, "alpha", float(B.ring_alpha) * (1.0 if age < rt else 1.0 - float(age - rt) / float(life - rt)))
		if age > life: emb.visible = false; smk.visible = false

# ---------- 4 Canopy Slam (Addendum E7.2: outline only, no fill at any stage) ----------
func slam_radius(p) -> float:   # display mirror of the gameplay radius (AMEND-S S6): mult x (2r + 4)
	return float(sim.spells.A.canopy_slam.blast_radius_mult) * (2.0 * float(p.r) + float(sim.spells.A.canopy_slam.reach_plus_wu))

func _slam_ring(parent: Node, at: Vector2, R: float) -> MeshInstance3D:
	var G: Dictionary = V.canopy_slam.ring
	var m := ShaderMaterial.new(); m.shader = load(SH_SLAM); m.render_priority = -1
	var pad := float(G.under_px) / ppw() + float(G.under_wu)
	var pm := PlaneMesh.new(); pm.size = Vector2.ONE * 2.0 * (R + pad)
	var n := mi(pm, m, parent, WorldMap.to3(at, float(V.ground_y.decal) + 0.03))
	n.set_meta("rmax", R + pad)
	var rm := R + pad
	m.set_shader_parameter("r", R / rm)
	m.set_shader_parameter("under_col", col(String(G.under_col))); m.set_shader_parameter("gold_col", col(String(G.gold_col)))
	m.set_shader_parameter("under_w", float(G.under_wu) / rm); m.set_shader_parameter("gold_w", float(G.gold_wu) / rm)
	m.set_shader_parameter("under_px", float(G.under_px)); m.set_shader_parameter("gold_px", float(G.gold_px))
	m.set_shader_parameter("dashes", float(G.dashes)); m.set_shader_parameter("duty", float(G.duty))
	_slam_ring_a(n, float(G.under_a), float(G.gold_a), 0)
	return n

func _slam_ring_a(n: MeshInstance3D, ua: float, ga: float, t: int) -> void:
	setp(n, "under_a", ua); setp(n, "gold_a", ga)
	setp(n, "rot", deg_to_rad(float(V.canopy_slam.ring.rot_deg_s)) * float(t) / 60.0)

func _slam(f: Dictionary) -> void:
	var S: Dictionary = V.canopy_slam
	var G: Dictionary = S.ring
	var R := float(f.r)
	var t0 := int(f.tick)
	var life := maxi(int(G.bright_ticks) + int(G.fade_ticks), _ticks(float(S.leaf.life_s)))
	var e := _event(f, life)
	var rg := _slam_ring(e.root, f.a, R)
	var C: Dictionary = S.cracks
	var rng := _rng(t0, 5150)
	for k in int(C.count):   # subtle radial cracks (ground pool)
		var a := TAU * (float(k) + rng.randf_range(-0.3, 0.3)) / float(C.count)
		var len_ := R * float(C.len_k) * rng.randf_range(0.7, 1.0)
		var r0 := R * float(C.from_k)   # I3 cracks start outside the slammer so the body never hides them
		var d := Vector2(cos(a), sin(a))
		_decal(t0, int(C.ticks), f.a + d * (r0 + len_ * 0.5), Vector2(len_ * 0.5, maxf(float(C.w_wu), float(C.min_px) / ppw()) * 0.5), -a, col(String(C.col)), float(C.alpha), 4, 0.0, 0.0, "crack", 0.01, int(C.hold_ticks))
	var D: Dictionary = S.dust
	for k in int(D.amount):   # dust: soft-pool puffs (1 shared draw for every slam), ring emit, outward
		var a := TAU * (float(k) + rng.randf()) / float(D.amount)
		var dv := Vector2(cos(a), sin(a))
		_puff(t0, _ticks(float(D.life_s)), WorldMap.to3(f.a + dv * R * float(D.emit_k), 1.0), WorldMap.to3(dv * float(D.vel) / 60.0), [maxf(float(D.scale[0]) * 0.5, float(D.min_px) * 0.5 / ppw()), maxf(float(D.scale[1]) * 0.5, float(D.min_px) * 0.5 / ppw())], [col(String(D.col))], float(D.alpha), "dust", float(D.falloff))
	var Lf: Dictionary = S.leaf
	parts(e.root, WorldMap.to3(f.a, 2.0), int(Lf.amount), float(Lf.life_s), _ramp(Lf.cols), t0, [Lf.vel], float(Lf.gravity), 35.0, Vector3.UP, [1.0, 1.0], true, 0.0, 3)
	e.upd = func(age: int) -> void:
		var bt := int(G.bright_ticks)
		rg.visible = age < bt + int(G.fade_ticks)
		if age < bt: _slam_ring_a(rg, float(G.bright_under_a), float(G.bright_gold_a), t0 + age)
		else:
			var k := 1.0 - float(age - bt) / float(G.fade_ticks)
			_slam_ring_a(rg, float(G.under_a) * k, float(G.gold_a) * k, t0 + age)

# ---------- 5 Teleport ----------
func _teleport(f: Dictionary) -> void:
	var T: Dictionary = V.teleport
	var O: Dictionary = T.out; var I: Dictionary = T["in"]
	var pr := float(f.get("r", 7.0))
	var e := _event(f, int(T.life_ticks))
	var c := col(String(T.col))
	var cyl := CylinderMesh.new(); cyl.bottom_radius = pr; cyl.top_radius = pr * float(O.top_k); cyl.height = float(O.column_h); cyl.radial_segments = 12
	var col_n := mi(cyl, mat_a(c, float(O.alpha), 1), e.root, WorldMap.to3(f.a, float(O.column_h) * 0.5))
	var yd := float(V.ground_y.decal)
	var inr := ring(e.root, f.a, pr * float(O.ring_from_k), mat_ring(c, float(O.ring_thickness), 0.0, 1.0, -2), yd)
	inr.set_meta("lod", 1)
	parts(e.root, WorldMap.to3(f.a, 2.0), int(O.particles), float(O.particle_life_s), _ramp([O.particle_col, O.particle_col], 0.0), int(f.tick), [30.0, 50.0], 0.0, 20.0)
	var fl := ring(e.root, f.b, pr * float(I.flash_k), mat_ring(col(String(I.flash_col)), 1.0, 0.0, 1.0, -2), yd + 0.01)
	fl.set_meta("lod", 1)
	var outr := ring(e.root, f.b, pr * float(I.ring_to_k), mat_ring(c, float(I.thickness[0]), 0.0, 1.0, -2), yd)
	var mon: Array = _monkey_meshes(int(f.get("id", -1)))
	var ov := mat_a(col(String(T.monkey_flash_col)), 1.0, 4)
	for m in mon: m.material_overlay = ov
	e["cleanup"] = func() -> void:
		for m in mon:
			if is_instance_valid(m) and m.material_overlay == ov: m.material_overlay = null
	e.upd = func(age: int) -> void:
		var ft := int(T.monkey_flash_ticks)
		setp_m(ov, "alpha", clampf(1.0 - float(age) / float(ft), 0.0, 1.0))
		if age >= ft: e.cleanup.call()
		var g := int(O.grow_ticks)
		if age < g: col_n.scale = Vector3(1, maxf(0.01, float(age + 1) / g), 1)
		else:
			var k := float(age - g) / float(int(T.life_ticks) - g)
			col_n.scale = Vector3(maxf(0.01, 1.0 - k), 1, maxf(0.01, 1.0 - k))
		col_n.position.y = float(O.column_h) * 0.5 * col_n.scale.y
		inr.visible = age < int(O.ring_ticks)
		ring_r(inr, pr * lerpf(float(O.ring_from_k), float(O.ring_to_k), float(age) / float(O.ring_ticks)))
		fl.visible = age < int(I.flash_ticks)
		var k2 := clampf(float(age) / float(I.ring_ticks), 0.0, 1.0)
		outr.visible = age < int(I.ring_ticks)
		ring_r(outr, pr * lerpf(float(I.ring_from_k), float(I.ring_to_k), k2))
		setp(outr, "thickness", lerpf(float(I.thickness[0]), float(I.thickness[1]), k2)); setp(outr, "alpha", 1.0 - k2)

func _monkey_meshes(id: int) -> Array:   # A4.7: body meshes of the arriving monkey (outline sibling excluded)
	var a3 = get_parent()
	if a3 == null or not ("monkeys" in a3) or not a3.monkeys.has(id): return []
	var out := []
	for n in a3.monkeys[id].body.find_children("*", "MeshInstance3D", true, false):
		if not String(n.name).ends_with("_outline"): out.append(n)
	return out

# ---------- 3 Bananarang events ----------
func _banana_event(f: Dictionary) -> void:
	var B: Dictionary = V.bananarang
	var bounce: bool = f.kind == "bananarang_bounce"
	var E: Dictionary = B.bounce if bounce else B.hit
	var e := _event(f, maxi(int(E.ticks), 20))
	var at3 := WorldMap.to3(f.a, float(B.height_wu))
	var s := star(e.root, at3, float(E.star_r), col("fx_white"))
	if bounce: parts(e.root, at3, int(E.chips), 0.33, _ramp([E.chip_col, E.chip_col]), int(f.tick), [30.0, 50.0], -150.0, 60.0)
	else: parts(e.root, at3, int(E.sparks), 0.2, _ramp(["fx_bolt", "fx_bolt"], 0.0), int(f.tick), [60.0], 0.0, 180.0)
	e.upd = func(age: int) -> void: s.visible = age < int(E.ticks)

func _banana_catch(f: Dictionary) -> void:
	var C: Dictionary = V.bananarang.catch
	var e := _event(f, int(C.ring_ticks))
	var m := mat_ring(col(String(C.ring_col)), float(C.ring_thickness), 0.0, 1.0, 5)
	m.shader = sh_ring_nd
	m.set_shader_parameter("rim", col(String(C.rim_col))); m.set_shader_parameter("rim_px", float(C.rim_px))
	var rg := ring(e.root, f.a, float(C.r), m, float(V.ground_y.decal))
	e.upd = func(age: int) -> void: rg.visible = age < int(C.ring_ticks)

# ---------- 7 Mud ----------
func _sync_mud() -> void:
	var key := str(sim.spells.mud)
	if key == mud_key: return
	mud_key = key
	if mud_root: _kill(mud_root)
	mud_root = Node3D.new(); mud_root.name = "Mud"; add_child(mud_root)
	var M: Dictionary = V.mud
	var y := float(V.ground_y.mud)
	var lip := mat_ring(col(String(M.lip_col)), 1.0, 0.0, 1.0, -3)
	var fill := mat_ring(col(String(M.col)), 1.0, 0.0, 1.0, -2)
	setp_m(fill, "rim", col(String(M.col)))   # rim only on the lip pass (outer union edge)
	setp_m(lip, "rim", col(String(M.lip_col)))
	var sheen := mat_ring(col(String(M.sheen_col)), 1.0, 0.0, 1.0, -2)
	setp_m(sheen, "rim", col(String(M.sheen_col)))
	for patch in sim.spells.mud:
		for c in patch:
			ring(mud_root, c[0], float(c[1]) + float(M.lip_wu), lip, y - 0.005)
			ring(mud_root, c[0], float(c[1]), fill, y)
		for k in mini(int(M.sheen), patch.size()):
			var c2: Array = patch[k]
			var s := ring(mud_root, c2[0] + Vector2(0.3, -0.25) * float(c2[1]), float(c2[1]) * float(M.sheen_r_k), sheen, y + 0.005)
			s.scale = Vector3(1.6, 1, 1)
	log_lines.append("[vfx] mud patches=%d first=%s circles=%s" % [sim.spells.mud.size(), str(sim.spells.mud[0][0][0]) if sim.spells.mud.size() else "-", str(sim.spells.mud)])

func setp_m(m: ShaderMaterial, k: String, v) -> void: m.set_shader_parameter(k, v)

## Budget governor: the spec's per-effect counts add up past 40 draws when all 8 casters fire the same spell in the
## same tick (8 teleports alone = 40). Optional layers carry meta "lod" (1 tails/decals/secondary rings, 2 sparks and
## embers, 3 smoke/dust/leaves); while over budget the highest lod first is masked (layers = 0). Bodies,
## flashes, rings, ribbons and columns (no lod) are never dropped. Deterministic: only node order and the sim tick.
func _govern() -> void:
	var opt: Array = []
	var stack: Array = [self]
	while stack.size():
		var n: Node = stack.pop_back()
		if n == mud_root: continue
		if n is Node3D and tele.values().any(func(d): return d.root == n): continue   # A4.9 telegraphs never dropped
		if n is GeometryInstance3D and n.has_meta("lod") and int(n.get_meta("lod")) > 0:
			(n as GeometryInstance3D).layers = 1; opt.append(n)
		for ch in n.get_children(): stack.append(ch)
	var b := budget()
	if b.draws <= int(V.budget.max_draw_calls) and b.particles <= int(V.budget.max_particles): return
	opt.sort_custom(func(x, y): return int(x.get_meta("lod")) > int(y.get_meta("lod")))
	for n in opt:
		if not (n as Node3D).is_visible_in_tree(): continue
		(n as GeometryInstance3D).layers = 0
		b.draws -= 1
		if n is CPUParticles3D: b.particles -= (n as CPUParticles3D).amount
		if b.draws <= int(V.budget.max_draw_calls) and b.particles <= int(V.budget.max_particles): return

## Budget (spec: <= 40 FX draw calls, <= 400 live particles): visible geometry nodes and live particle amounts.
func budget_detail() -> Dictionary:
	var d := {}
	for e in events:
		for n in e.root.find_children("*", "GeometryInstance3D", true, false):
			if n.is_visible_in_tree() and n.layers != 0: d[e.key.split("|")[0]] = int(d.get(e.key.split("|")[0], 0)) + 1
	d["persistent"] = budget().draws - d.values().reduce(func(a, b): return a + b, 0)
	return d

func budget() -> Dictionary:
	var draws := 0; var particles := 0
	var stack: Array = [self]
	while stack.size():
		var n: Node = stack.pop_back()
		if n is Node3D and not (n as Node3D).visible: continue
		if n is GeometryInstance3D and (n as GeometryInstance3D).layers == 0: continue
		if n is CPUParticles3D:
			draws += 1; particles += (n as CPUParticles3D).amount
		elif n is GeometryInstance3D and n != mud_root:
			draws += 1
			if n.has_meta("dots"): particles += (n as MultiMeshInstance3D).multimesh.visible_instance_count
		for ch in n.get_children():
			if ch != mud_root: stack.append(ch)
	return {"draws": draws, "particles": particles + pool_particles}
