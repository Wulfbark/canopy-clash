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

## AMEND-M addendum G1-AC35 + M-QC1: every off-screen monkey's arrow + its player glyph (hud.markers column id-1).
## Arrows whose bearings are within group_deg form a group; the nearest target's arrow sits at the screen edge and
## farther ones step inward by spacing px, each on its own bearing line (0 px off before integer rounding).
## The glyph sits glyph_gap px beside the arrow, perpendicular to its bearing.
## targets: [{id, pos}] -> [{id, pos, angle, glyph_pos, glyph_col, stack}].
static func edge_arrows(view: Rect2, targets: Array, inset: float, glyph_gap: float, spacing: float, group_deg := 3.0) -> Array:
	var vc := view.get_center()
	var out := []
	for t in targets:
		var a = edge_arrow(view, t.pos, inset)
		if a == null: continue
		out.append({"id": int(t.id), "pos": Vector2(a.pos), "angle": float(a.angle), "dist": (Vector2(t.pos) - vc).length()})
	out.sort_custom(func(x, y): return x.angle < y.angle or (x.angle == y.angle and x.id < y.id))
	var groups := []
	for e in out:
		if groups.size() > 0 and absf(wrapf(e.angle - groups[-1][-1].angle, -PI, PI)) <= deg_to_rad(group_deg): groups[-1].append(e)
		else: groups.append([e])
	if groups.size() > 1 and absf(wrapf(groups[0][0].angle - groups[-1][-1].angle, -PI, PI)) <= deg_to_rad(group_deg):
		groups[0] = groups[-1] + groups[0]; groups.pop_back()   # wrap-around at +-180 deg
	for g in groups:
		g.sort_custom(func(x, y): return x.dist < y.dist or (x.dist == y.dist and x.id < y.id))
		var edge_len: float = (Vector2(g[0].pos) - vc).length()
		for i in g.size():
			var dir := Vector2.from_angle(float(g[i].angle))
			g[i].pos = vc + dir * maxf(edge_len - spacing * i, 0.0)
			g[i].stack = i
	for e in out:
		var dir := Vector2.from_angle(float(e.angle))
		e.glyph_pos = e.pos + Vector2(-dir.y, dir.x) * glyph_gap
		e.glyph_col = e.id - 1
		e.erase("dist")
	return out
