extends Node2D
## Amendment K G1-AC30/31: character select load screen (640x360 logical). 4x2 cards from
## art/spec.json ui.cards (cols normal/highlight/locked/taken); all card text engine-rendered from
## GameRules.card_text (data/characters.json). LMB a card = highlight, LMB Lock = lock. Display only:
## the SelectServer decides every pick.

var rules: GameRules
var ss: SelectServer
var me := 1
var spec: Dictionary
var ui: Dictionary
var cards: Dictionary
var countdown_left := 0
var tx: Texture2D

func _ready() -> void:
	spec = DataLoader.load_json("res://art/spec.json")
	ui = DataLoader.load_json("res://data/ui_layout.json")
	cards = spec.ui.cards
	tx = load("res://art/" + String(cards.file))

func card_rect(i: int) -> Rect2:
	var s: Dictionary = ui.select
	var fw := float(cards.frame[0]); var fh := float(cards.frame[1])
	var c := i % int(s.grid_cols); var r := i / int(s.grid_cols)
	return Rect2(Vector2(s.grid_origin_px[0], s.grid_origin_px[1]) + Vector2(c * (fw + s.grid_gap_px[0]), r * (fh + s.grid_gap_px[1])), Vector2(fw, fh))

func lock_rect() -> Rect2:
	var b: Array = ui.select.lock_button_rect_px
	return Rect2(b[0], b[1], b[2], b[3])

## Returns ["card", char_id] / ["lock"] / [] for a logical-pixel click.
func hit(p: Vector2) -> Array:
	for i in rules.char_order.size():
		if card_rect(i).has_point(p): return ["card", rules.char_order[i]]
	if lock_rect().has_point(p): return ["lock"]
	return []

func _process(_d: float) -> void:
	queue_redraw()

func _draw() -> void:
	if ss == null: return
	var s: Dictionary = ui.select
	var font := ThemeDB.fallback_font
	var fs := int(s.font_size_px)
	var txt := Color(String(s.text_hex))
	draw_rect(Rect2(Vector2.ZERO, Vector2(rules.view_default)), Color(String(s.background_hex)))
	if not ss.done:
		draw_string(font, Vector2(s.title_pos_px[0], s.title_pos_px[1]), "CHOOSE YOUR MONKEY  (click a card, then LOCK)", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, txt)
		var left := int(ceil((int(rules.sel.timer_ticks) - ss.tick) / float(rules.hz)))
		draw_string(font, Vector2(s.timer_pos_px[0], s.timer_pos_px[1]), "TIME %d" % left, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, txt)
	var fw := int(cards.frame[0]); var fh := int(cards.frame[1])
	var mine: Dictionary = ss.slots[me - 1]
	for i in rules.char_order.size():
		var cid: String = rules.char_order[i]
		var state := "normal"
		if mine.locked == cid: state = "locked"
		elif ss.is_taken(cid): state = "taken"
		elif mine.highlight == cid: state = "highlight"
		var col: int = cards.cols.find(state)
		var row: int = cards.rows.find(cid)
		var r := card_rect(i)
		draw_texture_rect_region(tx, r, Rect2(col * fw, row * fh, fw, fh))
		var hb: Array = cards.header_text_box
		var hp := r.position + Vector2(hb[0] + 2, hb[1] + hb[3] - 2)
		var nm := String(rules.chars[cid].name).to_upper()
		draw_string_outline(font, hp, nm, HORIZONTAL_ALIGNMENT_LEFT, hb[2] - 4, int(s.header_font_size_px), int(s.header_outline_px), Color(String(s.outline_hex)))
		draw_string(font, hp, nm, HORIZONTAL_ALIGNMENT_LEFT, hb[2] - 4, int(s.header_font_size_px), txt)
		var tp: Array = cards.text_panel
		var cfs := int(s.card_text_font_size_px)
		draw_multiline_string(font, r.position + Vector2(tp[0] + 1, tp[1] + cfs), rules.card_text(cid), HORIZONTAL_ALIGNMENT_LEFT, tp[2] - 2, cfs, int(s.card_text_max_lines), txt)
	var lr := lock_rect()
	var can: bool = mine.locked == "" and mine.highlight != "" and not ss.done
	draw_rect(lr, Color(String(s.button_hex if can else s.button_disabled_hex)))
	draw_string(font, lr.position + Vector2(6, lr.size.y - 5), "LOCKED: " + String(rules.chars[mine.locked].name) if mine.locked != "" else "LOCK", HORIZONTAL_ALIGNMENT_LEFT, lr.size.x - 8, fs, txt)
