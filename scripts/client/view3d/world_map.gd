class_name WorldMap
extends RefCounted
## AMEND-Q world_map.gd: the single WU <-> 3D mapping and the fixed perspective camera model (Q-A1/Q-A3).
## WU (x, y) -> 3D (x, 0, y), 1 WU = 1 unit, ground plane y = 0, height cosmetic only.
## Pure math (no nodes), so headless tests can check it; Camera3D in camera3d_rig.gd is configured from the
## same numbers and the proof job logs the max difference between the two (G1-AC52).
## Camera (PM ruling 2026-10-27, data/ui_layout.json camera3d): perspective, FOV 70 deg HORIZONTAL (~43 deg vertical
## at 16:9, Godot keep_width), pitch 56 deg below horizontal, yaw 0 (north up, north = -WU y = -z), roll 0, no
## zoom/rotate. Distance chosen so the ground at the look point spans 640 WU across the 640 px logical width
## (Q spec "screen horizontal = 640 WU"), i.e. 1 WU = 1 logical px at screen centre.

const VIEW := Vector2(640, 360)

var fov_deg := 70.0
var fov_axis := "horizontal"
var pitch_deg := 56.0
var fov_v_deg: float           # derived vertical FOV
var dist: float
var tan_half: float
var px_per_unit_ndc: float     # logical px per (x/z) unit = (VIEW.y/2) / tan_half
var look := Vector2.ZERO       # WU point at screen centre (CameraRig.centre)
var cam_pos: Vector3
var bx := Vector3(1, 0, 0)     # camera right
var by: Vector3                # camera up
var fwd: Vector3               # camera forward (-Z)

func _init() -> void:
	var c: Dictionary = DataLoader.load_json("res://data/ui_layout.json").get("camera3d", {})
	fov_deg = float(c.get("fov_deg", fov_deg)); fov_axis = String(c.get("fov_axis", fov_axis)); pitch_deg = float(c.get("pitch_deg", pitch_deg))
	var p := deg_to_rad(pitch_deg)
	# tan_half = vertical half-angle tangent
	if fov_axis == "horizontal": tan_half = tan(deg_to_rad(fov_deg) / 2.0) * VIEW.y / VIEW.x
	else: tan_half = tan(deg_to_rad(fov_deg) / 2.0)
	fov_v_deg = rad_to_deg(2.0 * atan(tan_half))
	px_per_unit_ndc = (VIEW.y / 2.0) / tan_half
	# half width at depth dist = dist * tan_half * aspect = VIEW.x / 2  ->  1 WU = 1 px at the look point
	dist = (VIEW.x / 2.0) / (tan_half * VIEW.x / VIEW.y)
	fwd = Vector3(0, -sin(p), -cos(p))
	by = Vector3(0, cos(p), -sin(p))
	set_look(Vector2.ZERO)

static func to3(w: Vector2, h := 0.0) -> Vector3: return Vector3(w.x, h, w.y)
static func to2(v: Vector3) -> Vector2: return Vector2(v.x, v.z)

func set_look(c: Vector2) -> void:
	look = c
	cam_pos = to3(c) - fwd * dist

func camera_transform() -> Transform3D:
	return Transform3D(Basis(bx, by, -fwd), cam_pos)

## Depth along the view axis (> 0 = in front of the camera).
func depth(p: Vector3) -> float: return (p - cam_pos).dot(fwd)

## 3D point -> logical px (640x360). Points behind the camera are pushed to a tiny positive depth so their
## direction from screen centre stays meaningful (edge arrows); callers test depth() for visibility.
func project3(p: Vector3) -> Vector2:
	var v := p - cam_pos
	var z := maxf(v.dot(fwd), 1e-3)
	return Vector2(VIEW.x / 2.0 + v.dot(bx) / z * px_per_unit_ndc, VIEW.y / 2.0 - v.dot(by) / z * px_per_unit_ndc)

func project(w: Vector2, h := 0.0) -> Vector2: return project3(to3(w, h))

## Logical px -> ray -> y = 0 -> WU (G1-AC52 inverse). Returns null if the ray misses the ground.
func unproject(s: Vector2):
	var d := fwd + bx * ((s.x - VIEW.x / 2.0) / px_per_unit_ndc) + by * ((VIEW.y / 2.0 - s.y) / px_per_unit_ndc)
	if d.y >= -1e-9: return null
	var t := -cam_pos.y / d.y
	return to2(cam_pos + d * t)

## "On screen" = point on y = 0 inside the camera frustum (Q G1-AC14 / Q-A1).
func on_screen(w: Vector2) -> bool:
	var p := to3(w)
	if depth(p) <= 0.0: return false
	var s := project3(p)
	return s.x >= 0.0 and s.y >= 0.0 and s.x <= VIEW.x and s.y <= VIEW.y

## Ground footprint of the view (y = 0 polygon from the 4 screen corners), clockwise from top-left.
func footprint() -> PackedVector2Array:
	var out := PackedVector2Array()
	for s in [Vector2.ZERO, Vector2(VIEW.x, 0), VIEW, Vector2(0, VIEW.y)]:
		out.append(unproject(s))
	return out

## Q-A1 G1-AC37 in world space: is any point of the annulus r_in..r_out (about centre) inside the footprint?
func ring_on_screen(centre: Vector2, r_out: float, r_in: float) -> bool:
	var poly := footprint()
	var near := 0.0
	if not Geometry2D.is_point_in_polygon(centre, poly):
		near = INF
		for i in poly.size():
			var q := Geometry2D.get_closest_point_to_segment(centre, poly[i], poly[(i + 1) % poly.size()])
			near = minf(near, q.distance_to(centre))
	var far := 0.0
	for q in poly: far = maxf(far, q.distance_to(centre))
	return near <= r_out and far >= r_in
