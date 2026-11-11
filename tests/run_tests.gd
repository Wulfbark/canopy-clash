extends SceneTree
## Plain GDScript headless tests, Gate 1 (base cut + Amendments A-L). godot --headless -s res://tests/run_tests.gd
## Fixtures use Patch (P1) vs Cinder (P2) per Amendment K unless a test names other monkeys.
var fails := 0
var passes := 0
const C := Vector2(320, 180)
const FIX := ["patch", "cinder", "boulder", "brutus", "tuck", "kip", "flick", "sage"]

func check(id: String, ok: bool, detail := "") -> void:
	if ok: passes += 1
	else: fails += 1
	print("%s %s %s" % ["PASS" if ok else "FAIL", id, detail])

## Harness: EVERY engine error printed during the run (push_error, SCRIPT ERROR parse/load/runtime, shader errors, ERR_FAIL
## macros such as "String formatting error") is recorded. An error is expected only if a test registered its EXACT type and
## message beforehand with expect_error(); anything else (or an expected error that never appeared) fails the run.
## Warnings are recorded separately and listed, never silently dropped.
class ErrLog extends Logger:
	var mtx := Mutex.new()
	var errors: Array = []        # every error seen: {type, msg, file, line, fn}
	var warnings: Array = []
	var pending := {}             # "type|msg" -> remaining expected count (exact match only)
	var unexpected: Array = []
	var matched := {}             # "type|msg" -> times an expectation consumed an error
	static func key(error_type: int, msg: String) -> String: return "%d|%s" % [error_type, msg]
	func expect(error_type: int, msg: String, count := 1) -> void:
		mtx.lock(); pending[key(error_type, msg)] = int(pending.get(key(error_type, msg), 0)) + count; mtx.unlock()
	func _log_error(fn: String, file: String, line: int, code: String, why: String, _ed: bool, error_type: int, _bt: Array[ScriptBacktrace]) -> void:
		var msg := why if why != "" else code
		var e := {"type": error_type, "msg": msg, "file": file, "line": line, "fn": fn}
		mtx.lock()
		if error_type == ERROR_TYPE_WARNING:
			warnings.append(e)
		else:
			errors.append(e)
			var k := key(error_type, msg)
			if int(pending.get(k, 0)) > 0:
				pending[k] = int(pending[k]) - 1
				matched[k] = int(matched.get(k, 0)) + 1
			else:
				unexpected.append(e)
		mtx.unlock()
	func unmet() -> Array:   # expectations registered but never seen
		return pending.keys().filter(func(k): return int(pending[k]) > 0)
	func _log_message(_m: String, _e: bool) -> void: pass
var _errlog := ErrLog.new()

## Register a deliberate negative test's error BEFORE triggering it. Exact error type + exact message, nothing broader.
func expect_error(msg: String, count := 1, error_type: int = Logger.ERROR_TYPE_ERROR) -> void:
	_errlog.expect(error_type, msg, count)

func _all_gd(dir: String, out: Array) -> void:
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"): out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir): _all_gd(dir.path_join(d), out)

## Self-test: a checked-in broken fixture (tests/fixtures/broken_parse.gd.txt) must be caught, then every project
## script under scripts/, tests/ and tools/ must load and compile.
func t_harness_counts_script_errors() -> void:
	var before := _errlog.errors.size()
	expect_error("Parse Error: Expected parameter name.", 1, Logger.ERROR_TYPE_SCRIPT)   # the ONE deliberate script error: exact match
	var s := GDScript.new()
	s.source_code = FileAccess.get_file_as_string("res://tests/fixtures/broken_parse.gd.txt")
	var e := s.reload()
	var caught := _errlog.errors.size() - before
	check("T-HARNESS-broken-fixture-counted-as-script-error", e != OK and caught >= 1 and not s.can_instantiate(), "reload=%d logged=%d" % [e, caught])
	var files := []
	for d in ["res://scripts", "res://tests", "res://tools"]: _all_gd(d, files)
	var bad := []
	for f in files:
		var g := load(f) as GDScript
		if g == null or not g.can_instantiate(): bad.append(f)
	check("T-HARNESS-all-project-scripts-compile", bad.is_empty() and files.size() > 10, "n=%d bad=%s" % [files.size(), bad])

## Final audit: no unexpected engine error of ANY type, and every registered expectation actually fired.
func t_harness_final_error_audit() -> void:
	var matched := 0
	for k in _errlog.matched: matched += int(_errlog.matched[k])
	for e in _errlog.unexpected:
		print("UNEXPECTED-ERROR type=%d msg=%s at %s:%d (%s)" % [e.type, e.msg, e.file, e.line, e.fn])
	for k in _errlog.unmet(): print("UNMET-EXPECTATION %s" % k)
	for w in _errlog.warnings: print("LOGGED-WARNING msg=%s at %s:%d" % [w.msg, w.file, w.line])
	check("T-HARNESS-no-unexpected-engine-errors", _errlog.unexpected.is_empty(), "errors=%d expected_matched=%d unexpected=%d warnings=%d" % [_errlog.errors.size(), matched, _errlog.unexpected.size(), _errlog.warnings.size()])
	check("T-HARNESS-every-expected-error-fired", _errlog.unmet().is_empty(), "unmet=%s" % str(_errlog.unmet()))

func _initialize() -> void:
	OS.add_logger(_errlog)
	t_harness_counts_script_errors()
	t_q_3d_view_layer()
	t_q_outline_no_shadow()
	t_q_elimination_view_data()
	t_spells_m2()
	t_spells_m3()
	t_quick_cast()
	t_g1_ac4_move_orders()
	t_g1_ac4_controls_unbound()
	t_pm35_fixture_guard()
	t_g1_ac5_continuous_dest()
	t_g1_ac6_start_and_steps()
	t_g1_ac6_no_old_timeline()
	t_g1_ac7_water()
	t_g1_ac9_no_rounding()
	t_g1_ac10_worst_case()
	t_g1_ac12_telegraph()
	t_g1_ac13_test_monkey()
	t_g1_ac14_camera()
	t_owner_arrow_walk()
	t_g1_ac15_hp()
	t_g1_ac15_float_death_ticks()
	t_g1_ac16_bar_bands()
	t_g1_ac16_hud_display_hp()
	t_round_end()
	t_g1_ac17_placement()
	t_g1_ac18_collision()
	t_g1_ac18_same_tick_pushout()
	t_g1_ac19_damage()
	t_g1_ac20_stump()
	t_g1_ac21_sinking()
	t_g1_ac22_art()
	t_g1_ac23_large_layout()
	t_g1_ac24_no_overlap()
	t_g1_ac25_walk_push()
	t_g1_ac26_character_data()
	t_g1_ac27_hp_tiers()
	t_g1_ac28_per_character_body()
	t_g1_ac29_roster_art()
	t_g1_ac30_select()
	t_g1_ac40_layout()
	t_g1_ac41_fallbacks()
	t_g1_ac11_no_seams_grass_floor()
	t_g1_ac38_n_qc1_log()
	t_g1_ac30_card_layout_fix_c()
	t_g1_ac32_start_rule()
	t_g1_ac33_countdown()
	t_g1_ac34_orders_stop_knockback()
	t_g1_ac35_edge_arrows()
	t_g1_ac35_glyphs_bearings_spread()
	t_release_strips_fixture_flags()
	t_g1_ac36_ui_art()
	t_g1_ac37_telegraph_arrow()
	t_spell_vfx()
	t_harness_final_error_audit()
	for s in _sims: s.spells = null
	_sims.clear()
	for c in root.get_children(): c.free()   # SpellFx3D nodes the tests parked under root (no autoloads in this project)
	print("RESULT passes=%d fails=%d" % [passes, fails])
	quit(1 if fails else 0)

## Simulation and SpellSystem reference each other (a RefCounted cycle in game code, reported separately), so a test-created
## Simulation is never freed by refcount. Tests track what they create and break the cycle once the run is over.
var _sims: Array[Simulation] = []
func track_sim(s: Simulation) -> Simulation:
	_sims.append(s)
	return s

func sim_with(n: int, positions: Array = [], obstacles := true, chars: Array = FIX) -> Simulation:
	var s := track_sim(Simulation.new())
	s.obstacles_enabled = obstacles
	var sp := positions if positions.size() == n else s.spawn_points(n)
	for i in n: s.add_player(sp[i], chars[i])
	s.start_round(sp)
	return s

func steps_of(a: ArenaState) -> Array:
	var out := []
	for l in a.log_lines:
		if l.begins_with("[server] step "):
			out.append([int(l.split("tick=")[1].split(" ")[0]), float(l.split("radius=")[1].split(" ")[0])])
	return out

func rock_of(s: Simulation) -> Obstacle:
	return s.obstacles.filter(func(o): return o.kind == "rock")[0]
func tree_of(s: Simulation) -> Obstacle:
	return s.obstacles.filter(func(o): return o.kind == "tree")[0]

func save_log(path: String, lines: Array) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	for l in lines: f.store_line(str(l))
	f.close()

# ---------------- G1-AC4 / AC5 (L: right-click move orders, A* pathing) ----------------
func t_g1_ac4_move_orders() -> void:
	var r := GameRules.new()
	var all_ok := true
	for cid in r.char_order:
		var walk := float(r.chars[cid].walk_wu_per_tick)
		for ang in [0.0, 37.0, 90.0, 225.0]:
			var s := sim_with(2, [C, C + Vector2(0, 200)], false, [cid, "cinder" if cid != "cinder" else "patch"])
			var p := s.players[0]
			var dest := C + Vector2.from_angle(deg_to_rad(ang)) * 150.0
			s.step({1: {"order": dest}})
			for i in 59: s.step()
			var disp := p.pos.distance_to(C)
			var ok := absf(disp - 60.0 * walk) <= 0.01 and absf((p.pos - C).angle() - deg_to_rad(ang if ang <= 180 else ang - 360)) < 1e-3
			all_ok = all_ok and ok
			if not ok: print("  %s %d disp=%.4f" % [cid, ang, disp])
	check("T-G1-AC4-all8-60ticks-eq-60xwalk-at-0-37-90-225", all_ok)
	# arrival: stops on the point, zero velocity after
	var s2 := sim_with(2, [C, C + Vector2(0, 200)], false)
	var p2 := s2.players[0]
	var tgt := C + Vector2(10.3, -4.1)
	s2.step({1: {"order": tgt}})
	for i in 20: s2.step()
	var at := p2.pos
	s2.step()
	check("T-G1-AC4-arrival-within-0.01-no-overshoot-zero-velocity", at.distance_to(tgt) <= 0.01 and p2.pos == at and not p2.order_active)
	# re-path mid-walk
	var s3 := sim_with(2, [C, C + Vector2(0, 200)], false)
	var p3 := s3.players[0]
	s3.step({1: {"order": C + Vector2(200, 0)}})
	for i in 29: s3.step()
	var b := p3.pos
	s3.step({1: {"order": p3.pos + Vector2(0, -100)}})
	var h := (p3.pos - b).normalized()
	check("T-G1-AC4-repath-new-heading-next-tick", h.is_equal_approx(Vector2(0, -1)), str(h))
	# destination behind the rock: path goes around it, no contact stall
	var s4 := sim_with(2)
	var rk := rock_of(s4)
	var p4 := s4.players[0]
	p4.pos = rk.pos + Vector2(0, 60)
	var goal := rk.pos + Vector2(0, -40)
	s4.step({1: {"order": goal}})
	var wps := p4.path.size()
	var min_gap := INF
	var ticks := 0
	while p4.order_active and ticks < 600:
		s4.step(); ticks += 1
		min_gap = minf(min_gap, p4.pos.distance_to(rk.pos) - rk.radius - p4.r)
	var straight := 100.0 / p4.walk_speed
	check("T-G1-AC4-path-around-rock-no-contact-stall", not p4.order_active and p4.pos.distance_to(goal) <= 0.01 and wps >= 2 and min_gap >= -1e-3 and ticks < straight * 1.6, "waypoints=%d ticks=%d min_gap=%.3f" % [wps, ticks, min_gap])
	# water destination accepted; outside bound clamped to start radius + 24
	var s5 := sim_with(2, [C, C + Vector2(0, 200)], false)
	s5.step({1: {"order": C + Vector2(300, 0)}})
	var in_water_ok := s5.players[0].order_active and s5.players[0].order_dest.is_equal_approx(C + Vector2(300, 0))
	s5.step({1: {"order": C + Vector2(1000, 0)}})
	check("T-G1-AC4-water-dest-accepted", in_water_ok)
	check("T-G1-AC4-dest-clamped-to-312", s5.players[0].order_dest.distance_to(C) <= 312.0 + 1e-3 and absf(s5.players[0].order_dest.distance_to(C) - 312.0) < 1e-3)
	save_log("res://logs/g1_ac4_orders.log", s4.order_log + s5.order_log)

func t_pm35_fixture_guard() -> void:
	expect_error('[server] REJECTED fixture-only flags on a live server: ["fixture-picks"]')
	expect_error('[server] REJECTED fixture-only flags on a live server: ["place"]')
	check("T-PM35-live-server-rejects-fixture-picks", FixtureGuard.reject_live({"fixture-picks": "patch,cinder", "players": "2"}) and FixtureGuard.reject_live({"place": "1:0:0"}))
	check("T-PM35-live-server-accepts-clean-args", not FixtureGuard.reject_live({"players": "2", "dummy-seed": "1"}))
	var sm := FileAccess.get_file_as_string("res://scripts/server/server_main.gd")
	var gm := FileAccess.get_file_as_string("res://scripts/client/game.gd")
	check("T-PM35-server-calls-guard-client-logs-fixture", sm.contains("FixtureGuard.reject_live(args)") and gm.contains("[fixture] proof fixture flags in use"))

func t_g1_ac4_controls_unbound() -> void:
	var r := GameRules.new()
	Controls.bind(r)
	var ok := true
	for k in [KEY_W, KEY_A, KEY_Q, KEY_Z, KEY_X, KEY_V, KEY_B, KEY_SPACE]: ok = ok and Controls.actions_for_key(k).is_empty()
	check("T-G1-AC4-W-A-Q-Z-X-V-B-Space-unbound", ok)
	# PM #46: no game action is a ui_* action and the client never reads ui_* actions
	var game_acts := InputMap.get_actions().filter(func(a): return ["stop", "move_left", "move_right", "move_up", "move_down"].has(String(a)) or String(a).begins_with("hotkey_"))
	var src := ""
	for f in ["game.gd", "select_view.gd", "arena_view.gd", "camera_rig.gd", "controls.gd"]: src += FileAccess.get_file_as_string("res://scripts/client/" + f)
	check("T-PM46-no-ui-action-bound-to-game-action", game_acts.size() == 9 and game_acts.all(func(a): return not String(a).begins_with("ui_")) and not (src.contains("pressed(\"ui_") or src.contains("get_axis(\"ui_") or src.contains("get_vector(\"ui_") or src.contains("released(\"ui_")))
	check("T-G1-AC4-S-is-stop-D-is-hotkey-not-move", Controls.actions_for_key(KEY_S) == [&"stop"] and Controls.actions_for_key(KEY_D) == [&"hotkey_d_pick"])
	# W/A/D held 60 ticks -> 0 displacement: those keys produce no sim command at all (no action), so the sim gets none
	var s := sim_with(2, [C, C + Vector2(0, 200)], false)
	for i in 60: s.step({})
	check("T-G1-AC4-WAD-60-ticks-zero-displacement", s.players[0].pos == C)

func t_g1_ac5_continuous_dest() -> void:
	var r := GameRules.new()
	var cam := CameraRig.new(r, 2)
	cam.start_on(C + Vector2(-144, 0))
	var mouse := Vector2(401.37, 122.61)
	var world := cam.screen_to_world(mouse)
	var s := sim_with(2)
	s.step({1: {"order": world}})
	check("T-G1-AC5-dest-equals-cursor-world-0.01", s.players[0].order_dest.distance_to(world) <= 0.01 and absf(world.x - roundf(world.x)) > 0.1, "dest=%s cursor_world=%s" % [s.players[0].order_dest, world])

# ---------------- G1-AC6 shrink (L: R 288/336, interval 140*sqrt) ----------------
func t_g1_ac6_start_and_steps() -> void:
	var r := GameRules.new()
	for pair in [[2,288.0],[3,288.0],[4,336.0],[5,336.0],[8,336.0]]:
		check("T-G1-AC6-start-radius-%dp" % pair[0], r.start_radius(pair[0]) == pair[1], str(r.start_radius(pair[0])))
	check("T-G1-AC6-spawn-ring-144-168", r.spawn_ring_radius(2) == 144.0 and r.spawn_ring_radius(4) == 168.0)
	for pair in [[2,198],[3,242],[4,280],[5,313],[6,343],[7,370],[8,396]]:
		check("T-G1-AC6-interval-%dalive" % pair[0], r.step_interval_ticks(pair[0]) == pair[1], str(r.step_interval_ticks(pair[0])))
	var a := ArenaState.new(r, 2, 0)
	for t in 6000: a.tick(t, 2)
	var st := steps_of(a)
	var want := []
	for k in range(1, 25): want.append([198 * k, 288.0 - 12.0 * k])
	check("T-G1-AC6-2p-24-steps-radius0-4752", str(st) == str(want) and a.radius == 0.0 and a.next_step_tick == -1, str(st.slice(0, 3)))
	var b := ArenaState.new(r, 4, 0)
	for t in 9000: b.tick(t, 4)
	var sb := steps_of(b)
	check("T-G1-AC6-4p-28-steps-336-first-280", sb.size() == 28 and sb[0] == [280, 324.0] and sb[-1] == [7840, 0.0], str(sb.slice(0, 2)))
	var e := ArenaState.new(r, 8, 0)
	for t in 400: e.tick(t, 8)
	check("T-G1-AC6-8p-first-step-396", steps_of(e).size() == 1 and steps_of(e)[0] == [396, 324.0])
	var c := ArenaState.new(r, 4, 0)
	var alive := 4
	for t in 1000:
		if t == 300: alive = 3
		c.tick(t, alive)
	check("T-G1-AC6-4p-elim-changes-only-next", steps_of(c).slice(0, 3) == [[280, 324.0], [560, 312.0], [802, 300.0]], str(steps_of(c).slice(0, 3)))
	save_log("res://logs/g1_ac6_server_2p.log", a.log_lines)
	save_log("res://logs/g1_ac6_server_4p.log", b.log_lines)

