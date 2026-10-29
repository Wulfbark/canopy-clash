extends SceneTree
## AMEND-Q G1-AC50: fixture replays through the server simulation (scripts/shared), per-tick state hash
## (positions, HP, radius, alive/eliminated tick, obstacles, events; float64 bytes) and a final replay hash.
## Run in each checkout:  godot --headless --path <checkout> -s <this file> -- --out=FILE
## Uses only scripts/shared classes, so the same file runs unchanged on the 2D baseline (1683a51).
const ROSTER := ["patch", "cinder", "kip", "sage", "boulder", "brutus", "tuck", "flick"]
var out: FileAccess
var finals := {}
var mud_off := false   # g4-spells (tools/ci_checks.json): --mud-off forces 0 mud patches; ignored on checkouts without mud

func _init() -> void:
	var path := "user://replay_hash.log"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): path = a.trim_prefix("--out=")
		if a == "--mud-off": mud_off = true
	out = FileAccess.open(path, FileAccess.WRITE)
	_fx_shrink_water()
	_fx_select_ac30()
	_fx_large_seeded()
	_fx_bot8()
	for k in finals: print("[ac50] final %s %s" % [k, finals[k]])
	out.close()
	quit()

func _sha(b: PackedByteArray) -> String:
	var c := HashingContext.new(); c.start(HashingContext.HASH_SHA256); c.update(b); return c.finish().hex_encode()

func _state_bytes(s: Simulation) -> PackedByteArray:
	var b := PackedByteArray()
	var vals := PackedFloat64Array([s.tick_n, s.global_tick, s.arena.radius, s.arena.telegraph_start_tick, s.arena.next_step_tick, 1.0 if s.round_over else 0.0, s.winner_id])
	for p in s.players:
		vals.append_array([p.pos.x, p.pos.y, p.hp, p.dp, 1.0 if p.alive else 0.0, p.eliminated_tick, 1.0 if p.in_water else 0.0, p.kb.x, p.kb.y])
	for o in s.obstacles:
		vals.append_array([o.pos.x, o.pos.y, o.hp, 1.0 if o.sunk else 0.0, o.sunk_tick])
	b.append_array(vals.to_byte_array())
	b.append_array(("|".join(s.arena.log_lines)).to_utf8_buffer())
	return b

func _run(name: String, s: Simulation, drivers: Dictionary, script: Callable, cap: int) -> void:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	var t := 0
	while t < cap and not (s.round_over and s.tick_n >= s.round_end_tick + 60):
		var inputs := {}
		if s.countdown_left == 0:
			for pid in drivers:
				var p: PlayerState = s.players[pid - 1]
				if p.alive:
					var c: Dictionary = drivers[pid].command_for(p, s.tick_n, s.arena.radius)
					if not c.is_empty(): inputs[pid] = c
			var sc: Dictionary = script.call(s)
			for pid in sc: inputs[pid] = sc[pid]
		s.step(inputs)
		var h := _sha(_state_bytes(s))
		ctx.update(h.to_utf8_buffer())
		out.store_line("%s tick=%d global=%d %s" % [name, s.tick_n, s.global_tick, h])
		t += 1
	finals[name] = ctx.finish().hex_encode()
	out.store_line("%s FINAL ticks=%d %s" % [name, t, finals[name]])

## AC6/AC7: 2p injected layout, P1 walks into the water and back (autoplay orders), P2 = seeded test monkey.
func _fx_shrink_water() -> void:
	var r := GameRules.new()
	var s := Simulation.new(r)
	s.layout_mode = "injected"
	s.match_seed = 1
	var sp := s.spawn_points(2)
	s.add_player(sp[0], "patch"); s.add_player(sp[1], "cinder")
	s.start_round(sp); s.begin_countdown()
	var c := r.center; var r0 := r.start_radius(2)
	_run("shrink_water", s, {2: DummyDriver.new(r, int(r.dummy.default_seed))}, func(sm):
		var t: int = sm.tick_n
		if t == 30: return {1: {"order": c + Vector2(-(r0 + 20.0), 0)}}
		if t == 150: return {1: {"order": sm.players[0].pos + Vector2(60, 0)}}
		if t == 260: return {1: {"order": c + Vector2(-40, 0)}}
		if t == 2000: return {1: {"order": c + Vector2(r0 + 60.0, 0)}}
		return {}, 9000)

## AC30 QA repro: 8 slots, human highlights + locks kip on select tick 30; seed 7.
func _fx_select_ac30() -> void:
	var r := GameRules.new()
	var ss := SelectServer.new(r, 1, 7, 7)
	var ctx := HashingContext.new(); ctx.start(HashingContext.HASH_SHA256)
	var n := 0
	while not ss.done and n < 3000:
		if ss.tick == 30: ss.highlight(1, "kip"); ss.lock(1)
		ss.step()
		var h := (str(ss.tick) + str(ss.picks()) + str(ss.taken()) + str(ss.done)).sha256_text()
		ctx.update(h.to_utf8_buffer())
		out.store_line("select_ac30 tick=%d %s" % [ss.tick, h])
		n += 1
	finals["select_ac30"] = ctx.finish().hex_encode()
	out.store_line("select_ac30 FINAL ticks=%d picks=%s %s" % [n, str(ss.picks()), finals["select_ac30"]])

## Large arena, random seeded layout (match_seed 4242), 6 players, P2..P6 seeded test monkeys.
func _fx_large_seeded() -> void:
	var r := GameRules.new()
	var s := Simulation.new(r)
	if mud_off and "mud_enabled" in s: s.set("mud_enabled", false)
	s.layout_mode = "random"; s.match_seed = 4242
	var sp := s.spawn_points(6)
	for i in 6: s.add_player(sp[i], ROSTER[i])
	s.start_round(sp); s.begin_countdown()
	var d := {}
	for i in range(2, 7): d[i] = DummyDriver.new(r, 100 + i)
	_run("large_seeded", s, d, func(_sm): return {}, 4000)

## One 8-player bot round to the end: every slot driven by its own seeded test-monkey driver, seed 99.
func _fx_bot8() -> void:
	var r := GameRules.new()
	var s := Simulation.new(r)
	s.layout_mode = "random"; s.match_seed = 99
	var sp := s.spawn_points(8)
	for i in 8: s.add_player(sp[i], ROSTER[i])
	s.start_round(sp); s.begin_countdown()
	var d := {}
	for i in range(1, 9): d[i] = DummyDriver.new(r, 990 + i)
	_run("bot8", s, d, func(_sm): return {}, 20000)
