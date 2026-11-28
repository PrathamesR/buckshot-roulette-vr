extends SceneTree
# (iteration 118) after the bang the game's movement of its gun body (the eject tips it sideways) is not copied: the body stays in the hand, the
# pump still moves relative to it.
var vb
func _initialize():
	vb = load("@MOD@").new()
	root.add_child(vb); vb.set_process(false); vb.set_physics_process(false)
	vb.fx_root = Node3D.new(); root.add_child(vb.fx_root)
	vb.origin = XROrigin3D.new(); vb.xr_cam = XRCamera3D.new(); vb.origin.add_child(vb.xr_cam); root.add_child(vb.origin)
	vb.xr_cam.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 1.6, 0.5))
	vb.right_hand = vb._make_hand("right", Color.RED)
	vb.left_hand = vb._make_hand("left", Color.BLUE)
	vb.world_scale = 1.0
	var rh = vb.right_hand
	rh.was_active = true
	rh.grip.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 1.2, 0.0))
	var gm := Node3D.new(); root.add_child(gm)
	var body := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(0.1, 0.1, 1.0); body.mesh = bm; body.name = "body"; gm.add_child(body)
	var pump := MeshInstance3D.new(); var pm := BoxMesh.new(); pm.size = Vector3(0.05, 0.05, 0.1); pump.mesh = pm; pump.name = "pump"; gm.add_child(pump)
	vb.gun_main = gm
	var cl: Node3D = vb._gun_clone()
	root.add_child(cl)
	vb.gun_prop = cl
	print("A1 the body is the biggest part: ", vb.gun_body_i == 0, " (want true)")
	vb.gun_hand = rh; vb.gun_state = 2; vb.gun_banged = true
	body.position = Vector3(0.1, 0.0, 0.0); body.rotation.z = 0.4      # the game tips its gun to the side
	pump.position = Vector3(0.1, 0.0, 0.05); pump.rotation.z = 0.4    # ...the pump with it, and slid 5 cm along
	vb._gun_pose(rh, 0.016)
	var cb: MeshInstance3D = vb.gun_pairs[0][1]
	var cp: MeshInstance3D = vb.gun_pairs[1][1]
	print("A2 (124) the copy's body is drawn as the game has it (118 held it still, which put a gun taken mid-settle 3 cm off the hand): ", cb.transform.origin.is_equal_approx(Vector3(0.1, 0.0, 0.0)), " (want true)")
	print("A3 the pump as the game has it: ", cp.transform.origin.is_equal_approx(Vector3(0.1, 0.0, 0.05)), " (want true)")
	print("A4 the trace number says the game moved the body: ", vb.gun_body_off > 1.0, " (want true)")
	quit()
