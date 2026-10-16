class_name GameRules
extends RefCounted
## Pure rules. All numbers come from data/*.json.

var hz: int
var center: Vector2
var max_players: int
var build_gate: int
var radius_table: Dictionary
var view_default: Vector2i
var view_large: Vector2i
var view_margin: float
var mc: Dictionary
var mass: float
var ring_width: float
var step_wu: float
var interval_base: float
var final_radius: float
var telegraph_ticks: int
var drain_milli: int
var max_milli_hp: int
var bar_yellow_milli: int
var bar_red_milli: int
var collision_radius: float
var move_speed: float
var dummy: Dictionary
var obs: Dictionary
var restitution: float
var kb_friction: float
var dmg_threshold: float
var dmg_coeff: float
var dmg_cap: float

func _init(rules_path := "res://data/game_rules.json", player_path := "res://data/player_state.json") -> void:
	var r := DataLoader.load_json(rules_path)
	var p := DataLoader.load_json(player_path)
	hz = int(r.simulation_hz)
	center = Vector2(r.arena.center[0], r.arena.center[1])
	max_players = int(r.arena.max_players)
	build_gate = int(r.build_gate)
	radius_table = r.arena.start_radius
	var cam: Dictionary = r.arena.camera
	view_default = Vector2i(int(cam.default_logical_view[0]), int(cam.default_logical_view[1]))
	view_large = Vector2i(int(cam.large_logical_view[0]), int(cam.large_logical_view[1]))
	view_margin = float(cam.margin_wu)
	mc = r.monkey_collision
	ring_width = float(r.arena.ring_width_wu)
	step_wu = float(r.shrink.step_wu)
	interval_base = float(r.shrink.interval_base_ticks)
	final_radius = float(r.shrink.final_radius_wu)
	telegraph_ticks = int(r.shrink.telegraph_ticks)
	drain_milli = int(r.water.drain_milli_hp_per_tick)
	max_milli_hp = int(r.health.max_milli_hp)
	bar_yellow_milli = int(r.health.bar.yellow_at_or_below_milli_hp)
	bar_red_milli = int(r.health.bar.red_at_or_below_milli_hp)
	dummy = r.gate1_test_opponent
	obs = DataLoader.load_json("res://data/obstacles.json")
	restitution = float(obs.knockback_bounce.normal_restitution)
	kb_friction = float(obs.knockback_friction_per_tick)
	dmg_threshold = float(obs.collision_damage.threshold_wu_per_tick)
	dmg_coeff = float(obs.collision_damage.coeff)
	dmg_cap = float(obs.collision_damage.cap_hp)
	collision_radius = float(p.defaults.collision_radius_wu)
	move_speed = float(p.defaults.move_speed_wu_s)
	mass = float(p.characters.placeholder_monkey.mass_factor)

func start_radius(players: int) -> float:
	var n := clampi(players, 1, max_players)
	var b := "players_2_3" if n < int(radius_table.bracket_split_at_players) else "players_4_8"
	return float(radius_table[b]["gate%d" % build_gate])

## Amendment G camera: default logical view unless 2R + 2*margin exceeds its height.
func view_size(players: int) -> Vector2i:
	return view_large if 2.0 * start_radius(players) + 2.0 * view_margin > view_default.y else view_default

func spawn_ring_radius(players: int) -> float:
	return start_radius(players) / 2.0

static func round_half_up(x: float) -> int:
	return int(floor(x + 0.5))

func step_interval_ticks(alive: int) -> int:
	return round_half_up(interval_base * sqrt(float(alive)))

func is_in_water(pos: Vector2, safe_radius: float) -> bool:
	return pos.distance_to(center) + collision_radius > safe_radius

## "green" > yellow threshold, "yellow" <= 60 HP and > 30 HP, "red" <= 30 HP
func bar_band(milli_hp: int) -> String:
	if milli_hp <= bar_red_milli: return "red"
	if milli_hp <= bar_yellow_milli: return "yellow"
	return "green"

## 8-direction move: digital input -> normalized direction (no snapping of position).
func move_delta(input_dir: Vector2) -> Vector2:
	var d := Vector2(signf(input_dir.x), signf(input_dir.y))
	if d == Vector2.ZERO:
		return Vector2.ZERO
	return d.normalized() * move_speed / hz

## HUD HP readout: rounded up, so 0 is shown only once hp <= 0 (eliminated). PM-approved 2026-10-15.
static func display_hp(milli_hp: int) -> int:
	return int(ceil(maxi(milli_hp, 0) / 1000.0))

## Collision damage in HP (float): 0 at or below threshold, else min(cap, coeff*sqrt(speed-threshold)).
func collision_damage_hp(speed: float) -> float:
	if speed <= dmg_threshold: return 0.0
	return minf(dmg_cap, dmg_coeff * sqrt(speed - dmg_threshold))

static func hp_to_milli(hp: float) -> int:
	return int(round(hp * 1000.0))
