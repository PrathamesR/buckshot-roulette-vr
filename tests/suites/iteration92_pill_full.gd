extends SceneTree
# (iteration 92) The pill bottle: the "open the cap" note stands in front of the eyes and stays up, the bottle looks full, the hand is drawn on the cap.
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
			vb._hint_finish()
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
	var asks := func(n: int, dt := 0.016) -> int:
		var c := 0
		for i in n:
			vb.t_alive += dt
			vb._update_pill(dt)
			vb._fx_update(dt)
			if vb.hint_used:
				c += 1
			vb._hint_finish()
		return c
	# ---- the bottle is picked with the right hand (the shut bottle sits in the hand, away from the face)
	put_reach.call(rh, box.get_center()); rh.grip_sq = false; step.call(2)
	rh.grip_sq = true
	var n1: int = asks.call(30)
	var cam: Vector3 = vb.xr_cam.global_position
	var hp: Vector3 = vb.hint_label.global_position
	var fwd: Vector3 = -vb.xr_cam.global_transform.basis.z
	print("F1 just taken: the note was asked for ", n1, " of 30 frames (want 29 or 30), it stands ", snappedf((hp - cam).length() / ws, 0.01), " m from the eyes (want 0.55), in front=", (hp - cam).dot(fwd) > 0.0, " (want true), text=", vb.hint_label.text.replace("\n", " / "))
	# ---- long after, the bottle held out at arm's length: no note
	var arm: Vector3 = vb.xr_cam.global_position + Vector3(0.2 * ws, -0.35 * ws, -0.8 * ws)
	rh.grip.global_transform = Transform3D(rh.grip.global_transform.basis, arm - rh.grip.global_transform.basis * reach_off)
	var late: int = asks.call(40, 0.25)
	print("F2 ten seconds on, the bottle out at arm's length: asked for ", asks.call(10), " of 10 frames (want 0) (before that ", late, " of 40 frames at 0.25 s, want 22: the first six seconds)")
	# ---- near the face (not yet swallowing): the note is up every frame
	var mouth: Vector3 = vb.xr_cam.global_transform * (vb.PILL_MOUTH * ws)
	var cen: Vector3 = vb.pill_prop.global_transform * vb.pill_center
	var dir: Vector3 = (cen - mouth).normalized()
	rh.grip.global_transform = Transform3D(rh.grip.global_transform.basis, rh.grip.global_transform.origin + (mouth + dir * (0.30 * ws) - cen))
	var n2: int = asks.call(20)
	print("F3 the bottle 30 cm from the mouth: asked for ", n2, " of 20 frames (want 20), swallowed=", vb.pill_busy, " (want false)")
	vb.tut_enabled = false
	print("F3b (93) the tutorial messages are off: asked for ", asks.call(10), " of 10 frames (want 0)")
	vb.tut_enabled = true
	print("F3c (93) back on: asked for ", asks.call(10), " of 10 frames (want 10), the pill word is new ", vb._tut_new("pill_cap"), " (want true)")
	rh.grip.global_transform = Transform3D(rh.grip.global_transform.basis, rh.grip.global_transform.origin - (mouth + dir * (0.30 * ws) - cen))
	asks.call(5)
	# ---- the bottle looks full
	var body: Node3D = vb.pill_prop
	var filler := body.get_node_or_null("VRBootPillFiller")
	var low := body.get_node_or_null("VRBootPillLow")
	var heap := body.get_node_or_null("VRBootPillHeap")
	var inside := true
	var top_y := 0.0
	var rmax := 0.0
	for grp in [low, heap]:
		if grp == null:
			inside = false
			continue
		for c in grp.get_children():
			var p: Vector3 = (c as Node3D).position
			rmax = maxf(rmax, Vector2(p.x, p.z).length())
			top_y = maxf(top_y, p.y)
	print("F4 a filling: filler=", filler != null, " (want true) tablets under the rim=", low.get_child_count() if low != null else -1, " (want 28) heap=", heap.get_child_count() if heap != null else -1, " (want 46) heap shown while shut=", heap.visible if heap != null else "-", " (want false) widest ", snappedf(rmax, 0.01), " <= ", snappedf(vb.PILL_BODY_R, 0.01), "=", rmax <= vb.PILL_BODY_R, " (want true) highest ", snappedf(top_y, 0.01), " above the rim ", snappedf(vb.PILL_BODY_H, 0.01), "=", top_y > vb.PILL_BODY_H and top_y < vb.PILL_BODY_H + 0.6, " (want true)")
	# ---- the left hand takes the cap: the hand is on the cap
	var ccap: Vector3 = vb.pill_cap_prop.global_transform * vb.PILL_CAP_BB.get_center()
	lh.grip.global_transform = Transform3D(Basis.IDENTITY, Vector3(-3.0, 1.0, 1.0)); lh.grip_sq = false; step.call(2)
	put_reach.call(lh, ccap + Vector3(0.0, 0.0, 0.03 * ws)); step.call(2)
	lh.grip_sq = true; step.call(2)
	var glide_start: Vector3 = lh.visual.global_transform.origin
	step.call(14)
	var rel1: Transform3D = vb.pill_cap_prop.global_transform.affine_inverse() * lh.visual.global_transform
	var hand_cap_d1: float = (lh.visual.global_transform.origin - vb.pill_cap_prop.global_transform * vb.PILL_CAP_BB.get_center()).length() / ws
	var ctrl_d1: float = (lh.visual.global_transform.origin - lh.grip.global_transform.origin).length() / ws
	print("F5 the left hand has taken the cap: state=", vb.pill_cap_state, " (want 1), the hand is ", snappedf(hand_cap_d1, 0.001), " m from the middle of the cap (want under 0.1) and ", snappedf(ctrl_d1, 0.001), " m from the controller (want over 0.01: it is on the cap)")
	# the controller wanders 6 cm (inside the let-go distance): the hand stays on the cap
	lh.grip.global_transform = Transform3D(lh.grip.global_transform.basis, lh.grip.global_transform.origin + Vector3(0.06 * ws, 0.0, 0.0)); step.call(2)
	var rel2: Transform3D = vb.pill_cap_prop.global_transform.affine_inverse() * lh.visual.global_transform
	print("F6 the controller moves 6 cm: the hand stays on the cap (its place on the cap changed by ", snappedf((rel2.origin - rel1.origin).length(), 0.001), " cap units, want 0), state=", vb.pill_cap_state, " (want 1)")
	for i in 3:
		twist.call(lh, 0.3); step.call(1)
	var rel3: Transform3D = vb.pill_cap_prop.global_transform.affine_inverse() * lh.visual.global_transform
	var turned: float = vb.pill_cap_roll
	print("F7 the wrist turns the cap ", snappedf(turned, 0.1), " rad (want about 0.9): the hand turns with it (place on the cap changed by ", snappedf((rel3.origin - rel1.origin).length(), 0.001), ", want 0; turn difference ", snappedf((rel3.basis.get_rotation_quaternion() * rel1.basis.get_rotation_quaternion().inverse()).get_angle(), 0.01), " rad, want 0)")
	# ---- far from the cap: it lets go
	lh.grip.global_transform = Transform3D(lh.grip.global_transform.basis, lh.grip.global_transform.origin + Vector3(0.6 * ws, 0.0, 0.0)); step.call(2)
	print("F8 the controller 60 cm from the cap: it let go, state=", vb.pill_cap_state, " (want 0), the hand is free=", not lh.holding, " (want true), nothing keeps the hand on the cap=", vb.pill_cap_hand == null, " (want true)")
	# ---- take it again, open it: the cap and the hand glide to the controller; the heap shows
	lh.grip_sq = false; step.call(2)
	ccap = vb.pill_cap_prop.global_transform * vb.PILL_CAP_BB.get_center()
	put_reach.call(lh, ccap); step.call(2)
	lh.grip_sq = true; step.call(2)
	for i in 14:
		twist.call(lh, 0.3); step.call(1)
	print("F9 turned off: open=", vb.pill_open, " (want true) state=", vb.pill_cap_state, " (want 2)")
	var mid: float = (lh.visual.global_transform.origin - vb.pill_cap_prop.global_transform.origin).length() / ws
	step.call(14)
	var end_d: float = (lh.visual.global_transform.origin - (lh.grip.global_transform * Transform3D(Basis.from_scale(Vector3.ONE * ws), Vector3.ZERO)).origin).length() / ws
	var cap_d: float = (vb.pill_cap_prop.global_transform.origin - vb._pill_hold_xf(lh, "pill cap").origin).length() / ws
	print("F10 the cap is in the hand: the hand is on the controller (", snappedf(end_d, 0.001), " m off, want 0) and the cap on its grip (", snappedf(cap_d, 0.001), " m off, want 0); heap shown=", heap.visible, " (want true); the note (asked for in ", asks.call(5), " of 5 frames, want 0)")
	# ---- let go of the cap: the hand is back on the controller at the next frame
	lh.grip_sq = false; step.call(2)
	print("F11 the cap is let go of: nothing keeps the hand on the cap=", vb.pill_cap_hand == null, " (want true), state=", vb.pill_cap_state, " (want 3), hand free=", not lh.holding, " (want true) (the next frame's own reset puts the hand back on the controller; not run here)")
	quit()