func t_g1_ac6_no_old_timeline() -> void:
	var txt := FileAccess.get_file_as_string("res://data/game_rules.json")
	var code := ""
	for f in ["res://scripts/shared/game_rules.gd", "res://scripts/shared/arena_state.gd", "res://scripts/shared/simulation.gd"]:
		code += FileAccess.get_file_as_string(f)
	var bad := false
	for tok in ["radius_keyframes", "final_shrink", "\"interval_base_ticks\": 240", "720"]:
		if txt.contains(tok) or code.contains(tok): bad = true
	check("T-G1-AC6-no-old-240-base-or-720-view-in-code-data", not bad)

func t_g1_ac7_water() -> void:
	# Patch at radius 288: dist 281 safe, 281.01 drains 0.15 HP (AMEND-O float HP)
	var s := sim_with(2, [C + Vector2(281, 0), C + Vector2(0, 100)])
	var s_b := sim_with(2, [C + Vector2(-281.01, 0), C + Vector2(0, 100)])
	s.step(); s_b.step()
	check("T-G1-AC7-patch-dist281-safe", s.players[0].hp == 100.0 and not s.players[0].in_water)
	check("T-G1-AC7-patch-dist281.01-drains-0.15", s_b.players[0].hp == 100.0 - 0.15 and s_b.players[0].in_water)
	var s3 := sim_with(3, [C + Vector2(283, 0), C, C + Vector2(0, 30)])
	s3.trace = true
	var deaths := []
	s3.eliminated.connect(func(id, t): if id == 1: deaths.append(t))
	for i in 700: s3.step()
	var died: int = deaths[0] if deaths.size() else -1
	check("T-G1-AC7-patch-death-667th-water-tick", died == 666 and s3.players[0].water_ticks == 667, "died=%d" % died)
	var lines := s3.trace_lines.filter(func(l): return l.contains("id=1 "))
	save_log("res://logs/g1_ac7_tick_trace.log", lines)
	# walk out after 100 ticks: 85 HP; same speed in and out of water
	var s4 := sim_with(2, [C + Vector2(282, 0), C + Vector2(0, 40)])
	for i in 100: s4.step()
	var hp100 := s4.players[0].hp
	s4.step({1: {"order": C + Vector2(150, 0)}})
	var speeds := []
	for i in 60:
		var b2 := s4.players[0].pos
		s4.step()
		speeds.append((s4.players[0].pos - b2).length())
	check("T-G1-AC7-walkout-85hp", absf(hp100 - 85.0) < 1e-9 and s4.players[0].hp == hp100 and not s4.players[0].in_water, "hp100=%.12f final=%.12f" % [hp100, s4.players[0].hp])
	check("T-G1-AC7-no-slow-in-water", speeds.all(func(v): return absf(v - 1.25) < 1e-4))

func t_g1_ac9_no_rounding() -> void:
	var s := sim_with(2, [C, C + Vector2(0, 100)], false)
	s.step({1: {"order": C + Vector2(100, 37)}})
	for i in 6: s.step()
	var p := s.players[0]
	var frac: float = p.pos.x - floor(p.pos.x)
	check("T-G1-AC9-sim-unrounded", frac > 0.001 and frac < 0.999, "pos=(%.6f,%.6f) render=%s" % [p.pos.x, p.pos.y, p.pos.round()])

# ---------------- G1-AC10 worst case (L: 5320 / 5318 / 5220) ----------------
# Worst case = latest round end over the idle arrangements (logged in DEVIATIONS):
# touching pair on one line through C, a at C-x, b at C+(ra+rb-x), x swept 0..ra+rb in 0.5 WU steps
func idle_pair_end(a: String, b: String) -> Array:
	var r := GameRules.new()
	var ra: float = r.chars[a]["r"]
	var rb: float = r.chars[b]["r"]
	var best := []
	var xs := []
	for k in int((ra + rb) * 2.0) + 1: xs.append(k * 0.5)
	for x in xs:
		var res := idle_pair_at(a, b, C + Vector2(-x, 0), C + Vector2(ra + rb - x, 0))
		if best.is_empty() or (res[1].size() and (best[1].is_empty() or res[1][0][0] > best[1][0][0])): best = res
	return best

func idle_pair_at(a: String, b: String, pa: Vector2, pb: Vector2) -> Array:
	var s := sim_with(2, [pa, pb], true, [a, b])
	var e := []
	s.round_ended.connect(func(t, w): e.append([t, w]))
	for i in 7000:
		s.step()
		if s.round_over: break
	return [s, e]

func t_g1_ac10_worst_case() -> void:
	var out := []
	for c in [["boulder", "patch", 5320], ["kip", "flick", 5318], ["patch", "cinder", 5220]]:
		var res := idle_pair_end(c[0], c[1])
		var e: Array = res[1]
		check("T-G1-AC10-%s-%s-ends-%d" % [c[0], c[1], c[2]], e.size() == 1 and e[0][0] == c[2], str(e))
		out.append("[fixture] T-G1-AC10 %s+%s round_end=%s" % [c[0], c[1], str(e)])
		out.append_array(res[0].arena.log_lines.slice(-3))
	# all unique pairs: the max end tick is 5320
	var r := GameRules.new()
	var worst := 0
	var worst_pair := ""
	for i in r.char_order.size():
		for j in range(i + 1, r.char_order.size()):
			var res := idle_pair_end(r.char_order[i], r.char_order[j])
			var e: Array = res[1]
			if e.size() and e[0][0] > worst: worst = e[0][0]; worst_pair = r.char_order[i] + "+" + r.char_order[j]
	check("T-G1-AC10-all-pairs-worst-5320", worst == 5320, "%d %s" % [worst, worst_pair])
	out.append("[fixture] all 28 unique pairs worst=%d (%s)" % [worst, worst_pair])
	save_log("res://logs/g1_ac10_worst_case.log", out)

func t_g1_ac12_telegraph() -> void:
	var r := GameRules.new()
	var a := ArenaState.new(r, 2, 0)
	var on := []
	var rad := {}
	for t in 500:
		a.tick(t, 2)
		if a.telegraphing(t): on.append(t)
		if t == 197 or t == 198: rad[t] = a.radius
	var first := on.filter(func(x): return x < 198)
	check("T-G1-AC12-60-ticks-138-197", first.size() == 60 and first[0] == 138 and first[-1] == 197)
	check("T-G1-AC12-drop-on-step-tick-not-early", rad[197] == 288.0 and rad[198] == 276.0)

func t_g1_ac13_test_monkey() -> void:
	var paths := []
	for run in 2:
		var s := sim_with(2)
		var d := DummyDriver.new(s.rules, 7)
		var path := []
		for i in 1200:
			s.step({2: d.command_for(s.players[1], s.tick_n, s.arena.radius)})
			path.append(s.players[1].pos)
		paths.append(path)
	var moved: bool = paths[0][0].distance_to(paths[0][600]) > 1.0
	check("T-G1-AC13-test-monkey-move-orders-deterministic", paths[0] == paths[1] and moved)
	var s2 := sim_with(2)
	var d2 := DummyDriver.new(s2.rules, 8)
	var p8 := []
	for i in 600:
		s2.step({2: d2.command_for(s2.players[1], s2.tick_n, s2.arena.radius)})
		p8.append(s2.players[1].pos)
	check("T-G1-AC13-other-seed-differs", p8 != paths[0].slice(0, 600))
	check("T-G1-AC13-orders-through-command-path", s2.order_log.any(func(l): return l.contains("id=2 seq=")))

# ---------------- G1-AC14 camera (L) ----------------
func sim_hash(s: Simulation) -> String:
	var h := ""
	for p in s.players: h += "%.6f,%.6f,%s;" % [p.pos.x, p.pos.y, p.hp]
	return h + str(s.arena.radius)

func t_g1_ac14_camera() -> void:
	# G1-AC14 as amended by the owner 2026-10-28 (Warlock Sage): follow camera, no pan.
	var r := GameRules.new()
	var f: Dictionary = r.cam.follow
	check("T-G1-AC14o-data-deadzone8-ease0.15-beyond20-hold60", float(f.deadzone_wu) == 8.0 and float(f.ease_fraction_per_tick) == 0.15 and float(f.bounds_wu_beyond_current_radius) == 20.0 and int(f.death_hold_ticks) == 60 and not r.cam.has("pan_speed_wu_per_tick") and not r.cam.has("edge_scroll_margin_px"))
	var s := sim_with(2)
	var cam := CameraRig.new(r, 2)
	cam.start_on(s.players[0].pos); cam.follow_id = 1
	check("T-G1-AC14-round-start-centre-own-monkey", cam.centre == s.players[0].pos)
	# deadzone: target 8 WU away -> no move; 8.01 -> moves 0.15 x 0.01
	var c1 := CameraRig.new(r, 2); c1.start_on(C); c1.follow_id = 1
	var s1 := sim_with(2, [C + Vector2(8, 0), C + Vector2(0, 100)], false)
	c1.follow_tick(s1.players, s1.arena.radius)
	var in_dz := c1.centre == C
	s1.players[0].pos = C + Vector2(8.01, 0)
	c1.follow_tick(s1.players, s1.arena.radius)
	check("T-G1-AC14o-deadzone-8", in_dz and absf(c1.centre.x - (C.x + 0.0015)) < 1e-4, "%s in_dz=%s p=%s" % [c1.centre, in_dz, s1.players[0].pos])
	# ease: 0.15 of the remaining gap beyond the deadzone per tick
	var c2 := CameraRig.new(r, 2); c2.start_on(C); c2.follow_id = 1
	s1.players[0].pos = C + Vector2(108, 0)
	c2.follow_tick(s1.players, s1.arena.radius)
	var e1 := absf(c2.centre.x - (C.x + 15.0)) < 1e-9
	c2.follow_tick(s1.players, s1.arena.radius)
	check("T-G1-AC14o-ease-0.15-of-gap", e1 and absf(c2.centre.x - (C.x + 15.0 + 0.15 * 85.0)) < 1e-9, str(c2.centre))
	# converges to within the deadzone of a walking monkey
	var s3 := sim_with(2, [C, C + Vector2(0, 150)], false)
	var c3 := CameraRig.new(r, 2); c3.start_on(C); c3.follow_id = 1
	for i in 120:
		s3.step({1: {"key_walk": Vector2(1, 0)}}); c3.follow_tick(s3.players, s3.arena.radius)
	for i in 120:
		s3.step({}); c3.follow_tick(s3.players, s3.arena.radius)
	check("T-G1-AC14o-follows-walking-monkey", c3.centre.distance_to(s3.players[0].pos) <= 8.01 and c3.centre.x > C.x + 100.0, "cam=%s p=%s" % [c3.centre, s3.players[0].pos])
	# clamp to the CURRENT radius + 20, recomputed as the arena shrinks
	var s4 := sim_with(2, [C + Vector2(400, 0), C + Vector2(0, 100)], false)
	var c4 := CameraRig.new(r, 2); c4.start_on(C); c4.follow_id = 1
	for i in 300: c4.follow_tick(s4.players, 288.0)
	var at288 := absf(c4.centre.distance_to(C) - 308.0) < 1e-6
	c4.follow_tick(s4.players, 100.0)
	check("T-G1-AC14o-clamp-current-radius-plus-20", at288 and absf(c4.centre.distance_to(C) - 120.0) < 1e-6, str(c4.centre))
	# death: hold 60 ticks on the death spot, then (no ally in FFA) arena centre
	var s5 := sim_with(2, [C + Vector2(50, 0), C + Vector2(-50, 0)], false)
	var c5 := CameraRig.new(r, 2); c5.start_on(C + Vector2(50, 0)); c5.follow_id = 1
	var p1: PlayerState = s5.players[0]
	p1.alive = false
	var spot := p1.pos
	var held := true
	for i in 60:
		c5.follow_tick(s5.players, 288.0)
		held = held and c5.target == spot
		p1.pos = C + Vector2(200, 0)   # body moved after death must not matter
	c5.follow_tick(s5.players, 288.0)
	check("T-G1-AC14o-death-hold-60-then-centre-no-ally", held and c5.target == C, str(c5.target))
	# ally: same non-zero team -> follow it after the hold
	var s6 := sim_with(3, [C + Vector2(50, 0), C + Vector2(-50, 0), C + Vector2(0, 60)], false)
	s6.players[0].team = 1; s6.players[2].team = 1
	var c6 := CameraRig.new(r, 3); c6.start_on(C); c6.follow_id = 1
	s6.players[0].alive = false
	for i in 61: c6.follow_tick(s6.players, 288.0)
	check("T-G1-AC14o-death-then-living-ally", c6.follow_id == 3 and c6.target == s6.players[2].pos)
	check("T-G1-AC14-640x360-integer-no-zoom", r.view_size(2) == Vector2i(640, 360) and r.view_size(8) == Vector2i(640, 360) and not FileAccess.get_file_as_string("res://scenes/main.tscn").contains("zoom"))
	check("T-G1-AC14o-no-arrow-pan-actions", not InputMap.has_action("cam_left") and not FileAccess.get_file_as_string("res://scripts/client/game.gd").contains("cam.step("))
	var sa := sim_with(2); var sb := sim_with(2)
	var da := DummyDriver.new(sa.rules, 3); var db := DummyDriver.new(sb.rules, 3)
	var cb := CameraRig.new(r, 2); cb.start_on(sb.players[0].pos); cb.follow_id = 1
	for i in 600:
		sa.step({2: da.command_for(sa.players[1], sa.tick_n, sa.arena.radius)})
		cb.follow_tick(sb.players, sb.arena.radius)
		sb.step({2: db.command_for(sb.players[1], sb.tick_n, sb.arena.radius)})
	check("T-G1-AC14-sim-hash-identical-with-600-ticks-follow", sim_hash(sa) == sim_hash(sb))
	var h0 := sim_hash(sb)
	sb.players[0].hp += 1e-9
	var hp_seen := sim_hash(sb) != h0
	sb.players[0].hp -= 1e-9
	sb.players[0].pos.x += 0.001
	check("T-G1-AC14-sim-hash-detects-perturbation", hp_seen and sim_hash(sb) != h0 and h0.contains(";") and h0.length() > 40, "hash=%s" % h0)

# Owner change 2026-10-28 (Warlock Sage), amends G1-AC4: arrow keys walk.
func t_owner_arrow_walk() -> void:
	var r := GameRules.new()
	Controls.bind(r)
	check("T-G1-AC4o-arrows-bound-to-move", Controls.actions_for_key(KEY_LEFT) == [&"move_left"] and Controls.actions_for_key(KEY_RIGHT) == [&"move_right"] and Controls.actions_for_key(KEY_UP) == [&"move_up"] and Controls.actions_for_key(KEY_DOWN) == [&"move_down"])
	var ok := true
	var detail := ""
	for d in [Vector2(1,0), Vector2(-1,0), Vector2(0,1), Vector2(0,-1), Vector2(1,1), Vector2(-1,1), Vector2(1,-1), Vector2(-1,-1)]:
		for ci in FIX.size():
			var s := sim_with(2, [C, C + Vector2(0, 250)], false, [FIX[ci], "cinder"])
			for i in 60: s.step({1: {"key_walk": d}})
			var p: PlayerState = s.players[0]
			var want: Vector2 = C + d.normalized() * p.walk_speed * 60.0
			if p.pos.distance_to(want) > 0.01: ok = false; detail = "%s %s %s" % [FIX[ci], d, p.pos]
	check("T-G1-AC4o-8dir-normalized-60-ticks-eq-60xwalk-all-8-monkeys", ok, detail)
	# same speed as a right-click move
	var sk := sim_with(2, [C, C + Vector2(0, 250)], false); var so := sim_with(2, [C, C + Vector2(0, 250)], false)
	so.step({1: {"order": C + Vector2(200, 0)}}); sk.step({1: {"key_walk": Vector2(1, 0)}})
	for i in 29: so.step({}); sk.step({1: {"key_walk": Vector2(1, 0)}})
	check("T-G1-AC4o-key-speed-equals-order-speed", sk.players[0].pos.distance_to(so.players[0].pos) < 1e-9)
	# key press cancels the order; releasing does not resume it
	var sc := sim_with(2, [C, C + Vector2(0, 250)], false)
	sc.step({1: {"order": C + Vector2(200, 0)}})
	for i in 5: sc.step({})
	sc.step({1: {"key_walk": Vector2(0, -1)}})
	var cancelled := not sc.players[0].order_active
	var y0 := sc.players[0].pos
	for i in 10: sc.step({})
	check("T-G1-AC4o-key-press-cancels-move-order", cancelled and sc.players[0].pos == y0)
	# release -> stop (zero velocity next tick)
	var sr := sim_with(2, [C, C + Vector2(0, 250)], false)
	for i in 10: sr.step({1: {"key_walk": Vector2(1, 0)}})
	var q := sr.players[0].pos
	sr.step({})
	check("T-G1-AC4o-release-stops", sr.players[0].pos == q and sr.players[0].walk == Vector2.ZERO)
	# right-click still works (and is not cancelled by keys that stay held)
	var sh := sim_with(2, [C, C + Vector2(0, 250)], false)
	sh.step({1: {"key_walk": Vector2(1, 0)}})
	sh.step({1: {"key_walk": Vector2(1, 0), "order": C + Vector2(0, -100)}})
	var kept := sh.players[0].order_active
	for i in 200: sh.step({})
	check("T-G1-AC4o-rmb-still-works-held-key-does-not-cancel", kept and sh.players[0].pos.distance_to(C + Vector2(0, -100)) < 50.0 + 0.01 and not sh.players[0].order_active)
	# countdown: arrow keys ignored like every command
	var sd := sim_with(2, [C, C + Vector2(0, 250)], false)
	sd.begin_countdown()
	for i in 30: sd.step({1: {"key_walk": Vector2(1, 0)}})
	check("T-G1-AC4o-countdown-ignores-keys", sd.players[0].pos == C)
	# W/A/D still produce nothing
	var sw := sim_with(2, [C, C + Vector2(0, 200)], false)
	for i in 60: sw.step({})
	check("T-G1-AC4-WAD-60-ticks-zero-displacement-still", sw.players[0].pos == C and Controls.actions_for_key(KEY_W).is_empty() and Controls.actions_for_key(KEY_A).is_empty())

