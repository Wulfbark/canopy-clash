extends SceneTree
## Plain GDScript headless tests (Amendment A Gate 1). godot --headless -s res://tests/run_tests.gd
var fails := 0
var passes := 0
const C := Vector2(320, 180)

func check(id: String, ok: bool, detail := "") -> void:
	if ok: passes += 1
	else: fails += 1
	print("%s %s %s" % ["PASS" if ok else "FAIL", id, detail])

func _initialize() -> void:
	t_g1_ac4_movement()
	t_g1_ac6_start_and_steps()
	t_g1_ac6_no_old_timeline()
	t_g1_ac7_water()
	t_g1_ac9_no_rounding()
	t_g1_ac12_telegraph()
	t_g1_ac13_dummy()
	t_g1_ac14_camera_fits()
	t_g1_ac15_hp()
	t_g1_ac16_bar_bands()
	t_round_end()
	t_g1_ac16_hud_display_hp()
	t_g1_ac11_sprites_wired()
	t_g1_ac17_placement()
	t_g1_ac18_collision()
	t_g1_ac19_damage()
	t_g1_ac20_stump()
	t_g1_ac21_sinking()
	t_g1_ac22_art()
	t_g1_ac6_sink_steps_by_r()
	t_g1_ac23_large_layout()
	t_g1_ac18_same_tick_pushout()
	t_g1_ac24_no_overlap()
	t_g1_ac25_walk_push()
	print("RESULT passes=%d fails=%d" % [passes, fails])
	quit(1 if fails else 0)

func sim_with(n: int, positions: Array = [], obstacles := true) -> Simulation:
	var s := Simulation.new()
	s.obstacles_enabled = obstacles
	var sp := positions if positions.size() == n else s.spawn_points(n)
	for p in sp: s.add_player(p)
	s.start_round(sp)
	return s

func t_g1_ac4_movement() -> void:
	var dirs := [Vector2(1,0),Vector2(1,1),Vector2(0,1),Vector2(-1,1),Vector2(-1,0),Vector2(-1,-1),Vector2(0,-1),Vector2(1,-1)]
	for d in dirs:
		var sim := sim_with(1, [C], false)
		var p := sim.players[0]
		for i in 60: sim.step({1: {"move": d}})
		var disp: Vector2 = p.pos - C
		var ok: bool = absf(disp.length() - 75.0) <= 0.01 and disp.normalized().is_equal_approx(d.normalized())
		check("T-G1-AC4-move-%s" % d, ok, "disp=%.5f" % disp.length())
	var sim2 := sim_with(1, [C], false)
	for i in 60: sim2.step({1: {"move": Vector2(0.3, 0.9)}})
	check("T-G1-AC4-8dir-only", absf((sim2.players[0].pos - C).angle() - PI/4) < 1e-4)

func steps_of(a: ArenaState) -> Array:
	var out := []
	for l in a.log_lines:
		if l.begins_with("[server] step"):
			out.append([int(l.split("tick=")[1].split(" ")[0]), float(l.split("radius=")[1].split(" ")[0])])
	return out

func t_g1_ac6_start_and_steps() -> void:
	var r := GameRules.new()
	for pair in [[1,168.0],[2,168.0],[3,168.0],[4,192.0],[5,192.0],[8,192.0],[9,192.0]]:
		check("T-G1-AC6-start-radius-%dp" % pair[0], r.start_radius(pair[0]) == pair[1], str(r.start_radius(pair[0])))
	check("T-G1-AC6-spawn-ring-2p-4p", r.spawn_ring_radius(2) == 84.0 and r.spawn_ring_radius(3) == 84.0 and r.spawn_ring_radius(4) == 96.0 and r.spawn_ring_radius(8) == 96.0)
	for pair in [[2,339],[3,416],[4,480],[8,679],[1,240]]:
		check("T-G1-AC6-interval-%dalive" % pair[0], r.step_interval_ticks(pair[0]) == pair[1], str(r.step_interval_ticks(pair[0])))
	# 2p, all alive (Amend G): 168 -> 156 at 339 ... 14 steps -> 0 at 4746, no hold
	var a := ArenaState.new(r, 2, 0)
	for t in 5000: a.tick(t, 2)
	var st := steps_of(a)
	var want := []
	for k in range(1, 15): want.append([339 * k, 168.0 - 12.0 * k])
	check("T-G1-AC6-2p-steps", str(st) == str(want), str(st))
	check("T-G1-AC6-ends-at-0-14-steps-4746", a.radius == 0.0 and a.next_step_tick == -1 and st.size() == 14 and st[-1] == [4746, 0.0])
	var b := ArenaState.new(r, 8, 0)
	for t in 700: b.tick(t, 8)
	check("T-G1-AC6-8p-first-step-679", steps_of(b).size() == 1 and steps_of(b)[0] == [679, 180.0])
	# 4p, one eliminated between step 1 and 2 (tick 600): step 2 still at 960, step 3 at 960+416
	var c := ArenaState.new(r, 4, 0)
	var alive := 4
	for t in 1500:
		if t == 600: alive = 3
		c.tick(t, alive)
	var s4 := steps_of(c)
	check("T-G1-AC6-4p-elim-changes-only-next", s4.slice(0, 3) == [[480, 180.0], [960, 168.0], [1376, 156.0]], str(s4))

