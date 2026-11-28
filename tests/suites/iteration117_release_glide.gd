extends SceneTree
# (iteration 117) a hand that stops being drawn on the gun glides back to its controller over HAND_BACK_S instead of jumping.
var vb
func _initialize():
	vb = load("@MOD@").new()
	root.add_child(vb); vb.set_process(false); vb.set_physics_process(false)
	vb.fx_root = Node3D.new(); root.add_child(vb.fx_root)
	vb.origin = XROrigin3D.new(); vb.xr_cam = XRCamera3D.new(); vb.origin.add_child(vb.xr_cam); root.add_child(vb.origin)
	vb.left_hand = vb._make_hand("left", Color.BLUE)
	vb.world_scale = 1.0
	var lh = vb.left_hand
	lh.grip.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 1.0, 0.0))
	vb.hand_role_prev["left"] = true                        # it was on the gun last frame
	lh.visual.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.3, 1.0, 0.0))   # drawn 30 cm off, on the gun
	vb._hand_home(lh, true, [], 0.0)
	print("A1 the first frame after letting go: still where it was: ", lh.visual.global_position.distance_to(Vector3(0.3, 1.0, 0.0)) < 0.001, " (want true)")
	vb._hand_home(lh, true, [], vb.HAND_BACK_S * 0.5)
	var mid: float = lh.visual.global_position.x
	print("A2 half way through: between: ", mid > 0.01 and mid < 0.29, " (want true)")
	vb._hand_home(lh, true, [], vb.HAND_BACK_S)
	print("A3 at the end: on the controller: ", lh.visual.global_position.distance_to(Vector3(0.0, 1.0, 0.0)) < 0.001, " glide over: ", not vb.hand_back.has("left"), " (want true true)")
	vb.hand_role_prev["left"] = true
	lh.visual.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.3, 1.0, 0.0))
	lh.holding = true
	vb._hand_home(lh, true, [], 0.0)
	print("A4 a hand that takes something else at once does not glide: ", not vb.hand_back.has("left"), " (want true)")
	quit()
