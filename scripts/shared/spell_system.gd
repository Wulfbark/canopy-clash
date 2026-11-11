class_name SpellSystem
extends RefCounted
## g4-spells: Fireball (G), Canopy Slam (F), D pick Lightning/Bananarang, Fireball Bomb, mud, Teleport (R, Gate 3).
## Rules: AMEND-B/E/I/L/O as superseded by AMEND-S (Warlock Sage 2026-10-28). Every number is read from
## data/ability_data.json (and per-character perks from data/characters.json). Owned by Simulation; render reads it.
## Tick hooks (G2-AC9 / Q-O8): inputs(casts, teleport, missile spawns) -> movement -> lightning ray -> projectiles
## + hits -> slam resolve -> (push lands in kb, applied from the next move) -> water.

var _sim_w: WeakRef   # Simulation owns this SpellSystem; a strong back-reference is a refcount cycle that leaks both
var sim:
	get: return _sim_w.get_ref()
	set(v): _sim_w = weakref(v)
var A: Dictionary
var projectiles: Array = []    # {kind, owner, pos, prev, dir, speed, travelled, range, ...}
var lightning_queue: Array = []
var fx: Array = []             # {kind, tick, a, b, r} for the view
var mud: Array = []            # patches: Array of [Vector2 centre, float r]
var log_lines: Array[String] = []
var gate := 2
var _proj_seq := 0

func _init(s) -> void:
	sim = s
	A = DataLoader.load_json("res://data/ability_data.json")
	gate = int(A.spells_gate)

func _log(l: String) -> void:
	log_lines.append(l)

# ---------- kit / perks ----------
func owns(p: PlayerState, ab: String) -> bool:
	var kit: Array = A.kit["gate%d" % gate]
	if ab in ["lightning", "bananarang"]: return kit.has("d_pick") and p.d_pick == ab
	return kit.has(ab)

func perks(p: PlayerState) -> Dictionary:
	return sim.rules.chars[p.char_id].get("perks_gate2", {})

func cooldown(p: PlayerState, ab: String) -> int:
	var base := int(A[ab].cooldown_ticks)
	var m := float(perks(p).get("cooldown_mult", 1.0))
	return GameRules.round_half_up(base * m) if m != 1.0 else base

func range_mult(p: PlayerState) -> float: return float(perks(p).get("range_mult", 1.0))
func dmg_mult(p: PlayerState) -> float: return float(perks(p).get("damage_mult", 1.0))
func push_mult(p: PlayerState) -> float: return float(perks(p).get("push_mult", 1.0))

func ready(p: PlayerState, ab: String) -> bool:
	return sim.tick_n >= int(p.cd_ready.get(ab, -1))

func busy(p: PlayerState) -> bool:
	return not p.cast.is_empty() or p.crouch_end >= 0

func reset_round() -> void:
	projectiles.clear(); lightning_queue.clear(); fx.clear()
	for p in sim.players:
		p.cd_ready = {}; p.cast = {}; p.crouch_end = -1; p.dp = 0.0; p.last_hitter = -1; p.last_hit_tick = -1

# ---------- step 1: inputs ----------
## cmd = {"ability": String, "target": Vector2 (cursor ground point at keypress; unused for Slam)}
func try_cast(p: PlayerState, cmd: Dictionary) -> bool:
	var ab := String(cmd.get("ability", ""))
	if not owns(p, ab) or not A.has(ab):
		_log("[cast] tick=%d id=%d %s REJECTED not owned" % [sim.tick_n, p.id, ab]); return false
	if busy(p) or not ready(p, ab):
		_log("[cast] tick=%d id=%d %s REJECTED %s" % [sim.tick_n, p.id, ab, "busy" if busy(p) else "cooldown"]); return false
	var tgt: Vector2 = cmd.get("target", p.pos + p.facing)
	p.cd_ready[ab] = sim.tick_n + cooldown(p, ab)
	if bool(A.casting.cast_clears_move_order) and p.order_active: sim.stop_order(p)
	_log("[cast] tick=%d id=%d %s target=(%.3f,%.3f) cd_ready=%d" % [sim.tick_n, p.id, ab, tgt.x, tgt.y, p.cd_ready[ab]])
	match ab:
		"fireball", "bananarang":
			# owner 2026-10-28 quick-cast: direction locked at keypress
			var d0 := (tgt - p.pos).normalized() if tgt.distance_to(p.pos) > 1e-6 else p.facing
			p.cast = {"ability": ab, "target": tgt, "dir": d0, "end": sim.tick_n + int(A[ab].cast_time_ticks)}
			if int(A[ab].cast_time_ticks) == 0: _finish_missile_cast(p)
		"lightning":
			lightning_queue.append({"caster": p, "target": tgt})
		"canopy_slam":
			p.crouch_end = sim.tick_n + int(A.canopy_slam.cast_delay_ticks)
			fx.append({"kind": "crouch", "tick": sim.tick_n, "a": p.pos, "id": p.id})
		"teleport":
			_teleport(p, tgt)
	return true

