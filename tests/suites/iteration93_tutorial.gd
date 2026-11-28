extends SceneTree
# (iteration 93) Tutorial words: every note that teaches something (beer tab, pill cap, multiplayer remote, and the older ones) shows only while the
# tutorial messages are on; single player and multiplayer each have their own switch (on by default) and their own list of words.
var vb
func _initialize():
	vb = load("@MOD@").new()
	root.add_child(vb); vb.set_process(false); vb.set_physics_process(false)
	vb.fx_root = Node3D.new(); root.add_child(vb.fx_root)
	vb.origin = XROrigin3D.new(); vb.xr_cam = XRCamera3D.new(); vb.origin.add_child(vb.xr_cam); root.add_child(vb.origin)
	vb.left_hand = vb._make_hand("left", Color.BLUE)
	vb.right_hand = vb._make_hand("right", Color.RED)
	vb._make_dot(); vb._make_pause(); vb._make_hint_label()
	var scene := Node3D.new(); scene.name = "main"; root.add_child(scene); vb.cur_scene = scene
	DirAccess.remove_absolute(vb.TUT_PATH)
	DirAccess.remove_absolute(vb.SETTINGS_PATH)
	var shown = func(key: String) -> bool:
		vb.hint_label.visible = false
		vb._hint_tut(key, "WORDS", Vector3(0, 1, -2)); vb._hint_finish()
		return vb.hint_label.visible
	vb.tut_loaded = false
	print("T1 first start: single player on ", vb._tut_on(), " (want true), multiplayer on ", vb.tut_enabled_mp, " (want true)")
	print("T2 single player: the beer word is new ", vb._tut_new("beer_tab"), " the pill word ", vb._tut_new("pill_cap"), " (want true true), the remote word is not on this list ", vb.TUT_KEYS_MP.has("mp_remote") and not vb.TUT_KEYS.has("mp_remote"), " (want true)")
	print("T3 the words show: beer ", shown.call("beer_tab"), " pills ", shown.call("pill_cap"), " (want true true)")
	# done once = not again, and the other mode is not touched
	vb._tut_done("beer_tab")
	print("T4 beer word done: shown again ", shown.call("beer_tab"), " (want false), the pill word still ", shown.call("pill_cap"), " (want true), still on ", vb.tut_enabled, " (want true)")
	# off: nothing shows
	vb._tut_set(false)
	print("T5 switched off: pill word ", shown.call("pill_cap"), " rack word ", shown.call("rack"), " (want false false), new? ", vb._tut_new("pill_cap"), " (want false)")
	# on again: all of them once more
	vb._tut_set(true)
	print("T6 switched on again: the beer word is back ", shown.call("beer_tab"), " (want true), seen list cleared ", vb.tut_seen.is_empty(), " (want true)")
	# the whole single-player list done: single player turns itself off, multiplayer does not
	for k in vb.TUT_KEYS:
		vb._tut_done(k)
	print("T7 all single-player words done: single player off ", not vb.tut_enabled, " (want true), multiplayer still on ", vb.tut_enabled_mp, " (want true)")
	# multiplayer
	var mp := Node3D.new(); mp.name = "mp_main"; root.add_child(mp); vb.cur_scene = mp
	print("T8 in a multiplayer match: on ", vb._tut_on(), " (want true), the remote word new ", vb._tut_new("mp_remote"), " (want true), shown ", shown.call("mp_remote"), " (want true)")
	vb._tut_done("mp_remote")
	print("T9 the remote word done: again ", shown.call("mp_remote"), " (want false), single-player seen list untouched ", vb.tut_seen.size() == vb.TUT_KEYS.size(), " (want true), multiplayer seen ", vb.tut_seen_mp.keys(), " (want [mp_remote])")
	print("T10 not finished yet (beer and pills in multiplayer too): still on ", vb.tut_enabled_mp, " (want true)")
	vb._tut_done("beer_tab"); vb._tut_done("pill_cap")
	print("T11 multiplayer list done: off ", not vb.tut_enabled_mp, " (want true)")
	vb._tut_set(true)
	print("T12 multiplayer switched on again (menu / sign): on ", vb.tut_enabled_mp, " (want true), only its own list cleared ", vb.tut_seen_mp.is_empty() and vb.tut_seen.size() == vb.TUT_KEYS.size(), " (want true), single player still off ", not vb.tut_enabled, " (want true)")
	# saved and read back after a restart
	vb._tut_done("mp_remote")
	vb.tut_seen.clear(); vb.tut_seen_mp.clear(); vb.tut_enabled = true; vb.tut_enabled_mp = false; vb.tut_loaded = false
	vb._tut_load()
	print("T13 after a restart: single player off ", not vb.tut_enabled, " (want true), multiplayer on ", vb.tut_enabled_mp, " (want true), multiplayer seen ", vb.tut_seen_mp.keys(), " (want [mp_remote]), single seen ", vb.tut_seen.size(), " (want ", vb.TUT_KEYS.size(), ")")
	# the pause menu's switch
	vb.cur_scene = scene
	vb._pause_refresh()
	print("T14 pause menu in single player: the switch shows ", vb._pause_flag("tut"), " (want false: the single-player list is done)")
	vb._pause_pressed("tut")
	print("T15 pressed: single player on ", vb.tut_enabled, " (want true), the switch shows ", vb._pause_flag("tut"), " (want true), multiplayer untouched ", vb.tut_enabled_mp, " (want true)")
	vb._pause_pressed("tut")
	print("T16 pressed again: off ", not vb._pause_flag("tut"), " (want true)")
	quit()
