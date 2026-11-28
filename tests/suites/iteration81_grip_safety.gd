extends SceneTree
# (iteration 81) "Reset item" asks for a second press and can be undone, and the saved grips are copied to dated backups (when the room opens
# and before a reset), the newest 30 kept: a slip no longer costs a grip for good.
var vb

func _backups() -> Array:
	var f := Array(DirAccess.get_files_at(vb.GRIPS_BACKUP_DIR))
	f.sort()
	return f

func _clean() -> void:
	for f in _backups():
		DirAccess.remove_absolute(vb.GRIPS_BACKUP_DIR + "/" + str(f))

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
	_clean()
	var mine := Vector3(0.02, -0.03, 0.01)
	var myrot := Vector3(10.0, 20.0, 30.0)
	print("H0 the room opens: ", vb._gr_open(), " (want true), no file yet so no backup: ", _backups().size(), " (want 0)")
	vb._gr_select("shotgun")
	vb.item_tune["pos"] = mine
	vb.item_tune["rot"] = myrot
	vb._grips_save()
	vb._gr_leave()
	vb._gr_open()
	print("H1 opening again with a file makes one dated backup: ", _backups().size(), " (want 1), and not a second one when nothing changed: ", (vb._gr_leave() == null) and (vb._gr_open() == true), " ", _backups().size(), " (want 1)")
	vb._gr_select("shotgun")
	print("H2 the button says ", vb.tuner_reset_btn.text, " (want Reset item)")
	vb._tuner_down("reset")
	print("H3 one press only arms it: ", vb.tuner_reset_btn.text, " (want Press again!), the grip is still there: ", vb.item_tune["pos"] == mine, " (want true)")
	vb._tuner_tick(5.0)
	print("H4 after a few seconds it disarms: ", vb.tuner_reset_btn.text, " (want Reset item)")
	vb._tuner_down("reset")
	vb._tuner_down("reset")
	var in_file: String = FileAccess.get_file_as_string(vb.GRIPS_PATH)
	var kept := false
	for f in _backups():
		if FileAccess.get_file_as_string(vb.GRIPS_BACKUP_DIR + "/" + str(f)).contains("pos=Vector3(0.02, -0.03, 0.01)"):
			kept = true
	print("H5 the second press resets: pos ", vb.item_tune["pos"], " (want the game's gun grip (0.005, 0.0055, 0.04)), the file has no shotgun now: ", not in_file.contains("[shotgun]"), " (want true), a dated backup holding the old grip exists (the one from opening the room was already the same, so no second copy): ", kept, " (want true), the button says ", vb.tuner_reset_btn.text, " (want Undo reset)")
	vb._tuner_down("reset")
	var back: String = FileAccess.get_file_as_string(vb.GRIPS_PATH)
	print("H6 undo brings it back: pos ", vb.item_tune["pos"], " (want (0.02, -0.03, 0.01)) rot ", vb.item_tune["rot"], " (want (10, 20, 30)), the file has it again: ", back.contains("[shotgun]"), " (want true), the button says ", vb.tuner_reset_btn.text, " (want Reset item)")
	vb._tuner_down("reset")
	vb._gr_select("beer")
	print("H7 another item: the half-done reset does not carry over: ", vb.tuner_reset_btn.text, " (want Reset item)")
	vb._gr_select("shotgun")
	print("H8 and back on the shotgun the press has been dropped with the switch: ", vb._tuner_reset_state(), " (want normal)")
	# the newest 30 are kept
	_clean()
	for i in 35:
		var fa := FileAccess.open("%s/vr_grips.2020-01-%02d_00-00-00.old.cfg" % [vb.GRIPS_BACKUP_DIR, i + 1], FileAccess.WRITE)
		fa.store_string("[meta]\nversion=2\n# " + str(i))
		fa.close()
	vb.item_tune["pos"] = Vector3(0.05, 0.0, 0.0)
	vb._grips_save()
	vb._grips_backup("test")
	var names := _backups()
	print("H9 the backups are limited to 30: ", names.size(), " (want 30), the oldest ones went: ", not names.has("vr_grips.2020-01-01_00-00-00.old.cfg"), " (want true), the new one stays: ", str(names[names.size() - 1]).ends_with(".test.cfg"), " (want true)")
	vb._gr_leave()
	vb.grip_tunes.clear()
	vb.grips_loaded = false
	DirAccess.remove_absolute(ProjectSettings.globalize_path(vb.GRIPS_PATH))
	_clean()
	quit()