func inputs_phase() -> void:
	for p in sim.players:
		if not p.alive:
			p.cast = {}; p.crouch_end = -1
			continue
		if not p.cast.is_empty() and sim.tick_n >= int(p.cast.end): _finish_missile_cast(p)

func _finish_missile_cast(p: PlayerState) -> void:
	var ab: String = p.cast.ability
	var tgt: Vector2 = p.cast.target
	var locked: Dictionary = p.cast
	p.cast = {}
	var dir: Vector2 = locked.get("dir", (tgt - p.pos).normalized() if tgt.distance_to(p.pos) > 1e-6 else p.facing)
	_proj_seq += 1
	if ab == "fireball":
		var c: Dictionary = A.fireball
		projectiles.append({"kind": "fireball", "id": _proj_seq, "owner": p, "pos": p.pos, "prev": p.pos, "dir": dir, "speed": float(c.speed_wu_per_tick), "travelled": 0.0, "range": float(c.range_wu) * range_mult(p)})
	else:
		var b: Dictionary = A.bananarang
		var cl: Array = perks(p).get("bananarang_turn_clamp", b.turn_clamp_wu)
		var D := float(cl[1]) if bool(A.casting.missiles_full_range) else clampf(tgt.distance_to(p.pos), float(cl[0]), float(cl[1]))
		var v0 := float(b.forward_wu_per_tick)
		projectiles.append({"kind": "bananarang", "id": _proj_seq, "owner": p, "pos": p.pos, "prev": p.pos, "dir": dir, "t": 0, "T": 2.0 * D / v0, "turn_wu": D, "leg": "out", "trail": [p.pos], "hit_ids": {}, "age": 0})
	_log("[cast] tick=%d id=%d %s spawned at (%.3f,%.3f) dir=(%.4f,%.4f)" % [sim.tick_n, p.id, ab, p.pos.x, p.pos.y, dir.x, dir.y])

func _teleport(p: PlayerState, tgt: Vector2) -> void:
	var t: Dictionary = A.teleport
	var mx := float(t.range_wu) * range_mult(p)
	var off := tgt - p.pos
	var dest := p.pos + (off.normalized() * mx if off.length() > mx else off)
	var back := float(t.invalid_step_back_wu)
	var udir := off.normalized() if off.length() > 1e-6 else Vector2.ZERO
	while dest.distance_to(p.pos) > 1e-6 and not _teleport_valid(p, dest):
		var dd := maxf(0.0, dest.distance_to(p.pos) - back)
		dest = p.pos + udir * dd
	fx.append({"kind": "teleport", "tick": sim.tick_n, "a": p.pos, "b": dest, "r": p.r, "id": p.id})
	p.pos = dest
	p.prev_pos = dest
	var k := p.kb.length()
	if k >= float(t.kb_keep_below): p.kb = p.kb.normalized() * maxf(float(t.kb_floor), float(t.kb_scale) * k)
	_log("[cast] tick=%d id=%d teleport -> (%.4f,%.4f) kb=%.4f" % [sim.tick_n, p.id, dest.x, dest.y, p.kb.length()])

func _teleport_valid(p: PlayerState, at: Vector2) -> bool:
	if sim.rules.is_in_water(at, sim.arena.radius, p.r): return false
	for o in sim.obstacles:
		if o.collides() and at.distance_to(o.pos) < o.radius + p.r: return false
	return true

## Walk is paused while a missile cast or the Slam crouch is running (held keys stay held).
func walk_blocked(p: PlayerState) -> bool:
	return busy(p)

