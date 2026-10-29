extends Node2D
## Draw order: water -> platform (server-radius ring shader) -> plank debris -> move marker -> identity rings ->
## monkeys (+water tint, splash) -> canopy -> HP bars + identity markers -> edge / telegraph arrows -> HUD.
## Display only: no rule numbers here. Art layout from art/spec.json (K roster sheets: 40x44, anchor (20,38),
## head offsets roster.marker_offset; L ui sheets), display layout from data/ui_layout.json.

const PULSE_HALF_TICKS := 8
const WATER_MODULATE := Color(0.75, 0.85, 1.0)
const SHADOW_HEX := "3a2e3f"
const DEBRIS_SPACING := 24.0
const DEBRIS_FPS := 10.0
const PROP_TELEGRAPH_HALF := 10
const PROP_SINK_FRAME_TICKS := 10

var sim: Simulation
var hud_player := 1
var spec: Dictionary
var ui: Dictionary
var tex := {}
var noshadow := {}
var frame := Vector2i(40, 44)
var anchor := Vector2(20, 38)
var cols := {}
var rows := {}
var tile := 16
var tile_cols := {}
var hpbar_cols := {}
var water_colors := {}
var fur := {}            # char id -> Color (art/palette.json <name>_fur)
var debris := []         # [pos, start_tick]
var last_radius := -1.0
var view_rect := Rect2(0, 0, 640, 360)
var marker_at := Vector2.ZERO
var marker_tick := -1000000
var arrow_inset := 10.0
var arrows_drawn: Array = []    # last frame's arrows (for logs): [kind, id, pos, angle]
## AMEND-Q: when wm is set this node is the 2D UI layer over the 3D world (view3d/arena3d.gd draws the world):
## only move marker, HP bars + identity markers, edge / telegraph arrows and HUD are drawn, at positions projected
## through the 3D camera (WorldMap.project), in 640x360 logical px. Without wm it is the 2D build's renderer.
var wm: WorldMap = null
const BAR_H := 24.0     # = Arena3D.BAR_H, cosmetic anchor height of the HP bar

func _s(w: Vector2, h := 0.0) -> Vector2:
	return (wm.project(w, h) if wm else w).round()
@onready var platform: ColorRect = $Platform
@onready var actors: Node2D = $Actors

func _t(path: String) -> Texture2D:
	if not tex.has(path): tex[path] = load("res://art/" + path)
	return tex[path]

func _ready() -> void:
	spec = DataLoader.load_json("res://art/spec.json")
	ui = DataLoader.load_json("res://data/ui_layout.json")
	var ro: Dictionary = spec.roster
	frame = Vector2i(int(ro.frame[0]), int(ro.frame[1]))
	anchor = Vector2(ro.anchor[0], ro.anchor[1])
	for i in ro.sheet.cols.size(): cols[ro.sheet.cols[i]] = i
	for i in ro.sheet.rows.size(): rows[ro.sheet.rows[i]] = i
	tile = int(spec.tiles.tile[0])
	for i in spec.tiles.cols.size(): tile_cols[spec.tiles.cols[i]] = i
	for i in spec.hud.hpbar.cols.size(): hpbar_cols[spec.hud.hpbar.cols[i]] = i
	var pal: Dictionary = DataLoader.load_json("res://art/palette.json")
	for c in pal.colors:
		if String(c.id).ends_with("_fur"): fur[String(c.id).trim_suffix("_fur")] = Color(String(c.hex))
	var img := _t(spec.tiles.file).get_image()
	for cname in ["water_0", "water_1"]:
		for y in tile:
			for x in tile:
				water_colors[img.get_pixel(tile_cols[cname] * tile + x, y).to_html(false)] = true
	var mat := platform.material as ShaderMaterial
	mat.set_shader_parameter("tiles", _t(spec.tiles.file))
	var fl: Dictionary = spec.floor
	mat.set_shader_parameter("floor_tiles", _t(fl.file))
	mat.set_shader_parameter("floor_variants", (fl.cols_grass as Array).size())
	mat.set_shader_parameter("floor_size", Vector2(fl.sheet[0], fl.sheet[1]))
	var pr: Dictionary = ui.platform
	var ws := Color(String(pr.wet_sand_hex))
	mat.set_shader_parameter("wet_sand", Vector3(ws.r, ws.g, ws.b))
	mat.set_shader_parameter("end_luma_frac", float(pr.telegraph_end_luma_frac))
	mat.set_shader_parameter("wet_hue_mix", float(pr.telegraph_wet_sand_hue_mix))
	mat.set_shader_parameter("rim_strip", _t(spec.arena.rim_strip.file))
	mat.set_shader_parameter("ring_fx", _t(spec.arena.ring_fx.file))
	for k in ["move_marker", "edge_arrow_tintable", "telegraph_arrow", "cards"]: _t(spec.ui[k].file)
	for cid in ro.marker_offset:
		_t(roster_path(cid)); _t(String(ro.water_tint.file).replace("{name}", cid))
	_t(ro.rings.file)
	actors.draw.connect(_draw_actors)

