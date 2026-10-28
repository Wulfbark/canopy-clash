extends SceneTree
## AMEND-Q G1-AC30/31 portrait bake: each character's 3D model in its idle_0 pose (placeholder: rest pose of
## Art's art/src3d/monkey/mon_<cid>.glb, rest pose, identity slot tinted p1, footprint = collision r) rendered once at 84x45
## (the card portrait box) under the fixed sun (az 135, el 50), transparent background.
## Writes art/sprites/ui/portraits3d/<char>.png. Needs a display (Xvfb) + opengl3:
##   godot --path . --rendering-driver opengl3 -s tools/bake_portraits.gd
const OUT := "res://art/sprites/ui/portraits3d/"
const A3 := preload("res://scripts/client/view3d/arena3d.gd")

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var rules := GameRules.new()
	var fur := {}
	for c in DataLoader.load_json("res://art/palette.json").colors:
		if String(c.id).ends_with("_fur"): fur[String(c.id).trim_suffix("_fur")] = Color(String(c.hex))
	var vp := SubViewport.new()
	vp.size = Vector2i(84, 45)
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_DISABLED
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.own_world_3d = true
	root.add_child(vp)
	var sun := DirectionalLight3D.new()
	sun.light_energy = 0.75
	vp.add_child(sun)
	sun.look_at_from_position(A3.sun_direction(), Vector3.ZERO, Vector3.UP)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	cam.size = 22.0
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1, 1, 1)
	env.ambient_light_energy = 0.35
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	cam.environment = env
	vp.add_child(cam)
	# front 3/4 view: Art's monkeys face -Z; camera in front-right, slightly above, looking at mid-body
	cam.size = 26.0
	cam.look_at_from_position(Vector3(24, 18, -40), Vector3(0, 9, 0), Vector3.UP)
	cam.current = true
	var p1 := Color.WHITE
	for c in DataLoader.load_json("res://art/palette.json").colors:
		if String(c.id) == "p1": p1 = Color(String(c.hex))
	for cid in rules.char_order:
		var m: Node3D = (load(A3.MON_DIR % cid) as PackedScene).instantiate()
		# identity (team-tint) slot in the neutral p1 colour; rest pose (Rig Lab clips not delivered yet)
		for mi in m.find_children("*", "MeshInstance3D", true, false):
			for si in mi.mesh.get_surface_count():
				if String(mi.mesh.surface_get_name(si)) == "identity":
					var sm := StandardMaterial3D.new()
					sm.albedo_color = p1
					sm.roughness = 1.0
					mi.set_surface_override_material(si, sm)
		vp.add_child(m)
		for i in 4: await RenderingServer.frame_post_draw
		var img := vp.get_texture().get_image()
		img.save_png(OUT + cid + ".png")
		print("[portrait3d] %s -> %s%s.png %dx%d" % [cid, OUT, cid, img.get_width(), img.get_height()])
		m.free()
	quit(0)
