extends Node2D
## Client entry (Gate 1 test build, Amendments K + L).
## Flow: select load screen (arena loads behind it) -> 180-tick frozen countdown -> round (tick 0 after the countdown).
## P1 = human: LMB card + LOCK to pick; in the round RMB = move order (A*), S = stop, G/D/E/R/F = hotkeys with no
## effect in Gate 1, arrows / edge-scroll = camera pan. P2 = G1-AC13 test monkey (move orders, seeded); P3+ idle.
## Fixture flags (after --): --players=N --dummy-seed=S --no-dummy --select-seed=S
##   --pick=CID [--pick-tick=N]        human highlights + locks CID on select tick N (default 30)
##   --fixture-layout (inject D/C fixed layout)  --match-seed=S (fixed layout seed)
##   --fixture-picks=a,b,...           proof fixture: human locks a at --pick-tick, other slots forced to b,... (DEVIATIONS)
##   --autoplay  --autoplay-obstacles  --cam=x:y (park camera centre)  --log-edge  --log-ring  --log-arrows
##   --screenshot=PATH --shot-tick=N (round tick; --shot-select-tick=N select screen; --shot-global-tick=N countdown) --quit-after-shot
##   --set-hp=id:hp,...  --place=id:x:y,...  --place-near=id:rock|tree:dx:dy,...  --tree-hp=HP  --quit-after-ticks=N  --quit-after-round-end  --grayscale

var rules: GameRules
var sim: Simulation
var ss: SelectServer
var view
var sel
var cam: CameraRig
var args := {}
var n := 2
var p1: PlayerState
var dummy: DummyDriver
var phase := "select"
var sel_tick := 0
var pending := {}
var last_radius := -1.0
var view_rect := Rect2(0, 0, 640, 360)
var edge_vp: SubViewport
var edge_rect: ColorRect

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else true
	FixtureGuard.release_strip(args, OS.is_debug_build())   # QA 939394e: release builds ignore every fixture/proof flag
	rules = GameRules.new()
	var fx := FixtureGuard.found(args)
	if not fx.is_empty(): print("[fixture] proof fixture flags in use: %s" % str(fx))   # PM #35: every proof logs it
	Controls.bind(rules)
	n = clampi(int(args.get("players", 2)), 2, rules.max_players)
	# K: the select screen is the load screen; the arena (sim, art, platform) loads behind it.
	sim = Simulation.new(rules)
	if args.has("shot-range"): Engine.max_physics_steps_per_frame = 1   # fixture: exactly one tick per rendered frame
	# AMEND-N G1-AC40: live = random layout per round (server seed); fixtures inject the D/C layout or fix the seed
	sim.layout_mode = "injected" if args.has("fixture-layout") else "random"
	sim.match_seed = int(args["match-seed"]) if args.has("match-seed") else randi()
	if sim.layout_mode == "random": print("[client] layout random per round match_seed=%d%s" % [sim.match_seed, " (fixture seed)" if args.has("match-seed") else ""])
	else: print("[fixture] fixture-injected layout (D/C fixed positions) in use")
	view = $ArenaView
	sel = $Select
	sel.rules = rules
	ss = SelectServer.new(rules, 1, n - 1, int(args.get("select-seed", -1)))
	sel.ss = ss
	ss.started.connect(_on_select_done)
	view.visible = false
	$Camera2D.position = Vector2(rules.view_default) / 2.0
	print("[client] select screen open global_tick=0 players=%d (1 human, %d test monkeys)" % [n, n - 1])
	print("[client] arena loaded behind select screen at global_tick=0 (rules, art, platform shader)")

