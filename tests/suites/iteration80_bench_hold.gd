extends SceneTree
# (iteration 80) the room's bench and the hold in a hand are the same: the item stands in the hand's grip frame where the game's hold maths put
# it, before and after the item has been held in the left or the right hand and put back on the bench (the hold used to leave the left hand's
# item turn in the shared hold variables, and the bench then applied the left hand's mirroring a second time).
var vb

func _probes(bb: AABB) -> Array:
	var out: Array = [bb.get_center()]
	for sx in [-0.5, 0.5]:
		for sy in [-0.5, 0.5]:
			for sz in [-0.5, 0.5]:
				out.append(bb.get_center() + Vector3(sx * bb.size.x, sy * bb.size.y, sz * bb.size.z))
	return out

# The probe points of the item as the bench shows them, in the grip frame of the hand it stands for (the left bench is a mirrored right one).
func _bench_pts(side: String, dims: AABB) -> Array:
	var lt: Transform3D = vb._gr_item_local()
	var out := []
	for q in _probes(dims):
		var p: Vector3 = lt * q
		out.append(Vector3(-p.x, p.y, p.z) if side == "left" else p)
	return out

func _hold_pts(hh, dims: AABB) -> Array:
	var xf: Transform3D = vb._item_hold_xf(hh)
	var out := []
	for q in _probes(dims):
		out.append(xf * q - hh.grip.global_transform.origin)
	return out

func _worst(a: Array, b: Array) -> float:
	var w := 0.0
	for i in a.size():
		w = maxf(w, ((a[i] as Vector3) - (b[i] as Vector3)).length())
	return snappedf(w * 1000.0, 0.01)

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
	DirAccess.remove_absolute(ProjectSettings.globalize_path(vb.GRIPS_PATH))
	vb.world_scale = 1.0
	vb.xr_cam.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 1.5, 0.0))
	var lh = vb.left_hand
	var rh = vb.right_hand
	lh.was_active = true
	rh.was_active = true
	rh.grip.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.3, 1.2, -0.3))
	lh.grip.global_transform = Transform3D(Basis.IDENTITY, Vector3(-0.3, 1.2, -0.3))
	vb.grip_size_match = true
	var scene := Node3D.new(); scene.name = "main"; root.add_child(scene)
	vb.cur_scene = scene
	var bait := Node3D.new(); bait.name = "VRBootBeacon"; vb.fx_root.add_child(bait)
	print("B0 the room opens: ", vb._gr_open(), " (want true)")
	var res := {}
	for key in ["cigarettes", "expired medicine", "handcuffs", "beer", "magnifying glass", "adrenaline", "handsaw", "paper", "shotgun"]:
		vb._gr_select(key)
		var dims: AABB = vb.item_loc
		# a grip of its own for each hand, none of them the identity
		var tk: String = vb.tuner_key
		var rt: Dictionary = vb._tune_entry(tk)
		rt["pos"] = Vector3(-0.0186, -0.06, -0.1)
		rt["rot"] = Vector3(89.0, -47.0, 172.0)
		rt["scale"] = 0.95
		var ltn: Dictionary = vb._tune_copy(rt)
		ltn["pos"] = Vector3(0.108, 0.0487, -0.0947)
		ltn["rot"] = Vector3(-90.9, 53.8, 179.6)
		ltn["scale"] = 1.1
		ltn["bones"] = {}
		rt["left"] = ltn
		var row := []
		for plan in [["right", "right"], ["left", "left"], ["left", "right"], ["right", "left"]]:
			# plan[0] = the side the bench shows, plan[1] = the hand that holds the item for a try in between
			var bench_side: String = plan[0]
			var hold_hand = rh if plan[1] == "right" else lh
			vb._gr_set_side(bench_side)
			vb._gr_refresh()
			var before: Array = _bench_pts(bench_side, dims)
			# the hold for a try in the hand of the plan, against the bench of that hand
			vb._gr_set_side(plan[1])
			vb._gr_refresh()
			var bench_of_hand: Array = _bench_pts(plan[1], dims)
			vb._gr_hold(hold_hand)
			var held: Array = _hold_pts(hold_hand, dims)
			var d_hold := _worst(held, bench_of_hand)
			vb._gr_to_bench()
			vb._gr_set_side(bench_side)
			vb._gr_refresh()
			var after: Array = _bench_pts(bench_side, dims)
			row.append([d_hold, _worst(before, after)])
		res[key] = row
		print("B1 ", key, " (mm: hold vs bench, bench before vs after the hold; right/right, left/left, left bench after a right hold, right bench after a left hold): ", row, " (want all 0)")
	vb._gr_leave()
	vb.grip_tunes.clear()
	vb.grips_loaded = false
	DirAccess.remove_absolute(ProjectSettings.globalize_path(vb.GRIPS_PATH))
	quit()
