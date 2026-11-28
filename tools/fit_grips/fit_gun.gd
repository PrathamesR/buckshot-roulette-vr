extends SceneTree
# Offline fit of the room's rig hand to the game's own gun hand (iteration 82). Not run by the mod.
# The game's gun hand mesh (points in the gun's model units, already through GUN_HAND_LIN / ORG) is read from TARGET; the rig hand is posed with
# the mod's own functions; the cost is a clipped two-way distance in the gun's frame. Output: the tune (pos, rot, adj, bones) as JSON.
var vb
const KK := 0.068182        # real metres per gun model unit at the user's table size (1 / 14.6667)
const CLIP := 0.45          # model units (3 cm): points farther than this count as this much (the game's hand has an arm, the rig a short wrist)
var tgt := PackedVector3Array()
var tgt_s := PackedVector3Array()
var rng := RandomNumberGenerator.new()
var digits := ["thumb", "index", "middle", "ring", "little"]
var bone_names: Array = []
var hand_sample := PackedInt32Array()

func _load_target() -> void:
	var arr = JSON.parse_string(FileAccess.get_file_as_string("/tmp/fit/target_gun_units.json"))
	for a in arr:
		tgt.append(Vector3(a[0], a[1], a[2]))
	for i in range(0, tgt.size(), 3):
		tgt_s.append(tgt[i])

func _apply(th: PackedFloat64Array, bones_on: bool) -> void:
	var t: Dictionary = vb.item_tune
	t["pos"] = Vector3(th[0], th[1], th[2])
	t["rot"] = Vector3(th[3], th[4], th[5])
	var adj: Array = t["adj"]
	for i in 12:
		adj[i] = th[6 + i]
	if bones_on:
		var bn := {}
		for bi in bone_names.size():
			var v := Vector3(th[18 + bi * 3], th[19 + bi * 3], th[20 + bi * 3])
			if v.length() > 0.001:
				bn[bone_names[bi]] = v
		t["bones"] = bn
	else:
		t["bones"] = {}

func _hand_in_gun(T: Transform3D) -> PackedVector3Array:
	var q: Array = vb._gr_pose_q()
	var p: PackedVector3Array = vb._rig_skin(q)
	var inv := T.affine_inverse()
	var out := PackedVector3Array()
	for i in range(0, p.size(), 2):
		out.append(inv * vb._rig_to_grip(p[i]))
	return out

func _cost(th: PackedFloat64Array, bones_on: bool) -> float:
	_apply(th, bones_on)
	var T: Transform3D = vb._gr_item_local()
	var h := _hand_in_gun(T)
	var c1 := 0.0
	for i in h.size():
		var best := CLIP * CLIP
		var hp := h[i]
		for j in tgt_s.size():
			var d := hp.distance_squared_to(tgt_s[j])
			if d < best:
				best = d
		c1 += sqrt(best)
	c1 /= float(h.size())
	var c2 := 0.0
	for j in tgt_s.size():
		var best := CLIP * CLIP
		var tp := tgt_s[j]
		for i in h.size():
			var d := tp.distance_squared_to(h[i])
			if d < best:
				best = d
		c2 += sqrt(best)
	c2 /= float(tgt_s.size())
	var reg := 0.0
	for i in 12:
		reg += 0.02 * absf(th[6 + i])
	if bones_on:
		for bi in bone_names.size() * 3:
			reg += 0.0004 * absf(th[18 + bi])
	return c1 + c2 + reg

func _bounds(i: int) -> Vector2:
	if i < 3:
		return Vector2(-0.12, 0.12)
	if i < 6:
		return Vector2(-180.0, 180.0)
	if i < 18:
		return Vector2(-1.0, 1.0)
	return Vector2(-70.0, 70.0)

func _sigma0(i: int) -> float:
	if i < 3:
		return 0.008
	if i < 6:
		return 8.0
	if i < 18:
		return 0.15
	return 6.0

func _clamp_bones(th: PackedFloat64Array) -> void:
	var q: Array = vb._rig_pose_q(vb.GRIP_BASE[vb.gr_base], th.slice(6, 18) if false else _adj_arr(th), {})
	for bi in bone_names.size():
		var nm: String = bone_names[bi]
		var v := Vector3(th[18 + bi * 3], th[19 + bi * 3], th[20 + bi * 3])
		var c: Vector3 = vb._joint_clamp(nm, v, q)
		th[18 + bi * 3] = c.x
		th[19 + bi * 3] = c.y
		th[20 + bi * 3] = c.z

func _adj_arr(th: PackedFloat64Array) -> Array:
	var a: Array = []
	for i in 12:
		a.append(th[6 + i])
	return a

func _es(start: PackedFloat64Array, bones_on: bool, gens: int, active: PackedInt32Array, pm := 0.5) -> Array:
	var n := start.size()
	var best := start.duplicate()
	var bc := _cost(best, bones_on)
	var sig := 1.0
	var lam := 10
	for g in gens:
		var improved := 0
		for k in lam:
			var cand := best.duplicate()
			var hit := false
			for ai in active:
				if rng.randf() < pm:
					hit = true
					cand[ai] = clampf(cand[ai] + rng.randfn(0.0, 1.0) * _sigma0(ai) * sig, _bounds(ai).x, _bounds(ai).y)
			if not hit:
				var ai2: int = active[rng.randi() % active.size()]
				cand[ai2] = clampf(cand[ai2] + rng.randfn(0.0, 1.0) * _sigma0(ai2) * sig, _bounds(ai2).x, _bounds(ai2).y)
			if bones_on:
				_clamp_bones(cand)
			var c := _cost(cand, bones_on)
			if c < bc:
				bc = c
				best = cand
				improved += 1
		if improved > 0:
			sig = minf(sig * 1.25, 3.0)
		else:
			sig = maxf(sig * 0.8, 0.05)
		if g % 25 == 24:
			print("  gen ", g + 1, " cost ", snappedf(bc, 0.0001), " sigma ", snappedf(sig, 0.01))
	return [best, bc]