func t_g1_ac6_no_old_timeline() -> void:
	var txt := FileAccess.get_file_as_string("res://data/game_rules.json")
	var code := ""
	for f in ["res://scripts/shared/game_rules.gd", "res://scripts/shared/arena_state.gd", "res://scripts/shared/simulation.gd"]:
		code += FileAccess.get_file_as_string(f)
	var bad := false
	for tok in ["136", "3.5", "radius_keyframes", "final_shrink", "\"steps\""]:
		if txt.contains(tok) or code.contains(tok): bad = true
	check("T-G1-AC6-no-136-50-14-or-3.5-in-code-data", not bad)

func t_g1_ac7_water() -> void:
	var r := GameRules.new()
	# 2p start radius 168: dist 161 takes 0 drain; dist 161.01 takes 150 milli
	var s := sim_with(2, [C + Vector2(161, 0), C + Vector2(-161.01, 0)])
	s.step()
	check("T-G1-AC7-dist161-safe", s.players[0].hp_milli == 100000 and not s.players[0].in_water)
	check("T-G1-AC7-dist161.01-drains-150", s.players[1].hp_milli == 99850 and s.players[1].in_water)
	# right after one 12 WU step (radius 156): dist 149 safe, 149.01 water
	var s2 := sim_with(2, [C + Vector2(149, 0), C + Vector2(-149.01, 0)])
	for i in 340: s2.step()
	check("T-G1-AC7-after-step-156", s2.arena.radius == 156.0 and s2.players[0].hp_milli == 100000 and s2.players[1].hp_milli == 99850, "hp=%d,%d" % [s2.players[0].hp_milli, s2.players[1].hp_milli])
	# death on the 667th consecutive water tick (keep a 3rd monkey safe so the round continues)
	var s3 := sim_with(3, [C + Vector2(163, 0), C, C + Vector2(0, 30)])
	s3.trace = true
	var deaths := []
	s3.eliminated.connect(func(id, t): if id == 1: deaths.append(t))
	for i in 700: s3.step()
	var died: int = deaths[0] if deaths.size() else -1
	check("T-G1-AC7-death-667th-water-tick", died == 666 and s3.players[0].water_ticks == 667, "died_tick=%d water_ticks=%d" % [died, s3.players[0].water_ticks])
	check("T-G1-AC7-666-ticks-alive-at-100", s3.trace_lines[665 * 3].ends_with("hp_milli=100") and s3.trace_lines[666 * 3].ends_with("hp_milli=-50"), s3.trace_lines[665 * 3])
	var f := FileAccess.open("res://logs/g1_ac7_tick_trace.log", FileAccess.WRITE)
	for l in s3.trace_lines:
		if l.contains("id=1 "): f.store_line(l)
	f.close()
	# walk-out after 100 ticks: 85 HP, then no further drain; same speed in and out
	var s4 := sim_with(2, [C + Vector2(162, 0), C + Vector2(0, 40)])
	var speeds := []
	for i in 100:
		var b := s4.players[0].pos
		s4.step({1: {"move": Vector2.ZERO}})
	var hp100 := s4.players[0].hp_milli
	for i in 120:
		var b2 := s4.players[0].pos
		s4.step({1: {"move": Vector2(-1, 0)}})
		speeds.append((s4.players[0].pos - b2).length())
	check("T-G1-AC7-walkout-85hp", hp100 == 85000 and s4.players[0].hp_milli == 85000 and not s4.players[0].in_water, "hp_after_100=%d final=%d" % [hp100, s4.players[0].hp_milli])
	var same := true
	for v in speeds: same = same and absf(v - 1.25) < 1e-5
	check("T-G1-AC7-no-slow-in-water", same)

