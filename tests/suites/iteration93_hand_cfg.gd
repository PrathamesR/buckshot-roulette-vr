extends SceneTree
# (iterations 93, 94, 108) The hand room in the pause menu: it only starts from the open menu, the button starts it, B / Y and closing the menu put everything back,
# nothing but the pose does anything in it (a trigger or a grip does not).
var vb
func _initialize():
	vb = load("@MOD@").new()
	vb.hand_cfg_glove = true          # (134) these tests are about the glove matching
	root.add_child(vb); vb.set_process(false); vb.set_physics_process(false)
	vb.fx_root = Node3D.new(); root.add_child(vb.fx_root)
	vb._make_gun_label(); vb._make_hint_label(); vb._make_ring()
	vb.origin = XROrigin3D.new(); vb.xr_cam = XRCamera3D.new(); vb.origin.add_child(vb.xr_cam); root.add_child(vb.origin)
	vb.left_hand = vb._make_hand("left", Color.BLUE)
	vb.right_hand = vb._make_hand("right", Color.RED)
	vb._make_dot()
	vb._make_pause()
	vb._load_hand_resources()
	vb._rebuild_hand_visuals()
	vb.world_scale = 2.0
	vb.seat = vb._def_seat()
	vb.xr_cam.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 1.5, 0.0))
	var lh = vb.left_hand
	var rh = vb.right_hand
	lh.was_active = true; rh.was_active = true
	var scene := Node3D.new(); scene.name = "main"; root.add_child(scene); vb.cur_scene = scene
	DirAccess.remove_absolute(vb.SETTINGS_PATH)
	vb.hand_off = Vector3(0.0, 0.0, 5.0)
	var ws := 2.0
	rh.grip.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.9, 0.6, -0.15) * ws)         # controllers far from the glowing hands
	lh.grip.global_transform = Transform3D(Basis.IDENTITY, Vector3(-0.9, 0.6, -0.15) * ws)
	vb._hand_cfg_start()
	print("C1 the menu is not open: the room does not start: on ", vb.hand_cfg_on, " (want false)")
	vb._pause_open()
	print("C2 the menu has the hand room button and the reset, and nothing else for the hands (on the Hands page of the VR options): ", vb.pause_btns.has("hsetup"), " (want true), ", vb.pause_btns.has("hoffreset"), " (want true), sliders ", vb.pause_sliders.has("hoff_z"), " (want false)")
	vb._pause_pressed("hsetup")
	print("C3 the button starts it: on ", vb.hand_cfg_on, " (want true), the menu is hidden ", not vb.pause_quad.visible, " (want true), step ", vb.hand_cfg_step, " (want -1)")
	vb.hand_cfg_fake = {"left": {"trigger": true, "squeeze": true, "stick": Vector2(0.0, 1.0), "by": false}, "right": {"trigger": true, "squeeze": true, "stick": Vector2(1.0, 0.0), "by": false}}
	for i in 400:
		vb._hand_cfg_tick(0.016)
	print("C4 6 s with the triggers, grips and sticks pressed but the controllers not in the glowing hands: still waiting: on ", vb.hand_cfg_on, " (want true), step ", vb.hand_cfg_step, " (want -1), the offset as before ", vb.hand_off, " (want (0, 0, 5))")
	vb.hand_off = Vector3(0.0, 0.0, 9.0)
	vb.hand_cfg_fake = {"right": {"by": true}}
	vb._hand_cfg_tick(0.016)
	print("C5 B / Y: cancelled: on ", vb.hand_cfg_on, " (want false), the offset is as before the room ", vb.hand_off, " (want (0, 0, 5)), the menu is back ", vb.pause_quad.visible, " (want true)")
	vb.hand_cfg_fake = {}
	vb._pause_pressed("hsetup")
	vb.hand_off.z += 7.0
	vb._pause_close()
	print("C6 the menu closed in the room: on ", vb.hand_cfg_on, " (want false), the offset is as before ", vb.hand_off, " (want (0, 0, 5)), no room left ", vb.hand_cfg_room == null, " (want true)")
	vb._pause_open()
	vb.hand_off = Vector3(0.0, 0.0, 12.0)
	vb._pause_pressed("hoffreset")
	print("C7 reset: the hand back to the standard position: ", vb.hand_off, " (want (54, -24, -93); 135: the user's calibration)")
	quit()
