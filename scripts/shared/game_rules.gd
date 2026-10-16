class_name GameRules
extends RefCounted
## Pure rules. All numbers come from data/*.json.

var hz: int
var center: Vector2
var keyframes: Array
var final_start_tick: int
var final_steps: Array
var interval_base: float
var collision_radius: float
var move_speed: float

func _init(rules_path := "res://data/game_rules.json", player_path := "res://data/player_state.json") -> void:
	var r := DataLoader.load_json(rules_path)
	var p := DataLoader.load_json(player_path)
	hz = int(r.simulation_hz)
	center = Vector2(r.arena.center[0], r.arena.center[1])
	keyframes = r.arena.radius_keyframes_s
	var fs: Dictionary = r.arena.final_shrink
	final_start_tick = int(round(float(fs.starts_at_s) * hz))
	final_steps = fs.steps
	interval_base = float(fs.interval_base_ticks)
	collision_radius = float(p.defaults.collision_radius_wu)
	move_speed = float(p.defaults.move_speed_wu_s)

## Continuous (linear) part of the shrink, valid up to the final-shrink start.
func linear_radius_at_tick(tick: int) -> float:
	var t := float(tick) / hz
	if t <= float(keyframes[0][0]):
		return float(keyframes[0][1])
	for i in range(1, keyframes.size()):
		var a: Array = keyframes[i - 1]
		var b: Array = keyframes[i]
		if t <= float(b[0]):
			var k := (t - float(a[0])) / (float(b[0]) - float(a[0]))
			return lerpf(float(a[1]), float(b[1]), k)
	return float(keyframes[-1][1])

static func round_half_up(x: float) -> int:
	return int(floor(x + 0.5))

func step_interval_ticks(alive: int) -> int:
	return round_half_up(interval_base * sqrt(float(alive)))

func is_in_water(pos: Vector2, safe_radius: float) -> bool:
	return pos.distance_to(center) + collision_radius > safe_radius

## 8-direction move: digital input → normalized direction (no snapping of position).
func move_delta(input_dir: Vector2) -> Vector2:
	var d := Vector2(signf(input_dir.x), signf(input_dir.y))
	if d == Vector2.ZERO:
		return Vector2.ZERO
	return d.normalized() * move_speed / hz