func t_g1_ac9_no_rounding() -> void:
	var sim := sim_with(1, [C])
	for i in 7: sim.step({1: {"move": Vector2(1, 1)}})
	var p := sim.players[0]
	var frac: float = p.pos.x - floor(p.pos.x)
	check("T-G1-AC9-sim-unrounded", frac > 0.001 and frac < 0.999, "pos=(%.6f,%.6f) render=%s" % [p.pos.x, p.pos.y, p.pos.round()])

func t_g1_ac12_telegraph() -> void:
	var r := GameRules.new()
	var a := ArenaState.new(r, 2, 0)
	var on := []
	var radius_at_drop := {}
	for t in 700:
		a.tick(t, 2)
		if a.telegraphing(t): on.append(t)
		if t == 338 or t == 339: radius_at_drop[t] = a.radius
	var first := on.filter(func(x): return x < 339)
	check("T-G1-AC12-60-ticks-279-338", first.size() == 60 and first[0] == 279 and first[-1] == 338, "%d..%d n=%d" % [first[0], first[-1], first.size()])
	check("T-G1-AC12-drop-on-step-tick-not-early", radius_at_drop[338] == 168.0 and radius_at_drop[339] == 156.0)
	var tl := a.log_lines.filter(func(l): return l.contains("telegraph start"))
	check("T-G1-AC12-server-log", tl.size() >= 2 and tl[0].contains("tick=279") and tl[1].contains("tick=618"), str(tl.slice(0, 2)))

func t_g1_ac13_dummy() -> void:
	var paths := []
	for run in 2:
		var s := sim_with(2)
		var d := DummyDriver.new(s.rules, 7)
		var path := []
		for i in 1200:
			s.step({2: {"move": d.input_for(s.players[1], s.tick_n, s.arena.radius)}})
			path.append(s.players[1].pos)
		paths.append(path)
	var moved: bool = paths[0][0].distance_to(paths[0][-1]) > 1.0 or paths[0][300] != paths[0][0]
	check("T-G1-AC13-dummy-deterministic", paths[0] == paths[1] and moved)
	var s2 := sim_with(2)
	var d2 := DummyDriver.new(s2.rules, 8)
	var p8 := []
	for i in 600:
		s2.step({2: {"move": d2.input_for(s2.players[1], s2.tick_n, s2.arena.radius)}})
		p8.append(s2.players[1].pos)
	check("T-G1-AC13-other-seed-differs", p8 != paths[0].slice(0, 600))

func t_g1_ac14_camera_fits() -> void:
	var r := GameRules.new()
	var tscn := FileAccess.get_file_as_string("res://scenes/main.tscn")
	var rmax := r.start_radius(8)
	# Amendment G: 640x360 unless 2R + 2*10 > 360; then 720x405 centred on world (320,180)
	var ok := true
	for n in range(2, 9):
		var v := r.view_size(n)
		var R := r.start_radius(n)
		var want := Vector2i(640, 360) if n <= 3 else Vector2i(720, 405)
		var half := Vector2(v) / 2.0
		var fits := R + 10.0 <= half.y and R + 10.0 <= half.x
		ok = ok and v == want and fits
		check("T-G1-AC14-view-%dp" % n, v == want and fits, "R=%.0f view=%s 2R+20=%.0f" % [R, v, 2 * R + 20])
	check("T-G1-AC14-static-no-zoom-centre-320-180", not tscn.contains("zoom") and r.center == Vector2(320, 180))

func t_g1_ac15_hp() -> void:
	var s := sim_with(2, [C + Vector2(162, 0), C])
	check("T-G1-AC15-start-100", s.players[0].hp_milli == 100000 and s.players[1].hp_milli == 100000)
	for i in 10: s.step({1: {"move": Vector2.ZERO}})
	for i in 30: s.step({1: {"move": Vector2(-1, 0)}})
	var hp := s.players[0].hp_milli
	for i in 600: s.step({1: {"move": Vector2.ZERO}})
	check("T-G1-AC15-no-regen-600", hp < 100000 and s.players[0].hp_milli == hp, "hp=%d" % hp)
	s.start_round(s.spawn_points(2))
	check("T-G1-AC15-reset-next-round", s.players[0].hp_milli == 100000 and s.arena.radius == 168.0)
	# elimination at exactly 0: start at 150 milli in water -> 0 after 1 tick -> eliminated
	var s2 := sim_with(3, [C + Vector2(168, 0), C + Vector2(0, -20), C + Vector2(0, 20)])
	s2.players[0].hp_milli = 300
	var ticks := []
	s2.eliminated.connect(func(id, t): ticks.append(t))
	s2.step(); var hp_a := s2.players[0].hp_milli; var alive_a := s2.players[0].alive
	s2.step()
	check("T-G1-AC15-elim-at-exactly-0", hp_a == 150 and alive_a and s2.players[0].hp_milli == 0 and not s2.players[0].alive and ticks == [1])