func mud_mult(p: PlayerState) -> float:
	for patch in mud:
		for c in patch:
			if c[0].distance_to(sim.rules.center) > sim.arena.radius: continue   # sunk with its ring
			if p.pos.distance_to(c[0]) < float(c[1]): return float(A.mud.walk_mult)
	return 1.0

# ---------- hits ----------
func hit(target: PlayerState, src: PlayerState, dmg: float, base_kb: float, dir: Vector2, what: String) -> void:
	target.hp -= dmg
	target.dp += dmg
	var push := base_kb * (1.0 + target.dp / 100.0) / target.mass
	target.kb += dir * push
	target.last_hitter = src.id
	target.last_hit_tick = sim.tick_n
	_log("[hit] tick=%d %s src=%d target=%d dmg=%.6f push=%.6f dir=(%.4f,%.4f) hp=%.6f dp=%.6f" % [sim.tick_n, what, src.id, target.id, dmg, push, dir.x, dir.y, target.hp, target.dp])

func _tree_damage(o: Obstacle, dmg: float, what: String) -> void:
	if o.kind != "tree" or o.is_stump(): return
	o.hp -= dmg
	var line := "[server] %s tick=%d tree#%d dmg=%.6f tree_hp=%.6f" % [what, sim.tick_n, o.id, dmg, o.hp]
	if o.hp <= 0.0 and o.broken_tick < 0:
		o.broken_tick = sim.tick_n; line += " -> STUMP"
	sim._olog(line)

# ---------- step 2b: lightning ray (after movement) ----------
func lightning_phase() -> void:
	for q in lightning_queue: _lightning(q.caster, q.target)
	lightning_queue.clear()

func _lightning(p: PlayerState, tgt: Vector2) -> void:
	if not p.alive: return
	var L: Dictionary = A.lightning
	var dir := (tgt - p.pos).normalized() if tgt.distance_to(p.pos) > 1e-6 else p.facing
	var rng := float(L.range_wu) * range_mult(p)
	var best := rng; var kind := "none"; var obj = null
	for q in sim.players:
		if q == p or not q.alive: continue
		var along: float = (q.pos - p.pos).dot(dir)
		if along <= 0.0 or along > rng: continue
		var perp := absf((q.pos - p.pos).cross(dir))
		if perp <= q.r - float(L.strip_minus_r_wu) and along < best: best = along; kind = "monkey"; obj = q
	for o in sim.obstacles:
		if not o.collides(): continue
		var oc: Vector2 = o.pos - p.pos
		var tc := oc.dot(dir)
		var h2 := oc.length_squared() - tc * tc
		if h2 > o.radius * o.radius: continue
		var t0 := tc - sqrt(o.radius * o.radius - h2)
		if t0 < 0.0: t0 = 0.0
		if tc + sqrt(o.radius * o.radius - h2) < 0.0: continue
		if t0 <= rng and t0 < best: best = t0; kind = "obstacle"; obj = o
	for c in projectiles:
		if c.kind != "fireball" or c.owner != p: continue
		var along2: float = (c.pos - p.pos).dot(dir)
		if along2 < 0.0 or along2 > rng: continue
		if absf((c.pos - p.pos).cross(dir)) <= float(L.own_fireball_hit_wu) and along2 < best: best = along2; kind = "fireball"; obj = c
	var end := p.pos + dir * best
	fx.append({"kind": "lightning", "tick": sim.tick_n, "a": p.pos, "b": end, "hit": kind == "monkey" or kind == "obstacle"})
	_log("[lightning] tick=%d id=%d dir=(%.4f,%.4f) range=%.3f hit=%s at=%.4f" % [sim.tick_n, p.id, dir.x, dir.y, rng, kind, best])
	match kind:
		"monkey":
			var t: PlayerState = obj
			var va := (t.pos - t.prev_pos).dot(dir)
			var f := float(L.away_factor_num) / (float(L.away_factor_den) + float(L.away_factor_k) * va) if va > 0.0 else float(L.not_away_factor)
			hit(t, p, float(L.damage) * dmg_mult(p), float(L.base_knockback) * f * push_mult(p), dir, "lightning")
		"obstacle":
			_tree_damage(obj, float(L.damage) * dmg_mult(p), "lightning")
		"fireball":
			projectiles.erase(obj)
			bomb(p, obj.pos)

