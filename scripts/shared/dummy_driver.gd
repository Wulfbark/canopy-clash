class_name DummyDriver
extends RefCounted
## G1-AC13 deterministic moving test opponent. Same seed -> same input sequence -> same path.
## Uses ordinary 8-dir move input, so it obeys the same move/water/shrink rules as players.

var rules: GameRules
var rng := RandomNumberGenerator.new()
var dir := Vector2.ZERO
var every: int
var home_frac: float
const DIRS := [Vector2(1,0),Vector2(1,1),Vector2(0,1),Vector2(-1,1),Vector2(-1,0),Vector2(-1,-1),Vector2(0,-1),Vector2(1,-1)]

func _init(r: GameRules, seed_value: int) -> void:
	rules = r
	rng.seed = seed_value
	every = int(r.dummy.repick_every_ticks)
	home_frac = float(r.dummy.home_when_dist_over_radius_frac)

func input_for(p: PlayerState, tick: int, radius: float) -> Vector2:
	if tick % every == 0:
		if p.pos.distance_to(rules.center) > radius * home_frac:
			dir = (rules.center - p.pos)
		else:
			dir = DIRS[rng.randi_range(0, 7)]
	return dir