func roster_path(cid: String) -> String:
	return String(spec.roster.sheet.file).replace("{name}", cid)

func sheet_for(p: PlayerState, in_water := false) -> Texture2D:
	var path := roster_path(p.char_id)
	if not in_water: return _t(path)
	if not noshadow.has(path):  # ground shadow hidden while in water: shadow texels made transparent
		var im := _t(path).get_image()
		im.convert(Image.FORMAT_RGBA8)
		for y in im.get_height():
			for x in im.get_width():
				var c := im.get_pixel(x, y)
				if c.a > 0.5 and c.to_html(false) == SHADOW_HEX: im.set_pixel(x, y, Color(0, 0, 0, 0))
		noshadow[path] = ImageTexture.create_from_image(im)
	return noshadow[path]

## Platform rect covers the whole pannable map (centre bound R+24 plus half a view) so any camera view is filled.
func layout_platform() -> void:
	var half := Vector2(sim.rules.map_bound(sim.players.size()), sim.rules.map_bound(sim.players.size())) + Vector2(sim.rules.view_default) / 2.0
	var tl := (sim.rules.center - half).floor()
	platform.position = tl
	platform.size = (half * 2.0).ceil()
	(platform.material as ShaderMaterial).set_shader_parameter("origin", tl)
	(platform.material as ShaderMaterial).set_shader_parameter("view_size", platform.size)

func show_move_marker(at: Vector2) -> void:
	marker_at = at
	marker_tick = sim.global_tick

func _process(_d: float) -> void:
	if sim == null: return
	var t := sim.tick_n
	var r := sim.arena.radius
	if last_radius >= 0.0 and r < last_radius:
		var n := int(TAU * last_radius / DEBRIS_SPACING)
		for i in n:
			debris.append([sim.rules.center + Vector2.from_angle(TAU * i / n) * (r + 4.0), t + 1])
	last_radius = r
	debris = debris.filter(func(e): return t - int(e[1]) < int(4 * 60 / DEBRIS_FPS))
	if wm == null: update_shader(platform.material as ShaderMaterial)
	queue_redraw()
	actors.queue_redraw()

func update_shader(mat: ShaderMaterial) -> void:
	var t := sim.tick_n
	mat.set_shader_parameter("radius", sim.arena.radius)
	mat.set_shader_parameter("start_radius", sim.rules.start_radius(sim.players.size()))
	mat.set_shader_parameter("center", sim.rules.center)
	mat.set_shader_parameter("ring_w", sim.rules.ring_width)
	mat.set_shader_parameter("telegraph_t", t - sim.arena.telegraph_start_tick if sim.arena.telegraphing(t) else -1)

