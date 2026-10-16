class_name ArenaState
extends RefCounted
## Server-authoritative arena radius (Amendment A). Clients only display `radius`.
## Start radius from player count, 12 WU steps, interval round_half_up(240*sqrt(alive)) fixed at
## scheduling time, first step one interval after round start, telegraph 60 ticks before each step.

var rules: GameRules
var radius: float
var start_tick := 0
var next_step_tick := -1
var telegraph_start_tick := -1
var stopped := false
var stopped_tick := -1
var log_lines: Array[String] = []
var _telegraph_logged := false

func _init(r: GameRules, players := 2, t0 := 0, alive := -1) -> void:
	rules = r
	reset(players, t0, players if alive < 0 else alive, false)

func reset(players: int, t0: int, alive: int, log_it := true) -> void:
	radius = rules.start_radius(players)
	start_tick = t0
	stopped = false
	stopped_tick = -1
	_schedule(t0, alive)
	if log_it: _log("[server] round start tick=%d players=%d start_radius=%.1f first_step_tick=%d" % [t0, players, radius, next_step_tick])

func _schedule(t: int, alive: int) -> void:
	if radius <= rules.final_radius:
		next_step_tick = -1
		telegraph_start_tick = -1
		return
	var iv := rules.step_interval_ticks(alive)
	next_step_tick = t + iv
	telegraph_start_tick = next_step_tick - rules.telegraph_ticks
	_telegraph_logged = false

func telegraphing(t: int) -> bool:
	return not stopped and next_step_tick >= 0 and t >= telegraph_start_tick and t < next_step_tick

## Phase 1 of the tick. `alive` = alive count at this phase (before this tick's water phase).
func tick(t: int, alive: int) -> void:
	if stopped or next_step_tick < 0: return
	if t == telegraph_start_tick and not _telegraph_logged:
		_telegraph_logged = true
		_log("[server] telegraph start tick=%d ring=%.1f->%.1f step_tick=%d" % [t, radius, maxf(rules.final_radius, radius - rules.step_wu), next_step_tick])
	if t >= next_step_tick:
		radius = maxf(rules.final_radius, radius - rules.step_wu)
		_schedule(t, alive)
		_log("[server] step tick=%d t=%.3fs radius=%.1f alive=%d next_step_tick=%d" % [t, (t - start_tick) / float(rules.hz), radius, alive, next_step_tick])

func stop(t: int) -> void:
	if stopped: return
	stopped = true
	stopped_tick = t
	_log("[server] shrink stopped at round end tick=%d radius=%.3f" % [t, radius])

func _log(line: String) -> void:
	log_lines.append(line)
	print(line)
