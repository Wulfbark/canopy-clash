extends Node2D
## Draws arena + danger ring from the sim (rules) radius, with Game Art Director placeholder
## sprites (art/spec.json). Display only: no rule numbers here; frame layout comes from art/spec.json.

const IDLE_FPS := 4.0   # animation playback rates from art/SPRITE_SPEC.md (render only)
const RUN_FPS := 10.0
const SPLASH_FPS := 10.0
const WATER_FPS := 3.0

var sim: Simulation
var drawn_radius := -1.0
var spec: Dictionary
var tiles: Texture2D
var sheets := {}
var frame := Vector2i(32, 32)
var pivot := Vector2(16, 28)
var tile := 16
var cols := {}
var tile_cols := {}

func _ready() -> void:
	spec = DataLoader.load_json("res://art/spec.json")
	var m: Dictionary = spec.monkey
	frame = Vector2i(int(m.frame[0]), int(m.frame[1]))
	pivot = Vector2(m.pivot[0], m.pivot[1])
	for i in m.cols.size(): cols[m.cols[i]] = i
	tile = int(spec.tiles.tile[0])
	for i in spec.tiles.cols.size(): tile_cols[spec.tiles.cols[i]] = i
	tiles = load("res://art/" + String(spec.tiles.file))

func sheet_for(id: int) -> Texture2D:
	if not sheets.has(id):
		sheets[id] = load("res://art/" + String(spec.monkey.file).replace("{n}", str(id)))
	return sheets[id]

func _process(_d: float) -> void:
	queue_redraw()

func _tile_rect(name: String) -> Rect2:
	return Rect2(tile_cols[name] * tile, 0, tile, tile)

func _draw() -> void:
	if sim == null: return
	var c := sim.rules.center
	var r := sim.arena.radius
	var secs := sim.tick_n / float(sim.rules.hz)
	var wsrc := _tile_rect("water_0" if int(secs * WATER_FPS) % 2 == 0 else "water_1")
	var fsrc := _tile_rect("platform_fill")
	for y in range(0, 360, tile):
		for x in range(0, 640, tile):
			draw_texture_rect_region(tiles, Rect2(x, y, tile, tile), wsrc)
	# platform: fill tiles whose centre is inside the rules circle (visual only; the rule is the circle)
	for y in range(0, 360, tile):
		for x in range(0, 640, tile):
			if Vector2(x + tile / 2.0, y + tile / 2.0).distance_to(c) <= r:
				draw_texture_rect_region(tiles, Rect2(x, y, tile, tile), fsrc)
	if r > 0.0:
		draw_arc(c.round(), r, 0, TAU, 128, Color("ff3b30"), 2.0)   # danger ring = exact rules radius
	drawn_radius = r
	for p in sim.players:
		_draw_monkey(p, secs)

func _draw_monkey(p: PlayerState, secs: float) -> void:
	var s := p.pos.round()  # render-only snap
	var row := 0
	var flip := false
	if absf(p.aim.x) >= absf(p.aim.y):
		row = 2; flip = p.aim.x < 0.0
	elif p.aim.y < 0.0:
		row = 1
	var col: int
	if not p.alive:
		row = 0; flip = false
		var f := mini(int((sim.tick_n - p.eliminated_tick) / float(sim.rules.hz) * SPLASH_FPS), 3)
		col = cols["splash_%d" % f]
	elif p.input_dir != Vector2.ZERO:
		col = cols["run_%d" % (int(secs * RUN_FPS) % 4)]
	else:
		col = cols["idle_%d" % (int(secs * IDLE_FPS) % 2)]
	var src := Rect2(col * frame.x, row * frame.y, frame.x, frame.y)
	var dst := Rect2(s - pivot, Vector2(frame))
	if flip:
		draw_set_transform(Vector2(2 * s.x, 0), 0, Vector2(-1, 1))
		draw_texture_rect_region(sheet_for(p.id), dst, src)
		draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	else:
		draw_texture_rect_region(sheet_for(p.id), dst, src)
	if p.alive:
		draw_line(s, s + p.aim * 14.0, Color(1, 1, 1, 0.8), 1.0)  # continuous aim indicator
