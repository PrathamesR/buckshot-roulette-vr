extends SceneTree
# (iteration 93) Setting "game animation on trigger" (default OFF): off, the trigger is another way to squeeze the grip and does not play the game's
# animation for taking an item; on, it is as before.
var vb
func _initialize():
	vb = load("@MOD@").new()
	root.add_child(vb); vb.set_process(false); vb.set_physics_process(false)
	vb.fx_root = Node3D.new(); root.add_child(vb.fx_root)
	vb.origin = XROrigin3D.new(); vb.xr_cam = XRCamera3D.new(); vb.origin.add_child(vb.xr_cam); root.add_child(vb.origin)
	vb.left_hand = vb._make_hand("left", Color.BLUE)
	vb.right_hand = vb._make_hand("right", Color.RED)
	vb._make_dot(); vb._make_pause()
	var scene := Node3D.new(); scene.name = "main"; root.add_child(scene); vb.cur_scene = scene
	DirAccess.remove_absolute(vb.SETTINGS_PATH)
	var rh = vb.right_hand
	print("R1 the game's trigger animation is off by default: ", not vb.trigger_anim, " (want true)")
	vb._squeeze_update(rh, 0.0, 0.9)
	print("R2 trigger pulled, grip not: counts as a squeeze ", rh.grip_sq, " (want true), the grip alone ", rh.grip_only, " (want false)")
	vb._squeeze_update(rh, 0.0, 0.5)
	print("R3 eased a little (hysteresis): still ", rh.grip_sq, " (want true)")
	vb._squeeze_update(rh, 0.0, 0.2)
	print("R4 let go: ", rh.grip_sq, " (want false)")
	vb._squeeze_update(rh, 0.9, 0.0)
	print("R5 the grip as ever: ", rh.grip_sq, " (want true), grip alone ", rh.grip_only, " (want true)")
	vb._squeeze_update(rh, 0.0, 0.0)
	vb.ui_active = true
	vb._squeeze_update(rh, 0.0, 0.9)
	print("R6 pointing at a panel the trigger is a click, not a squeeze: ", rh.grip_sq, " (want false)")
	vb.ui_active = false
	vb._squeeze_update(rh, 0.0, 0.9)
	vb.pause_open = true
	vb._squeeze_update(rh, 0.0, 0.9)
	print("R7 the pause menu opened: the squeeze ends ", rh.grip_sq, " (want false)")
	vb.pause_open = false
	vb._squeeze_update(rh, 0.0, 0.0)
	vb.trigger_anim = true
	vb._squeeze_update(rh, 0.0, 0.9)
	print("R8 setting on: the trigger is no squeeze ", rh.grip_sq, " (want false)")
	vb._squeeze_update(rh, 0.9, 0.9)
	print("R9 setting on: the grip still is ", rh.grip_sq, " (want true)")
	vb._squeeze_update(rh, 0.0, 0.0)
	# the laser click on items
	var inter = load("@MOCKS@/mock_inter23.gd").new(); scene.add_child(inter); vb.interaction = inter
	var mk = func(alias: String) -> Node:
		var b = load("@MOCKS@/mock_branch2.gd").new(); b.interactionAlias = alias; scene.add_child(b); return b
	var item_b = mk.call("item")
	var box_b = mk.call("briefcase intake")
	var gun_b = mk.call("shotgun")
	vb.trigger_anim = false
	inter.activeInteractionBranch = item_b
	var off_item: bool = vb._laser_click_blocked()
	inter.activeInteractionBranch = box_b
	var off_box: bool = vb._laser_click_blocked()
	inter.activeInteractionBranch = gun_b
	var off_gun: bool = vb._laser_click_blocked()
	vb.trigger_anim = true
	inter.activeInteractionBranch = item_b
	var on_item: bool = vb._laser_click_blocked()
	print("R10 setting off: the laser click on an item is not sent ", off_item, " (want true), on the briefcase ", off_box, " (want true), on the shotgun ", off_gun, " (want false); setting on: on an item ", on_item, " (want false)")
	# the menu
	vb.trigger_anim = false
	vb._pause_pressed("trigani")
	var cfg := ConfigFile.new()
	var ok := cfg.load(vb.SETTINGS_PATH) == OK
	print("R11 the switch in the menu: on now ", vb.trigger_anim, " (want true), the flag shows ", vb._pause_flag("trigani"), " (want true), saved ", ok and bool(cfg.get_value("vr", "trigger_anim", false)), " (want true)")
	vb.trigger_anim = false
	vb._load_settings()
	print("R12 loaded again: ", vb.trigger_anim, " (want true)")
	quit()
