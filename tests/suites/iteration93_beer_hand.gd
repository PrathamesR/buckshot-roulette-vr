extends SceneTree
# (iteration 93) The beer can tab: the pinching hand is fixed to the tab and turns up with it.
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
	# ---- B: a hand far from the tab does nothing; one at the tab, squeezing, pinches it
	can.global_transform = Transform3D(Basis.from_scale(Vector3.ONE * 0.4), Vector3(1.0, 1.2, -2.0))
	var grip_w: Vector3 = can.global_transform * (can.get_node("beer can_tab").transform * vb.BEER_TAB_GRIP)
	put_reach.call(lh, grip_w + Vector3(1.5, 0.0, 0.0)); lh.grip_sq = false
	step.call(can, rh, 3)
	lh.grip_sq = true; step.call(can, rh, 2)
	lh.grip_sq = false; step.call(can, rh, 2)
	put_reach.call(lh, grip_w + Vector3(0.0, 0.1, 0.0)); lh.grip_sq = false
	step.call(can, rh, 3)
	var framed_before: int = vb.poke_boxes.size()
	step.call(can, rh, 1)
	lh.grip_sq = true; step.call(can, rh, 2)
	step.call(can, rh, 30)                                   # (iteration 107) the hand glides onto the tab first (0.12 s)
	var tabn: Node3D = can.get_node("beer can_tab")
	var rel0: Transform3D = tabn.global_transform.affine_inverse() * lh.visual.global_transform
	var pk: Vector3 = vb.INV_PINCH_AT
	pk.x = -pk.x                                            # the left hand
	var tip_w: Vector3 = lh.visual.global_transform * pk
	var tab_w: Vector3 = tabn.global_transform * vb.BEER_TAB_GRIP
	print("T0 (107) the point between the thumb tip and the index tip is on the tab's grip point: ", tip_w.distance_to(tab_w) < 0.002, " (want true)")
	print("T1 pinched: the hand is attached (its place on the tab is remembered): ", vb.beer_tab_rel.is_equal_approx(rel0), " (want true)")
	var up: Vector3 = can.global_transform.basis.y.normalized()
	var lift = func(frac_m: float):
		put_reach.call(lh, grip_w + Vector3(0.0, 0.1, 0.0) + up * (frac_m * ws))
	lift.call(0.014); step.call(can, rh, 2)
	var rel1: Transform3D = tabn.global_transform.affine_inverse() * lh.visual.global_transform
	print("T2 lifted 1.4 cm: the tab has turned ", snappedf(tab_ang.call(can), 0.01), " (want about -0.61) and the hand is still on it, the same place in the tab's space: ", rel1.is_equal_approx(rel0), " (want true)")
	var ctrl_to_hand: float = lh.grip.global_transform.origin.distance_to(lh.visual.global_transform.origin)
	print("T3 the hand follows the tab, not the controller: it is away from the controller now: ", ctrl_to_hand > 0.01 * ws, " (want true)")
	lift.call(0.02); step.call(can, rh, 2)
	var rel2: Transform3D = tabn.global_transform.affine_inverse() * lh.visual.global_transform
	print("T4 lifted further: still the same place on the tab: ", rel2.is_equal_approx(rel0), " (want true), tab angle ", snappedf(tab_ang.call(can), 0.01), " (want about -0.86)")
	lh.grip_sq = false; step.call(can, rh, 2)
	var vis_before: Transform3D = lh.visual.global_transform
	step.call(can, rh, 5)
	print("T5 let go: the hand is no longer moved by the tab: ", lh.visual.global_transform.is_equal_approx(vis_before), " (want true), state ", vb.beer_tab_state, " (want 0)")
	quit()