# ---------------- HP ----------------
func t_g1_ac15_hp() -> void:
	var s := sim_with(2, [C + Vector2(282, 0), C])
	check("T-G1-AC15-patch-cinder-start-100", s.players[0].hp == 100.0 and s.players[1].hp == 100.0)
	for i in 10: s.step()
	s.step({1: {"order": C + Vector2(200, 0)}})
	for i in 20: s.step()
	var hp := s.players[0].hp
	for i in 600: s.step()
	check("T-G1-AC15-no-regen-600", hp < 100.0 and s.players[0].hp == hp, "hp=%.6f" % hp)
	s.start_round(s.spawn_points(2))
	check("T-G1-AC15-reset-next-round", s.players[0].hp == 100.0 and s.arena.radius == 288.0)
	var s2 := sim_with(3, [C + Vector2(288, 0), C + Vector2(0, -30), C + Vector2(0, 30)])
	s2.players[0].hp = 0.3
	var ticks := []
	s2.eliminated.connect(func(id, t): ticks.append(t))
	s2.step(); var hp_a := s2.players[0].hp; var alive_a := s2.players[0].alive
	s2.step()
	check("T-G1-AC15-elim-at-exactly-0", absf(hp_a - 0.15) < 1e-9 and alive_a and s2.players[0].hp <= 0.0 and not s2.players[0].alive and ticks == [1])

func t_g1_ac15_float_death_ticks() -> void:
	# AMEND-O G1-AC15: water death after ceil(HP / 0.15) water ticks, from the float sequence (85/100/115 -> 567/667/767)
	var r := GameRules.new()
	var got := []
	for hp0 in [85.0, 100.0, 115.0]:
		var h: float = hp0
		var n := 0
		while h > 0.0:
			h -= r.drain_hp
			n += 1
		got.append(n)
	var h100 := 100.0
	for i in 666: h100 -= r.drain_hp
	check("T-G1-AC15-float-water-death-567-667-767", got == [567, 667, 767] and h100 > 0.0 and h100 - r.drain_hp <= 0.0 and r.drain_hp == 0.15, str(got))

func t_g1_ac16_bar_bands() -> void:
	var r := GameRules.new()
	var want := {115.0: "green", 61.0: "green", 60.001: "green", 60.0: "yellow", 59.95: "yellow", 31.0: "yellow", 30.001: "yellow", 30.0: "red", 0.01: "red", 0.0: "red"}
	var ok := true
	for k in want: ok = ok and r.bar_band(k) == want[k]
	check("T-G1-AC16-bands-61-60-31-30-absolute", ok)

func t_g1_ac16_hud_display_hp() -> void:
	var cases := {115.0: 115, 100.0: 100, 99.85: 100, 61.0: 61, 60.001: 61, 59.95: 60, 1.0: 1, 0.15: 1, 0.01: 1, 0.0: 0, -0.05: 0}
	var ok := true
	for k in cases: ok = ok and GameRules.display_hp(k) == cases[k]
	check("T-G1-AC16-hud-hp-ceil-59.95-shows-60-yellow-0.01-shows-1", ok and GameRules.display_hp(59.95) == 60 and GameRules.new().bar_band(59.95) == "yellow" and GameRules.display_hp(0.01) == 1)

func t_round_end() -> void:
	var s := sim_with(2, [C + Vector2(-1, 0), C + Vector2(1, 0)])
	s.players[0].hp = 50.0
	var e := []
	s.round_ended.connect(func(t, w): e.append([t, w]))
	for i in 7000: s.step()
	check("T-ROUND-END-unequal-hp-winner", e.size() == 1 and e[0][1] == 2, str(e))
	var steps_after := steps_of(s.arena).filter(func(x): return x[0] > s.round_end_tick).size()
	check("T-ROUND-END-no-step-after", steps_after == 0 and s.arena.stopped)

# ---------------- obstacles (D, positions per L) ----------------
func t_g1_ac17_placement() -> void:
	for n in [2, 3]:
		var s := sim_with(n)
		var r := rock_of(s); var t := tree_of(s)
		var sp := s.spawn_points(n)
		check("T-G1-AC17-%dp-D-pair-rock-230.4-up-tree-100.8-down" % n, s.obstacles.size() == 2 and absf(r.pos.distance_to(C) - 230.4) < 1e-3 and absf(r.pos.x - C.x) < 1e-3 and r.pos.y < C.y and absf(t.pos.distance_to(C) - 100.8) < 1e-3 and t.pos.y > C.y and r.radius == 10.0 and t.radius == 6.0)
		if n == 2:
			var dr := [r.pos.distance_to(sp[0]), r.pos.distance_to(sp[1])]
			var dt := [t.pos.distance_to(sp[0]), t.pos.distance_to(sp[1])]
			check("T-G1-AC17-rock-271.7-tree-175.8-from-each-spawn", dr.all(func(x): return absf(x - 271.7) < 0.05) and dt.all(func(x): return absf(x - 175.8) < 0.05), "%s %s" % [dr, dt])
			var gap := r.pos.distance_to(t.pos) - r.radius - t.radius
			check("T-G1-AC17-315.2-edge-to-edge", absf(gap - 315.2) < 1e-3, "%.3f" % gap)

## Fixture monkey = Patch (P1); Cinder (P2) parked far away.
func kb_fixture(kind: String, kb: Vector2, n: Vector2, gap := 0.5) -> Array:
	var s := sim_with(2, [C, C + Vector2(-100, 0)])
	var o := rock_of(s) if kind == "rock" else tree_of(s)
	var p := s.players[0]
	p.pos = o.pos + n * (o.radius + p.r + gap)
	p.kb = kb
	s.step()
	return [s, o, p]

func t_g1_ac18_collision() -> void:
	for kind in ["rock", "tree"]:
		var f := kb_fixture(kind, Vector2(0, -2.0), Vector2(0, 1))
		var p: PlayerState = f[2]
		check("T-G1-AC18-%s-headon-2.0-to-1.0" % kind, (p.kb / 0.978).is_equal_approx(Vector2(0, 1.0)), str(p.kb / 0.978))
	var n45 := Vector2(1, 1).normalized()
	var f2 := kb_fixture("rock", Vector2(-2, 0), n45)
	var o45: Obstacle = f2[1]; var p45: PlayerState = f2[2]
	var v := Vector2(-2, 0)
	var nc := (p45.pos - o45.pos).normalized()
	var vn := v.dot(nc)
	var want := (v - vn * nc) + (-0.5 * vn) * nc
	check("T-G1-AC18-45deg-keeps-tangential", (p45.kb / 0.978).is_equal_approx(want), "got=%s want=%s" % [p45.kb / 0.978, want])
	# injected walk velocity into the rock / tree (L: move orders path around, so the fixture injects the walk)
	for kind in ["rock", "tree"]:
		var s := sim_with(2, [C, C + Vector2(-100, 0)])
		var o := rock_of(s) if kind == "rock" else tree_of(s)
		var p := s.players[0]
		var side := 0.5 if kind == "rock" else -0.5
		p.pos = o.pos + Vector2(side, 30)
		var min_d := 1e9
		for i in 60:
			s.step({1: {"walk_dir": Vector2(0, -1)}} if i == 0 else {})
			min_d = minf(min_d, p.pos.distance_to(o.pos))
		var slid := (p.pos.x - o.pos.x) * signf(side) > 3.0
		check("T-G1-AC18-%s-walk-blocked-and-slides" % kind, min_d >= o.radius + p.r - 1e-4 and slid and p.hp == 100.0, "min_d=%.4f dx=%.2f" % [min_d, p.pos.x - o.pos.x])
	var s3 := sim_with(2)
	var d := DummyDriver.new(s3.rules, 3)
	var pen := false
	for i in 3000:
		s3.step({2: d.command_for(s3.players[1], s3.tick_n, s3.arena.radius)})
		for o in s3.obstacles:
			if o.collides() and s3.players[1].pos.distance_to(o.pos) < o.radius + s3.players[1].r - 1e-4: pen = true
	check("T-G1-AC18-test-monkey-same-collision-no-penetration", not pen)

func t_g1_ac18_same_tick_pushout() -> void:
	var s := sim_with(2, [C, C + Vector2(-100, 0)])
	var o := rock_of(s)
	var p := s.players[0]
	p.pos = o.pos + Vector2(0, 5)
	s.step()
	check("T-G1-AC18-injected-overlap-resolved-same-tick", p.pos.distance_to(o.pos) >= 17.0 - 1e-4 and p.hp == 100.0, "d=%.4f" % p.pos.distance_to(o.pos))

func t_g1_ac19_damage() -> void:
	var r := GameRules.new()
	var cases := [[2.0, 2.653], [1.4, 0.0], [1.56, 0.0], [2.56, 4.0], [3.56, 5.657], [9.0, 10.0], [1.25, 0.0]]
	var ok := true
	for c in cases: ok = ok and absf(r.collision_damage_hp(c[0]) - c[1]) < 0.001
	check("T-G1-AC19-formula-table", ok)
	var f := kb_fixture("rock", Vector2(0, -2.0), Vector2(0, 1))
	var d20: float = GameRules.new().collision_damage_hp(2.0)
	check("T-G1-AC19-rock-2.0-damage-2.653-dp-float", absf(d20 - 2.653) < 0.001 and f[2].hp == 100.0 - d20 and f[2].dp == d20)
	var f2 := kb_fixture("rock", Vector2(0, -1.4), Vector2(0, 1))
	check("T-G1-AC19-rock-1.4-no-damage", f2[2].hp == 100.0 and f2[2].dp == 0.0)
	var f3 := kb_fixture("tree", Vector2(0, -2.56), Vector2(0, 1))
	check("T-G1-AC19-tree-2.56-both-take-4", absf(f3[2].hp - 96.0) < 1e-6 and absf(f3[1].hp - 26.0) < 1e-6 and f3[2].hp == 100.0 - (100.0 - f3[2].hp))
	var f4 := kb_fixture("rock", Vector2(0, -9.0), Vector2(0, 1), 0.1)
	check("T-G1-AC19-9.0-cap-10", f4[2].hp == 90.0)
	var f5 := kb_fixture("rock", Vector2(0, -1.56), Vector2(0, 1))
	check("T-G1-AC19-1.56-no-damage", f5[2].hp == 100.0)

func t_g1_ac20_stump() -> void:
	var s := sim_with(2, [C, C + Vector2(-100, 0)])
	var t := tree_of(s)
	var p := s.players[0]
	var hits := 0
	while t.hp > 0.0 and hits < 10:
		p.pos = t.pos + Vector2(0, 13.2)
		p.kb = Vector2(0, -9.0)
		s.step()
		p.kb = Vector2.ZERO
		hits += 1
	check("T-G1-AC20-3-cap-hits-to-stump", hits == 3 and t.hp <= 0.0 and t.is_stump() and not t.collides())
	p.pos = t.pos + Vector2(0, 20)
	var min_d := 1e9
	s.step({1: {"order": t.pos + Vector2(0, -20)}})
	for i in 40:
		s.step()
		min_d = minf(min_d, p.pos.distance_to(t.pos))
	check("T-G1-AC20-walk-through-stump", min_d < 1.0, "min_d=%.3f" % min_d)
	s.start_round(s.spawn_points(2))
	check("T-G1-AC20-reset-30hp", t.hp == 30.0 and t.collides() and not t.sunk)
	save_log("res://logs/g1_ac20_tree_state.log", s.obstacle_log)

func t_g1_ac21_sinking() -> void:
	var s := sim_with(2, [C + Vector2(-1, 0), C + Vector2(1, 0)])
	for i in 3300: s.step()
	var L := "\n".join(s.obstacle_log)
	check("T-G1-AC21-rock-telegraph-930-removed-990-step5", L.contains("obstacle telegraph start rock#1 tick=930 step_tick=990") and L.contains("obstacle removed (sunk) rock#1 tick=990 radius=228.0"))
	check("T-G1-AC21-tree-telegraph-3108-removed-3168-step16", L.contains("obstacle telegraph start tree#2 tick=3108 step_tick=3168") and L.contains("obstacle removed (sunk) tree#2 tick=3168 radius=96.0"))
	check("T-G1-AC21-no-obstacle-in-water", s.obstacles.all(func(o): return o.sunk or o.pos.distance_to(C) <= s.arena.radius))
	s.start_round(s.spawn_points(2))
	check("T-G1-AC21-reset-restores", s.obstacles.all(func(o): return not o.sunk and o.hp == o.max_hp))
	save_log("res://logs/g1_ac21_obstacle_sink.log", s.obstacle_log + s.arena.log_lines)
	# 3p and 4p fixture sink ticks (L table)
	for c in [[3, 1210, 3872], [4, 1680, 5320]]:
		var ring := []
		for i in c[0]: ring.append(C + Vector2.from_angle(TAU * i / c[0]) * 12.0)
		var s2 := sim_with(c[0], ring)
		for i in c[2] + 2: s2.step()
		var L2 := "\n".join(s2.obstacle_log)
		check("T-G1-AC21-%dp-rock-%d-tree-%d" % c, L2.contains("rock#1 tick=%d" % c[1]) and L2.contains("removed (sunk) tree") and L2.contains("tick=%d radius" % c[2]), "")

func t_g1_ac22_art() -> void:
	var ok := true
	for pair in [["prop_rock_sheet", Vector2(120, 28)], ["prop_tree_trunk_sheet", Vector2(100, 24)], ["prop_stump_sheet", Vector2(32, 16)], ["prop_canopy_sheet", Vector2(128, 56)]]:
		var t: Texture2D = load("res://art/sprites/props/%s.png" % pair[0])
		ok = ok and t != null and t.get_size() == pair[1]
	check("T-G1-AC22-prop-sheets-load", ok)

func t_g1_ac23_large_layout() -> void:
	for n in [4, 5, 8]:
		var s := sim_with(n)
		var sp := s.spawn_points(n)
		var rocks := s.obstacles.filter(func(o): return o.kind == "rock")
		var trees := s.obstacles.filter(func(o): return o.kind == "tree")
		var ok: bool = s.arena.radius == 336.0 and absf(sp[0].distance_to(C) - 168.0) < 1e-3 and rocks.size() == n and trees.size() == (n if n == 4 else 0)
		for o in rocks: ok = ok and absf(o.pos.distance_to(C) - 268.8) < 1e-3
		for o in trees: ok = ok and absf(o.pos.distance_to(C) - 117.6) < 1e-3
		var ids := s.players.map(func(p): return p.char_id)
		var uniq := {}
		for i in ids: uniq[i] = true
		ok = ok and uniq.size() == n and s.rules.view_size(n) == Vector2i(640, 360)
		check("T-G1-AC23-%dp-R336-layout-unique-roster-640x360" % n, ok, str(ids))
	# edge arrows to every off-screen monkey at 8p from P1's start camera
	var s8 := sim_with(8)
	var r := GameRules.new()
	var cam := CameraRig.new(r, 8); cam.start_on(s8.players[0].pos)
	var vr := cam.view_rect()
	var off := 0; var arrows := 0
	for p in s8.players.slice(1):
		if not vr.has_point(p.pos): off += 1
		if Indicators.edge_arrow(vr, p.pos, 10.0) != null: arrows += 1
	check("T-G1-AC23-8p-arrow-for-every-offscreen-monkey", off > 0 and arrows == off, "offscreen=%d arrows=%d" % [off, arrows])

