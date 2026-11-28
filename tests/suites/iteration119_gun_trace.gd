extends SceneTree
# (iteration 119) the shot trace measures the gun against its controller since the trigger and the head's turn.
var vb
func _initialize():
	vb = load("@MOD@").new()
	root.add_child(vb); vb.set_process(false); vb.set_physics_process(false)
	vb.fx_root = Node3D.new(); root.add_child(vb.fx_root)
	vb.origin = XROrigin3D.new(); vb.xr_cam = XRCamera3D.new(); vb.origin.add_child(vb.xr_cam); root.add_child(vb.origin)
	vb.right_hand = vb._make_hand("right", Color.RED)
	vb.world_scale = 1.0
	var rh = vb.right_hand
	var gp := Node3D.new(); root.add_child(gp); vb.gun_prop = gp
	rh.grip.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 1.0, 0.0))
	gp.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 1.0, -0.3))
	vb.gun_state = 2
	vb._gun_trace(rh)
	print("A1 at the trigger: turned ", snappedf(vb.gun_tr_turn_now, 0.1), " moved ", snappedf(vb.gun_tr_off_now, 0.1), " (want 0 0)")
	gp.global_transform = Transform3D(Basis(Vector3.UP, deg_to_rad(20.0)), Vector3(0.05, 1.0, -0.3))
	vb.xr_cam.rotation.y = deg_to_rad(30.0)
	vb._gun_trace(rh)
	print("A2 the gun turned 20 deg and moved 5 cm in the hand: ", snappedf(vb.gun_tr_turn_now, 0.1), " ", snappedf(vb.gun_tr_off_now, 0.1), "; head ", snappedf(vb.gun_tr_head_now, 0.1), " (want 20 5; 30)")
	rh.grip.global_transform = Transform3D(Basis(Vector3.UP, deg_to_rad(20.0)), Vector3(0.05, 1.0, 0.0)) * Transform3D(Basis.IDENTITY, Vector3.ZERO)
	gp.global_transform = rh.grip.global_transform * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -0.3))
	vb._gun_trace(rh)
	print("A3 the hand turned with the gun: nothing in the hand: ", snappedf(vb.gun_tr_turn_now, 0.1), " ", snappedf(vb.gun_tr_off_now, 0.1), " (want 0 0), max kept: ", snappedf(vb.gun_tr_turn, 0.1), " (want 20)")
	vb.gun_state = 0
	vb._gun_trace(rh)
	print("A4 next shot starts fresh: ", vb.gun_tr_ms_first, " (want true)")
	quit()
