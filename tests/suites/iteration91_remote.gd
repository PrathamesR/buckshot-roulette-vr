extends SceneTree
# (iteration 91) The multiplayer remote: three random buttons glow one after the other and the other hand has to press them to power it on.
var vb
func mk(src: String) -> Object:
	var gs := GDScript.new()
	gs.source_code = src
	gs.reload()
	return gs.new()
func mk_remote(parent: Node3D, pos: Vector3, nbtn: int, with_led: bool) -> Node3D:
	var p := Node3D.new(); p.name = "item parent_indicator remote"; parent.add_child(p); p.global_position = pos
	var ind = mk("extends Node\nvar lerpEnabled := true\n"); p.add_child(ind)
	var br = mk("extends Node\nvar interactionAlias := \"item\"\nvar itemName := \"indicator remote\"\nvar interactionAllowed := true\nvar interactionInvalid := false\nvar grid_index := 0\n")
	br.name = "mp_interaction branch"; p.add_child(br); p.move_child(br, 1)
	var body := MeshInstance3D.new(); body.name = "mesh_indicator remote"; var bb := BoxMesh.new(); bb.size = Vector3(3, 0.6, 1.2); body.mesh = bb; p.add_child(body)
	var bp := Node3D.new(); bp.name = "indicator remote button parent"; body.add_child(bp)
	for i in nbtn:
		var m := MeshInstance3D.new(); m.name = "button " + str(i + 1); var mb := BoxMesh.new(); mb.size = Vector3(0.22, 0.12, 0.22); m.mesh = mb
		bp.add_child(m); m.position = Vector3(-0.9 + 0.3 * (i % 4), 0.35, -0.3 + 0.3 * (i / 4))
	if with_led:
		var led := MeshInstance3D.new(); led.name = "indicator remote LED"; var lb := BoxMesh.new(); lb.size = Vector3(0.1, 0.1, 0.1); led.mesh = lb; body.add_child(led); led.position = Vector3(0.9, 0.35, 0.0)
	return p
