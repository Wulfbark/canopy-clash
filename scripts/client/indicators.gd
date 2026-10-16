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

## Opaque texel centres of the arrow sprite (row 0 fill + row 1 rim, dir_00 frame), relative to its pivot.
static func sprite_points(img: Image, fw: int, fh: int, pivot: Vector2) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for y in fh:
		for x in fw:
			if img.get_pixel(x, y).a > 0.5 or img.get_pixel(x, y + fh).a > 0.5: pts.append(Vector2(x + 0.5, y + 0.5) - pivot)
	return pts

## Length (px) of the sprite along a line when the sprite is drawn rotated by rel (radians) from that line.
static func extent_along(pts: PackedVector2Array, rel: float) -> float:
	var lo := 1e9; var hi := -1e9
	for p in pts:
		var q := p.rotated(rel).x
		lo = minf(lo, q - 0.5); hi = maxf(hi, q + 0.5)
	return hi - lo

static func circular_mean(angles: Array) -> float:
	var v := Vector2.ZERO
	for a in angles: v += Vector2.from_angle(float(a))
	return v.angle()

## AMEND-M addendum G1-AC35 + M-QC1 + M-QC2: every off-screen monkey's arrow + its player glyph (hud.markers col id-1).
## Arrows whose bearings are within group_deg (circularly, wraps across 0 deg) form a group sharing ONE line at the
## circular mean of their bearings. The nearest target's arrow sits where that line meets the inset edge; the others
## step inward by spacing = the arrow sprite's length along the line (from its opaque texels, at each arrow's own
## rotation) + gap_px, so no two overlap. Each arrow still points at its own monkey. Glyph glyph_gap px beside it.
## targets: [{id, pos}] -> [{id, pos, angle, line_angle, glyph_pos, glyph_col, stack}].
static func edge_arrows(view: Rect2, targets: Array, inset: float, glyph_gap: float, gap_px: float, group_deg: float, pts: PackedVector2Array) -> Array:
	var vc := view.get_center()
	var out := []
	for t in targets:
		var a = edge_arrow(view, t.pos, inset)
		if a == null: continue
		out.append({"id": int(t.id), "pos": Vector2(a.pos), "angle": float(a.angle), "dist": float(t.get("dist", (Vector2(t.pos) - vc).length()))})
	out.sort_custom(func(x, y): return x.angle < y.angle or (x.angle == y.angle and x.id < y.id))
	var groups := []
	for e in out:
		if groups.size() > 0 and absf(wrapf(e.angle - groups[-1][-1].angle, -PI, PI)) <= deg_to_rad(group_deg + 1e-4): groups[-1].append(e)
		else: groups.append([e])
	if groups.size() > 1 and absf(wrapf(groups[0][0].angle - groups[-1][-1].angle, -PI, PI)) <= deg_to_rad(group_deg + 1e-4):
		groups[0] = groups[-1] + groups[0]; groups.pop_back()   # wrap-around across +-180 deg (atan2 seam)
	for g in groups:
		var m := circular_mean(g.map(func(e): return e.angle))
		var dir := Vector2.from_angle(m)
		var edge_pos: Vector2 = edge_arrow(view, vc + dir * 1e5, inset).pos
		g.sort_custom(func(x, y): return x.dist < y.dist or (x.dist == y.dist and x.id < y.id))
		var along := (edge_pos - vc).length()
		for i in g.size():
			if i > 0:
				var l0 := extent_along(pts, float(g[i - 1].angle) - m)
				var l1 := extent_along(pts, float(g[i].angle) - m)
				along -= (l0 + l1) / 2.0 + gap_px
			g[i].pos = vc + dir * maxf(along, 0.0)
			g[i].line_angle = m
			g[i].stack = i
	for e in out:
		var d := Vector2.from_angle(float(e.angle))
		e.glyph_pos = e.pos + Vector2(-d.y, d.x) * glyph_gap
		e.glyph_col = e.id - 1
		e.erase("dist")
	return out