# ---------------- H / K bodies ----------------
func t_g1_ac24_no_overlap() -> void:
	var s := sim_with(2, [C + Vector2(-6, 0), C + Vector2(6, 0)], false)
	s.step()
	check("T-G1-AC24-patch-cinder-2wu-overlap-splits-1-1", s.players[0].pos.is_equal_approx(C + Vector2(-7, 0)) and s.players[1].pos.is_equal_approx(C + Vector2(7, 0)))
	# fixture 3: crossing move orders, both monkeys
	var s2 := sim_with(2, [C + Vector2(-60, 3), C + Vector2(60, -3)])
	var minp := INF
	var lines := []
	s2.step({1: {"order": C + Vector2(80, -3)}, 2: {"order": C + Vector2(-80, 3)}})
	for i in 300:
		var cmd := {}
		if i == 150: cmd = {1: {"order": C + Vector2(-80, 20)}, 2: {"order": C + Vector2(80, -20)}}
		s2.step(cmd)
		var m := s2.min_pair_gap()
		minp = minf(minp, m)
		var p1 := s2.players[0]; var p2 := s2.players[1]
		lines.append("tick=%d min_gap=%.4f p1=(%.3f,%.3f) p2=(%.3f,%.3f)" % [s2.tick_n - 1, m, p1.pos.x, p1.pos.y, p2.pos.x, p2.pos.y])
	save_log("res://logs/g1_ac24_min_pair_distance.log", lines)
	check("T-G1-AC24-crossing-orders-min-gap-ge-minus-0.001", minp >= -0.001, "min=%.4f" % minp)

func t_g1_ac25_walk_push() -> void:
	var s := sim_with(2, [C + Vector2(-14, 0), C], false)
	var x0 := s.players[1].pos.x
	s.step({1: {"order": C + Vector2(100, 0)}})
	for i in 59: s.step()
	var pushed := s.players[1].pos.x - x0
	check("T-G1-AC25-order-push-37.5-over-60", absf(pushed - 37.5) <= 0.01 and s.players[0].hp == 100.0 and s.players[1].dp == 0.0, "pushed=%.4f" % pushed)
	var s2 := sim_with(2, [C + Vector2(-14, 0), C], false)
	var a := s2.players[0]; var b := s2.players[1]
	var b0 := b.pos; var a0 := a.pos
	s2.step({1: {"order": a.pos + Vector2.from_angle(deg_to_rad(60)) * 100.0}})
	check("T-G1-AC25-60deg-order-push-0.3125-slide-1.0825", absf((b.pos - b0).x - 0.3125) < 1e-3 and absf((a.pos - a0).y - 1.0825) < 1e-3, "push=%.4f slide=%.4f" % [(b.pos - b0).x, (a.pos - a0).y])
	var s3 := sim_with(2, [C + Vector2(-7, 0), C + Vector2(7, 0)], false)
	s3.step({1: {"order": C + Vector2(100, 0)}, 2: {"order": C + Vector2(-100, 0)}})
	for i in 59: s3.step()
	var mid := (s3.players[0].pos + s3.players[1].pos) / 2.0
	check("T-G1-AC25-head-on-crossing-orders-stall-orders-active", absf(mid.x - C.x) <= 0.01 and s3.players[0].order_active and s3.players[1].order_active, "drift=%.4f" % (mid.x - C.x))

func t_g1_ac26_character_data() -> void:
	var r := GameRules.new()
	var want := {"boulder": [115, 1.05, 1.40, 9.0], "brutus": [115, 1.15, 1.20, 8.5], "tuck": [115, 1.10, 1.20, 8.0], "patch": [100, 1.25, 1.00, 7.0], "cinder": [100, 1.25, 1.00, 7.0], "sage": [85, 1.25, 0.92, 6.5], "flick": [85, 1.35, 0.90, 6.0], "kip": [85, 1.45, 0.85, 5.5]}
	var ok := r.char_order.size() == 8
	for k in want:
		var e: Dictionary = r.chars[k]
		ok = ok and int(e.hp) == want[k][0] and is_equal_approx(float(e.walk_wu_per_tick), want[k][1]) and is_equal_approx(float(e.mass), want[k][2]) and is_equal_approx(float(e.r), want[k][3])
	check("T-G1-AC26-8-records-exact-stats", ok)
	check("T-G1-AC26-no-default-or-generic-record", not r.chars.has("default") and not r.chars.has("generic") and not FileAccess.file_exists("res://data/player_state.json"))
	check("T-G1-AC26-mass-0.84-rejected-0.85-1.5-accepted", not r.mass_ok(0.84) and r.mass_ok(0.85) and r.mass_ok(1.5) and not r.mass_ok(1.51))
	# a data file with a 0.84 record: that record is rejected at load
	var d := DataLoader.load_json("res://data/characters.json")
	d.characters.kip.mass = 0.84
	var tmp := FileAccess.open("user://chars_bad.json", FileAccess.WRITE); tmp.store_string(JSON.stringify(d)); tmp.close()
	expect_error("character kip mass 0.84 outside range")
	var r2 := GameRules.new("res://data/game_rules.json", "user://chars_bad.json")
	check("T-G1-AC26-load-rejects-0.84-record", not r2.chars.has("kip") and r2.chars.size() == 7)

func t_g1_ac27_hp_tiers() -> void:
	for c in [["boulder", 767], ["patch", 667], ["kip", 567]]:
		var s := sim_with(2, [C + Vector2(300, 0), C], true, [c[0], "cinder" if c[0] != "cinder" else "patch"])
		var deaths := []
		s.eliminated.connect(func(id, t): if id == 1: deaths.append(t))
		for i in 800: s.step()
		check("T-G1-AC27-%s-dies-water-tick-%d" % c, deaths.size() == 1 and deaths[0] + 1 == c[1], str(deaths))
	for cid in ["patch", "tuck"]:
		var s := sim_with(2, [C + Vector2(300, 0), C], true, [cid, "cinder"])
		for i in 10: s.step()
		s.players[0].pos = C + Vector2(0, 60)
		var hp := s.players[0].hp
		for i in 600: s.step()
		check("T-G1-AC27-%s-no-regen-600-idle" % cid, s.players[0].hp == hp and hp < s.players[0].max_hp)

func t_g1_ac28_per_character_body() -> void:
	for c in [["boulder", 279.0], ["kip", 282.5]]:
		var a := sim_with(2, [C + Vector2(c[1], 0), C], true, [c[0], "patch"])
		var b := sim_with(2, [C + Vector2(-(c[1] + 0.01), 0), C], true, [c[0], "patch"])
		a.step(); b.step()
		check("T-G1-AC28-%s-water-%.2f-safe-%.2f-wet" % [c[0], c[1], c[1] + 0.01], not a.players[0].in_water and b.players[0].in_water)
	var s := sim_with(2, [C, C + Vector2(-100, 0)], true, ["boulder", "kip"])
	var rk := rock_of(s)
	s.players[0].pos = rk.pos + Vector2(0, 15); s.step()
	var s2 := sim_with(2, [C + Vector2(-100, 0), C], true, ["boulder", "kip"])
	var tr := tree_of(s2)
	s2.players[1].pos = tr.pos + Vector2(0, 8); s2.step()
	check("T-G1-AC28-boulder-rock-19-kip-tree-11.5", absf(s.players[0].pos.distance_to(rk.pos) - 19.0) < 1e-3 and absf(s2.players[1].pos.distance_to(tr.pos) - 11.5) < 1e-3)
	var s3 := sim_with(2, [C, C + Vector2(12.5, 0)], false, ["boulder", "kip"])
	s3.step()
	var mb := s3.players[0].pos.x - C.x; var mk := s3.players[1].pos.x - (C.x + 12.5)
	check("T-G1-AC28-boulder-kip-14.5-overlap2-split-1.244-0.756", absf(mk - 1.244) < 1e-3 and absf(-mb - 0.756) < 1e-3 and absf(s3.players[0].pos.distance_to(s3.players[1].pos) - 14.5) < 1e-4, "kip=%.4f boulder=%.4f" % [mk, -mb])
	var s4 := sim_with(2, [C + Vector2(-14.5, 0), C], false, ["kip", "boulder"])
	var x0 := s4.players[1].pos.x
	s4.step({1: {"order": C + Vector2(200, 0)}})
	check("T-G1-AC28-kip-onto-still-boulder-0.440", absf(s4.players[1].pos.x - x0 - 0.440) < 1e-3, "%.4f" % (s4.players[1].pos.x - x0))
	var s5 := sim_with(2, [C + Vector2(-7.25, 0), C + Vector2(7.25, 0)], false, ["kip", "boulder"])
	s5.step({1: {"order": C + Vector2(200, 0)}, 2: {"order": C + Vector2(-200, 0)}})
	for i in 59: s5.step()
	var drift := ((s5.players[0].pos + s5.players[1].pos) / 2.0).x - C.x
	check("T-G1-AC28-kip-boulder-head-on-0.106-toward-kip-side", absf(drift / 60.0 + 0.1056) < 1e-3, "per_tick=%.4f" % (drift / 60.0))
	var s6 := sim_with(2, [C + Vector2(-7, 0), C + Vector2(7, 0)], false, ["patch", "cinder"])
	s6.step({1: {"order": C + Vector2(200, 0)}, 2: {"order": C + Vector2(-200, 0)}})
	for i in 59: s6.step()
	check("T-G1-AC28-patch-cinder-stall", absf(((s6.players[0].pos + s6.players[1].pos) / 2.0).x - C.x) <= 0.01)

func t_g1_ac29_roster_art() -> void:
	var r := GameRules.new()
	var ok := true
	for cid in r.char_order:
		var t: Texture2D = load("res://art/sprites/roster/roster_%s_sheet.png" % cid)
		ok = ok and t != null and t.get_size() == Vector2(400, 132)
	var view := FileAccess.get_file_as_string("res://scripts/client/arena_view.gd")
	check("T-G1-AC29-8-roster-sheets-load-and-wired", ok and view.contains("roster.sheet.file") and not view.contains("monkey.file"))

# ---------------- AMEND-N G1-AC40 / AC41: random Gate 1 layout per round ----------------
func t_g1_ac40_layout() -> void:
	var r := GameRules.new()
	var g := LayoutGen.new(r)
	var sim := track_sim(Simulation.new(r))
	var lines: Array[String] = []
	var want_rocks := [3, 5, 6, 8, 9, 11, 12]
	var ok_counts := true
	var fails := 0; var total := 0; var fallbacks := 0; var max_respins := 0
	for n in range(2, 9):
		var c := g.counts_gate1(n)
		ok_counts = ok_counts and int(c.rock) == want_rocks[n - 2] and int(c.tree) == (2 if n <= 4 else 0)
		for R in [288.0, 336.0]:
			var sp := []
			var rr: float = R / 2.0
			for i in n: sp.append(r.center + Vector2.from_angle(PI + TAU * i / n) * rr)
			var cell_fail := 0
			for seed_v in 1000:
				var res := g.generate(R, n, sp, seed_v)
				total += 1
				if res.fallback: fallbacks += 1
				max_respins = maxi(max_respins, int(res.respins))
				var e := g.check(res.objects, R, n, sp)
				if e != "": fails += 1; cell_fail += 1
			lines.append("[layout-check] gate=1 pool=rock+tree R=%d n=%d seeds=1000 failures=%d counts=%s" % [int(R), n, cell_fail, str(g.capped_counts(c, R))])
	check("T-G1-AC40-counts-rocks-ceil1.5n-trees-2-at-2-4p", ok_counts)
	check("T-G1-AC40-all-checks-n2-8-R288-336-1000-seeds", fails == 0 and total == 14000, "fails=%d fallbacks=%d max_respins=%d" % [fails, fallbacks, max_respins])
	# determinism: same seed + round index -> identical; different round index -> different
	var mk := func(ms: int, rounds: int) -> Array:
		var s := track_sim(Simulation.new(r))
		s.layout_mode = "random"; s.match_seed = ms
		var sp2 := s.spawn_points(2)
		for i in 2: s.add_player(sp2[i], r.char_order[i])
		var out := []
		for k in rounds:
			s.start_round(sp2)
			out.append(s.obstacles.map(func(o): return "%s%.9f,%.9f" % [o.kind, o.pos.x, o.pos.y]))
		return out
	var a: Array = mk.call(42, 2); var b: Array = mk.call(42, 2)
	check("T-G1-AC40-same-seed-identical-different-round-different", str(a) == str(b) and str(a[0]) != str(a[1]))
	var inj := track_sim(Simulation.new(r))
	check("T-G1-AC40-fixtures-use-injected-layout-by-default", inj.layout_mode == "injected" and FixtureGuard.FIXTURE_ONLY.has("fixture-layout") and FixtureGuard.FIXTURE_ONLY.has("match-seed"))
	lines.append("[layout-check] total=%d failures=%d fallbacks_used=%d max_respins=%d" % [total, fails, fallbacks, max_respins])
	lines.append("[layout-check] seed 42 round 0: %s" % str(a[0]))
	lines.append("[layout-check] seed 42 round 1: %s" % str(a[1]))
	save_log("res://logs/g1_ac40_layout_checks.log", lines)

func t_g1_ac38_n_qc1_log() -> void:
	# AMEND-N N-QC1: the committed per-frame grayscale log (tools/ac38_ramp_log.py) meets the numeric bar
	var vals := [1.0]
	for l in FileAccess.get_file_as_string("res://logs/g1_ac38_n_qc1_per_frame.log").split("\n"):
		if l.contains("telegraph_tick=") and l.contains("lum_frac="):
			vals.append(float(l.get_slice("lum_frac=", 1).get_slice(" ", 0)))
	var srgb_stated := FileAccess.get_file_as_string("res://logs/g1_ac38_n_qc1_per_frame.log").contains("display grey = sRGB-encoded")
	var mono := true
	for k in range(1, vals.size()): mono = mono and vals[k] <= vals[k - 1] + 0.005
	var win := 0.0
	for k in range(0, vals.size() - 10): win = maxf(win, absf(vals[k + 10] - vals[k]))
	var ui := DataLoader.load_json("res://data/ui_layout.json")
	check("T-G1-AC38-N-QC1-QC2-display-grey-60-frames-end-0.55-monotonic-window-0.12", srgb_stated and vals.size() == 61 and absf(vals[60] - 0.55) <= 0.03 and mono and win <= 0.12 and float(ui.platform.telegraph_end_luma_frac) == 0.55, "end=%.4f win=%.4f n=%d" % [vals[-1], win, vals.size()])

func t_g1_ac11_no_seams_grass_floor() -> void:
	var sh := FileAccess.get_file_as_string("res://scripts/client/platform.gdshader")
	var view := FileAccess.get_file_as_string("res://scripts/client/arena_view.gd")
	var spec := DataLoader.load_json("res://art/spec.json")
	var ui := DataLoader.load_json("res://data/ui_layout.json")
	check("T-G1-AC11-N-grass-floor-no-seam-row-sampled-ramp-from-data", sh.contains("floor_tiles") and not sh.contains("8.0 + floor(m)") and not sh.contains("ring_w);\n\t\tif (m < 8.0)") and view.contains("spec.floor") and spec.floor.seams_drawn == false and ui.platform.has("telegraph_end_luma_frac"))

func t_g1_ac41_fallbacks() -> void:
	var r := GameRules.new()
	var g := LayoutGen.new(r)
	var lines: Array[String] = []
	var bad := 0; var n_checked := 0
	for n in range(2, 9):
		for R in [288.0, 336.0]:
			var sp := []
			for i in n: sp.append(r.center + Vector2.from_angle(PI + TAU * i / n) * (R / 2.0))
			var res := g.generate(R, n, sp, 123, true)
			var e := g.check(res.objects, R, n, sp)
			n_checked += 1
			if e != "" or not res.fallback or res.key != g.fallback_key(R, n): bad += 1
			lines.append("[fallback] forced cap R=%d n=%d loaded=%s objects=%d check=%s" % [int(R), n, res.key, res.objects.size(), "PASS" if e == "" else e])
	check("T-G1-AC41-14-built-stage-fallbacks-pass-and-forced-cap-loads-right-one", bad == 0 and n_checked == 14 and g.fb.size() == 42)
	save_log("res://logs/g1_ac41_fallbacks.log", lines)

# ---------------- K select / start / countdown ----------------
func t_g1_ac30_card_layout_fix_c() -> void:
	var r := GameRules.new()
	var spec := DataLoader.load_json("res://art/spec.json")
	var L: Dictionary = spec.ui.cards.layout
	var pf := PixFont.new(spec)
	var bt: Dictionary = L.body_text
	var tp: Array = L.text_panel
	var ok: bool = pf.advance == 6 and pf.line_height == 9 and int(bt.line_pitch) == 9 and str(tp) == str([6.0, 64.0, 88.0, 82.0]) and str(L.portrait_box) == str([8.0, 17.0, 84.0, 45.0]) and str(L.portrait_origin) == str([30.0, 17.0])
	var deepest := 0
	for cid in r.char_order:
		var lines: PackedStringArray = pf.wrap(r.card_text(cid), int(bt.max_width))
		ok = ok and lines.size() <= int(bt.max_lines) and " ".join(lines) == r.card_text(cid)
		for ln in lines: ok = ok and pf.width(ln) <= int(bt.max_width) and int(bt.pos[0]) + pf.width(ln) <= int(tp[0]) + int(tp[2])
		deepest = maxi(deepest, int(bt.pos[1]) + lines.size() * int(bt.line_pitch))
		ok = ok and pf.width(String(r.chars[cid].name).to_upper()) <= int(L.name_text.max_width)
	var img := Image.load_from_file(ProjectSettings.globalize_path("res://art/" + String(spec.ui.font_5x7.file)))
	var src := FileAccess.get_file_as_string("res://scripts/client/select_view.gd")
	var ui := DataLoader.load_json("res://data/ui_layout.json")
	print("[fixC] deepest body bottom %d of panel bottom %d ok=%s" % [deepest, int(tp[1]) + int(tp[3]), ok])
	check("T-G1-AC30-fixC-all-8-cards-fit-deepest-130-of-146", ok and deepest == 130 and int(tp[1]) + int(tp[3]) == 146 and img.get_size() == Vector2i(96, 54) and not src.contains("fallback_font") and not ui.select.has("card_text_font_size_px"))


