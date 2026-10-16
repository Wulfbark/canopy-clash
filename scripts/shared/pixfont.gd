class_name PixFont
extends RefCounted
## Fix C 5x7 bitmap font (art/spec.json ui.font_5x7 + art/sprites/ui/ui_font_5x7.json). Pure layout
## (word wrap / widths) usable headless; draw() blits atlas cells at integer positions (nearest, no AA).

var advance: int
var cell: Vector2i
var cols: int
var first_code: int
var line_height: int
var tex: Texture2D

func _init(spec: Dictionary, with_texture := false) -> void:
	var f: Dictionary = spec.ui.font_5x7
	advance = int(f.advance); cell = Vector2i(int(f.cell[0]), int(f.cell[1]))
	cols = int(f.cols); first_code = int(f.first_code); line_height = int(f.line_height)
	if with_texture: tex = load("res://art/" + String(f.file))

func width(s: String) -> int:
	return s.length() * advance

## Greedy word wrap; a line's width counts the full advance of every glyph (incl. the last).
func wrap(s: String, max_w: int) -> PackedStringArray:
	var out := PackedStringArray()
	var line := ""
	for w in s.split(" ", false):
		var cand := w if line == "" else line + " " + w
		if width(cand) <= max_w or line == "": line = cand
		else: out.append(line); line = w
	if line != "": out.append(line)
	return out

func draw(ci: CanvasItem, pos: Vector2, s: String, mod: Color) -> void:
	var p := pos.round()
	for i in s.length():
		var g := s.unicode_at(i) - first_code
		if g < 0 or g >= cols * 6: g = "?".unicode_at(0) - first_code
		ci.draw_texture_rect_region(tex, Rect2(p + Vector2(i * advance, 0), Vector2(cell)), Rect2((g % cols) * cell.x, (g / cols) * cell.y, cell.x, cell.y), mod)
