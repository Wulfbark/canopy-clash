class_name PlayerState
extends RefCounted

var id: int
var pos: Vector2          # float sim position, never rounded
var aim := Vector2.RIGHT  # continuous unit vector
var input_dir := Vector2.ZERO
var alive := true
var eliminated_tick := -1
var hp_milli: int         # integer thousandths of HP
var in_water := false
var water_entry_tick := -1
var water_ticks := 0      # consecutive ticks in water
var kb := Vector2.ZERO    # knockback velocity, WU/tick (Gate 1: fixture-injected only)
var walk := Vector2.ZERO  # this tick's walk displacement (for Amendment H walk push)
var mass := 1.0
var prev_pos := Vector2.ZERO
var dp_milli := 0         # damage points, stored from Gate 1 (HUD from Gate 2)

func _init(pid: int, p: Vector2, max_milli := 100000) -> void:
	id = pid
	pos = p
	hp_milli = max_milli
