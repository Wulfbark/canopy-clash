class_name Simulation
extends RefCounted
## 60 Hz authoritative sim. Gate 1 phases: arena radius -> inputs -> move -> water -> eliminations.

signal eliminated(player_id: int, tick: int)

var rules: GameRules
var arena: ArenaState
var players: Array[PlayerState] = []
var tick_n := 0
var trace := false
var trace_lines: Array[String] = []

func _init(r: GameRules = null) -> void:
	rules = r if r else GameRules.new()
	arena = ArenaState.new(rules)

func add_player(p: Vector2) -> PlayerState:
	var ps := PlayerState.new(players.size() + 1, p)
	players.append(ps)
	return ps

func alive_count() -> int:
	var n := 0
	for p in players:
		if p.alive: n += 1
	return n

func step(inputs := {}) -> void:
	arena.tick(tick_n, alive_count())
	for p in players:
		if p.alive and inputs.has(p.id):
			p.input_dir = inputs[p.id].get("move", Vector2.ZERO)
			if inputs[p.id].has("aim"):
				var a: Vector2 = inputs[p.id]["aim"]
				if a.length() > 0.0001: p.aim = a.normalized()
	for p in players:
		if p.alive: p.pos += rules.move_delta(p.input_dir)
	var drowned: Array[PlayerState] = []
	for p in players:
		if p.alive:
			var dist := p.pos.distance_to(rules.center)
			var wet := rules.is_in_water(p.pos, arena.radius)
			if trace:
				var l := "tick=%d id=%d dist+7=%.4f radius=%.4f water=%s" % [tick_n, p.id, dist + rules.collision_radius, arena.radius, wet]
				trace_lines.append(l)
			if wet: drowned.append(p)
	for p in drowned:
		p.alive = false
		p.eliminated_tick = tick_n
		eliminated.emit(p.id, tick_n)
	tick_n += 1
