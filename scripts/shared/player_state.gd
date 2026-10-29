class_name PlayerState
extends RefCounted
## One monkey. Stats come from data/characters.json (Amendment K: per-character HP, walk, mass, r in Gate 1).

var id: int
var char_id := ""
var max_hp := 100.0
var walk_speed := 0.0     # WU/tick
var mass := 1.0
var r := 7.0              # body radius WU
var pos: Vector2          # float sim position, never rounded
var prev_pos := Vector2.ZERO
var facing := Vector2.RIGHT   # last move direction (display)
var alive := true
var eliminated_tick := -1
var hp: float   # AMEND-O Q-O9: float64 HP, no rounding
var in_water := false
var water_entry_tick := -1
var water_ticks := 0
var kb := Vector2.ZERO    # knockback velocity WU/tick (Gate 1: fixture-injected only)
var dp := 0.0
var walk := Vector2.ZERO  # this tick's walk displacement
# Amendment L move order
var order_active := false
var order_dest := Vector2.ZERO
var path: Array[Vector2] = []    # remaining waypoints, last = order_dest
var order_seq := 0
var steer_locked := false
var key_dir := Vector2.ZERO   # owner 2026-10-28: held arrow keys (-1/0/1 per axis), walk 8-dir normalized
var team := 0
# g4-spells
var d_pick := "lightning"
var cd_ready := {}       # ability -> first tick it can be cast again
var cast := {}           # pending missile cast {ability, target, end}
var crouch_end := -1     # Slam resolve tick while crouching
var last_hitter := -1
var last_hit_tick := -1                 # 0 = free-for-all (no allies)
var fixture_walk_dir := Vector2.ZERO   # test fixtures only (D AC18-20 "injected walk velocity"); never bound to input

func _init(pid: int, p: Vector2) -> void:
	id = pid
	pos = p

func apply_character(rules: GameRules, cid: String) -> void:
	var e: Dictionary = rules.chars[cid]
	char_id = cid
	max_hp = rules.char_max_hp(cid)
	walk_speed = float(e.walk_wu_per_tick)
	mass = float(e.mass)
	r = float(e.r)
	hp = max_hp
