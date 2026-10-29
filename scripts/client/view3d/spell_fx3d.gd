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
var comet_mm: Array = []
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

## Bananarang blade (Addendum C4): angular crescent at size_k x hit radius (visual only), sharp tips,
## outer spikes in spike_col, tips in tip_col (vertex colours). pad > 0 = outline hull.
func _banana_mesh(R0: float, pad := 0.0) -> ArrayMesh:
	var B: Dictionary = V.bananarang
	var R := R0 * float(B.size_k)
	var n := int(B.segments); var arc := deg_to_rad(float(B.arc_deg))
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts := []
	for i in n + 1:
		var u := float(i) / n
		var a := -arc / 2.0 + arc * u
		var w := lerpf(float(B.tube_w[1]), float(B.tube_w[0]), 1.0 - absf(u * 2.0 - 1.0)) * float(B.size_k)
		pts.append([Vector3(cos(a), 0, sin(a)) * (R + pad), Vector3(cos(a), 0, sin(a)) * maxf(R - w - pad, 0.0), absf(u * 2.0 - 1.0) > 0.7, a])
	var tip_ext := pad * 3.0
	for i in n:
		var A_: Array = pts[i]; var Bq: Array = pts[i + 1]
		var c0: Color = col(String(B.tip_col)) if A_[2] and Bq[2] else col(String(B.col))
		for v in [A_[0], Bq[0], Bq[1], A_[0], Bq[1], A_[1]]: st.set_color(c0); st.add_vertex(v)
	for e in [0, n]:   # sharp tips pushed out along the tangent
		var P: Array = pts[e]; var a: float = P[3]
		var tdir := Vector3(-sin(a), 0, cos(a)) * (1.0 if e == n else -1.0)
		var tipv: Vector3 = (P[0] + P[1]) * 0.5 + tdir * (float(B.tip_wu) * float(B.size_k) + tip_ext)
		for v in [P[0], P[1], tipv]: st.set_color(col(String(B.tip_col))); st.add_vertex(v)
	var ns := int(B.spikes)
	for k in ns:   # outer spikes
		var u := (float(k) + 1.0) / float(ns + 1)
		var a := -arc / 2.0 + arc * u
		var o := Vector3(cos(a), 0, sin(a)); var t := Vector3(-sin(a), 0, cos(a))
		var hw := float(B.spike_half_w_wu) * float(B.size_k)
		for v in [o * (R + pad) - t * (hw + pad), o * (R + pad) + t * (hw + pad), o * (R + float(B.spike_wu) * float(B.size_k) + pad * 2.0)]:
			st.set_color(col(String(B.spike_col))); st.add_vertex(v)
	if pad == 0.0:   # white cutting edge on the inner curve
		for i in n:
			var A_: Array = pts[i]; var Bq: Array = pts[i + 1]
			var ew := float(B.edge_w) * float(B.size_k)
			var a1: Vector3 = A_[1]; var b1: Vector3 = Bq[1]
			var a2 := a1 + a1.normalized() * ew; var b2 := b1 + b1.normalized() * ew
			for v in [a1, b1, b2, a1, b2, a2]: st.set_color(col(String(B.edge_col))); st.add_vertex(v + Vector3(0, 0.02, 0))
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

