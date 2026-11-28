extends SceneTree
# (iteration 135) the hand calibration is the default; the point is relaxed when the hand points down
var vb
func setup(v) -> void:
	root.add_child(v); v.set_process(false); v.set_physics_process(false)
	v.fx_root = Node3D.new(); root.add_child(v.fx_root)
	v._make_gun_label(); v._make_hint_label(); v._make_ring()
	v.origin = XROrigin3D.new(); v.xr_cam = XRCamera3D.new(); v.origin.add_child(v.xr_cam); root.add_child(v.origin)
	v.left_hand = v._make_hand("left", Color.BLUE)
	v.right_hand = v._make_hand("right", Color.RED)
	v._make_dot()
	v._make_pause()
	v._load_hand_resources()
	v._rebuild_hand_visuals()
func _initialize():
	vb = load("@MOD@").new()
	setup(vb)
	vb.world_scale = 1.0
	vb.seat = vb._def_seat()
	vb.xr_cam.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 1.5, 0.0))
	var lh = vb.left_hand
	var rh = vb.right_hand
	lh.was_active = true; rh.was_active = true
	var scene := Node3D.new(); scene.name = "main"; root.add_child(scene); vb.cur_scene = scene
	var vp := SubViewport.new(); root.add_child(vp); vb.xr_vp = vp
	DirAccess.remove_absolute(vb.SETTINGS_PATH)
	vb.t_alive = 10.0
	var raw := Transform3D(Basis.IDENTITY, Vector3(0.2, 1.0, -0.3))
	print("P1 the defaults are the user's calibration: ", vb.HAND_DEFAULT_MM, " ", vb.HAND_DEFAULT_TILT_DEG, " (want (54, -24, -93) (-3, 21, 18))")
	DirAccess.remove_absolute(vb.SETTINGS_PATH)
	vb._load_settings()
	print("P2 a fresh settings file starts there: ", vb.hand_off == vb.HAND_DEFAULT_MM, " ", vb.hand_tilt_deg == vb.HAND_DEFAULT_TILT_DEG, " (want true true)")
	print("P3 both hands have the relaxed point: ", rh.poses.has("point_soft"), " ", lh.poses.has("point_soft"), " (want true true)")
	vb.active_hand = rh
	rh.near_poke = false
	rh.ray_d = Vector3(0.0, -0.5, -1.0).normalized()
	print("P4 pointing down at nothing: no bend: ", vb._point_soft_curl(rh), " ", vb._point_pick(rh), " (want 0 point)")
	vb.ui_active = true                  # (iteration 136) the laser is on a button
	rh.ray_d = Vector3(0.0, 0.0, -1.0)
	print("P5 laser on a panel button, level: ", snappedf(vb._point_soft_curl(rh), 0.01), " (want 0.05)")
	rh.ray_d = Vector3(0.0, -0.5, -1.0).normalized()
	var c1: float = vb._point_soft_curl(rh)
	rh.near_poke = true
	print("P6 pointing a little down at a button: ", vb._choose_pose(rh), " index bent ", snappedf(c1, 0.01), " (want point_soft, 0.05 .. 0.09)")
	rh.ray_d = Vector3(0.0, -1.0, -0.2).normalized()
	var c2: float = vb._point_soft_curl(rh)
	print("P7 pointing far down: bent more, at most 0.09: ", c2 > c1 and c2 <= 0.09 + 0.0001, " (want true)")
	rh.near_poke = false
	vb.ui_active = false
	vb.active_hand = lh
	print("P7c other hand aiming, no touch: ", vb._point_soft_curl(rh), " (want 0)")
	vb.active_hand = rh
	vb.pause_open = true
	print("P7d pause menu open: ", vb._choose_pose(rh) != "", " ", vb._point_soft_curl(rh) > 0.0, " (want true true)")
	vb.pause_open = false
	vb.active_hand = lh; rh.near_poke = true; rh.ray_d = Vector3.ZERO
	print("P7e fingertip at a key, no laser direction: ", vb._choose_pose(rh), " bend ", snappedf(vb._point_soft_curl(rh), 0.01), " (want point_soft 0.05)")
	rh.ray_d = Vector3(0.0, 0.5, -1.0).normalized()
	print("P7f fingertip at a key, laser up: ", vb._choose_pose(rh), " (want point_soft)")
	vb.active_hand = rh
	# (iteration 136c) only the index of the baked point moves; the poke point follows the bent tip
	var ps: Array = vb._pt_soft_build(false)
	var bend: PackedVector3Array = ((ps[0] as Array)[4] as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var pv: PackedVector3Array = (vb.pose_meshes["R_point"] as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var moved := 0
	for i in pv.size():
		if bend[i].distance_to(pv[i]) > 0.0005: moved += 1
	print("Q1 steps: ", (ps[0] as Array).size(), " (want 5)")
	print("Q2 vertices the bend moves (the index only): ", moved >= 60 and moved <= 100, " (want true; ", moved, ")")
	print("Q3 fingertip shift at full bend mm: ", snappedf(((ps[1] as Array)[4] as Vector3).length() * 1000.0, 1.0), " (want ~22)")
	var lps: Array = vb._pt_soft_build(true)
	print("Q4 the left one is the mirror: ", is_equal_approx(((lps[1] as Array)[4] as Vector3).x, -((ps[1] as Array)[4] as Vector3).x), " (want true)")
	rh.near_poke = true; vb.active_hand = rh; rh.ray_d = Vector3(0.0, -1.0, -0.2).normalized()
	rh.pose = "point"
	var t0: Vector3 = vb._hand_tip(rh)
	rh.pose = vb._choose_pose(rh)
	var t1: Vector3 = vb._hand_tip(rh)
	print("Q5 bent: the poke point moved back with the fingertip mm: ", rh.pose, " ", snappedf(t0.distance_to(t1) / vb.world_scale * 1000.0, 1.0), " (want point_soft ~20)")
	rh.near_poke = false; rh.ray_d = Vector3(0.0, 0.0, -1.0)
	vb._choose_pose(rh)
	rh.pose = "point"
	print("Q6 straight point: the poke point is the straight tip: ", vb._hand_tip(rh).is_equal_approx(t0), " (want true)")
	rh.pose = "point_soft"
	print("P8 the others are sent the plain point: ", vb._share_hand_pose_index(rh) == vb._share_pose_names().find("point"), " (want true)")
	DirAccess.remove_absolute(vb.SETTINGS_PATH)
	quit()
