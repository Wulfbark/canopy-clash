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
var tick_n := 0                 # round tick; 0 = first tick after the countdown (K Q-K9)
var global_tick := 0            # ticks since match start (countdown included)
var countdown_left := 0         # K G1-AC33: frozen while > 0
var order_log: Array[String] = []
var round_index := 0
## AMEND-N G1-AC40: "random" = server layout per round from match_seed + round_index (live default in the client);
## "injected" = fixture-injected layout (the old D/C fixed positions; D/J2/K3 fixtures and unit tests).
var layout_mode := "injected"
var match_seed := 1
var layout_info: Dictionary = {}
var layout_log: Array[String] = []
var _gen: LayoutGen
var round_over := false
var round_end_tick := -1
var winner_id := -1
var trace := false
var trace_lines: Array[String] = []
var spells: SpellSystem
var mud_enabled := true    # g4-spells: mud placed only with the random (live) layout

func _init(r: GameRules = null) -> void:
	rules = r if r else GameRules.new()
	arena = ArenaState.new(rules, 2, 0)
	spells = SpellSystem.new(self)

## Amendment K: every monkey is one of the 8 roster characters (no default). Picks are unique (SelectServer).
func add_player(p: Vector2, char_id: String) -> PlayerState:
	var ps := PlayerState.new(players.size() + 1, p)
	ps.apply_character(rules, char_id)
	players.append(ps)
	return ps

## Call after adding players (or at any round start): full HP, arena from player count.
func start_round(spawns: Array = []) -> void:
	round_over = false
	round_end_tick = -1
	winner_id = -1
	for i in players.size():
		var p := players[i]
		p.hp = p.max_hp
		p.order_active = false
		p.path.clear()
		p.steer_locked = false
		p.fixture_walk_dir = Vector2.ZERO
		p.key_dir = Vector2.ZERO
		p.alive = true
		p.eliminated_tick = -1
		p.in_water = false
		p.water_entry_tick = -1
		p.water_ticks = 0
		p.kb = Vector2.ZERO
		p.dp = 0.0
		if i < spawns.size(): p.pos = spawns[i]
	arena.reset(players.size(), tick_n, players.size())
	_place_obstacles()
	spells.reset_round()
	if mud_enabled and layout_mode == "random": spells.place_mud(arena.radius, spawn_points(players.size()), match_seed + round_index)
	else: spells.mud.clear()
	round_index += 1

## K G1-AC33: 180-tick countdown on the arena before round tick 0; nothing moves, commands are ignored (L Q-L17).
func begin_countdown() -> void:
	countdown_left = rules.countdown_ticks

## L move order: destination clamped to map bounds (start radius + 24), water allowed; A* around obstacles.
func issue_order(p: PlayerState, dest: Vector2) -> void:
	var b := rules.map_bound(players.size())
	var off := dest - rules.center
	if off.length() > b: dest = rules.center + off.normalized() * b
	p.order_active = true
	p.order_dest = dest
	p.order_seq += 1
	p.path = Pathing.find(rules, p.pos, dest, obstacles, p.r, b)
	order_log.append("[order] tick=%d id=%d seq=%d dest=(%.4f,%.4f) waypoints=%d" % [tick_n, p.id, p.order_seq, dest.x, dest.y, p.path.size()])

func stop_order(p: PlayerState) -> void:
	p.order_active = false
	p.path.clear()
	order_log.append("[order] tick=%d id=%d stop" % [tick_n, p.id])

## Walk displacement for this tick toward the next waypoint at the monkey's walk speed, no overshoot.
func _walk_step(p: PlayerState) -> Vector2:
	if p.fixture_walk_dir != Vector2.ZERO: return p.fixture_walk_dir.normalized() * p.walk_speed
	if p.steer_locked: return Vector2.ZERO
	if p.key_dir != Vector2.ZERO: return p.key_dir.normalized() * p.walk_speed   # arrow walk, same speed as orders
	if not p.order_active: return Vector2.ZERO
	var budget := p.walk_speed
	var at := p.pos
	while not p.path.is_empty():
		var wp: Vector2 = p.path[0]
		var d := at.distance_to(wp)
		if d <= budget:
			budget -= d
			at = wp
			p.path.remove_at(0)
			if p.path.is_empty():
				p.order_active = false   # arrival: stops on the point
				order_log.append("[order] tick=%d id=%d arrived (%.4f,%.4f)" % [tick_n, p.id, wp.x, wp.y])
			else:
				if budget <= 1e-9: break
				continue
			break
		at += (wp - at) / d * budget
		budget = 0.0
		break
	return at - p.pos