func t_g1_ac30_select() -> void:
	var r := GameRules.new()
	var txt := []
	for cid in r.char_order: txt.append(r.card_text(cid))
	check("T-G1-AC30-card-texts-exact", txt[3] == "Kip, Runner, 85 HP: fastest; knocked back the most" and txt[0] == "Boulder, Heavyweight, 115 HP: slowest; hardest to knock back" and txt[7] == "Cinder, Powercaster, 100 HP: stronger spells; longer cooldowns" and txt.size() == 8)
	var ss := SelectServer.new(r, 2, 0)
	ss.highlight(1, "kip")
	var hl_no_grey := not ss.is_taken("kip")
	ss.highlight(2, "kip")
	ss.lock(1)
	var greyed := ss.is_taken("kip")
	var dup := ss.highlight(2, "kip")
	ss.slots[1].highlight = "kip"
	var dup_lock := ss.lock(2)
	check("T-G1-AC30-highlight-no-grey-lock-greys-duplicate-rejected", hl_no_grey and greyed and not dup and not dup_lock)
	# timeout: untaken highlight kept; else random untaken
	var ss2 := SelectServer.new(r, 3, 0)
	ss2.highlight(1, "sage")
	ss2.highlight(2, "flick")
	ss2.lock(2)
	for i in 1200: ss2.step()
	var p := ss2.picks()
	check("T-G1-AC30-timeout-1200-keeps-untaken-highlight-else-random", ss2.done and ss2.start_tick == 1200 and p[0] == "sage" and p[1] == "flick" and p[2] != "" and not ["sage", "flick"].has(p[2]))
	var ss3 := SelectServer.new(r, 1, 1)
	ss3.highlight(1, "patch")
	for i in 100: ss3.step()
	ss3.lock(1)
	var q := ss3.picks()
	var open_at_lock: bool = not ss3.done and q[1] == ""
	ss3.step()
	var q1 := ss3.picks()
	var greyed_drawable: bool = not ss3.done and q1[1] != "" and ss3.is_taken(q1[1])
	ss3.step()
	check("T-G1-AC30-test-monkey-random-untaken-tick-after-human-lock", open_at_lock and greyed_drawable and q1[0] == "patch" and q1[1] != "patch" and ss3.done and ss3.start_tick == 102)
	# QA fdbe653 regression: 1 human + 7 test monkeys; select stays open until EVERY player has locked
	var ss4 := SelectServer.new(r, 1, 7)
	for i in 30: ss4.step()
	ss4.highlight(1, "kip"); ss4.lock(1)
	var still_open: bool = not ss4.done
	ss4.step()
	var all_locked_open: bool = not ss4.done and ss4.taken().size() == 8
	ss4.step()
	check("T-G1-AC30-QA-select-closes-only-when-all-locked", still_open and all_locked_open and ss4.done and ss4.start_tick == 32)
	var gsrc := FileAccess.get_file_as_string("res://scripts/client/game.gd")
	check("T-G1-AC30-QA-pick-tick-lands-on-given-select-tick", gsrc.contains('ss.tick == int(args.get("pick-tick", 30))') and gsrc.contains('ss.tick == int(args["shot-select-tick"])') and not gsrc.contains("sel_tick == int("))
	save_log("res://logs/g1_ac30_select.log", ss.log_lines + ss2.log_lines + ss3.log_lines + ss4.log_lines)

func t_g1_ac32_start_rule() -> void:
	var r := GameRules.new()
	var a := SelectServer.new(r, 2, 0)
	a.highlight(1, "patch"); a.highlight(2, "cinder")
	for i in 300:
		a.step()
		if i == 299: a.lock(1); a.lock(2)
	check("T-G1-AC32-both-locked-300-start-300", a.done and a.start_tick == 300)
	var b := SelectServer.new(r, 2, 0)
	b.highlight(1, "patch"); b.lock(1)
	var early := b.done
	for i in 1300: b.step()
	check("T-G1-AC32-one-never-locks-start-1200-random", not early and b.start_tick == 1200 and b.picks()[1] != "" and b.picks()[1] != "patch")
	save_log("res://logs/g1_ac32_start.log", a.log_lines + b.log_lines)

func t_g1_ac33_countdown() -> void:
	var s := sim_with(2)
	s.begin_countdown()
	var p0 := s.players[0].pos
	var ok := true
	for i in 180:
		s.step({1: {"order": C + Vector2(100, 100)}, 2: {"stop": true}})
		ok = ok and s.players[0].pos == p0 and s.arena.radius == 288.0 and s.tick_n == 0 and not s.players[0].order_active
	check("T-G1-AC33-countdown-180-frozen-orders-ignored-not-queued", ok and s.countdown_left == 0)
	var first := -1; var first_global := -1
	for i in 400:
		s.step()
		if first < 0 and s.arena.radius < 288.0: first = s.tick_n - 1; first_global = s.global_tick
	check("T-G1-AC33-first-step-round-tick-198-is-378-after-start", first == 198 and first_global == 378 + 1, "round=%d global=%d" % [first, first_global])

# ---------------- L orders / knockback ----------------
func t_g1_ac34_orders_stop_knockback() -> void:
	var s := sim_with(2, [C, C + Vector2(0, 200)], false)
	var p := s.players[0]
	s.step({1: {"order": C + Vector2(200, 0)}})
	for i in 29: s.step()
	var b := p.pos
	s.step({1: {"stop": true}})
	var b2 := p.pos
	for i in 10: s.step()
	check("T-G1-AC34-S-halts-next-tick-zero-displacement", b2 == b and p.pos == b and not p.order_active)
	for c in [["patch", 1.25], ["kip", 1.45], ["boulder", 1.05]]:
		var s2 := sim_with(2, [C, C + Vector2(0, 200)], false, [c[0], "cinder"])
		var q := s2.players[0]
		var dest := C + Vector2(0, -150)
		s2.step({1: {"order": dest}})
		q.kb = Vector2(2.0, 0)
		var locked_ok := true
		var resumed := -1
		for i in 80:
			var kb_before := q.kb.length()
			var y0 := q.pos.y
			s2.step()
			var steered := y0 - q.pos.y > 1e-6
			if kb_before >= c[1]: locked_ok = locked_ok and not steered
			elif resumed < 0 and steered: resumed = i
			if resumed < 0 and kb_before < c[1] and not steered: locked_ok = false
		check("T-G1-AC34-%s-kb-2.0-no-steer-while-push-ge-%.2f-resumes-same-dest" % c, locked_ok and resumed > 0 and q.order_active and q.order_dest == dest, "resumed_at=%d" % resumed)

func t_g1_ac35_edge_arrows() -> void:
	var vr := Rect2(0, 0, 640, 360)
	var ok := true
	for t in [Vector2(900, 100), Vector2(-300, -200), Vector2(320, 700), Vector2(1000, 900)]:
		var a = Indicators.edge_arrow(vr, t, 10.0)
		var want: float = (t - vr.get_center()).angle()
		var line_ok: bool = absf(((a.pos - vr.get_center()).angle() - want)) < deg_to_rad(1.0)
		ok = ok and a != null and absf(a.angle - want) < deg_to_rad(1.0) and line_ok and not vr.has_point(t)
	check("T-G1-AC35-arrow-angle-within-1deg-on-centre-line", ok)
	check("T-G1-AC35-no-arrow-when-on-screen", Indicators.edge_arrow(vr, Vector2(100, 100), 10.0) == null)
	var view := FileAccess.get_file_as_string("res://scripts/client/arena_view.gd")
	check("T-G1-AC35-tintable-rotated-not-32dir", view.contains("edge_arrow_tintable") and view.contains("draw_set_transform") and not view.contains("ui_edge_arrows_sheet"))

## M-QC2 checker: groups share the circular-mean line, nearest target at the edge, <= 3 px off the shared line,
## consecutive arrows' sprite extents along the line separated by >= gap px (no overlap). Returns "" or a reason.
func _qc2_check(vr: Rect2, ts: Array, rr: Array, pts: PackedVector2Array, gapd: float, gdeg: float) -> String:
	var vc := vr.get_center()
	var groups := {}
	for e in rr: groups[snappedf(float(e.line_angle), 1e-6)] = groups.get(snappedf(float(e.line_angle), 1e-6), []) + [e]
	var tpos := {}
	for t in ts: tpos[int(t.id)] = Vector2(t.pos)
	for k in groups:
		var g: Array = groups[k]
		g.sort_custom(func(x, y): return int(x.stack) < int(y.stack))
		var m := Indicators.circular_mean(g.map(func(e): return (tpos[int(e.id)] - vc).angle()))
		if absf(wrapf(m - float(g[0].line_angle), -PI, PI)) > 1e-6: return "line not circular mean"
		var dir := Vector2.from_angle(m)
		var edge = Indicators.edge_arrow(vr, vc + dir * 1e5, 10.0)
		if Vector2(g[0].pos).round().distance_to(Vector2(edge.pos)) > 1.5: return "nearest not at edge"
		for i in g.size():
			var rel := Vector2(g[i].pos).round() - vc
			if absf(rel.x * dir.y - rel.y * dir.x) > 3.0: return "id %d %.2f px off line" % [g[i].id, absf(rel.x * dir.y - rel.y * dir.x)]
			if absf(float(g[i].angle) - (tpos[int(g[i].id)] - vc).angle()) > deg_to_rad(1.0) and absf(wrapf(float(g[i].angle) - (tpos[int(g[i].id)] - vc).angle(), -PI, PI)) > deg_to_rad(1.0): return "angle"
			if i > 0:
				if (tpos[int(g[i].id)] - vc).length() < (tpos[int(g[i - 1].id)] - vc).length(): return "not nearest-first"
				var sep: float = (Vector2(g[i - 1].pos) - Vector2(g[i].pos)).dot(dir)
				var need: float = (Indicators.extent_along(pts, float(g[i - 1].angle) - m) + Indicators.extent_along(pts, float(g[i].angle) - m)) / 2.0 + gapd
				if sep < need - 1e-3: return "overlap id %d sep %.2f < %.2f" % [g[i].id, sep, need]
	for i in rr.size():
		for j in i:
			if int(rr[i].stack) == 0 and int(rr[j].stack) == 0: continue
	return ""

func t_g1_ac35_glyphs_bearings_spread() -> void:
	var vr := Rect2(0, 0, 640, 360)
	var ui := DataLoader.load_json("res://data/ui_layout.json")
	var spec := DataLoader.load_json("res://art/spec.json")
	var d: Dictionary = spec.ui.edge_arrow_tintable
	var img := Image.load_from_file(ProjectSettings.globalize_path("res://art/" + String(d.file)))
	var pts := Indicators.sprite_points(img, int(d.frame[0]), int(d.frame[1]), Vector2(d.pivot[0], d.pivot[1]))
	var gap := float(ui.edge_arrows.glyph_gap_px); var gapd := float(ui.edge_arrows.stack_gap_px); var gdeg := float(ui.edge_arrows.group_bearing_deg)
	var ok := true
	var i := 0
	for deg in [0.0, 13.0, 45.0, 137.0, 359.0]:
		i += 1
		var tgt := vr.get_center() + Vector2.from_angle(deg_to_rad(deg)) * 900.0
		var r := Indicators.edge_arrows(vr, [{"id": i, "pos": tgt}], 10.0, gap, gapd, gdeg, pts)
		var diff := absf(wrapf(float(r[0].angle) - deg_to_rad(deg), -PI, PI))
		ok = ok and r.size() == 1 and diff < deg_to_rad(1.0) and int(r[0].glyph_col) == i - 1 and absf((Vector2(r[0].glyph_pos) - Vector2(r[0].pos)).length() - gap) < 1e-3
	check("T-G1-AC35-M-bearings-0-13-45-137-359-within-1deg-glyph-is-player", ok)
	var spc := Indicators.extent_along(pts, 0.0) + gapd
	# 8 on one bearing
	var ts := []
	for k in 8: ts.append({"id": 8 - k, "pos": vr.get_center() + Vector2.from_angle(deg_to_rad(20.0 + 0.3 * k)) * (400.0 + 60.0 * k)})
	var rr := Indicators.edge_arrows(vr, ts, 10.0, gap, gapd, gdeg, pts)
	var e8 := _qc2_check(vr, ts, rr, pts, gapd, gdeg)
	var cols := rr.map(func(e): return int(e.glyph_col))
	cols.sort()
	check("T-G1-AC35-M-QC2-8-on-one-bearing-shared-mean-line-nearest-edge-no-overlap", e8 == "" and rr.all(func(e): return int(e.stack) < 8) and cols == [0, 1, 2, 3, 4, 5, 6, 7] and spc == 15.0, e8 + " spacing=%.1f" % spc)
	# QA 7-off-screen case (e5c5893 repro): 8p R336 spawns, p1 at (320,-100), camera (320,-180) -> view (0,-360)-(640,0)
	var r := GameRules.new()
	var sim := track_sim(Simulation.new(r))
	var sp8 := sim.spawn_points(8)
	var ts7 := []
	var v7 := Rect2(0, -360, 640, 360)
	for k in 8:
		var pos: Vector2 = Vector2(320, -100) if k == 0 else sp8[k]
		ts7.append({"id": k + 1, "pos": pos})
	var r7 := Indicators.edge_arrows(v7, ts7, 10.0, gap, gapd, gdeg, pts)
	var e7 := _qc2_check(v7, ts7, r7, pts, gapd, gdeg)
	var g45 := r7.filter(func(e): return int(e.id) == 4 or int(e.id) == 5)
	check("T-G1-AC35-M-QC2-QA-7-off-screen-4-5-share-mean-line-le-3px", r7.size() == 7 and e7 == "" and g45.size() == 2 and float(g45[0].line_angle) == float(g45[1].line_angle), e7)
	# group across 0 deg: 358.5 and 1.5 -> mean 0
	var tw := [{"id": 1, "pos": vr.get_center() + Vector2.from_angle(deg_to_rad(358.5)) * 700.0}, {"id": 2, "pos": vr.get_center() + Vector2.from_angle(deg_to_rad(1.5)) * 900.0}]
	var rw := Indicators.edge_arrows(vr, tw, 10.0, gap, gapd, gdeg, pts)
	var ew := _qc2_check(vr, tw, rw, pts, gapd, gdeg)
	check("T-G1-AC35-M-QC2-group-wraps-0deg-358.5-1.5-mean-0", rw.size() == 2 and ew == "" and absf(wrapf(float(rw[0].line_angle), -PI, PI)) < 1e-6 and int(rw.filter(func(e): return int(e.id) == 1)[0].stack) == 0, ew)
	var far := Indicators.edge_arrows(vr, [{"id": 1, "pos": vr.get_center() + Vector2.from_angle(0.0) * 900.0}, {"id": 2, "pos": vr.get_center() + Vector2.from_angle(deg_to_rad(3.5)) * 900.0}], 10.0, gap, gapd, gdeg, pts)
	check("T-G1-AC35-M-QC1-bearings-3.5-apart-not-grouped", far.all(func(e): return int(e.stack) == 0))
	var view := FileAccess.get_file_as_string("res://scripts/client/arena_view.gd")
	check("T-G1-AC36-M-glyph-art-hud-markers-drawn-at-arrows", view.contains("Indicators.edge_arrows") and view.contains("glyph_pos") and view.contains("spec.hud.markers"))

func t_release_strips_fixture_flags() -> void:
	var all_flags := FixtureGuard.FIXTURE_ONLY + FixtureGuard.CLIENT_PROOF
	var a := {"players": "4", "quit-after-ticks": "10"}
	for f in all_flags: a[f] = "1"
	var removed := FixtureGuard.release_strip(a, false)
	var b := {"shot-range": "1:2:/tmp"}
	FixtureGuard.release_strip(b, true)
	check("T-QA939-release-build-strips-every-fixture-flag-debug-keeps", removed.size() == a.size() + removed.size() - 2 and a.keys().size() == 2 and all_flags.all(func(f): return not a.has(f)) and a.has("players") and b.has("shot-range"))

func t_g1_ac36_ui_art() -> void:
	var ok := true
	for pair in [["ui_move_marker_sheet", Vector2(68, 11)], ["ui_edge_arrow_tintable", Vector2(416, 26)], ["ui_telegraph_arrow_sheet", Vector2(416, 26)], ["ui_select_cards_sheet", Vector2(400, 1200)]]:
		var t: Texture2D = load("res://art/sprites/ui/%s.png" % pair[0])
		ok = ok and t != null and t.get_size() == pair[1]
	check("T-G1-AC36-ui-sheets-load", ok)

