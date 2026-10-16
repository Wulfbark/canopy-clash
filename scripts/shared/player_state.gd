class_name PlayerState
extends RefCounted

var id: int
var pos: Vector2          # float sim position, never rounded
var aim := Vector2.RIGHT  # continuous unit vector
var input_dir := Vector2.ZERO
var alive := true
var eliminated_tick := -1

func _init(pid: int, p: Vector2) -> void:
	id = pid
	pos = p
