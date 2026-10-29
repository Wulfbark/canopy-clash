extends Node2D
## Client entry (Gate 1 test build, Amendments K + L).
## Flow: select load screen (arena loads behind it) -> 180-tick frozen countdown -> round (tick 0 after the countdown).
## P1 = human: LMB card + LOCK to pick; in the round RMB = move order (A*), S = stop, G/D/E/R/F = hotkeys with no
## effect in Gate 1, arrows = walk, camera follows (owner 2026-10-28). P2 = G1-AC13 test monkey (move orders, seeded); P3+ idle.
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
## AMEND-Q 3D view layer (view3d/): world_map (WU <-> 3D), arena3d (world), camera3d_rig (Camera3D on CameraRig).
var wm: WorldMap
## AMEND-Q 3D proof flags (client-only, so FixtureGuard in scripts/shared stays byte-identical, G1-AC51): stripped
## from non-debug builds exactly like FixtureGuard.CLIENT_PROOF, with the same logged line.
const CLIENT_PROOF_3D := ["log-proj", "log-canopy", "proof-topdown", "proof-from", "proof-to"]
static func _release_strip_3d(a: Dictionary, debug_build: bool) -> Array:
	if debug_build: return []
	var removed := CLIENT_PROOF_3D.filter(func(k): return a.has(k))
	for k in removed: a.erase(k)
	if not removed.is_empty(): printerr("[release] REFUSED fixture/proof flags in a release build (ignored, no effect): %s" % str(removed))
	return removed
var arena3d
var cam3d: Camera3D
var proof_cam: Camera3D

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else true
	FixtureGuard.release_strip(args, OS.is_debug_build())   # QA 939394e: release builds ignore every fixture/proof flag
	_release_strip_3d(args, OS.is_debug_build())            # AMEND-Q G1-AC55: 3D proof flags too (shared guard untouched)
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
	_preload_3d()

## AMEND-Q G1-AC31: the 3D arena's heavy resources (every model scene, the rigged monkeys, the view scripts) load
## behind the select screen, so the arena only has to be instanced when the screen closes. Refs kept for the round.
var _preloaded := []
func _preload_3d() -> void:
	var A3 = load("res://scripts/client/view3d/arena3d.gd")
	_preloaded.append(A3)
	_preloaded.append(load("res://scripts/client/view3d/camera3d_rig.gd"))
	var paths: Array = A3.MODELS.values()
	for cid in rules.char_order: paths.append((A3.RIG_DIR if cid in A3.RIGGED else A3.MON_DIR) % cid)
	for pth in paths: _preloaded.append(load(pth))
	print("[client3d] 3d resources preloaded behind select screen global_tick=0 select_tick=%d scenes=%d arena3d_instanced=false" % [ss.tick, paths.size()])

func _on_select_done(t: int) -> void:
	var picks := ss.picks()
	if args.has("fixture-picks"):
		var fp := String(args["fixture-picks"]).split(",")
		for i in range(1, mini(fp.size(), n)):
			picks[i] = fp[i]
		print("[fixture] picks forced to %s (proof fixture, DEVIATIONS)" % str(picks))
	var sp := sim.spawn_points(n)
	for i in n: sim.add_player(sp[i], picks[i])
	var dp := ss.d_picks()
	for i in n: sim.players[i].d_pick = dp[i]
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
	_make_3d()
	view.platform.visible = false
	view.arrow_inset = float(rules.cam.arrow_inset_px)
	view.layout_platform()
	cam = CameraRig.new(rules, n)
	cam.start_on(p1.pos)
	cam.follow_id = p1.id
	if args.has("cam"):
		var q := String(args["cam"]).split(":"); cam.start_on(Vector2(float(q[0]), float(q[1])))   # clamped to R+24
	_apply_camera()
	view.visible = true
	sel.visible = false
	phase = "countdown"
	print("[client] select screen closed select_tick=%d global_tick=%d picks=%s countdown_ticks=%d" % [t, sim.global_tick, str(picks), rules.countdown_ticks])
	print("[client] players=%d start_radius=%.1f spawn_ring=%.1f camera=follow start_on_own_monkey=(%.1f,%.1f) logical_view=%dx%d integer_scale" % [n, sim.arena.radius, rules.spawn_ring_radius(n), cam.centre.x, cam.centre.y, rules.view_default.x, rules.view_default.y])
	if args.has("grayscale"): $Gray.visible = true
	if args.has("log-edge"): _make_edge_viewport()