## Gate 1 layout, positions scale with R (Amendment G; body sizes fixed):
## 2-3 players: Amendment D pair, rock at 0.8R spawn1+90deg (straight up), tree at 0.35R spawn1-90deg (straight down).
## 4-8 players (G1-AC23 fixture): Amendment C full layout at R, rocks on every halfway angle, trees too when n <= 4.
## Rebuilt at full state on every round start.
func _place_obstacles() -> void:
	var old := obstacles.duplicate()
	obstacles.clear()
	if not obstacles_enabled: return
	if layout_mode == "random":
		if _gen == null: _gen = LayoutGen.new(rules)
		var sp := spawn_points(players.size())
		layout_info = _gen.generate(arena.radius, players.size(), sp, match_seed + round_index)
		var k := 1
		for o in layout_info.objects:
			var hp0: float = float(rules.obs.gate1[o.kind].get("hp", 0.0))
			obstacles.append(Obstacle.new(k, o.kind, o.pos, o.r, hp0)); k += 1
		var line := "[server] layout round=%d seed=%d (match_seed %d + round %d) R=%.0f n=%d respins=%d fallback=%s %s" % [round_index, match_seed + round_index, match_seed, round_index, arena.radius, players.size(), layout_info.respins, str(layout_info.fallback), str(layout_info.objects.map(func(o): return "%s(%.2f,%.2f)" % [o.kind, o.pos.x - rules.center.x, o.pos.y - rules.center.y]))]
		layout_log.append(line); print(line)
		_olog("[server] obstacles reset tick=%d %s" % [tick_n, str(obstacles.map(func(o): return "%s#%d(%.1f,%.1f) r=%.0f hp=%.6f" % [o.kind, o.id, o.pos.x, o.pos.y, o.radius, o.hp]))])
		return
	var g: Dictionary = rules.obs.gate1
	var r0 := arena.radius
	var n := players.size()
	var a0 := PI  # spawn 1 angle (see spawn_points)
	var oid := 1
	if n < int(rules.radius_table.bracket_split_at_players):
		for kind in ["rock", "tree"]:
			var d: Dictionary = g[kind]
			for k in int(d["count"]):
				var p := rules.center + Vector2.from_angle(a0 + deg_to_rad(float(d["angle_offset_from_spawn1_deg"]))) * (float(d["r_frac_of_start_radius"]) * r0)
				obstacles.append(Obstacle.new(oid, kind, p, float(d["collision_radius_wu"]), float(d.get("hp", 0.0))))
				oid += 1
	else:
		var c: Dictionary = g.c_layout
		var kinds := ["rock"]
		if n <= int(c.trees_max_players): kinds.append("tree")
		for kind in kinds:
			for i in n:
				var a := a0 + TAU * (i + 0.5) / n
				var p := rules.center + Vector2.from_angle(a) * (float(c[kind + "_r_frac"]) * r0)
				obstacles.append(Obstacle.new(oid, kind, p, float(g[kind]["collision_radius_wu"]), float(g[kind].get("hp", 0.0))))
				oid += 1
	# same layout as last round: keep the objects, reset them to full state
	if old.size() == obstacles.size() and range(old.size()).all(func(i): return old[i].kind == obstacles[i].kind and old[i].pos.is_equal_approx(obstacles[i].pos)):
		obstacles.assign(old)
		for o in obstacles: o.reset()
	_olog("[server] obstacles reset tick=%d %s" % [tick_n, str(obstacles.map(func(o): return "%s#%d(%.1f,%.1f) r=%.0f hp=%.6f" % [o.kind, o.id, o.pos.x, o.pos.y, o.radius, o.hp]))])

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
	global_tick += 1
	if countdown_left > 0:     # frozen: no shrink, drain, movement; commands ignored, not queued
		countdown_left -= 1
		return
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
	# 2 commands (L): move order (RMB), stop (S); fixture-only direct walk
	for p in players:
		if not p.alive: continue
		# owner 2026-10-28 (amends G1-AC4): held arrow keys walk; a NEW key press cancels any move order
		var kw: Vector2 = inputs.get(p.id, {}).get("key_walk", Vector2.ZERO)
		kw = Vector2(signf(kw.x), signf(kw.y))
		var pressed := (kw.x != 0.0 and kw.x != p.key_dir.x) or (kw.y != 0.0 and kw.y != p.key_dir.y)
		if pressed and p.order_active: stop_order(p)
		p.key_dir = kw
	for p in players:
		if p.alive and inputs.has(p.id):
			var c: Dictionary = inputs[p.id]
			if c.get("stop", false): stop_order(p)
			if c.has("order"): issue_order(p, c["order"])
			if c.has("walk_dir"): p.fixture_walk_dir = c["walk_dir"]
			if c.has("cast"): spells.try_cast(p, c["cast"])
	spells.inputs_phase()
	# 3 move (same speed in and out of water) + knockback + obstacle block/slide/bounce/damage
	for p in players:
		if not p.alive: continue
		p.steer_locked = p.kb.length() >= p.walk_speed and p.kb.length() > 0.0   # L Q-L3
		p.walk = Vector2.ZERO if spells.walk_blocked(p) else _walk_step(p) * spells.mud_mult(p)
		if p.walk.length() > 1e-6: p.facing = p.walk.normalized()
		p.prev_pos = p.pos
		p.pos += p.walk + p.kb
		_collide_obstacles(p)
		p.kb *= rules.kb_friction
	# 3b Push (Amendment H): monkey-monkey walk push + overlap separation, then same-tick obstacle push-out
	_resolve_monkeys()
	# 3c g4-spells: Lightning ray after movement (Q-O8), then projectiles + hits, then Slam resolves
	spells.lightning_phase()
	spells.projectile_phase()
	spells.slam_phase()
	spells.prune_fx()
	# 4 water drain (entry tick included)
	for p in players:
		if not p.alive: continue
		var wet := rules.is_in_water(p.pos, arena.radius, p.r)
		if wet:
			if not p.in_water: p.water_entry_tick = tick_n
			p.water_ticks = p.water_ticks + 1 if p.in_water else 1
			p.hp -= rules.drain_hp
		else:
			p.water_ticks = 0
		p.in_water = wet
		if trace:
			trace_lines.append("tick=%d id=%d dist+r=%.4f radius=%.4f water=%s hp=%.6f" % [tick_n, p.id, p.pos.distance_to(rules.center) + p.r, arena.radius, wet, p.hp])
	# 5 eliminations (hp <= 0) and round end
	for p in players:
		if p.alive and p.hp <= 0.0:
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
		var min_d := o.radius + p.r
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
				var m := dmg
				p.hp -= m
				p.dp += m
				var line := "[server] collision tick=%d monkey=%d %s#%d speed=%.4f dmg=%.6f monkey_hp=%.6f dp=%.6f" % [tick_n, p.id, o.kind, o.id, speed, m, p.hp, p.dp]
				if o.kind == "tree":
					o.hp -= m
					line += " tree_hp=%.6f" % o.hp
					if o.hp <= 0.0 and o.broken_tick < 0:
						o.broken_tick = tick_n
						line += " -> STUMP"
				_olog(line)