func t_g1_ac16_bar_bands() -> void:
	var r := GameRules.new()
	var want := {61000: "green", 60001: "green", 60000: "yellow", 31000: "yellow", 30001: "yellow", 30000: "red", 0: "red"}
	var ok := true
	for k in want: ok = ok and r.bar_band(k) == want[k]
	check("T-G1-AC16-bands-61-60-31-30", ok)

func t_round_end() -> void:
	# 2 idle at centre (Amend G+H): solid bodies settle at +-7, so both are wet (dist 7 + r 7 = 14 > 12)
	# from the step to radius 12 at tick 4407 -> same-tick 0 HP draw at 4407 + 666 = 5073.
	# (G's table says 5412 = radius-0 tick 4746 + 666, which assumes both share the centre; H forbids it. PM question.)
	var s := sim_with(2, [C, C])
	var e := []
	s.round_ended.connect(func(t, w): e.append([t, w]))
	for i in 6000: s.step()
	check("T-ROUND-END-2p-centre-draw-5073", e == [[5073, -1]], str(e))
	var steps_after := steps_of(s.arena).filter(func(x): return x[0] > s.round_end_tick).size()
	check("T-ROUND-END-no-step-after", steps_after == 0 and s.arena.stopped)
	# unequal HP: lower dies first, other wins; shrink stops
	var s2 := sim_with(2, [C, C])
	s2.players[0].hp_milli = 50000
	var e2 := []
	s2.round_ended.connect(func(t, w): e2.append([t, w]))
	for i in 6000: s2.step()
	check("T-ROUND-END-unequal-hp-winner", e2.size() == 1 and e2[0][1] == 2, str(e2))

func t_g1_ac11_sprites_wired() -> void:
	var tex: Texture2D = load("res://art/sprites/tiles/tiles_jungle_placeholder.png")
	var ok: bool = tex != null and tex.get_size() == Vector2(80, 16)
	for i in range(1, 9):
		var t: Texture2D = load("res://art/sprites/monkey/monkey_p%d_sheet.png" % i)
		ok = ok and t != null and t.get_size() == Vector2(320, 96)
	ok = ok and load("res://art/sprites/fx/fx_splash_sheet.png") != null
	check("T-G1-AC11-art-sheets-load", ok)

func t_g1_ac16_hud_display_hp() -> void:
	var cases := {100000: 100, 99850: 100, 61000: 61, 60001: 61, 1000: 1, 150: 1, 1: 1, 0: 0, -50: 0}
	var ok := true
	for k in cases: ok = ok and GameRules.display_hp(k) == cases[k]
	# in a live sim: a monkey at 150 milli shows 1 while alive, 0 on the tick it is eliminated
	var s := sim_with(3, [C + Vector2(168, 0), C + Vector2(0, -20), C + Vector2(0, 20)])
	s.players[0].hp_milli = 300
	s.step()
	var shown_alive := GameRules.display_hp(s.players[0].hp_milli)
	var alive_a := s.players[0].alive
	s.step()
	ok = ok and alive_a and shown_alive == 1 and not s.players[0].alive and GameRules.display_hp(s.players[0].hp_milli) == 0
	check("T-G1-AC16-hud-hp-rounds-up-0-only-on-elim", ok)

func rock_of(s: Simulation) -> Obstacle:
	return s.obstacles.filter(func(o): return o.kind == "rock")[0]
func tree_of(s: Simulation) -> Obstacle:
	return s.obstacles.filter(func(o): return o.kind == "tree")[0]

