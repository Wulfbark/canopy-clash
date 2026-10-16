extends Node2D
## Draws arena + danger ring from the sim (rules) radius. Display only; no rule numbers here.

const TILE := 16
var sim: Simulation
var drawn_radius := -1.0

func _process(_d: float) -> void:
	queue_redraw()

func _draw() -> void:
	if sim == null: return
	var c := sim.rules.center
	var r := sim.arena.radius
	draw_rect(Rect2(0, 0, 640, 360), Color("1d4f6e"))
	# water tiles pattern
	for y in range(0, 360, TILE):
		for x in range(0, 640, TILE):
			if ((x / TILE) + (y / TILE)) % 2 == 0:
				draw_rect(Rect2(x, y, TILE, TILE), Color("225a7c"))
	# platform tiles: 16x16 placeholder tiles fully inside radius, then exact circle under them
	draw_circle(c.round(), r, Color("3f7a32"))
	for y in range(0, 360, TILE):
		for x in range(0, 640, TILE):
			var tc := Vector2(x + TILE / 2.0, y + TILE / 2.0)
			if tc.distance_to(c) + TILE * 0.71 <= r:
				draw_rect(Rect2(x, y, TILE, TILE), Color("4d8c3a") if ((x / TILE) + (y / TILE)) % 2 == 0 else Color("468233"))
	# danger ring = exact rules radius
	if r > 0.0:
		draw_arc(c.round(), r, 0, TAU, 128, Color("ff3b30"), 2.0)
	drawn_radius = r
	for p in sim.players:
		_draw_monkey(p)

func _draw_monkey(p: PlayerState) -> void:
	var s := p.pos.round()  # render-only snap
	var body := Color("c98a4b") if p.id == 1 else Color("5a3a22")
	var marker := Color("ffffff") if p.id == 1 else Color("111111")
	if not p.alive:
		# splash frame
		draw_arc(s, 9, 0, TAU, 16, Color("bfe8ff"), 2.0)
		draw_arc(s, 5, 0, TAU, 12, Color("ffffff"), 1.0)
		return
	draw_circle(s + Vector2(0, 8), 7, Color(0, 0, 0, 0.35))       # ground shadow
	draw_circle(s, 8, Color("1a1a1a"))                               # 1px dark outline
	draw_circle(s, 7, body)
	draw_circle(s + p.aim * 4.0, 2, Color("f2d2a9"))                 # face/aim dot
	draw_line(s, s + p.aim * 14.0, Color(1, 1, 1, 0.8), 1.0)         # continuous aim
	# identity marker over head (shape differs per player, not only colour)
	if p.id == 1:
		draw_colored_polygon(PackedVector2Array([s + Vector2(-4, -16), s + Vector2(4, -16), s + Vector2(0, -11)]), marker)
	else:
		draw_rect(Rect2(s + Vector2(-3, -17), Vector2(6, 6)), marker)