func _on_select_done(t: int) -> void:
	var picks := ss.picks()
	if args.has("fixture-picks"):
		var fp := String(args["fixture-picks"]).split(",")
		for i in range(1, mini(fp.size(), n)):
			picks[i] = fp[i]
		print("[fixture] picks forced to %s (proof fixture, DEVIATIONS)" % str(picks))
	var sp := sim.spawn_points(n)
	for i in n: sim.add_player(sp[i], picks[i])
	sim.start_round(sp)
	sim.begin_countdown()
	p1 = sim.players[0]
	if not args.has("no-dummy"):
		dummy = DummyDriver.new(rules, int(args.get("dummy-seed", rules.dummy.default_seed)))
	if args.has("set-hp"):
		for e in String(args["set-hp"]).split(","):
			var q := e.split(":"); sim.players[int(q[0]) - 1].hp = float(q[1])
	if args.has("tree-hp"):
		for o in sim.obstacles:
			if o.kind == "tree": o.hp = float(args["tree-hp"])
	if args.has("place"):
		for e in String(args["place"]).split(","):
			var q := e.split(":"); sim.players[int(q[0]) - 1].pos = Vector2(float(q[1]), float(q[2]))
	if args.has("place-near"):   # id:kind:dx:dy, relative to the first obstacle of that kind
		for e in String(args["place-near"]).split(","):
			var q := e.split(":")
			var ob: Array = sim.obstacles.filter(func(o): return o.kind == q[1])
			sim.players[int(q[0]) - 1].pos = ob[0].pos + Vector2(float(q[2]), float(q[3]))
	sim.eliminated.connect(func(id, tk): print("[sim] eliminated id=%d tick=%d" % [id, tk]))
	view.sim = sim
	view.arrow_inset = float(rules.cam.arrow_inset_px)
	view.layout_platform()
	cam = CameraRig.new(rules, n)
	cam.start_on(p1.pos)
	if args.has("cam"):
		var q := String(args["cam"]).split(":"); cam.start_on(Vector2(float(q[0]), float(q[1])))   # clamped to R+24
	_apply_camera()
	view.visible = true
	sel.visible = false
	phase = "countdown"
	print("[client] select screen closed select_tick=%d global_tick=%d picks=%s countdown_ticks=%d" % [t, sim.global_tick, str(picks), rules.countdown_ticks])
	print("[client] players=%d start_radius=%.1f spawn_ring=%.1f camera=pan start_on_own_monkey=(%.1f,%.1f) logical_view=%dx%d integer_scale" % [n, sim.arena.radius, rules.spawn_ring_radius(n), cam.centre.x, cam.centre.y, rules.view_default.x, rules.view_default.y])
	if args.has("grayscale"): $Gray.visible = true
	if args.has("log-edge"): _make_edge_viewport()

func _apply_camera() -> void:
	view_rect = cam.view_rect()
	$Camera2D.position = view_rect.get_center()
	view.view_rect = view_rect
	$Gray.position = view_rect.position

func _logical_mouse() -> Vector2:
	return get_viewport().get_mouse_position()

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed:
		if phase == "select" and e.button_index == MOUSE_BUTTON_LEFT:
			var h: Array = sel.hit(_logical_mouse())
			if h.size() and h[0] == "card": pending["sel_highlight"] = h[1]
			elif h.size() and h[0] == "lock": pending["sel_lock"] = true
		elif phase == "round" and e.button_index == MOUSE_BUTTON_RIGHT:
			pending["order"] = get_global_mouse_position()
	elif e is InputEventKey and e.pressed and not e.echo and phase != "select":
		for a in Controls.actions_for_key(e.physical_keycode):
			if String(a).begins_with("hotkey_"):
				print("[client] hotkey %s pressed: no effect in Gate 1 (abilities are Gate 2/3)" % String(a).trim_prefix("hotkey_"))

func _physics_process(_d: float) -> void:
	if phase == "select": _select_tick()
	else: _round_tick()

func _select_tick() -> void:
	sel_tick += 1
	var pk = args.get("pick", null)
	if args.has("fixture-picks"): pk = String(args["fixture-picks"]).split(",")[0]
	if pk != null and ss.tick == int(args.get("pick-tick", 30)):
		pending["sel_highlight"] = String(pk); pending["sel_lock"] = true
	if pending.has("sel_highlight"): ss.highlight(1, pending["sel_highlight"])
	if pending.has("sel_lock"): ss.lock(1)
	pending = {}
	if args.has("screenshot") and args.has("shot-select-tick") and ss.tick == int(args["shot-select-tick"]):
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(String(args["screenshot"]))
		print("[shot] saved %s" % args["screenshot"])
		if args.has("quit-after-shot"): get_tree().quit()
	if not ss.done: ss.step()

func _autoplay_p1(t: int) -> Dictionary:
	# RMB-equivalent orders through the same command path: walk into the water, back out, home.
	var c := rules.center
	var r0 := rules.start_radius(n)
	if t == 30: return {"order": c + Vector2(-(r0 + 20.0), 0)}
	if t == 150: return {"order": p1.pos + Vector2(60, 0)}
	if t == 260: return {"order": c + Vector2(-40, 0)}
	return {}