## Amendment H, Gate 1 parts: solid r=7 bodies, equal-mass walk push / head-on stall, inverse-mass
## separation, same-tick obstacle push-out. Ascending player id, up to max_passes_per_tick passes.
## Knockback transfer is Gate 2 and not built.
func _resolve_monkeys() -> void:
	var tol := float(rules.mc.overlap_tolerance_wu)
	var f := float(rules.mc.walk_push_factor)
	var live: Array[PlayerState] = []
	for p in players:
		if p.alive: live.append(p)
	# walk push: once per contacting pair per tick, from this tick's walk vectors
	for i in live.size():
		for j in range(i + 1, live.size()):
			var a := live[i]; var b := live[j]
			var contact := a.r + b.r
			var off := b.pos - a.pos
			var d := off.length()
			if d >= contact - tol: continue
			var pre := b.prev_pos - a.prev_pos              # contact normal from start-of-tick positions
			var n := pre.normalized() if pre.length() > 1e-6 else (off / d if d > 1e-6 else Vector2.RIGHT)
			var wa := maxf(0.0, a.walk.dot(n))       # a walking into b
			var wb := maxf(0.0, -b.walk.dot(n))      # b walking into a
			if wa <= 0.0 and wb <= 0.0: continue
			var v: float
			if wa > 0.0 and wb > 0.0: v = (a.mass * wa - b.mass * wb) / (a.mass + b.mass)
			elif wa > 0.0: v = f * wa * minf(1.0, a.mass / b.mass)
			else: v = -f * wb * minf(1.0, b.mass / a.mass)
			a.pos -= wa * n          # remove the into-contact walk component (walker slides tangentially)
			b.pos += wb * n
			a.pos += v * n           # pair moves along the normal at the push / drift speed
			b.pos += v * n
	# overlap separation by inverse mass, then obstacle push-out, repeated
	for pass_i in int(rules.mc.max_passes_per_tick):
		var any := false
		for p in live:
			if _push_out_obstacles(p): any = true
		for i in live.size():
			for j in range(i + 1, live.size()):
				var a := live[i]; var b := live[j]
				var contact := a.r + b.r
				var off := b.pos - a.pos
				var d := off.length()
				if d >= contact: continue
				var n := off / d if d > 1e-6 else Vector2.RIGHT
				var delta := contact - d
				var ia := 1.0 / a.mass; var ib := 1.0 / b.mass
				a.pos -= n * delta * ia / (ia + ib)
				b.pos += n * delta * ib / (ia + ib)
				any = true
		if not any: break

## Positional obstacle push-out only (no bounce, no damage): used after monkey separation.
func _push_out_obstacles(p: PlayerState) -> bool:
	var moved := false
	for o in obstacles:
		if not o.collides(): continue
		var off := p.pos - o.pos
		var min_d := o.radius + p.r
		var d := off.length()
		if d >= min_d: continue
		p.pos = o.pos + (off / d if d > 1e-6 else Vector2.RIGHT) * min_d
		moved = true
	return moved

## Smallest (centre distance - (r1 + r2)) over live pairs; >= -0.001 means no overlap (H G1-AC24, K r1 + r2).
func min_pair_gap() -> float:
	var m := INF
	for i in players.size():
		for j in range(i + 1, players.size()):
			if players[i].alive and players[j].alive: m = minf(m, players[i].pos.distance_to(players[j].pos) - players[i].r - players[j].r)
	return m
