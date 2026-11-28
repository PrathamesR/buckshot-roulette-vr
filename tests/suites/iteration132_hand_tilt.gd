extends SceneTree
# (iteration 132) the hand's tilt against the controller (hand_tilt_deg) and the hand rows of the hand room's floating buttons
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
	var raw := Transform3D(Basis.IDENTITY, Vector3(0.2, 1.0, -0.3))
	rh.grip.transform = raw; lh.grip.transform = raw
	vb.hand_off = Vector3.ZERO
	vb.hand_tilt_deg = Vector3.ZERO
	vb._hand_off_apply()
	var o0: Vector3 = rh.grip.transform.origin
	rh.grip.transform = vb.hand_off_raw["right"]; lh.grip.transform = vb.hand_off_raw["left"]
	vb.hand_tilt_deg = Vector3(9.0, 6.0, 0.0)
	vb._hand_off_apply()
	var b: Basis = rh.grip.transform.basis
	print("T1 the place is not changed by the tilt: ", rh.grip.transform.origin.is_equal_approx(o0), " (want true)")
	print("T2 pitch 9 deg turns the hand's forward up by about 9 deg: ", snappedf(rad_to_deg(asin((-b.z).y)), 0.1), " (want about 9)")
	var bl: Basis = lh.grip.transform.basis
	print("T3 the left hand's yaw is mirrored: ", signf((-b.z).x) == -signf((-bl.z).x) and absf((-b.z).x) > 0.05, " (want true)")
	vb._hand_off_apply(); vb._hand_off_apply()
	print("T4 applied again: it does not add up: ", rh.grip.transform.basis.is_equal_approx(b), " (want true)")
	vb.hand_tilt_deg = Vector3.ZERO
	vb._hand_off_apply()
	print("T5 no tilt and no place: the controller's own pose: ", rh.grip.transform.basis.is_equal_approx(Basis.IDENTITY), " (want true)")
	vb._pause_open()
	vb._hand_cfg_start()
	print("T6 the room has 13 floating buttons (134: the hand's only): ", vb.hcb_btns.size(), " ", vb.hcb_btns[0][0], " ", vb.hcb_btns[6][0], " (want 13 hmove:0 hturn:0)")
	var hoff0: Vector3 = vb.hand_off
	vb._hcb_press("hturn:1")
	vb._hcb_press("hmove:5")
	print("T7 PITCH+ and FWD: ", vb.hand_tilt_deg, " ", (vb.hand_off - hoff0), " (want (3, 0, 0) (0, 0, 5))")
	print("T8 the buttons' own step: ", vb.hand_cfg_step, ", the info line has the hand: ", vb.hcb_info.text.contains("pitch +3"), " (want 3, true)")
	vb._hand_cfg_tick(0.016)
	print("T9 your hands are shown, the glowing ones not: ", rh.visual.visible, " ", (vb.hand_cfg_ghosts[0] as Node3D).visible, " (want true false)")
	vb._hand_cfg_tick(5.0)
	print("T10 it does not close on its own: ", vb.hand_cfg_on, " (want true)")
	vb.hand_cfg_fake = {"left": {"by": true}}
	vb._hand_cfg_tick(0.016)
	vb.hand_cfg_fake = {}
	print("T11 B / Y ends it and keeps the values: ", not vb.hand_cfg_on, " ", vb.hand_tilt_deg, " (want true (3, 0, 0))")
	var cfg := ConfigFile.new()
	cfg.load(vb.SETTINGS_PATH)
	print("T12 saved: ", cfg.get_value("vr", "hand_tilt_p", 0.0), " (want 3)")
	vb.hand_tilt_deg = Vector3.ZERO
	vb._load_settings()
	print("T13 loaded back: ", vb.hand_tilt_deg, " (want (3, 0, 0))")
	vb._pause_pressed("hreset")
	print("T14 HAND RESET (135: the default tilt): ", vb.hand_tilt_deg == vb.HAND_DEFAULT_TILT_DEG, " ", vb.hand_off == vb.HAND_DEFAULT_MM, " (want true true)")
	DirAccess.remove_absolute(vb.SETTINGS_PATH)
	quit()
