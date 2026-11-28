extends SceneTree
# (iteration 109) (A) the pause menu has no gaps and the Dev settings page holds the tuning items; (B) the hand set-up shows each controller where it really is;
# (D) easier hand poses: hands up, middle finger, wave, victory; (E) ENTER waits 250 ms.
var vb
func mk(src: String) -> Object:
	var gs := GDScript.new()
	gs.source_code = src
	gs.reload()
	return gs.new()
func _initialize():
	vb = load("@MOD@").new()
	vb.hand_cfg_glove = true          # (134) these tests are about the glove matching
	root.add_child(vb); vb.set_process(false); vb.set_physics_process(false)
	vb.fx_root = Node3D.new(); root.add_child(vb.fx_root)
	vb._make_gun_label(); vb._make_hint_label(); vb._make_ring()
	vb.origin = XROrigin3D.new(); vb.xr_cam = XRCamera3D.new(); vb.origin.add_child(vb.xr_cam); root.add_child(vb.origin)
	vb.left_hand = vb._make_hand("left", Color.BLUE)
	vb.right_hand = vb._make_hand("right", Color.RED)
	vb._make_dot()
	vb._make_pause()
	vb._load_hand_resources()
	vb._rebuild_hand_visuals()
	var ws := 2.0
	vb.world_scale = ws
	vb.seat = vb._def_seat()
	vb.xr_cam.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 1.5, 0.0))
	var lh = vb.left_hand
	var rh = vb.right_hand
	lh.was_active = true; rh.was_active = true
	var scene := Node3D.new(); scene.name = "main"; root.add_child(scene); vb.cur_scene = scene
	var vp := SubViewport.new(); root.add_child(vp); vb.xr_vp = vp
	DirAccess.remove_absolute(vb.SETTINGS_PATH)
	vb.t_alive = 10.0

	# ---- A: the menu: rows stacked without gaps; the Dev settings page
	vb._pause_open()
	vb._pause_pressed("tab:vr")
	var worst := 0.0
	var pages_seen := []
	var dev_ids := []
	var other_ids := []
	for pgd in vb.PAUSE_PAGES:
		var ys := []
		var ids := []
		for rowd in (pgd[2] as Array):
			var rn: Control = vb.pause_rows[str(rowd[1])]
			if rn.visible:
				ys.append(rn.position.y)
				ids.append(str(rowd[1]))
		ys.sort()
		for i in ys.size():
			var want: float = vb.PM_TOP + float(i) * vb.PM_ROW_H
			worst = maxf(worst, absf(float(ys[i]) - want))
		pages_seen.append(str(pgd[0]) + ":" + str(ys.size()))
		if str(pgd[0]) == "dev":
			dev_ids = ids
		elif ["look", "items", "hands"].has(str(pgd[0])):
			other_ids.append_array(ids)
	var overlap := []
	for id in dev_ids:
		if other_ids.has(id):
			overlap.append(id)
	print("A1 on every page the shown rows sit one under the other from the top (largest deviation ", snappedf(worst, 0.1), " px, want 0): ", worst < 0.5, " ", pages_seen)
	dev_ids.sort()
	print("A2 the Dev settings page holds ", dev_ids, " (want room; 140: the player choices moved to Display / Controls, Letter brightness gone); none of them is on the Display / Items / Hands pages: ", overlap.is_empty())
	var dev_label := ""
	for r in vb.PAUSE_PAGES:
		if str(r[0]) == "dev":
			dev_label = str(r[1])
	print("A3 the page is called ", dev_label, " (want DEV SETTINGS), it is the last VR tab: ", vb.PAUSE_VR_TABS[vb.PAUSE_VR_TABS.size() - 1] == "dev")

	# ---- B: the hand set-up shows the controllers
	vb._hand_cfg_start()
	var n_ctrl: int = vb.hand_cfg_ctrls.size()
	var n_line: int = vb.hand_cfg_lines.size()
	lh.grip.global_transform = Transform3D(Basis(Vector3.UP, deg_to_rad(20.0)), Vector3(-0.25, 1.2, -0.45))
	rh.grip.global_transform = Transform3D(Basis(Vector3.UP, deg_to_rad(-30.0)), Vector3(0.3, 1.1, -0.5))
	vb._hand_cfg_tick(0.016)
	var at_ok := true
	for i in n_ctrl:
		var hh = lh if i == 0 else rh
		var raw: Transform3D = vb._hand_raw_world(hh)
		at_ok = at_ok and (vb.hand_cfg_ctrls[i] as Node3D).visible and (vb.hand_cfg_ctrls[i] as Node3D).global_position.distance_to(raw.origin) < 0.001
	print("B1 the set-up has ", n_ctrl, " controllers and ", n_line, " lines (want 2 and 2); each controller stands exactly where its tracked controller is: ", at_ok)
	var aim_ok := true
	for i in n_line:
		var ln: Node3D = vb.hand_cfg_lines[i]
		var gt: Transform3D = vb._hand_goal("left" if i == 0 else "right")
		var rw: Transform3D = vb._hand_raw_world(lh if i == 0 else rh)
		aim_ok = aim_ok and ln.global_position.distance_to((gt.origin + rw.origin) * 0.5) < 0.01
	print("B2 the yellow line runs from the controller to the glowing hand's grip point: ", aim_ok)
	lh.was_active = false
	vb._hand_cfg_tick(0.016)
	print("B3 a controller that is not tracked is not drawn: ", not (vb.hand_cfg_ctrls[0] as Node3D).visible, " (want true), the other still is: ", (vb.hand_cfg_ctrls[1] as Node3D).visible)
	lh.was_active = true
	vb._hand_cfg_end(false)
	vb._pause_close()
	print("B4 leaving the set-up frees them: ", vb.hand_cfg_ctrls.is_empty() and vb.hand_cfg_lines.is_empty(), " (want true)")


	# ---- D: easier poses
	var rhh = rh
	var reset := func():
		vb.wave_s.clear(); vb.victory_s.clear(); vb.handsup_s.clear(); vb.flip_latch.clear()
		for h in [lh, rh]:
			h.grip_sq = false; h.grip_only = false; h.thumb_press = false; h.thumb_on = false; h.near_poke = false; h.holding = false; h.trig_sq = false
			h.touch_ok = true
	reset.call()
	vb.hand_cfg_on = false
	vb.ui_active = false
	vb.pause_open = false
	vb.xr_cam.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 1.5, 0.0))
	print("D1 hold times (s): wave ", vb.WAVE_HOLD_S, " (want 0.3 at most), hands up ", vb.HANDSUP_HOLD_S, " (want 0.15 at most), middle finger ", vb.FLIP_HOLD_S, " (want 0.12 at most), victory ", vb.VICTORY_HOLD_S, " (want 0.12 at most)")
	var palm_out := Basis(Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(0, -1, 0))
	var step := func(hand, bas: Basis, p: Vector3, press: bool) -> bool:
		vb.t_alive += 0.1
		hand.thumb_press = press
		hand.thumb_on = press
		hand.grip.global_transform = Transform3D(bas, p)
		return vb._victory_gesture(hand, false, false)
	# the victory sign: hand low, at the side of the body, not turned
	var spots := {"low in front": Vector3(0.0, 0.9, -0.4), "at the hip": Vector3(0.3, 0.6, -0.2), "beside the head": Vector3(0.4, 1.5, 0.0)}
	var res := []
	for k in spots:
		reset.call()
		var on_at := 0
		for i in 5:
			if step.call(rh, Basis.IDENTITY, spots[k], true) and on_at == 0:
				on_at = i + 1
		res.append(k + ": frame " + str(on_at))
	print("D2 the victory sign needs no raised or turned hand (want frame 3 each): ", res)
	reset.call()
	var up := func(h, bas: Basis, x: float, y: float) -> void:
		h.grip.global_transform = Transform3D(bas, Vector3(x, y, -0.3))
	var palm_out_l := Basis(Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, -1, 0))
	var hs_on := 0
	for i in 6:
		vb.t_alive += 0.1
		up.call(rh, palm_out, 0.3, 1.25); up.call(lh, palm_out_l, -0.3, 1.25)            # shoulder height: 25 cm under the eyes
		var a: bool = vb._handsup_gesture(rh)
		var b: bool = vb._handsup_gesture(lh)
		if a and b and hs_on == 0:
			hs_on = i + 1
	print("D3 both hands up only at shoulder height (25 cm under the eyes): on from frame ", hs_on, " (want 3)")
	# hands that are not up stay off
	reset.call()
	var lowhs := 0
	for i in 8:
		vb.t_alive += 0.1
		up.call(rh, palm_out, 0.3, 0.7); up.call(lh, palm_out_l, -0.3, 0.7)
		lowhs += 1 if (vb._handsup_gesture(rh) and vb._handsup_gesture(lh)) else 0
	print("D4 hands at the waist (80 cm under the eyes) are not 'hands up': ", lowhs == 0, " (want true)")
	# the wave: two swings are enough
	reset.call()
	var w_at := 0
	for i in 8:
		vb.t_alive += 0.1
		rh.grip.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0 if i == 0 else (0.08 if i % 2 == 1 else -0.08), 1.3, -0.45))
		if vb._wave_gesture(rh, false) and w_at == 0:
			w_at = i + 1
	print("D5 a wave with 8 cm swings, hand 20 cm under the eyes: waving from frame ", w_at, " (want 5 or sooner: under half a second)")

	# ---- E: ENTER waits 250 ms
	print("E1 the gap is ", vb.KEY_ENTER_GAP_S * 1000.0, " ms (want 250)")
	quit()
