class_name Pathing
extends RefCounted
## Amendment L: grid A* on 12 WU tiles around collidable obstacles (rocks, standing trees); monkeys never block.
## Tiles are blocked when their centre is inside obstacle radius + monkey r. The tile path is then string-pulled
## with exact segment-vs-circle line-of-sight checks, so an unobstructed order is one straight segment to the point.

static func segment_clear(a: Vector2, b: Vector2, obstacles: Array, r: float) -> bool:
	for o in obstacles:
		if not o.collides(): continue
		var ab := b - a
		var t := 0.0
		if ab.length_squared() > 1e-9: t = clampf((o.pos - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		if (a + ab * t).distance_to(o.pos) < o.radius + r - 1e-4: return false
	return true

static func find(rules: GameRules, start: Vector2, dest: Vector2, obstacles: Array, r: float, bound: float) -> Array[Vector2]:
	var out: Array[Vector2] = []
	if segment_clear(start, dest, obstacles, r):
		out.append(dest); return out
	var T := rules.path_tile
	var c := rules.center
	var n := int(ceil(bound / T)) + 1
	var key := func(v: Vector2i) -> int: return (v.x + 1000) * 4096 + (v.y + 1000)
	var to_tile := func(p: Vector2) -> Vector2i: return Vector2i(int(floor((p.x - c.x) / T)), int(floor((p.y - c.y) / T)))
	var centre := func(t: Vector2i) -> Vector2: return c + (Vector2(t) + Vector2(0.5, 0.5)) * T
	var blocked := func(t: Vector2i) -> bool:
		if absi(t.x) > n or absi(t.y) > n: return true
		var q: Vector2 = centre.call(t)
		for o in obstacles:
			if o.collides() and q.distance_to(o.pos) < o.radius + r: return true
		return false
	var s0: Vector2i = to_tile.call(start)
	var g0: Vector2i = to_tile.call(dest)
	var open := [s0]
	var came := {}
	var gs := {key.call(s0): 0.0}
	var fs := {key.call(s0): Vector2(s0).distance_to(Vector2(g0))}
	var closed := {}
	var found := false
	var iters := 0
	while not open.is_empty() and iters < 20000:
		iters += 1
		var bi := 0
		for i in open.size():
			if fs[key.call(open[i])] < fs[key.call(open[bi])]: bi = i
		var cur: Vector2i = open[bi]
		open.remove_at(bi)
		if cur == g0: found = true; break
		closed[key.call(cur)] = true
		for dx in [-1, 0, 1]:
			for dy in [-1, 0, 1]:
				if dx == 0 and dy == 0: continue
				var nb := cur + Vector2i(dx, dy)
				var kn: int = key.call(nb)
				if closed.has(kn): continue
				if nb != g0 and blocked.call(nb): continue
				if dx != 0 and dy != 0 and (blocked.call(cur + Vector2i(dx, 0)) or blocked.call(cur + Vector2i(0, dy))): continue
				var g: float = gs[key.call(cur)] + (1.41421356 if dx != 0 and dy != 0 else 1.0)
				if not gs.has(kn) or g < gs[kn]:
					gs[kn] = g
					fs[kn] = g + Vector2(nb).distance_to(Vector2(g0))
					came[kn] = cur
					if not open.has(nb): open.append(nb)
	if not found:
		out.append(dest); return out
	var tiles: Array[Vector2] = []
	var t := g0
	while t != s0:
		tiles.push_front(centre.call(t))
		t = came[key.call(t)]
	tiles[-1] = dest if tiles.size() > 0 else dest
	if tiles.is_empty(): tiles.append(dest)
	# string pulling
	var a := start
	var i := 0
	while i < tiles.size():
		var j := tiles.size() - 1
		while j > i and not segment_clear(a, tiles[j], obstacles, r): j -= 1
		out.append(tiles[j])
		a = tiles[j]
		i = j + 1
	return out
