extends SceneTree
# (iteration 105) Finger tracking (47_fingers.gd): the reader (a hidden skeleton with the engine's joint names that the engine's OpenXRHand node fills; here the
# tests write the bones themselves), the curls read from it, when the data is trusted (debounce, stale, the controller's squeeze against the finger data),
# the shape choice, the skinned hand (the left one a mirror of the right: its vertices through the skin match the grip tuner's own CPU skinning), the settings
# switch. (The packet with the curls is tested in iteration101_pose_share.gd, P12.)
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
	vb.fing_make_nodes = false
	vb.xr_cam.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 1.5, 0.0))
	var rh = vb.right_hand
	var lh = vb.left_hand
	rh.grip.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.2, 1.0, -0.4))
	# F1 the reader: the engine's joint names (Palm_R ... Little_Tip_R; _L for the left hand), the hand rig's hierarchy, every bone armed with the sentinel
	var rd: Dictionary = vb._fing_reader("right")
	var rl: Dictionary = vb._fing_reader("left")
	var sk: Skeleton3D = rd["skel"]
	var skl: Skeleton3D = rl["skel"]
	var armed := true
	var same_par := true
	for i in sk.get_bone_count():
		armed = armed and sk.get_bone_pose_rotation(i).is_equal_approx(vb.FING_SENTINEL)
		same_par = same_par and sk.get_bone_parent(i) == vb.rig_par[i]
	var tdeg := []
	var plausible := true
	for t in vb.fing_travel:
		tdeg.append(roundi(rad_to_deg(t)))
		plausible = plausible and rad_to_deg(t) > 100.0 and rad_to_deg(t) < 330.0
	print("F1 reader skeleton: ", sk.get_bone_count(), " bones (want 26), names like the engine's: ", sk.find_bone("Palm_R") >= 0, sk.find_bone("Little_Tip_R") >= 0, sk.find_bone("Index_Intermediate_R") >= 0, " left: ", skl.find_bone("Wrist_L") >= 0, skl.find_bone("Thumb_Metacarpal_L") >= 0, skl.find_bone("Wrist_R") < 0, " (want true x6), the rig's hierarchy=", same_par, " armed=", armed, " (want true x2); the rig's own travel from flat to fist (degrees, thumb ... little finger) ", tdeg, " plausible=", plausible)
	# F2 curls: nothing written = no data; only the identity written = no data (a real hand is never exactly flat); a flat hand with a little noise = flat; one finger curled;
	# half; more than the rig's fist (1)
	var fill := func(r: Dictionary, fr: Array) -> void:
		var s: Skeleton3D = r["skel"]
		var idx: Array = r["idx"]
		for di in 5:
			var n: int = (idx[di] as Array).size()
			for bi in idx[di]:
				s.set_bone_pose_rotation(int(bi), Quaternion(Vector3.RIGHT, float(vb.fing_travel[di]) * float(fr[di]) / float(n)))
	var c0: Array = vb._fing_poll(rd)
	fill.call(rd, [0.0, 0.0, 0.0, 0.0, 0.0])
	var c1: Array = vb._fing_poll(rd)
	fill.call(rd, [0.01, 0.01, 0.01, 0.01, 0.01])
	var c2: Array = vb._fing_poll(rd)
	fill.call(rd, [0.0, 1.0, 0.0, 0.0, 0.0])
	var c3: Array = vb._fing_poll(rd)
	fill.call(rd, [0.5, 0.5, 0.5, 0.5, 0.5])
	var c4: Array = vb._fing_poll(rd)
	fill.call(rd, [1.3, 1.3, 1.3, 1.3, 1.3])
	var c5: Array = vb._fing_poll(rd)
	var c6: Array = vb._fing_poll(rd)
	var sn := func(a: Array) -> Array: return a.map(func(x): return snappedf(float(x), 0.01))
	print("F2 curls: nothing written=", c0.is_empty(), " only the identity=", c1.is_empty(), " (want true x2); a little noise=", sn.call(c2), " index finger only=", sn.call(c3), " half=", sn.call(c4), " beyond a fist=", sn.call(c5), "; read once (armed again)=", c6.is_empty(), " (want true)")
	# F3 trusted after 0.5 s of data, gone 0.4 s after it stops, trusted again after 0.5 s
	vb.fing_on = true
	vb.t_alive = 10.0
	var on_at := 0
	for i in 12:
		vb.t_alive += 0.1
		fill.call(rd, [0.0, 1.0, 0.2, 0.0, 0.0])
		vb._fingers_update(rh, 0.1)
		if vb._fingers_shown(rh) and on_at == 0:
			on_at = i + 1
	var shown_now: bool = vb._fingers_shown(rh)
	var left_not: bool = not vb._fingers_shown(lh)
	var off_at := 0
	for i in 6:
		vb.t_alive += 0.15
		vb._fingers_update(rh, 0.15)
		if not vb._fingers_shown(rh) and off_at == 0:
			off_at = i + 1
	var back_at := 0
	for i in 12:
		vb.t_alive += 0.1
		fill.call(rd, [0.0, 1.0, 0.2, 0.0, 0.0])
		vb._fingers_update(rh, 0.1)
		if vb._fingers_shown(rh) and back_at == 0:
			back_at = i + 1
	print("F3 finger data: trusted from frame ", on_at, " (want 6: 0.5 s), shown=", shown_now, ", the other hand (no data) not=", left_not, " (want true x2); data stops: gone at frame ", off_at, " (want 3: 0.45 s > 0.4 s); data again: trusted from frame ", back_at, " (want 6)")
	# F4 the controller's squeeze against the data: grip squeezed while the tracked middle finger is open for 0.6 s = not this hand's data: off for 10 s
	var curls_now: Array = vb._fing_curls(rh)
	vb.fing_ctl_test = Vector2(1.0, 0.0)
	var bad_at := 0
	for i in 12:
		vb.t_alive += 0.1
		fill.call(rd, [0.0, 1.0, 0.0, 0.0, 0.0])
		vb._fingers_update(rh, 0.1)
		if not vb._fingers_shown(rh) and bad_at == 0:
			bad_at = i + 1
	vb.fing_ctl_test = Vector2(0.0, 0.0)
	var still_off := true
	for i in 90:
		vb.t_alive += 0.1
		fill.call(rd, [0.0, 1.0, 0.0, 0.0, 0.0])
		vb._fingers_update(rh, 0.1)
		still_off = still_off and not vb._fingers_shown(rh)
	var again := false
	for i in 30:
		vb.t_alive += 0.1
		fill.call(rd, [0.0, 1.0, 0.0, 0.0, 0.0])
		vb._fingers_update(rh, 0.1)
		again = again or vb._fingers_shown(rh)
	# a squeezed grip with a closed middle finger is fine
	vb.fing_ctl_test = Vector2(1.0, 1.0)
	var fine := true
	for i in 15:
		vb.t_alive += 0.1
		fill.call(rd, [1.0, 1.0, 1.0, 1.0, 1.0])
		vb._fingers_update(rh, 0.1)
		fine = fine and vb._fingers_shown(rh)
	vb.fing_ctl_test = Vector2(-1.0, -1.0)
	print("F4 squeezed grip, tracked middle finger open: not trusted from frame ", bad_at, " (want 6: 0.6 s), still off 9 s later=", still_off, " trusted again after the 10 s=", again, " (want true x2); squeezed with the fingers closed: stays trusted=", fine, " (want true)")
	# F5 the shape: the fingers when trusted (also with the grip squeezed); something held keeps its own shape; not in the grip room / hand set-up; off by the setting
	rh.holding = false; rh.grip_only = false; rh.near_poke = false
	var s_fing: String = vb._choose_pose(rh)
	rh.grip_only = true
	var s_grip: String = vb._choose_pose(rh)
	rh.grip_only = false
	rh.holding = true
	var s_hold: String = vb._choose_pose(rh)
	rh.holding = false
	vb.grip_room_open = true
	var s_room: String = vb._choose_pose(rh)
	vb.grip_room_open = false
	vb.hand_cfg_on = true
	var s_cfg: String = vb._choose_pose(rh)
	vb.hand_cfg_on = false
	vb.fing_on = false
	vb._fingers_update(rh, 0.1)
	var s_off: String = vb._choose_pose(rh)
	vb.fing_on = true
	var s_noshape := "-"
	var keep = rh.poses["fingers"]
	rh.poses.erase("fingers")
	s_noshape = vb._choose_pose(rh)
	rh.poses["fingers"] = keep
	print("F5 shapes: ", s_fing, " (want fingers), grip squeezed: ", s_grip, " (want fingers), holding: ", s_hold, " (want fist), grip room: ", s_room, " hand set-up: ", s_cfg, " (want not fingers x2), switched off: ", s_off, " (want not fingers), no fingers mesh: ", s_noshape, " (want not fingers)")
	# F6 the skinned hand against the grip tuner's own CPU skinning (the same bone rotations): every vertex, both hands, several curls; the triangle order is the CPU shape's
	var gpu := func(h: Dictionary) -> PackedVector3Array:
		var arr: Array = (h["mi"] as MeshInstance3D).mesh.surface_get_arrays(0)
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var bs = arr[Mesh.ARRAY_BONES]
		var ws = arr[Mesh.ARRAY_WEIGHTS]
		var skin: Skin = (h["mi"] as MeshInstance3D).skin
		var s: Skeleton3D = h["skel"]
		var mats: Array = []
		for j in skin.get_bind_count():
			mats.append(s.get_bone_global_pose(skin.get_bind_bone(j)) * skin.get_bind_pose(j))
		var xf: Transform3D = (h["mi"] as MeshInstance3D).transform
		var out := PackedVector3Array()
		out.resize(vs.size())
		for i in vs.size():
			var p := Vector3.ZERO
			for k in 4:
				var w := float(ws[i * 4 + k])
				if w <= 0.0:
					continue
				p += (mats[int(bs[i * 4 + k])] as Transform3D) * vs[i] * w
			out[i] = xf * p
		return out
	var skin_mat = vb._make_hand_material()
	var hs := {}
	var curl_sets := [[0.0, 0.0, 0.0, 0.0, 0.0], [0.3, 1.0, 0.0, 0.5, 0.8], [1.0, 1.0, 1.0, 1.0, 1.0], [0.0, 0.0, 1.0, 0.0, 0.0]]
	var worst := {false: 0.0, true: 0.0}
	var winding := {false: 1.0, true: 1.0}
	var rest_n := {false: 1.0, true: 1.0}
	var fmt_ok := true
	for left in [false, true]:
		var h: Dictionary = vb._fing_build(left, skin_mat)
		root.add_child(h["mi"] as Node)                  # in the tree, as on a hand: the skeleton updates its global poses there
		hs[left] = h
		var m: ArrayMesh = (h["mi"] as MeshInstance3D).mesh
		fmt_ok = fmt_ok and (m.surface_get_format(0) & Mesh.ARRAY_FORMAT_BONES) != 0 and (h["mi"] as MeshInstance3D).skin != null and (h["mi"] as MeshInstance3D).get_node_or_null((h["mi"] as MeshInstance3D).skeleton) == h["skel"]
		for cs in curl_sets:
			vb._fing_apply(h, cs)
			var q: Array = vb._fing_q(vb._fing_cr(cs))
			var ref: Array = vb._rig_arrays(q, left)
			var rv: PackedVector3Array = ref[Mesh.ARRAY_VERTEX]
			var rn: PackedVector3Array = ref[Mesh.ARRAY_NORMAL]
			var gv: PackedVector3Array = gpu.call(h)
			var dev := 0.0
			for i in rv.size():
				dev = maxf(dev, rv[i].distance_to(gv[i]))
			worst[left] = maxf(float(worst[left]), dev)
			# the triangles in the same order as the CPU shape's (the left hand's turned about, as there)
			var idx: PackedInt32Array = m.surface_get_arrays(0)[Mesh.ARRAY_INDEX]
			var ridx: PackedInt32Array = ref[Mesh.ARRAY_INDEX]
			winding[left] = 1.0 if idx == ridx else 0.0
		# the bind normals at the rest pose against the reference's rest normals
		var arr0: Array = vb._rig_arrays(vb.rig_rq.duplicate(), left)
		var rn0: PackedVector3Array = arr0[Mesh.ARRAY_NORMAL]
		var mn: PackedVector3Array = (h["mi"] as MeshInstance3D).mesh.surface_get_arrays(0)[Mesh.ARRAY_NORMAL]
		var bas: Basis = ((h["mi"] as MeshInstance3D).transform.basis).orthonormalized()
		var mind := 1.0
		for i in mn.size():
			mind = minf(mind, (bas * mn[i]).normalized().dot(rn0[i].normalized()))
		rest_n[left] = mind
	print("F6 skinned hand: surface has bones, a skin, the skeleton found=", fmt_ok, " (want true); right hand vertices match the CPU skinning within ", snappedf(float(worst[false]) * 1000.0, 0.01), " mm, left ", snappedf(float(worst[true]) * 1000.0, 0.01), " mm (want 0.0 both); triangles in the CPU shape's order (the left turned about): right ", snappedf(float(winding[false]), 0.01), " left ", snappedf(float(winding[true]), 0.01), " (want 1.0 both); rest normals agree: right ", snappedf(float(rest_n[false]), 0.01), " left ", snappedf(float(rest_n[true]), 0.01), " (want 1.0 both)")
	# F7 the left hand is the right one mirrored (the grip frame's x = 0 plane): the same curls give the same bones with x turned about; one finger curled moves only it
	var tipnames := ["Thumb_Tip", "Index_Tip", "Middle_Tip", "Ring_Tip", "Little_Tip"]
	var tip := func(h: Dictionary, nm: String) -> Vector3:
		var s: Skeleton3D = h["skel"]
		var left_h: bool = bool(h["left"])
		var bone := s.find_bone("Wrist_R") if false else int(vb.rig_idx[nm + "_R"])
		return ((h["mi"] as MeshInstance3D).transform * s.get_bone_global_pose(bone)).origin
	vb._fing_apply(hs[false], [0.3, 1.0, 0.0, 0.5, 0.8])
	vb._fing_apply(hs[true], [0.3, 1.0, 0.0, 0.5, 0.8])
	var mirror_dev := 0.0
	for nm in tipnames:
		var a: Vector3 = tip.call(hs[false], nm)
		var b: Vector3 = tip.call(hs[true], nm)
		mirror_dev = maxf(mirror_dev, Vector3(-a.x, a.y, a.z).distance_to(b))
	vb._fing_apply(hs[false], [0.0, 0.0, 0.0, 0.0, 0.0])
	var flat: Array = tipnames.map(func(nm): return tip.call(hs[false], nm))
	vb._fing_apply(hs[false], [0.0, 1.0, 0.0, 0.0, 0.0])
	var moved: Array = []
	for k in tipnames.size():
		moved.append(snappedf(((tip.call(hs[false], tipnames[k]) as Vector3).distance_to(flat[k] as Vector3)) * 100.0, 0.1))
	print("F7 left = right mirrored: fingertips within ", snappedf(mirror_dev * 1000.0, 0.01), " mm (want 0.0); only the index finger curled: the tips move (cm, thumb ... little) ", moved, " (want 0.0, much, 0.0, 0.0, 0.0)")
	# F8 the curls are rounded to 1/32 and the bones are not touched again for a change that rounds away; the rotations are cached
	var hk: Dictionary = hs[false]
	vb._fing_apply(hk, [0.5, 0.5, 0.5, 0.5, 0.5])
	var k1 := str(hk["key"])
	vb._fing_apply(hk, [0.505, 0.5, 0.5, 0.5, 0.5])
	var k2 := str(hk["key"])
	vb._fing_apply(hk, [0.55, 0.5, 0.5, 0.5, 0.5])
	var k3 := str(hk["key"])
	var cache_n: int = vb.fing_q_cache.size()
	print("F8 rounding: 0.5 -> 0.505 changes nothing=", k1 == k2, " 0.55 does=", k3 != k2, " (want true x2); cached rotations: ", cache_n >= 4, " (want true)")
	# F9 the OpenXRHand nodes (what the engine fills): one per hand under the XR origin, the right hand's and the left hand's, the skeleton inside; none when switched off for the tests
	vb.fing_rd.clear()
	vb.fing_make_nodes = true
	var r2: Dictionary = vb._fing_reader("right")
	var l2: Dictionary = vb._fing_reader("left")
	var nr = vb.origin.get_node_or_null("FingReader_right")
	var nl = vb.origin.get_node_or_null("FingReader_left")
	print("F9 engine nodes: right=", nr != null and nr is OpenXRHand and nr.hand == 1, " left=", nl != null and nl is OpenXRHand and nl.hand == 0, " skeleton inside=", nr != null and nr.get_node_or_null(nr.hand_skeleton) == r2["skel"], " unobstructed=", nr != null and nr.motion_range == 0, " (want true x4)")
	vb.fing_make_nodes = false
	# F10 the setting: on by default, off from vr_settings.cfg
	var cfg := ConfigFile.new()
	cfg.set_value("vr", "version", 3)
	cfg.set_value("vr", "finger_tracking", false)
	DirAccess.make_dir_recursive_absolute(vb.SETTINGS_PATH.get_base_dir())
	cfg.save(vb.SETTINGS_PATH)
	vb.fing_on = true
	vb._load_settings()
	var off_loaded: bool = not vb.fing_on
	DirAccess.remove_absolute(vb.SETTINGS_PATH)
	vb.fing_on = true
	vb._load_settings()
	print("F10 settings: finger_tracking=false read=", off_loaded, " default (no file) stays on=", vb.fing_on, " (want true x2)")
	quit()
