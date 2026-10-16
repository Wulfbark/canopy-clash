class_name GameRules
extends RefCounted
## Pure rules. All numbers come from data/*.json.

var hz: int
var center: Vector2
var max_players: int
var build_gate: int
var radius_table: Dictionary
var view_default: Vector2i
var mc: Dictionary
var ring_width: float
var step_wu: float
var interval_base: float
var final_radius: float
var telegraph_ticks: int
var drain_milli: int
var bar_yellow_milli: int
var bar_red_milli: int
var chars: Dictionary        # data/characters.json (Amendment K: roster only, no default monkey)
var char_order: Array = []
var mass_min: float
var mass_max: float
var cam: Dictionary
var path_tile: float
var sel: Dictionary
var countdown_ticks: int
var _card_fmt: String
var dummy: Dictionary
var obs: Dictionary
var restitution: float
var kb_friction: float
var dmg_threshold: float
var dmg_coeff: float
var dmg_cap: float

func _init(rules_path := "res://data/game_rules.json", chars_path := "res://data/characters.json") -> void:
	var r := DataLoader.load_json(rules_path)
	var c := DataLoader.load_json(chars_path)
	hz = int(r.simulation_hz)
	center = Vector2(r.arena.center[0], r.arena.center[1])
	max_players = int(r.arena.max_players)
	build_gate = int(r.build_gate)
	radius_table = r.arena.start_radius
	cam = r.arena.camera
	view_default = Vector2i(int(cam.logical_view[0]), int(cam.logical_view[1]))
	path_tile = float(r.pathing.tile_wu)
	sel = r.selection
	countdown_ticks = int(sel.countdown_ticks)
	mc = r.monkey_collision
	ring_width = float(r.arena.ring_width_wu)
	step_wu = float(r.shrink.step_wu)
	interval_base = float(r.shrink.interval_base_ticks)
	final_radius = float(r.shrink.final_radius_wu)
	telegraph_ticks = int(r.shrink.telegraph_ticks)
	drain_milli = int(r.water.drain_milli_hp_per_tick)
	bar_yellow_milli = int(r.health.bar.yellow_at_or_below_milli_hp)
	bar_red_milli = int(r.health.bar.red_at_or_below_milli_hp)
	dummy = r.gate1_test_monkey
	obs = DataLoader.load_json("res://data/obstacles.json")
	restitution = float(obs.knockback_bounce.normal_restitution)
	kb_friction = float(obs.knockback_friction_per_tick)
	dmg_threshold = float(obs.collision_damage.threshold_wu_per_tick)
	dmg_coeff = float(obs.collision_damage.coeff)
	dmg_cap = float(obs.collision_damage.cap_hp)
	mass_min = float(c.mass_range.min)
	mass_max = float(c.mass_range.max)
	chars = {}
	for id in c.order:
		var e: Dictionary = c.characters[id]
		if not mass_ok(float(e.mass)): push_error("character %s mass %s outside range" % [id, e.mass]); continue
		chars[id] = e
		char_order.append(id)
	_card_fmt = String(c.card_format)

func start_radius(players: int) -> float:
	var n := clampi(players, 1, max_players)
	var b := "players_2_3" if n < int(radius_table.bracket_split_at_players) else "players_4_8"
	return float(radius_table[b]["gate%d" % build_gate])

## Amendment L: fixed 640x360 view (integer scale only); camera + move bounds = start radius + 24 WU.
func view_size(_players: int) -> Vector2i:
	return view_default

func map_bound(players: int) -> float:
	return start_radius(players) + float(cam.bounds_wu_beyond_start_radius)

func mass_ok(m: float) -> bool:
	return m >= mass_min and m <= mass_max

func card_text(id: String) -> String:
	var e: Dictionary = chars[id]
	return _card_fmt.format({"name": e.name, "role": e.role, "hp": int(e.hp), "trait": e.trait})

func char_max_milli(id: String) -> int:
	return int(round(float(chars[id].hp) * 1000.0))

func spawn_ring_radius(players: int) -> float:
	return start_radius(players) / 2.0

static func round_half_up(x: float) -> int:
	return int(floor(x + 0.5))

func step_interval_ticks(alive: int) -> int:
	return round_half_up(interval_base * sqrt(float(alive)))

func is_in_water(pos: Vector2, safe_radius: float, r: float) -> bool:
	return pos.distance_to(center) + r > safe_radius

## "green" > yellow threshold, "yellow" <= 60 HP and > 30 HP, "red" <= 30 HP
func bar_band(milli_hp: int) -> String:
	if milli_hp <= bar_red_milli: return "red"
	if milli_hp <= bar_yellow_milli: return "yellow"
	return "green"


## HUD HP readout: rounded up, so 0 is shown only once hp <= 0 (eliminated). PM-approved 2026-10-15.
static func display_hp(milli_hp: int) -> int:
	return int(ceil(maxi(milli_hp, 0) / 1000.0))

## Collision damage in HP (float): 0 at or below threshold, else min(cap, coeff*sqrt(speed-threshold)).
func collision_damage_hp(speed: float) -> float:
	if speed <= dmg_threshold: return 0.0
	return minf(dmg_cap, dmg_coeff * sqrt(speed - dmg_threshold))

static func hp_to_milli(hp: float) -> int:
	return int(round(hp * 1000.0))
