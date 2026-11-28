extends SceneTree
# (iteration 93) Multiplayer: (9) a hand holding an item from the briefcase / a slot shows the item's own grip shape (not the plain fist); (10) the game's burner
# phone message (2D label of MP_Dialogue) is put in front of the eyes, with a fallback made from the game's own words; (13) the inverter, the phone and the
# remote are held with the player's hand shape in a match (the dealer's hand shape stays in single player).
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
	vb._make_hint_label()
	vb.origin = XROrigin3D.new(); vb.xr_cam = XRCamera3D.new(); vb.origin.add_child(vb.xr_cam); root.add_child(vb.origin)
	vb.left_hand = vb._make_hand("left", Color.BLUE)
	vb.right_hand = vb._make_hand("right", Color.RED)
	var rh = vb.right_hand
	var scene := Node3D.new(); scene.name = "mp_main"; root.add_child(scene); vb.cur_scene = scene
	# ---- 9: the hand shape of an item from the briefcase
	var can_pose := Node3D.new(); rh.visual.add_child(can_pose); rh.poses["item_grip_x"] = can_pose
	rh.holding = true
	vb.item_fist = "item_grip_x"
	vb.item_hand = null
	vb.mph_hand = rh; vb.mph_mode = "case"
	print("H1 an item from the briefcase in the hand: the shape ", vb._choose_pose(rh), " (want item_grip_x)")
	vb.mph_mode = "item"
	print("H2 one of your own items (slot): ", vb._choose_pose(rh), " (want item_grip_x)")
	vb.mph_mode = ""
	print("H3 nothing held by the multiplayer code: the item's shape is not used ", vb._choose_pose(rh) != "item_grip_x", " (want true)")
	vb.mph_mode = "case"
	vb.mph_hand = vb.left_hand
	print("H4 the other hand is the item's: this hand does not use its shape ", vb._choose_pose(rh) != "item_grip_x", " (want true)")
	vb.mph_mode = ""; vb.mph_hand = null; rh.holding = false
	# ---- 10: the burner phone message
	var gst = mk("extends Node\nvar MAIN_phone_verbal_index := 5\nvar MAIN_phone_verbal_shell := \"live\"\n"); root.add_child(gst)
	var imd = mk("extends Node\nvar game_state\n"); imd.game_state = gst; root.add_child(imd)
	var lab := Label.new(); lab.visible = false; root.add_child(lab)
	var dlg = mk("extends Node\nvar dialogueUI\n"); dlg.dialogueUI = lab; root.add_child(dlg)
	var bp = mk("extends Node\nfunc GetBurnerPhoneString(i: int, s: String) -> String:\n\treturn \"SHELL \" + str(i) + \"\\n... \" + s + \".\"\n"); root.add_child(bp)
	var props = mk("extends Node\nvar is_active := true\nvar dialogue\nvar burner_phone\nvar intermediary\n"); root.add_child(props)
	props.dialogue = dlg; props.burner_phone = bp; props.intermediary = imd
	vb.mp_props = props
	var shown = func(dt: float) -> bool:
		vb.hint_used = false
		vb._mpd_tick(dt)
		var u: bool = vb.hint_used
		vb._hint_finish()
		return u
	print("M1 nothing on the game's screen: the note is ", shown.call(0.016), " (want false)")
	lab.text = "FIFTH SHELL\n... LIVE."
	lab.visible = true
	print("M2 the game shows its message: the note is ", shown.call(0.016), " (want true), text '", vb.hint_label.text.replace("\n", " / "), "' (want FIFTH SHELL / ... LIVE.)")
	var cam: Vector3 = vb.xr_cam.global_position
	print("M3 it stands in front of the eyes: ", snappedf((vb.hint_label.global_position - cam).length() / vb.world_scale, 0.01), " m, ahead=", (vb.hint_label.global_position - cam).dot(-vb.xr_cam.global_transform.basis.z) > 0.0, " (want 0.55, true)")
	lab.visible = false
	var after_hide := 0
	for i in 40:
		if shown.call(0.1):
			after_hide += 1
	print("M4 the game hides it: it stays up for the 4 s that were run, ", after_hide, " of 40 steps of 0.1 s (want 40)")
	for i in 20:
		shown.call(0.1)
	print("M5 after the hold time it is gone: ", shown.call(0.016), " (want false)")
	# the fallback: the host answered, the game's label never showed
	vb.mpd_text = ""; vb.mpd_t = 0.0
	vb._mpd_phone_answered()
	var n_fb := 0
	for i in 8:
		if shown.call(0.2):
			n_fb += 1
	print("M6 the label never shows: after 1.2 s the message is made from the game's words: shown in ", n_fb, " of 8 steps (want 1-3), text '", vb.hint_label.text.replace("\n", " / "), "' (want SHELL 5 / ... LIVE.)")
	# the label showed in time: no fallback copy
	for i in 60:
		shown.call(0.1)
	vb.mpd_text = ""; vb.mpd_t = 0.0
	vb._mpd_phone_answered()
	lab.text = "THIRD SHELL\n... BLANK."; lab.visible = true
	shown.call(0.1)
	lab.visible = false
	for i in 20:
		shown.call(0.1)
	print("M7 the label showed: the text stays the game's ", vb.mpd_text.replace("\n", " / "), " (want THIRD SHELL / ... BLANK.)")
	# leaving the match clears it
	vb.cur_scene = Node3D.new(); vb.cur_scene.name = "main"
	vb._mph_update(0.016)
	print("M8 left the match: timer ", vb.mpd_t, " (want 0)")
	vb.cur_scene = scene
	# ---- 13: the dealer's hand shape only in single player
	var dh := MeshInstance3D.new(); dh.name = "dealer hand left_inverter"; var sm := SphereMesh.new(); dh.mesh = sm; dh.visible = false
	scene.add_child(dh)
	var par := MeshInstance3D.new(); par.name = "inverter"; var bm := BoxMesh.new(); bm.size = Vector3(1, 0.4, 0.6); par.mesh = bm; scene.add_child(par)
	vb.world_scale = 13.2
	vb.item_hand = rh
	vb._item_hold_begin(par, "inverter")
	print("D1 in a match the inverter has no dealer hand: inv_dealer ", vb.inv_dealer, " (want false), key '", vb.dealer_key, "' (want '')")
	vb.item_hand = null
	scene.name = "main"
	var dh2 := MeshInstance3D.new(); dh2.name = "dealer hand left_inverter"; dh2.mesh = sm; dh2.visible = false; scene.add_child(dh2)
	vb.item_hand = rh
	vb._item_hold_begin(par, "inverter")
	print("D2 in single player it has none either (96): inv_dealer ", vb.inv_dealer, " (want false), key '", vb.dealer_key, "' (want '')")
	vb.dealer_hand_items = true                      # the old dealer-hand hold is still there behind this switch
	vb._item_hold_begin(par, "inverter")
	print("D3 with the switch on, single player has it: inv_dealer ", vb.inv_dealer, " (want true), key '", vb.dealer_key, "' (want dealer_inverter)")
	quit()