## G1-AC18 walking-contact demo: order to below the rock, then fixture direct walk up into it (blocked, slides on the
## 0.5 WU offset), order to above the tree, fixture walk down into it. Direct walk = the D AC18-20 fixture path.
var ob_state := 0
var ob_t0 := 0
func _autoplay_obstacles(t: int) -> Dictionary:
	var rk: Vector2 = sim.obstacles.filter(func(o): return o.kind == "rock")[0].pos
	var tr: Vector2 = sim.obstacles.filter(func(o): return o.kind == "tree")[0].pos
	var hold := 90
	match ob_state:
		0:
			if t >= 18: ob_state = 1; return {"order": rk + Vector2(0.5, 40.0)}
		1:
			if not p1.order_active: ob_state = 2; ob_t0 = t; return {"walk_dir": Vector2(0, -1)}
		2:
			if t - ob_t0 >= hold: ob_state = 3; return {"walk_dir": Vector2.ZERO, "order": tr + Vector2(-0.5, -32.0)}
		3:
			if not p1.order_active: ob_state = 4; ob_t0 = t; return {"walk_dir": Vector2(0, 1)}
		4:
			if t - ob_t0 >= hold: ob_state = 5; return {"walk_dir": Vector2.ZERO, "order": sim.rules.center + Vector2(0, -60)}
	return {}

func _round_tick() -> void:
	var counting := sim.countdown_left > 0
	var cmd := {}
	if not counting:
		if pending.has("order"):
			cmd["order"] = pending["order"]
			view.show_move_marker(pending["order"])
		if Input.is_action_just_pressed("stop"): cmd["stop"] = true
		if args.has("autoplay"): cmd.merge(_autoplay_p1(sim.tick_n), true)
		if args.has("autoplay-obstacles"): cmd.merge(_autoplay_obstacles(sim.tick_n), true)
		if cmd.has("order") and not pending.has("order"): view.show_move_marker(cmd["order"])
	pending = {}
	var inputs := {}
	if not cmd.is_empty(): inputs[1] = cmd
	if dummy and not counting:
		var p2: PlayerState = sim.players[1]
		var dc := dummy.command_for(p2, sim.tick_n, sim.arena.radius)
		if not dc.is_empty(): inputs[2] = dc
	# camera (client only): arrows + edge-scroll, never while unfocused
	var arrows := Vector2(Input.get_axis("cam_left", "cam_right"), Input.get_axis("cam_up", "cam_down"))
	if args.has("autoplay") or args.has("autoplay-obstacles"):
		# recording fixture: presses the arrow keys (same CameraRig.step path) to keep P1 in the middle of the view
		var dd := p1.pos - cam.centre
		arrows = Vector2(signf(dd.x) if absf(dd.x) > 80.0 else 0.0, signf(dd.y) if absf(dd.y) > 45.0 else 0.0)
	if not args.has("cam"): cam.step(arrows, null if args.has("autoplay") or args.has("autoplay-obstacles") else _logical_mouse(), get_window().has_focus())
	_apply_camera()
	var t := sim.tick_n
	var was_wet := p1.in_water
	sim.step(inputs)
	if args.has("shot-global-tick") and sim.global_tick == int(args["shot-global-tick"]):
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(String(args["screenshot"]))
		print("[shot] saved %s global_tick=%d countdown_left=%d" % [args["screenshot"], sim.global_tick, sim.countdown_left])
		if args.has("quit-after-shot"): get_tree().quit()
	if counting and sim.countdown_left == 0:
		phase = "round"
		print("[client] countdown over global_tick=%d round tick 0 next" % sim.global_tick)
	if counting:
		$Overlay/Countdown.text = str(int(ceil(sim.countdown_left / float(rules.hz)))) if sim.countdown_left > 0 else ""
		return
	$Overlay/Countdown.text = ""
	if p1.in_water != was_wet:
		print("[client] p1 water=%s tick=%d hp=%.6f" % [p1.in_water, t, p1.hp])
	if args.has("log-ring") and sim.tick_n % 30 == 0:
		print("[ring] tick=%d rule_radius=%.4f p1_sim=(%.4f,%.4f) p1_render=%s p1_hp=%.6f cam=(%.0f,%.0f)" % [sim.tick_n, sim.arena.radius, p1.pos.x, p1.pos.y, p1.pos.round(), p1.hp, cam.centre.x, cam.centre.y])
	if args.has("log-arrows") and sim.tick_n % 30 == 0:
		print("[arrows] tick=%d view=%s drawn=%s" % [sim.tick_n, str(view_rect), str(view.arrows_drawn)])
	if args.has("log-edge") and (sim.arena.radius != last_radius or sim.tick_n == 1):
		var r := sim.arena.radius
		last_radius = r
		view.update_shader(edge_rect.material)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var m := _measure_edge(r)
		print("[edge] tick=%d server_radius=%.3f rays=360 worst_ray_gap=%.3f median_edge=%.3f min_ray=%.3f max_ray=%.3f platform_pixels=%d max_outside_gap=%.3f nonwater_beyond_r=%d water_inside_r-3=%d layer=platform_offscreen_%dx%d" % [t, r, m[0], m[1], m[2], m[3], m[4], m[7], m[5], m[6], edge_vp.size.x, edge_vp.size.y])
	if args.has("screenshot") and not args.has("shot-select-tick") and not args.has("shot-global-tick") and sim.tick_n == int(args.get("shot-tick", 30)):
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(String(args["screenshot"]))
		print("[shot] saved %s" % args["screenshot"])
	if args.has("shot-range"):   # fixture: --shot-range=A:B:DIR saves one frame per round tick A..B (N-QC1 per-frame log)
		var q := String(args["shot-range"]).split(":")
		if sim.tick_n >= int(q[0]) and sim.tick_n <= int(q[1]):
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/t%04d.png" % [q[2], sim.tick_n])
	if args.has("quit-after-round-end") and sim.round_over and sim.tick_n >= sim.round_end_tick + 120:
		get_tree().quit()
	if args.has("quit-after-ticks") and sim.tick_n >= int(args["quit-after-ticks"]):
		get_tree().quit()

