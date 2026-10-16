class_name Obstacle
extends RefCounted
## Rock or tree, owned by the shared rules sim (server stub). Render reads this, never decides it.

var id: int
var kind: String          # "rock" | "tree"
var pos: Vector2
var radius: float
var max_hp: float     # 0 = indestructible
var hp: float
var sunk := false
var sunk_tick := -1
var broken_tick := -1

func _init(oid: int, k: String, p: Vector2, r: float, hp0: float) -> void:
	id = oid; kind = k; pos = p; radius = r; max_hp = hp0
	reset()

func reset() -> void:
	hp = max_hp
	sunk = false
	sunk_tick = -1
	broken_tick = -1

func is_stump() -> bool:
	return kind == "tree" and hp <= 0.0

func collides() -> bool:
	return not sunk and not is_stump()
