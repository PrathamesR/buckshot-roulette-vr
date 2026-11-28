extends SceneTree
# (iteration 91) The beer can's pull tab: the other hand pinches it and lifts it; only an open can can be drunk.
var vb
func _initialize():
	vb = load("@MOD@").new()
	root.add_child(vb); vb.set_process(false); vb.set_physics_process(false)
	vb.fx_root = Node3D.new(); root.add_child(vb.fx_root)
	vb._make_gun_label(); vb._make_hint_label(); vb._make_ring()
	vb.origin = XROrigin3D.new(); vb.xr_cam = XRCamera3D.new(); vb.origin.add_child(vb.xr_cam); root.add_child(vb.origin)
	vb.left_hand = vb._make_hand("left", Color.BLUE)
	vb.right_hand = vb._make_hand("right", Color.RED)
	vb.regime_big = true; vb.world_scale = 13.2; vb.mode = "table"
	var ws := 13.2
	var rh = vb.right_hand
	var lh = vb.left_hand
	for h in [lh, rh]:
		h.was_active = true; h.holding = false
	vb.xr_cam.global_position = Vector3(0, 1.6, 0)
	vb.item_loc = AABB(Vector3(-0.72, 0.0, -0.74), Vector3(1.45, 2.59, 1.49))
	var topl: Vector3 = vb.item_loc.position + Vector3(vb.item_loc.size.x * 0.5, vb.item_loc.size.y, vb.item_loc.size.z * 0.5)
	# the can as the game has it: the body with the tab (hinge at its origin, the long end toward -x) and the lid on the opening
	var mk_can = func(with_tab: bool) -> MeshInstance3D:
		var c := MeshInstance3D.new(); c.name = "beer can parent"; c.mesh = BoxMesh.new()
		root.add_child(c)
		if with_tab:
			var tb := MeshInstance3D.new(); tb.name = "beer can_tab"; var bm := BoxMesh.new(); bm.size = Vector3(0.45, 0.03, 0.32); tb.mesh = bm
			c.add_child(tb); tb.position = Vector3(0.0402, 2.5684, -0.006)
			var ld := MeshInstance3D.new(); ld.name = "beer can_lid"; ld.mesh = BoxMesh.new(); c.add_child(ld); ld.position = Vector3(0.191, 2.5567, -0.0016)
		return c
	var step = func(par: Node3D, hh, n: int, dt := 0.016) -> int:
		var r := 0
		for i in n:
			vb.t_alive += dt
			r = vb._rit_beer_tick(hh, par, dt)
		return r
	var reach_off := Vector3(0.0, 0.0, -0.05) * ws
	var put_reach = func(h, wp: Vector3):
		var b: Basis = h.grip.global_transform.basis
		h.grip.global_transform = Transform3D(b, wp - b * reach_off)
	var tab_ang = func(par: Node3D) -> float:
		var tb: Node3D = par.get_node("beer can_tab")
		var rest: Transform3D = tb.get_meta("vrb_rest")
		var rel: Basis = rest.basis.inverse() * tb.transform.basis
		return rel.get_euler().z
	vb.t_alive = 10.0
	# ---- A: a shut can at the mouth, tilted: nothing is drunk, the note tells what to do
	var can: MeshInstance3D = mk_can.call(true)
	can.scale = Vector3.ONE * 0.4
	var mouth: Vector3 = vb.xr_cam.global_position - vb.xr_cam.global_transform.basis.y * (0.06 * ws)
	var tilt := Basis(Vector3(0, 0, 1), deg_to_rad(70)) * Basis.from_scale(Vector3.ONE * 0.4)
	can.global_transform = Transform3D(tilt, Vector3.ZERO)
	can.global_transform = Transform3D(tilt, mouth - can.global_transform * topl)
	put_reach.call(lh, Vector3(-5.0, 0.5, 3.0))
	var r: int = step.call(can, rh, 190)
	print("A1 shut can at the mouth for 3 s: returned ", r, " (want 0) drink timer ", snappedf(vb.rit_drink, 0.01), " (want 0) the note is up ", vb.hint_label.visible, " (want true) open ", can.has_meta("vrb_beer_open"), " (want false)")
	# ---- B: a hand far from the tab does nothing; one at the tab, squeezing, pinches it
	can.global_transform = Transform3D(Basis.from_scale(Vector3.ONE * 0.4), Vector3(1.0, 1.2, -2.0))
	var grip_w: Vector3 = can.global_transform * (can.get_node("beer can_tab").transform * vb.BEER_TAB_GRIP)
	put_reach.call(lh, grip_w + Vector3(1.5, 0.0, 0.0)); lh.grip_sq = false
	step.call(can, rh, 3)
	lh.grip_sq = true; step.call(can, rh, 2)
	print("B1 a squeeze far away: state ", vb.beer_tab_state, " (want 0) hand free ", not lh.holding, " (want true)")
	lh.grip_sq = false; step.call(can, rh, 2)
	put_reach.call(lh, grip_w + Vector3(0.0, 0.1, 0.0)); lh.grip_sq = false
	step.call(can, rh, 3)
	var framed_before: int = vb.poke_boxes.size()
	step.call(can, rh, 1)
	print("B2 the hand at the tab, not squeezing: state ", vb.beer_tab_state, " (want 0) the tab is framed ", vb.poke_boxes.size() > 0, " (want true)")
	lh.grip_sq = true; step.call(can, rh, 2)
	print("B3 squeeze at the tab: state ", vb.beer_tab_state, " (want 1) hand ", lh == vb.rit_hand2, " busy ", lh.holding, " (want true true) tab still flat ", snappedf(tab_ang.call(can), 0.01), " (want 0)")
	# ---- C: lifting it
	var up: Vector3 = can.global_transform.basis.y.normalized()
	var lift = func(frac_m: float):
		put_reach.call(lh, grip_w + Vector3(0.0, 0.1, 0.0) + up * (frac_m * ws))
	lift.call(0.014); step.call(can, rh, 2)
	print("C1 lifted 1.4 cm (40 %): the tab has turned ", snappedf(tab_ang.call(can), 0.01), " (want about ", snappedf(-vb.BEER_TAB_OPEN_RAD * 0.4, 0.01), ") not open ", not can.has_meta("vrb_beer_open"), " (want true) state ", vb.beer_tab_state, " (want 1)")
	lh.grip_sq = false; step.call(can, rh, 2)
	print("C2 let go half way: state ", vb.beer_tab_state, " (want 0) hand free ", not lh.holding and vb.rit_hand2 == null, " (want true)")
	step.call(can, rh, 60)
	print("C3 a moment later the tab has settled back: ", snappedf(tab_ang.call(can), 0.01), " (want 0) the lid is still there ", can.get_node("beer can_lid").visible, " (want true)")
	# ---- D: pinched again and pulled up all the way: it pops
	put_reach.call(lh, grip_w + Vector3(0.0, 0.1, 0.0)); lh.grip_sq = false; step.call(can, rh, 2)
	lh.grip_sq = true; step.call(can, rh, 2)
	var nsnd0: int = 0
	for c in vb.fx_root.get_children():
		if c is AudioStreamPlayer:
			nsnd0 += 1
	lift.call(0.05); r = step.call(can, rh, 2)
	var nsnd1: int = 0
	for c in vb.fx_root.get_children():
		if c is AudioStreamPlayer:
			nsnd1 += 1
	print("D1 pulled up: open ", can.has_meta("vrb_beer_open"), " (want true) returned ", r, " (want 0: the drinking part has only just begun)", " tab up ", snappedf(tab_ang.call(can), 0.001), " (want ", snappedf(-vb.BEER_TAB_OPEN_RAD, 0.001), ") lid gone ", not can.get_node("beer can_lid").visible, " (want true) sound ", nsnd1 - nsnd0, " (want 1)")
	print("D2 hands free after the pop: ", not lh.holding and vb.rit_hand2 == null and vb.beer_tab_state == 0, " (want true)")
	lh.grip_sq = false; step.call(can, rh, 2)
	# ---- E: the open can is drunk at the mouth
	can.global_transform = Transform3D(tilt, Vector3.ZERO)
	can.global_transform = Transform3D(tilt, mouth - can.global_transform * topl)
	vb.rit_drink = 0.0
	r = step.call(can, rh, 75)
	print("E1 open can at the mouth for 1.2 s: drink timer ", snappedf(vb.rit_drink, 0.1), " (want 1.2) returned ", r, " (want 0 yet)")
	# ---- F: a can without a tab is drunk as it always was
	var plain: MeshInstance3D = mk_can.call(false)
	plain.global_transform = Transform3D(tilt, Vector3.ZERO)
	plain.global_transform = Transform3D(tilt, mouth - plain.global_transform * topl)
	vb.rit_drink = 0.0
	step.call(plain, rh, 75)
	print("F1 a can with no tab: drink timer ", snappedf(vb.rit_drink, 0.1), " (want 1.2)")
	# ---- G: a half-lifted tab is put right when the can is let go of; an open can stays open
	var can2: MeshInstance3D = mk_can.call(true)
	can2.global_transform = Transform3D(Basis.from_scale(Vector3.ONE * 0.4), Vector3(1.0, 1.2, -2.0))
	var gw2: Vector3 = can2.global_transform * (can2.get_node("beer can_tab").transform * vb.BEER_TAB_GRIP)
	put_reach.call(lh, gw2 + Vector3(0.0, 0.1, 0.0)); lh.grip_sq = false; step.call(can2, rh, 2)
	lh.grip_sq = true; step.call(can2, rh, 2)
	put_reach.call(lh, gw2 + Vector3(0.0, 0.1, 0.0) + can2.global_transform.basis.y.normalized() * (0.02 * ws)); step.call(can2, rh, 2)
	var mid: float = tab_ang.call(can2)
	vb._beer_tab_reset()
	print("G1 half lifted, then the can is put back: tab was ", snappedf(mid, 0.01), " (want about -0.86) now ", snappedf(tab_ang.call(can2), 0.01), " (want 0) state ", vb.beer_tab_state, " (want 0)")
	lh.grip_sq = false; lh.holding = false; vb.rit_hand2 = null
	vb._beer_tab_reset()
	print("G2 the open can taken again: ", step.call(can, rh, 1) == 0, " (want true: it goes on to the drinking part at once) still open ", can.has_meta("vrb_beer_open"), " (want true)")
	# ---- H: the sound
	var snd = vb._beer_pop_stream()
	print("H1 the pop sound: ", snd is AudioStreamWAV, " (want true) bytes ", snd.data.size() > 10000, " (want true) the same one again ", vb._beer_pop_stream() == snd, " (want true)")
	quit()
