extends SceneTree
# (iteration 138) the flip's middle finger straighter; nothing else of the hand moves
func _initialize():
	var vb = load("@MOD@").new()
	root.add_child(vb); vb.set_process(false); vb.set_physics_process(false)
	vb._load_hand_resources()
	var baked: ArrayMesh = load("@MOD@".get_base_dir() + "/assets/hands/R_flip.res")
	var bv: PackedVector3Array = baked.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var nv: PackedVector3Array = (vb.pose_meshes["R_flip"] as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var moved := 0
	var far := 0.0
	for i in bv.size():
		var d := bv[i].distance_to(nv[i])
		if d > 0.0005: moved += 1
		far = maxf(far, d)
	print("F1 vertices moved (the middle finger only): ", moved >= 50 and moved <= 110, " (want true; ", moved, ")")
	print("F2 the fingertip rose by mm: ", snappedf(far * 1000.0, 1.0), " (want ~34)")
	var q = vb._rig_pose_q(["Middle", "Middle", 0.0, {"middle": ["Middle", "Straight", vb.FLIP_MIDDLE_STRAIGHT]}], [])
	var p := []
	for b in vb.RIG_DIGITS["middle"]: p.append(vb._rig_bone_grip(q, b))
	print("F3 middle finger bends (deg): ", snappedf(rad_to_deg((p[1]-p[0]).angle_to(p[2]-p[1])), 1.0), " ", snappedf(rad_to_deg((p[2]-p[1]).angle_to(p[3]-p[2])), 1.0), " (want 16 9; was 31 16)")
	var lv: PackedVector3Array = (vb.pose_meshes["L_flip"] as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	print("F4 the left hand is its mirror: ", lv[7].is_equal_approx(Vector3(-nv[7].x, nv[7].y, nv[7].z)), " (want true)")
	quit()