func _apply_camera() -> void:
	# AMEND-Q: CameraRig (unchanged) owns the centre in WU; the Camera3D follows it; the 2D layer is screen space.
	view_rect = Rect2(Vector2.ZERO, Vector2(rules.view_default))
	cam3d.follow(cam.centre)
	view.view_rect = view_rect

func _make_3d() -> void:
	wm = WorldMap.new()
	view.wm = wm
	arena3d = load("res://scripts/client/view3d/arena3d.gd").new()
	arena3d.name = "Arena3D"
	add_child(arena3d)
	move_child(arena3d, 0)
	arena3d.setup(sim, wm)
	print("[client3d] arena3d instanced select_tick=%d sel_visible=%s" % [ss.tick, sel.visible])
	cam3d = load("res://scripts/client/view3d/camera3d_rig.gd").new()
	cam3d.name = "Camera3D"
	add_child(cam3d)
	cam3d.setup(wm)
	print("[client3d] renderer=%s method=%s camera=perspective fov=%.1f(%s) fov_v=%.2f keep=%d pitch=%.1f yaw=0 roll=0 dist=%.3f sun_az=%.0f sun_el=%.0f shadows=%s window=%s logical=%s" % [RenderingServer.get_video_adapter_name(), ProjectSettings.get_setting("rendering/renderer/rendering_method"), cam3d.fov, wm.fov_axis, wm.fov_v_deg, cam3d.keep_aspect, wm.pitch_deg, wm.dist, arena3d.SUN_AZIMUTH, arena3d.SUN_ELEVATION, arena3d.sun.shadow_enabled, get_window().size, get_viewport().get_visible_rect().size])

func _logical_mouse() -> Vector2:
	return get_viewport().get_mouse_position()

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed:
		if phase == "select" and e.button_index == MOUSE_BUTTON_LEFT:
			var h: Array = sel.hit(_logical_mouse())
			if h.size() and h[0] == "card": pending["sel_highlight"] = h[1]
			elif h.size() and h[0] == "lock": pending["sel_lock"] = true
			elif h.size() and h[0] == "d_pick": pending["sel_d_pick"] = true
		elif phase == "round" and e.button_index == MOUSE_BUTTON_RIGHT:
			var w = wm.unproject(_logical_mouse())   # G1-AC52: screen ray -> y = 0 -> WU
			if w != null: pending["order"] = w
	elif e is InputEventKey and e.pressed and not e.echo and phase == "select":
		if Controls.actions_for_key(e.physical_keycode).has(&"hotkey_d_pick"): pending["sel_d_pick"] = true
	elif e is InputEventKey and e.pressed and not e.echo and phase != "select":
		for a in Controls.actions_for_key(e.physical_keycode):
			if String(a).begins_with("hotkey_"): hotkey(String(a).trim_prefix("hotkey_"))

## Owner change 2026-10-28 (details per Warlock Sage): quick-cast. A hotkey press casts at once toward the cursor's
## ground point at that moment (no reticle, no LMB confirm, no aim-assist). Not owned / on cooldown: nothing happens.
func hotkey(slot: String) -> void:
	if p1 == null or phase != "round": return
	var ab := p1.d_pick if slot == "d_pick" else slot
	if not sim.spells.owns(p1, ab) or not sim.spells.ready(p1, ab):
		print("[client] hotkey %s (%s): not owned or on cooldown" % [slot, ab]); return
	var w = wm.unproject(_logical_mouse()) if wm else null
	pending["cast"] = {"ability": ab, "target": w if w != null else p1.pos + p1.facing}

var busy := false   # proof captures in flight: the sim waits (proof fixtures only)
func _physics_process(_d: float) -> void:
	if busy: return
	if phase == "select": _select_tick()
	else: _round_tick()

