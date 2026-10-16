class_name LayoutGen
extends RefCounted
## AMEND-N G1-AC40/41 (M generator): one server-side layout per round from seed = match_seed + round_index.
## Gate 1 pool = types already built (rock, tree). All numbers from data/layout.json + data/obstacles.json.
## Result: {"objects": [{kind, pos (world), r}], "respins": k, "fallback": bool, "seed": s, "key": fallback key}

var rules: GameRules
var L: Dictionary
var fb: Dictionary

func _init(r: GameRules) -> void:
	rules = r
	L = DataLoader.load_json("res://data/layout.json")
	fb = DataLoader.load_json(String(L.fallbacks_file)).layouts

func counts_gate1(n: int) -> Dictionary:
	var c := {"rock": int(ceil(1.5 * n))}
	c["tree"] = int(L.counts_gate1.tree) if n <= int(L.counts_gate1.tree_players_max) else 0
	return c

## M/N footprint cap: solid area <= cap x pi R^2, dropping the smallest type first (never triggers in Gate 1).
func footprint(cnt: Dictionary) -> float:
	var a := 0.0
	for k in cnt: a += int(cnt[k]) * PI * pow(radius_of(k), 2.0)
	return a

func capped_counts(cnt: Dictionary, R: float) -> Dictionary:
	var c := cnt.duplicate()
	for k in L.footprint_drop_order:
		while c.has(k) and int(c[k]) > 0 and footprint(c) > float(L.footprint_cap_frac) * PI * R * R:
			c[k] = int(c[k]) - 1
	return c

func radius_of(kind: String) -> float:
	return float(L.solid_radius_wu[kind])

func fallback_key(R: float, n: int) -> String:
	return "gate1_%s_R%d_n%d" % [String(L.gate1_pool_stage), int(R), n]

## Every G1-AC40 check for one layout; returns "" when it passes, else the first failure.
func check(objs: Array, R: float, n: int, spawns: Array) -> String:
	var c := rules.center
	for i in objs.size():
		var o: Dictionary = objs[i]
		var band: Array = L.bands_R[o.kind]
		var d: float = (o.pos - c).length()
		if d < float(band[0]) * R - 1e-6 or d > float(band[1]) * R + 1e-6: return "%s#%d out of band d=%.3f" % [o.kind, i, d]
		if d - o.r < float(L.centre_clear_wu): return "%s#%d in centre clear" % [o.kind, i]
		for s in spawns:
			if (o.pos - s).length() - o.r < float(L.min_from_spawn_wu): return "%s#%d near spawn" % [o.kind, i]
		for j in i:
			var q: Dictionary = objs[j]
			if (o.pos - q.pos).length() - o.r - q.r < float(L.min_edge_gap_wu): return "%s#%d gap to #%d" % [o.kind, i, j]
	var cnt := {}
	for o in objs: cnt[o.kind] = int(cnt.get(o.kind, 0)) + 1
	var want := capped_counts(counts_gate1(n), R)
	for k in want:
		if int(cnt.get(k, 0)) != int(want[k]): return "count %s" % k
	return ""

func _draw_in_band(rng: RandomNumberGenerator, kind: String, R: float) -> Vector2:
	var b: Array = L.bands_R[kind]
	var a2 := pow(float(b[0]) * R, 2.0); var b2 := pow(float(b[1]) * R, 2.0)
	var rad := sqrt(rng.randf_range(a2, b2))
	return rules.center + Vector2.from_angle(rng.randf_range(0.0, TAU)) * rad

## force_cap = test hook (G1-AC41 forced cap): skip straight to the stored fallback.
func generate(R: float, n: int, spawns: Array, seed_value: int, force_cap := false) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var cnt := capped_counts(counts_gate1(n), R)
	var seq := []
	for k in L.order:
		if cnt.has(k):
			for i in int(cnt[k]): seq.append(k)
	var respins := 0
	while not force_cap and respins < int(L.max_respins):
		var objs := []
		var ok := true
		for kind in seq:
			var placed := false
			for t in int(L.draws_per_object):
				var o := {"kind": kind, "pos": _draw_in_band(rng, kind, R), "r": radius_of(kind)}
				if _ok_partial(objs, o, R, spawns):
					objs.append(o); placed = true; break
			if not placed: ok = false; break
		if ok: return {"objects": objs, "respins": respins, "fallback": false, "seed": seed_value, "key": ""}
		respins += 1
	var key := fallback_key(R, n)
	var objs2 := []
	for e in fb[key]:
		objs2.append({"kind": String(e.kind), "pos": rules.center + Vector2(float(e.x), float(e.y)), "r": radius_of(String(e.kind))})
	return {"objects": objs2, "respins": respins, "fallback": true, "seed": seed_value, "key": key}

func _ok_partial(objs: Array, o: Dictionary, R: float, spawns: Array) -> bool:
	var c := rules.center
	var d: float = (o.pos - c).length()
	if d - o.r < float(L.centre_clear_wu): return false
	for s in spawns:
		if (o.pos - s).length() - o.r < float(L.min_from_spawn_wu): return false
	for q in objs:
		if (o.pos - q.pos).length() - o.r - q.r < float(L.min_edge_gap_wu): return false
	return true