func t_g1_ac17_placement() -> void:
	var s := sim_with(2)
	var r := rock_of(s); var t := tree_of(s)
	var sp := s.spawn_points(2)
	check("T-G1-AC17-exactly-2-obstacles", s.obstacles.size() == 2 and r.radius == 10.0 and t.radius == 6.0)
	check("T-G1-AC17-rock-r134.4-straight-up", absf(r.pos.distance_to(C) - 134.4) < 1e-3 and absf(r.pos.x - C.x) < 1e-3 and r.pos.y < C.y, "rock=%s" % r.pos)
	check("T-G1-AC17-tree-r58.8-straight-down", absf(t.pos.distance_to(C) - 58.8) < 1e-3 and absf(t.pos.x - C.x) < 1e-3 and t.pos.y > C.y, "tree=%s" % t.pos)
	var dr := [r.pos.distance_to(sp[0]), r.pos.distance_to(sp[1])]
	var dt := [t.pos.distance_to(sp[0]), t.pos.distance_to(sp[1])]
	check("T-G1-AC17-rock-158.5-from-each-spawn", absf(dr[0] - 158.5) < 0.05 and absf(dr[1] - 158.5) < 0.05, str(dr))
	check("T-G1-AC17-tree-102.5-from-each-spawn", absf(dt[0] - 102.5) < 0.05 and absf(dt[1] - 102.5) < 0.05, str(dt))
	var gap := r.pos.distance_to(t.pos) - r.radius - t.radius
	check("T-G1-AC17-177.2-edge-to-edge", absf(gap - 177.2) < 1e-3, "%.3f" % gap)
	var ok := true
	for o in s.obstacles:
		for q in sp: ok = ok and o.pos.distance_to(q) >= float(s.rules.obs.checks.min_dist_from_spawn_wu)
	check("T-G1-AC17-checks", ok and gap >= float(s.rules.obs.checks.min_gap_edge_to_edge_wu))
	var s2 := sim_with(2)
	check("T-G1-AC17-fixed-side-no-seed", rock_of(s2).pos == r.pos and tree_of(s2).pos == t.pos)

## Place monkey 3 just outside obstacle o along direction n (unit, from obstacle), inject kb into it.
func kb_fixture(kind: String, kb: Vector2, n: Vector2, gap := 0.5) -> Array:
	var s := sim_with(3, [C + Vector2(-60, 0), C + Vector2(60, 0), C])
	var o := rock_of(s) if kind == "rock" else tree_of(s)
	var p := s.players[2]
	p.pos = o.pos + n * (o.radius + 7.0 + gap)
	p.kb = kb
	s.step({3: {"move": Vector2.ZERO}})
	return [s, o, p]

func t_g1_ac18_collision() -> void:
	for kind in ["rock", "tree"]:
		var n := Vector2(0, 1)
		var f := kb_fixture(kind, Vector2(0, -2.0), n)
		var p: PlayerState = f[2]
		# kb after bounce is 1.0 outward, then friction applied once at end of tick
		var out := p.kb / 0.978
		check("T-G1-AC18-%s-headon-2.0-to-1.0" % kind, out.is_equal_approx(Vector2(0, 1.0)), "kb_after=%s" % out)
	var n45 := Vector2(1, 1).normalized()
	var f2 := kb_fixture("rock", Vector2(-2, 0), n45)
	var o45: Obstacle = f2[1]
	var p45: PlayerState = f2[2]
	var v := Vector2(-2, 0)
	var nc := (p45.pos - o45.pos).normalized()   # actual contact normal (monkey pushed to the surface)
	var vn := v.dot(nc)
	var want := (v - vn * nc) + (-0.5 * vn) * nc
	var tang_kept := absf((p45.kb / 0.978).dot(nc.orthogonal()) - v.dot(nc.orthogonal())) < 1e-4 and absf(nc.angle_to(n45)) < 0.2
	check("T-G1-AC18-45deg-keeps-tangential", (p45.kb / 0.978).is_equal_approx(want) and tang_kept, "got=%s want=%s" % [p45.kb / 0.978, want])
	# walking into rock: blocked (never inside), slides along
	var s := sim_with(3, [C + Vector2(-60, 0), C + Vector2(60, 0), C])
	var r := rock_of(s)
	var p := s.players[2]
	p.pos = r.pos + Vector2(0.5, 30)
	var min_d := 1e9
	for i in 60:
		s.step({3: {"move": Vector2(0, -1)}})
		min_d = minf(min_d, p.pos.distance_to(r.pos))
	check("T-G1-AC18-walk-blocked-and-slides", min_d >= 17.0 - 1e-4 and p.pos.x > r.pos.x + 5.0 and p.hp_milli == 100000, "min_d=%.4f x=%.2f" % [min_d, p.pos.x])
	var s2 := sim_with(3, [C + Vector2(-60, 0), C + Vector2(60, 0), C])
	var t := tree_of(s2)
	var q := s2.players[2]
	q.pos = t.pos + Vector2(-0.5, 25)
	var md := 1e9
	for i in 60:
		s2.step({3: {"move": Vector2(0, -1)}})
		md = minf(md, q.pos.distance_to(t.pos))
	check("T-G1-AC18-walk-tree-blocked-and-slides", md >= 13.0 - 1e-4 and q.pos.x < t.pos.x - 3.0, "min_d=%.4f" % md)
	# moving dummy uses the same collision: drive a dummy-controlled monkey and assert it never penetrates
	var s3 := sim_with(2)
	var d := DummyDriver.new(s3.rules, 3)
	var pen := false
	for i in 3000:
		s3.step({2: {"move": d.input_for(s3.players[1], s3.tick_n, s3.arena.radius)}})
		for o in s3.obstacles:
			if o.collides() and s3.players[1].pos.distance_to(o.pos) < o.radius + 7.0 - 1e-4: pen = true
	check("T-G1-AC18-dummy-same-collision-no-penetration", not pen)