func _select_tick() -> void:
	sel_tick += 1
	var pk = args.get("pick", null)
	if args.has("fixture-picks"): pk = String(args["fixture-picks"]).split(",")[0]
	if pk != null and ss.tick == int(args.get("pick-tick", 30)):
		pending["sel_highlight"] = String(pk); pending["sel_lock"] = true
	if pending.has("sel_highlight"): ss.highlight(1, pending["sel_highlight"])
	if args.has("d-pick") and ss.tick == int(args.get("pick-tick", 30)) - 1 and ss.slots[0].d_pick != String(args["d-pick"]): pending["sel_d_pick"] = true
	if pending.has("sel_d_pick"): ss.toggle_d_pick(1)
	if pending.has("sel_lock"): ss.lock(1)
	pending = {}
	if args.has("screenshot") and args.has("shot-select-tick") and ss.tick == int(args["shot-select-tick"]):
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(String(args["screenshot"]))
		print("[shot] saved %s" % args["screenshot"])
		if args.has("quit-after-shot"): get_tree().quit()
	if not ss.done: ss.step()

## Proof fixture (--autocast): P1 casts every spell it owns at P2 through the normal command path.
func _autocast(t: int) -> Dictionary:
	var p2: PlayerState = sim.players[1]
	var seq := ["fireball", p1.d_pick, "canopy_slam", "teleport"]
	if t % 90 != 45: return {}
	var ab: String = seq[(t / 90) % seq.size()]
	if not sim.spells.owns(p1, ab) or not sim.spells.ready(p1, ab): return {}
	return {"cast": {"ability": ab, "target": p2.pos}}

