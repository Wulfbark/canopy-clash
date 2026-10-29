class_name Controls
extends RefCounted
## Amendment L: Warlock 1.02 standard WC3 input. RMB = move order (handled as a mouse event), S = stop,
## G/D/E/R/F = ability hotkeys (abilities are Gate 2/3, so they do nothing in Gate 1), arrows = walk (owner 2026-10-28, amends G1-AC4).
## Keys listed as unbound in data (W, A, Q, Z, X, V, B, Space) and every other key get no action. No gamepad.

const KEYS := {"S": KEY_S, "G": KEY_G, "D": KEY_D, "E": KEY_E, "R": KEY_R, "F": KEY_F,
	"W": KEY_W, "A": KEY_A, "Q": KEY_Q, "Z": KEY_Z, "X": KEY_X, "V": KEY_V, "B": KEY_B, "Space": KEY_SPACE,
	"Escape": KEY_ESCAPE, "Left": KEY_LEFT, "Right": KEY_RIGHT, "Up": KEY_UP, "Down": KEY_DOWN}

static func bind(rules: GameRules) -> void:
	var c: Dictionary = DataLoader.load_json("res://data/game_rules.json").controls
	var acts := {"stop": [KEYS[c.stop]], }
	for d in ["left", "right", "up", "down"]: acts["move_" + d] = [KEYS[c.move_keys[d]]]
	for ab in c.hotkeys:
		if not String(ab).begins_with("_"): acts["hotkey_" + ab] = [KEYS[c.hotkeys[ab]]]
	for a in acts:
		if InputMap.has_action(a): InputMap.erase_action(a)
		InputMap.add_action(a)
		for k in acts[a]:
			var e := InputEventKey.new(); e.physical_keycode = k
			InputMap.action_add_event(a, e)

## Raw arrow-key walk vector (-1/0/1 per axis; the sim normalizes diagonals).
static func key_walk() -> Vector2:
	return Vector2(Input.get_axis("move_left", "move_right"), Input.get_axis("move_up", "move_down"))

## Every bound action for a physical key (empty = unbound).
static func actions_for_key(k: Key) -> Array:
	var out := []
	for a in InputMap.get_actions():
		if String(a).begins_with("ui_"): continue
		for e in InputMap.action_get_events(a):
			if e is InputEventKey and e.physical_keycode == k: out.append(a)
	return out
