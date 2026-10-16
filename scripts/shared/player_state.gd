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

func _init(pid: int, p: Vector2, max_milli := 100000) -> void:
	id = pid
	pos = p
	hp_milli = max_milli