# ---------- 1 Fireball ----------
func _fireball_impact(f: Dictionary, hit: bool) -> void:
	var I: Dictionary = V.fireball.impact
	var S: Dictionary = V.fireball.scorch
	var hr := float(sim.spells.A.fireball.hit_radius_wu)
	var h := float(V.fireball.height_wu)
	var at3 := WorldMap.to3(f.a, h)
	if not hit:
		var e0 := _event(f, _ticks(float(I.ember_life_s)))
		parts(e0.root, at3, int(I.fizzle_ember_amount), float(I.ember_life_s), _ramp(I.ember_ramp), int(f.tick), I.ember_vel, float(I.ember_gravity), 180.0, Vector3.UP, [I.ember_scale, I.ember_scale])
		return
	var e := _event(f, maxi(int(I.life_ticks), int(S.life_ticks)))
	var yd := float(V.ground_y.decal)
	var scorch := ring(e.root, f.a, float(S.r), mat_ring(col(String(S.col)), 1.0, 0.0, float(S.alpha), -2), yd)
	setp(scorch, "rim", col(String(S.rim_col))); scorch.set_meta("lod", 1)
	var R2 := float(I.ring_r_to)
	var flash := ring(e.root, f.a, R2, mat_ring(col(String(I.flash_col)), 1.0, 0.0, 1.0, -2), yd + 0.01)
	ring_r(flash, 2.0 * hr)
	var embers := parts(e.root, at3, int(I.ember_amount), float(I.ember_life_s), _ramp(I.ember_ramp), int(f.tick), I.ember_vel, float(I.ember_gravity), 180.0, Vector3.UP, [I.ember_scale, I.ember_scale])
	var smoke := parts(e.root, at3, int(I.smoke_amount), float(I.smoke_ticks) / 60.0, _ramp([I.smoke_col, I.smoke_col], 0.0), int(f.tick), [float(I.smoke_rise) * 60.0 / float(I.smoke_ticks)], 0.0, 20.0, Vector3.UP, [2.0 * float(I.smoke_r), 2.0 * float(I.smoke_r)], true, 0.0, 3)
	(smoke.color_ramp as Gradient).set_color(0, Color(col(String(I.smoke_col)), float(I.smoke_alpha)))
	e.upd = func(age: int) -> void:
		var fl := int(I.flash_ticks)
		if age < fl:
			setp(flash, "thickness", 1.0); setp(flash, "col", col(String(I.flash_col))); ring_r(flash, 2.0 * hr)
		elif age < fl + int(I.ring_ticks):
			var k := float(age - fl) / float(I.ring_ticks)
			setp(flash, "thickness", float(I.ring_thickness)); setp(flash, "col", col(String(I.ring_col)))
			ring_r(flash, lerpf(2.0 * hr, R2, k)); setp(flash, "alpha", 1.0 - k)
		else: flash.visible = false
		if age > int(I.life_ticks): embers.visible = false; smoke.visible = false
		var steps := int(S.fade_steps)
		setp(scorch, "dither", floor(float(age) / float(S.life_ticks) * steps) / steps)

## Fireball bodies are batched: hull, core, mid and shell are one MultiMesh each for every live fireball, and all
## projectile ground blobs share one MultiMesh, so 8 fireballs cost 4 + 1 + 8 tails draws (spec budget 40 total).
var fb_mm := {}      # part -> MultiMeshInstance3D
var blob_mm: MultiMeshInstance3D
func _batches() -> void:
	if blob_mm: return
	var B: Dictionary = V.fireball.body
	var cap := int(V.budget.max_projectiles)
	var parts_def := {"hull": [float(B.hull_r), mat_hull(col(String(B.hull_col)))], "core": [float(B.core_r), mat_op(col(String(B.core_col)))],
		"mid": [float(B.mid_r), mat_a(col(String(B.mid_col)), float(B.mid_alpha), 2)], "shell": [float(B.shell_r), mat_a(col(String(B.shell_col)), float(B.shell_alpha), 1)]}
	parts_def.core[1] = mat_a(col(String(B.core_col)), 1.0, 3)
	for k in parts_def:
		var sm := SphereMesh.new(); sm.radius = 1.0; sm.height = 2.0; sm.radial_segments = 12; sm.rings = 6
		fb_mm[k] = _mm(sm, parts_def[k][1], cap); fb_mm[k].set_meta("r", parts_def[k][0])
	var segs := (B.comet as Array).size()
	var li := 0
	for ly in B.comet_layers:   # C2 comet: one MultiMesh per depth layer, drawn hull -> outer -> mid -> core
		var sm2 := SphereMesh.new(); sm2.radius = 1.0; sm2.height = 2.0; sm2.radial_segments = 10; sm2.rings = 5
		var m2: Material = mat_hull(col(String(ly[0]))) if li == 0 else mat_a(col(String(ly[0])), 1.0, li)
		comet_mm.append(_mm(sm2, m2, cap * segs)); li += 1
	var pm := PlaneMesh.new(); pm.size = Vector2(2, 2)
	var bm := mat_ring(col(String(B.blob_col)), 1.0, 0.0, float(B.blob_alpha), -2)
	blob_mm = _mm(pm, bm, cap)

