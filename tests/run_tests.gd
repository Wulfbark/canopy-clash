extends SceneTree
## Plain GDScript headless tests. godot --headless -s res://tests/run_tests.gd
var fails := 0
var passes := 0

func check(id: String, ok: bool, detail := "") -> void:
	if ok: passes += 1
	else: fails += 1
	print("%s %s %s" % ["PASS" if ok else "FAIL", id, detail])

func _initialize() -> void:
	t_g1_ac4_movement()
	t_g1_ac6_radius_curve()
	t_g1_ac6_final_steps()
	t_g1_ac7_water()
	t_g1_ac9_no_rounding()
	t_round_end_stops_shrink()
	t_g1_ac11_sprites_wired()
	print("RESULT passes=%d fails=%d" % [passes, fails])
	quit(1 if fails else 0)

func t_g1_ac4_movement() -> void:
	var dirs := [Vector2(1,0),Vector2(1,1),Vector2(0,1),Vector2(-1,1),Vector2(-1,0),Vector2(-1,-1),Vector2(0,-1),Vector2(1,-1)]
	for d in dirs:
		var sim := Simulation.new()
		var p := sim.add_player(sim.rules.center)
		var start := p.pos
		for i in 60: sim.step({1: {"move": d}})
		var disp: Vector2 = (p.pos - start)
		var ok: bool = absf(disp.length() - 75.0) <= 0.01 and disp.normalized().is_equal_approx(d.normalized())
		check("T-G1-AC4-move-%s" % d, ok, "disp=%.5f" % disp.length())
	# analog-ish input collapses to 8 dirs
	var sim2 := Simulation.new()
	var q := sim2.add_player(sim2.rules.center)
	for i in 60: sim2.step({1: {"move": Vector2(0.3, 0.9)}})
	check("T-G1-AC4-8dir-only", absf((q.pos - sim2.rules.center).angle() - PI/4) < 1e-4)

func t_g1_ac6_radius_curve() -> void:
	var r := GameRules.new()
	for pair in [[0,136.0],[10,136.0],[20,136.0],[47.5,93.0],[75,50.0],[82.5,32.0],[90,14.0]]:
		var v: float = r.linear_radius_at_tick(int(pair[0] * 60))
		check("T-G1-AC6-radius-%ss" % pair[0], absf(v - pair[1]) < 1e-6, "got=%.4f want=%.1f" % [v, pair[1]])
	check("T-G1-AC6-interval-2alive", r.step_interval_ticks(2) == 849, str(r.step_interval_ticks(2)))
	check("T-G1-AC6-interval-4alive", r.step_interval_ticks(4) == 1200, str(r.step_interval_ticks(4)))
	check("T-G1-AC6-round-half-up", GameRules.round_half_up(2.5) == 3 and GameRules.round_half_up(848.528) == 849)

func t_g1_ac6_final_steps() -> void:
	# 4 alive, one eliminated between step 1 and step 2: only the NEXT interval changes.
	var r := GameRules.new()
	var a := ArenaState.new(r)
	var alive := 4
	var changes := []
	var last := a.radius
	for t in range(0, 5400 + 6000):
		if t == 5400 + 1200 + 100: alive = 3
		a.tick(t, alive)
		if t == 5400 or (t > 5400 and a.radius != last): changes.append([t, a.radius])
		last = a.radius
	var want := [[5400, 14.0], [6600, 10.5], [7800, 7.0], [7800 + 1039, 3.5], [7800 + 2 * 1039, 0.0]]  # elim at 6700 only affects interval scheduled at 7800
	check("T-G1-AC6-final-steps", str(changes) == str(want), "got=%s want=%s" % [changes, want])
	var sizes_ok := true
	for i in range(1, changes.size()): sizes_ok = sizes_ok and is_equal_approx(changes[i-1][1] - changes[i][1], 3.5)
	check("T-G1-AC6-step-size-3.5", sizes_ok)
	# no change of the already-scheduled step when elimination happens mid-interval
	var b := ArenaState.new(r)
	for t in range(0, 5401): b.tick(t, 2)
	var sched := b.next_step_tick
	for t in range(5401, 5600): b.tick(t, 1)
	check("T-G1-AC6-midinterval-elim-keeps-current", b.next_step_tick == sched and sched == 5400 + 849)

