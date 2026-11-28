extends SceneTree
# (iteration 122) (A) the middle finger ends when the trigger is let go; (B) multiplayer: the network-lag notice fades in 2 s after a wait for the host
# starts and goes when it ends.
var vb
func _initialize():
	vb = load("@MOD@").new()
	root.add_child(vb); vb.set_process(false); vb.set_physics_process(false)
	vb.fx_root = Node3D.new(); root.add_child(vb.fx_root)
	vb.origin = XROrigin3D.new(); vb.xr_cam = XRCamera3D.new(); vb.origin.add_child(vb.xr_cam); root.add_child(vb.origin)
	vb.xr_cam.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 1.6, 0.0))
	vb.right_hand = vb._make_hand("right", Color.RED)
	vb.left_hand = vb._make_hand("left", Color.BLUE)
	vb.world_scale = 1.0
	var rh = vb.right_hand
	rh.was_active = true
	# ---- A
	vb.flip_latch["right"] = true
	vb.flip_trig_was["right"] = true
	vb.flip_trig_min["right"] = 0.9
	vb.trig_touch_test = 1
	var kept: bool = vb._flip_gesture(rh, true, 0.05, 0.9)
	print("A1 shown with the trigger held: kept ", kept, " (want true)")
	vb.trig_touch_test = 0
	var k1: bool = vb._flip_gesture(rh, false, 0.05, 0.0)
	print("A2 the trigger let go, 0.05 s: still kept (a flicker) ", k1, " (want true)")
	var k2: bool = vb._flip_gesture(rh, false, 0.06, 0.0)
	print("A3 let go 0.11 s: ended ", not k2 and not bool(vb.flip_latch.get("right", false)), " (want true)")
	vb.trig_touch_test = -1
	# ---- B
	var mp := Node3D.new(); mp.name = "mp_main"; root.add_child(mp); vb.cur_scene = mp
	vb.t_alive = 100.0
	var dt := 0.05
	var shown_at := -1.0
	for i in 60:                                          # 3 s of waiting for the item out of the box
		vb.t_alive += dt
		vb._net_wait("the item from the box")
		vb._net_lag_tick(dt)
		if shown_at < 0.0 and vb.net_lag_a > 0.0:
			shown_at = float(i + 1) * dt
	print("B1 the notice starts to fade in at ", snappedf(shown_at, 0.05), " s (want about 2), fully in by 3 s: ", vb.net_lag_a >= 1.0, " (want true)")
	print("B2 it says what: ", vb.net_lag_label.text.contains("NETWORK LAG") and vb.net_lag_label.text.contains("the item from the box"), " (want true)")
	for i in 20:                                          # the answer is there: no more marks
		vb.t_alive += dt
		vb._net_lag_tick(dt)
	print("B3 the answer came: faded out ", vb.net_lag_a == 0.0 and not vb.net_lag_label.visible, " (want true)")
	for i in 30:                                          # a short wait (1.5 s) never shows it
		vb.t_alive += dt
		vb._net_wait("the gun")
		vb._net_lag_tick(dt)
	print("B4 a 1.5 s wait: no notice ", vb.net_lag_a == 0.0, " (want true)")
	vb.cur_scene = Node3D.new()
	vb._net_lag_tick(dt)
	print("B5 outside a match the waits are cleared: ", vb.net_waits.is_empty(), " (want true)")
	quit()
