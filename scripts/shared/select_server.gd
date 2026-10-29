class_name SelectServer
extends RefCounted
## Amendment K G1-AC30/32: server-authoritative unique character select (Gate 1: local; sync in Gate 3).
## Two-step: highlight (no grey-out) then lock (greys out for everyone). Timer 1200 ticks, ends early when every
## player (humans AND test monkeys) has locked (QA fdbe653 AC30). Timeout: an untaken highlight is kept, else a
## random untaken monkey. Gate 1 test monkeys take a random untaken pick on the select tick AFTER the (first) human
## lock; select closes on the following tick, so their greyed cards are drawn for at least one frame. No default monkey, no skip.

signal started(tick: int)

var rules: GameRules
var rng := RandomNumberGenerator.new()
var slots: Array[Dictionary] = []      # {id, human, highlight, locked}
var tick := 0
var done := false
var start_tick := -1
var log_lines: Array[String] = []
var bots_pending := false

func _init(r: GameRules, humans: int, test_monkeys: int, seed_value := -1) -> void:
	rules = r
	rng.seed = int(r.sel.seed_default) if seed_value < 0 else seed_value
	for i in humans + test_monkeys:
		slots.append({"id": i + 1, "human": i < humans, "highlight": "", "locked": "", "d_pick": String(DataLoader.load_json("res://data/ability_data.json").kit.d_pick_default)})

func _log(l: String) -> void:
	log_lines.append(l)
	print(l)

func taken() -> Array:
	return slots.filter(func(s): return s.locked != "").map(func(s): return s.locked)

func untaken() -> Array:
	var t := taken()
	return rules.char_order.filter(func(c): return not t.has(c))

func is_taken(cid: String) -> bool:
	return taken().has(cid)

func highlight(pid: int, cid: String) -> bool:
	var s := slots[pid - 1]
	if done or s.locked != "" or not rules.chars.has(cid) or is_taken(cid):
		_log("[select] tick=%d id=%d highlight %s REJECTED" % [tick, pid, cid]); return false
	s.highlight = cid
	_log("[select] tick=%d id=%d highlight %s" % [tick, pid, cid])
	return true

func lock(pid: int) -> bool:
	var s := slots[pid - 1]
	var cid: String = s.highlight
	if done or s.locked != "" or cid == "" or is_taken(cid):
		_log("[select] tick=%d id=%d lock %s REJECTED (taken or nothing highlighted)" % [tick, pid, cid]); return false
	s.locked = cid
	_log("[select] tick=%d id=%d LOCK %s" % [tick, pid, cid])
	if s.human and slots.any(func(t): return not t.human and t.locked == ""): bots_pending = true
	_check_start()
	return true

## AMEND-O G2-AC61: Lightning / Bananarang toggle, default Lightning, locks with the monkey.
func toggle_d_pick(pid: int) -> bool:
	var s := slots[pid - 1]
	if done or s.locked != "":
		_log("[select] tick=%d id=%d d_pick toggle REJECTED (locked)" % [tick, pid]); return false
	var opts: Array = DataLoader.load_json("res://data/ability_data.json").kit.d_pick_options
	s.d_pick = opts[(opts.find(s.d_pick) + 1) % opts.size()]
	_log("[select] tick=%d id=%d d_pick %s" % [tick, pid, s.d_pick])
	return true

func d_picks() -> Array:
	return slots.map(func(s): return s.d_pick)

func _assign_random(s: Dictionary, why: String) -> void:
	var u := untaken()
	s.locked = u[rng.randi_range(0, u.size() - 1)]
	_log("[select] tick=%d id=%d assigned %s (%s)" % [tick, s.id, s.locked, why])

func _check_start() -> void:
	if done: return
	if slots.all(func(s): return s.locked != ""): _finish()

## One select tick. Ticks 0..1199 accept picks; at tick 1200 the timer has ended.
func step() -> void:
	if done: return
	tick += 1
	if tick >= int(rules.sel.timer_ticks):
		for s in slots:
			if s.locked != "": continue
			if s.highlight != "" and not is_taken(s.highlight):
				s.locked = s.highlight
				_log("[select] tick=%d id=%d timeout keeps highlight %s" % [tick, s.id, s.locked])
			else:
				_assign_random(s, "timeout")
		_finish(); return
	_check_start()
	if bots_pending and not done:
		bots_pending = false
		for t in slots:
			if not t.human and t.locked == "": _assign_random(t, "test monkey, tick after human lock")

func _finish() -> void:
	done = true
	start_tick = tick
	_log("[select] start tick=%d picks=%s" % [tick, str(picks())])
	started.emit(tick)

func picks() -> Array:
	return slots.map(func(s): return s.locked)
