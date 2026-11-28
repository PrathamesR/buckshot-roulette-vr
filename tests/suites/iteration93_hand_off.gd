extends SceneTree
# (iterations 93, 94, 95) Hand position against the controller: the offset moves the controllers' grip frame (hand, held things and reach point together); a fixed move back (95) plus the hand room's value; the menu has the hand room and a reset, no sliders.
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
	vb.world_scale = 2.0
	var lh = vb.left_hand
	var rh = vb.right_hand
	var tilt := Basis(Vector3.UP, deg_to_rad(90))
	rh.grip.transform = Transform3D(Basis.IDENTITY, Vector3(0.3, 1.2, -0.3))
	lh.grip.transform = Transform3D(tilt, Vector3(-0.3, 1.2, -0.3))
	var r0: Transform3D = rh.grip.transform
	var l0: Transform3D = lh.grip.transform
	DirAccess.remove_absolute(vb.SETTINGS_PATH)
	vb.hand_off = Vector3.ZERO
	vb.hand_tilt_deg = Vector3.ZERO                  # (135) the default tilt is not zero any more: these checks are about the place
	vb._hand_off_apply()
	var base := Vector3(0.0, 0.0, vb.HAND_BASE_BACK_MM) * 0.001 * 2.0        # backward = +Z in the grip frame (x world scale 2)
	print("H1 no hand room value: only the fixed move back (", vb.HAND_BASE_BACK_MM, " mm, x world scale), in each controller's own frame: ", rh.grip.transform.origin.distance_to(r0.origin + r0.basis * base) < 0.00001 and lh.grip.transform.origin.distance_to(l0.origin + l0.basis * base) < 0.00001, " (want true); turn unchanged: ", rh.grip.transform.basis.is_equal_approx(r0.basis) and lh.grip.transform.basis.is_equal_approx(l0.basis), " (want true)")
	vb.hand_off = Vector3(10.0, 20.0, 30.0)          # mm: sideways, up, forward
	vb._hand_off_apply()
	var want_r: Vector3 = r0.origin + r0.basis * (Vector3(10.0, 20.0, -(30.0 - vb.HAND_BASE_BACK_MM)) * 0.001 * 2.0)
	var want_l: Vector3 = l0.origin + l0.basis * (Vector3(-10.0, 20.0, -(30.0 - vb.HAND_BASE_BACK_MM)) * 0.001 * 2.0)
	print("H2 right hand: moved 10 / 20 / 30 mm in its own frame, the 30 mm forward less the fixed move back (x world scale): ", rh.grip.transform.origin.distance_to(want_r) < 0.00001, " (want true); the left is mirrored sideways: ", lh.grip.transform.origin.distance_to(want_l) < 0.00001, " (want true); turn unchanged: ", rh.grip.transform.basis.is_equal_approx(r0.basis) and lh.grip.transform.basis.is_equal_approx(l0.basis), " (want true)")
	var once: Transform3D = rh.grip.transform
	for i in 10:
		vb._hand_off_apply()
	print("H3 many frames with no new tracking: the shift does not build up: ", rh.grip.transform.is_equal_approx(once), " (want true)")
	# the tracking writes a new pose (turned): the shift follows the new turn
	var r1 := Transform3D(Basis(Vector3.UP, deg_to_rad(40)), Vector3(0.35, 1.25, -0.4))
	rh.grip.transform = r1
	vb._hand_off_apply()
	var want_r1: Vector3 = r1.origin + r1.basis * (Vector3(10.0, 20.0, -(30.0 - vb.HAND_BASE_BACK_MM)) * 0.001 * 2.0)
	print("H4 new tracked pose: the shift is taken in the new frame: ", rh.grip.transform.origin.distance_to(want_r1) < 0.00001, " (want true)")
	# the menu (94: no sliders any more, only the hand room and the reset)
	var names := []
	for id in ["hoff_x", "hoff_y", "hoff_z"]:
		names.append(vb.pause_sliders.has(id))
	print("H5 the menu has no hand sliders: ", names, " (want [false, false, false]), the page: ", vb.pause_tabs.has("hands"), " (want true), the hand room button: ", vb.pause_btns.has("hsetup"), " (want true), the reset button: ", vb.pause_btns.has("hoffreset"), " (want true)")
	vb.hand_off = Vector3(10.0, 20.0, -12.0)
	vb._save_settings()
	var cfg := ConfigFile.new()
	var ok := cfg.load(vb.SETTINGS_PATH) == OK
	print("H6 saved (iteration 108: all three numbers of the hand match are kept): ", ok and is_equal_approx(float(cfg.get_value("vr", "hand_off_z", 99.0)), -12.0) and is_equal_approx(float(cfg.get_value("vr", "hand_match_x", 99.0)), 10.0) and is_equal_approx(float(cfg.get_value("vr", "hand_match_y", 99.0)), 20.0) and not cfg.has_section_key("vr", "hand_off_x") and not cfg.has_section_key("vr", "hand_off_y"), " (want true)")
	vb.hand_off = Vector3.ZERO
	vb._load_settings()
	print("H7 loaded again after a restart: ", vb.hand_off, " (want (10, 20, -12))")
	var cfg2 := ConfigFile.new()                              # a file of iteration 93 had hand_off_x / _y: the old sideways and up / down values are not read any more
	cfg2.load(vb.SETTINGS_PATH)
	cfg2.erase_section_key("vr", "hand_match_x")
	cfg2.erase_section_key("vr", "hand_match_y")
	cfg2.set_value("vr", "hand_off_x", 7.0)
	cfg2.set_value("vr", "hand_off_y", 9.0)
	cfg2.save(vb.SETTINGS_PATH)
	vb.hand_off = Vector3.ZERO
	vb._load_settings()
	print("H7b an old file (iteration 93) keeps only its forward value: ", vb.hand_off, " (want (0, 0, -12))")
	vb.hand_off = Vector3(10.0, 20.0, -12.0)
	vb._hand_off_apply()
	vb._pause_pressed("hoffreset")
	var reset_ok: bool = vb.hand_off == vb.HAND_DEFAULT_MM          # (112) the standard position is the one the user chose
	vb.hand_off = Vector3.ZERO
	vb._hand_off_apply()
	print("H9 reset: the standard position ", reset_ok, " (want true); with zero set the controllers are back to the fixed move back only: ", lh.grip.transform.origin.distance_to(l0.origin + l0.basis * base) < 0.00001 and rh.grip.transform.origin.distance_to(r1.origin + r1.basis * base) < 0.00001, " (want true)")
	quit()