## L: the 640x360 pan view never shows the whole platform, so the G1-AC8 edge measurement renders the platform
## layer (same shader + same uniforms) into an offscreen SubViewport covering the full arena (transparent = water).
func _make_edge_viewport() -> void:
	var half := rules.start_radius(n) + float(rules.cam.bounds_wu_beyond_start_radius)
	var sz := Vector2i(int(ceil(half * 2.0)), int(ceil(half * 2.0)))
	edge_vp = SubViewport.new()
	edge_vp.size = sz
	edge_vp.transparent_bg = true
	edge_vp.disable_3d = true
	edge_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	edge_rect = ColorRect.new()
	edge_rect.material = (view.platform.material as ShaderMaterial).duplicate()
	edge_rect.size = Vector2(sz)
	var o := (rules.center - Vector2(half, half)).floor()
	edge_rect.material.set_shader_parameter("origin", o)
	edge_rect.material.set_shader_parameter("view_size", Vector2(sz))
	edge_rect.set_meta("origin", o)
	edge_vp.add_child(edge_rect)
	add_child(edge_vp)

## G1-AC8 self-check (QA method) on the offscreen platform layer: 360 rays (1 deg) from the centre, outermost
## platform pixel centre per ray, judged on the WORST ray; plus platform pixels beyond r and "water" inside r-3.
func _measure_edge(r: float) -> Array:
	var img := edge_vp.get_texture().get_image()
	var c := rules.center
	var o: Vector2 = edge_rect.get_meta("origin")
	var W := img.get_width(); var H := img.get_height()
	var count := 0; var beyond := 0; var out_gap := 0.0; var water_in := 0
	for y in H:
		for x in W:
			var d := (o + Vector2(x + 0.5, y + 0.5)).distance_to(c)
			var plat := img.get_pixel(x, y).a > 0.5
			if plat:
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
		var d := rules.start_radius(n) + 20.0
		while d >= 0.0:
			var px := (c + dir * d - o).floor()
			if px.x >= 0 and px.y >= 0 and px.x < W and px.y < H and img.get_pixelv(Vector2i(px)).a > 0.5:
				edge = (o + px + Vector2(0.5, 0.5)).distance_to(c)
				break
			d -= 0.25
		found.append(edge)
	found.sort()
	var worst := 0.0
	for e in found:
		if absf(e - r) > absf(worst): worst = e - r
	return [worst, (found[179] + found[180]) / 2.0, found[0], found[-1], count, beyond, water_in, out_gap]
