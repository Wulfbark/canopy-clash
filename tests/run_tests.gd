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
	print("RESULT passes=%d fails=%d" % [passes, fails])
	quit(1 if fails else 0)

func sim_with(n: int, positions: Array = []) -> Simulation:
	var s := Simulation.new()
	var sp := positions if positions.size() == n else s.spawn_points(n)
	for p in sp: s.add_player(p)
	s.start_round(sp)
	return s

func t_g1_ac4_movement() -> void:
	var dirs := [Vector2(1,0),Vector2(1,1),Vector2(0,1),Vector2(-1,1),Vector2(-1,0),Vector2(-1,-1),Vector2(0,-1),Vector2(1,-1)]
	for d in dirs:
		var sim := sim_with(1, [C])
		var p := sim.players[0]
		for i in 60: sim.step({1: {"move": d}})
		var disp: Vector2 = p.pos - C
		var ok: bool = absf(disp.length() - 75.0) <= 0.01 and disp.normalized().is_equal_approx(d.normalized())
		check("T-G1-AC4-move-%s" % d, ok, "disp=%.5f" % disp.length())
	var sim2 := sim_with(1, [C])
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