func bomb(p: PlayerState, at: Vector2) -> void:
	var B: Dictionary = A.fireball_bomb
	var R := float(B.radius_wu)
	var ef := float(B.edge_fraction)
	fx.append({"kind": "bomb", "tick": sim.tick_n, "a": at, "r": R})
	_log("[bomb] tick=%d caster=%d at=(%.4f,%.4f) radius=%.3f" % [sim.tick_n, p.id, at.x, at.y, R])
	for q in sim.players:
		if q == p or not q.alive: continue
		if p.team != 0 and q.team == p.team: continue
		var d := maxf(0.0, q.pos.distance_to(at) - q.r)
		if d > R: continue
		var f := ef + (1.0 - ef) * (1.0 - d / R)
		var dir: Vector2 = (q.pos - at).normalized() if q.pos.distance_to(at) > 1e-6 else Vector2.RIGHT
		hit(q, p, float(B.damage_centre) * f * dmg_mult(p), float(B.base_knockback_centre) * f * push_mult(p), dir, "bomb")
	for o in sim.obstacles:
		if o.kind != "tree" or not o.collides(): continue
		var d2 := maxf(0.0, o.pos.distance_to(at) - o.radius)
		if d2 <= R: _tree_damage(o, float(B.damage_centre) * (ef + (1.0 - ef) * (1.0 - d2 / R)) * dmg_mult(p), "bomb")

# ---------- step 3/4: projectiles + slam ----------
func projectile_phase() -> void:
	for c in projectiles.duplicate():
		if c.kind == "fireball": _fireball(c)
		else: _bananarang(c)

