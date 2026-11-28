extends SceneTree
# (iteration 87) lifting an item from the table: whatever size the slot it lay in was and whatever the world size, the item ends up in the
# hand at the size the grips were made for (relative to the hand), for every item, and the glide into the hand finishes at that size.
var vb
func _mk_item(spawn: Node3D, size: Vector3, sc: float) -> Node3D:
	var par := MeshInstance3D.new(); spawn.add_child(par)
	var ind = load("@MOCKS@/mock_ind29.gd").new(); par.add_child(ind)
	var vis := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = size; vis.mesh = bm; par.add_child(vis)
	par.scale = Vector3.ONE * sc
	return par
func _initialize():
	vb = load("@MOD@").new()
	root.add_child(vb); vb.set_process(false); vb.set_physics_process(false)
	vb.fx_root = Node3D.new(); root.add_child(vb.fx_root)
	vb.origin = XROrigin3D.new(); vb.xr_cam = XRCamera3D.new(); vb.origin.add_child(vb.xr_cam); root.add_child(vb.origin)
	vb.left_hand = vb._make_hand("left", Color.BLUE)
	vb.right_hand = vb._make_hand("right", Color.RED)
	vb._load_hand_resources()
	vb._rebuild_hand_visuals()
	var scene := Node3D.new(); root.add_child(scene)
	var rh = vb.right_hand
	rh.grip.global_transform = Transform3D(Basis.IDENTITY, Vector3(0, 1, 0))
	rh.was_active = true
	vb.item_hand = rh
	vb.grip_size_match = true
	# L1: every fitted item, every world size from tiny to huge and every slot size: the size in the hand (box in real metres at the
	# world's scale) is the one the grip was made for
	var worst := 0.0
	var bad := []
	var n := 0
	for k in vb.ITEM_GRIP:
		var ref: Vector3 = vb.ITEM_GRIP[k][0]
		var raw: Vector3 = ref * 13.2 / 0.9
		for ws in [1.8, 3.3, 6.6, 13.2, 19.8, 26.4, 40.0]:
			for sc in [0.63, 0.777, 0.9, 1.0, 1.8]:
				vb.world_scale = ws
				var par := _mk_item(scene, raw, sc)
				vb.item_tune = {}
				vb._item_hold_begin(par, str(k))
				var dims: Vector3 = vb.item_loc.size * vb.item_scale / ws
				var dev := absf(dims.x * dims.y * dims.z / (ref.x * ref.y * ref.z) - 1.0)
				n += 1
				worst = maxf(worst, dev)
				if dev > 0.03:
					bad.append(str(k) + "@" + str(ws) + "/" + str(sc))
				par.free()
	print("L1 ", n, " lifts (", vb.ITEM_GRIP.size(), " items x 7 world sizes x 5 slot sizes) are all held at the grip size: ", bad.is_empty(), " (want true), the worst volume is off by ", snappedf(worst * 100.0, 0.1), " % (want 0 to 3), too big or small: ", bad)
	# L2: the size match off: the item keeps the size of its slot (the old behaviour, for those who switch it off)
	vb.grip_size_match = false
	vb.world_scale = 13.2
	var pm := _mk_item(scene, Vector3(0.27, 0.121, 0.021) * 13.2 / 0.9, 1.8)
	vb._item_hold_begin(pm, "magnifying glass")
	print("L2 match off: a glass from a 1.8 slot is held at ", snappedf(vb.item_scale.x, 0.001), " (want 1.8)")
	pm.free()
	vb.grip_size_match = true
	# L3: the log line names where it lay, the factor and the world size (so a bad lift can be told apart from the log)
	vb.world_scale = 13.2
	var pl := _mk_item(scene, Vector3(0.27, 0.121, 0.021) * 13.2 / 0.9, 1.8)
	vb._item_hold_begin(pl, "magnifying glass")
	print("L3 the grip factor for a 1.8 slot at the normal world size: ", snappedf(vb.item_scale.x / 1.8, 0.001), " (want 0.5, not the old limit 0.8)")
	# L4: the glide into the hand: from the slot's size to the held size, finished after the blend time, in the hand's frame
	vb.item_tune = {}
	vb.item_t = 0.0
	vb._item_hold_apply(rh, pl)
	var s0 := pl.global_transform.basis.get_scale().x
	vb.item_t = vb.ITEM_BLEND_S * 0.5
	vb._item_hold_apply(rh, pl)
	var s1 := pl.global_transform.basis.get_scale().x
	vb.item_t = vb.ITEM_BLEND_S
	vb._item_hold_apply(rh, pl)
	var s2 := pl.global_transform.basis.get_scale().x
	print("L4 the item's size while it glides: start ", snappedf(s0, 0.01), " (want 1.8), half way ", snappedf(s1, 0.01), " (want between 0.9 and 1.8: ", s1 < 1.8 and s1 > 0.9, "), end ", snappedf(s2, 0.01), " (want 0.9)")
	# L5: the hand itself is at the world's scale while it holds the item (no leftover size from another hold)
	rh.holding = true
	rh.visual.transform = Transform3D(Basis.from_scale(Vector3.ONE * 3.0), Vector3.ZERO)
	vb.active_hand = rh
	vb._update_hand_poses()
	print("L5 the hand holding the item is at the world scale: ", snappedf(rh.visual.transform.basis.get_scale().x / vb.world_scale, 0.001), " (want 1)")
	rh.holding = false
	pl.free()
	# L6: the items without a fitted grip (learnt size, used in a match) are brought to it from any slot, also the far ones
	var d_sp := Vector3(0.124, 0.029, 0.072)
	vb.sp_item_vol["jammer"] = d_sp.x * d_sp.y * d_sp.z
	scene.name = "mp_main"
	var ok6 := true
	var fs := []
	for m in [0.2, 0.5, 1.0, 2.0, 4.0]:
		var f: float = vb._sp_dims_factor("jammer", d_sp * m)
		fs.append(snappedf(f, 0.01))
		ok6 = ok6 and (absf(f * m - 1.0) < 0.031)
	scene.name = "main"
	print("L6 a match brings a learnt item to its size from 0.2 to 4 times: ", ok6, " (want true) ", fs)
	quit()
