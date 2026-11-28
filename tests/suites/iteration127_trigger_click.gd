extends SceneTree
# (iteration 127) iteration 126 dropped the "trigger went down" line in _update_buttons, so the trigger clicked nothing (menus, laser,
# pause menu). This drives _update_buttons itself with a test trigger value.
var vb
func _initialize():
	vb = load("@MOD@").new()
	root.add_child(vb); vb.set_process(false); vb.set_physics_process(false)
	vb.fx_root = Node3D.new(); root.add_child(vb.fx_root)
	vb.origin = XROrigin3D.new(); vb.xr_cam = XRCamera3D.new(); vb.origin.add_child(vb.xr_cam); root.add_child(vb.origin)
	vb.right_hand = vb._make_hand("right", Color.RED)
	vb.left_hand = vb._make_hand("left", Color.BLUE)
	var rh = vb.right_hand
	rh.was_active = true
	vb.active_hand = rh
	vb.gun_state = 0
	vb.ui_active = true
	vb.pill_menu_active = false
	vb.pause_open = false
	vb.trig_test = {"right": 0.0}
	vb._update_buttons()
	vb.trig_test["right"] = 0.9
	vb._update_buttons()
	print("B1 menu: trigger pulled -> a UI click starts: ", vb.click_in_ui and rh.trigger_down, " (want true)")
	vb.trig_test["right"] = 0.0
	vb._update_buttons()
	print("B2 menu: trigger let go -> released: ", not rh.trigger_down, " (want true)")
	vb.trig_test["right"] = 0.9
	vb._update_buttons()
	print("B3 menu: a second pull clicks again: ", vb.click_in_ui and rh.trigger_down, " (want true)")
	vb.trig_test = {}
	quit()
