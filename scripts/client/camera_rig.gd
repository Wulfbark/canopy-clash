class_name CameraRig
extends RefCounted
## Client-only follow camera. Owner change 2026-10-28 (approved by Warlock Sage), amends G1-AC14 (was arrow/edge pan).
## Fixed 640x360 logical view, integer scale, no zoom. Starts each round centred on the own monkey. Each tick it follows
## the followed monkey: inside the deadzone no move; outside, it moves ease x (distance - deadzone) toward it. The centre is
## clamped to the CURRENT arena radius + bounds WU (recomputed every tick as the arena shrinks). When the followed monkey
## dies the camera holds on the death spot for death_hold_ticks, then follows a living ally (same non-zero team), else
## eases to the arena centre. All numbers in data/game_rules.json arena.camera.follow. Never touches the sim.

var rules: GameRules
var centre := Vector2.ZERO
var bound := 0.0
var view := Vector2(640, 360)
var deadzone := 8.0
var ease := 0.15
var beyond := 20.0
var hold_ticks := 60
var follow_id := -1
var hold_left := -1          # -1 = not holding
var hold_pos := Vector2.ZERO
var target := Vector2.ZERO   # last follow target (for logs/tests)

func _init(r: GameRules, players: int) -> void:
	rules = r
	bound = r.map_bound(players)
	view = Vector2(r.view_default)
	var f: Dictionary = r.cam.follow
	deadzone = float(f.deadzone_wu)
	ease = float(f.ease_fraction_per_tick)
	beyond = float(f.bounds_wu_beyond_current_radius)
	hold_ticks = int(f.death_hold_ticks)

func start_on(p: Vector2) -> void:
	centre = _clamp(p)

func _clamp(c: Vector2, lim := -1.0) -> Vector2:
	var b := bound if lim < 0.0 else lim
	var off := c - rules.center
	return rules.center + off.normalized() * b if off.length() > b else c

func _player(players: Array, id: int) -> PlayerState:
	for p in players:
		if p.id == id: return p
	return null

## One client tick. players: Array[PlayerState]; arena_radius: current server radius.
func follow_tick(players: Array, arena_radius: float) -> void:
	var p := _player(players, follow_id)
	if p != null and p.alive:
		target = p.pos
		hold_left = -1
	else:
		if hold_left < 0 and p != null:
			hold_left = hold_ticks
			hold_pos = p.pos
		if hold_left > 0:
			hold_left -= 1
			target = hold_pos
		else:
			var ally: PlayerState = null
			if p != null and p.team != 0:
				for q in players:
					if q.alive and q.id != p.id and q.team == p.team: ally = q; break
			if ally != null:
				follow_id = ally.id
				hold_left = -1
				target = ally.pos
			else:
				target = rules.center
	var gap := target - centre
	var d := gap.length()
	if d > deadzone: centre += gap / d * (d - deadzone) * ease
	centre = _clamp(centre, arena_radius + beyond)

func view_rect() -> Rect2:
	var tl := (centre - view / 2.0).round()     # whole-WU top-left keeps logical pixels on the world grid
	return Rect2(tl, view)

func screen_to_world(mouse_logical: Vector2) -> Vector2:
	return view_rect().position + mouse_logical
