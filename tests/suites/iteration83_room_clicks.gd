extends SceneTree
# (iteration 83) The clicks of the grip room's panels. A panel's viewport keeps hold of the button a press hit until the release comes. The press on
# "Leave the room" closes the room before its release, so the first click of the next visit went to "Leave" again (in the game: a click on an item
# closed the room); and a release with the laser off the panel was dropped, so the next click fired the old button. Every panel is released when the
# room opens and after it closes, and a release is always sent.
var vb

func _aim_at_panel(h, pn: String, px: Vector2) -> void:
	var pd: Dictionary = vb.gr_panels[pn]
	var qt: Transform3D = (pd["quad"] as MeshInstance3D).global_transform
	var wsz: Vector2 = (pd["world"] as Vector2) * vb.world_scale
	var pxs: Vector2 = pd["px"]
	var local := Vector3((px.x / pxs.x - 0.5) * wsz.x, (0.5 - px.y / pxs.y) * wsz.y, 0.0)
	h.ray_o = qt * local + qt.basis.z * 0.4 * vb.world_scale
	h.ray_d = -qt.basis.z

func _btn(text: String) -> Button:
	for c in (vb.gr_panels["items"]["vp"] as SubViewport).get_child(0).get_children():
		if c is Button and (c as Button).text == text:
			return c
	return null

func _click(h, pn: String, b: Button, release_off := false) -> void:
	vb.active_hand = h
	_aim_at_panel(h, pn, b.position + b.size * 0.5)
	vb._gr_pointer()
	vb._gr_trigger(true)
	if release_off:
		h.ray_d = Vector3.UP
		vb._gr_pointer()
	vb._gr_trigger(false)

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
	vb.world_scale = 14.667
	vb.xr_cam.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 1.5 * 14.667, 0.0))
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
	var ok: bool = vb._gr_open()
	print("K0 the room opens (in a paused game tree): ", ok, " (want true), tree paused ", paused, " (want true)")
	# K1: a click on an item selects it, the room stays open
	_click(rh, "items", vb.gr_item_btns["handsaw"])
	print("K1 a click on the hand saw: it is on the bench ", vb.gr_key == "handsaw", " (want true), the room is open ", vb.grip_room_open, " (want true)")
	# K2: the press on Leave closes the room; its release never comes (the frame loop does not run the room any more)
	vb.active_hand = rh
	var lb: Button = _btn("Leave the room")
	_aim_at_panel(rh, "items", lb.position + lb.size * 0.5)
	vb._gr_pointer()
	vb._gr_trigger(true)
	print("K2 the press on Leave: the room is closed ", not vb.grip_room_open, " (want true), tree paused ", paused, " (want false)")
	# K3: the next visit: a click on an item is a click on that item
	ok = vb._gr_open()
	_click(rh, "items", vb.gr_item_btns["paper"])
	print("K3 next visit, a click on the paper: it is on the bench ", vb.gr_key == "paper", " (want true), the room is open ", vb.grip_room_open, " (want true)")
	# K4: a press whose release comes with the laser off the panel does not stay held
	_click(rh, "items", vb.gr_item_btns["handsaw"], true)
	print("K4 released off the panel: no press is open ", vb.gr_press_panel == "", " (want true)")
	_click(rh, "items", vb.gr_item_btns["paper"])
	print("K5 then a click on the paper is a click on the paper: ", vb.gr_key == "paper", " (want true), the room is open ", vb.grip_room_open, " (want true)")
	# K6: leave by the button again, twice in a row: still the same
	for i in 2:
		vb.active_hand = rh
		lb = _btn("Leave the room")
		_aim_at_panel(rh, "items", lb.position + lb.size * 0.5)
		vb._gr_pointer()
		vb._gr_trigger(true)
		vb._gr_open()
		_click(rh, "items", vb.gr_item_btns["shotgun"])
	print("K6 leaving by the button twice and clicking an item each time: the gun is on the bench ", vb.gr_key == "shotgun", " (want true), the room is open ", vb.grip_room_open, " (want true)")
	# K7: a press that is still open when the next one comes is closed first
	_aim_at_panel(rh, "items", vb.gr_item_btns["paper"].position + vb.gr_item_btns["paper"].size * 0.5)
	vb._gr_pointer()
	vb._gr_trigger(true)
	vb._gr_trigger(true)
	print("K7 two presses without a release: no error, the room is open ", vb.grip_room_open, " (want true)")
	quit()
