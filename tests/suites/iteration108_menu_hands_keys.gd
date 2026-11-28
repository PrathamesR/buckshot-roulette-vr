extends SceneTree
# (iteration 108) (A) the hand set-up measured end to end: the hand ends up where the glowing hand is; (B) the pause menu's two levels; (C) ENTER waits 250 ms after
# any other name machine key (fingertip and laser); (D) the waiver's put-away animation starts from where the lowered machine is.
var vb
func mk(src: String) -> Object:
	var gs := GDScript.new()
	gs.source_code = src
	gs.reload()
	return gs.new()
func _initialize():
	vb = load("@MOD@").new()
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
	var ws := 13.2
	vb.world_scale = ws
	vb.xr_cam.global_transform = Transform3D(Basis(Vector3.UP, deg_to_rad(30.0)), Vector3(0.0, 1.5 * ws, 0.0))
	var lh = vb.left_hand
	var rh = vb.right_hand
	lh.was_active = true; rh.was_active = true
	var scene := Node3D.new(); scene.name = "main"; root.add_child(scene)
	vb.cur_scene = scene
	vb.t_alive = 10.0
	DirAccess.remove_absolute(vb.SETTINGS_PATH)

	# ---- A: set-up -> stored numbers -> the hand is drawn at the glowing hand (the real chain: _hand_match, _hand_cfg_take, _hand_off_apply)
	var worn := {}
	for h in [lh, rh]:
		var tilt := Basis(Vector3.UP, deg_to_rad(25.0 if h.side == "right" else -15.0)) * Basis(Vector3.RIGHT, deg_to_rad(-20.0))
		var base_goal: Vector3 = vb._hand_goal(h.side).origin
		# the controller is held about 6 cm behind, 3 cm below and 2 cm beside the grip point of the hand (real metres), in its own turned frame
		var o := Vector3(0.02 if h.side == "right" else -0.02, -0.03, 0.06)
		h.grip.global_transform = Transform3D(tilt, base_goal - tilt * (o * ws))
		worn[h.side] = h.grip.global_transform
	var ml: Dictionary = vb._hand_match(lh)
	var mr: Dictionary = vb._hand_match(rh)
	vb.hand_off = Vector3.ZERO
	vb._hand_cfg_take(ml["mm"], mr["mm"])
	for h in [lh, rh]:
		h.grip.global_transform = worn[h.side]                           # the tracking writes the raw pose again
	vb.hand_off_raw.clear(); vb.hand_off_out.clear()
	vb._hand_off_apply()
	var err := []
	for h in [lh, rh]:
		var want: Vector3 = vb._hand_goal(h.side).origin
		err.append(snappedf((h.grip.global_position - want).length() / ws * 1000.0, 0.1))
	print("A1 the numbers (mm) ", vb.hand_off.snapped(Vector3.ONE * 0.1), " turn into a hand drawn at the glowing hand: left off by ", err[0], " mm, right off by ", err[1], " mm (want 0 and 0; each of the two is a bit off because the left and the right differ and the result is their mean)")
	# the same with both held the same way: the mean is exact
	for h in [lh, rh]:
		var tilt2 := Basis(Vector3.RIGHT, deg_to_rad(-20.0))
		var g: Vector3 = vb._hand_goal(h.side).origin
		var o2 := Vector3(0.02 if h.side == "right" else -0.02, -0.03, 0.06)
		h.grip.global_transform = Transform3D(tilt2, g - tilt2 * (o2 * ws))
		worn[h.side] = h.grip.global_transform
	vb.hand_off_raw.clear(); vb.hand_off_out.clear()
	var m2l: Dictionary = vb._hand_match(lh)
	var m2r: Dictionary = vb._hand_match(rh)
	vb.hand_off = Vector3.ZERO
	vb._hand_cfg_take(m2l["mm"], m2r["mm"])
	for h in [lh, rh]:
		h.grip.global_transform = worn[h.side]
	vb.hand_off_raw.clear(); vb.hand_off_out.clear()
	vb._hand_off_apply()
	var err2 := []
	for h in [lh, rh]:
		err2.append(snappedf((h.grip.global_position - vb._hand_goal(h.side).origin).length() / ws * 1000.0, 0.1))
	print("A2 both controllers held alike (the hand's grip point 2 cm beside, 3 cm below and 6 cm behind the controller): the hands are drawn off by ", err2[0], " / ", err2[1], " mm (want 0 / 0), the numbers ", vb.hand_off.snapped(Vector3.ONE * 0.1), " (want (20, -30, -40): sideways, up, forward in mm; the fixed 20 mm move back is part of the 60)")
	vb.hand_off = Vector3.ZERO
	vb.hand_off_raw.clear(); vb.hand_off_out.clear()
	vb.xr_cam.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 1.5 * ws, 0.0))

	# ---- B: the pause menu levels
	vb._pause_open()
	var top := []
	for id in vb.pause_tabs:
		if (vb.pause_tabs[id] as Button).visible:
			top.append(id)
	top.sort()
	print("B1 the menu opens on the first level: tabs ", top, " (want [game, options, vr]), the VR options button reads '", (vb.pause_tabs["vr"] as Button).text, "', page ", vb.pause_page, " (want game)")
	var gm := []
	for r in vb.PAUSE_PAGES:
		if str(r[0]) == "game" or str(r[0]) == "options":
			for row in (r[2] as Array):
				gm.append(str(row[1]))
	print("B2 the first level holds the ordinary options: ", gm, " (want playtest, practice, gamemenu, menu, quit, vol, music, colorblind, greyscale; 142: playtest)")
	vb._pause_pressed("tab:vr")
	var vrt := []
	for id in vb.pause_tabs:
		if (vb.pause_tabs[id] as Button).visible:
			vrt.append(id)
	print("B3 VR options: opens on ", vb.pause_page, " (want look), tabs shown ", vrt.size(), " (want 8: with the Dev settings page, iteration 109), the first one is Back at the top: ", (vb.pause_tabs["back"] as Button).position.y < (vb.pause_tabs["look"] as Button).position.y, " (want true)")
	var plain := true
	var labels := []
	for r in vb.PAUSE_PAGES:
		if ["look", "size", "comfort", "items", "hands", "multi"].has(str(r[0])):
			labels.append(str(r[1]))
	print("B4 the VR pages are named plainly: ", labels, " (want Display, Size & seat, Comfort, Controls, Hands, Multiplayer)")
	vb._pause_pressed("tab:back")
	print("B5 Back: first level again: pause_vr ", vb.pause_vr, " (want false), page ", vb.pause_page, " (want game)")
	vb._pause_close()

	# ---- C: ENTER waits 250 ms after any other key
	var inter = mk("extends Node\nvar activeInteractionBranch\nfunc MainInteractionEvent():\n\tpass\n")
	scene.add_child(inter)
	vb.interaction = inter
	var keysrc := "extends Node\nvar interactionAlias := \"signature machine button\"\nvar signatureButton_letterAlias := \"\"\nvar signatureButton_specialAlias := \"\"\nvar interactionAllowed := true\nvar itemName := \"\"\n"
	var mkkey = func(letter: String, special: String) -> Node:
		var k = mk(keysrc)
		k.signatureButton_letterAlias = letter
		k.signatureButton_specialAlias = special
		scene.add_child(k)
		return k
	var ke = mkkey.call("e", "")
	var kn = mkkey.call("", "enter")
	var kb = mkkey.call("", "backspace")
	vb.key_last_t = -10.0
	var c1: bool = vb._key_enter_wait(kn)
	vb._poke_fire(ke, rh)
	var c2: bool = vb._key_enter_wait(kn)
	var c2b: bool = vb._key_enter_wait(ke)
	vb.t_alive += 0.2
	var c3: bool = vb._key_enter_wait(kn)
	vb.t_alive += 0.07
	var c4: bool = vb._key_enter_wait(kn)
	print("C1 names: ", vb._key_name(ke), " / ", vb._key_name(kn), " / ", vb._key_name(kb), " (want e / enter / backspace); ENTER with no key pressed before: waits ", c1, " (want false)")
	print("C2 0 ms after E: ENTER waits ", c2, " (want true), E itself does not wait ", not c2b, " (want true); 200 ms after: ", c3, " (want true); 270 ms after: ", c4, " (want false)")
	vb.t_alive += 1.0
	vb._poke_fire(kn, rh)
	var c5: bool = vb._key_enter_wait(kn)
	vb._poke_fire(kb, rh)
	vb._poke_fire(kn, rh)
	var c6: bool = vb._key_enter_wait(kn)
	print("C3 pressing ENTER itself starts no wait: ", not c5, " (want true); backspace (any other key) starts one: ", c6, " (want true)")
	# the laser
	vb.t_alive += 1.0
	inter.activeInteractionBranch = kn
	vb.key_last_t = -10.0
	var l1: bool = vb._laser_click_blocked(rh)
	vb.key_last_t = vb.t_alive - 0.02
	var l2: bool = vb._laser_click_blocked(rh)
	vb.t_alive += 0.3
	var l3: bool = vb._laser_click_blocked(rh)
	inter.activeInteractionBranch = ke
	var l4: bool = vb._laser_click_blocked(rh)
	print("C4 laser on ENTER: no key before ", l1, " (want false), 20 ms after a key ", l2, " (want true), 320 ms after ", l3, " (want false); laser on E right after a key is not held back ", not l4, " (want true)")
	# the fingertip loop: a held-over touch of ENTER is tried again (poke_in is cleared), once the gap has passed
	vb.key_last_t = vb.t_alive - 0.02
	var wait_gate: bool = vb._key_enter_wait(kn)
	vb.t_alive += 0.26
	print("C5 ENTER touched 20 ms after a key: held back ", wait_gate, " (want true), the same touch 280 ms later: not held back ", not vb._key_enter_wait(kn), " (want true)")
	print("C6 the gap is ", vb.KEY_ENTER_GAP_S * 1000.0, " ms (want 250)")

	# ---- D: the waiver's put-away animation starts where the lowered machine is
	var mwv := Node3D.new(); scene.add_child(mwv); mwv.global_position = Vector3(0, 1.0, -6)
	var mpar := Node3D.new(); mpar.name = "mpar"; scene.add_child(mpar)
	mpar.transform = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(90.0)).scaled(Vector3(1.0, 1.0, 1.0)), Vector3(0, 0, 0))
	var mach := Node3D.new(); mach.name = "machine"; mpar.add_child(mach); mach.position = Vector3(0, -5.0, -4.0)
	var inner := Node3D.new(); inner.name = "inner"; mach.add_child(inner); inner.position = Vector3(0, 0, 0)
	var mbody := MeshInstance3D.new(); var mbm := BoxMesh.new(); mbm.size = Vector3(3, 1, 2); mbody.mesh = mbm; inner.add_child(mbody)
	var sheet_par := Node3D.new(); sheet_par.name = "sheet_par"; scene.add_child(sheet_par); sheet_par.position = Vector3(1.0, 0.0, 0.0)
	var sheet := Node3D.new(); sheet.name = "sheet"; sheet_par.add_child(sheet)
	var nm34 = load("@MOCKS@/mock_nm34.gd").new(); scene.add_child(nm34)
	var anw := AnimationPlayer.new(); scene.add_child(anw); anw.root_node = anw.get_path_to(scene)
	var anl := AnimationLibrary.new()
	var pick := Animation.new(); pick.length = 2.0; anl.add_animation("pickup waiver", pick)
	var away := Animation.new(); away.length = 1.5
	var t_sheet := away.add_track(Animation.TYPE_POSITION_3D)                   # the letter: outside the machine, absolute local positions
	away.track_set_path(t_sheet, NodePath("sheet_par/sheet"))
	away.position_track_insert_key(t_sheet, 0.0, Vector3(0.0, 2.0, 0.0))
	away.position_track_insert_key(t_sheet, 1.0, Vector3(0.0, 2.0, -4.0))
	var t_in := away.add_track(Animation.TYPE_POSITION_3D)                      # something inside the machine: rides along, left alone
	away.track_set_path(t_in, NodePath("mpar/machine/inner"))
	away.position_track_insert_key(t_in, 0.0, Vector3(0.0, 0.5, 0.0))
	var t_val := away.add_track(Animation.TYPE_VALUE)                           # written as a value track on "position"
	away.track_set_path(t_val, NodePath("sheet_par/sheet:position"))
	away.track_insert_key(t_val, 0.0, Vector3(0.0, 2.0, 0.0))
	anl.add_animation("put away waiver", away)
	anw.add_animation_library("", anl)
	nm34.parent_signatureMachineMainParent = mach; nm34.parent_waiver = mwv; nm34.anim_waiver = anw
	vb.nm_sign = nm34; vb.nm_low_node = null
	mach.visible = false
	vb._nm_lower(0.016)
	mach.visible = true
	for i in 90:
		vb._nm_lower(0.016)
	var drop: float = vb.nm_low_total
	var k0: Vector3 = away.track_get_key_value(t_sheet, 0)
	var k1: Vector3 = away.track_get_key_value(t_sheet, 1)
	var kin: Vector3 = away.track_get_key_value(t_in, 0)
	var kv: Vector3 = away.track_get_key_value(t_val, 0)
	print("D1 the machine came down by ", snappedf(-drop / ws, 0.001), " m; the letter's put-away keys (outside the machine) moved by the same drop: first ", (k0 - Vector3(0.0, 2.0, 0.0)).snapped(Vector3.ONE * 0.001), " second ", (k1 - Vector3(0.0, 2.0, -4.0)).snapped(Vector3.ONE * 0.001), " (want both (0, ", snappedf(drop, 0.001), ", 0)); the key inside the machine unchanged ", kin == Vector3(0.0, 0.5, 0.0), " (want true); the value track ", (kv - Vector3(0.0, 2.0, 0.0)).snapped(Vector3.ONE * 0.001), " (want (0, ", snappedf(drop, 0.001), ", 0))")
	anw.play("put away waiver")
	anw.seek(0.0, true)
	print("D2 the letter starts its put-away ", snappedf(sheet.global_position.y, 0.001), " high (want ", snappedf(2.0 + drop, 0.001), ", the old start lowered by the drop); before the fix ", snappedf(2.0, 0.001))
	anw.stop()
	print("D3 what the animation was found to move: ", vb.nm_anim_note)
	# a second scene instance (the same animation resource): the shift is not piled on the first
	mach.position = Vector3(0, -5.0, -4.0)                                      # the new scene's machine stands where the game put it
	vb.nm_low_node = null
	vb.nm_low_p = -1.0
	mach.visible = false
	vb._nm_lower(0.016)
	mach.visible = true
	for i in 90:
		vb._nm_lower(0.016)
	var k0b: Vector3 = away.track_get_key_value(t_sheet, 0)
	print("D4 the same animation set up again (a new scene): the keys are shifted once, not twice: ", (k0b - Vector3(0.0, 2.0, 0.0)).snapped(Vector3.ONE * 0.001), " (want (0, ", snappedf(vb.nm_low_total, 0.001), ", 0))")
	quit()