func _seg_dist(a: Vector2, b: Vector2, q: Vector2) -> Array:   # [distance, t]
	var ab := b - a
	var t := 0.0
	if ab.length_squared() > 1e-12: t = clampf((q - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
	return [(a + ab * t).distance_to(q), t]

func _first_contact(c: Dictionary, a: Vector2, b: Vector2, hr: float, skip: Array) -> Array:
	var best_t := 2.0; var what = null
	for q in sim.players:
		if not q.alive or skip.has(q): continue
		var r: Array = _seg_dist(a, b, q.pos)
		if r[0] <= hr + q.r and r[1] < best_t: best_t = r[1]; what = q
	for o in sim.obstacles:
		if not o.collides(): continue
		var r2: Array = _seg_dist(a, b, o.pos)
		if r2[0] <= hr + o.radius and r2[1] < best_t: best_t = r2[1]; what = o
	return [what, best_t]

func _fireball(c: Dictionary) -> void:
	var C: Dictionary = A.fireball
	var p: PlayerState = c.owner
	var step := minf(float(c.speed), float(c.range) - float(c.travelled))
	var a: Vector2 = c.pos
	var b: Vector2 = a + c.dir * step
	var fc: Array = _first_contact(c, a, b, float(C.hit_radius_wu), [p])
	c.prev = a
	if fc[0] != null:
		var at: Vector2 = a + (b - a) * float(fc[1])
		projectiles.erase(c)
		fx.append({"kind": "scorch", "tick": sim.tick_n, "a": at})
		if fc[0] is PlayerState:
			var t: PlayerState = fc[0]
			var dir: Vector2 = (t.pos - at).normalized() if t.pos.distance_to(at) > 1e-6 else c.dir
			hit(t, p, float(C.damage) * dmg_mult(p), float(C.base_knockback) * push_mult(p), dir, "fireball")
		else:
			_tree_damage(fc[0], float(C.damage) * dmg_mult(p), "fireball")
			_log("[fireball] tick=%d id=%d destroyed on %s#%d" % [sim.tick_n, p.id, fc[0].kind, fc[0].id])
		return
	c.pos = b
	c.travelled = float(c.travelled) + step
	if float(c.travelled) >= float(c.range) - 1e-9:
		projectiles.erase(c)
		fx.append({"kind": "fireball_end", "tick": sim.tick_n, "a": c.pos})
		_log("[fireball] tick=%d id=%d despawn at range %.4f" % [sim.tick_n, p.id, c.travelled])

func _bananarang(c: Dictionary) -> void:
	var Bd: Dictionary = A.bananarang
	var p: PlayerState = c.owner
	c.age = int(c.age) + 1
	if not p.alive or int(c.age) > int(Bd.max_life_ticks):
		projectiles.erase(c); return
	var a: Vector2 = c.pos
	var b: Vector2
	if c.leg == "out":
		var T: float = c.T
		var t := float(c.t)
		var k := maxf(0.0, 1.0 - (t + 0.5) / T)     # linear speed decay -> parabolic position
		var side := Vector2(-c.dir.y, c.dir.x)
		b = a + c.dir * float(Bd.forward_wu_per_tick) * k + side * float(Bd.sideways_wu_per_tick) * k
		c.t = t + 1.0
		c.trail.append(b)
		if c.t >= T: c.leg = "back"; c.hit_ids = {}
	elif c.leg == "back" and c.trail.size() > 1:
		c.trail.pop_back()
		b = c.trail[c.trail.size() - 1]
		if c.trail.size() <= 1: c.leg = "home"
	else:
		c.leg = "home"
		var to := p.pos - a
		b = a + to.normalized() * minf(float(Bd.home_wu_per_tick), to.length())
	c.prev = a
	var skip: Array = [p]
	for q in sim.players:
		if c.hit_ids.has(q.id): skip.append(q)
	var fc: Array = _first_contact(c, a, b, float(Bd.hit_radius_wu), skip)
	if fc[0] is PlayerState:
		var t2: PlayerState = fc[0]
		var travel: Vector2 = (b - a).normalized() if b.distance_to(a) > 1e-6 else c.dir
		hit(t2, p, float(Bd.damage) * dmg_mult(p), float(Bd.base_knockback) * push_mult(p), travel, "bananarang")
		c.hit_ids[t2.id] = true
		fx.append({"kind": "bananarang_hit", "tick": sim.tick_n, "a": b})
		c.leg = "home"
	elif fc[0] is Obstacle:
		_tree_damage(fc[0], float(Bd.damage) * dmg_mult(p), "bananarang")
		fx.append({"kind": "bananarang_bounce", "tick": sim.tick_n, "a": a})
		b = a
		c.leg = "home"
	c.pos = b
	if c.leg != "out" and b.distance_to(p.pos) <= float(Bd.catch_radius_wu):
		projectiles.erase(c)
		fx.append({"kind": "bananarang_catch", "tick": sim.tick_n, "a": p.pos, "r": float(Bd.catch_radius_wu)})
		_log("[bananarang] tick=%d id=%d caught" % [sim.tick_n, p.id])

func slam_phase() -> void:
	var S: Dictionary = A.canopy_slam
	for p in sim.players:
		if p.crouch_end < 0: continue
		if not p.alive: p.crouch_end = -1; continue
		if sim.tick_n < p.crouch_end: continue
		p.crouch_end = -1
		var pk: Dictionary = perks(p).get("slam", {})
		var dmg := float(pk.get("damage", float(S.damage) * dmg_mult(p)))
		var base := float(pk.get("base_knockback", float(S.base_knockback) * push_mult(p)))
		fx.append({"kind": "slam", "tick": sim.tick_n, "a": p.pos, "r": float(S.blast_radius_mult) * (2.0 * p.r + float(S.reach_plus_wu))})
		_log("[slam] tick=%d id=%d at=(%.4f,%.4f)" % [sim.tick_n, p.id, p.pos.x, p.pos.y])
		for q in sim.players:
			if q == p or not q.alive: continue
			var Rs: float = float(S.blast_radius_mult) * (p.r + q.r + float(S.reach_plus_wu))   # S6: blast + falloff x2
			var d: float = q.pos.distance_to(p.pos)
			if d > Rs: continue
			var dir: Vector2 = (q.pos - p.pos) / d if d > 1e-6 else (p.facing if p.facing != Vector2.ZERO else Vector2.RIGHT)
			hit(q, p, dmg, base * (1.0 - (d / Rs) * (d / Rs)), dir, "slam")
		for o in sim.obstacles:
			if o.kind == "tree" and o.collides() and o.pos.distance_to(p.pos) <= p.r + float(S.tree_reach_plus_wu): _tree_damage(o, dmg, "slam")
		p.hp -= float(S.self_damage)
		_log("[slam] tick=%d id=%d self_damage=%.3f hp=%.6f" % [sim.tick_n, p.id, float(S.self_damage), p.hp])

func prune_fx() -> void:
	fx = fx.filter(func(e): return sim.tick_n - int(e.tick) <= 60)   # display only; the 3D view keeps its own decals

# ---------- mud (AMEND-O Q-O11 / G2-AC57) ----------
static func mud_shape(M: Dictionary, rng: RandomNumberGenerator) -> Array:
	## Returns [[Vector2 local centre, r], ...] along +x (unrotated), or [] for a re-roll.
	var counts: Array = M.circle_counts
	var n := int(counts[rng.randi_range(0, counts.size() - 1)])
	var rs: Array[float] = [rng.randf_range(float(M.fat_r[0]), float(M.fat_r[1]))]
	for i in n - 1: rs.append(rs[i] * rng.randf_range(float(M.ratio[0]), float(M.ratio[1])))
	var offs: Array[float] = []; var jit: Array[float] = []
	for i in n - 1:
		offs.append((rs[i] + rs[i + 1]) * float(M.offset_k))
		jit.append(rng.randf_range(-float(M.jitter_k), float(M.jitter_k)) * rs[i])
	var length := func() -> float:
		var s := rs[0] + rs[n - 1]
		for o in offs: s += o
		return s
	var L: float = length.call()
	var lo := float(M.length_wu[0]); var hi := float(M.length_wu[1])
	if L < lo or L > hi:
		var bound := lo if L < lo else hi
		var sum := 0.0
		for o in offs: sum += o
		var sc := (bound - rs[0] - rs[n - 1]) / sum
		for i in offs.size(): offs[i] = minf(offs[i] * sc, float(M.offset_cap_k) * (rs[i] + rs[i + 1]))
	L = length.call()
	var out := []
	var x := 0.0
	var pts: Array[Vector2] = [Vector2.ZERO]
	for i in n - 1:
		x += offs[i]
		pts.append(Vector2(x, jit[i]))
	for i in n - 1:
		if pts[i].distance_to(pts[i + 1]) > rs[i] + rs[i + 1]: return []
	if L < lo - 1e-9 or L > hi + 1e-9: return []
	for i in n: out.append([pts[i], rs[i]])
	return out

func place_mud(R: float, spawns: Array, seed_value: int) -> void:
	mud.clear()
	if gate < 2: return
	var M: Dictionary = A.mud
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed_value, "mud"])
	var C: Vector2 = sim.rules.center
	for patch_i in int(M.patches_per_round):
		var placed := false
		for attempt in int(M.max_rerolls):
			var sh := mud_shape(M, rng)
			if sh.is_empty(): continue
			var rot := rng.randf_range(0.0, TAU)
			var anchor := C + Vector2.from_angle(rng.randf_range(0.0, TAU)) * rng.randf_range(float(M.centre_band_R[0]) * R, float(M.centre_band_R[1]) * R)
			var circles := []
			var ok := true
			for e in sh:
				var cc: Vector2 = anchor + (e[0] as Vector2).rotated(rot)
				var r: float = e[1]
				var dc := cc.distance_to(C)
				if dc < float(M.centre_band_R[0]) * R or dc > float(M.centre_band_R[1]) * R: ok = false; break
				for s in spawns:
					if cc.distance_to(s) - r < float(M.spawn_gap_wu): ok = false
				for o in sim.obstacles:
					if cc.distance_to(o.pos) < r + o.radius: ok = false
				for other in mud:
					for oc in other:
						if cc.distance_to(oc[0]) < r + float(oc[1]): ok = false
				if not ok: break
				circles.append([cc, r])
			if ok:
				mud.append(circles); placed = true
				var line := "[server] mud round=%d patch=%d rerolls=%d circles=%s" % [sim.round_index, patch_i, attempt, str(circles.map(func(c): return "(%.2f,%.2f r=%.2f)" % [c[0].x, c[0].y, c[1]]))]
				_log(line); print(line)
				break
		if not placed:
			var l2 := "[server] mud round=%d patch=%d FAILED after %d re-rolls (no stored mud fallback yet)" % [sim.round_index, patch_i, int(M.max_rerolls)]
			_log(l2); print(l2)
