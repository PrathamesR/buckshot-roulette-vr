extends SceneTree
# (iteration 120) from the trigger to the put-down the gun keeps the angle it had in the hand: the second hand (pump / barrel / latched) coming or going
# does not turn it; taken on after a blank it eases back to the hand's own aim.
var vb
func _initialize():
	vb = load("@MOD@").new()
	root.add_child(vb); vb.set_process(false); vb.set_physics_process(false)
	vb.fx_root = Node3D.new(); root.add_child(vb.fx_root)
	vb.origin = XROrigin3D.new(); vb.xr_cam = XRCamera3D.new(); vb.origin.add_child(vb.xr_cam); root.add_child(vb.origin)
	vb.xr_cam.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 1.6, 0.6))
	vb.right_hand = vb._make_hand("right", Color.RED)
	vb.left_hand = vb._make_hand("left", Color.BLUE)
	vb.world_scale = 1.0
	var rh = vb.right_hand
	var lh = vb.left_hand
	rh.was_active = true; lh.was_active = true
	rh.grip.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 1.2, 0.0))
	var gm := Node3D.new(); root.add_child(gm)
	var body := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(0.1, 0.1, 1.0); body.mesh = bm; gm.add_child(body)
	vb.gun_main = gm
	var cl: Node3D = vb._gun_clone(); root.add_child(cl); vb.gun_prop = cl
	vb.gun_hand = rh; rh.holding = true
	vb.gun_state = 1
	# the left hand on the pump steers it (two-hand aim)
	vb.rit_hand = lh
	lh.grip.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 1.2, -0.4))
	for k in 20:
		vb._gun_pose(rh, 0.05)
	lh.grip.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.12, 1.25, -0.4))     # turned to the side
	for k in 20:
		vb._gun_pose(rh, 0.05)
	var before: Basis = cl.global_transform.basis.orthonormalized()
	print("A1 two-hand aim on before the trigger: ", vb.gun_sup_w > 0.9, " (want true)")
	# the trigger: the pump hand is dropped, the shot begins
	vb.gun_state = 2
	vb.rit_hand = null
	vb._gun_pose(rh, 0.016)
	var after: Basis = cl.global_transform.basis.orthonormalized()
	var turn: float = rad_to_deg(Quaternion(before).angle_to(Quaternion(after)))
	print("A2 the shot begins and the pump hand is gone: the gun did not turn: ", turn < 0.5, " (want true) ", snappedf(turn, 0.1), " deg")
	for k in 20:
		vb._gun_pose(rh, 0.05)
	print("A3 a second later still the same: ", rad_to_deg(Quaternion(before).angle_to(Quaternion(cl.global_transform.basis.orthonormalized()))) < 0.5, " (want true)")
	vb.gun_state = 4
	vb._gun_pose(rh, 0.05)
	print("A4 carried to the table (4): the same: ", rad_to_deg(Quaternion(before).angle_to(Quaternion(cl.global_transform.basis.orthonormalized()))) < 0.5, " (want true)")
	vb.gun_state = 1                                  # held on after a blank
	vb._gun_pose(rh, 0.05)
	var t1: float = rad_to_deg(Quaternion(before).angle_to(Quaternion(cl.global_transform.basis.orthonormalized())))
	for k in 20:
		vb._gun_pose(rh, 0.05)
	var t2: float = rad_to_deg(Quaternion(before).angle_to(Quaternion(cl.global_transform.basis.orthonormalized())))
	print("A5 held on: eases back (small first step, then the hand's own aim): ", t1 < t2 * 0.5 and t2 > 3.0, " (want true) ", snappedf(t1, 0.1), " -> ", snappedf(t2, 0.1))
	vb.gun_state = 0
	vb._gun_take(rh, false, true)
	print("A6 a new pick-up starts without a kept angle: ", not vb.gun_lock_on and vb.gun_lock_k == 0.0, " (want true)")
	quit()
