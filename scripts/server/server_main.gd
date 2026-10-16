extends SceneTree
## Headless server entry (Gate 1 stub: runs authoritative arena sim; ENet is Gate 3).
## godot --headless -s res://scripts/server/server_main.gd -- --players=N --kill-at=TICK
func _initialize() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else ""
	var sim := Simulation.new()
	var n := int(args.get("players", "2"))
	for i in n:
		sim.add_player(sim.rules.center)  # parked at centre; eliminated only by radius 0 or --kill-at
	var kill_at := int(args.get("kill-at", "-1"))
	print("[server] start players=%d hz=%d" % [n, sim.rules.hz])
	while not sim.round_over:
		if sim.tick_n == kill_at:
			sim.players[0].alive = false
			print("[server] forced elimination tick=%d alive=%d" % [kill_at, sim.alive_count()])
		sim.step()
		if sim.tick_n > 60 * 600: break
	print("[server] round over tick=%d (%.3fs); final radius=%.3f alive=%d" % [sim.round_end_tick, sim.round_end_tick / 60.0, sim.arena.radius, sim.alive_count()])
	quit()