func t_g1_ac37_telegraph_arrow() -> void:
	# 2p: the ring is on screen early (view corners reach 367 WU); park the camera at the bound
	# corner (C+(220,220), |d|=311 <= 312) so the late rings are off-screen.
	var r := GameRules.new()
	var a := ArenaState.new(r, 2, 0)
	var v := Rect2(C + Vector2(220, 220) - Vector2(320, 180), Vector2(640, 360))
	var shown := []
	var ok := true
	var ang_ok := true
	var n_ang := 0
	for t in 4800:
		a.tick(t, 2)
		var tel: bool = a.telegraphing(t)
		var arrow = Indicators.telegraph_arrow(v, C, a.radius, maxf(a.radius - 12.0, 0.0), 10.0) if tel else null
		var want_shown: bool = tel and not Indicators.ring_on_screen(v, C, a.radius, maxf(a.radius - 12.0, 0.0))
		ok = ok and ((arrow != null) == want_shown)
		if arrow != null:
			shown.append(t)
			var np := Indicators.nearest_ring_point(v.get_center(), C, a.radius, maxf(a.radius - 12.0, 0.0))
			var want: float = (np - v.get_center()).angle()
			ang_ok = ang_ok and absf(angle_difference(arrow.angle, want)) < deg_to_rad(1.0)
			n_ang += 1
	var w := shown.filter(func(t): return t >= 4296 and t <= 4355)
	check("T-G1-AC37-arrow-only-when-telegraphing-and-ring-offscreen", ok and shown.size() > 0, "shown=%d" % shown.size())
	check("T-G1-AC37-arrow-ticks-step-minus-60-to-minus-1", w.size() == 60 and not shown.has(4295) and not shown.has(4356), str([w.size(), shown.slice(0, 2)]))
	check("T-G1-AC37-angle-to-nearest-ring-point-within-1deg", ang_ok and n_ang > 0, "n=%d" % n_ang)
	# early ring: on screen from the default view, so no arrow at ticks 138-197
	var a2 := ArenaState.new(r, 2, 0)
	var v2 := Rect2(C - Vector2(320, 180), Vector2(640, 360))
	var any := false
	for t in 260:
		a2.tick(t, 2)
		if a2.telegraphing(t) and Indicators.telegraph_arrow(v2, C, a2.radius, a2.radius - 12.0, 10.0) != null: any = true
	check("T-G1-AC37-no-arrow-when-ring-visible", not any)

## AMEND-Q (3D view layer) headless checks: pure math (WorldMap) and source/settings; no 3D node is instanced.
## Ground footprint of a mesh: max horizontal (x/z) radius of the vertices at or below y = 0.
func _q_footprint(m: Mesh) -> float:
	var best := 0.0
	for si in m.get_surface_count():
		for v in m.surface_get_arrays(si)[Mesh.ARRAY_VERTEX]:
			if v.y <= 1e-4: best = maxf(best, Vector2(v.x, v.z).length())
	return best

