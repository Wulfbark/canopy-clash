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
var pf: PixFont
var portraits3d := {}   # AMEND-Q G1-AC30/31: baked 3D idle_0 portraits (tools/bake_portraits.gd), 84x45
var sheet_img: Image

func _ready() -> void:
	spec = DataLoader.load_json("res://art/spec.json")
	ui = DataLoader.load_json("res://data/ui_layout.json")
	cards = spec.ui.cards
	tx = load("res://art/" + String(cards.file))
	pf = PixFont.new(spec, true)
	sheet_img = tx.get_image()
	for cid in cards.rows:
		var pp := "res://art/sprites/ui/portraits3d/%s.png" % cid
		if ResourceLoader.exists(pp): portraits3d[cid] = load(pp)

func card_rect(i: int) -> Rect2:
	var s: Dictionary = ui.select
	var fw := float(cards.frame[0]); var fh := float(cards.frame[1])
	var c := i % int(s.grid_cols); var r := i / int(s.grid_cols)
	return Rect2(Vector2(s.grid_origin_px[0], s.grid_origin_px[1]) + Vector2(c * (fw + s.grid_gap_px[0]), r * (fh + s.grid_gap_px[1])), Vector2(fw, fh))

func lock_rect() -> Rect2:
	var b: Array = ui.select.lock_button_rect_px
	return Rect2(b[0], b[1], b[2], b[3])

func d_rect() -> Rect2:
	var b: Array = ui.select.d_pick_button_rect_px
	return Rect2(b[0], b[1], b[2], b[3])

## Returns ["card", char_id] / ["lock"] / [] for a logical-pixel click.
func hit(p: Vector2) -> Array:
	for i in rules.char_order.size():
		if card_rect(i).has_point(p): return ["card", rules.char_order[i]]
	if lock_rect().has_point(p): return ["lock"]
	if d_rect().has_point(p): return ["d_pick"]
	return []

func _process(_d: float) -> void:
	queue_redraw()

func _draw() -> void:
	if ss == null: return
	var s: Dictionary = ui.select
	var asc := Vector2(0, int(spec.ui.font_5x7.ascent))
	var txt := Color(String(s.text_hex))
	draw_rect(Rect2(Vector2.ZERO, Vector2(rules.view_default)), Color(String(s.background_hex)))
	if not ss.done:
		pf.draw(self, Vector2(s.title_pos_px[0], s.title_pos_px[1]) - asc, "CHOOSE YOUR MONKEY  (click a card, then LOCK)", txt)
		var left := int(ceil((int(rules.sel.timer_ticks) - ss.tick) / float(rules.hz)))
		pf.draw(self, Vector2(s.timer_pos_px[0], s.timer_pos_px[1]) - asc, "TIME %d" % left, txt)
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
		if portraits3d.has(cid): draw_portrait3d(r.position, cid, col * fw, row * fh, state)
		draw_card_text(r.position, cid)
	var lr := lock_rect()
	var can: bool = mine.locked == "" and mine.highlight != "" and not ss.done
	draw_rect(lr, Color(String(s.button_hex if can else s.button_disabled_hex)))
	var dr := d_rect()
	draw_rect(dr, Color(String(s.button_hex if mine.locked == "" and not ss.done else s.button_disabled_hex)))
	pf.draw(self, dr.position + Vector2(6, int(dr.size.y - 9) / 2), "D: " + String(mine.d_pick).to_upper(), txt)
	pf.draw(self, lr.position + Vector2(6, int(lr.size.y - 9) / 2), ("LOCKED: " + String(rules.chars[mine.locked].name)) if mine.locked != "" else "LOCK", txt)

## AMEND-Q: the 2D portrait in the card's portrait box is replaced by the baked 3D idle_0 portrait. The box is
## first cleared to the card's own box background (sheet pixel at the box corner, per state), so the card frame,
## text and the AC30 lock/grey states are unchanged; a taken card greys its portrait like the 2D taken column.
func draw_portrait3d(o: Vector2, cid: String, sx: int, sy: int, state: String) -> void:
	var b: Array = cards.layout.portrait_box
	var box := Rect2(o + Vector2(b[0], b[1]), Vector2(b[2], b[3]))
	draw_rect(box, sheet_img.get_pixel(sx + int(b[0]), sy + int(b[1])))
	var tint := Color(0.5, 0.5, 0.5) if state == "taken" else Color.WHITE
	draw_texture(portraits3d[cid], box.position, tint)

## Fix C: name + K card text in the 5x7 bitmap font, all positions from art/spec.json ui.cards.layout.
func draw_card_text(o: Vector2, cid: String) -> void:
	var L: Dictionary = cards.layout
	var col := Color(String(ui.select.card_text_hex))
	var nt: Dictionary = L.name_text
	var nm := String(rules.chars[cid].name).to_upper()
	pf.draw(self, o + Vector2(nt.pos[0], nt.pos[1]), nm.left(int(nt.max_width) / pf.advance), col)
	var bt: Dictionary = L.body_text
	var lines := pf.wrap(rules.card_text(cid), int(bt.max_width))
	for i in mini(lines.size(), int(bt.max_lines)):
		pf.draw(self, o + Vector2(bt.pos[0], int(bt.pos[1]) + i * int(bt.line_pitch)), lines[i], col)