func _draw() -> void:  # water layer, tiled over the current camera view
	if sim == null or wm != null: return
	var secs := sim.global_tick / float(sim.rules.hz)
	var wsrc := Rect2(tile_cols["water_0" if int(secs * float(ui.anim.water_tiles_fps)) % 2 == 0 else "water_1"] * tile, 0, tile, tile)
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
	if wm != null:
		_draw_move_marker()
		for p in sim.players:
			if p.alive: _draw_bar_and_marker(p)
		arrows_drawn = []
		_draw_edge_arrows()
		_draw_telegraph_arrow()
		_draw_spells()
		_draw_hud()
		return
	var dtex := _t(spec.arena.debris.file)
	for e in debris:
		if t < int(e[1]): continue
		var f := mini(int((t - int(e[1])) / 60.0 * DEBRIS_FPS), 3)
		actors.draw_texture_rect_region(dtex, Rect2(Vector2(e[0]).round() - Vector2(8, 8), Vector2(16, 16)), Rect2(f * 16, 0, 16, 16))
	_draw_move_marker()
	for o in sim.obstacles: _draw_obstacle(o, t)
	for p in sim.players:
		if p.alive: _draw_ring(p)
	for p in sim.players: _draw_monkey(p)
	for o in sim.obstacles: _draw_canopy(o)
	for p in sim.players:
		if p.alive: _draw_bar_and_marker(p)
	arrows_drawn = []
	_draw_edge_arrows()
	_draw_telegraph_arrow()
	_draw_spells()
	_draw_hud()

func _draw_move_marker() -> void:
	var d: Dictionary = spec.ui.move_marker
	var f := int((sim.global_tick - marker_tick) * float(d.fps) / sim.rules.hz)
	if f < 0 or f >= d.cols.size(): return
	var fw := int(d.frame[0]); var fh := int(d.frame[1])
	actors.draw_texture_rect_region(_t(d.file), Rect2(_s(marker_at) - Vector2(d.pivot[0], d.pivot[1]), Vector2(fw, fh)), Rect2(f * fw, 0, fw, fh))

func _draw_ring(p: PlayerState) -> void:
	var d: Dictionary = spec.roster.rings
	var fw := int(d.frame[0]); var fh := int(d.frame[1])
	var row: int = d.rows.find(p.char_id)
	actors.draw_texture_rect_region(_t(d.file), Rect2(p.pos.round() - Vector2(d.pivot[0], d.pivot[1]), Vector2(fw, fh)), Rect2((p.id - 1) * fw, row * fh, fw, fh))

## Facing from the last walk direction: side_r / side_l (mirrored side_r) / back / front.
func _view(p: PlayerState) -> Array:
	var f := p.facing
	if absf(f.x) >= absf(f.y): return [rows["side_r"], f.x < 0.0]
	return [rows["back"] if f.y < 0.0 else rows["front"], false]

func _blit(texture: Texture2D, dst: Rect2, src: Rect2, flip: bool, s: Vector2, mod := Color.WHITE) -> void:
	if flip:
		actors.draw_set_transform(Vector2(2 * s.x, 0), 0, Vector2(-1, 1))
		actors.draw_texture_rect_region(texture, dst, src, mod)
		actors.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	else:
		actors.draw_texture_rect_region(texture, dst, src, mod)

func _draw_monkey(p: PlayerState) -> void:
	var a: Dictionary = ui.anim
	var secs := sim.global_tick / float(sim.rules.hz)
	var s := p.pos.round()  # render-only snap
	var v := _view(p)
	var row: int = v[0]
	var flip: bool = v[1]
	var col: int
	if not p.alive:
		col = cols["splash_%d" % mini(int((sim.tick_n - p.eliminated_tick) / float(sim.rules.hz) * float(a.splash_fps)), 3)]
	elif p.walk.length() > 1e-6:
		col = cols["run_%d" % (int(secs * float(a.run_fps)) % 4)]
	else:
		col = cols["idle_%d" % (int(secs * float(a.idle_fps)) % 2)]
	var dst := Rect2(s - anchor, Vector2(frame))
	_blit(sheet_for(p, p.in_water), dst, Rect2(col * frame.x, row * frame.y, frame.x, frame.y), flip, s, WATER_MODULATE if p.in_water else Color.WHITE)
	if not p.alive: return
	if p.in_water:
		var tf := int(secs * float(a.water_tint_fps)) % 4
		var wt := String(spec.roster.water_tint.file).replace("{name}", p.char_id)
		_blit(_t(wt), dst, Rect2(tf * frame.x, row * frame.y, frame.x, frame.y), flip, s)
		var sf := int((sim.tick_n - p.water_entry_tick) / float(sim.rules.hz) * float(a.splash_fps))
		if sf < 4:
			var fx := String(spec.fx.file).replace("{name}", "splash")
			actors.draw_texture_rect_region(_t(fx), Rect2(s - Vector2(16, 28), Vector2(32, 32)), Rect2(sf * 32, 0, 32, 32))