func _initialize():
	vb = load("/tmp/rel/vr_boot.gd").new()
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
	vb.world_scale = 1.0
	vb._gr_open()
	vb._gr_select("shotgun")
	vb.item_scale = Vector3.ONE * vb.world_scale * KK
	_load_target()
	for d in digits:
		for b in vb.RIG_DIGITS[d]:
			bone_names.append(b)
	rng.seed = 12345
	var base_pos: Vector3 = vb.GUN_HAND_HOLE - vb.ITEM_FIST_HOLE
	var starts: Array = []
	# the original relation (hole as the game's hand has it, no turn) and turns by quarter steps about each axis
	starts.append(Vector3(0, 0, 0))
	for ax in [Vector3.RIGHT, Vector3.UP, Vector3.BACK]:
		for a in [-90.0, 90.0, 180.0]:
			var e := (Basis(ax, deg_to_rad(a))).get_euler()
			starts.append(Vector3(rad_to_deg(e.x), rad_to_deg(e.y), rad_to_deg(e.z)))
	var args := OS.get_cmdline_user_args()
	if "refine" in args:
		var prev = JSON.parse_string(FileAccess.get_file_as_string("/tmp/fit/fit_out.json"))
		var th := PackedFloat64Array()
		th.resize(18 + bone_names.size() * 3)
		for i in 3:
			th[i] = float(prev["pos"][i])
			th[3 + i] = float(prev["rot"][i])
		for i in 12:
			th[6 + i] = float(prev["adj"][i])
		var act := PackedInt32Array()
		for i in 18:
			act.append(i)
		var zero := PackedFloat64Array()
		zero.resize(th.size())
		zero[0] = base_pos.x; zero[1] = base_pos.y; zero[2] = base_pos.z
		print("COST default (the game's hole, no turn, plain fist): ", snappedf(_cost(zero, false), 0.0001))
		var z2 := PackedFloat64Array()
		z2.resize(th.size())
		print("COST room default (no tune at all): ", snappedf(_cost(z2, false), 0.0001))
		print("COST start: ", snappedf(_cost(th, false), 0.0001))
		for rd in 3:
			var rr := _es(th, false, 500, act, 0.25)
			th = rr[0]
			print("refine round ", rd, " cost ", snappedf(float(rr[1]), 0.0001))
		# rounded values
		for i in 3:
			th[i] = snappedf(th[i], 0.0005)
			th[3 + i] = snappedf(th[3 + i], 0.1)
		for i in 12:
			th[6 + i] = snappedf(th[6 + i], 0.01)
		print("COST rounded: ", snappedf(_cost(th, false), 0.0001))
		print("FINAL ", JSON.stringify({"pos": [th[0], th[1], th[2]], "rot": [th[3], th[4], th[5]], "adj": _adj_arr(th)}))
		vb._gr_leave()
		quit()
		return
	var overall: Array = []
	var best_all := 1e9
	for si in starts.size():
		var th := PackedFloat64Array()
		th.resize(18 + bone_names.size() * 3)
		th[0] = base_pos.x; th[1] = base_pos.y; th[2] = base_pos.z
		var r: Vector3 = starts[si]
		th[3] = r.x; th[4] = r.y; th[5] = r.z
		var act := PackedInt32Array()
		for i in 18:
			act.append(i)
		var res := _es(th, false, 90, act)
		print("start ", si, " rot0 ", r, " -> cost ", snappedf(float(res[1]), 0.0001))
		if float(res[1]) < best_all:
			best_all = float(res[1])
			overall = res
	print("BEST stage 1: ", snappedf(best_all, 0.0001))
	var th2: PackedFloat64Array = overall[0]
	var act2 := PackedInt32Array()
	for i in th2.size():
		act2.append(i)
	for rd in 4:
		var res2 := _es(th2, true, 500, act2, 3.0 / float(act2.size()))
		th2 = res2[0]
		print("stage 2 round ", rd, " cost ", snappedf(float(res2[1]), 0.0001))
	_apply(th2, true)
	var T: Transform3D = vb._gr_item_local()
	var hand := _hand_in_gun(T)
	var out := {"pos": [th2[0], th2[1], th2[2]], "rot": [th2[3], th2[4], th2[5]], "adj": _adj_arr(th2), "bones": {}, "cost": _cost(th2, true)}
	for bi in bone_names.size():
		var v := Vector3(th2[18 + bi * 3], th2[19 + bi * 3], th2[20 + bi * 3])
		if v.length() > 0.001:
			out["bones"][bone_names[bi]] = [v.x, v.y, v.z]
	var hp := []
	var q: Array = vb._gr_pose_q()
	var p: PackedVector3Array = vb._rig_skin(q)
	var inv := T.affine_inverse()
	for i in p.size():
		var g: Vector3 = inv * vb._rig_to_grip(p[i])
		hp.append([g.x, g.y, g.z])
	out["hand_in_gun"] = hp
	var f := FileAccess.open("/tmp/fit/fit_out.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(out))
	f.close()
	print("FIT DONE ", JSON.stringify({"pos": out["pos"], "rot": out["rot"], "adj": out["adj"], "cost": out["cost"]}))
	vb._gr_leave()
	quit()
