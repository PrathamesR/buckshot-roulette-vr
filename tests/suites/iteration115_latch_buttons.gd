extends SceneTree
# (iteration 115) (A) a hand at the gun when the shot builds up is stuck to it without a squeeze and stays until the gun goes down; a hand away from it
# is not; the latched hand does not turn the gun. (B) the controller-model buttons float in the hand set-up room and are pressed by touching them.
var vb
func setup(v) -> void:
	root.add_child(v); v.set_process(false); v.set_physics_process(false)
	v.fx_root = Node3D.new(); root.add_child(v.fx_root)
	v._make_gun_label(); v._make_hint_label(); v._make_ring()
	v.origin = XROrigin3D.new(); v.xr_cam = XRCamera3D.new(); v.origin.add_child(v.xr_cam); root.add_child(v.origin)
	v.left_hand = v._make_hand("left", Color.BLUE)
	v.right_hand = v._make_hand("right", Color.RED)
	v._make_dot()
	v._make_pause()
	v._load_hand_resources()
	v._rebuild_hand_visuals()
func _initialize():
	vb = load("@MOD@").new()
	setup(vb)
	vb.world_scale = 1.0
	vb.seat = vb._def_seat()
	vb.xr_cam.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 1.5, 0.0))
	var lh = vb.left_hand
	var rh = vb.right_hand
	lh.was_active = true; rh.was_active = true
	var scene := Node3D.new(); scene.name = "main"; root.add_child(scene); vb.cur_scene = scene
	var vp := SubViewport.new(); root.add_child(vp); vb.xr_vp = vp
	DirAccess.remove_absolute(vb.SETTINGS_PATH)
	vb.t_alive = 10.0

	# ---- A
	var gp := Node3D.new(); root.add_child(gp)
	vb.gun_prop = gp
	vb.gun_pairs = [[Node3D.new(), Node3D.new()]]
	rh.grip.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 1.2, -0.3))
	gp.global_transform = rh.grip.global_transform
	vb.gun_muzzle = Vector3(0.0, 1.2, -1.0)
	vb.gun_hand = rh; rh.holding = true
	vb.gun_state = 2; vb.gun_banged = false
	lh.grip_sq = false
	lh.grip.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.5, 1.2, -0.5))   # 50 cm off to the side
	vb._gun_sup_update(rh, false, 0.016)
	print("A1 a hand away from the gun is not stuck to it: ", vb.gun_sup_hand == null, " (want true)")
	lh.grip.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.03, 1.2, -0.5))  # under the barrel, no squeeze
	vb._gun_sup_update(rh, false, 0.016)
	print("A2 (117) at the barrel without the grip held: not stuck: ", vb.gun_sup_hand == null, " (want true)")
	lh.grip_sq = true
	vb._gun_sup_update(rh, false, 0.016)
	print("A2b with the grip held it holds: ", vb.gun_sup_hand == lh, " (want true)")
	vb.gun_banged = true
	for k in 30:
		vb._gun_sup_update(rh, false, 0.05)
	print("A3 1.5 s more with the grip held after the bang: still on the gun: ", vb.gun_sup_hand == lh, " (want true)")
	lh.grip_sq = false
	for k in 8:
		vb._gun_sup_update(rh, false, 0.05)
	print("A3b (117) the grip let go: it lets go of the gun: ", vb.gun_sup_hand == null, " (want true)")
	lh.grip_sq = true; lh.holding = false
	vb.gun_banged = false
	vb._gun_sup_update(rh, false, 0.016)
	vb.gun_banged = true
	vb.gun_state = 4
	lh.grip.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.15, 1.2, -0.5))    # 12 cm off: still on
	vb._gun_sup_update(rh, false, 0.05)
	print("A4 carrying the gun down (4), the real hand 12 cm off: still on the gun: ", vb.gun_sup_hand == lh, " (want true)")
	lh.grip.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.6, 1.0, 0.0))     # far away
	vb._gun_sup_update(rh, false, 0.05)
	print("A4b (117) the real hand far off (more than 30 cm): it lets go: ", vb.gun_sup_hand == null, " (want true)")
	lh.holding = false
	vb._gun_sup_update(rh, false, 0.016)
	vb.gun_sup_hand = lh; lh.holding = true
	vb.gun_state = 5
	vb._update_gun(0.016)
	print("A5 put down: it lets go: ", vb.gun_sup_hand == null, " soft=", vb.gun_sup_soft, " (want true false)")
	# the latched hand only rides along: the gun does not turn toward it
	gp = Node3D.new(); root.add_child(gp); gp.global_transform = rh.grip.global_transform
	vb.gun_prop = gp; vb.gun_hand = rh; vb.gun_pairs = [[MeshInstance3D.new(), MeshInstance3D.new()]]
	vb.gun_state = 2; vb.gun_banged = false; lh.holding = false; lh.grip_sq = true
	lh.grip.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.03, 1.2, -0.5))
	vb._gun_sup_update(rh, false, 0.016)
	lh.grip.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.3, 1.4, -0.5))
	vb.gun_sup_ok = false
	var gmn := Node3D.new(); root.add_child(gmn); vb.gun_main = gmn
	vb._gun_pose(rh, 0.016)
	print("A6 the latched hand moved: the two-hand aim is not used: ", vb.gun_sup_ref == null and not vb.gun_sup_ok, " (want true)")
	vb._gun_sup_drop()
	vb.gun_pairs = []; vb.gun_state = 0; vb.gun_hand = null; rh.holding = false; lh.holding = false

	# ---- B (134: the panel has only the hand's rows; the room opens straight into them)
	vb._pause_open()
	vb._hand_cfg_start()
	print("B1 the room has the floating buttons: ", vb.hcb_btns.size(), " (want 13), the info line: ", vb.hcb_info != null, ", step ", vb.hand_cfg_step, " (want 3)")
	var e: Array = vb.hcb_btns[3]
	print("B2 button 3 is ", e[0], " (want hmove:3)")
	var h0: Vector3 = vb.hand_off
	var target: Vector3 = vb.hcb_root.global_transform * Vector3((e[2] as Vector2).x, (e[2] as Vector2).y, 0.0)
	rh.grip.global_transform = Transform3D(Basis.IDENTITY, target + Vector3(0.0, 0.0, 0.06))     # its front (6 cm ahead) touches the button
	vb._hcb_tick(0.016)
	print("B3 touching UP with the controller: ", vb.hand_off - h0, " (want (0, 5, 0))")
	vb._hcb_tick(0.3)
	print("B4 staying on it does not repeat: ", vb.hand_off - h0, " (want (0, 5, 0))")
	rh.grip.global_transform = Transform3D(Basis.IDENTITY, Vector3(5.0, 5.0, 5.0))
	vb._hcb_tick(0.3)
	rh.grip.global_transform = Transform3D(Basis.IDENTITY, target + Vector3(0.0, 0.0, 0.06))
	vb._hcb_tick(0.3)
	print("B5 away and back: one more step: ", vb.hand_off - h0, " (want (0, 10, 0))")
	print("B6 the info line shows it: ", vb.hcb_info.text.contains("up %+d" % int(vb.hand_off.y)), " (want true)")
	vb._hand_cfg_tick(0.016)
	var none_seen := true
	for arr in [vb.hand_cfg_ghosts, vb.hand_cfg_balls, vb.hand_cfg_ctrls]:
		for g in arr:
			if (g as Node3D).visible:
				none_seen = false
	print("B7 no glowing hands, marks or controller models are shown: ", none_seen, " (want true)")
	var rst: Array = vb.hcb_btns[12]
	rh.grip.global_transform = Transform3D(Basis.IDENTITY, vb.hcb_root.global_transform * Vector3((rst[2] as Vector2).x, (rst[2] as Vector2).y, 0.0) + Vector3(0.0, 0.0, 0.06))
	vb._hcb_tick(0.3)
	print("B8 HAND RESET: ", vb.hand_off == vb.HAND_DEFAULT_MM, " ", vb.hand_tilt_deg == vb.HAND_DEFAULT_TILT_DEG, " (want true true)")
	vb._hand_cfg_end(false)
	print("B9 the buttons go with the room: ", vb.hcb_btns.is_empty(), " (want true)")
	print("B10 the Hands page has no controller rows: ", not vb.pause_rows.has("hcmove"), " (want true)")
	vb._pause_close()
	quit()
