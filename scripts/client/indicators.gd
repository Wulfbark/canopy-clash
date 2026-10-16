class_name Indicators
extends RefCounted
## Amendment L G1-AC35 / G1-AC37: client-only edge arrows.

## Edge point (inset) where the line from the view centre to `target` leaves the view. Null if target on screen.
static func edge_arrow(view: Rect2, target: Vector2, inset: float):
	if view.has_point(target): return null
	var c := view.get_center()
	var d := target - c
	var hw := view.size.x / 2.0 - inset
	var hh := view.size.y / 2.0 - inset
	var s := minf(hw / maxf(absf(d.x), 1e-9), hh / maxf(absf(d.y), 1e-9))
	return {"pos": c + d * s, "angle": d.angle()}

## Telegraph arrow: shown while telegraphing if no part of the doomed ring (r-ring_w .. r) is on screen.
## Points from the view centre to the nearest point of that ring.
static func ring_on_screen(view: Rect2, centre: Vector2, r_out: float, r_in: float) -> bool:
	# nearest and farthest distance from the arena centre over the view rect
	var nx := clampf(centre.x, view.position.x, view.end.x)
	var ny := clampf(centre.y, view.position.y, view.end.y)
	var near := Vector2(nx, ny).distance_to(centre)
	var far := 0.0
	for p in [view.position, Vector2(view.end.x, view.position.y), view.end, Vector2(view.position.x, view.end.y)]:
		far = maxf(far, p.distance_to(centre))
	return near <= r_out and far >= r_in

static func nearest_ring_point(from: Vector2, centre: Vector2, r_out: float, r_in: float) -> Vector2:
	var off := from - centre
	var d := off.length()
	var dir := off / d if d > 1e-9 else Vector2.RIGHT
	return centre + dir * clampf(d, r_in, r_out)

static func telegraph_arrow(view: Rect2, centre: Vector2, r_out: float, r_in: float, inset: float):
	if ring_on_screen(view, centre, r_out, r_in): return null
	var t := nearest_ring_point(view.get_center(), centre, r_out, r_in)
	var a = edge_arrow(view, t, inset)
	return a

## AMEND-M addendum G1-AC35: every off-screen monkey's arrow + its player glyph (hud.markers column p<id>-1).
## The glyph sits glyph_gap px inward from the arrow along the view-centre line. Arrows whose edge points are
## closer than spacing px (e.g. same bearing at 8p) are spread along the screen edge, spacing px apart, centred on
## their shared point; their angle still points exactly at their monkey. targets: [{id, pos}] -> [{id, pos, angle, glyph_pos, glyph_col}].
static func edge_arrows(view: Rect2, targets: Array, inset: float, glyph_gap: float, spacing: float) -> Array:
	var out := []
	for t in targets:
		var a = edge_arrow(view, t.pos, inset)
		if a == null: continue
		out.append({"id": int(t.id), "pos": Vector2(a.pos), "angle": float(a.angle), "base": Vector2(a.pos)})
	out.sort_custom(func(x, y): return x.angle < y.angle or (x.angle == y.angle and x.id < y.id))
	var groups := []
	for e in out:
		if groups.size() > 0 and (groups[-1][-1].base as Vector2).distance_to(e.base) < spacing: groups[-1].append(e)
		else: groups.append([e])
	var inner := view.grow(-inset)
	for g in groups:
		if g.size() < 2: continue
		var p0: Vector2 = g[0].base
		var on_side := absf(p0.x - inner.position.x) < 0.5 or absf(p0.x - inner.end.x) < 0.5
		var tan := Vector2(0, 1) if on_side else Vector2(1, 0)
		var c := Vector2.ZERO
		for e in g: c += e.base
		c /= g.size()
		for i in g.size():
			var p: Vector2 = c + tan * spacing * (i - (g.size() - 1) / 2.0)
			g[i].pos = Vector2(clampf(p.x, inner.position.x, inner.end.x), clampf(p.y, inner.position.y, inner.end.y))
	var vc := view.get_center()
	for e in out:
		e.glyph_pos = e.pos + (vc - e.pos).normalized() * glyph_gap
		e.glyph_col = e.id - 1
		e.erase("base")
	return out