func t_g1_ac7_water() -> void:
	var r := GameRules.new()
	# boundary: dist+7 == radius is safe
	check("T-G1-AC7-equal-is-safe", not r.is_in_water(r.center + Vector2(129, 0), 136.0))
	check("T-G1-AC7-over-is-water", r.is_in_water(r.center + Vector2(129.0001, 0), 136.0))
	# walk out: eliminated on the exact first tick where dist+7 > radius; no slowdown before
	var sim := Simulation.new()
	sim.trace = true
	var p := sim.add_player(r.center + Vector2(125, 0))
	var elim := []
	sim.eliminated.connect(func(id, t): elim.append(t))
	var speeds_ok := true
	for i in 30:
		var before := p.pos
		sim.step({1: {"move": Vector2.RIGHT}})
		if p.alive: speeds_ok = speeds_ok and absf((p.pos - before).length() - 1.25) < 1e-6
	# start 125, +1.25/tick: after tick k pos=125+1.25(k+1); 132+1.25(k+1)... >136 => k+1 > 3.2 => k=3
	check("T-G1-AC7-elim-tick", elim == [3], "elim=%s" % [elim])
	check("T-G1-AC7-no-slow", speeds_ok)
	check("T-G1-AC7-dead-stays-dead", not p.alive and sim.alive_count() == 0)
	var f := FileAccess.open("res://logs/g1_ac7_tick_trace.log", FileAccess.WRITE)
	for l in sim.trace_lines: f.store_line(l)
	f.close()

func t_g1_ac9_no_rounding() -> void:
	var sim := Simulation.new()
	var p := sim.add_player(sim.rules.center)
	for i in 7: sim.step({1: {"move": Vector2(1, 1)}})
	var frac: float = p.pos.x - floor(p.pos.x)
	check("T-G1-AC9-sim-unrounded", frac > 0.001 and frac < 0.999, "pos=(%.6f,%.6f) render=%s" % [p.pos.x, p.pos.y, p.pos.round()])

func t_round_end_stops_shrink() -> void:
	var sim := Simulation.new()
	var c := sim.rules.center
	sim.add_player(c)
	sim.add_player(c + Vector2(100, 0))
	sim.add_player(c + Vector2(-100, 0))
	var ends := []
	sim.round_ended.connect(func(t, w): ends.append([t, w]))
	var r_end := -1.0
	for i in 12000:
		sim.step()
		if sim.round_over and r_end < 0: r_end = sim.arena.radius
	check("T-ROUND-END-fires-once", ends.size() == 1 and ends[0][1] == 1, str(ends))
	check("T-ROUND-END-no-step-after", sim.arena.radius == r_end and sim.arena.log_lines.size() == 1 and sim.arena.stopped_tick == sim.round_end_tick, "radius=%.3f log=%s" % [sim.arena.radius, sim.arena.log_lines])
	check("T-ROUND-END-before-final", sim.round_end_tick < sim.rules.final_start_tick)
	var s2 := Simulation.new()
	s2.add_player(s2.rules.center - Vector2(0.5, 0))
	s2.add_player(s2.rules.center + Vector2(0.5, 0))
	var e2 := []
	s2.round_ended.connect(func(t, w): e2.append([t, w]))
	for i in 12000: s2.step()
	var steps_after := 0
	for l in s2.arena.log_lines:
		if l.contains("step tick="):
			var t := int(l.split("tick=")[1].split(" ")[0])
			if t > s2.round_end_tick: steps_after += 1
	check("T-ROUND-END-draw-same-tick", e2.size() == 1 and e2[0][1] == -1, str(e2))
	check("T-ROUND-END-final-no-step-after", steps_after == 0 and s2.arena.radius > 0.0, "end_tick=%d radius=%.2f" % [s2.round_end_tick, s2.arena.radius])

func t_g1_ac11_sprites_wired() -> void:
	var v = load("res://scripts/client/arena_view.gd").new()
	v._ready()
	var ok: bool = v.tiles != null and v.tiles.get_size() == Vector2(80, 16)
	for i in range(1, 9):
		var t: Texture2D = v.sheet_for(i)
		ok = ok and t != null and t.get_size() == Vector2(320, 96)
	check("T-G1-AC11-art-sheets-load", ok)
	v.free()
