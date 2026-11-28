extends SceneTree
# (iteration 90) The menus' texts keep to their places: in the pause menu no description reaches the control of its row (a slider, a switch, a choice),
# and in the pause menu and the grip room's panels every text fits its label or button after the fit (nothing is cut off or runs under a neighbour).
var vb
func _text_of(c: Control) -> String:
	return (c as Label).text if c is Label else (c as Button).text
func _fits(c: Control) -> bool:
	var f: Font = c.get_theme_font("font")
	var fs: int = c.get_theme_font_size("font_size")
	var w := c.size.x - (16.0 if c is Button else 2.0)
	if c is Label and (c as Label).autowrap_mode != TextServer.AUTOWRAP_OFF:
		return f.get_multiline_string_size(_text_of(c), HORIZONTAL_ALIGNMENT_LEFT, c.size.x, fs).y <= c.size.y
	return f.get_string_size(_text_of(c), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x <= w
func _walk(n: Node, out: Array) -> void:
	for ch in n.get_children():
		if ch is Label or ch is Button:
			out.append(ch)
		_walk(ch, out)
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
	var scene := Node3D.new(); scene.name = "main"; root.add_child(scene)
	vb.cur_scene = scene
	vb.left_hand.was_active = true
	vb.right_hand.was_active = true
	vb._pause_refresh()
	# the pause menu: the text of a row ends before its control starts
	var overlap := 0
	var rows := 0
	for pg in vb.PAUSE_PAGES:
		for row in (pg[2] as Array):
			var id := str(row[1])
			var rn: Control = vb.pause_rows[id]
			var labels: Array = vb.pause_labels[id]
			var left_of_control := 99999.0
			for ch in rn.get_children():
				if ch is Button or ch is HSlider:
					left_of_control = minf(left_of_control, (ch as Control).position.x)
			rows += 1
			for l in labels:
				var lc := l as Label
				if lc.position.x + lc.size.x > left_of_control - 4.0:
					overlap += 1
					print("   row ", id, " text reaches the control: ", lc.position.x + lc.size.x, " > ", left_of_control)
				if lc.position.y + lc.size.y > vb.PM_ROW_H - 8.0:
					overlap += 1
					print("   row ", id, " text runs over the line under the row: ", lc.position.y + lc.size.y)
	print("L1 pause menu: ", rows, " rows, texts reaching a control or the line under the row: ", overlap, " (want 0)")
	# every text of the pause menu fits
	var bad := 0
	var all: Array = []
	_walk(vb.pause_vp, all)
	for c in all:
		if (c as Control).get_theme_font_size("font_size") < 13 and not (c is Label and (c as Label).autowrap_mode != TextServer.AUTOWRAP_OFF):
			pass
	for pg in vb.PAUSE_PAGES:
		vb.pause_page = str(pg[0])
		vb._pause_page_apply()
		vb._pause_refresh()
		for c in all:
			if not (c as Control).is_visible_in_tree() or not (c.has_meta("fs") or c.has_meta("fs0")):
				continue
			if not _fits(c as Control):
				bad += 1
				print("   page ", pg[0], ": '", _text_of(c), "' does not fit (", (c as Control).size, ", font ", (c as Control).get_theme_font_size("font_size"), ")")
	print("L2 pause menu: texts that do not fit their place on any page: ", bad, " (want 0)")
	# a long text on a button shrinks
	vb.gr_msg = "Put down what you hold"
	vb.gr_msg_t = 5.0
	vb._pause_refresh()
	var rb: Button = vb.pause_btns["room"]
	print("L3 a long text on the room button still fits: ", _fits(rb), " (want true), its font got smaller: ", rb.get_theme_font_size("font_size") < 28, " (want true)")
	# the grip room's panels
	DirAccess.remove_absolute(ProjectSettings.globalize_path(vb.GRIPS_PATH))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(vb.GR_GUN_CACHE))
	vb.world_scale = 1.0
	vb.xr_cam.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 1.5, 0.0))
	var bait := Node3D.new(); bait.name = "VRBootBeacon"; vb.fx_root.add_child(bait)
	vb._gr_open()
	var rbad := 0
	var rn_total := 0
	for it in ["shotgun~hand1", "beer", "shotgun", "paper", "handsaw~open"]:
		vb._gr_select(it)
		vb.gr_dirty = true
		vb._gr_fit_all()
		var rall: Array = []
		for pn in vb.gr_panels:
			_walk((vb.gr_panels[pn] as Dictionary)["vp"] as Node, rall)
		for c in rall:
			if not (c.has_meta("fs0")):
				continue
			rn_total += 1
			if not _fits(c as Control):
				rbad += 1
				print("   room '", it, "': '", _text_of(c), "' does not fit (", (c as Control).size, ", font ", (c as Control).get_theme_font_size("font_size"), ")")
	print("L4 grip room: ", int(rn_total > 100), " (want 1: more than a hundred texts checked), texts that do not fit: ", rbad, " (want 0)")
	# long texts in the room shrink too
	var lab: Label = vb.gr_hpos_label
	lab.text = "hand 123 cm ahead of the stock's neck and a good deal more to say about it"
	vb._gr_fit_all()
	print("L5 a long room text is fitted: ", _fits(lab), " (want true), smaller than 22: ", lab.get_theme_font_size("font_size") < 22, " (want true)")
	quit()
