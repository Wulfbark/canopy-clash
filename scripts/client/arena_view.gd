extends Node2D
## Draw order: water -> platform (server-radius ring shader) -> plank debris -> monkeys (+water tint,
## splash) -> HP bars + identity-marker overlay -> HUD. Display only: no rule numbers here; layout
## from art/spec.json, HP thresholds from GameRules (data/game_rules.json).

const IDLE_FPS := 4.0
const RUN_FPS := 10.0
const SPLASH_FPS := 10.0
const WATER_FPS := 3.0
const TINT_FPS := 8.0
const DEBRIS_FPS := 10.0
const DEBRIS_SPACING := 24.0
const PULSE_HALF_TICKS := 8
const WATER_MODULATE := Color(0.75, 0.85, 1.0)
const SHADOW_HEX := "3a2e3f"
const PROP_TELEGRAPH_HALF := 10
const PROP_SINK_FRAME_TICKS := 10

var sim: Simulation
var hud_player := 1
var spec: Dictionary
var tex := {}
var noshadow := {}
var frame := Vector2i(32, 32)
var pivot := Vector2(16, 28)
var tile := 16
var cols := {}
var tile_cols := {}
var hpbar_cols := {}
var water_colors := {}
var debris := []        # [pos, start_tick]
var last_radius := -1.0
var view_rect := Rect2(0, 0, 640, 360)
var platform_origin := Vector2.ZERO
@onready var platform: ColorRect = $Platform
@onready var actors: Node2D = $Actors

func _t(path: String) -> Texture2D:
	if not tex.has(path): tex[path] = load("res://art/" + path)
	return tex[path]

func _ready() -> void:
	spec = DataLoader.load_json("res://art/spec.json")
	var m: Dictionary = spec.monkey
	frame = Vector2i(int(m.frame[0]), int(m.frame[1]))
	pivot = Vector2(m.pivot[0], m.pivot[1])
	for i in m.cols.size(): cols[m.cols[i]] = i
	tile = int(spec.tiles.tile[0])
	for i in spec.tiles.cols.size(): tile_cols[spec.tiles.cols[i]] = i
	for i in spec.hud.hpbar.cols.size(): hpbar_cols[spec.hud.hpbar.cols[i]] = i
	var img := _t(spec.tiles.file).get_image()
	for cname in ["water_0", "water_1"]:
		for y in tile:
			for x in tile:
				water_colors[img.get_pixel(tile_cols[cname] * tile + x, y).to_html(false)] = true
	var mat := platform.material as ShaderMaterial
	mat.set_shader_parameter("tiles", _t(spec.tiles.file))
	mat.set_shader_parameter("rim_strip", _t(spec.arena.rim_strip.file))
	mat.set_shader_parameter("ring_fx", _t(spec.arena.ring_fx.file))
	actors.draw.connect(_draw_actors)

func sheet_for(id: int, in_water := false) -> Texture2D:
	var path := String(spec.monkey.file).replace("{n}", str(id))
	if not in_water: return _t(path)
	if not noshadow.has(id):  # ground shadow hidden while in water: shadow texels made transparent
		var im := _t(path).get_image()
		im.convert(Image.FORMAT_RGBA8)
		for y in im.get_height():
			for x in im.get_width():
				var c := im.get_pixel(x, y)
				if c.a > 0.5 and c.to_html(false) == SHADOW_HEX: im.set_pixel(x, y, Color(0, 0, 0, 0))
		noshadow[id] = ImageTexture.create_from_image(im)
	return noshadow[id]

func _process(_d: float) -> void:
	if sim == null: return
	var t := sim.tick_n
	var r := sim.arena.radius
	if last_radius >= 0.0 and r < last_radius:
		var n := int(TAU * last_radius / DEBRIS_SPACING)
		for i in n:
			debris.append([sim.rules.center + Vector2.from_angle(TAU * i / n) * (r + 4.0), t + 1])  # starts the tick after the step
	last_radius = r
	debris = debris.filter(func(e): return t - int(e[1]) < int(4 * 60 / DEBRIS_FPS))
	var mat := platform.material as ShaderMaterial
	mat.set_shader_parameter("radius", r)
	mat.set_shader_parameter("start_radius", sim.rules.start_radius(sim.players.size()))
	mat.set_shader_parameter("center", sim.rules.center)
	mat.set_shader_parameter("origin", platform_origin)
	mat.set_shader_parameter("ring_w", sim.rules.ring_width)
	mat.set_shader_parameter("telegraph_t", t - sim.arena.telegraph_start_tick if sim.arena.telegraphing(t) else -1)
	queue_redraw()
	actors.queue_redraw()