func _mm(mesh: Mesh, m: Material, cap: int) -> MultiMeshInstance3D:
	var n := MultiMeshInstance3D.new()
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = mesh; mm.instance_count = cap; mm.visible_instance_count = 0
	n.multimesh = mm; n.material_override = m
	_geo(n, self)
	return n

func _fireball_body(c: Dictionary) -> Dictionary:
	var B: Dictionary = V.fireball.body
	var h := float(V.fireball.height_wu)
	var root := Node3D.new(); add_child(root)
	var rmp := _ramp(B.tail_ramp); rmp.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	var tail := parts(self, WorldMap.to3(c.pos, h), int(B.tail_amount), float(B.tail_life_s), rmp, int(c.id), [0.0], 0.0, 0.0, Vector3.UP, B.tail_scale, false, float(B.tail_emit_r), 1)
	step_parts(tail, B.tail_steps)
	var sk := parts(self, WorldMap.to3(c.pos, h), int(B.streak_amount), float(B.streak_life_s), _ramp(B.streak_ramp), int(c.id) + 7, [0.0], 0.0, 0.0, Vector3.UP, B.streak_scale, false, 0.6, 1)
	step_parts(sk, B.streak_steps)
	return {"root": root, "kind": "fireball", "tail": tail, "streak": sk}

## A2 min-screen-size rule (display only): px per WU at the object from the live camera; 1.0 when there is none.
## A2 + Addendum B1 min-screen-size rule (display only): px/WU is the TOP-EDGE value for the whole view
## (viewport width / 640 x 0.73 = 1.46 at 1280x720), so the size holds anywhere on screen. 1.0 with no camera.
func min_scale(_at: Vector3, wu: float, min_px: float) -> float:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam == null: return 1.0
	var M: Dictionary = V.min_size
	var ppw := float(get_viewport().get_visible_rect().size.x) / float(M.view_wu) * float(M.top_edge_k)
	return clampf(min_px / (wu * ppw), 1.0, float(M.cap))

## B3: banana visual scale = max(x1.6, min-size on the on-screen long axis), capped at 2.5. Hit radius unchanged.
func banana_scale(min_px: float) -> float:
	var B: Dictionary = V.bananarang
	return minf(maxf(float(B.mesh_scale), min_scale(Vector3.ZERO, float(B.long_axis_wu) * float(B.foreshorten_k), min_px)), float(V.min_size.cap))

func _sync_batches(t: int) -> void:
	_batches()
	var B: Dictionary = V.fireball.body
	var h := float(V.fireball.height_wu)
	var n := 0; var nb := 0
	var fl := (t / int(B.flicker_ticks)) % 2 == 1
	var cap := int(V.budget.max_projectiles)
	for c in sim.spells.projectiles:
		if nb < cap:
			var br := float(B.blob_r) if c.kind == "fireball" else float(sim.spells.A.bananarang.hit_radius_wu)
			blob_mm.multimesh.set_instance_transform(nb, Transform3D(Basis().scaled(Vector3(br, 1, br)), WorldMap.to3(c.pos, float(V.ground_y.decal)))); nb += 1
		if c.kind != "fireball" or n >= cap: continue
		for k in fb_mm:
			var r: float = fb_mm[k].get_meta("r") * (float(B.flicker_scale) if fl and k == "shell" else 1.0) * min_scale(WorldMap.to3(c.pos, h), float(V.min_size.fireball_wu), float(V.min_size.projectile_px))
			fb_mm[k].multimesh.set_instance_transform(n, Transform3D(Basis().scaled(Vector3.ONE * r), WorldMap.to3(c.pos, h)))
		n += 1
	for k in fb_mm:
		fb_mm[k].multimesh.visible_instance_count = n; fb_mm[k].visible = n > 0
	var ci := 0
	var segs: Array = B.comet
	for c in sim.spells.projectiles:
		if c.kind != "fireball" or ci >= cap * segs.size(): continue
		var ms := min_scale(Vector3.ZERO, float(V.min_size.fireball_wu), float(V.min_size.projectile_px))
		var d: Vector2 = c.dir
		for sg in segs.size():
			var at := WorldMap.to3(c.pos - d * float(segs[sg][0]) * float(B.shell_r) * ms, h)
			for li in comet_mm.size():
				var lk := float(B.comet_layers[li][1])
				if li == comet_mm.size() - 1 and sg >= int(B.comet_white_from): lk = 0.0   # D1: no white core in the tail
				if li == comet_mm.size() - 2 and sg >= int(B.comet_bolt_until): lk = 0.0
				var r := float(segs[sg][1]) * float(B.shell_r) * ms * lk
				comet_mm[li].multimesh.set_instance_transform(ci, Transform3D(Basis().scaled(Vector3.ONE * maxf(r, 0.001)), at))
			ci += 1
	for m in comet_mm:
		m.multimesh.visible_instance_count = ci; m.visible = ci > 0
	blob_mm.multimesh.visible_instance_count = nb; blob_mm.visible = nb > 0

