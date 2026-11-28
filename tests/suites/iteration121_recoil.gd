extends SceneTree
# (iteration 121) recoil: none for a blank; a live shell kicks the muzzle up and the gun back, harder with one hand than with two, and settles.
var vb
var rh
var cl: Node3D
func peak(two: bool) -> Array:
	vb.gun_kick_t = -1.0
	vb.gun_sup_hand = vb.left_hand if two else null
	vb._gun_pose(rh, 0.0)
	var rest: Basis = cl.global_transform.basis.orthonormalized()
	var rest_o: Vector3 = cl.global_transform * vb.GUN_MODEL_GRIP
	vb.gun_recoil = 1.0
	var best := 0.0
	var back := 0.0
	var t := 0.0
	var settle := -1.0
	for k in 80:
		vb._gun_pose(rh, 0.01)
		t += 0.01
		var a: float = rad_to_deg(Quaternion(rest).angle_to(Quaternion(cl.global_transform.basis.orthonormalized())))
		best = maxf(best, a)
		back = maxf(back, ((cl.global_transform * vb.GUN_MODEL_GRIP) - rest_o).dot(Vector3.BACK))
		if best > 1.0 and a < 0.3 and settle < 0.0:
			settle = t
	return [best, back, settle]
func _initialize():
	vb = load("@MOD@").new()
	root.add_child(vb); vb.set_process(false); vb.set_physics_process(false)
	vb.fx_root = Node3D.new(); root.add_child(vb.fx_root)
	vb.origin = XROrigin3D.new(); vb.xr_cam = XRCamera3D.new(); vb.origin.add_child(vb.xr_cam); root.add_child(vb.origin)
	vb.xr_cam.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 1.6, 0.6))
	vb.right_hand = vb._make_hand("right", Color.RED)
	vb.left_hand = vb._make_hand("left", Color.BLUE)
	vb.world_scale = 1.0
	rh = vb.right_hand
	rh.was_active = true; vb.left_hand.was_active = true
	rh.grip.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 1.2, 0.0))
	var gm := Node3D.new(); root.add_child(gm)
	var body := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(0.1, 0.1, 1.0); body.mesh = bm; gm.add_child(body)
	vb.gun_main = gm
	cl = vb._gun_clone(); root.add_child(cl); vb.gun_prop = cl
	vb.gun_hand = rh; vb.gun_state = 2; vb.gun_banged = true
	vb.gun_sup_soft = true                     # a rider: no two-hand steering in the test
	var one: Array = peak(false)
	var two: Array = peak(true)
	print("A1 one hand: the muzzle goes up ", snappedf(one[0], 1.0), " deg (want 12-20), back ", snappedf(one[1] * 100.0, 0.5), " cm (want 3-7), settled after ", snappedf(one[2], 0.05), " s (want under 0.6)")
	print("A2 two hands: tighter: ", two[0] < one[0] * 0.5 and two[1] < one[1] * 0.6, " (want true) ", snappedf(two[0], 0.5), " deg, ", snappedf(two[1] * 100.0, 0.5), " cm, settled after ", snappedf(two[2], 0.05), " s (sooner: ", two[2] < one[2], ")")
	vb.gun_sup_hand = null
	vb.gun_kick_t = -1.0
	vb.gun_recoil = 0.0                         # what the bang sets for a blank
	vb._gun_pose(rh, 0.0)
	var rest: Basis = cl.global_transform.basis.orthonormalized()
	for k in 10:
		vb._gun_pose(rh, 0.01)
	print("A3 a blank: no recoil: ", rad_to_deg(Quaternion(rest).angle_to(Quaternion(cl.global_transform.basis.orthonormalized()))) < 0.1 and vb.gun_kick_t < 0.0, " (want true)")
	# ---- B: the second hand glides onto the gun after the squeeze (it no longer glides onto a grip before it)
	var lh = vb.left_hand
	lh.grip.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.2, 1.1, -0.3))
	lh.visual.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.2, 1.1, -0.3))
	vb.gun_sup_hand = lh
	vb.gun_sup_rel = cl.global_transform.affine_inverse() * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.2, -0.4))
	vb.gun_sup_in_from = lh.grip.global_transform.affine_inverse() * lh.visual.global_transform
	vb.gun_sup_in_k = 0.0
	vb._gun_pose(rh, 0.0)
	var on_gun: Vector3 = (cl.global_transform * vb.gun_sup_rel).origin
	var d0: float = lh.visual.global_position.distance_to(on_gun)
	vb._gun_pose(rh, vb.GUN_SUP_IN_S * 0.5)
	var d1: float = lh.visual.global_position.distance_to((cl.global_transform * vb.gun_sup_rel).origin)
	vb._gun_pose(rh, vb.GUN_SUP_IN_S)
	var d2: float = lh.visual.global_position.distance_to((cl.global_transform * vb.gun_sup_rel).origin)
	print("B1 the squeeze: the hand starts where it was drawn and glides onto the gun: ", d0 > 0.1 and d1 < d0 and d1 > 0.01 and d2 < 0.001, " (want true)")
	quit()
