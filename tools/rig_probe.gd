extends SceneTree
## AMEND-Q / Rig Lab Patch test rig probe (headless): imports art/rig/out/mon_patch.glb, lists the clips, drives each
## clip by tick exactly as arena3d.gd does (Arena3D.clip_pose: seek(tick / 60), no free-running playback) and logs
## bone poses per tick, so "the clips play by tick" is shown with numbers. Also measures the run stride: foot.L /
## foot.R ground-plane z over the 25-tick cycle -> distance per cycle at no foot slip, vs Patch walk_wu_per_tick.
## Output: logs/q3d_rig_patch_probe.log. Run: godot --headless --path . -s tools/rig_probe.gd
const A3 := preload("res://scripts/client/view3d/arena3d.gd")
func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	var out: PackedStringArray = []
	var ps := load(A3.RIG_DIR % "patch") as PackedScene
	var m: Node3D = ps.instantiate()
	root.add_child(m)
	var ap: AnimationPlayer = m.find_child("AnimationPlayer", true, false)
	var sk: Skeleton3D = m.find_child("*", true, false) if false else m.find_children("*", "Skeleton3D", true, false)[0]
	A3.prepare_rig(ap)
	out.append("[rig] file=%s bones=%d anims=%s" % [A3.RIG_DIR % "patch", sk.get_bone_count(), ap.get_animation_list()])
	for c in ap.get_animation_list():
		var a := ap.get_animation(c)
		out.append("[rig] clip=%s length=%.4fs ticks=%d loop=%s tracks=%d" % [c, a.length, roundi(a.length * 60.0), a.loop_mode != Animation.LOOP_NONE, a.get_track_count()])
	var fl := sk.find_bone("foot.L"); var fr := sk.find_bone("foot.R"); var hd := sk.find_bone("head"); var hp := sk.find_bone("hips")
	for c in ["idle", "run", "crouch", "splash", "eliminate"]:
		var n := roundi(ap.get_animation(c).length * 60.0)
		var prev := Vector3.INF
		var moved := 0
		var zl := []; var zr := []; var yl := []; var yr := []
		for t in n + 1:
			A3.clip_pose(ap, c, t)
			await process_frame
			var h: Vector3 = sk.get_bone_global_pose(hd).origin
			if prev != Vector3.INF and h.distance_to(prev) > 1e-4: moved += 1
			prev = h
			var a: Vector3 = sk.get_bone_global_pose(fl).origin; var b: Vector3 = sk.get_bone_global_pose(fr).origin
			zl.append(a.z); zr.append(b.z); yl.append(a.y); yr.append(b.y)
			if t % 6 == 0 or t == n: out.append("[rig] %s tick=%d head=(%.3f,%.3f,%.3f) hips_y=%.3f footL=(%.3f,%.3f) footR=(%.3f,%.3f)" % [c, t, h.x, h.y, h.z, sk.get_bone_global_pose(hp).origin.y, a.y, a.z, b.y, b.z])
		out.append("[rig] %s head_changed_on=%d/%d ticks" % [c, moved, n])
		if c == "run":
			var rl: float = zl.max() - zl.min(); var rr: float = zr.max() - zr.min()
			var ymin := minf(yl.min(), yr.min())
			var stance := 0
			for t in n: if yl[t] < ymin + 0.3: stance += 1
			var per_cycle := rl + rr   # each foot sweeps its z range backward once per cycle while planted
			var walk := 1.25
			out.append("[rig] run stride: footL_z_range=%.3f footR_z_range=%.3f stanceL=%d/%d ticks -> no-slip travel/cycle=%.3f WU; Patch walk=%.2f WU/tick -> cycle %.1f ticks (clip 25 -> %.3f WU/tick)" % [rl, rr, stance, n, per_cycle, walk, per_cycle / walk, per_cycle / 25.0])
	FileAccess.open("res://logs/q3d_rig_patch_probe.log", FileAccess.WRITE).store_string("\n".join(out) + "\n")
	print("\n".join(out))
	quit(0)
