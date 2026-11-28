extends SceneTree
# (iteration 85) The inverter dial: the turn follows the hand smoothly (a filter on each frame's turn, no jump from tracking noise) and ends up
# exactly as far as the hand turned it.
var vb

func _initialize():
	vb = load("@MOD@").new()
	root.add_child(vb); vb.set_process(false); vb.set_physics_process(false)
	vb.fx_root = Node3D.new(); root.add_child(vb.fx_root)
	vb.origin = XROrigin3D.new(); vb.xr_cam = XRCamera3D.new(); vb.origin.add_child(vb.xr_cam); root.add_child(vb.origin)
	vb.left_hand = vb._make_hand("left", Color.BLUE)
	vb.right_hand = vb._make_hand("right", Color.RED)
	vb._make_dot()
	vb._make_pause()
	vb._load_hand_resources()
	vb._rebuild_hand_visuals()
	vb.world_scale = 1.0
	vb.xr_cam.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 1.5, 0.0))
	var lh = vb.left_hand
	var rh = vb.right_hand
	lh.was_active = true
	rh.was_active = true
	rh.grip.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.3, 1.2, -0.3))
	lh.grip.global_transform = Transform3D(Basis.IDENTITY, Vector3(-0.3, 1.2, -0.3))
	vb.grip_size_match = true
	var scene := Node3D.new(); scene.name = "mp_main"; root.add_child(scene)
	vb.cur_scene = scene
	var bait := Node3D.new(); bait.name = "VRBootBeacon"; vb.fx_root.add_child(bait)
	vb.blackout = MeshInstance3D.new(); vb.fx_root.add_child(vb.blackout)
	vb.vignette = MeshInstance3D.new(); vb.fx_root.add_child(vb.vignette)
	var par := Node3D.new(); par.name = "inverter"; scene.add_child(par)
	var dial := MeshInstance3D.new(); dial.name = "inverter dial"
	var bm := BoxMesh.new(); bm.size = Vector3(0.03, 0.01, 0.03); dial.mesh = bm
	par.add_child(dial); dial.position = Vector3(0.0, 0.0, 0.0)
	vb.item_loc = AABB(Vector3(-0.06, -0.015, -0.04), Vector3(0.12, 0.03, 0.08))
	lh.was_active = true
	lh.grip_sq = false
	var axis := Vector3.UP
	var al: Vector3 = vb.INV_PINCH_AT
	al.x = -al.x                                  # the left hand turns the dial
	al = al.normalized()
	# the left hand (h2) turns the dial; the right hand holds it (hh)
	lh.grip.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 0.05, 0.04))
	vb._rit_inv_tick(rh, par, 0.011)
	lh.grip_sq = true
	vb._rit_inv_tick(rh, par, 0.011)
	print("Y1 the dial is taken: hand=", vb.inv_hand == lh, " (want true)")
	# turn the hand about the dial's axis by 0.6 rad in 40 frames, with noise on every frame
	var rng := RandomNumberGenerator.new(); rng.seed = 7
	var total := 0.0
	var want := 0.6
	var series: Array = []
	var prev_angle: float = vb.inv_angle
	var raw_jumps := 0.0
	var n := 40
	var pos := Vector3(0.0, 0.05, 0.04)
	for i in n:
		var step := want / float(n) + rng.randf_range(-0.04, 0.04)
		total += step
		raw_jumps = maxf(raw_jumps, absf(step - want / float(n)))
		var b := Basis(al, total)              # (87) the turn is about the hand's own palm -> pinch axis
		lh.grip.global_transform = Transform3D(b, pos)
		vb._rit_inv_tick(rh, par, 0.011)
		series.append(vb.inv_angle)
	# the hand stops: the dial settles to what the hand turned
	for i in 40:
		vb._rit_inv_tick(rh, par, 0.011)
		series.append(vb.inv_angle)
	var worst := 0.0
	for i in range(2, series.size()):
		var d2 := float(series[i]) - 2.0 * float(series[i - 1]) + float(series[i - 2])
		worst = maxf(worst, absf(d2))
	print("Y2 the dial ends about as far as the hand turned it, times the gain (within 12 %): ", absf(absf(vb.inv_angle) - absf(total) * vb.INV_GAIN) < 0.12 * absf(total) * vb.INV_GAIN, " (want true)")
	print("Y3 the dial's frame-to-frame jerk is below the noise: ", worst < raw_jumps * 1.2, " (want true)")
	var a_before: float = vb.inv_angle
	var bg := Basis(al, total + 0.9)
	lh.grip.global_transform = Transform3D(bg, pos)
	vb._rit_inv_tick(rh, par, 0.011)
	print("Y4 one tracking glitch (0.9 rad in one frame) moves the dial by at most 0.3 rad: ", absf(vb.inv_angle - a_before) <= 0.3 + 0.0001, " (want true)")
	quit()