func t_g1_ac19_damage() -> void:
	var r := GameRules.new()
	var cases := [[2.0, 2.653], [1.4, 0.0], [1.56, 0.0], [2.56, 4.0], [3.56, 5.657], [9.0, 10.0], [1.25, 0.0]]
	var ok := true
	for c in cases: ok = ok and absf(r.collision_damage_hp(c[0]) - c[1]) < 0.001
	check("T-G1-AC19-formula-table", ok)
	var f := kb_fixture("rock", Vector2(0, -2.0), Vector2(0, 1))
	var p: PlayerState = f[2]
	check("T-G1-AC19-rock-2.0-damage-2653-dp", p.hp_milli == 100000 - 2653 and p.dp_milli == 2653 and is_equal_approx(p.kb.y / 0.978, 1.0), "hp=%d dp=%d" % [p.hp_milli, p.dp_milli])
	var f2 := kb_fixture("rock", Vector2(0, -1.4), Vector2(0, 1))
	check("T-G1-AC19-rock-1.4-no-damage", f2[2].hp_milli == 100000 and f2[2].dp_milli == 0)
	var f3 := kb_fixture("tree", Vector2(0, -2.56), Vector2(0, 1))
	check("T-G1-AC19-tree-2.56-both-take-4", f3[2].hp_milli == 96000 and f3[1].hp_milli == 26000, "m=%d t=%d" % [f3[2].hp_milli, f3[1].hp_milli])
	var f4 := kb_fixture("rock", Vector2(0, -9.0), Vector2(0, 1), 0.1)
	check("T-G1-AC19-9.0-cap-10", f4[2].hp_milli == 90000)
	var f5 := kb_fixture("rock", Vector2(0, -1.56), Vector2(0, 1))
	check("T-G1-AC19-1.56-no-damage", f5[2].hp_milli == 100000)

func t_g1_ac20_stump() -> void:
	var s := sim_with(3, [C + Vector2(-60, 0), C + Vector2(60, 0), C])
	var t := tree_of(s)
	var p := s.players[2]
	var hits := 0
	while t.hp_milli > 0 and hits < 10:
		p.pos = t.pos + Vector2(0, 13.2)
		p.kb = Vector2(0, -9.0)
		s.step({3: {"move": Vector2.ZERO}})
		p.kb = Vector2.ZERO
		hits += 1
	check("T-G1-AC20-3-cap-hits-to-stump", hits == 3 and t.hp_milli == 0 and t.is_stump() and not t.collides(), "hits=%d hp=%d" % [hits, t.hp_milli])
	p.pos = t.pos + Vector2(0, 20)
	var min_d := 1e9
	for i in 40:
		s.step({3: {"move": Vector2(0, -1)}})
		min_d = minf(min_d, p.pos.distance_to(t.pos))
	check("T-G1-AC20-walk-through-stump", min_d < 1.0, "min_d=%.3f" % min_d)
	s.start_round(s.spawn_points(3))
	check("T-G1-AC20-reset-30hp", t.hp_milli == 30000 and t.collides() and not t.sunk)
	var f := FileAccess.open("res://logs/g1_ac20_tree_state.log", FileAccess.WRITE)
	for l in s.obstacle_log: f.store_line(l)
	f.close()

func t_g1_ac21_sinking() -> void:
	var s := sim_with(2, [C, C + Vector2(1, 0)])
	for i in 3500: s.step()
	var L := "\n".join(s.obstacle_log)
	var rock_t := L.contains("obstacle telegraph start rock#1 tick=957 step_tick=1017")
	var rock_s := L.contains("obstacle removed (sunk) rock#1 tick=1017 radius=132.0")
	var tree_t := L.contains("obstacle telegraph start tree#2 tick=3330 step_tick=3390")
	var tree_s := L.contains("obstacle removed (sunk) tree#2 tick=3390 radius=48.0")
	var survived_96 := not L.contains("tick=678 radius=144") and not L.contains("tick=339 radius=156")
	check("T-G1-AC21-rock-telegraph-957-removed-1017-step3", rock_t and rock_s and survived_96)
	check("T-G1-AC21-tree-telegraph-3330-removed-3390-step10", tree_t and tree_s)
	var none_wet := true
	for o in s.obstacles: none_wet = none_wet and (o.sunk or o.pos.distance_to(C) <= s.arena.radius)
	check("T-G1-AC21-no-obstacle-in-water", none_wet)
	s.start_round(s.spawn_points(2))
	check("T-G1-AC21-reset-restores", s.obstacles.all(func(o): return not o.sunk and o.hp_milli == o.max_hp_milli))
	var f := FileAccess.open("res://logs/g1_ac21_obstacle_sink.log", FileAccess.WRITE)
	for l in s.obstacle_log: f.store_line(l)
	for l in s.arena.log_lines: f.store_line(l)
	f.close()

