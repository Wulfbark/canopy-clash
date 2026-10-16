class_name Simulation
extends RefCounted
## 60 Hz authoritative sim. Gate 1 phases:
## arena radius step -> inputs -> move -> water drain -> 0 HP eliminations and round end.
## Round ends when a round started with >=2 players has <=1 alive (same-tick final 0 HP = draw);
## the shrink stops then.

signal eliminated(player_id: int, tick: int)
signal round_ended(tick: int, winner_id: int)  # winner_id -1 = same-tick draw

var rules: GameRules
var arena: ArenaState
var players: Array[PlayerState] = []
var tick_n := 0
var round_index := 0
var round_over := false
var round_end_tick := -1
var winner_id := -1
var trace := false
var trace_lines: Array[String] = []

func _init(r: GameRules = null) -> void:
	rules = r if r else GameRules.new()
	arena = ArenaState.new(rules, 2, 0)

func add_player(p: Vector2) -> PlayerState:
	var ps := PlayerState.new(players.size() + 1, p, rules.max_milli_hp)
	players.append(ps)
	return ps

## Call after adding players (or at any round start): full HP, arena from player count.
func start_round(spawns: Array = []) -> void:
	round_over = false
	round_end_tick = -1
	winner_id = -1
	for i in players.size():
		var p := players[i]
		p.hp_milli = rules.max_milli_hp
		p.alive = true
		p.eliminated_tick = -1
		p.in_water = false
		p.water_entry_tick = -1
		p.water_ticks = 0
		p.input_dir = Vector2.ZERO
		if i < spawns.size(): p.pos = spawns[i]
	arena.reset(players.size(), tick_n, players.size())

## Evenly spaced spawns on the start_radius/2 ring (rotation offset 0 in Gate 1).
func spawn_points(n: int) -> Array:
	var out := []
	var rr := rules.spawn_ring_radius(n)
	for i in n:
		out.append(rules.center + Vector2.from_angle(PI + TAU * i / n) * rr)
	return out

func alive_count() -> int:
	var n := 0
	for p in players:
		if p.alive: n += 1
	return n

func step(inputs := {}) -> void:
	# 1 arena radius
	arena.tick(tick_n, alive_count())
	# 2 inputs
	for p in players:
		if p.alive and inputs.has(p.id):
			p.input_dir = inputs[p.id].get("move", Vector2.ZERO)
			if inputs[p.id].has("aim"):
				var a: Vector2 = inputs[p.id]["aim"]
				if a.length() > 0.0001: p.aim = a.normalized()
	# 3 move (same speed in and out of water)
	for p in players:
		if p.alive: p.pos += rules.move_delta(p.input_dir)
	# 4 water drain (entry tick included)
	for p in players:
		if not p.alive: continue
		var wet := rules.is_in_water(p.pos, arena.radius)
		if wet:
			if not p.in_water: p.water_entry_tick = tick_n
			p.water_ticks = p.water_ticks + 1 if p.in_water else 1
			p.hp_milli -= rules.drain_milli
		else:
			p.water_ticks = 0
		p.in_water = wet
		if trace:
			trace_lines.append("tick=%d id=%d dist+7=%.4f radius=%.4f water=%s hp_milli=%d" % [tick_n, p.id, p.pos.distance_to(rules.center) + rules.collision_radius, arena.radius, wet, p.hp_milli])
	# 5 eliminations (hp <= 0) and round end
	for p in players:
		if p.alive and p.hp_milli <= 0:
			p.alive = false
			p.in_water = false
			p.eliminated_tick = tick_n
			eliminated.emit(p.id, tick_n)
	if not round_over and players.size() >= 2 and alive_count() <= 1:
		round_over = true
		round_end_tick = tick_n
		for p in players:
			if p.alive: winner_id = p.id
		arena.stop(tick_n)
		print("[sim] round end tick=%d winner=%s" % [tick_n, str(winner_id) if winner_id > 0 else "draw"])
		round_ended.emit(tick_n, winner_id)
	tick_n += 1