# ---------- 3 Bananarang body ----------
func _banana_body(c: Dictionary) -> Dictionary:
	var B: Dictionary = V.bananarang
	var hr := float(sim.spells.A.bananarang.hit_radius_wu)
	var root := Node3D.new(); add_child(root)
	var spin := Node3D.new(); spin.position.y = float(B.height_wu); spin.rotation.x = deg_to_rad(float(B.tilt_deg)); root.add_child(spin)
	spin.scale = Vector3.ONE * float(B.mesh_scale)
	var hull := mi(_banana_mesh(hr, float(B.hull_wu)), mat_a(col(String(B.hull_col)), 1.0, 0), spin, Vector3(0, -0.05, 0))
	mi(_banana_mesh(hr), mat_a(Color.WHITE, 1.0, 1, true), spin)
	var tr := parts(self, WorldMap.to3(c.pos, float(B.height_wu)), int(B.streak_amount), float(B.streak_life_s), _ramp(B.streak_ramp), int(c.id), [0.0], 0.0, 0.0, Vector3.UP, B.streak_scale, false, hr * float(B.size_k), 1)
	step_parts(tr, [[0.0, float(B.streak_scale[0])], [0.5, float(B.streak_scale[1])]])
	var chev := MultiMeshInstance3D.new()
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D
	var cm := _star_mesh(float(B.chevron_wu) / 2.0)
	mm.mesh = cm; mm.instance_count = int(B.chevrons)
	chev.multimesh = mm; chev.material_override = mat_a(col(String(B.chevron_col)), 1.0, 1, false, true)
	_geo(chev, root); chev.visible = false
	return {"root": root, "kind": "bananarang", "spin": spin, "trail": tr, "chev": chev, "hull": hull}

func _sync_projectiles(t: int) -> void:
	_sync_batches(t)
	var live := {}
	for c in sim.spells.projectiles:
		live[c.id] = true
		if not proj.has(c.id): proj[c.id] = _fireball_body(c) if c.kind == "fireball" else _banana_body(c)
		var v: Dictionary = proj[c.id]
		v.root.position = WorldMap.to3(c.pos)
		if v.kind == "fireball":
			v.tail.position = WorldMap.to3(c.pos, float(V.fireball.height_wu)); v.streak.position = v.tail.position
		else:
			var B2: Dictionary = V.bananarang
			v.spin.scale = Vector3.ONE * banana_scale(float(V.min_size.projectile_px))
			v.spin.rotation.y = float((int(c.age) / int(B2.spin_step_ticks)) % int(B2.spin_steps)) * TAU / float(B2.spin_steps)
			v.trail.position = WorldMap.to3(c.pos, float(B2.height_wu))
			var back: bool = c.leg != "out"
			v.trail.emitting = not back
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
			_kill(proj[id].get("tail", proj[id].get("trail")))
			if proj[id].has("streak"): _kill(proj[id].streak)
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
			var T2: Dictionary = V.canopy_slam.telegraph
			var R := float(sim.spells.A.canopy_slam.blast_radius_mult) * (2.0 * float(p.r) + float(sim.spells.A.canopy_slam.reach_plus_wu))
			var rg := ring(root, Vector2.ZERO, R * float(T2.r_from_k), mat_ring(col(String(T2.col)), float(T2.thickness), float(T2.dashes), 0.0, -2), float(V.ground_y.decal))
			setp(rg, "rim", col(String(T2.rim_col))); setp(rg, "rim_px", float(T2.rim_px)); setp(rg, "alpha", 1.0)
			d.upd = func(q, t: int) -> void:
				var dl := int(sim.spells.A.canopy_slam.cast_delay_ticks)
				var k := clampf(1.0 - float(int(q.crouch_end) - t) / float(dl), 0.0, 1.0)
				root.position = WorldMap.to3(q.pos)
				ring_r(rg, R * lerpf(float(T2.r_from_k), 1.0, k)); setp(rg, "alpha", float(T2.alpha_to))
	return d

