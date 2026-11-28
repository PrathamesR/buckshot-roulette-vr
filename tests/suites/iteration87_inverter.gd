extends SceneTree
# (iteration 87) The inverter dial turns with the grip OR the trigger of the turning hand, and follows the controller's turn about the hand's own
# palm -> pinch axis (the axis the shown hand has on the dial), whatever way the arm is held.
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
	var axis := Vector3.UP
	var al: Vector3 = vb.INV_PINCH_AT
	al.x = -al.x                                  # the left hand turns the dial
	al = al.normalized()
	var pos := Vector3(0.0, 0.05, 0.04)
	var reach_t := Vector3(0.0, 0.03, 0.0)
	var put = func(b: Basis):                         # the controller turned, its reach point kept on the dial
		lh.grip.global_transform = Transform3D(b, reach_t - b * Vector3(0.0, 0.0, -0.05))
	var step = func(n: int):
		for i in n:
			vb._rit_inv_tick(rh, par, 0.011)
	# Z1: the trigger alone takes the dial and turns it
	lh.grip_sq = false; lh.trigger_down = false
	lh.grip.global_transform = Transform3D(Basis.IDENTITY, pos)
	step.call(2)
	lh.trigger_down = true
	step.call(2)
	var taken: bool = vb.inv_hand == lh
	var b0 := Basis.IDENTITY
	var th := 0.0
	for i in 20:
		th += 0.02
		lh.grip.global_transform = Transform3D(Basis(al, th), pos)
		step.call(1)
	step.call(30)
	print("Z1 the trigger alone (no grip): dial taken=", taken, " (want true), turned ", snappedf(absf(vb.inv_angle), 0.01), " rad for a 0.4 rad twist (want ", snappedf(0.4 * vb.INV_GAIN, 0.01), ")")
	# let go
	lh.trigger_down = false
	step.call(3)
	print("Z2 trigger let go: the dial is let go=", vb.inv_hand == null, " (want true)")
	# Z3: an odd arm: the hand turned about its OWN palm -> pinch axis counts in full, wherever that axis points in the world
	var odd := Basis(Vector3(1.0, 1.0, 0.3).normalized(), 1.2)
	lh.grip_sq = false
	put.call(odd)
	step.call(3)
	lh.grip_sq = true
	step.call(2)
	var taken2: bool = vb.inv_hand == lh
	step.call(25)                                    # the shown hand has glided onto the dial
	var v0: Basis = lh.visual.global_transform.basis.orthonormalized()
	var a0: float = vb.inv_angle
	var phi := 0.0
	for i in 20:
		phi += 0.015
		put.call(odd * Basis(al, phi))
		step.call(1)
	step.call(30)
	var turned: float = vb.inv_angle - a0
	var v1: Basis = lh.visual.global_transform.basis.orthonormalized()
	var rel_q: Quaternion = (v0.inverse() * v1).get_rotation_quaternion()
	var rel_ang: float = rel_q.get_angle()
	var rel_ax: Vector3 = rel_q.get_axis() if rel_ang > 0.001 else Vector3.ZERO
	print("Z3 an odd arm: dial taken=", taken2, " (want true), twist 0.3 rad about the hand's own axis turns the dial ", snappedf(absf(turned), 0.01), " (want ", snappedf(0.3 * vb.INV_GAIN, 0.01), ")")
	print("Z4 the shown hand turns the same way as the dial (about its own palm -> pinch axis): angle ", snappedf(rel_ang, 0.01), " (want ", snappedf(absf(turned), 0.01), "), axis along it=", absf(rel_ax.dot(al)) > 0.97, " (want true)")
	# Z5: a twist about some other axis of the hand turns the dial only by its share along the palm -> pinch axis
	var sideways := Vector3(1.0, 0.0, 0.0)
	var a1: float = vb.inv_angle
	var base := odd * Basis(al, phi)
	var ps := 0.0
	for i in 20:
		ps += 0.015
		put.call(base * Basis(sideways, ps))
		step.call(1)
	step.call(30)
	var share: float = absf(sideways.dot(al)) * 0.3 * vb.INV_GAIN
	print("Z5 a twist about the hand's x axis turns the dial only by its share along the pinch axis: ", snappedf(absf(vb.inv_angle - a1), 0.01), " (want about ", snappedf(share, 0.01), ")")
	quit()
