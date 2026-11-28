extends SceneTree
# (iteration 82) The shotgun's own grip recreated for the room: a shotgun with no saved grip opens on the room's hand placed like the game's gun
# hand (GUN_ORIG_*), not on a plain fist inside the stock; that grip is "no grip saved" (the game's own gun hand is used in the game); "Reset item"
# goes back to it; the other items still start from zero.
var vb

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
	DirAccess.remove_absolute(ProjectSettings.globalize_path(vb.GRIPS_PATH))
	vb.world_scale = 1.0
	vb.xr_cam.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 1.5, 0.0))
	var lh = vb.left_hand
	var rh = vb.right_hand
	lh.was_active = true
	rh.was_active = true
	rh.grip.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.3, 1.2, -0.3))
	lh.grip.global_transform = Transform3D(Basis.IDENTITY, Vector3(-0.3, 1.2, -0.3))
	vb.grip_size_match = true
	var scene := Node3D.new(); scene.name = "main"; root.add_child(scene)
	vb.cur_scene = scene
	var bait := Node3D.new(); bait.name = "VRBootBeacon"; vb.fx_root.add_child(bait)
	var orig_pos: Vector3 = vb.GUN_ORIG_POS
	var orig_rot: Vector3 = vb.GUN_ORIG_ROT
	# J1: the constants are inside what the tuner can hold
	var adj_ok: bool = vb.GUN_ORIG_ADJ.size() == vb.TUNE_ADJ_N
	for a in vb.GUN_ORIG_ADJ:
		if absf(float(a)) > 1.0:
			adj_ok = false
	print("J1 the recreated grip fits the tuner's limits: position ", orig_pos.abs().max_axis_index() >= 0 and absf(orig_pos[orig_pos.abs().max_axis_index()]) <= 0.12, " (want true), turn ", absf(orig_rot[orig_rot.abs().max_axis_index()]) <= 180.0, " (want true), ", vb.GUN_ORIG_ADJ.size(), " finger values (want 12) all within +-1: ", adj_ok, " (want true)")
	# J2: the room opens on it
	vb._gr_open()
	vb._gr_select("shotgun")
	var t: Dictionary = vb.item_tune
	print("J2 the shotgun opens on the game's gun grip: pos ", t["pos"], " (want ", orig_pos, "), turn ", t["rot"], " (want ", orig_rot, "), fingers ", is_equal_approx(float(t["adj"][4]), float(vb.GUN_ORIG_ADJ[4])), " (want true), the size ", t["scale"], " (want 1)")
	# J3: not a changed grip: nothing is saved and the game keeps its own gun hand
	vb._grips_save()
	var f1: String = FileAccess.get_file_as_string(vb.GRIPS_PATH)
	print("J3 untouched, nothing is saved: the file has no shotgun ", not f1.contains("[shotgun]"), " (want true), the game's own gun hand is used: ", vb._gun_tune_pose(rh).is_empty(), " (want true), tuned hold ready ", vb._hold_tuned_ready(rh, "shotgun"), " (want false)")
	# J4: the hand in the room is not the plain fist's place (the stock's neck is off the middle of the fist by the grip's shift)
	var gx: Transform3D = vb._gr_item_local()
	var neck: Vector3 = gx * vb.GUN_MODEL_GRIP
	var mid: float = neck.distance_to(vb.ITEM_FIST_HOLE) * 1000.0
	print("J4 the neck of the stock is where the recreated grip puts it: ", snappedf(mid, 0.1), " mm from the middle of the plain fist (want about ", snappedf((orig_pos).length() * 1000.0, 0.1), ")")
	# J5: a change is saved and the game then holds the gun with the room's hand
	vb._tuner_nudge("pf", 1)
	vb._grips_save()
	var f2: String = FileAccess.get_file_as_string(vb.GRIPS_PATH)
	var gp: Array = vb._gun_tune_pose(rh)
	print("J5 one nudge: the file has the shotgun ", f2.contains("[shotgun]"), " (want true), the game holds it with the room's hand now: ", not gp.is_empty(), " (want true)")
	# J6: nudged back to the recreated grip it is "no grip saved" again
	vb._tuner_nudge("pf", -1)
	vb._grips_save()
	var f3: String = FileAccess.get_file_as_string(vb.GRIPS_PATH)
	print("J6 nudged back: the file has no shotgun ", not f3.contains("[shotgun]"), " (want true), the game's own gun hand again ", vb._gun_tune_pose(rh).is_empty(), " (want true)")
	# J7: Reset item (twice) goes back to the recreated grip, not to the plain fist
	vb.item_tune["pos"] = Vector3(0.03, 0.02, -0.01)
	vb.item_tune["rot"] = Vector3(40.0, 0.0, 0.0)
	vb._grips_save()
	vb._tuner_down("reset")
	vb._tuner_down("reset")
	print("J7 Reset item: pos ", vb.item_tune["pos"], " (want ", orig_pos, "), turn ", vb.item_tune["rot"], " (want ", orig_rot, "), the file has no shotgun ", not FileAccess.get_file_as_string(vb.GRIPS_PATH).contains("[shotgun]"), " (want true)")
	vb._tuner_down("reset")
	print("J8 Undo reset brings the changed grip back: pos ", vb.item_tune["pos"], " (want (0.03, 0.02, -0.01))")
	vb._tuner_down("reset")
	vb._tuner_down("reset")
	# J9: the left hand starts from the same grip (mirrored by the hand) and is no grip of its own until changed
	vb._gr_set_side("left")
	var lt: Dictionary = vb.item_tune
	print("J9 the left hand: pos ", lt["pos"], " (want ", orig_pos, "), turn ", lt["rot"], " (want ", orig_rot, "), editing left ", vb.tuner_side, " (want left)")
	vb._gr_leave()                                       # leaving drops a left grip that is the same as the right one
	var f4: String = FileAccess.get_file_as_string(vb.GRIPS_PATH)
	print("J10 untouched left: nothing is saved ", not f4.contains("[shotgun]"), " (want true), game uses its own left gun hand ", vb._gun_tune_pose(lh).is_empty(), " (want true)")
	vb._gr_open()
	vb._gr_select("shotgun")
	vb._gr_set_side("left")
	vb._tuner_nudge("pu", 1)
	vb._grips_save()
	var f5: String = FileAccess.get_file_as_string(vb.GRIPS_PATH)
	print("J11 a change on the left only: the file has the left grip ", f5.contains("l_own=true"), " (want true), the right hand still uses the game's own hand ", vb._gun_tune_pose(rh).is_empty(), " (want true), the left holds with the room's hand ", not vb._gun_tune_pose(lh).is_empty(), " (want true)")
	vb._gr_set_side("right")
	# J12: other items are unchanged: they start at zero and a zero grip is no grip
	var tb: Dictionary = vb._tune_base("beer")
	print("J12 another item starts at zero: pos ", tb["pos"], " (want (0, 0, 0)), rot ", tb["rot"], " (want (0, 0, 0)), is default ", vb._tune_is_default(tb, "beer"), " (want true), the zero shotgun grip is a grip of its own now ", not vb._tune_is_default(vb._tune_new(), "shotgun"), " (want true)")
	# J13: a file with an old plain-fist shotgun grip keeps it; one equal to the recreated grip is dropped on loading
	vb._gr_leave()
	vb.grip_tunes.clear()
	vb.grips_loaded = false
	var cfg := ConfigFile.new()
	cfg.set_value("meta", "version", vb.GRIPS_VERSION)
	cfg.set_value("shotgun", "adj", vb._tune_new()["adj"])
	cfg.set_value("shotgun", "pos", Vector3(0.0, 0.0, 0.01))
	cfg.set_value("shotgun", "rot", Vector3.ZERO)
	cfg.set_value("shotgun", "scale", 1.0)
	cfg.save(vb.GRIPS_PATH)
	vb._grips_load()
	print("J13 an old shotgun grip in the file is kept: ", vb.grip_tunes.has("shotgun"), " (want true)")
	vb.grip_tunes.clear()
	vb.grips_loaded = false
	var cfg2 := ConfigFile.new()
	cfg2.set_value("meta", "version", vb.GRIPS_VERSION)
	cfg2.set_value("shotgun", "adj", vb.GUN_ORIG_ADJ.duplicate())
	cfg2.set_value("shotgun", "pos", orig_pos)
	cfg2.set_value("shotgun", "rot", orig_rot)
	cfg2.set_value("shotgun", "scale", 1.0)
	var wh: Dictionary = vb._tune_base("shotgun")                 # (83) the recreated grip also has its whole hand + gun turn
	cfg2.set_value("shotgun", "apos", wh["apos"])
	cfg2.set_value("shotgun", "arot", wh["arot"])
	cfg2.save(vb.GRIPS_PATH)
	vb._grips_load()
	print("J14 a file grip equal to the recreated one is no grip: ", not vb.grip_tunes.has("shotgun"), " (want true)")
	vb.grip_tunes.clear()
	vb.grips_loaded = false
	DirAccess.remove_absolute(ProjectSettings.globalize_path(vb.GRIPS_PATH))
	quit()