func t_g1_ac22_art() -> void:
	var ok := true
	for pair in [["prop_rock_sheet", Vector2(120, 28)], ["prop_tree_trunk_sheet", Vector2(100, 24)], ["prop_stump_sheet", Vector2(32, 16)], ["prop_canopy_sheet", Vector2(128, 56)]]:
		var t: Texture2D = load("res://art/sprites/props/%s.png" % pair[0])
		ok = ok and t != null and t.get_size() == pair[1]
	check("T-G1-AC22-prop-sheets-load", ok)

## Amendment G: obstacle sink step per R (rock 0.8R, tree 0.35R; step 12, interval fixed).
func t_g1_ac6_sink_steps_by_r() -> void:
	for c in [[2, 168.0, 3, 10], [4, 192.0, 4, 11]]:
		var ring := []
		for i in c[0]: ring.append(C + Vector2.from_angle(TAU * i / c[0]) * 12.0)   # idle near centre, out of the water until radius ~19
		var s := sim_with(c[0], ring)
		var steps := {}
		var k := 0
		var last := s.arena.radius
		for i in 12000:
			s.step(); 
			if s.arena.radius < last: k += 1; last = s.arena.radius
			for o in s.obstacles:
				if o.sunk and not steps.has(o.id): steps[o.id] = [o.kind, k, o.pos.distance_to(C)]
			if s.round_over: break
		var rock_ok := true; var tree_ok := true; var nr := 0; var nt := 0
		for id in steps:
			var e: Array = steps[id]
			if e[0] == "rock": nr += 1; rock_ok = rock_ok and e[1] == c[2] and absf(e[2] - 0.8 * c[1]) < 1e-3
			else: nt += 1; tree_ok = tree_ok and e[1] == c[3] and absf(e[2] - 0.35 * c[1]) < 1e-3
		check("T-G1-AC21-R%d-rock-sinks-step%d" % [c[1], c[2]], nr > 0 and rock_ok, str(steps))
		check("T-G1-AC21-R%d-tree-sinks-step%d" % [c[1], c[3]], nt > 0 and tree_ok, str(steps))

## G1-AC23 fixture: Gate 1 at 4-8 players, R 192, spawns 96, C layout (rocks 153.6 each, trees 67.2 at 4p).
func t_g1_ac23_large_layout() -> void:
	for n in [4, 5, 8]:
		var s := sim_with(n)
		var sp := s.spawn_points(n)
		var rocks := s.obstacles.filter(func(o): return o.kind == "rock")
		var trees := s.obstacles.filter(func(o): return o.kind == "tree")
		var ok: bool = s.arena.radius == 192.0 and absf(sp[0].distance_to(C) - 96.0) < 1e-3 and rocks.size() == n and trees.size() == (n if n == 4 else 0)
		for o in rocks: ok = ok and absf(o.pos.distance_to(C) - 153.6) < 1e-3 and o.radius == 10.0
		for o in trees: ok = ok and absf(o.pos.distance_to(C) - 67.2) < 1e-3 and o.radius == 6.0
		var min_sp := INF
		for o in s.obstacles:
			for q in sp: min_sp = minf(min_sp, o.pos.distance_to(q))
		ok = ok and min_sp >= 25.0 and s.rules.view_size(n) == Vector2i(720, 405)
		check("T-G1-AC23-%dp-R192-layout-and-720x405" % n, ok, "rocks=%d trees=%d min_obstacle_spawn=%.1f" % [rocks.size(), trees.size(), min_sp])

## H D-G1-AC18 addition: an injected monkey-obstacle overlap is resolved by the end of that tick.
func t_g1_ac18_same_tick_pushout() -> void:
	var s := sim_with(3, [C + Vector2(-60, 0), C + Vector2(60, 0), C])
	var o := rock_of(s)
	var p := s.players[2]
	p.pos = o.pos + Vector2(0, 5)      # 5 WU from rock centre, contact is 17
	s.step({3: {"move": Vector2.ZERO}})
	check("T-G1-AC18-injected-overlap-resolved-same-tick", p.pos.distance_to(o.pos) >= 17.0 - 1e-4 and p.hp_milli == 100000, "d=%.4f" % p.pos.distance_to(o.pos))

