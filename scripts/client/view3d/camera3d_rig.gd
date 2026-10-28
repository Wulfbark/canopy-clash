extends Camera3D
## AMEND-Q camera3d_rig.gd: Camera3D follows CameraRig.centre (CameraRig logic unchanged). Fixed perspective,
## FOV from data/ui_layout.json camera3d (70 deg horizontal, keep_width), pitch 56 deg, yaw 0, roll 0; no zoom, no rotate (Q-A1/Q-A3, Amendment L).
var wm: WorldMap

func setup(world_map: WorldMap) -> void:
	wm = world_map
	projection = PROJECTION_PERSPECTIVE
	keep_aspect = KEEP_WIDTH if wm.fov_axis == "horizontal" else KEEP_HEIGHT
	fov = wm.fov_deg
	near = 1.0
	far = 4000.0
	cull_mask = 1
	current = true
	follow(wm.look)

func follow(centre: Vector2) -> void:
	wm.set_look(centre)
	global_transform = wm.camera_transform()

## G1-AC52 consistency: max |Camera3D.unproject_position - WorldMap.project| over a grid of ground points (px).
func max_projection_diff() -> float:
	var worst := 0.0
	for gy in range(-150, 400, 25):
		for gx in range(-400, 401, 50):
			var w := wm.look + Vector2(gx, -gy)
			if not wm.on_screen(w): continue
			worst = maxf(worst, unproject_position(WorldMap.to3(w)).distance_to(wm.project(w)))
	return worst
