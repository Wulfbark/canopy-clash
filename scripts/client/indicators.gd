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
