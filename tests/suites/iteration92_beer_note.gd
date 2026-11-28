extends SceneTree
# (iteration 92) The shut can's note ("open the pull tab first") stands in front of the eyes and stays up for the first seconds, or while the can is near the face.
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
	var can: MeshInstance3D = mk_can.call(true)
	can.scale = Vector3.ONE * 0.4
	put_reach.call(lh, Vector3(-5.0, 0.5, 3.0))
	var asked = func(par: Node3D, n: int) -> int:
		var c := 0
		for i in n:
			vb.hint_used = false
			step.call(par, rh, 1)
			if vb.hint_used:
				c += 1
		return c
	var cam: Vector3 = vb.xr_cam.global_position
	# the can held out in front, 60 cm from the mouth, just taken
	can.global_transform = Transform3D(Basis.from_scale(Vector3.ONE * 0.4), cam + Vector3(0.0, -0.3 * ws, -0.6 * ws) - Vector3(0.0, 1.0, 0.0))
	vb.item_t = 1.0
	var n1: int = asked.call(can, 10)
	var hp: Vector3 = vb.hint_label.global_position
	print("N1 a shut can just taken, held out at arm's length: the note was asked for ", n1, " of 10 frames (want 10), it stands ", snappedf((hp - cam).length() / ws, 0.01), " m from the eyes (want 0.55), in front=", (hp - cam).dot(-vb.xr_cam.global_transform.basis.z) > 0.0, " (want true), text=", vb.hint_label.text.replace("\n", " / "))
	vb.item_t = 9.0
	print("N2 nine seconds on, the can still out at arm's length: asked for ", asked.call(can, 10), " of 10 frames (want 0)")
	var mouth: Vector3 = cam - vb.xr_cam.global_transform.basis.y * (0.06 * ws)
	can.global_transform = Transform3D(Basis.from_scale(Vector3.ONE * 0.4) , Vector3.ZERO)
	can.global_transform = Transform3D(can.global_transform.basis, mouth + Vector3(0.0, -0.2 * ws, 0.0) - can.global_transform * vb.item_loc.get_center())
	print("N3 nine seconds on, the can 20 cm below the mouth: asked for ", asked.call(can, 10), " of 10 frames (want 10)")
	vb.tut_enabled = false
	print("N3b (93) the tutorial messages are off: asked for ", asked.call(can, 10), " of 10 frames (want 0)")
	vb.tut_enabled = true
	print("N3c (93) back on: asked for ", asked.call(can, 10), " of 10 frames (want 10), the beer word is new ", vb._tut_new("beer_tab"), " (want true)")
	vb.item_t = 9.0
	can.global_transform = Transform3D(Basis.from_scale(Vector3.ONE * 0.4), Vector3(0.0, 1.6, -3.0))
	var open_can: MeshInstance3D = mk_can.call(true)
	open_can.scale = Vector3.ONE * 0.4
	open_can.set_meta("vrb_beer_open", true)
	open_can.global_transform = Transform3D(Basis.from_scale(Vector3.ONE * 0.4), cam + Vector3(0.0, -0.3 * ws, -0.6 * ws) - Vector3(0.0, 1.0, 0.0))
	vb.item_t = 1.0
	print("N4 an OPEN can just taken: the note is not asked for (", asked.call(open_can, 10), " of 10 frames, want 0)")
	quit()
