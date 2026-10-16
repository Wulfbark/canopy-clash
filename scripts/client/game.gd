extends Node2D
## Client entry. Local Gate 1 sandbox: P1 = WASD + mouse; P2 = idle placeholder.
## Flags (after --): --autoplay  --log-ring  --screenshot=PATH  --quit-after-ticks=N  --grayscale

var sim: Simulation
var view
var args := {}
var p1: PlayerState

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else true
	_bind_inputs()
	sim = Simulation.new()
	var c := sim.rules.center
	p1 = sim.add_player(c + Vector2(-70, 0))
	sim.add_player(c + Vector2(70, 0))
	sim.eliminated.connect(func(id, t): print("[sim] eliminated id=%d tick=%d" % [id, t]))
	view = $ArenaView
	view.sim = sim
	if args.has("grayscale"):
		$Gray.visible = true

func _bind_inputs() -> void:
	for pair in [["move_up", KEY_W], ["move_down", KEY_S], ["move_left", KEY_A], ["move_right", KEY_D]]:
		if not InputMap.has_action(pair[0]):
			InputMap.add_action(pair[0])
			var e := InputEventKey.new(); e.physical_keycode = pair[1]
			InputMap.action_add_event(pair[0], e)

func _physics_process(_d: float) -> void:
	var mv := Vector2(Input.get_axis("move_left", "move_right"), Input.get_axis("move_up", "move_down"))
	var aim := get_global_mouse_position() - p1.pos
	if args.has("autoplay"):
		var t := sim.tick_n / 60.0
		var dirs := [Vector2(1,0),Vector2(1,1),Vector2(0,1),Vector2(-1,1),Vector2(-1,0),Vector2(-1,-1),Vector2(0,-1),Vector2(1,-1)]
		mv = dirs[int(t / 0.5) % 8] if t < 12.0 else (sim.rules.center - p1.pos if p1.pos.distance_to(sim.rules.center) > 1.5 else Vector2.ZERO)
		aim = Vector2.from_angle(t * 1.3)
	var prev := sim.arena.radius
	var inputs := {1: {"move": mv, "aim": aim}}
	if args.has("autoplay"):  # P2 walks to centre so the demo round lasts
		var p2: PlayerState = sim.players[1]
		inputs[2] = {"move": sim.rules.center - p2.pos if p2.pos.distance_to(sim.rules.center) > 1.5 else Vector2.ZERO, "aim": p1.pos - p2.pos}
	sim.step(inputs)
	if args.has("log-ring") and sim.tick_n % 30 == 0:
		print("[ring] tick=%d rule_radius=%.4f last_draw_radius=%.4f p1_sim=(%.4f,%.4f) p1_render=%s aim_deg=%.3f" % [sim.tick_n, sim.arena.radius, view.drawn_radius, p1.pos.x, p1.pos.y, p1.pos.round(), rad_to_deg(p1.aim.angle())])
	if args.has("screenshot") and sim.tick_n == 30:
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.save_png(String(args["screenshot"]))
		print("[shot] saved %s %dx%d" % [args["screenshot"], img.get_width(), img.get_height()])
	if args.has("quit-after-ticks") and sim.tick_n >= int(args["quit-after-ticks"]):
		get_tree().quit()
