class_name DummyDriver
extends RefCounted
## G1-AC13 deterministic moving test monkey (Amendment L): issues ordinary move orders through the player command
## path. Same seed -> same order sequence -> same path. It is not a bot (no casting); scripted bots are G2-AC1.

var rules: GameRules
var rng := RandomNumberGenerator.new()
var every: int
var home_frac: float
var dist: float

func _init(r: GameRules, seed_value: int) -> void:
	rules = r
	rng.seed = seed_value
	every = int(r.dummy.order_every_ticks)
	home_frac = float(r.dummy.home_when_dist_over_radius_frac)
	dist = float(r.dummy.order_distance_wu)

## Returns a command dict for this tick ({} = no new command).
func command_for(p: PlayerState, tick: int, radius: float) -> Dictionary:
	if tick % every != 0: return {}
	if p.pos.distance_to(rules.center) > radius * home_frac:
		return {"order": p.pos + (rules.center - p.pos).normalized() * dist}
	var a := rng.randf() * TAU
	return {"order": p.pos + Vector2.from_angle(a) * dist}
