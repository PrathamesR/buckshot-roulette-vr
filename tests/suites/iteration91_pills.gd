extends SceneTree
# (iteration 91) The bathroom's pill bottle: its own grip, a cap that is twisted off (and has its own grip), and a bottle that must be open to swallow.
var vb
func tri(ps: Array) -> Array:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	var pv := PackedVector3Array()
	for p in ps:
		pv.append(p)
	arrays[Mesh.ARRAY_VERTEX] = pv
	return arrays
func _initialize():
	vb = load("@MOD@").new()
	root.add_child(vb); vb.set_process(false); vb.set_physics_process(false)
	vb.fx_root = Node3D.new(); root.add_child(vb.fx_root)
	vb._make_gun_label(); vb._make_hint_label(); vb._make_ring()
	vb.origin = XROrigin3D.new(); vb.xr_cam = XRCamera3D.new(); vb.origin.add_child(vb.xr_cam); root.add_child(vb.origin)
	vb.dot = MeshInstance3D.new(); vb.blackout = MeshInstance3D.new(); vb.vignette = MeshInstance3D.new()
	root.add_child(vb.dot); root.add_child(vb.blackout); root.add_child(vb.vignette)
	vb.left_hand = vb._make_hand("left", Color.BLUE)
	vb.right_hand = vb._make_hand("right", Color.RED)
	var scene := Node3D.new(); scene.name = "main"; root.add_child(scene)
	vb.cur_scene = scene
	var inter = load("@MOCKS@/mock_inter23.gd").new(); scene.add_child(inter); vb.interaction = inter
	var intro = load("@MOCKS@/mock_intro91.gd").new(); scene.add_child(intro); inter.intro = intro
	vb.regime_big = true; vb.world_scale = 13.2; vb.mode = "table"
	var ws := 13.2
	var rh = vb.right_hand
	var lh = vb.left_hand
	for h in [lh, rh]:
		h.was_active = true; h.holding = false
	vb.xr_cam.global_position = Vector3(0, 1.6, 0)
	# ---- the bottle on the desk: a mesh of three surfaces (body, cap, label) in the game's measures, the node scaled as in the game
	var pn := MeshInstance3D.new(); pn.name = "pill bottle main"; scene.add_child(pn)
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tri([Vector3(-1.0, 0.0, -1.0), Vector3(1.0, 0.0, -1.0), Vector3(1.0, 3.55, 1.0)]))
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tri([Vector3(-1.3, 3.56, -1.3), Vector3(1.3, 3.56, -1.3), Vector3(1.3, 4.87, 1.3)]))
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tri([Vector3(-1.0, 0.48, -1.0), Vector3(1.0, 0.48, -1.0), Vector3(1.0, 3.2, 1.0)]))
	for i in 3:
		var sm := StandardMaterial3D.new(); sm.albedo_color = Color(0.2 + 0.3 * i, 0.5, 0.5); am.surface_set_material(i, sm)
	pn.mesh = am
	pn.global_transform = Transform3D(Basis.from_scale(Vector3.ONE * 0.414), Vector3(0.0, 1.0, -3.0))
	vb.pill_node = pn
	var pbr = load("@MOCKS@/mock_branch2.gd").new(); pbr.interactionAlias = "pill bottle"; scene.add_child(pbr)
	intro.intbranch_pillbottle = pbr
	var pp := Node3D.new(); scene.add_child(pp); intro.parent_pills = pp
	var step = func(n: int, dt := 0.016):
		for i in n:
			vb.t_alive += dt
			vb._update_pill(dt)
			vb._fx_update(dt)
	vb.t_alive = 10.0
	var reach_off := Vector3(0.0, 0.0, -0.05) * ws
	var put_reach = func(h, wp: Vector3):
		var b: Basis = h.grip.global_transform.basis
		h.grip.global_transform = Transform3D(b, wp - b * reach_off)
	var twist = func(h, rad: float):
		var t: Transform3D = h.grip.global_transform
		h.grip.global_transform = Transform3D(Basis(Vector3.UP, rad) * t.basis, t.origin)
	var box: AABB = pn.global_transform * pn.get_aabb()
	step.call(2)
	# ---- the bottle is picked with the right hand
	put_reach.call(rh, box.get_center()); rh.grip_sq = false; step.call(2)
	rh.grip_sq = true; step.call(2)
	var cap_mat_ok: bool = vb.pill_cap_prop != null and vb.pill_prop.get_surface_override_material(1) is ShaderMaterial and vb.pill_cap_prop.get_surface_override_material(0) is ShaderMaterial and vb.pill_cap_prop.get_surface_override_material(1) is StandardMaterial3D
	print("B1 picked up: state=", vb.pill_state, " (want 1) hand=", vb.pill_hand == rh, " (want true) the real bottle hidden=", pn.layers == 0, " (want true) the copy has no cap and the cap is a copy of its own=", cap_mat_ok, " (want true) open=", vb.pill_open, " (want false)")
	step.call(14)
	var tgt: Transform3D = vb._pill_hold_xf(rh, "pills")
	var dpos: float = (vb.pill_prop.global_transform.origin - tgt.origin).length() / ws
	var sz: float = vb.pill_prop.global_transform.basis.get_scale().x
	print("B2 the bottle sits in the grip: off by ", snappedf(dpos, 0.001), " m (want 0), size ", snappedf(sz, 0.001), " (want 0.414, its size on the desk), the cap on it: ", (vb.pill_cap_prop.global_transform.origin - vb.pill_prop.global_transform.origin).length() < 0.001, " (want true)")
	# ---- the closed bottle at the mouth is not swallowed
	var mouth: Vector3 = vb.xr_cam.global_transform * (vb.PILL_MOUTH * ws)
	var cen: Vector3 = vb.pill_prop.global_transform * vb.pill_center
	rh.grip.global_transform = Transform3D(rh.grip.global_transform.basis, rh.grip.global_transform.origin + (mouth - cen))
	step.call(3)
	print("B3 the closed bottle at the mouth: swallowed=", vb.pill_busy, " (want false) still in the hand=", vb.pill_state == 1, " (want true) the note is up=", vb.hint_label.visible, " (want true) answered=", intro.answered, " (want -1)")
	rh.grip.global_transform = Transform3D(rh.grip.global_transform.basis, rh.grip.global_transform.origin - (mouth - cen))
	step.call(3)
	# ---- the cap: the left hand squeezes it and turns
	var ccap: Vector3 = vb.pill_cap_prop.global_transform * vb.PILL_CAP_BB.get_center()
	lh.grip.global_transform = Transform3D(Basis.IDENTITY, Vector3(-3.0, 1.0, 1.0)); lh.grip_sq = false; step.call(2)
	put_reach.call(lh, ccap + Vector3(0.0, 0.0, 0.03 * ws)); step.call(2)
	lh.grip_sq = true; step.call(2)
	print("B4 the left hand takes the cap: state=", vb.pill_cap_state, " (want 1) hand=", vb.pill_cap_hand == lh, " (want true) busy=", lh.holding, " (want true)")
	for i in 3:
		twist.call(lh, 0.3); step.call(1)
	var half: float = vb.pill_cap_roll
	var cap_up: float = (vb.pill_cap_prop.global_transform.origin - vb.pill_prop.global_transform.origin).dot(vb.pill_prop.global_transform.basis.y.normalized())
	print("B5 the wrist turns 0.9 rad: the cap has turned ", snappedf(half, 0.1), " (want about 0.9), still on: open=", vb.pill_open, " (want false) state=", vb.pill_cap_state, " (want 1) the cap has risen=", cap_up > 0.0, " (want true)")
	lh.grip_sq = false; step.call(3)
	print("B6 let go half way: the cap keeps its turn ", snappedf(vb.pill_cap_roll, 0.1), " (want about 0.9), state=", vb.pill_cap_state, " (want 0) hand free=", not lh.holding, " (want true)")
	ccap = vb.pill_cap_prop.global_transform * vb.PILL_CAP_BB.get_center()
	put_reach.call(lh, ccap); step.call(2)
	lh.grip_sq = true; step.call(2)
	for i in 6:
		twist.call(lh, -0.3); step.call(1)           # the other way round: the turn goes back
	var back: float = vb.pill_cap_roll
	for i in 12:
		twist.call(lh, 0.3); step.call(1)
	print("B7 taken again and turned back then on: after turning back ", snappedf(back, 0.1), " (want about -0.9 - the turn is counted either way), then off: state=", vb.pill_cap_state, " (want 2) open=", vb.pill_open, " (want true)")
	step.call(14)
	var ctg: Transform3D = vb._pill_hold_xf(lh, "pill cap")
	print("B8 the cap is in the left hand: off by ", snappedf((vb.pill_cap_prop.global_transform.origin - ctg.origin).length() / ws, 0.001), " m (want 0), hand busy=", lh.holding, " (want true)")
	# a grip for each: made in the room, they show on the hands
	vb.grips_loaded = true; vb.grip_tunes = {}
	var ta: Dictionary = vb._tune_entry("pills"); ta["pos"] = (ta["pos"] as Vector3) + Vector3(0.0, 0.0, 0.02)
	var tc: Dictionary = vb._tune_entry("pill cap"); tc["pos"] = (tc["pos"] as Vector3) + Vector3(0.0, 0.01, 0.0)
	var tma := MeshInstance3D.new(); tma.mesh = ArrayMesh.new(); rh.poses["tuned"] = tma; rh.visual.add_child(tma)
	var tmc := MeshInstance3D.new(); tmc.mesh = ArrayMesh.new(); lh.poses["tuned"] = tmc; lh.visual.add_child(tmc)
	var tgt2: Transform3D = vb._pill_hold_xf(rh, "pills")
	print("B9 grips made for the bottle and the cap: the bottle's hand shows ", vb._choose_pose(rh), " (want tuned), the cap's hand ", vb._choose_pose(lh), " (want tuned), the bottle moved by the grip=", snappedf((tgt2.origin - tgt.origin).length() / ws, 0.001), " m (want about 0.02)")
	# ---- let go of the cap: it falls on the desk; the bottle stays open
	lh.grip_sq = false; step.call(2)
	print("B10 the cap is let go of: state=", vb.pill_cap_state, " (want 3) it falls (fx running)=", vb.fx_list.size() > 0, " (want true) cap copy handed over=", vb.pill_cap_prop == null, " (want true) still open=", vb.pill_open, " (want true) hand free=", not lh.holding, " (want true)")
	step.call(300)
	print("B11 later the fallen cap has gone=", vb.fx_list.size() == 0, " (want true)")
	# ---- the open bottle at the mouth is swallowed
	mouth = vb.xr_cam.global_transform * (vb.PILL_MOUTH * ws)
	cen = vb.pill_prop.global_transform * vb.pill_center
	rh.grip.global_transform = Transform3D(rh.grip.global_transform.basis, rh.grip.global_transform.origin + (mouth - cen))
	step.call(3)
	print("B12 the open bottle at the mouth: swallowed=", vb.pill_busy, " (want true) answered yes=", intro.answered, " (want 1) the copies are gone=", vb.pill_prop == null and vb.pill_cap_prop == null, " (want true)")
	# ---- another round: a bottle put back with its cap on (the game's own bottle is never changed)
	vb.pill_busy = false; pbr.interactionAllowed = true; pn.layers = 1; vb.pill_state = 0; rh.holding = false; lh.holding = false
	rh.grip_sq = false; lh.grip_sq = false; step.call(3)
	put_reach.call(rh, box.get_center()); step.call(2)
	rh.grip_sq = true; step.call(20)
	var picked: bool = vb.pill_state == 1
	rh.grip_sq = false; step.call(2)
	var sliding: bool = vb.pill_state == 2 and vb.pill_cap_prop != null
	step.call(25)
	print("B13 a closed bottle let go of: picked=", picked, " (want true) slides back=", sliding, " (want true) back on the desk: state=", vb.pill_state, " (want 0) real bottle shown=", pn.layers == 1, " (want true) copies gone=", vb.pill_prop == null and vb.pill_cap_prop == null, " (want true)")
	quit()