func _initialize():
	vb = load("@MOD@").new()
	root.add_child(vb); vb.set_process(false); vb.set_physics_process(false)
	vb.fx_root = Node3D.new(); root.add_child(vb.fx_root)
	vb._make_gun_label(); vb._make_hint_label(); vb._make_ring()
	vb.origin = XROrigin3D.new(); vb.xr_cam = XRCamera3D.new(); vb.origin.add_child(vb.xr_cam); root.add_child(vb.origin)
	vb.left_hand = vb._make_hand("left", Color.BLUE)
	vb.right_hand = vb._make_hand("right", Color.RED)
	var ws := 13.2
	vb.world_scale = ws
	var scene := Node3D.new(); scene.name = "mp_main"; root.add_child(scene)
	current_scene = scene
	vb.cur_scene = scene
	vb.t_alive = 5.0
	vb.xr_cam.global_transform = Transform3D(Basis(Vector3.UP, deg_to_rad(90.0)), Vector3(10, 9, 0))
	var inst := Node3D.new(); inst.name = "user instance_main1"; scene.add_child(inst)
	var props = mk("extends Node\nvar socket_number := 2\nvar is_active := true\nvar instance_root\nvar item_interaction\nvar is_stealing_item := false\n")
	props.name = "user_properties"; inst.add_child(props); props.instance_root = inst
	var ii = mk("extends Node\nvar used := []\nfunc InteractWithItemRequest(p, st := false):\n\tused.append(str(p.get_child(1).itemName))\n")
	root.add_child(ii); props.item_interaction = ii
	vb.mp_props = props
	var rh = vb.right_hand
	var lh = vb.left_hand
	for h in [lh, rh]:
		h.was_active = true; h.holding = false
	var put_tip = func(h, wp: Vector3):
		h.grip.global_transform = Transform3D(Basis.IDENTITY, wp - h.tip_local * ws)
	put_tip.call(lh, Vector3(-30, 0, 0))
	var slot := Node3D.new(); slot.name = "slot"; scene.add_child(slot)
	var tick = func(n: int, dt := 0.1, trig := false):
		for i in n:
			vb.t_alive += dt
			vb._mph_item_tick(dt, trig)
	# ---- A: the remote in the right hand: the buttons are found, three are picked, the first one glows
	var remote := mk_remote(slot, Vector3(3, 4.6, 2.9), 8, true)
	rh.grip.global_transform = Transform3D(Basis.IDENTITY, Vector3(3, 4.6, 2.9))
	vb._mph_take(rh, remote, "item"); rh.grip_sq = true
	vb.mpr_rng.seed = 7
	tick.call(1)
	var seq: Array = vb.mpr_seq.duplicate()
	var distinct := {}
	for k in seq:
		distinct[k] = true
	var btns: Array = vb.mpr_btns
	var glow_ok: bool = btns.size() == 8 and (btns[seq[0]] as MeshInstance3D).material_override == vb.mpr_mat
	for i in 8:
		if i != seq[0] and (btns[i] as MeshInstance3D).material_override != null:
			glow_ok = false
	print("A1 remote taken: buttons found=", btns.size(), " (want 8) to press=", seq.size(), " (want 3) all different=", distinct.size() == 3, " (want true) light found=", vb.mpr_led != null, " (want true) only the first glows=", glow_ok, " (want true) note up=", vb.hint_label.visible, " (want true)")
	# ---- B: the trigger and the thumb no longer use it
	tick.call(6, 0.1, true)
	rh.ax_down = true; tick.call(3); rh.ax_down = false
	print("B1 trigger and thumb: used=", ii.used.size(), " (want 0) still in the hand=", vb.mph_mode == "item", " (want true)")
	# ---- C: a wrong button only buzzes; the right one counts
	var wrong := 0
	for i in 8:
		if not (i in seq):
			wrong = i
			break
	var tip_to = func(i: int):
		var m: MeshInstance3D = vb.mpr_btns[i]
		put_tip.call(lh, m.global_transform * m.mesh.get_aabb().get_center())
	tip_to.call(wrong); tick.call(1, 0.016)
	var wpos_down: bool = (vb.mpr_btns[wrong] as MeshInstance3D).position.y < vb.mpr_home[vb.mpr_btns[wrong]].y - 0.01
	print("C1 a wrong button: step ", vb.mpr_step, " (want 0) it went down=", wpos_down, " (want true) used=", ii.used.size(), " (want 0)")
	tick.call(3, 0.1)
	print("C2 it comes back up: ", (vb.mpr_btns[wrong] as MeshInstance3D).position.is_equal_approx(Vector3(-0.9 + 0.3 * (wrong % 4), 0.35, -0.3 + 0.3 * (wrong / 4))), " (want true)")
	put_tip.call(lh, Vector3(-30, 0, 0)); tick.call(1, 0.016)
	tip_to.call(seq[0]); tick.call(1, 0.016)
	print("C3 the glowing one: step ", vb.mpr_step, " (want 1) it no longer glows=", (btns[seq[0]] as MeshInstance3D).material_override == null, " (want true) the next one glows=", (btns[seq[1]] as MeshInstance3D).material_override == vb.mpr_mat, " (want true)")
	tick.call(5, 0.016)
	print("C4 the tip stays in it: step ", vb.mpr_step, " (want 1: one press only)")
	# ---- D: the next two; the light comes on, then the remote is used
	put_tip.call(lh, Vector3(-30, 0, 0)); tick.call(1, 0.016)
	tip_to.call(seq[1]); tick.call(1, 0.016)
	put_tip.call(lh, Vector3(-30, 0, 0)); tick.call(1, 0.016)
	tip_to.call(seq[2]); tick.call(1, 0.016)
	var led_on: bool = vb.mpr_led != null and (vb.mpr_led as MeshInstance3D).material_override != null
	print("D1 the third press: step ", vb.mpr_step, " (want 3) light on=", led_on, " (want true) not used yet=", ii.used.size() == 0, " (want true)")
	var led_ref: MeshInstance3D = vb.mpr_led
	tick.call(8, 0.1)
	print("D2 a moment later: the game's use request=", ii.used.size() == 1 and str(ii.used[0]) == "indicator remote", " (want true) remote hidden=", not remote.visible, " (want true) the sequence is over=", vb.mpr_inst == null and vb.mpr_btns.is_empty(), " (want true) hand free=", not rh.holding, " (want true)")
	print("D3 the remote as the game made it: light back=", led_ref.material_override == null, " (want true) every button back=", btns.all(func(b): return b.material_override == null and b.position.y == 0.35), " (want true)")
	put_tip.call(lh, Vector3(-30, 0, 0)); rh.grip_sq = false
	# ---- E: a press in the first moments does not count; the other hand busy does not press
	ii.used.clear()
	remote.visible = true; vb.mpi_wait = null
	var remote2 := mk_remote(slot, Vector3(3, 4.6, 2.9), 8, true)
	remote2.global_position = Vector3(3, 4.6, 2.9)
	vb._mph_take(rh, remote2, "item"); rh.grip_sq = true
	vb.mpr_rng.seed = 11
	tick.call(1, 0.01)
	var s2: Array = vb.mpr_seq.duplicate()
	var b2: Array = vb.mpr_btns
	var tip_to2 = func(i: int):
		var m: MeshInstance3D = vb.mpr_btns[i]
		put_tip.call(lh, m.global_transform * m.mesh.get_aabb().get_center())
	tip_to2.call(s2[0]); tick.call(1, 0.01)
	print("E1 pressed in the first moments: step ", vb.mpr_step, " (want 0)")
	put_tip.call(lh, Vector3(-30, 0, 0)); tick.call(8, 0.1)
	lh.holding = true
	tip_to2.call(s2[0]); tick.call(1, 0.016)
	print("E2 the other hand is busy: step ", vb.mpr_step, " (want 0)")
	lh.holding = false
	# ---- F: let go of the remote in the middle: everything is put back
	put_tip.call(lh, Vector3(-30, 0, 0)); tick.call(1, 0.016)
	tip_to2.call(s2[0]); tick.call(1, 0.016)
	var mid_glow: bool = (b2[s2[1]] as MeshInstance3D).material_override != null
	rh.grip_sq = false; tick.call(1, 0.016)
	print("F1 half way, then put back: it was glowing=", mid_glow, " (want true) now: mode '", vb.mph_mode, "' (want '') every button back=", b2.all(func(b): return b.material_override == null), " (want true) sequence cleared=", vb.mpr_btns.is_empty() and vb.mpr_inst == null, " (want true) used=", ii.used.size(), " (want 0)")
	put_tip.call(lh, Vector3(-30, 0, 0))
	# ---- G: a model with too few separate buttons is used the old way
	var remote3 := mk_remote(slot, Vector3(3, 4.6, 2.9), 1, false)
	remote3.global_position = Vector3(3, 4.6, 2.9)
	vb._mph_take(rh, remote3, "item"); rh.grip_sq = true
	tick.call(4, 0.1)
	print("G1 one button only: found ", vb.mpr_btns.size(), " (want 0)")
	tick.call(1, 0.016, true)
	print("G2 so the trigger still uses it: ", ii.used.size() == 1, " (want true)")
	quit()