func _draw() -> void:  # water layer
	if sim == null: return
	var secs := sim.tick_n / float(sim.rules.hz)
	var wsrc := Rect2(tile_cols["water_0" if int(secs * WATER_FPS) % 2 == 0 else "water_1"] * tile, 0, tile, tile)
	var x0 := int(floor(view_rect.position.x / tile)) * tile
	var y0 := int(floor(view_rect.position.y / tile)) * tile
	for y in range(y0, int(ceil(view_rect.end.y)), tile):
		for x in range(x0, int(ceil(view_rect.end.x)), tile):
			draw_texture_rect_region(_t(spec.tiles.file), Rect2(x, y, tile, tile), wsrc)

func is_water_pixel(c: Color) -> bool:
	return water_colors.has(c.to_html(false))

func _draw_actors() -> void:
	if sim == null: return
	var t := sim.tick_n
	var secs := t / float(sim.rules.hz)
	var dtex := _t(spec.arena.debris.file)
	for e in debris:
		if t < int(e[1]): continue
		var f := mini(int((t - int(e[1])) / 60.0 * DEBRIS_FPS), 3)
		actors.draw_texture_rect_region(dtex, Rect2(Vector2(e[0]).round() - Vector2(8, 8), Vector2(16, 16)), Rect2(f * 16, 0, 16, 16))
	for o in sim.obstacles: _draw_obstacle(o, t)
	for p in sim.players: _draw_monkey(p, secs)
	for o in sim.obstacles: _draw_canopy(o)
	for p in sim.players:
		if p.alive: _draw_bar_and_marker(p)
	_draw_hud()

func _view(p: PlayerState) -> Array:
	if absf(p.aim.x) >= absf(p.aim.y): return [2, p.aim.x < 0.0]
	return [1 if p.aim.y < 0.0 else 0, false]

func _blit(texture: Texture2D, dst: Rect2, src: Rect2, flip: bool, s: Vector2, mod := Color.WHITE) -> void:
	if flip:
		actors.draw_set_transform(Vector2(2 * s.x, 0), 0, Vector2(-1, 1))
		actors.draw_texture_rect_region(texture, dst, src, mod)
		actors.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	else:
		actors.draw_texture_rect_region(texture, dst, src, mod)

func _draw_monkey(p: PlayerState, secs: float) -> void:
	var s := p.pos.round()  # render-only snap
	var v := _view(p)
	var row: int = v[0]
	var flip: bool = v[1]
	var col: int
	if not p.alive:
		row = 0; flip = false
		col = cols["splash_%d" % mini(int((sim.tick_n - p.eliminated_tick) / float(sim.rules.hz) * SPLASH_FPS), 3)]
	elif p.input_dir != Vector2.ZERO:
		col = cols["run_%d" % (int(secs * RUN_FPS) % 4)]
	else:
		col = cols["idle_%d" % (int(secs * IDLE_FPS) % 2)]
	var dst := Rect2(s - pivot, Vector2(frame))
	_blit(sheet_for(p.id, p.in_water), dst, Rect2(col * frame.x, row * frame.y, frame.x, frame.y), flip, s, WATER_MODULATE if p.in_water else Color.WHITE)
	if not p.alive: return
	if p.in_water:
		var tf := int(secs * TINT_FPS) % 4
		_blit(_t(spec.status.water_tint.file), dst, Rect2(tf * 32, row * 32, 32, 32), flip, s)
		var sf := int((sim.tick_n - p.water_entry_tick) / float(sim.rules.hz) * SPLASH_FPS)
		if sf < 4:
			actors.draw_texture_rect_region(_t(String(spec.fx.file).replace("{name}", "splash")), dst, Rect2(sf * 32, 0, 32, 32))
	actors.draw_line(s, s + p.aim * 14.0, Color(1, 1, 1, 0.8), 1.0)  # continuous aim indicator

func _draw_bar_and_marker(p: PlayerState) -> void:
	var s := p.pos.round()
	var hb: Dictionary = spec.hud.hpbar
	var bar_tex := _t(hb.file)
	var fw := int(hb.frame[0]); var fh := int(hb.frame[1])
	var origin := s + Vector2(hb.offset_from_monkey_pivot[0], hb.offset_from_monkey_pivot[1]) - Vector2(hb.pivot[0], hb.pivot[1])
	_hpbar(bar_tex, origin, p.hp_milli, fw, fh, p.in_water)
	var mk: Dictionary = spec.hud.markers
	var mo := s + Vector2(mk.offset_from_monkey_pivot[0], mk.offset_from_monkey_pivot[1]) - Vector2(mk.pivot[0], mk.pivot[1])
	actors.draw_texture_rect_region(_t(mk.file), Rect2(mo, Vector2(mk.frame[0], mk.frame[1])), Rect2((p.id - 1) * int(mk.frame[0]), 0, mk.frame[0], mk.frame[1]))