## Proof fixture (--spell-demo=fireball|lightning|bananarang|slam|teleport|bomb|topedge|topedge2): one scripted quick-cast by P1 at
## tick 40 through the normal command path, for the VFX screenshots (qa/vfx-shots, tools/vfx_shots.sh).
func _spell_demo(kind: String, t: int) -> Dictionary:
	var p2: PlayerState = sim.players[1]
	match kind:
		"fireball", "lightning", "bananarang":
			if t == 40: return {"cast": {"ability": kind, "target": p2.pos}}
		"lightning_ground":   # Addendum J4: strike open ground beside P2 so the crater/glow are not under a sprite
			if t == 40: return {"cast": {"ability": "lightning", "target": p2.pos + Vector2(-20, 28)}}
		"slam":
			if t == 40: return {"cast": {"ability": "canopy_slam", "target": p2.pos}}
		"teleport":
			if t == 40: return {"cast": {"ability": "teleport", "target": p1.pos + Vector2(0, -120)}}
		"topedge":   # Addendum B: bead, fireball and banana with the caster at the top edge of the view
			if t == 40: return {"cast": {"ability": "fireball", "target": p2.pos}}
			if t == 100: return {"cast": {"ability": "bananarang", "target": p2.pos}}
		"topedge2":   # Addendum D: Lightning and Slam with the caster at the top edge
			if t == 40: return {"cast": {"ability": "lightning", "target": p2.pos}}
			if t == 100: return {"cast": {"ability": "canopy_slam", "target": p2.pos}}
		"bomb":
			if t == 40: return {"cast": {"ability": "fireball", "target": p1.pos + Vector2(0, 90)}}
			if t == 70 and sim.spells.projectiles.size(): return {"cast": {"ability": "lightning", "target": sim.spells.projectiles[0].pos}}
	return {}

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
		if pending.has("cast"): cmd["cast"] = pending["cast"]
		if args.has("autocast"): cmd.merge(_autocast(sim.tick_n), true)
		if args.has("spell-demo"): cmd.merge(_spell_demo(String(args["spell-demo"]), sim.tick_n), true)
		var kw := Controls.key_walk()
		if kw != Vector2.ZERO: cmd["key_walk"] = kw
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
	# camera (client only, owner 2026-10-28): follows P1 (deadzone/ease/clamp/death hold from data)
	for l in sim.spells.log_lines: print(l)   # g4-spells: cast/hit/bomb/slam lines to the client log
	sim.spells.log_lines.clear()
	if arena3d != null and arena3d.spell_fx != null:
		for l in arena3d.spell_fx.log_lines: print(l)
		arena3d.spell_fx.log_lines.clear()
	if not args.has("cam"): cam.follow_tick(sim.players, sim.arena.radius)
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
	if args.has("log-proj") and sim.tick_n == 1:
		await RenderingServer.frame_post_draw
		print("[proj] tick=%d look=(%.3f,%.3f) camera3d_vs_worldmap_max_px=%.6f footprint=%s" % [sim.tick_n, wm.look.x, wm.look.y, cam3d.max_projection_diff(), str(wm.footprint())])
	if args.has("log-canopy") and sim.tick_n % 30 == 0:
		var scr := []
		for o in sim.obstacles:
			if o.kind == "tree" and not o.is_stump():
				var cd: Array = arena3d.canopy_screen(o)
				scr.append("%d:%.1f:%.1f:%.1f" % [o.id, cd[0].x, cd[0].y, cd[1]])
		print("[canopy] tick=%d faded=%s screen_px=%s" % [sim.tick_n, str(arena3d.canopy_faded), ",".join(scr)])
	if args.has("proof-topdown") and sim.tick_n >= int(args.get("proof-from", 0)) and sim.tick_n <= int(args.get("proof-to", args.get("proof-from", 0))):
		busy = true
		await _proof_topdown(String(args["proof-topdown"]))
		busy = false
	if args.has("log-arrows") and sim.tick_n % 30 == 0:
		print("[arrows] tick=%d view=%s drawn=%s" % [sim.tick_n, str(view_rect), str(view.arrows_drawn)])
	if args.has("log-edge") and (sim.arena.radius != last_radius or sim.tick_n == 1):
		var r := sim.arena.radius
		last_radius = r
		busy = true
		arena3d.sync()
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var m := _measure_edge(r)
		var g: Array = await _measure_edge_gameplay(r)
		busy = false
		print("[edge3d] tick=%d server_radius=%.3f gameplay_camera_rays=%d visible=%d worst_gap=%.3f method=unproject_y0 camera=panned_per_ray" % [t, r, 36, g[1], g[0]])
		print("[edge] tick=%d server_radius=%.3f rays=360 worst_ray_gap=%.3f median_edge=%.3f min_ray=%.3f max_ray=%.3f platform_pixels=%d max_outside_gap=%.3f nonwater_beyond_r=%d water_inside_r-3=%d layer=platform_offscreen_%dx%d" % [t, r, m[0], m[1], m[2], m[3], m[4], m[7], m[5], m[6], edge_vp.size.x, edge_vp.size.y])
	if args.has("screenshot") and not args.has("shot-select-tick") and not args.has("shot-global-tick") and sim.tick_n == int(args.get("shot-tick", 30)):
		busy = true
		if arena3d != null: arena3d.sync(); arena3d.frozen = true   # AC53: the frame shows exactly shot-tick, even if more physics ticks run before the draw
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(String(args["screenshot"]))
		print("[shot] saved %s" % args["screenshot"])
		busy = false
		if arena3d != null: arena3d.frozen = false
	if args.has("shot-range"):   # fixture: --shot-range=A:B:DIR saves one frame per round tick A..B (N-QC1 per-frame log)
		var q := String(args["shot-range"]).split(":")
		if sim.tick_n >= int(q[0]) and sim.tick_n <= int(q[1]):
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/t%04d.png" % [q[2], sim.tick_n])
	if args.has("quit-after-round-end") and sim.round_over and sim.tick_n >= sim.round_end_tick + 120:
		get_tree().quit()
	if args.has("quit-after-ticks") and sim.tick_n >= int(args["quit-after-ticks"]):
		get_tree().quit()

## AMEND-Q G1-AC8 (a): offscreen top-down ORTHOGRAPHIC render (pitch 90 deg, 1 WU = 1 px) of the proof copy of the
## platform mesh (same cut shader, unshaded, layer 3 only: no monkeys/objects/water). Transparent = no platform.
func _make_edge_viewport() -> void:
	var half := rules.start_radius(n) + float(rules.cam.bounds_wu_beyond_start_radius)
	var sz := Vector2i(int(ceil(half * 2.0)), int(ceil(half * 2.0)))
	var o := (rules.center - Vector2(half, half)).floor()
	edge_vp = _topdown_viewport(sz, o)
	edge_rect = ColorRect.new()   # carries the origin only (2D measurement code unchanged)
	edge_rect.set_meta("origin", o)