# ---------- 2 Lightning ----------
func _ribbon(pts: Array, w: float, cam_fwd: Vector3) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in pts.size():
		var a: Vector3 = pts[maxi(0, i - 1)]; var b: Vector3 = pts[mini(pts.size() - 1, i + 1)]
		var side := (b - a).cross(cam_fwd).normalized() * w * 0.5
		st.add_vertex(pts[i] + side); st.add_vertex(pts[i] - side)
	return st.commit()

## C3 ribbons for several polylines in one mesh (one draw per layer).
func _ribbons(lines: Array, ws: Array, cam_fwd: Vector3) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for li in lines.size():
		var pts: Array = lines[li]; var w := float(ws[li])
		for i in pts.size() - 1:
			var a: Vector3 = pts[i]; var b: Vector3 = pts[i + 1]
			var sd := (b - a).cross(cam_fwd).normalized() * w * 0.5
			for v in [a + sd, b + sd, b - sd, a + sd, b - sd, a - sd]: st.add_vertex(v)
		for i in range(1, pts.size() - 1):   # joint caps so zig-zag corners stay solid
			var c: Vector3 = pts[i]; var r := w * 0.5
			var u := cam_fwd.cross(Vector3.RIGHT).normalized() * r; var vv := cam_fwd.cross(u).normalized() * r
			for v in [c - u - vv, c + u - vv, c + u + vv, c - u - vv, c + u + vv, c - u + vv]: st.add_vertex(v)
	return st.commit()

## C3 forks: short jagged branches from interior vertices of the main bolt (deterministic from seed).
func _forks(pts3: Array, a: Vector2, b: Vector2, seed_: int) -> Array:
	var L: Dictionary = V.lightning
	var out := []
	var n := pts3.size() - 1
	if n < 2: return out
	var rng := RandomNumberGenerator.new(); rng.seed = seed_ * 7919 + 13
	var dir := (b - a).normalized() if a.distance_to(b) > 1e-6 else Vector2.RIGHT
	for k in int(L.forks):
		var vi := 1 + int(floor(float(k + 1) * float(n - 1) / float(int(L.forks) + 1)))
		var p0: Vector3 = pts3[clampi(vi, 1, n - 1)]
		var sgn := 1.0 if k % 2 == 0 else -1.0
		var fd := dir.rotated(deg_to_rad(float(L.fork_angle_deg)) * sgn)
		var len_ := rng.randf_range(float(L.fork_len_wu[0]), float(L.fork_len_wu[1]))
		var side := Vector2(-fd.y, fd.x)
		var line := [p0]
		var m := int(L.fork_segments)
		var s2 := Vector2(p0.x, p0.z)
		for i in range(1, m + 1):
			var q := s2 + fd * len_ * float(i) / m
			if i < m: q += side * float(L.fork_jitter_wu) * (1.0 if (i + seed_) % 2 == 1 else -1.0)
			line.append(WorldMap.to3(q, float(L.height_wu)))
		out.append(line)
	return out

func _bolt_pts(a: Vector2, b: Vector2, seed_: int) -> Array:
	var L: Dictionary = V.lightning
	var n := clampi(int(ceil(a.distance_to(b) / float(L.seg_wu))), 1, int(L.max_segments))
	var j := float(L.jitter_wu)
	var dir := (b - a).normalized() if a.distance_to(b) > 1e-6 else Vector2.RIGHT
	var side := Vector2(-dir.y, dir.x)
	var out := []
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		if i > 0 and i < n: p += side * j * (1.0 if (i + seed_) % 2 == 1 else -1.0)   # B7 full +-j WU, re-jitter flips phase
		out.append(WorldMap.to3(p, float(L.height_wu)))
	return out

