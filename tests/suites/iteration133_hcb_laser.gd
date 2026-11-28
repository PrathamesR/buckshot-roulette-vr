extends SceneTree
# (iteration 133) the hand room's floating buttons are pressed with the laser and the trigger (touching still works)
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
	rh.grip.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.3, 1.0, -0.2))
	lh.grip.global_transform = Transform3D(Basis.IDENTITY, Vector3(-0.3, 1.0, -0.2))
	vb._pause_open()
	vb._hand_cfg_start()
	var fwd: Array = vb.hcb_btns[5]
	print("L1 button 5 is the hand's FWD: ", fwd[0], " (want hmove:5)")
	var target: Vector3 = vb.hcb_root.global_transform * Vector3((fwd[2] as Vector2).x, (fwd[2] as Vector2).y, 0.0)
	rh.ray_o = Vector3(0.1, 1.2, 0.0)
	rh.ray_d = (target - rh.ray_o).normalized()
	lh.ray_o = Vector3(-0.3, 1.0, 0.0)
	lh.ray_d = Vector3(0.0, -1.0, 0.0)                 # the left one points at the floor
	var z0: float = vb.hand_off.z
	vb.hand_cfg_fake = {"right": {"trig": 0.0}, "left": {"trig": 0.0}}
	vb._hcb_tick(0.016)
	print("L2 the laser is on FWD, shown to the panel: ", vb.hcb_aim.get("right", ""), " ", rh.laser.visible, " ", is_equal_approx(rh.laser.global_transform.basis.y.length(), (target - rh.ray_o).length()), " (want hmove:5 true true)")
	print("L3 pointing alone presses nothing: ", vb.hand_off.z == z0, " (want true)")
	vb.hand_cfg_fake["right"]["trig"] = 0.9
	vb._hcb_tick(0.016)
	print("L4 the trigger presses it: ", vb.hand_off.z - z0, " (want 5)")
	vb._hcb_tick(0.3); vb._hcb_tick(0.3)
	print("L5 held: no repeat: ", vb.hand_off.z - z0, " (want 5)")
	vb.hand_cfg_fake["right"]["trig"] = 0.0
	vb._hcb_tick(0.016)
	vb.hand_cfg_fake["right"]["trig"] = 0.9
	vb._hcb_tick(0.016)
	print("L6 let go and pulled again: one more: ", vb.hand_off.z - z0, " (want 10)")
	vb.hand_cfg_fake["right"]["trig"] = 0.0
	vb._hcb_tick(0.016)
	vb.hand_cfg_fake["left"]["trig"] = 0.9
	vb._hcb_tick(0.016)
	print("L7 a trigger with the laser off the panel presses nothing; that laser is short: ", vb.hand_off.z - z0, " ", vb.hcb_aim.get("left", "?"), " ", snappedf(lh.laser.global_transform.basis.y.length(), 0.01), " (want 10, '', 0.6)")
	print("L8 the room is in its calibration step: ", vb.hand_cfg_step, " (want 3)")
	vb.hand_cfg_fake = {}
	DirAccess.remove_absolute(vb.SETTINGS_PATH)
	quit()