func _hpbar(bar_tex: Texture2D, origin: Vector2, milli: int, fw: int, fh: int, wet: bool) -> void:
	actors.draw_texture_rect_region(bar_tex, Rect2(origin, Vector2(fw, fh)), Rect2(hpbar_cols["track"] * fw, 0, fw, fh))
	var fill_px := int(ceil(18.0 * maxi(milli, 0) / float(sim.rules.max_milli_hp)))
	if fill_px > 0:
		var col: int = hpbar_cols["fill_" + sim.rules.bar_band(milli)]
		actors.draw_texture_rect_region(bar_tex, Rect2(origin, Vector2(1 + fill_px, fh)), Rect2(col * fw, 0, 1 + fill_px, fh))
	if wet:
		var pc: int = hpbar_cols["pulse_%d" % ((sim.tick_n / PULSE_HALF_TICKS) % 2)]
		actors.draw_texture_rect_region(bar_tex, Rect2(origin, Vector2(fw, fh)), Rect2(pc * fw, 0, fw, fh))

func _draw_hud() -> void:
	if sim.players.size() < hud_player: return
	var me: PlayerState = sim.players[hud_player - 1]
	var dg: Dictionary = spec.hud.digits
	var dt := _t(dg.file)
	var cw := int(dg.frame[0]); var ch := int(dg.frame[1])
	var hp := GameRules.display_hp(me.hp_milli)
	var x := view_rect.position.x + 6.0
	var y: float = floor(view_rect.end.y) - 6.0 - ch
	actors.draw_texture_rect_region(dt, Rect2(x, y, cw, ch), Rect2(10 * cw, 0, cw, ch)); x += cw + 2
	for ch_ in str(hp):
		actors.draw_texture_rect_region(dt, Rect2(x, y, cw, ch), Rect2(int(ch_) * cw, 0, cw, ch)); x += cw + 1
	_hpbar(_t(spec.hud.hpbar.file), Vector2(x + 3, y + 1), me.hp_milli, int(spec.hud.hpbar.frame[0]), int(spec.hud.hpbar.frame[1]), me.in_water)
	if sim.round_over:
		var msg := "ROUND OVER - " + ("DRAW" if sim.winner_id < 0 else "P%d WINS" % sim.winner_id)
		actors.draw_rect(Rect2(250, ceil(view_rect.position.y) + 8, 140, 16), Color("140c1c"))
		actors.draw_string(ThemeDB.fallback_font, Vector2(258, ceil(view_rect.position.y) + 20), msg, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color.WHITE)

func _prop_frame(name: String, col_name: String, at: Vector2) -> void:
	var d: Dictionary = spec.props[name]
	var fw := int(d.frame[0]); var fh := int(d.frame[1])
	var ci: int = d.cols.find(col_name)
	if ci < 0: ci = 0
	actors.draw_texture_rect_region(_t(d.file), Rect2(at - Vector2(d.pivot[0], d.pivot[1]), Vector2(fw, fh)), Rect2(ci * fw, 0, fw, fh))

func _draw_obstacle(o: Obstacle, t: int) -> void:
	var at := o.pos.round()
	var tele := sim.arena.telegraphing(t) and sim.obstacle_will_sink(o)
	var tf := "telegraph_%d" % ((t / PROP_TELEGRAPH_HALF) % 2)
	if o.sunk:
		var k := (t - o.sunk_tick) / PROP_SINK_FRAME_TICKS
		if o.is_stump() or k > 1: return
		if o.kind == "rock": _prop_frame("rock", "sink_%d" % k, at)
		elif k == 0: _prop_frame("tree_trunk", "sink_0", at)
		return
	if o.kind == "rock":
		_prop_frame("rock", tf if tele else "idle", at)
	elif o.is_stump():
		_prop_frame("stump", "telegraph_0" if tele and (t / PROP_TELEGRAPH_HALF) % 2 == 0 else "idle", at)
	else:
		var base := "damaged" if o.hp_milli <= o.max_hp_milli / 2 else "idle"
		_prop_frame("tree_trunk", tf if tele else base, at)

func _draw_canopy(o: Obstacle) -> void:
	if o.kind != "tree" or not o.collides(): return
	var d: Dictionary = spec.props.canopy
	var fw := int(d.frame[0]); var fh := int(d.frame[1])
	var at := o.pos.round()
	actors.draw_texture_rect_region(_t(d.file), Rect2(at - Vector2(d.pivot[0], d.pivot[1]), Vector2(fw, fh)), Rect2(0, 0, fw, fh), Color(1, 1, 1, float(d.engine_alpha)))