func _cam_fwd() -> Vector3:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	return -cam.global_transform.basis.z if cam else Vector3(0, -0.83, -0.56)

func _lightning(f: Dictionary) -> void:
	var L: Dictionary = V.lightning
	var I: Dictionary = L.impact
	var life := maxi(int(L.life_ticks), int(I.scorch_ticks) if f.get("hit", false) else 0)
	var e := _event(f, life)
	var outer := mi(ArrayMesh.new(), mat_a(col(String(L.outer_col)), 1.0, -2), e.root)
	outer.set_meta("lod", 1)
	var glow := mi(ArrayMesh.new(), mat_a(col(String(L.glow_col)), float(L.glow_alpha), -1), e.root)
	glow.set_meta("lod", 1)
	var under := mi(ArrayMesh.new(), mat_a(col(String(L.under_col)), 1.0, 0), e.root)
	var core := mi(ArrayMesh.new(), mat_a(col(String(L.core_col)), 1.0, 2), e.root)
	var cs := star(e.root, WorldMap.to3(f.a + (f.b - f.a).normalized() * 3.0, float(L.height_wu)), float(L.caster_star_r), col("fx_white"))
	var hit_nodes := []
	var sc: MeshInstance3D = null
	if f.get("hit", false):
		var at3 := WorldMap.to3(f.b, float(L.height_wu))
		var stn := star_rim(e.root, at3, float(I.star_r), col("fx_white"), col(String(I.star_rim_col)), float(I.star_rim_k))
		var spk := parts(e.root, at3, int(I.spark_amount), float(I.spark_life_s), _ramp([I.spark_col, I.spark_col], 0.0), int(f.tick), [I.spark_vel], 0.0, 180.0)
		hit_nodes = [stn, spk]
		sc = ring(e.root, f.b, float(I.scorch_r), mat_ring(col(String(I.scorch_col)), 1.0, 0.0, float(I.scorch_alpha), -2), float(V.ground_y.decal))
		sc.set_meta("lod", 2)
	e.upd = func(age: int) -> void:
		if age < int(L.life_ticks):
			var pts := _bolt_pts(f.a, f.b, int(f.tick) + (1 if age >= int(L.rejitter_tick) else 0))
			var k := 0.0 if age < int(L.full_ticks) else float(age - int(L.full_ticks) + 1) / float(int(L.life_ticks) - int(L.full_ticks))
			var fwd := _cam_fwd()
			var sd := int(f.tick) + (1 if age >= int(L.rejitter_tick) else 0)
			var lines := [pts] + _forks(pts, f.a, f.b, sd)
			var pulse := float(L.glow_pulse[mini(age, (L.glow_pulse as Array).size() - 1)])
			var cw := lerpf(float(L.core_w[0]), float(L.core_w[1]), k) if age % 2 == 0 else float(L.core_flicker_w)   # flickering core
			var wl := func(w: float) -> Array:
				var o := [w]
				for _i in lines.size() - 1: o.append(w * float(L.fork_w_k))
				return o
			core.mesh = _ribbons(lines, wl.call(cw), fwd)
			under.mesh = _ribbons(lines, wl.call(float(L.under_w)), fwd)
			glow.mesh = _ribbons(lines, wl.call(float(L.glow_w) * pulse), fwd)
			outer.mesh = _ribbons(lines, wl.call(float(L.outer_w) * pulse), fwd)
		else: core.visible = false; glow.visible = false; under.visible = false; outer.visible = false
		cs.visible = age < int(L.caster_star_ticks)
		if hit_nodes.size(): hit_nodes[0].visible = age < int(I.star_ticks)
		if sc: setp(sc, "alpha", float(I.scorch_alpha) * (1.0 - float(age) / float(I.scorch_ticks)))

