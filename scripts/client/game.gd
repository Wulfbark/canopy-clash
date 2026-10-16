extends Node2D
## Client entry (Gate 1 test build). P1 = WASD + mouse. P2 = deterministic moving dummy (G1-AC13).
## Flags (after --): --players=N  --dummy-seed=S  --no-dummy  --autoplay  --autoplay-obstacles  --tree-hp=MILLI  --log-edge  --log-ring  --hide-monkeys
##   --screenshot=PATH --shot-tick=N  --set-hp=id:milli,...  --place=id:x:y,...  --quit-after-ticks=N  --quit-after-round-end  --grayscale

var sim: Simulation
var view
var args := {}
var p1: PlayerState
var dummy: DummyDriver
var last_radius := -1.0
var view_rect := Rect2(0, 0, 640, 360)

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else true
	_bind_inputs()
	sim = Simulation.new()
	var n := clampi(int(args.get("players", 2)), 2, sim.rules.max_players)
	for sp in sim.spawn_points(n): sim.add_player(sp)
	sim.start_round(sim.spawn_points(n))
	p1 = sim.players[0]
	if not args.has("no-dummy"):
		dummy = DummyDriver.new(sim.rules, int(args.get("dummy-seed", sim.rules.dummy.default_seed)))
	if args.has("set-hp"):
		for e in String(args["set-hp"]).split(","):
			var q := e.split(":"); sim.players[int(q[0]) - 1].hp_milli = int(q[1])
	if args.has("tree-hp"):
		for o in sim.obstacles:
			if o.kind == "tree": o.hp_milli = int(args["tree-hp"])
	if args.has("place"):
		for e in String(args["place"]).split(","):
			var q := e.split(":"); sim.players[int(q[0]) - 1].pos = Vector2(float(q[1]), float(q[2]))
	sim.eliminated.connect(func(id, t): print("[sim] eliminated id=%d tick=%d" % [id, t]))
	view = $ArenaView
	view.sim = sim
	# Amendment G camera: static, centred on world (320,180); 720x405 fractional nearest only when 2R+20 > 360.
	var vs: Vector2i = sim.rules.view_size(n)
	# 405 is odd, so a view centred exactly on y=180 starts at y=-22.5; snap the top-left to whole WU
	# (camera centre 320,180.5) so logical pixels stay on the world grid. DEVIATIONS #25.
	view_rect = Rect2((sim.rules.center - Vector2(vs) / 2.0).floor(), Vector2(vs))
	$Camera2D.position = view_rect.get_center()
	view.view_rect = view_rect
	if vs != sim.rules.view_default:
		get_window().content_scale_size = vs
		get_window().content_scale_stretch = Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	for r in [$ArenaView/Platform, $Gray]:
		r.position = view_rect.position
		r.size = view_rect.size
	var pm := $ArenaView/Platform.material as ShaderMaterial
	pm.set_shader_parameter("view_size", view_rect.size)
	view.platform_origin = view_rect.position
	if args.has("grayscale"): $Gray.visible = true
	if args.has("hide-monkeys"): $ArenaView/Actors.visible = false  # AC8 measurement: platform layer only
	print("[client] players=%d start_radius=%.1f spawn_ring=%.1f camera=static(320,180) zoom=1 logical_view=%dx%d stretch=%s" % [n, sim.arena.radius, sim.rules.spawn_ring_radius(n), int(view_rect.size.x), int(view_rect.size.y), "fractional_nearest" if view_rect.size.x != 640 else "integer"])

func _bind_inputs() -> void:
	for pair in [["move_up", KEY_W], ["move_down", KEY_S], ["move_left", KEY_A], ["move_right", KEY_D]]:
		if not InputMap.has_action(pair[0]):
			InputMap.add_action(pair[0])
			var e := InputEventKey.new(); e.physical_keycode = pair[1]
			InputMap.action_add_event(pair[0], e)

func _autoplay_p1(t: int) -> Vector2:
	var s := t / 60.0
	if s < 0.5: return Vector2.ZERO
	if s < 1.7: return Vector2(-1, 0)          # walk into water
	if s < 2.9: return Vector2(1, 0)           # walk back out
	if p1.pos.distance_to(sim.rules.center) > 2.0: return sim.rules.center - p1.pos
	return Vector2.ZERO

## G1-AC18 walking-contact demo: walk up into the rock (blocked), slide off diagonally, then down into the tree.
func _autoplay_obstacles(t: int) -> Vector2:
	var s := t / 60.0
	var rk: Vector2 = sim.obstacles.filter(func(o): return o.kind == "rock")[0].pos
	var tr: Vector2 = sim.obstacles.filter(func(o): return o.kind == "tree")[0].pos
	var below_rock := rk + Vector2(0.5, 56.0)
	var above_tree := tr + Vector2(-0.5, -32.0)
	if s < 0.3: return Vector2.ZERO
	if s < 1.6: return (below_rock - p1.pos) if p1.pos.distance_to(below_rock) > 1.5 else Vector2.ZERO
	if s < 3.0: return Vector2(0, -1)        # into rock bottom: blocked, slides right (x offset 0.5)
	if s < 4.0: return Vector2(1, 1)
	if s < 5.2: return (above_tree - p1.pos) if p1.pos.distance_to(above_tree) > 1.5 else Vector2.ZERO
	if s < 6.6: return Vector2(0, 1)         # into tree top: blocked, slides left
	if s < 7.5: return Vector2(0, -1)
	return Vector2.ZERO

