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
var obstacles: Array[Obstacle] = []
var obstacle_log: Array[String] = []
var obstacles_enabled := true   # unit tests of pure movement may disable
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
		p.kb = Vector2.ZERO
		p.dp_milli = 0
		if i < spawns.size(): p.pos = spawns[i]
	arena.reset(players.size(), tick_n, players.size())
	_place_obstacles()

## Gate 1 (Amendment D): 1 rock at 0.8R and 1 tree at 0.35R, on the halfway angles of spawn 1 (+90 / -90 deg).
## Placed (or reset to full state) at every round start.
func _place_obstacles() -> void:
	var g: Dictionary = rules.obs.gate1
	var r0 := arena.radius
	var a0 := PI  # spawn 1 angle (see spawn_points)
	if obstacles.is_empty() and obstacles_enabled:
		var oid := 1
		for kind in ["rock", "tree"]:
			var d: Dictionary = g[kind]
			for k in int(d["count"]):
				var p := rules.center + Vector2.from_angle(a0 + deg_to_rad(float(d["angle_offset_from_spawn1_deg"]))) * (float(d["r_frac_of_start_radius"]) * r0)
				obstacles.append(Obstacle.new(oid, kind, p, float(d["collision_radius_wu"]), int(d.get("hp_milli", 0))))
				oid += 1
	if not obstacles_enabled: obstacles.clear(); return
	for o in obstacles: o.reset()
	_olog("[server] obstacles reset tick=%d %s" % [tick_n, str(obstacles.map(func(o): return "%s#%d(%.1f,%.1f) r=%.0f hp_milli=%d" % [o.kind, o.id, o.pos.x, o.pos.y, o.radius, o.hp_milli]))])

func _olog(l: String) -> void:
	obstacle_log.append(l)
	print(l)

func obstacle_will_sink(o: Obstacle) -> bool:
	return not o.sunk and arena.next_step_tick >= 0 and maxf(rules.final_radius, arena.radius - rules.step_wu) < o.pos.distance_to(rules.center)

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
	# 1 arena radius (+ obstacle telegraph / sinking on the same server step tick)
	arena.tick(tick_n, alive_count())
	for o in obstacles:
		if o.sunk: continue
		if tick_n == arena.telegraph_start_tick and obstacle_will_sink(o):
			_olog("[server] obstacle telegraph start %s#%d tick=%d step_tick=%d" % [o.kind, o.id, tick_n, arena.next_step_tick])
		if o.pos.distance_to(rules.center) > arena.radius:
			o.sunk = true
			o.sunk_tick = tick_n
			_olog("[server] obstacle removed (sunk) %s#%d tick=%d radius=%.1f" % [o.kind, o.id, tick_n, arena.radius])
	# 2 inputs
	for p in players:
		if p.alive and inputs.has(p.id):
			p.input_dir = inputs[p.id].get("move", Vector2.ZERO)
			if inputs[p.id].has("aim"):
				var a: Vector2 = inputs[p.id]["aim"]
				if a.length() > 0.0001: p.aim = a.normalized()
	# 3 move (same speed in and out of water) + knockback + obstacle block/slide/bounce/damage
	for p in players:
		if not p.alive: continue
		p.pos += rules.move_delta(p.input_dir) + p.kb
		_collide_obstacles(p)
		p.kb *= rules.kb_friction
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

func _collide_obstacles(p: PlayerState) -> void:
	for o in obstacles:
		if not o.collides(): continue
		var off := p.pos - o.pos
		var min_d := o.radius + rules.collision_radius
		var d := off.length()
		if d >= min_d: continue
		var n := off / d if d > 1e-6 else Vector2.RIGHT
		p.pos = o.pos + n * min_d                     # block; tangential part of the move is kept (slide)
		var vn := p.kb.dot(n)
		if vn < 0.0:                                   # knockback contact into the obstacle
			var speed := p.kb.length()
			var dmg := rules.collision_damage_hp(speed)
			p.kb = p.kb - (1.0 + rules.restitution) * vn * n   # normal reversed x0.5, tangential kept
			if dmg > 0.0:
				var m := GameRules.hp_to_milli(dmg)
				p.hp_milli -= m
				p.dp_milli += m
				var line := "[server] collision tick=%d monkey=%d %s#%d speed=%.4f dmg_milli=%d monkey_hp_milli=%d dp_milli=%d" % [tick_n, p.id, o.kind, o.id, speed, m, p.hp_milli, p.dp_milli]
				if o.kind == "tree":
					o.hp_milli -= m
					line += " tree_hp_milli=%d" % o.hp_milli
					if o.hp_milli <= 0 and o.broken_tick < 0:
						o.broken_tick = tick_n
						line += " -> STUMP"
				_olog(line)