func t_q_3d_view_layer() -> void:
	var r := GameRules.new()
	var wm := WorldMap.new()
	check("T-Q-AC3-compatibility-renderer-ui-640x360-integer", ProjectSettings.get_setting("rendering/renderer/rendering_method") == "gl_compatibility" and ProjectSettings.get_setting("display/window/stretch/mode") == "canvas_items" and ProjectSettings.get_setting("display/window/stretch/scale_mode") == "integer" and int(ProjectSettings.get_setting("display/window/size/viewport_width")) == 640 and int(ProjectSettings.get_setting("display/window/size/viewport_height")) == 360)
	wm.set_look(C)
	var d1 := wm.project(C + Vector2(1, 0)) - wm.project(C)
	check("T-Q-AC14-perspective-fov70h-43v-pitch56-yaw0-1wu-1px-at-centre", wm.fov_deg == 70.0 and wm.fov_axis == "horizontal" and absf(wm.fov_v_deg - 43.0) < 0.05 and wm.pitch_deg == 56.0 and absf(d1.x - 1.0) < 1e-6 and absf(d1.y) < 1e-9 and wm.project(C).distance_to(Vector2(320, 180)) < 1e-6 and absf(wm.project(C + Vector2(0, -50)).x - 320.0) < 1e-6 and wm.project(C + Vector2(0, -50)).y < 180.0, "dist=%.3f fov_v=%.3f" % [wm.dist, wm.fov_v_deg])
	var cam := CameraRig.new(r, 2); cam.start_on(C)
	cam.centre = C + Vector2(4, 0); wm.set_look(cam.centre)
	check("T-Q-AC14-camera-centre-moves-3d-look", absf(wm.look.x - C.x - 4.0) < 1e-9 and wm.camera_transform().origin.distance_to(WorldMap.to3(C + Vector2(4, 0)) - wm.fwd * wm.dist) < 1e-6)
	# G1-AC52: WU <-> (x, 0, y) and screen -> ray -> y=0 -> WU round trips over the whole screen
	var worst_wu := 0.0; var worst_px := 0.0; var n := 0
	for sy in range(0, 361, 12):
		for sx in range(0, 641, 16):
			var w = wm.unproject(Vector2(sx, sy))
			if w == null: continue
			n += 1
			worst_px = maxf(worst_px, wm.project(w).distance_to(Vector2(sx, sy)))
			var s2 := wm.project(w)
			worst_wu = maxf(worst_wu, Vector2(wm.unproject(s2)).distance_to(w))
	check("T-Q-AC52-screen-ray-ground-roundtrip-within-0.5wu", n == 31 * 41 and worst_wu <= 0.5 and worst_px < 1e-3 and WorldMap.to3(Vector2(3, 4)) == Vector3(3, 0, 4) and WorldMap.to2(Vector3(3, 9, 4)) == Vector2(3, 4), "points=%d worst_wu=%.9f worst_px=%.9f" % [n, worst_wu, worst_px])
	var gsrc := FileAccess.get_file_as_string("res://scripts/client/game.gd")
	check("T-Q-AC52-move-order-via-unproject-same-command-path", gsrc.contains("wm.unproject(_logical_mouse())") and gsrc.contains("pending[\"order\"] = w") and not gsrc.contains("get_global_mouse_position()"))
	# Q-A1 visibility on y=0: on_screen == inside the projected rect; ring visibility == brute force over ring points
	var agree := true
	for k in 400:
		var w := C + Vector2.from_angle(k * 0.7) * (k * 1.7)
		var sp := wm.project(w)
		agree = agree and (wm.on_screen(w) == (wm.depth(WorldMap.to3(w)) > 0.0 and Rect2(0, 0, 640, 360).grow(1e-6).has_point(sp)))
	var ring_ok := true
	for look in [C, C + Vector2(250, 0), C + Vector2(0, -300), C + Vector2(-200, 200), C + Vector2(300, 300)]:
		wm.set_look(look)
		for rr in [20.0, 80.0, 150.0, 288.0]:
			var brute := false
			for j in 720:
				for q in [rr, rr - 6.0, maxf(rr - 12.0, 0.0)]:
					if wm.on_screen(C + Vector2.from_angle(TAU * j / 720.0) * q): brute = true
			ring_ok = ring_ok and (brute == wm.ring_on_screen(C, rr, maxf(rr - 12.0, 0.0)))
	check("T-Q-AC35-AC37-visibility-world-space-y0-frustum", agree and ring_ok)
	# G1-AC51 / Invariant Q1: no 3D in shared/server/data; headless tests never instance a 3D node
	var bad := []
	for dir in ["res://scripts/shared/", "res://scripts/server/"]:
		for f in DirAccess.get_files_at(dir):
			if not f.ends_with(".gd"): continue
			var src := FileAccess.get_file_as_string(dir + f)
			for tok in ["Node3D", "Camera3D", "MeshInstance3D", "view3d", "WorldMap"]:
				if src.contains(tok): bad.append(f + ":" + tok)
	var me := FileAccess.get_file_as_string("res://tests/run_tests.gd")
	var inst := false
	for tok in ["Node3D", "Camera3D", "MeshInstance3D", "Arena3D", "DirectionalLight3D"]:
		if me.contains(tok + "." + "new(") or me.contains("arena3d" + ".gd\").new"): inst = true
	check("T-Q-AC51-no-3d-in-shared-server-tests-instance-none", bad.is_empty() and not inst and DisplayServer.get_name() == "headless", str(bad) + " inst=%s ds=%s" % [inst, DisplayServer.get_name()])
	# G1-AC55: 3D proof flags are stripped in release builds, kept in debug
	var G = load("res://scripts/client/game.gd")
	var a := {"proof-topdown": "/tmp/x", "proof-from": "1", "log-proj": true, "log-canopy": true, "proof-to": "2", "players": "2"}
	var removed: Array = G._release_strip_3d(a, false)
	var a2 := {"log-proj": true}
	check("T-Q-AC55-3d-proof-flags-stripped-in-release-kept-in-debug", removed.size() == 5 and a.keys() == ["players"] and G._release_strip_3d(a2, true).is_empty() and a2.has("log-proj"))
	# G1-AC22 (Q): footprint ring test on Art's models. Footprint = max horizontal radius of the vertices at or below
	# the ground plane (y <= 0, the contact ring), read from the imported mesh (SceneState, nothing instanced); models
	# are not scaled at runtime. Must equal data/layout.json solid_radius_wu within 0.1 WU: rock 10, trunk / stump 6
	# (tree). big_boulder 16 / palm 5 are Gate 2 models: logged, not gating here.
	var A3 = load("res://scripts/client/view3d/arena3d.gd")
	var lay: Dictionary = DataLoader.load_json("res://data/layout.json")
	var want := {"rock": float(lay.solid_radius_wu.rock), "trunk": float(lay.solid_radius_wu.tree), "stump": float(lay.solid_radius_wu.tree), "big_boulder": float(lay.solid_radius_wu.big_boulder), "palm": float(lay.solid_radius_wu.palm)}
	var fok := true
	var fs := ""
	for k in want:
		var f := _q_footprint(A3.mesh_of(A3.MODELS[k]))
		if k in ["rock", "trunk", "stump"]: fok = fok and absf(f - want[k]) <= 0.1   # Gate 1 AC22 models gate
		else: fs += "(G2 info) "
		fs += "%s=%.3f/%.0f " % [k, f, want[k]]
	check("T-Q-AC22-footprint-ring-equals-collision-radius", fok, fs)
	# G1-AC54 import check: every Art .glb imports in Godot as a PackedScene with mesh data, and the imported
	# triangle count is within the AC54 cap (monkey 1500, palm 1200, other obstacle 800) and Art's manifest budget.
	var man := {}
	for mf in DirAccess.get_files_at("res://art/src3d/"):
		if mf.begins_with("manifest_") and mf.ends_with(".json"):
			for e in DataLoader.load_json("res://art/src3d/" + mf).assets: man[String(e.id)] = e
	var bad54 := []
	var n54 := 0
	for sub in ["monkey", "obstacle", "terrain"]:
		for gf in DirAccess.get_files_at("res://art/src3d/" + sub):
			if not gf.ends_with(".glb"): continue
			var aid := gf.get_basename()
			var ps := load("res://art/src3d/%s/%s" % [sub, gf]) as PackedScene
			var tris := 0
			if ps != null:
				var st := ps.get_state()
				for i in st.get_node_count():
					for j in st.get_node_property_count(i):
						if String(st.get_node_property_name(i, j)) == "mesh":
							var m: Mesh = st.get_node_property_value(i, j)
							for si in m.get_surface_count():
								var arr: Array = m.surface_get_arrays(si)
								tris += (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3 if arr[Mesh.ARRAY_INDEX] != null else (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
			var cap := 1500 if aid.begins_with("mon_") else (1200 if aid.begins_with("obs_palm") else (800 if aid.begins_with("obs_") else 100000))
			var bud := int(man.get(aid, {}).get("budget", cap))
			n54 += 1
			if ps == null or tris == 0 or tris > mini(cap, bud): bad54.append("%s:%d/%d" % [aid, tris, mini(cap, bud)])
	check("T-Q-AC54-all-glb-import-within-tri-budget", bad54.is_empty() and n54 >= 20, "files=%d bad=%s" % [n54, bad54])
	# Q-A5 sun: azimuth 135 (from north, clockwise), elevation 50, one shadow-casting light
	var a3 := FileAccess.get_file_as_string("res://scripts/client/view3d/arena3d.gd")
	check("T-Q-A5-fixed-sun-135-50-one-shadow-light", a3.contains("SUN_AZIMUTH := 135.0") and a3.contains("SUN_ELEVATION := 50.0") and a3.count("DirectionalLight3D" + ".new()") == 1 and a3.contains("shadow_enabled = true"))

## Art request on 42cca41: monkey outline shell casts no shadow. Every monkey model (static + rigged Patch) is split:
## the outline surface sits on its own instance with cast_shadow OFF and the body keeps no outline surface.
func t_q_outline_no_shadow() -> void:
	var A3 = load("res://scripts/client/view3d/arena3d.gd")
	var paths := []
	for gf in DirAccess.get_files_at("res://art/src3d/monkey"):
		if gf.ends_with(".glb"): paths.append("res://art/src3d/monkey/" + gf)
	for cid in A3.RIGGED: paths.append(A3.RIG_DIR % cid)
	var ok := paths.size() >= 9
	var bad := []
	for p in paths:
		var n: Node3D = (load(p) as PackedScene).instantiate()
		var outl := 0
		for mi in n.find_children("*", "MeshInstance3D", true, false):
			var o = A3.split_outline(mi)
			if o == null: continue
			outl += 1
			var body_has := false
			for si in (mi as MeshInstance3D).mesh.get_surface_count():
				var sm = (mi as MeshInstance3D).mesh.surface_get_material(si)
				if sm != null and sm.resource_name == "outline": body_has = true
			if body_has or o.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF or o.skin != (mi as MeshInstance3D).skin: bad.append(p)
			if (mi as MeshInstance3D).skeleton != NodePath() and o.get_node_or_null(o.skeleton) != (mi as MeshInstance3D).get_node_or_null((mi as MeshInstance3D).skeleton): bad.append(p + ":skel")
		if outl == 0: bad.append(p + ":no-outline")
		n.free()
	check("T-Q-ART-outline-cast-shadow-off", ok and bad.is_empty(), "models=%d bad=%s" % [paths.size(), bad])

## PM approval 2026-10-28: monkey death timing lives in data/ui_layout.json elimination_view, same values as before
## (unrigged sink 40 ticks; rigged: splash/eliminate clip then sink over the clip length), read only by client view code.
func t_q_elimination_view_data() -> void:
	var ev: Dictionary = DataLoader.load_json("res://data/ui_layout.json").elimination_view
	var vals_ok: bool = int(ev.unrigged_sink_ticks) == 40 and ev.rigged_water_clip == "splash" and ev.rigged_other_clip == "eliminate" and ev.rigged_sink_after_clip == true and ev.rigged_sink_ticks == "clip_length"
	var files := []
	for d in ["res://scripts/server", "res://scripts/shared"]: _all_gd(d, files)
	var readers := []
	for f in files:
		if FileAccess.get_file_as_string(f).contains("elimination_view"): readers.append(f)
	var A3 = load("res://scripts/client/view3d/arena3d.gd")
	check("T-Q-elimination-view-data-values-unchanged-client-only", vals_ok and readers.is_empty() and A3.elim_view() == ev, "sim_readers=%s" % [readers])

# ---------------- g4-spells M2 (AMEND-S) ----------------
func _sp(chars: Array = ["patch", "boulder"], b := Vector2(100, 0)) -> Simulation:
	return sim_with(2, [C, C + b], false, chars)

func _cast(s: Simulation, ab: String, tgt: Vector2, extra := {}) -> void:
	var c := {"cast": {"ability": ab, "target": tgt}}
	c.merge(extra, true)
	s.step({1: c})

func _hits(s: Simulation, what: String) -> Array:
	return s.spells.log_lines.filter(func(l): return l.begins_with("[hit]") and l.contains(" %s " % what))

func t_spells_m2() -> void:
	var A := DataLoader.load_json("res://data/ability_data.json")
	# kit (AMEND-S S4): Fireball + Slam + D pick (Lightning default); Teleport only from Gate 3
	var s := _sp()
	var p1: PlayerState = s.players[0]
	check("T-S-kit-default-d-pick-lightning", p1.d_pick == "lightning" and s.spells.owns(p1, "lightning") and not s.spells.owns(p1, "bananarang") and s.spells.owns(p1, "fireball") and s.spells.owns(p1, "canopy_slam"))
	check("T-S-numbers-from-data", is_equal_approx(float(A.lightning.range_wu), 127.0) and is_equal_approx(float(A.teleport.range_wu), 180.0) and is_equal_approx(float(A.fireball_bomb.radius_wu), 52.0) and is_equal_approx(float(A.fireball.range_wu), 233.0) and is_equal_approx(float(A.fireball.speed_wu_per_tick), 3.89))
	# fireball: 18-tick cast pauses held-key walking, cast clears RMB order, hit 7, cooldown 288
	s = _sp()
	p1 = s.players[0]; var p2: PlayerState = s.players[1]
	s.step({1: {"order": C + Vector2(0, -80)}})
	_cast(s, "fireball", p2.pos)
	var cleared := not p1.order_active
	var at0 := p1.pos
	for i in 17: s.step({1: {"key_walk": Vector2(0, 1)}})
	var paused := p1.pos.distance_to(at0) < 1e-4
	s.step({1: {"key_walk": Vector2(0, 1)}})
	s.step({1: {"key_walk": Vector2(0, 1)}})
	var resumed := p1.pos.distance_to(at0) > 0.5
	for i in 40: s.step({})
	var ch := _hits(s, "fireball")
	check("T-S-cast-clears-order", cleared)
	check("T-S-missile-cast-pauses-walk-18-then-resumes", paused and resumed, "moved=%.4f" % p1.pos.distance_to(at0))
	check("T-S-fireball-hits-7", ch.size() == 1 and absf(p2.hp - (float(s.rules.chars.boulder.hp) - 7.0)) < 1e-4, str(ch))
	var t0 := int(p1.cd_ready.fireball) - 288
	while s.tick_n < t0 + 287: s.step({})
	_cast(s, "fireball", p2.pos)
	var rej := s.spells.log_lines[-1].contains("REJECTED cooldown")
	_cast(s, "fireball", p2.pos)
	check("T-S-fireball-cooldown-288", rej and not s.spells.log_lines[-1].contains("REJECTED"), s.spells.log_lines[-1])
	# fireball range 233: target at 240 is never hit; despawn logged at 233
	s = sim_with(2, [C + Vector2(-120, 0), C + Vector2(135, 0)], false, ["patch", "boulder"])
	_cast(s, "fireball", s.players[1].pos)
	for i in 100: s.step({})
	var desp := s.spells.log_lines.filter(func(l): return l.contains("despawn at range"))
	check("T-S-fireball-range-233", _hits(s, "fireball").is_empty() and desp.size() == 1 and desp[0].contains("233.0000"), str(desp))
	# lightning 127 (instant: held key walking continues), Sage 152.4
	for dist in [120.0, 135.0]:
		s = _sp(["patch", "boulder"], Vector2(dist, 0))
		_cast(s, "lightning", s.players[1].pos)
		check("T-S-lightning-range-127-at-%d" % int(dist), _hits(s, "lightning").size() == (1 if dist < 127.0 else 0))
	s = _sp(["sage", "boulder"], Vector2(150, 0))
	_cast(s, "lightning", s.players[1].pos)
	check("T-S-lightning-sage-152.4", _hits(s, "lightning").size() == 1 and s.spells.log_lines.any(func(l): return l.contains("range=152.400")))
	s = _sp(["patch", "boulder"], Vector2(60, 0))
	var w0 := s.players[0].pos
	_cast(s, "lightning", s.players[1].pos, {"key_walk": Vector2(0, 1)})
	s.step({1: {"key_walk": Vector2(0, 1)}})
	var ws := float(s.rules.chars.patch.walk_wu_per_tick)
	check("T-S-instant-cast-walk-continues", absf(s.players[0].pos.y - w0.y - 2.0 * ws) < 1e-3, "dy=%.4f" % (s.players[0].pos.y - w0.y))
	# Fireball Bomb: lightning on own fireball -> radius 52, centre 9.333 / edge 5.6 dmg, push 1.099 / 0.6594, linear
	for edge in [0.0, 26.0, 52.0, 53.0]:
		s = sim_with(2, [C + Vector2(-100, 0), C + Vector2(-100, 90)], false, ["patch", "boulder"])
		var q: PlayerState = s.players[1]
		_cast(s, "fireball", C + Vector2(100, 0))
		for i in 30: s.step({})
		var nut: Dictionary = s.spells.projectiles[0]
		var tgt_pos: Vector2 = nut.pos + Vector2(0, edge + q.r)
		q.pos = tgt_pos; q.prev_pos = tgt_pos
		var hp0 := q.hp
		s.step({1: {"cast": {"ability": "lightning", "target": nut.pos + nut.dir * 3.89}}})
		var bl := s.spells.log_lines.filter(func(l): return l.begins_with("[bomb]"))
		var bh := _hits(s, "bomb")
		var f: float = 0.6 + 0.4 * (1.0 - edge / 52.0)
		if edge > 52.0:
			check("T-S-bomb-outside-52-no-hit", bl.size() == 1 and bh.is_empty(), str(bh))
		else:
			var dmg: float = hp0 - q.hp
			var push := float(bh[0].split("push=")[1].split(" ")[0]) if bh.size() else -1.0
			var exp_push: float = 1.0990 * f * (1.0 + (dmg) / 100.0) / q.mass
			check("T-S-bomb-linear-edge-%d" % int(edge), bl.size() == 1 and absf(dmg - 9.3333 * f) < 2e-3 and absf(push - exp_push) < 2e-3, "dmg=%.4f exp=%.4f push=%.4f exp=%.4f %s" % [dmg, 9.3333 * f, push, exp_push, str(bl)])
	# Bananarang D pick
	s = _sp(["patch", "boulder"], Vector2(80, 0))
	s.players[0].d_pick = "bananarang"
	check("T-S-d-pick-bananarang-owns-only-it", s.spells.owns(s.players[0], "bananarang") and not s.spells.owns(s.players[0], "lightning"))
	_cast(s, "lightning", s.players[1].pos)
	check("T-S-unpicked-lightning-rejected", s.spells.log_lines[-1].contains("REJECTED not owned"))
	_cast(s, "bananarang", s.players[1].pos)
	for i in 200: s.step({})
	check("T-S-bananarang-returns", s.spells.projectiles.is_empty() and s.spells.log_lines.any(func(l): return l.contains("caught") or l.contains(" bananarang ")))
	var ss := SelectServer.new(GameRules.new(), 1, 1)
	var before: String = ss.slots[0].d_pick
	ss.toggle_d_pick(1)
	check("T-S-select-d-pick-toggle", before == "lightning" and ss.slots[0].d_pick == "bananarang")
	# Canopy Slam: 12-tick crouch, 10 dmg in reach r+r+4, self 2
	s = _sp(["patch", "boulder"], Vector2(14, 0))
	var hp1 := s.players[0].hp; var hp2 := s.players[1].hp
	_cast(s, "canopy_slam", Vector2.ZERO)
	for i in 11: s.step({})
	var early := _hits(s, "slam").is_empty()
	s.step({})
	check("T-S-slam-12-tick-delay-10-dmg-self-2", early and absf(hp2 - s.players[1].hp - 10.0) < 1e-4 and absf(hp1 - s.players[0].hp - 2.0) < 1e-4, "hits=%s" % str(_hits(s, "slam")))
	# AMEND-S S6: Slam blast radius x2 (falloff stretched, damage unchanged)
	check("T-S6-slam-blast-mult-2", is_equal_approx(float(A.canopy_slam.blast_radius_mult), 2.0) and int(A.canopy_slam.reach_plus_wu) == 4 and int(A.canopy_slam.damage) == 10)
	var s6 := _sp(["patch", "boulder"], Vector2(14, 0))
	var R_old: float = s6.players[0].r + s6.players[1].r + float(A.canopy_slam.reach_plus_wu)
	var res := []
	for kd in [1.5, 1.98, 2.05]:
		s6 = _sp(["patch", "boulder"], Vector2(R_old * kd, 0))
		var h2: float = s6.players[1].hp
		_cast(s6, "canopy_slam", Vector2.ZERO)
		for i in 12: s6.step({})
		res.append(absf(h2 - s6.players[1].hp - 10.0) < 1e-4)
	var sfx: Array = s6.spells.fx.filter(func(f): return f.kind == "slam")
	check("T-S6-slam-hits-to-2x-old-radius-only", res == [true, true, false] and sfx.size() > 0 and is_equal_approx(float(sfx[0].r), 2.0 * (2.0 * s6.players[0].r + 4.0)), "R_old=%.2f res=%s" % [R_old, str(res)])
	# Teleport not owned in Gate 2
	if int(A.spells_gate) == 2:
		s = _sp()
		_cast(s, "teleport", C + Vector2(50, 50))
		check("T-S-gate2-no-teleport", s.spells.log_lines[-1].contains("REJECTED not owned") and s.players[0].pos == C)
	# mud shape rules (Q-O11): 3-5 circles, length 60-80, ratios, consecutive overlap
	var M: Dictionary = A.mud
	var rng := RandomNumberGenerator.new()
	var bad := 0; var made := 0
	for seed_i in 300:
		rng.seed = seed_i
		var sh := SpellSystem.mud_shape(M, rng)
		if sh.is_empty(): continue
		made += 1
		var L: float = sh[0][1] + sh[-1][1] + (sh[-1][0] as Vector2).x - (sh[0][0] as Vector2).x
		if not (sh.size() in [3, 4, 5]) or L < 60.0 - 1e-3 or L > 80.0 + 1e-3: bad += 1
		for i in sh.size() - 1:
			var ratio: float = sh[i + 1][1] / sh[i][1]
			if ratio < 0.70 - 1e-4 or ratio > 0.85 + 1e-4 or (sh[i][0] as Vector2).distance_to(sh[i + 1][0]) > sh[i][1] + sh[i + 1][1]: bad += 1
	check("T-S-mud-shape-rules", made > 100 and bad == 0, "made=%d bad=%d" % [made, bad])
	s = _sp()
	s.spells.mud = [[[C + Vector2(0, 10), 30.0]]]
	s.step({1: {"key_walk": Vector2(1, 0)}})
	check("T-S-mud-walk-x0.8", absf(s.players[0].pos.x - C.x - 0.8 * float(s.rules.chars.patch.walk_wu_per_tick)) < 1e-4)

func t_quick_cast() -> void:
	var A := DataLoader.load_json("res://data/ability_data.json")
	check("T-QC-data-quick-cast-no-reticle", bool(A.casting.quick_cast) and not bool(A.casting.aim_assist) and not A.casting.has("reticle_spells") and A.has("fireball") and not A.has("coconut") and A.has("fireball_bomb"))
	var R := DataLoader.load_json("res://data/game_rules.json")
	check("T-QC-keys-in-data", R.controls.hotkeys.fireball == "G" and R.controls.hotkeys.canopy_slam == "F" and R.controls.hotkeys.d_pick == "D" and R.controls.hotkeys.teleport == "R")
	# missile direction locked at keypress: moving the caster during the windup does not re-aim
	var s := _sp(["patch", "boulder"], Vector2(100, 0))
	_cast(s, "fireball", C + Vector2(100, 0))
	s.players[0].pos = C + Vector2(0, 30); s.players[0].prev_pos = s.players[0].pos
	for i in 18: s.step({})
	check("T-QC-missile-dir-locked-at-keypress", s.spells.projectiles.size() == 1 and (s.spells.projectiles[0].dir as Vector2).distance_to(Vector2.RIGHT) < 1e-5)
	# cursor close: fireball still travels its full 233
	s = sim_with(2, [C + Vector2(-120, 0), C + Vector2(0, 150)], false, ["patch", "boulder"])
	_cast(s, "fireball", C + Vector2(-110, 0))
	for i in 100: s.step({})
	check("T-QC-fireball-full-range-near-cursor", s.spells.log_lines.any(func(l): return l.contains("despawn at range 233.0000")))
	s = _sp(["patch", "boulder"], Vector2(0, 150))
	s.players[0].d_pick = "bananarang"
	_cast(s, "bananarang", C + Vector2(10, 0))
	for i in 18: s.step({})
	check("T-QC-bananarang-full-range", s.spells.projectiles.size() == 1 and absf(float(s.spells.projectiles[0].turn_wu) - 187.5) < 1e-6)
	# Fireball hit leaves a placeholder scorch fx where it hits
	s = _sp(["patch", "boulder"], Vector2(60, 0))
	_cast(s, "fireball", s.players[1].pos)
	for i in 40: s.step({})
	check("T-QC-fireball-scorch-fx", s.spells.fx.any(func(f): return f.kind == "scorch") and _hits(s, "fireball").size() == 1)

func t_spells_m3() -> void:
	var A := DataLoader.load_json("res://data/ability_data.json")
	if int(A.spells_gate) < 3: return
	var s := _sp()
	check("T-S3-teleport-owned", s.spells.owns(s.players[0], "teleport"))
	_cast(s, "teleport", C + Vector2(0, 300))
	check("T-S3-teleport-range-180", absf(s.players[0].pos.distance_to(C) - 180.0) < 1e-3, str(s.players[0].pos))
	s = _sp(["sage", "boulder"])
	_cast(s, "teleport", C + Vector2(0, 300))
	check("T-S3-teleport-sage-216", absf(s.players[0].pos.distance_to(C) - 216.0) < 1e-3)
	s = _sp()
	_cast(s, "teleport", C + Vector2(0, 40))
	var short_ok := s.players[0].pos.distance_to(C + Vector2(0, 40)) < 1e-3
	s = sim_with(2, [C + Vector2(0, 200), C], false, ["patch", "boulder"])
	_cast(s, "teleport", C + Vector2(0, 600))
	var p := s.players[0]
	check("T-S3-teleport-water-steps-back", not s.rules.is_in_water(p.pos, s.arena.radius, p.r) and absf(p.pos.x - C.x) < 1e-4 and p.pos.y > C.y + 200.0 and p.pos.distance_to(C) + p.r > s.arena.radius - 0.6, str(p.pos))
	s = sim_with(2, [C + Vector2(-150, 0), C + Vector2(0, 150)], true, ["patch", "boulder"])
	var rk: Obstacle = rock_of(s)
	var start := rk.pos + (C - rk.pos).normalized() * 100.0
	s.players[0].pos = start; s.players[0].prev_pos = start
	if rk != null:
		_cast(s, "teleport", rk.pos)
		var pp := s.players[0].pos
		check("T-S3-teleport-blocked-steps-back", pp.distance_to(rk.pos) >= rk.radius + s.players[0].r - 1e-4 and pp.distance_to(rk.pos) < rk.radius + s.players[0].r + 0.6, "d=%.3f" % pp.distance_to(rk.pos))
	else: check("T-S3-teleport-blocked-steps-back", false, "no obstacle in reach")
	check("T-S3-teleport-short-exact", short_ok)
	s = _sp()
	s.players[0].kb = Vector2(2.0, 0)
	_cast(s, "teleport", C + Vector2(0, -50))
	check("T-S3-teleport-kb-scaled-0.8", absf(s.spells.log_lines[-1].split("kb=")[1].to_float() - 1.6) < 1e-3, s.spells.log_lines[-1])
	_cast(s, "teleport", C)
	check("T-S3-teleport-cooldown", s.spells.log_lines[-1].contains("REJECTED cooldown"))

## Game Art Director VFX spec 2026-10-28: 8 casters, every spell inside 2 s -> <= 40 FX draws, <= 400 particles;
## every effect kind builds; display only (the replay hash is unchanged by the view).
func t_spell_vfx() -> void:
	var V := DataLoader.load_json("res://data/spell_vfx.json")
	var s := sim_with(8, [], false)
	for i in 8:
		if i % 2 == 1: s.players[i].d_pick = "bananarang"
	var fx := SpellFx3D.new(); root.add_child(fx); fx.setup(s)
	var worst := {"draws": 0, "particles": 0}
	var kinds := {}
	var h0 := ""
	for t in 150:
		var cmds := {}
		var ab := ""
		match t:
			0: ab = "fireball"
			20: ab = "d_pick"
			40: ab = "canopy_slam"
			60: ab = "teleport"
			100: ab = "fireball"
		if ab != "":
			for p in s.players:
				var a: String = p.d_pick if ab == "d_pick" else ab
				cmds[p.id] = {"cast": {"ability": a, "target": C}}
		s.step(cmds)
		fx.sync()
		for f in s.spells.fx: kinds[f.kind] = true
		var b := fx.budget()
		if b.draws > worst.draws: worst["at"] = t; worst["detail"] = fx.budget_detail()
		worst.draws = maxi(worst.draws, b.draws); worst.particles = maxi(worst.particles, b.particles)
	check("T-VFX-budget-8p-draws", worst.draws > 0 and worst.draws <= int(V.budget.max_draw_calls), str(worst))
	check("T-VFX-budget-8p-particles", worst.particles > 0 and worst.particles <= int(V.budget.max_particles), str(worst))
	print("[vfx-budget] 8 players worst draws=%d particles=%d at=%s detail=%s kinds=%s" % [worst.draws, worst.particles, str(worst.get("at")), str(worst.get("detail")), str(kinds.keys())])
	# each fx kind the sim emits has a builder, and each builds without error
	var src := FileAccess.get_file_as_string("res://scripts/client/view3d/spell_fx3d.gd")
	var ok := true
	for k in ["scorch", "fireball_end", "lightning", "bomb", "slam", "teleport", "bananarang_hit", "bananarang_bounce", "bananarang_catch"]:
		if not src.contains('"%s"' % k): ok = false
	check("T-VFX-all-kinds-handled", ok)
	check("T-VFX-no-glow-trails", not src.contains("glow_enabled") and not src.contains("Trail") and not src.contains("OmniLight"))
	check("T-VFX-fixed-seed", src.contains("use_fixed_seed") and src.contains("fixed_fps = 60"))
	var sh := FileAccess.get_file_as_string("res://scripts/client/view3d/fx_unshaded.gdshader") + FileAccess.get_file_as_string("res://scripts/client/view3d/fx_ring.gdshader")
	check("T-VFX-unshaded-shaders", sh.count("unshaded") >= 2)
	# Addendum C: 8 players all throwing the bigger blade + lightning; budget holds, telegraphs never dropped
	var s8 := sim_with(8, [], false)
	for p in s8.players: p.d_pick = "bananarang" if p.id % 2 == 0 else "lightning"
	var fx8 := SpellFx3D.new(); root.add_child(fx8); fx8.setup(s8)
	var w8 := {"draws": 0, "particles": 0}
	var tele_ok := true
	for t in 220:
		var cm := {}
		if t == 0 or t == 30:
			for p in s8.players: cm[p.id] = {"cast": {"ability": p.d_pick if t == 0 else "fireball", "target": C}}
		s8.step(cm); fx8.sync()
		var b8 := fx8.budget()
		if b8.draws > w8.draws: w8["t"] = t; w8["d"] = fx8.budget_detail()
		w8.draws = maxi(w8.draws, b8.draws); w8.particles = maxi(w8.particles, b8.particles)
		for k in fx8.tele: if fx8.tele[k].root.visible == false: tele_ok = false
	print("[vfx-budget] 8p banana+lightning+fireball worst draws=%d particles=%d at=%s detail=%s" % [w8.draws, w8.particles, str(w8.get("t")), str(w8.get("d"))])
	check("T-VFX-C-budget-8p-blade-lightning", w8.draws > 0 and w8.draws <= int(V.budget.max_draw_calls) and w8.particles <= int(V.budget.max_particles) and tele_ok, str(w8))
	# Addendum E: blue-white lightning, swirl fireball, reverted banana, outline-only slam
	var lj := JSON.stringify(V.lightning).replace("No fx_bolt / fx_swipe", "")
	check("T-VFX-E-lightning-no-yellow", not lj.contains("fx_bolt") and not lj.contains("fx_swipe") and not lj.contains("ff7b3a") and String(V.lightning.sheath_col) == "fx_arc_light" and String(V.lightning.tip_col) == "fx_arc_dark")
	var st1: Array = fx.bolt_strands(Vector2.ZERO, Vector2(100, 0), 7)
	var st2: Array = fx.bolt_strands(Vector2.ZERO, Vector2(100, 0), 7)
	var st3: Array = fx.bolt_strands(Vector2.ZERO, Vector2(100, 0), 8)
	var nbr := st1.filter(func(x): return x.tip).size()
	var maxdev := 0.0
	for p in st1[0].pts: maxdev = maxf(maxdev, absf((p as Vector2).y))
	check("T-VFX-E-lightning-forks", (st1[0].pts as Array).size() == 65 and nbr >= 2 and nbr <= 8 and str(st1) == str(st2) and str(st1) != str(st3) and maxdev > 1.0 and maxdev < 40.0, "n=%d br=%d dev=%.1f" % [(st1[0].pts as Array).size(), nbr, maxdev])
	var FB: Dictionary = V.fireball.body
	check("T-VFX-E-fireball-swirl", String(FB.core_col) == "fx_white" and String(FB.mid_col) == "fx_bolt" and String(FB.edge_col) == "fx_swipe" and int(FB.tongues) >= 6 and int(FB.trail_pool) >= 24 and not FB.has("comet") and not FB.has("shell_r"))
	var LF: Dictionary = V.lightning
	check("T-VFX-F-lightning-widths", float(LF.sheath_max_wu) <= 3.6 and float(LF.sheath_wu) <= 3.6 and float(LF.core_wu) <= 1.05 and int(LF.subdiv) == 6 and int(LF.branches[0]) == 2 and int(LF.branches[1]) == 4 and int(LF.sub_branches[1]) == 0 and float(LF.branch_len_k[1]) <= 0.2)
	check("T-VFX-F-lightning-crater-glow-smoke", String(LF.glow_col) == "fx_arc_light" and float(LF.term_glow_r) >= 2.0 and int(LF.wisps) >= 3)   # steer P: crater/puddle superseded
	check("T-VFX-F-fireball-tongues-embers", int(FB.tongues) >= 6 and float(FB.tongue_len_diam[0]) >= 2.5 and float(FB.tongue_len_diam[1]) <= 3.0 and float(FB.ember_wu) >= 0.5 and float(FB.tongue_white_k) <= 0.15 and float(FB.rim_alpha) >= 0.3 and float(FB.rim_alpha) <= 0.4)
	check("T-VFX-F-slam-cracks-dust", int(V.canopy_slam.cracks.hold_ticks) == 20 and is_equal_approx(float(V.canopy_slam.cracks.alpha), 0.6) and is_equal_approx(float(V.canopy_slam.dust.alpha), 0.4))
	check("T-VFX-F-banana-floors", float(V.bananarang.chevron_min_px) >= 12.0 and float(V.bananarang.trail_dot_px) >= 4.0)
	var BI: Dictionary = V.fireball_bomb
	var bjs := JSON.stringify(BI)
	check("T-VFX-I-bomb-soft-no-outline", not BI.has("scorch_rim_col") and not BI.has("pop_col") and not BI.has("flash_white_ticks") and float(BI.ring_alpha) >= 0.3 and float(BI.ring_alpha) <= 0.4 and String(BI.glow[0][0]) == "fx_swipe" and String(BI.glow[1][0]) == "fx_bolt" and not bjs.contains("\"outline\"") and float(BI.scorch_alpha) < 1.0)
	check("T-VFX-I-lightning-one-stroke", not bool(V.lightning.braid) and fx.bolt_strands(Vector2(0, 0), Vector2(90, 0), 5).filter(func(x): return not x.tip and not x.get("braid", false)).size() == 1 and int(V.lightning.term_glow_ticks) > 0)
	check("T-VFX-I-fireball-painterly", String(FB.rim_col) != "outline" and float(FB.soft_edge) > 0.0 and float(FB.tongue_curve) > 0.0)
	check("T-VFX-I-slam-readable", float(V.canopy_slam.cracks.min_px) >= 2.0 and float(V.canopy_slam.dust.min_px) > 0.0 and is_equal_approx(float(V.canopy_slam.cracks.alpha), 0.6) and is_equal_approx(float(V.canopy_slam.dust.alpha), 0.4))
	check("T-VFX-I-banana-tips-dots", float(V.bananarang.tip_wu) >= 2.0 and int(V.bananarang.trail_dots) >= 4 and float(V.bananarang.trail_dot_px) >= 4.0 and not V.bananarang.has("spike_col"))
	check("T-VFX-I-teleport-trim", int(V.teleport.out.particles) <= 5)
	check("T-VFX-K-lightning-crater-glow", not V.lightning.has("crater_r") and not V.lightning.has("glow_r") and float(V.lightning.term_glow_alpha) >= 0.6)   # steer P: no floor footprint
	var LM: Dictionary = V.lightning
	var mstr := fx.bolt_strands(Vector2(0, 0), Vector2(90, 0), 5)
	var mforks := mstr.filter(func(x): return x.tip).size()
	var mbraid := mstr.filter(func(x): return x.get("braid", false)).size()
	var core_m := float(LM.sheath_max_wu) * float(LM.core_max_k)
	var braid_half := float(LM.braid_amp_wu) + core_m * float(LM.braid_w_k) * 0.5
	print("[vfx-M] sheath_max_wu=", LM.sheath_max_wu, " braid_strands=", mbraid, " braid_outer_half_wu=", braid_half, " forks=", mforks, " fork_len_k=", LM.branch_len_k, " spark_near_wu=", LM.spark_near_wu, " impact_spark_travel_wu=", float(LM.spark_vel) * float(LM.spark_life_ticks))
	check("T-VFX-M-bolt-restyle", mbraid >= 1 and mbraid <= 2 and braid_half <= float(LM.sheath_max_wu) * 0.5 and mforks >= 2 and mforks <= 4 and int(LM.sub_branches[1]) == 0 and float(LM.branch_len_k[0]) >= 0.08 and float(LM.branch_len_k[1]) <= 0.18 and float(LM.spark_near_wu) <= 2.0 and float(LM.spark_vel) * float(LM.spark_life_ticks) <= 1.0 and float(LM.taper_near_k) < 1.0 and [LM.braid_col, LM.spark_col, LM.core_col, LM.sheath_col, LM.sheath_edge_col, LM.tip_col].all(func(c): return String(c).begins_with("fx_arc") or String(c) == "fx_white"))
	# Owner steer O: thick straight bolt (x3 of 1.2), short impact flare, line-shaped crater; fireball has no ground scar, shadow only
	var fxsrc := FileAccess.get_file_as_string("res://scripts/client/view3d/spell_fx3d.gd")
	print("[vfx-O] sheath_wu=", LM.sheath_wu, " core_wu=", LM.core_wu, " jitter_k=", LM.jitter_k, " flare_r=", LM.flare_r, " flare_ticks=", LM.flare_ticks)
	check("T-VFX-O-thick-line-bolt", float(LM.sheath_wu) >= 1.2 and float(LM.sheath_wu) <= 2.4 and float(LM.jitter_k) <= 0.08 and int(LM.flare_ticks) <= 3 and float(LM.flare_r) <= 1.5)
	check("T-VFX-O-fireball-no-ground-scar", not fxsrc.contains("B.trail_every_ticks") and not fxsrc.contains("I.scorch_life_ticks") and fxsrc.contains("\"shadow\"") and float(V.fireball.body.shadow_r_k) <= 1.5)
	# Owner steer P: lightning terminates (no floor decals), 3-5 rising wisps 1-1.5 WU ~0.5 s; fireball licks rooted at the ball, orange tips, 8-12 embers, no flight smoke
	var LP: Dictionary = V.lightning
	var l0 := fxsrc.find("func _lightning(")
	var lsrc := fxsrc.substr(l0, fxsrc.find("\nfunc ", l0 + 10) - l0)
	print("[vfx-P] wisps=", LP.wisps, " wisp_r=", LP.wisp_r, " wisp_life_s=", float(LP.wisp_life_ticks) / 60.0, " embers_alive=", int(V.fireball.body.ember_life_ticks) / int(V.fireball.body.ember_every_ticks))
	check("T-VFX-P-lightning-no-floor-footprint", not lsrc.contains("\"crater\"") and not lsrc.contains("\"trench\"") and not lsrc.contains("L.strip_") and not lsrc.contains("_decal(t"))
	check("T-VFX-P-lightning-smoke-wisps", int(LP.wisps) >= 3 and int(LP.wisps) <= 5 and float(LP.wisp_r[0]) >= 1.0 and float(LP.wisp_r[1]) <= 3.0 and float(LP.wisp_alpha) <= 0.8 and float(LP.wisp_life_ticks) / 60.0 >= 0.45 and float(LP.wisp_life_ticks) / 60.0 <= 0.75 and float(LP.wisp_rise) > 0.0 and int(LP.wisp_stagger_ticks) >= 3 and int(LP.wisp_stagger_ticks) <= 5 and not fxsrc.contains("\"wisp\""))
	var FP: Dictionary = V.fireball.body
	var ea := int(FP.ember_life_ticks) / int(FP.ember_every_ticks)
	check("T-VFX-P-fireball-licks-embers-shadow", int(FP.tongues) >= 6 and FP.tongue_len_k.size() == 6 and float(FP.tongue_white_k) == 0.0 and ea >= 8 and ea <= 28 and not FP.has("smoke_every_ticks") and float(FP.shadow_alpha) >= 0.5 and float(FP.shadow_r_k) <= 1.5)
	check("T-VFX-E-banana-revert", String(V.bananarang.col) == "fx_bolt" and String(V.bananarang.tip_col) == "earth_dark" and String(V.bananarang.hull_col) == "outline" and not V.bananarang.has("size_k") and not V.bananarang.has("spike_col") and not V.bananarang.has("blob_col") and int(V.bananarang.spin_steps) == 8 and fx.banana_scale(16.0) <= 2.5 and fx.banana_scale(16.0) >= 1.6)
	var SR: Dictionary = V.canopy_slam.ring
	var sl_sh := FileAccess.get_file_as_string("res://scripts/client/view3d/fx_slam_ring.gdshader")
	check("T-VFX-E-slam-no-fill", not V.canopy_slam.has("telegraph") and not V.canopy_slam.has("blast") and sl_sh.contains("discard") and is_equal_approx(float(SR.under_a), 0.4) and is_equal_approx(float(SR.gold_a), 0.55) and int(SR.dashes) == 24 and is_equal_approx(float(SR.duty), 0.6) and is_equal_approx(float(SR.rot_deg_s), 20.0) and is_equal_approx(float(SR.bright_gold_a), 0.75) and int(SR.bright_ticks) == 6 and int(SR.fade_ticks) == 15 and String(SR.gold_col) == "fx_slam")
	var sp := s.players[0]
	check("T-VFX-E-slam-radius-follows-gameplay", is_equal_approx(fx.slam_radius(sp), 2.0 * (2.0 * float(sp.r) + 4.0)))
	var pal_e := {}
	for c in DataLoader.load_json("res://art/palette.json").colors: pal_e[String(c.id)] = String(c.hex).to_lower()
	check("T-VFX-E-palette-additions", pal_e.get("fx_arc_light") == "#c8f0ff" and pal_e.get("fx_arc") == "#5cc8ff" and pal_e.get("fx_arc_dark") == "#2a6fc0" and pal_e.get("fx_smoke") == "#8e8a96")
	fx8.queue_free()
	# Addendum E4/E7.3: per-spell 8-player budget (all 8 cast the same spell), telegraphs intact
	var eb := {}
	var e_ok := true
	for ab in ["fireball", "lightning", "bananarang", "canopy_slam"]:
		var se := sim_with(8, [], false)
		for p in se.players: p.d_pick = ab if ab in ["lightning", "bananarang"] else p.d_pick
		var fe := SpellFx3D.new(); root.add_child(fe); fe.setup(se)
		var we := {"draws": 0, "particles": 0}
		for t in 200:
			var ce := {}
			if t == 0:
				for p in se.players: ce[p.id] = {"cast": {"ability": ab, "target": C}}
			se.step(ce); fe.sync()
			var be := fe.budget()
			we.draws = maxi(we.draws, be.draws); we.particles = maxi(we.particles, be.particles)
			for k in fe.tele:
				for g in fe.tele[k].root.find_children("*", "GeometryInstance3D", true, false):
					if g.layers == 0: e_ok = false
		eb[ab] = we
		if we.draws > int(V.budget.max_draw_calls) or we.particles > int(V.budget.max_particles) or we.draws == 0: e_ok = false
		fe.queue_free()
	print("[vfx-budget-E] 8p per spell %s" % str(eb))
	check("T-VFX-E-budget-8p-per-spell", e_ok, str(eb))
	# palette ids used by spell_vfx.json all exist
	var pal := {}
	for c in DataLoader.load_json("res://art/palette.json").colors: pal[String(c.id)] = true
	var missing := []
	_collect_ids(V, pal, missing)
	check("T-VFX-palette-ids", missing.is_empty(), str(missing))
	# Addendum A (audit of 82e921b): numbers from data, telegraphs never masked by the limiter
	var F: Dictionary = V.fireball
	check("T-VFX-A-fireball-sizes", is_equal_approx(float(F.telegraph.bead_r_max), 4.1) and is_equal_approx(float(F.telegraph.lift_wu), 3.0))
	check("T-VFX-A-banana-slam-teleport", is_equal_approx(float(V.bananarang.mesh_scale), 1.6) and int(V.teleport.monkey_flash_ticks) == 6)
	check("T-VFX-A-min-size-no-camera", fx.min_scale(Vector3.ZERO, 8.2, 12.0) == 1.0 and float(V.min_size.cap) == 2.5)
	# Addendum B
	var MS: Dictionary = V.min_size
	check("T-VFX-B-top-edge-basis", is_equal_approx(1280.0 / float(MS.view_wu) * float(MS.top_edge_k), 1.46))
	var T: Dictionary = F.telegraph
	check("T-VFX-B-bead", is_equal_approx(float(T.bead_r_max), 4.1) and String(T.outline_col) == "outline" and String(T.core_col) == "fx_white" and is_equal_approx(float(T.core_r), 1.6))
	var Bv: Dictionary = V.bananarang
	check("T-VFX-B-banana", is_equal_approx(float(Bv.mesh_scale), 1.6) and is_equal_approx(float(Bv.hand_scale), 1.0) and fx.banana_scale(16.0) >= 1.6)
	var Cc: Dictionary = Bv.catch
	check("T-VFX-B-catch-ring", is_equal_approx(float(Cc.r), 8.0) and String(Cc.ring_col) == "fx_bolt" and String(Cc.rim_col) == "outline" and int(Cc.ring_ticks) == 10 and fx.sh_ring_nd.code.contains("depth_test_disabled"))
	var s2 := sim_with(8, [], false)
	var fx2 := SpellFx3D.new(); root.add_child(fx2); fx2.setup(s2)
	var c2 := {}
	for p in s2.players: c2[p.id] = {"cast": {"ability": "fireball", "target": C}}
	s2.step(c2)
	for t in 8: s2.step({}); fx2.sync()   # 8 beads winding up (telegraphs)
	var tele8_ok := fx2.tele.size() > 0
	for d in fx2.tele.values():
		for g in d.root.find_children("*", "GeometryInstance3D", true, false):
			if g.layers == 0: tele8_ok = false
	check("T-VFX-A-telegraphs-never-dropped", tele8_ok, "tele=%d" % fx2.tele.size())
	check("T-VFX-A-hitbox-unchanged", is_equal_approx(float(s2.spells.A.fireball.hit_radius_wu), 4.6) and is_equal_approx(float(s2.spells.A.bananarang.hit_radius_wu), 3.6))
	fx2.queue_free()
	fx.queue_free()

func _collect_ids(d, pal: Dictionary, missing: Array) -> void:
	if d is Dictionary:
		for k in d:
			var v = d[k]
			if v is String and (String(k).ends_with("col") or String(k) == "col") and not pal.has(v): missing.append(v)
			elif v is Array and String(k).ends_with("ramp"):
				for x in v:
					if not pal.has(x): missing.append(x)
			else: _collect_ids(v, pal, missing)
