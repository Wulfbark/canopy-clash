class_name CameraRig
extends RefCounted
## Amendment L G1-AC14: client-only pan camera. Fixed 640x360 logical view, integer scale, no zoom/drag/snap.
## Arrow keys and edge-scroll pan at pan_speed WU/tick; centre clamped to start radius + 24 WU from the arena centre;
## edge-scroll off while the window is unfocused; starts each round centred on the own monkey. Never touches the sim.

var rules: GameRules
var centre := Vector2.ZERO
var bound := 0.0
var speed := 4.0
var margin := 8.0
var view := Vector2(640, 360)

func _init(r: GameRules, players: int) -> void:
	rules = r
	bound = r.map_bound(players)
	speed = float(r.cam.pan_speed_wu_per_tick)
	margin = float(r.cam.edge_scroll_margin_px)
	view = Vector2(r.view_default)

func start_on(p: Vector2) -> void:
	centre = _clamp(p)

func _clamp(c: Vector2) -> Vector2:
	var off := c - rules.center
	return rules.center + off.normalized() * bound if off.length() > bound else c

## arrows: Vector2 of -1/0/1 per axis; mouse: logical view px (or null); focused: window focus.
func step(arrows: Vector2, mouse = null, focused := true) -> void:
	var d := Vector2(signf(arrows.x), signf(arrows.y))
	if focused and mouse != null:
		var m: Vector2 = mouse
		if m.x <= margin: d.x = -1
		elif m.x >= view.x - 1 - margin: d.x = 1
		if m.y <= margin: d.y = -1
		elif m.y >= view.y - 1 - margin: d.y = 1
	# per-axis pan (diagonal = both axes at full speed, like WC3)
	centre = _clamp(centre + d * speed)

func view_rect() -> Rect2:
	var tl := (centre - view / 2.0).round()     # whole-WU top-left keeps logical pixels on the world grid
	return Rect2(tl, view)

func screen_to_world(mouse_logical: Vector2) -> Vector2:
	return view_rect().position + mouse_logical
