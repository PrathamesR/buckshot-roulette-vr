extends SceneTree
# (iteration 73) the baked hand meshes (assets/hands/R_*.res): loaded, the left hand their mirror image, right way round and in
# the controller's grip frame (real metres, -Z fingers forward, +Y thumb up, palm to -X for the right hand), the poke point on the
# index fingertip of "point", and the hand shapes put on the controllers.
var vb
func vol(m: Mesh) -> float:
	var a: Array = m.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var s := 0.0
	var t := 0
	while t + 2 < ix.size():
		s += v[ix[t]].dot(v[ix[t + 1]].cross(v[ix[t + 2]])) / 6.0
		t += 3
	return s
func _initialize():
	vb = load("@MOD@").new()
	root.add_child(vb); vb.set_process(false); vb.set_physics_process(false)
	vb.fx_root = Node3D.new(); root.add_child(vb.fx_root)
	vb.origin = XROrigin3D.new(); root.add_child(vb.origin)
	vb.left_hand = vb._make_hand("left", Color.BLUE)
	vb.right_hand = vb._make_hand("right", Color.RED)
	vb._load_hand_resources()
	var nitem := 0
	for n in vb.ITEM_SHAPES:
		if vb.pose_meshes.has("R_" + str(n)) and vb.pose_meshes.has("L_" + str(n)):
			nitem += 1
	print("P1 meshes: ", vb.pose_meshes.size() == 2 * (vb.POSES.size() + nitem), " (want true) for ", vb.POSES.size(), " shapes (want 12) and ", nitem, " of ", vb.ITEM_SHAPES.size(), " item shapes (want all)")
	var ro: Mesh = vb.pose_meshes["R_open"]
	var lo: Mesh = vb.pose_meshes["L_open"]
	var rb := ro.get_aabb()
	var lb := lo.get_aabb()
	print("P2 open hand box (m): x ", snappedf(rb.position.x, 0.01), "..", snappedf(rb.end.x, 0.01), " y ", snappedf(rb.position.y, 0.01), "..", snappedf(rb.end.y, 0.01),
		" z ", snappedf(rb.position.z, 0.01), "..", snappedf(rb.end.z, 0.01))
	print("P3 left = mirror of right: x ", snappedf(lb.position.x, 0.01), "..", snappedf(lb.end.x, 0.01), " (want ", snappedf(-rb.end.x, 0.01), "..", snappedf(-rb.position.x, 0.01), ") y,z same: ",
		is_equal_approx(lb.position.y, rb.position.y) and is_equal_approx(lb.end.z, rb.end.z))
	var okv := true
	var okn := true
	var okout := true
	var worst := 0.0
	var tris := 0
	for k in vb.pose_meshes:
		var m: Mesh = vb.pose_meshes[k]
		var a: Array = m.surface_get_arrays(0)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		tris = (a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
		okv = okv and vol(m) < 0.0
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var agree := 0
		var t := 0
		while t + 2 < ix.size():              # the game draws clockwise triangles as front: their normal is cross(c - a, b - a)
			var fn := (v[ix[t + 2]] - v[ix[t]]).cross(v[ix[t + 1]] - v[ix[t]]).normalized()
			for j in 3:
				if n[ix[t + j]].dot(fn) > 0.0:
					agree += 1
			t += 3
		okout = okout and float(agree) / float(ix.size()) > 0.9
		for i in v.size():
			worst = maxf(worst, v[i].length())
			if absf(n[i].length() - 1.0) > 0.01:
				okn = false
	print("P4 every shape: clockwise outward triangles (as the game draws them) ", okv, " (want true), vertex normals agree with the triangles ", okout, " (want true), unit normals ", okn, " (want true), furthest point ", snappedf(worst, 0.01), " m (want < 0.25), triangles ", tris)
	var pm: Mesh = vb.pose_meshes["R_point"]
	var pv: PackedVector3Array = (pm.surface_get_arrays(0) as Array)[Mesh.ARRAY_VERTEX]
	var tip := pv[0]
	for p in pv:
		if p.z < tip.z:
			tip = p
	print("P5 the poke point is on the pointing fingertip: ", snappedf(tip.distance_to(vb.TIP_RIGHT), 0.001), " m away (want < 0.015); left hand's is mirrored: ", vb.left_hand.tip_local.x == -vb.TIP_RIGHT.x)
	vb._rebuild_hand_visuals()
	for hh in [vb.right_hand, vb.left_hand]:
		var shown := 0
		for k in hh.poses:
			if (hh.poses[k] as MeshInstance3D).visible:
				shown += 1
		print("P6 ", hh.side, " hand: ", hh.poses.size() == vb.POSES.size() + nitem + 6, " shapes all there (want true), ", shown, " shown (want 1: ", hh.pose, "), placeholder box hidden ", not hh.box_root.visible, " (want true)")
	var rh = vb.right_hand
	print("P7 resting hand shape: ", vb._choose_pose(rh), " (want relaxed)")
	rh.holding = true
	print("P8 hand closed on an item: ", vb._choose_pose(rh), " (want fist)")
	rh.holding = false
	print("P9 fist shape: the fingertips are curled in (index tip z ", snappedf(((vb.pose_meshes["R_fist"] as Mesh).get_aabb()).position.z, 0.01), " vs open ", snappedf(rb.position.z, 0.01), "): ",
		(vb.pose_meshes["R_fist"] as Mesh).get_aabb().position.z > rb.position.z + 0.02)
	quit()