func _draw_bar_and_marker(p: PlayerState) -> void:
	var s := p.pos.round()
	var mo: Array = spec.roster.marker_offset[p.char_id]
	var mk: Dictionary = spec.hud.markers
	var mc := s + Vector2(mo[0], mo[1])     # marker centre, relative to the anchor
	if wm != null: mc = _s(p.pos, BAR_H)    # Q G1-AC16: unproject_position(monkey_pos + up x h), integer px
	actors.draw_texture_rect_region(_t(mk.file), Rect2(mc - Vector2(mk.pivot[0], mk.pivot[1]), Vector2(mk.frame[0], mk.frame[1])), Rect2((p.id - 1) * int(mk.frame[0]), 0, mk.frame[0], mk.frame[1]))
	var hb: Dictionary = spec.hud.hpbar
	var fw := int(hb.frame[0]); var fh := int(hb.frame[1])
	var origin := mc + Vector2(0, -float(ui.hud.hpbar_gap_above_marker_px)) - Vector2(hb.pivot[0], hb.pivot[1])
	_hpbar(_t(hb.file), origin, p, fw, fh)

func _hpbar(bar_tex: Texture2D, origin: Vector2, p: PlayerState, fw: int, fh: int) -> void:
	var hpv := p.hp
	actors.draw_texture_rect_region(bar_tex, Rect2(origin, Vector2(fw, fh)), Rect2(hpbar_cols["track"] * fw, 0, fw, fh))
	var fill_px := int(ceil(18.0 * maxf(hpv, 0.0) / p.max_hp))
	if fill_px > 0:
		var col: int = hpbar_cols["fill_" + sim.rules.bar_band(hpv)]
		actors.draw_texture_rect_region(bar_tex, Rect2(origin, Vector2(1 + fill_px, fh)), Rect2(col * fw, 0, 1 + fill_px, fh))
	if p.in_water:
		var pc: int = hpbar_cols["pulse_%d" % ((sim.tick_n / PULSE_HALF_TICKS) % 2)]
		actors.draw_texture_rect_region(bar_tex, Rect2(origin, Vector2(fw, fh)), Rect2(pc * fw, 0, fw, fh))

## L G1-AC35 (PM ruling): one tintable arrow (art/spec.json ui.edge_arrow_tintable, dir_00 column) rotated by the engine
## to the exact angle; row 0 fill mask multiplied by the monkey's fur colour, row 1 rim overlay untinted.
func _rotated(texture: Texture2D, at: Vector2, angle: float, pivot: Vector2, src: Rect2, mod := Color.WHITE) -> void:
	actors.draw_set_transform(at, angle, Vector2.ONE)
	actors.draw_texture_rect_region(texture, Rect2(-pivot, src.size), src, mod)
	actors.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)

var _apts := PackedVector2Array()
func _arrow_pts(d: Dictionary) -> PackedVector2Array:
	if _apts.is_empty(): _apts = Indicators.sprite_points(_t(d.file).get_image(), int(d.frame[0]), int(d.frame[1]), Vector2(d.pivot[0], d.pivot[1]))
	return _apts

func _draw_edge_arrows() -> void:
	var d: Dictionary = spec.ui.edge_arrow_tintable
	var fw := int(d.frame[0]); var fh := int(d.frame[1])
	var pv := Vector2(d.pivot[0], d.pivot[1])
	var tx := _t(d.file)   # sprites/ui/ui_edge_arrow_tintable.png
	var mk: Dictionary = spec.hud.markers   # player glyphs p1..p8 (Art hud_markers_sheet), M addendum G1-AC35/36
	var ea: Dictionary = ui.edge_arrows
	var targets := []
	for p in sim.players:
		if not p.alive: continue
		if wm == null: targets.append({"id": p.id, "pos": p.pos})
		else:   # Q-A1: off-screen = outside the frustum on y = 0; nearest = world distance to the look point
			var sp := wm.project(p.pos) if wm.on_screen(p.pos) else _offscreen_proxy(p.pos)
			targets.append({"id": p.id, "pos": sp, "dist": p.pos.distance_to(wm.look)})
	for e in Indicators.edge_arrows(view_rect, targets, arrow_inset, float(ea.glyph_gap_px), float(ea.stack_gap_px), float(ea.group_bearing_deg), _arrow_pts(d)):
		var p: PlayerState = sim.players[e.id - 1]
		var at: Vector2 = Vector2(e.pos).round()
		_rotated(tx, at, e.angle, pv, Rect2(0, 0, fw, fh), fur.get(p.char_id, Color.WHITE))
		_rotated(tx, at, e.angle, pv, Rect2(0, fh, fw, fh))
		var gp: Vector2 = Vector2(e.glyph_pos).round()
		actors.draw_texture_rect_region(_t(mk.file), Rect2(gp - Vector2(mk.pivot[0], mk.pivot[1]), Vector2(mk.frame[0], mk.frame[1])), Rect2(int(e.glyph_col) * int(mk.frame[0]), 0, mk.frame[0], mk.frame[1]))
		arrows_drawn.append(["monkey", p.id, at, e.angle, "glyph=p%d@%s" % [int(e.glyph_col) + 1, str(gp)]])

