extends SceneTree
## Headless server entry (Gate 1 stub: authoritative arena + water sim; ENet is Gate 3).
## godot --headless -s res://scripts/server/server_main.gd -- --players=N [--at-center] [--kill-at=TICK] [--dummy-seed=S]
func _initialize() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else ""
	if FixtureGuard.reject_live(args):
		print("[server] refusing to start: fixture-only flags %s" % str(FixtureGuard.found(args)))
		quit(2)
		return
	var sim := Simulation.new()
	var n := clampi(int(args.get("players", "2")), 2, sim.rules.max_players)
	var spawns := sim.spawn_points(n)
	if args.has("at-center"):
		spawns = []
		for i in n: spawns.append(sim.rules.center)
	for i in n: sim.add_player(spawns[i], sim.rules.char_order[i])   # Gate 1 stub: roster order (no select on the server yet)
	print("[server] start players=%d hz=%d spawn_ring=%.1f" % [n, sim.rules.hz, sim.rules.spawn_ring_radius(n)])
	sim.layout_mode = "random"
	sim.match_seed = randi()
	sim.start_round(spawns)
	sim.eliminated.connect(func(id, t): print("[server] eliminated id=%d tick=%d alive=%d" % [id, t, sim.alive_count()]))
	var dummy: DummyDriver = DummyDriver.new(sim.rules, int(args["dummy-seed"])) if args.has("dummy-seed") else null
	var kill_at := int(args.get("kill-at", "-1"))
	while not sim.round_over:
		if sim.tick_n == kill_at:
			sim.players[0].hp = 0.0
			print("[server] forced 0 HP id=1 tick=%d" % kill_at)
		var inputs := {}
		if dummy:
			var dc := dummy.command_for(sim.players[1], sim.tick_n, sim.arena.radius)
			if not dc.is_empty(): inputs[2] = dc
		sim.step(inputs)
		if sim.tick_n > 60 * 600: break
	print("[server] round over tick=%d (%.3fs); final radius=%.3f alive=%d winner=%s" % [sim.round_end_tick, sim.round_end_tick / 60.0, sim.arena.radius, sim.alive_count(), str(sim.winner_id) if sim.winner_id > 0 else "draw"])
	quit()