func _topdown_viewport(sz: Vector2i, o: Vector2) -> SubViewport:
	var vp := SubViewport.new()
	vp.size = sz
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_DISABLED
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var c := Camera3D.new()
	c.projection = Camera3D.PROJECTION_ORTHOGONAL
	c.keep_aspect = Camera3D.KEEP_HEIGHT
	c.size = float(sz.y)
	c.near = 1.0; c.far = 1000.0
	c.cull_mask = 4                       # layer 3: PlatformProof only
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	c.environment = env
	vp.add_child(c)
	add_child(vp)
	var mid := o + Vector2(sz) / 2.0
	c.look_at_from_position(Vector3(mid.x, 500.0, mid.y), Vector3(mid.x, 0.0, mid.y), Vector3(0, 0, -1))
	c.current = true
	proof_cam = c
	return vp

## G1-AC8 (b): 36 rays through the gameplay camera. For each bearing, march outward along the ground, project to
## the screen, and find the last ground point whose fragment is platform in the live 3D frame (alpha mask from the
## proof copy is not used here: the gameplay frame is classified by colour distance to the water colour); the
## unprojected edge distance vs the server radius. Only bearings whose edge is on screen are counted.
## G1-AC8 (b) (QA 0b18956: only 18-19 of 36 rays were on screen). Proof fixture only (--log-edge, sim held by busy):
## for each of the 36 rays the gameplay camera is panned with the normal CameraRig (same fixed perspective, FOV, pitch
## and clamp; nothing in data changes) so the ray's edge point is in view, one frame is rendered, and the edge seen
## through the gameplay camera is found along the ray in world space on y = 0 (Q-A1). The camera is restored after.
func _measure_edge_gameplay(r: float) -> Array:
	var keep := cam.centre
	var worst := 0.0; var vis := 0
	for k in 36:
		var dir := Vector2.from_angle(deg_to_rad(k * 10))
		var e := rules.center + dir * r
		cam.start_on(e)
		_apply_camera()
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		if not wm.on_screen(e): continue
		var img := get_viewport().get_texture().get_image()
		var sc := Vector2(img.get_size()) / Vector2(rules.view_default)
		var water: Color = arena3d.water_color_on_screen(img, sc)
		var edge := -1.0
		var d := maxf(r - 15.0, 0.0)
		while d <= r + 15.0:
			var w := rules.center + dir * d
			var sp := wm.project(w) * sc
			if sp.x < 0 or sp.y < 0 or sp.x >= img.get_width() or sp.y >= img.get_height(): break
			var cpx := img.get_pixelv(Vector2i(sp))
			var foam := minf(cpx.r, minf(cpx.g, cpx.b)) > 0.78 and cpx.b >= cpx.r   # shoreline foam = water side
			if not foam and Vector3(cpx.r - water.r, cpx.g - water.g, cpx.b - water.b).length() > 0.12: edge = d
			d += 0.25
		if edge < 0.0: continue
		vis += 1
		if absf(edge - r) > absf(worst): worst = edge - r
	cam.centre = keep
	_apply_camera()
	return [worst, vis]

## AMEND-Q proof render (G1-AC38/39): top-down orthographic colour + ID pass of the platform proof copy around the
## doomed band, saved as PATH/c_tNNNN.png and PATH/id_tNNNN.png (R = crack texel, G = doomed band, B = platform).
var _pt_vp: SubViewport
func _proof_topdown(dir: String) -> void:
	if _pt_vp == null:
		var half := rules.start_radius(n) + 8.0
		var sz := Vector2i(int(ceil(half * 2.0)), int(ceil(half * 2.0)))
		_pt_vp = _topdown_viewport(sz, (rules.center - Vector2(half, half)).floor())
		DirAccess.make_dir_recursive_absolute(dir)
	var m: ShaderMaterial = arena3d.platform_proof.material_override
	arena3d.sync()
	m.set_shader_parameter("out_mode", 0)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	_pt_vp.get_texture().get_image().save_png("%s/c_t%04d.png" % [dir, sim.tick_n])
	m.set_shader_parameter("out_mode", 1)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	_pt_vp.get_texture().get_image().save_png("%s/id_t%04d.png" % [dir, sim.tick_n])
	m.set_shader_parameter("out_mode", 0)
	# G1-AC39 shoreline frame: same camera, platform proof copy + water/foam proof copy (layer 4)
	var pc: Camera3D = _pt_vp.get_child(0)
	pc.cull_mask = 4 | 8
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	_pt_vp.get_texture().get_image().save_png("%s/s_t%04d.png" % [dir, sim.tick_n])
	pc.cull_mask = 4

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