## L G1-AC37: telegraph arrow while the doomed ring is entirely off-screen; dir_00 frames rotated (same method).
func _draw_telegraph_arrow() -> void:
	var t := sim.tick_n
	if not sim.arena.telegraphing(t): return
	var r := sim.arena.radius
	if wm != null:
		var ri := maxf(r - sim.rules.ring_width, 0.0)
		if wm.ring_on_screen(sim.rules.center, r, ri): return
		var np := Indicators.nearest_ring_point(wm.look, sim.rules.center, r, ri)
		var a3 = Indicators.edge_arrow(view_rect, _offscreen_proxy(np), arrow_inset)
		if a3 == null: return
		_telegraph_sprite(a3, t)
		return
	var a = Indicators.telegraph_arrow(view_rect, sim.rules.center, r, maxf(r - sim.rules.ring_width, 0.0), arrow_inset)
	if a == null: return
	_telegraph_sprite(a, t)

func _telegraph_sprite(a, t: int) -> void:
	var d: Dictionary = spec.ui.telegraph_arrow
	var fw := int(d.frame[0]); var fh := int(d.frame[1])
	var f := int((t - sim.arena.telegraph_start_tick) * float(d.fps) / sim.rules.hz) % 2
	var at: Vector2 = Vector2(a.pos).round()
	_rotated(_t(d.file), at, a.angle, Vector2(d.pivot[0], d.pivot[1]), Rect2(0, f * fh, fw, fh))
	arrows_drawn.append(["telegraph", 0, at, a.angle])

func _draw_hud() -> void:
	if sim.players.size() < hud_player: return
	var me: PlayerState = sim.players[hud_player - 1]
	var dg: Dictionary = spec.hud.digits
	var dt := _t(dg.file)
	var cw := int(dg.frame[0]); var ch := int(dg.frame[1])
	var hp := GameRules.display_hp(me.hp)
	var inset := float(ui.hud.hp_text_inset_px)
	var x := view_rect.position.x + inset
	var y: float = view_rect.end.y - inset - ch
	actors.draw_texture_rect_region(dt, Rect2(x, y, cw, ch), Rect2(10 * cw, 0, cw, ch)); x += cw + 2
	for ch_ in str(hp):
		actors.draw_texture_rect_region(dt, Rect2(x, y, cw, ch), Rect2(int(ch_) * cw, 0, cw, ch)); x += cw + 1
	_hpbar(_t(spec.hud.hpbar.file), Vector2(x + 3, y + 1), me, int(spec.hud.hpbar.frame[0]), int(spec.hud.hpbar.frame[1]))
	if sim.round_over:
		var rr: Array = ui.hud.round_over_rect_px
		var msg := "ROUND OVER - " + ("DRAW" if sim.winner_id < 0 else "P%d WINS" % sim.winner_id)
		var o := view_rect.position
		actors.draw_rect(Rect2(o + Vector2(rr[0], rr[1]), Vector2(rr[2], rr[3])), Color("140c1c"))
		actors.draw_string(ThemeDB.fallback_font, o + Vector2(rr[0] + 8, rr[1] + 12), msg, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color.WHITE)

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
		var base := "damaged" if o.hp <= o.max_hp / 2.0 else "idle"
		_prop_frame("tree_trunk", tf if tele else base, at)