## G1-AC24: solid bodies. Fixture 3 = 2-monkey run with the moving dummy walking through P1's path.
func t_g1_ac24_no_overlap() -> void:
	var s := sim_with(2, [C + Vector2(-1, 0), C + Vector2(1, 0)], false)
	s.step({1: {"move": Vector2.ZERO}, 2: {"move": Vector2.ZERO}})
	check("T-G1-AC24-2wu-overlap-splits-1-1", s.players[0].pos.is_equal_approx(C + Vector2(-7, 0)) and s.players[1].pos.is_equal_approx(C + Vector2(7, 0)), "%s %s" % [s.players[0].pos, s.players[1].pos])
	var s0 := sim_with(2, [C + Vector2(-6, 0), C + Vector2(6, 0)], false)
	s0.step({1: {"move": Vector2.ZERO}, 2: {"move": Vector2.ZERO}})
	check("T-G1-AC24-overlap-2-splits-1-each", s0.players[0].pos.is_equal_approx(C + Vector2(-7, 0)) and s0.players[1].pos.is_equal_approx(C + Vector2(7, 0)))
	var s2 := sim_with(2)
	var d := DummyDriver.new(s2.rules, 1)
	var minp := INF
	var f := FileAccess.open("res://logs/g1_ac24_min_pair_distance.log", FileAccess.WRITE)
	for i in 3600:
		var p1 := s2.players[0]; var p2 := s2.players[1]
		var mv := (p2.pos - p1.pos) if i % 240 < 180 else (C - p1.pos)   # P1 keeps walking into P2's path
		s2.step({1: {"move": mv}, 2: {"move": d.input_for(p2, s2.tick_n, s2.arena.radius)}})
		var m := s2.min_pair_distance()
		minp = minf(minp, m)
		f.store_line("tick=%d min_pair=%.4f p1=(%.3f,%.3f) p2=(%.3f,%.3f)" % [i, m, p1.pos.x, p1.pos.y, p2.pos.x, p2.pos.y])
		if s2.round_over: break
	f.close()
	check("T-G1-AC24-min-pair-ge-13.999-every-tick", minp >= 14.0 - 0.001, "min=%.4f" % minp)

## G1-AC25: equal-mass walk push (fixture 2).
func t_g1_ac25_walk_push() -> void:
	var s := sim_with(2, [C + Vector2(-14, 0), C], false)
	var x0 := s.players[1].pos.x
	for i in 60: s.step({1: {"move": Vector2(1, 0)}, 2: {"move": Vector2.ZERO}})
	var pushed := s.players[1].pos.x - x0
	check("T-G1-AC25-straight-push-37.5-over-60", absf(pushed - 37.5) <= 0.01 and s.players[0].hp_milli == 100000 and s.players[1].hp_milli == 100000 and s.players[0].dp_milli == 0 and s.players[1].dp_milli == 0, "pushed=%.4f" % pushed)
	# 60 deg off the normal: walker's walk vector is set directly (8-dir input can't make 60 deg)
	var s2 := sim_with(2, [C + Vector2(-14, 0), C], false)
	var w := Vector2.from_angle(deg_to_rad(60)) * 1.25
	var a := s2.players[0]; var b := s2.players[1]
	var b0 := b.pos; var a0 := a.pos
	a.prev_pos = a.pos; b.prev_pos = b.pos
	a.walk = w; a.pos += w
	s2._resolve_monkeys()
	var bdx := (b.pos - b0).x
	var a_tan := (a.pos - a0).y
	check("T-G1-AC25-60deg-push-0.3125-slide-1.0825", absf(bdx - 0.3125) < 1e-3 and absf(a_tan - 1.0825) < 1e-3, "push=%.4f slide=%.4f" % [bdx, a_tan])
	var s3 := sim_with(2, [C + Vector2(-7, 0), C + Vector2(7, 0)], false)
	var mid0 := (s3.players[0].pos + s3.players[1].pos) / 2.0
	for i in 60: s3.step({1: {"move": Vector2(1, 0)}, 2: {"move": Vector2(-1, 0)}})
	var mid := (s3.players[0].pos + s3.players[1].pos) / 2.0
	check("T-G1-AC25-head-on-stall", absf(mid.x - mid0.x) <= 0.01 and absf(s3.players[0].pos.distance_to(s3.players[1].pos) - 14.0) < 0.01 and s3.players[0].hp_milli == 100000 and s3.players[1].dp_milli == 0, "drift=%.4f" % (mid.x - mid0.x))
