extends SceneTree
# (iteration 85) The pause menu's Options page (the game's own volume / music / colour-blind / grey-on-death options, and in a match the
# button that opens the game's Continue / Disconnect screen), the floating panel that stays out of the laser's way in a match, the
# single-player item sizes the mod learns for items without a fitted grip, and the smaller shell in the single-player magnifier.
var vb

func _shown() -> Array:
	var out := []
	for id in vb.pause_btns:
		if (vb.pause_btns[id] as Button).is_visible_in_tree():
			out.append(str(id))
	out.sort()
	return out

func _initialize():
	vb = load("@MOD@").new()
	root.add_child(vb); vb.set_process(false); vb.set_physics_process(false)
	vb.fx_root = Node3D.new(); root.add_child(vb.fx_root)
	vb.origin = XROrigin3D.new(); vb.xr_cam = XRCamera3D.new(); vb.origin.add_child(vb.xr_cam); root.add_child(vb.origin)
	vb.left_hand = vb._make_hand("left", Color.BLUE)
	vb.right_hand = vb._make_hand("right", Color.RED)
	vb._make_dot()
	vb._make_pause()
	vb._load_hand_resources()
	vb._rebuild_hand_visuals()
	vb.world_scale = 1.0
	vb.xr_cam.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 1.5, 0.0))
	var scene := Node3D.new(); scene.name = "main"; root.add_child(scene)
	vb.cur_scene = scene
	var bait := Node3D.new(); bait.name = "VRBootBeacon"; vb.fx_root.add_child(bait)
	vb.blackout = MeshInstance3D.new(); vb.fx_root.add_child(vb.blackout)
	vb.vignette = MeshInstance3D.new(); vb.fx_root.add_child(vb.vignette)
	# the game's globals and its options file (a stand-in in this test's own user folder)
	var gv := Node.new(); gv.name = "GlobalVariables"
	var gs := GDScript.new()
	gs.source_code = "extends Node\nvar music_enabled := true\nvar colorblind := false\nvar greyscale_death := true\n"
	gs.reload()
	gv.set_script(gs)
	root.add_child(gv)
	var fw := FileAccess.open(vb.GOPT_PATH, FileAccess.WRITE)
	fw.store_var({"setting_volume": 0.5, "setting_language": "en", "setting_music_enabled": true, "setting_colorblind": false, "setting_greyscale_death": true})
	fw.close()

	# O1: the Options page: six buttons, the match-menu one only in a match
	vb._pause_open()
	vb._pause_pressed("tab:game")
	var in_sp: Array = _shown()
	scene.name = "mp_main"
	vb._pause_page_apply()
	var in_mp: Array = _shown()
	print("O1 Options page in single player: ", in_sp, "; in a match: ", in_mp.size(), " buttons, with the game-menu button: ", in_mp.has("gamemenu"), " (want true), without it in single player: ", not in_sp.has("gamemenu"), " (want true)")
	# O2: a flag changes in the game's globals and in its options file, and the rest of the file is kept
	vb._pause_pressed("colorblind")
	var fr := FileAccess.open(vb.GOPT_PATH, FileAccess.READ)
	var saved = fr.get_var()
	fr.close()
	print("O2 colour-blind mode: globals=", gv.get("colorblind"), " (want true) file=", (saved as Dictionary).get("setting_colorblind"), " (want true) the other keys kept=", (saved as Dictionary).size() == 5 and (saved as Dictionary).get("setting_language") == "en", " (want true)")
	vb._pause_pressed("music")
	print("O3 music off: globals=", gv.get("music_enabled"), " (want false) the text reads: ", (vb.pause_btns["music"] as Button).text)
	# O4: volume steps of 5 %, saved in the options file
	var v0: float = vb._gopt_volume()
	vb._gopt_volume_step(-vb.GOPT_VOL_STEP)
	var v1: float = vb._gopt_volume()
	var fr2 := FileAccess.open(vb.GOPT_PATH, FileAccess.READ)
	var saved2 = fr2.get_var()
	fr2.close()
	print("O4 volume lower: ", snappedf(v0, 0.01), " -> ", snappedf(v1, 0.01), " (want 0.05 lower), saved ", snappedf(float((saved2 as Dictionary).get("setting_volume")), 0.01), " (want the same)")
	vb._pause_close()
	# O5: the floating panel in a match: out of the laser's way unless the MP laser is on or the game's own screen is up
	vb.mp_laser = false
	var live_off: bool = vb._mp_panel_live()
	vb.mp_laser = true
	var live_on: bool = vb._mp_panel_live()
	vb.mp_laser = false
	var menu_n := Node.new(); menu_n.name = "in game lobby ui"
	var ms := GDScript.new(); ms.source_code = "extends Node\nvar viewing_ui := false\n"; ms.reload(); menu_n.set_script(ms)
	var mgr := Node.new(); mgr.name = "global managers"; scene.add_child(mgr); mgr.add_child(menu_n)
	menu_n.set("viewing_ui", true)
	var live_menu: bool = vb._mp_panel_live()
	scene.name = "main"
	print("O5 panel in a match: laser off ", live_off, " (want false), MP laser on ", live_on, " (want true), the game's screen up ", live_menu, " (want true), in single player ", vb._mp_panel_live(), " (want true)")
	# O6: single-player item sizes are learnt; a match brings the item to them
	var d_sp := Vector3(0.124, 0.029, 0.072)
	vb._sp_dims_note("jammer", d_sp)
	var vol: float = float(vb.sp_item_vol.get("jammer", 0.0))
	scene.name = "mp_main"
	var f_mp: float = vb._sp_dims_factor("jammer", d_sp * 0.7)
	var f_big: float = vb._sp_dims_factor("jammer", d_sp * 0.1)
	var f_sp_in_match: float = vb._sp_dims_factor("jammer", d_sp)
	scene.name = "main"
	print("O6 learnt jammer volume ", snappedf(vol * 1.0e6, 0.1), " cm3 (want ", snappedf(d_sp.x * d_sp.y * d_sp.z * 1.0e6, 0.1), "), a match item 0.7 of it is taken to x", snappedf(f_mp, 0.01), " (want 1.43), far smaller: x", snappedf(f_big, 0.01), " (want 10: no limit now), the same size: x", snappedf(f_sp_in_match, 0.01), " (want 1)")
	# O7: the shell in the magnifier is 20 % smaller in single player only
	var l_sp: float = vb._mag_shell_len()
	scene.name = "mp_main"
	var l_mp: float = vb._mag_shell_len()
	scene.name = "main"
	print("O7 shell in the magnifier: single player is ", snappedf(l_sp / l_mp, 0.01), " of the match one (want 0.8)")
	quit()