func _physics_process(_d: float) -> void:
	var mv := Vector2(Input.get_axis("move_left", "move_right"), Input.get_axis("move_up", "move_down"))
	var aim := get_global_mouse_position() - p1.pos
	if args.has("autoplay-obstacles"):
		mv = _autoplay_obstacles(sim.tick_n)
		aim = Vector2.from_angle(sim.tick_n / 60.0 * 1.3)
	elif args.has("autoplay"):
		mv = _autoplay_p1(sim.tick_n)
		aim = Vector2.from_angle(sim.tick_n / 60.0 * 1.3)
	var inputs := {1: {"move": mv, "aim": aim}}
	if dummy and sim.players.size() >= 2:
		var p2: PlayerState = sim.players[1]
		inputs[2] = {"move": dummy.input_for(p2, sim.tick_n, sim.arena.radius), "aim": p1.pos - p2.pos}
	var t := sim.tick_n
	var was_wet := p1.in_water
	sim.step(inputs)
	if p1.in_water != was_wet:
		print("[client] p1 water=%s tick=%d hp_milli=%d" % [p1.in_water, t, p1.hp_milli])
	if args.has("log-ring") and sim.tick_n % 30 == 0:
		print("[ring] tick=%d rule_radius=%.4f p1_sim=(%.4f,%.4f) p1_render=%s p1_hp_milli=%d aim_deg=%.3f" % [sim.tick_n, sim.arena.radius, p1.pos.x, p1.pos.y, p1.pos.round(), p1.hp_milli, rad_to_deg(p1.aim.angle())])
	if args.has("log-edge") and (sim.arena.radius != last_radius or sim.tick_n == 1):
		var r := sim.arena.radius
		last_radius = r
		await RenderingServer.frame_post_draw
		var m := _measure_edge(r)
		print("[edge] tick=%d server_radius=%.3f rays=360 worst_ray_gap=%.3f median_edge=%.3f min_ray=%.3f max_ray=%.3f platform_pixels=%d max_outside_gap=%.3f nonwater_beyond_r=%d water_inside_r-3=%d monkeys_hidden=%s" % [t, r, m[0], m[1], m[2], m[3], m[4], m[7], m[5], m[6], not $ArenaView/Actors.visible])
	if args.has("screenshot") and sim.tick_n == int(args.get("shot-tick", 30)):
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.save_png(String(args["screenshot"]))
		print("[shot] saved %s" % args["screenshot"])
	if args.has("quit-after-round-end") and sim.round_over and sim.tick_n >= sim.round_end_tick + 120:
		get_tree().quit()
	if args.has("quit-after-ticks") and sim.tick_n >= int(args["quit-after-ticks"]):
		get_tree().quit()

## G1-AC8 self-check (QA method): reads the rendered 640x360 frame, casts 360 rays (1 deg) from the centre,
## takes the outermost non-water pixel centre per ray, and judges the WORST ray. Also counts non-water
## pixels beyond r+0.5 and water pixels inside r-3. Returns [worst_ray_gap, median, min_ray, max_ray, platform_px, beyond, water_inside].
func _measure_edge(r: float) -> Array:
	var img := get_viewport().get_texture().get_image()
	var c := sim.rules.center
	var count := 0
	var beyond := 0
	var out_gap := 0.0
	var water_in := 0
	var W := img.get_width(); var H := img.get_height()
	var o := -get_viewport().get_canvas_transform().origin   # world position of the frame's top-left pixel corner
	for y in H:
		for x in W:
			var d := (o + Vector2(x + 0.5, y + 0.5)).distance_to(c)
			var w: bool = view.is_water_pixel(img.get_pixel(x, y))
			if not w:
				count += 1
				if d > r:
					beyond += 1
					out_gap = maxf(out_gap, d - r)
			elif d < r - 3.0:
				water_in += 1
	var found := []
	for k in 360:
		var dir := Vector2.from_angle(deg_to_rad(k))
		var edge := 0.0
		var d := sim.rules.start_radius(sim.players.size()) + 20.0
		while d >= 0.0:
			var px := (c + dir * d - o).floor()
			if px.x >= 0 and px.y >= 0 and px.x < W and px.y < H and not view.is_water_pixel(img.get_pixelv(Vector2i(px))):
				edge = (o + px + Vector2(0.5, 0.5)).distance_to(c)
				break
			d -= 0.25
		found.append(edge)
	found.sort()
	var worst := 0.0
	for e in found:
		if absf(e - r) > absf(worst): worst = e - r
	return [worst, (found[179] + found[180]) / 2.0, found[0], found[-1], count, beyond, water_in, out_gap]