# ---------- 6 Fireball Bomb ----------
func _bomb(f: Dictionary) -> void:
	var B: Dictionary = V.fireball_bomb
	var R := float(f.r)
	var e := _event(f, int(B.scorch_ticks))
	var yd := float(V.ground_y.decal)
	var scorch := ring(e.root, f.a, float(B.scorch_r), mat_ring(col(String(B.scorch_col)), 1.0, 0.0, 1.0, -2), yd)
	setp(scorch, "rim", col(String(B.scorch_rim_col))); scorch.set_meta("lod", 1)
	var disk := ring(e.root, f.a, R, mat_ring(col("fx_white"), 1.0, 0.0, float(B.flash_alpha), -2), yd + 0.01)
	var wave := ring(e.root, f.a, R, mat_ring(col(String(B.ring_col)), float(B.ring_thickness), 0.0, 1.0, -2), yd + 0.02)
	var h := float(V.fireball.height_wu)
	var pop := sphere(1.0, mat_a(col(String(B.pop_col)), 1.0, 1), e.root, WorldMap.to3(f.a, h))
	var emb := parts(e.root, WorldMap.to3(f.a, h), int(B.ember_amount), float(B.ember_life_s), _ramp(B.ember_ramp), int(f.tick), B.ember_vel, float(B.ember_gravity), 90.0, Vector3.UP, [B.ember_scale, B.ember_scale])
	var smk := parts(e.root, WorldMap.to3(f.a, h), int(B.smoke_amount), float(B.smoke_life_s), _ramp([B.smoke_col, B.smoke_col], 0.0), int(f.tick), [float(B.smoke_rise) / float(B.smoke_life_s)], 0.0, 30.0, Vector3.UP, B.smoke_scale, true, 0.0, 3)
	(smk.color_ramp as Gradient).set_color(0, Color(col(String(B.smoke_col)), float(B.smoke_alpha)))
	e.upd = func(age: int) -> void:
		var life := int(B.life_ticks)
		disk.visible = age <= int(B.flash_bolt_ticks)
		setp(disk, "col", col("fx_white") if age <= int(B.flash_white_ticks) else col("fx_bolt"))
		pop.visible = age < int(B.pop_ticks)
		pop.scale = Vector3.ONE * lerpf(float(B.pop_r[0]), float(B.pop_r[1]), float(age) / float(B.pop_ticks))
		setp(pop, "alpha", 1.0 - float(age) / float(B.pop_ticks))
		wave.visible = age <= life
		if age < int(B.ring_ticks): ring_r(wave, lerpf(float(B.ring_r_from), R, float(age) / float(B.ring_ticks))); setp(wave, "dashes", 0.0)
		else:
			ring_r(wave, R); setp(wave, "dashes", float(B.ring_dashes))
			setp(wave, "alpha", 1.0 - float(age - int(B.ring_ticks)) / float(life - int(B.ring_ticks)))
		if age > life: emb.visible = false; smk.visible = false
		var steps := int(B.scorch_fade_steps)
		setp(scorch, "dither", floor(float(age) / float(B.scorch_ticks) * steps) / steps)

