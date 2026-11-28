extends SceneTree
# (iteration 116) the second-hand grip that is shown is kept (the squeeze takes it) while the hand stays near it, unless the hand is right at another.
var vb
func _initialize():
	vb = load("@MOD@").new()
	root.add_child(vb); vb.set_process(false); vb.set_physics_process(false)
	vb.fx_root = Node3D.new(); root.add_child(vb.fx_root)
	vb.origin = XROrigin3D.new(); vb.xr_cam = XRCamera3D.new(); vb.origin.add_child(vb.xr_cam); root.add_child(vb.origin)
	vb.left_hand = vb._make_hand("left", Color.BLUE)
	vb.world_scale = 1.0
	var gp := Node3D.new(); root.add_child(gp); vb.gun_prop = gp
	var lh = vb.left_hand
	var r: float = vb.GUN_OFF_R_M
	var grips := [{"n": 1, "reach": Vector3(0.0, 0.0, -0.4)}, {"n": 4, "reach": Vector3(0.0, 0.0, -0.1)}]
	vb.gun_prev_hand = null
	print("A1 nothing shown: the nearest grip: n=", grips[vb._gun_grip_pick(Vector3(0.0, 0.0, -0.39), grips, lh)]["n"], " (want 1)")
	vb.gun_prev_hand = lh; vb.gun_prev_n = 1
	var p := Vector3(0.0, 0.0, -0.4 + r * 1.5)          # moved toward grip 4, still within 2 x reach of grip 1
	print("A2 grip 1 shown, the hand drifts toward grip 4: grip 1 kept: n=", grips[vb._gun_grip_pick(p, grips, lh)]["n"], " (want 1)")
	p = Vector3(0.0, 0.0, -0.1 + r * 0.3)               # right at grip 4
	print("A3 the hand right at grip 4: n=", grips[vb._gun_grip_pick(p, grips, lh)]["n"], " (want 4)")
	p = Vector3(0.0, 0.0, -0.4 + r * 2.5)
	var gi: int = vb._gun_grip_pick(p, grips, lh)
	print("A4 far from grip 1 (2.5 x reach) and not at another: none: ", gi, " (want -1)")
	quit()
