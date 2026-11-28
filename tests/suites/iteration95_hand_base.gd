extends SceneTree
# (iteration 95) The hand sat ahead of the controller: the baked hand's fist and palm centre lie ahead of its grip point, so every hand is moved back by a fixed amount
# and the hand room's value is added on top. Checks the amount against the baked meshes, the direction, and that it is the same for both hands.
var vb
func _initialize():
	vb = load("@MOD@").new()
	root.add_child(vb); vb.set_process(false); vb.set_physics_process(false)
	vb.fx_root = Node3D.new(); root.add_child(vb.fx_root)
	vb.origin = XROrigin3D.new(); vb.xr_cam = XRCamera3D.new(); vb.origin.add_child(vb.xr_cam); root.add_child(vb.origin)
	vb.left_hand = vb._make_hand("left", Color.BLUE)
	vb.right_hand = vb._make_hand("right", Color.RED)
	vb._make_dot()
	vb.world_scale = 1.0
	vb._load_hand_resources()
	print("B1 the baked hand meshes are found: ", not vb.pose_meshes.is_empty(), " (want true)")
	# where the fist's middle is, in the grip frame: the vertex centroid and the area-weighted centroid of the triangles
	var m: ArrayMesh = vb.pose_meshes["R_fist"]
	var arr := m.surface_get_arrays(0)
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var vsum := Vector3.ZERO
	for v in vs:
		vsum += v
	var vc: Vector3 = vsum / float(vs.size())
	var asum := Vector3.ZERO
	var atot := 0.0
	var i := 0
	while i < ix.size():
		var a := vs[ix[i]]; var b := vs[ix[i + 1]]; var c := vs[ix[i + 2]]
		var ar := 0.5 * (b - a).cross(c - a).length()
		asum += ar * (a + b + c) / 3.0
		atot += ar
		i += 3
	var ac: Vector3 = asum / atot
	var back_m: float = vb.HAND_BASE_BACK_MM * 0.001
	print("B2 the fist's middle was ahead of the grip point (vertices ", snappedf(vc.z * 1000.0, 1.0), " mm, surface ", snappedf(ac.z * 1000.0, 1.0), " mm; -z is forward): ", vc.z < -0.015 and ac.z < -0.015, " (want true)")
	print("B3 moved back by the fixed amount the middle lands on the grip point: vertices ", snappedf((vc.z + back_m) * 1000.0, 1.0), " mm, surface ", snappedf((ac.z + back_m) * 1000.0, 1.0), " mm, both within 3 mm: ", absf(vc.z + back_m) < 0.003 and absf(ac.z + back_m) < 0.003, " (want true)")
	# the controllers, at the real scale and turned
	var r0 := Transform3D(Basis(Vector3.UP, deg_to_rad(30)), Vector3(0.3, 1.2, -0.3))
	var l0 := Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-20)), Vector3(-0.3, 1.1, -0.2))
	vb.right_hand.grip.transform = r0
	vb.left_hand.grip.transform = l0
	vb.hand_off = Vector3.ZERO
	vb._hand_off_apply()
	var fwd_r: Vector3 = -r0.basis.z
	var fwd_l: Vector3 = -l0.basis.z
	var dr: Vector3 = vb.right_hand.grip.transform.origin - r0.origin
	var dl: Vector3 = vb.left_hand.grip.transform.origin - l0.origin
	print("B4 both hands move back along their own forward by the fixed amount: right ", snappedf(-dr.dot(fwd_r) * 1000.0, 0.1), " mm (want ", vb.HAND_BASE_BACK_MM, "), left ", snappedf(-dl.dot(fwd_l) * 1000.0, 0.1), " mm (want ", vb.HAND_BASE_BACK_MM, "), no sideways or up drift: ", absf(dr.length() - back_m) < 0.00001 and absf(dl.length() - back_m) < 0.00001, " (want true)")
	# the hand room's value is added on top (+ is forward, so +4 mm leaves 4 mm less moved back)
	vb.hand_off = Vector3(0.0, 0.0, 4.0)
	vb.right_hand.grip.transform = r0
	vb._hand_off_apply()
	var d2: Vector3 = vb.right_hand.grip.transform.origin - r0.origin
	print("B5 hand room +4 mm on top: moved back ", snappedf(-d2.dot(fwd_r) * 1000.0, 0.1), " mm (want ", vb.HAND_BASE_BACK_MM - 4.0, ")")
	vb.hand_off = Vector3(0.0, 0.0, -6.0)
	vb.right_hand.grip.transform = r0
	vb._hand_off_apply()
	var d3: Vector3 = vb.right_hand.grip.transform.origin - r0.origin
	print("B6 hand room -6 mm on top: moved back ", snappedf(-d3.dot(fwd_r) * 1000.0, 0.1), " mm (want ", vb.HAND_BASE_BACK_MM + 6.0, ")")
	# the world scale carries over (a scaled world: the hand and its move scale together)
	vb.world_scale = 2.0
	vb.hand_off = Vector3.ZERO
	vb.right_hand.grip.transform = r0
	vb._hand_off_apply()
	var d4: Vector3 = vb.right_hand.grip.transform.origin - r0.origin
	print("B7 world scale 2: moved back twice as far: ", snappedf(d4.length() * 1000.0, 0.1), " mm (want ", vb.HAND_BASE_BACK_MM * 2.0, ")")
	# the hand's visual and everything on the grip frame travel with it: the visual is a child of the grip, its own place is unchanged
	print("B8 the hand's visual stays at the grip frame's origin (it is carried by the grip frame): ", vb.right_hand.visual.get_parent() == vb.right_hand.grip and vb.right_hand.visual.position.is_zero_approx(), " (want true)")
	quit()
