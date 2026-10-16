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
	for pair in [[1,120.0],[2,120.0],[3,120.0],[4,132.0],[5,132.0],[8,132.0],[9,132.0]]:
		check("T-G1-AC6-start-radius-%dp" % pair[0], r.start_radius(pair[0]) == pair[1], str(r.start_radius(pair[0])))
	check("T-G1-AC6-spawn-ring-2p-4p", r.spawn_ring_radius(2) == 60.0 and r.spawn_ring_radius(4) == 66.0)
	for pair in [[2,339],[3,416],[4,480],[8,679],[1,240]]:
		check("T-G1-AC6-interval-%dalive" % pair[0], r.step_interval_ticks(pair[0]) == pair[1], str(r.step_interval_ticks(pair[0])))
	# 2p, all alive: 120 -> 108 at 339 ... -> 0 at 3390, no hold
	var a := ArenaState.new(r, 2, 0)
	for t in 4000: a.tick(t, 2)
	var st := steps_of(a)
	var want := []
	for k in range(1, 11): want.append([339 * k, 120.0 - 12.0 * k])
	check("T-G1-AC6-2p-steps", str(st) == str(want), str(st))
	check("T-G1-AC6-ends-at-0", a.radius == 0.0 and a.next_step_tick == -1)
	var b := ArenaState.new(r, 8, 0)
	for t in 700: b.tick(t, 8)
	check("T-G1-AC6-8p-first-step-679", steps_of(b).size() == 1 and steps_of(b)[0] == [679, 120.0])
	# 4p, one eliminated between step 1 and 2 (tick 600): step 2 still at 960, step 3 at 960+416
	var c := ArenaState.new(r, 4, 0)
	var alive := 4
	for t in 1500:
		if t == 600: alive = 3
		c.tick(t, alive)
	var s4 := steps_of(c)
	check("T-G1-AC6-4p-elim-changes-only-next", s4.slice(0, 3) == [[480, 120.0], [960, 108.0], [1376, 96.0]], str(s4))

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
	# 2p start radius 120: dist 113 takes 0 drain; dist 113.01 takes 150 milli
	var s := sim_with(2, [C + Vector2(113, 0), C + Vector2(-113.01, 0)])
	s.step()
	check("T-G1-AC7-dist113-safe", s.players[0].hp_milli == 100000 and not s.players[0].in_water)
	check("T-G1-AC7-dist113.01-drains-150", s.players[1].hp_milli == 99850 and s.players[1].in_water)
	# right after one 12 WU step (radius 108): dist 101 safe, 101.01 water
	var s2 := sim_with(2, [C + Vector2(101, 0), C + Vector2(-101.01, 0)])
	for i in 340: s2.step()
	check("T-G1-AC7-after-step-108", s2.arena.radius == 108.0 and s2.players[0].hp_milli == 100000 and s2.players[1].hp_milli == 99850, "hp=%d,%d" % [s2.players[0].hp_milli, s2.players[1].hp_milli])
	# death on the 667th consecutive water tick (keep a 3rd monkey safe so the round continues)
	var s3 := sim_with(3, [C + Vector2(115, 0), C, C + Vector2(1, 0)])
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
	var s4 := sim_with(2, [C + Vector2(114, 0), C])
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
	check("T-G1-AC12-drop-on-step-tick-not-early", radius_at_drop[338] == 120.0 and radius_at_drop[339] == 108.0)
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
	var fits := r.center.x - rmax >= 0 and r.center.x + rmax <= 640 and r.center.y - rmax >= 0 and r.center.y + rmax <= 360
	check("T-G1-AC14-static-camera-fits-8p", fits and tscn.contains("position = Vector2(320, 180)") and not tscn.contains("zoom"), "max_r=%.0f" % rmax)

func t_g1_ac15_hp() -> void:
	var s := sim_with(2, [C + Vector2(114, 0), C])
	check("T-G1-AC15-start-100", s.players[0].hp_milli == 100000 and s.players[1].hp_milli == 100000)
	for i in 10: s.step({1: {"move": Vector2.ZERO}})
	for i in 30: s.step({1: {"move": Vector2(-1, 0)}})
	var hp := s.players[0].hp_milli
	for i in 600: s.step({1: {"move": Vector2.ZERO}})
	check("T-G1-AC15-no-regen-600", hp < 100000 and s.players[0].hp_milli == hp, "hp=%d" % hp)
	s.start_round(s.spawn_points(2))
	check("T-G1-AC15-reset-next-round", s.players[0].hp_milli == 100000 and s.arena.radius == 120.0)
	# elimination at exactly 0: start at 150 milli in water -> 0 after 1 tick -> eliminated
	var s2 := sim_with(3, [C + Vector2(120, 0), C, C])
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
	# 2 idle at centre: radius 0 at 3390, both burn, same-tick 0 HP draw at 4056 (G2-AC19 worked numbers)
	var s := sim_with(2, [C, C])
	var e := []
	s.round_ended.connect(func(t, w): e.append([t, w]))
	for i in 5000: s.step()
	check("T-ROUND-END-2p-centre-draw-4056", e == [[4056, -1]], str(e))
	var steps_after := steps_of(s.arena).filter(func(x): return x[0] > s.round_end_tick).size()
	check("T-ROUND-END-no-step-after", steps_after == 0 and s.arena.stopped)
	# unequal HP: lower dies first, other wins; shrink stops
	var s2 := sim_with(2, [C, C])
	s2.players[0].hp_milli = 50000
	var e2 := []
	s2.round_ended.connect(func(t, w): e2.append([t, w]))
	for i in 5000: s2.step()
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
	var s := sim_with(3, [C + Vector2(120, 0), C, C])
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
	check("T-G1-AC17-rock-r96", is_equal_approx(r.pos.distance_to(C), 96.0), "rock=%s" % r.pos)
	check("T-G1-AC17-tree-r42", is_equal_approx(t.pos.distance_to(C), 42.0), "tree=%s" % t.pos)
	var dr := [r.pos.distance_to(sp[0]), r.pos.distance_to(sp[1])]
	var dt := [t.pos.distance_to(sp[0]), t.pos.distance_to(sp[1])]
	check("T-G1-AC17-rock-113.2-from-each-spawn", absf(dr[0] - 113.2) < 0.05 and absf(dr[1] - 113.2) < 0.05, str(dr))
	check("T-G1-AC17-tree-73.2-from-each-spawn", absf(dt[0] - 73.2) < 0.05 and absf(dt[1] - 73.2) < 0.05, str(dt))
	var gap := r.pos.distance_to(t.pos) - r.radius - t.radius
	check("T-G1-AC17-122-edge-to-edge", is_equal_approx(gap, 122.0), "%.3f" % gap)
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
	for i in 2400: s.step()
	var L := "\n".join(s.obstacle_log)
	var rock_t := L.contains("obstacle telegraph start rock#1 tick=957 step_tick=1017")
	var rock_s := L.contains("obstacle removed (sunk) rock#1 tick=1017 radius=84.0")
	var tree_t := L.contains("obstacle telegraph start tree#2 tick=2313 step_tick=2373")
	var tree_s := L.contains("obstacle removed (sunk) tree#2 tick=2373 radius=36.0")
	var survived_96 := not L.contains("tick=678 radius=96")
	check("T-G1-AC21-rock-telegraph-957-removed-1017", rock_t and rock_s and survived_96)
	check("T-G1-AC21-tree-telegraph-2313-removed-2373", tree_t and tree_s)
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
