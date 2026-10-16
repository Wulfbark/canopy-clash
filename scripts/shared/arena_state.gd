class_name ArenaState
extends RefCounted
## Server-authoritative arena radius. Clients only display `radius`.

var rules: GameRules
var radius: float
var step_index := 0          # index into final_steps of current radius (0 = 14)
var next_step_tick := -1
var log_lines: Array[String] = []
var stopped := false
var stopped_tick := -1

func stop(t: int) -> void:
	if stopped: return
	stopped = true
	stopped_tick = t
	var line := "[server] shrink stopped at round end tick=%d radius=%.3f" % [t, radius]
	log_lines.append(line)
	print(line)

func _init(r: GameRules) -> void:
	rules = r
	radius = r.linear_radius_at_tick(0)

func tick(t: int, alive: int) -> void:
	if stopped: return
	if t < rules.final_start_tick:
		radius = rules.linear_radius_at_tick(t)
		return
	if next_step_tick < 0:
		radius = float(rules.final_steps[0])
		step_index = 0
		var iv := rules.step_interval_ticks(alive)
		next_step_tick = t + iv
		_log(t, alive, iv)
		return
	if step_index < rules.final_steps.size() - 1 and t >= next_step_tick:
		step_index += 1
		radius = float(rules.final_steps[step_index])
		if step_index < rules.final_steps.size() - 1:
			var iv := rules.step_interval_ticks(alive)
			next_step_tick = t + iv
			_log(t, alive, iv)
		else:
			_log(t, alive, 0)

func _log(t: int, alive: int, iv: int) -> void:
	var line := "[server] step tick=%d t=%.3fs radius=%.1f alive=%d next_interval_ticks=%d" % [t, t / float(rules.hz), radius, alive, iv]
	log_lines.append(line)
	print(line)