func _draw_canopy(o: Obstacle) -> void:
	if o.kind != "tree" or not o.collides(): return
	var d: Dictionary = spec.props.canopy
	var fw := int(d.frame[0]); var fh := int(d.frame[1])
	var at := o.pos.round()
	actors.draw_texture_rect_region(_t(d.file), Rect2(at - Vector2(d.pivot[0], d.pivot[1]), Vector2(fw, fh)), Rect2(0, 0, fw, fh), Color(1, 1, 1, float(d.engine_alpha)))

## Q-A1: projected screen point of an off-screen ground point, guaranteed outside the 640x360 rect so the 2D
## edge-arrow geometry (bearing from screen centre, inset edge point) applies. Behind-camera points keep their
## lateral side and point down.
func _offscreen_proxy(w: Vector2) -> Vector2:
	var sp := wm.project(w)
	var c := view_rect.get_center()
	if view_rect.has_point(sp): sp = c + (sp - c) * 1e4 if sp != c else c + Vector2(0, 1e4)
	return sp

## g4-spells placeholder spell visuals (display only; colours ui_layout.json spells_view). Mud patches, fireballs,
## bananarangs, lightning line, bomb/slam rings, placeholder Fireball scorch marks and the cooldown HUD.
var scorches := {}          # placeholder Fireball scorch decals (display only), key -> [pos, tick]
func _wcircle(c: Vector2, r: float, col: Color, filled: bool, h := 0.0) -> void:
	var a := _s(c, h); var r_px: float = maxf(1.0, (_s(c + Vector2(r, 0), h) - a).length())
	if filled: actors.draw_circle(a, r_px, col)
	else: actors.draw_arc(a, r_px, 0, TAU, 32, col, 1.0)
func _draw_spells() -> void:
	if sim == null or sim.spells == null: return
	var V: Dictionary = ui.spells_view
	var mc := Color(String(V.mud_hex)); mc.a = 0.55
	for patch in sim.spells.mud:
		for c in patch: _wcircle(c[0], c[1], mc, true)
	for pr in sim.spells.projectiles:
		var col := Color(String(V.fireball_hex if pr.kind == "fireball" else V.bananarang_hex))
		_wcircle(pr.pos, float(sim.spells.A.fireball.hit_radius_wu) if pr.kind == "fireball" else 3.0, col, true, 6.0)
	for f in sim.spells.fx:
		match String(f.kind):
			"lightning": actors.draw_line(_s(f.a, 8.0), _s(f.b, 8.0), Color(String(V.lightning_hex)), float(V.lightning_width_px))
			"bomb": _wcircle(f.a, f.r, Color(String(V.bomb_hex)), false)
			"slam": _wcircle(f.a, f.r, Color(String(V.slam_hex)), false)
			"teleport": actors.draw_line(_s(f.a), _s(f.b), Color(String(V.teleport_hex)), 1.0)
	var now := sim.tick_n
	for f in sim.spells.fx:
		if f.kind == "scorch": scorches["%d_%s" % [f.tick, f.a]] = [f.a, f.tick]
	var sc := Color(String(V.scorch_hex)); sc.a = 0.6
	for k in scorches.keys():
		var e: Array = scorches[k]
		if now < int(e[1]) or now - int(e[1]) > int(V.scorch_ticks): scorches.erase(k); continue
		_wcircle(e[0], float(V.scorch_radius_wu), sc, true)
	if sim.players.size() < hud_player: return
	var me: PlayerState = sim.players[hud_player - 1]
	var o: Vector2 = view_rect.position + Vector2(V.hud_cd_pos_px[0], V.hud_cd_pos_px[1])
	var i := 0
	for ab in ["fireball", me.d_pick, "canopy_slam", "teleport"]:
		if not sim.spells.owns(me, ab): continue
		var left: int = maxi(0, int(me.cd_ready.get(ab, 0)) - sim.tick_n)
		var txt := "%s %s" % [ab.to_upper(), "READY" if left == 0 else "%.1fs" % (left / float(sim.rules.hz))]
		actors.draw_string(ThemeDB.fallback_font, o + Vector2(0, i * float(V.hud_cd_line_px)), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color.WHITE)
		i += 1
