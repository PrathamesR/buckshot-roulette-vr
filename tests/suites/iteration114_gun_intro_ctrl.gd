extends SceneTree
# (iteration 114) (A) putting the gun down yourself does not keep the hand on it; the second hand keeps holding the gun while the shot is chosen and while you
# carry it to the table, also when the gun moves away from it; (B) the intro of a match is raised only at its start; (C) the controller model can be moved and
# turned with the Hands page buttons, mirrored for the left hand, saved.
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
	vb.world_scale = 2.0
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
	vb.gun_rest_xf = Transform3D(Basis.IDENTITY, Vector3(1.0, 1.0, -2.0))
	vb.gun_rest_ok = true
	vb.gun_hand = rh; vb.gun_state = 4
	vb._gun_put_down("put down")
	print("A1 put down by you: the hand is not stuck to the gun: ", vb.gun_stick_hand == null, " (want true)")
	vb.gun_prop = gp; vb.gun_hand = rh; vb.gun_state = 4
	vb._gun_put_down("timeout")
	print("A2 the game ended the wait: the hand rides with the gun: ", vb.gun_stick_hand == rh, " (want true)")
	vb._gun_stick_end()
	vb.gun_pairs = [[Node3D.new(), Node3D.new()]]
	for st in [2, 4]:
		vb.gun_prop = gp; vb.gun_hand = rh; vb.gun_state = st
		vb.gun_sup_hand = lh; lh.holding = true; lh.grip_sq = true
		vb.gun_sup_rel = Transform3D.IDENTITY; vb.gun_sup_goff = Transform3D.IDENTITY
		gp.global_position = Vector3(0.0, 0.0, -0.2)         # 20 cm from the controller (the kick, the slide; 117: up to 30 cm)
		lh.grip.global_position = Vector3.ZERO
		vb._gun_sup_update(rh, false, 0.016)
		print("A3 state ", st, ": the gun moved far from the second hand, it still holds it: ", vb.gun_sup_hand == lh, " (want true)")
	vb.gun_state = 1
	vb._gun_sup_update(rh, false, 0.016)
	print("A4 in the hand (1) a hand pulled away lets go as before: ", vb.gun_sup_hand == null, " (want true)")
	vb.gun_state = 2; vb.gun_sup_hand = lh; lh.holding = true
	lh.grip_sq = false
	vb._gun_sup_update(rh, false, 0.2)
	vb._gun_sup_update(rh, false, 0.3)
	print("A5 an opened hand still lets go: ", vb.gun_sup_hand == null, " (want true)")
	vb.gun_pairs = []
	vb.gun_state = 0; vb.gun_hand = null

	# ---- B
	var mp := Node3D.new(); mp.name = "mp_main"; root.add_child(mp)
	vb.cur_scene = mp
	vb.scale_big = 13.2; vb.scale_small = 1.8
	vb.seat_small = Vector3(0.0, 0.91, 0.12)
	vb.seat_big = Vector3(0.0, 2.6, 1.37)
	vb.regime_big = true; vb.world_scale = 13.2; vb.seat = vb.seat_big
	vb.mode = "follow"; vb.anchor_yaw = 0.0; vb.walk_off = Vector3.ZERO
	vb.mp_raise_set = true; vb.mp_raise_from = Vector3(0.0, 50.0, 0.0)
	vb.anchor_pos = Vector3(0.0, 50.0, 0.0)
	var hl := Vector3(0.0, 1.6 * 13.2, 0.0)
	var r0: float = vb._mp_raise_now(hl)
	vb.anchor_pos = Vector3(1.5, 50.0, 0.0)
	var r1: float = vb._mp_raise_now(hl)
	vb.anchor_pos = Vector3(5.0, 50.0, 0.0)
	var r2: float = vb._mp_raise_now(hl)
	print("B1 raised at the start: ", r0 > 1.0, " (want true); half way less: ", r1 < r0 and r1 > 0.0, " (want true); after the walk none: ", is_zero_approx(r2), " (want true)")
	vb.mp_raise_set = false
	vb.anchor_pos = Vector3(0.0, 50.0, 0.0)
	print("B2 before the intro has begun: none: ", is_zero_approx(vb._mp_raise_now(hl)), " (want true)")
	vb.cur_scene = scene
	vb.mp_raise_set = true
	print("B3 outside a match: none: ", is_zero_approx(vb._mp_raise_now(hl)), " (want true)")
	vb.regime_big = false; vb.world_scale = 2.0; vb.seat = vb._def_seat(); vb.mode = ""

	# ---- C
	vb.xr_cam.position = Vector3(0.0, 1.5, 0.0)
	var fr := Transform3D(Basis.IDENTITY, Vector3(0.0, 1.0, -0.5))
	var x0: Transform3D = vb._hctrl_xf(rh, fr)
	print("C1 no change: the model is at the hand frame: ", x0.origin.distance_to(fr.origin) < 0.0001, " (want true)")
	vb._pause_open()
	vb._pause_pressed("hcmove:3")
	vb._pause_pressed("hcmove:5")
	print("C2 Up and Fw: ", vb.hand_ctrl_mm, " (want (0, 5, 5))")
	var xr: Transform3D = vb._hctrl_xf(rh, fr)
	var xl: Transform3D = vb._hctrl_xf(lh, fr)
	print("C3 the model moves up and forward (x2 world size): ", xr.origin.distance_to(fr.origin + Vector3(0.0, 0.01, -0.01)) < 0.0001, " (want true)")
	vb._pause_pressed("hcmove:1")
	xr = vb._hctrl_xf(rh, fr); xl = vb._hctrl_xf(lh, fr)
	print("C4 sideways is mirrored for the left hand: ", is_equal_approx(xr.origin.x, -xl.origin.x) and xr.origin.x > 0.0, " (want true)")
	vb._pause_pressed("hcturn:3")
	print("C5 Y+ turns it: ", vb.hand_ctrl_deg, " (want (0, 5, 0)), the basis changed: ", not vb._hctrl_xf(rh, fr).basis.is_equal_approx(x0.basis), " (want true)")
	vb.hand_ctrl_mm = Vector3.ZERO; vb.hand_ctrl_deg = Vector3.ZERO
	vb._load_settings()
	print("C7 saved and read back: ", vb.hand_ctrl_mm, " ", vb.hand_ctrl_deg, " (want (5, 5, 5) (0, 5, 0))")
	vb._pause_pressed("hcreset")
	print("C9 reset: ", vb.hand_ctrl_mm, " ", vb.hand_ctrl_deg)
	vb._pause_close()
	quit()