# ---------- 4 Canopy Slam ----------
func _slam(f: Dictionary) -> void:
	var B: Dictionary = V.canopy_slam.blast
	var R := float(f.r)
	var life := maxi(int(B.life_ticks), _ticks(float(B.leaf_life_s)))
	var e := _event(f, life)
	var yd := float(V.ground_y.decal)
	var wave := ring(e.root, f.a, R, mat_ring(col(String(B.col)), 1.0, 0.0, 1.0, -2), yd + 0.01)
	var mmi := MultiMeshInstance3D.new()
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D
	var pm := PlaneMesh.new(); pm.size = Vector2(float(B.spoke_w), R * float(B.spoke_len_k))
	mm.mesh = pm; mm.instance_count = int(B.spokes)
	for k in int(B.spokes):
		var a := TAU * k / float(B.spokes)
		var bas := Basis(Vector3.UP, a)
		mm.set_instance_transform(k, Transform3D(bas, WorldMap.to3(f.a, yd) + bas * Vector3(0, 0, R * float(B.spoke_len_k) * 0.5)))
	mmi.multimesh = mm; mmi.material_override = mat_ring(col(String(B.spoke_col)), 1.0, 0.0, 1.0, int(B.spoke_prio))
	(mmi.material_override as ShaderMaterial).set_shader_parameter("r_outer", 1.5)   # spokes are bars, not disks
	_geo(mmi, e.root)
	mmi.set_meta("lod", 1)
	var dust := parts(e.root, WorldMap.to3(f.a, 1.0), int(B.dust_amount), float(B.dust_life_s), _ramp(B.dust_ramp), int(f.tick), [B.dust_vel], 0.0, 90.0, Vector3(1, 0, 0), B.dust_scale, true, 0.0, 3)
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING; dust.emission_ring_axis = Vector3.UP
	dust.emission_ring_radius = R * float(B.dust_emit_k); dust.emission_ring_inner_radius = R * float(B.dust_emit_k) * 0.9; dust.emission_ring_height = 0.0
	dust.flatness = 1.0; (dust.color_ramp as Gradient).interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	parts(e.root, WorldMap.to3(f.a, 2.0), int(B.leaf_amount), float(B.leaf_life_s), _ramp([B.leaf_col, B.leaf_col]), int(f.tick), [B.leaf_vel], float(B.leaf_gravity), 35.0, Vector3.UP, [1.0, 1.0], true, 0.0, 3)
	e.upd = func(age: int) -> void:
		var L := int(B.life_ticks)
		wave.visible = age <= L; mmi.visible = age <= L
		if age < int(B.fill_ticks):
			ring_r(wave, R * float(B.start_k)); setp(wave, "thickness", 1.0)
		else:
			var k := float(age - int(B.fill_ticks)) / float(L - int(B.fill_ticks))
			ring_r(wave, R * lerpf(float(B.start_k), 1.0, minf(k * 2.0, 1.0)))
			var th := 1.0
			for st_ in B.thickness_steps: if age >= int(st_[0]): th = float(st_[1])   # D4 stepped, opaque
			setp(wave, "thickness", th)
			setp(wave, "dashes", float(B.dashes) if age >= int(B.dash_from_tick) else 0.0)
		setp(wave, "alpha", 1.0); setp(mmi, "alpha", 1.0)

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
	var s := star(e.root, at3, float(E.star_r), col("fx_white")) if bounce else star_rim(e.root, at3, float(E.star_r), col("fx_white"), col("outline"), float(E.rim_k))
	if bounce: parts(e.root, at3, int(E.chips), 0.33, _ramp([E.chip_col, E.chip_col]), int(f.tick), [30.0, 50.0], -150.0, 60.0)
	else: step_parts(parts(e.root, at3, int(E.sparks), 0.2, _ramp(["fx_white", "fx_bolt"]), int(f.tick), [E.spark_vel], 0.0, 180.0), [[0.0, 1.6], [0.5, 0.8]])
	e.upd = func(age: int) -> void: s.visible = age < int(E.ticks)

func _banana_catch(f: Dictionary) -> void:
	var C: Dictionary = V.bananarang.catch
	var e := _event(f, int(C.ring_ticks))
	var m := mat_ring(col(String(C.ring_col)), float(C.ring_thickness), 0.0, 1.0, 5)
	m.shader = sh_ring_nd
	m.set_shader_parameter("rim", col(String(C.rim_col))); m.set_shader_parameter("rim_px", float(C.rim_px))
	var rg := ring(e.root, f.a, float(C.r), m, float(V.ground_y.decal))
	var at3 := WorldMap.to3(f.a, float(V.bananarang.height_wu))
	var cst := star_rim(e.root, at3, float(C.star_r), col("fx_white"), col("outline"), 1.3)
	step_parts(parts(e.root, at3, int(C.sparks), 0.16, _ramp(["fx_white", "fx_bolt"]), int(f.tick), [50.0], 0.0, 180.0), [[0.0, 1.4], [0.5, 0.7]])
	e.upd = func(age: int) -> void: rg.visible = age < int(C.ring_ticks); cst.visible = age < int(C.shrink_ticks)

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
	log_lines.append("[vfx] mud patches=%d first=%s" % [sim.spells.mud.size(), str(sim.spells.mud[0][0][0]) if sim.spells.mud.size() else "-"])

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
		elif n is GeometryInstance3D and n != mud_root: draws += 1
		for ch in n.get_children():
			if ch != mud_root: stack.append(ch)
	return {"draws": draws, "particles": particles}
