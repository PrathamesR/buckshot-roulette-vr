extends SceneTree
# (iteration 87) The reworked pause menu: tabs down the left, one row for each setting with a plain description, switches (ON / OFF), sliders
# (world size, seat height, volume) and choices (hands, item size); a laser click or drag reaches them, nothing is cut off, the menu opens on
# the page it was left on. (It replaces iteration 84's test of the five-tab button menu.)
var vb

func _click_at(px: Vector2) -> void:
	for pressed in [null, true, false]:
		var ev: InputEvent
		if pressed == null:
			var mm := InputEventMouseMotion.new()
			mm.position = px
			mm.global_position = px
			ev = mm
		else:
			var mb := InputEventMouseButton.new()
			mb.button_index = MOUSE_BUTTON_LEFT
			mb.pressed = pressed
			mb.position = px
			mb.global_position = px
			mb.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
			ev = mb
		(vb.pause_vp as SubViewport).push_input(ev, true)

func _drag(a: Vector2, b: Vector2) -> void:
	var mm := InputEventMouseMotion.new()
	mm.position = a; mm.global_position = a
	(vb.pause_vp as SubViewport).push_input(mm, true)
	var mb := InputEventMouseButton.new()
	mb.button_index = MOUSE_BUTTON_LEFT; mb.pressed = true; mb.position = a; mb.global_position = a; mb.button_mask = MOUSE_BUTTON_MASK_LEFT
	(vb.pause_vp as SubViewport).push_input(mb, true)
	for i in 1:
		var m2 := InputEventMouseMotion.new()
		var mid := a.lerp(b, 0.5)
		m2.position = mid; m2.global_position = mid; m2.button_mask = MOUSE_BUTTON_MASK_LEFT
		(vb.pause_vp as SubViewport).push_input(m2, true)
	var m3 := InputEventMouseMotion.new()
	m3.position = b; m3.global_position = b; m3.button_mask = MOUSE_BUTTON_MASK_LEFT
	(vb.pause_vp as SubViewport).push_input(m3, true)
	var mu := InputEventMouseButton.new()
	mu.button_index = MOUSE_BUTTON_LEFT; mu.pressed = false; mu.position = b; mu.global_position = b; mu.button_mask = 0
	(vb.pause_vp as SubViewport).push_input(mu, true)

func _center(c: Control) -> Vector2:
	return c.get_global_rect().get_center()

func _shown() -> Array:
	var out := []
	for id in vb.pause_btns:
		if (vb.pause_btns[id] as Button).is_visible_in_tree():
			out.append(str(id))
	out.sort()
	return out

func _slider_x(id: String, v: float) -> Vector2:
	var sl: HSlider = vb.pause_sliders[id]
	var r := sl.get_global_rect()
	return Vector2(r.position.x + 22.0 + (v - sl.min_value) / (sl.max_value - sl.min_value) * (r.size.x - 44.0), r.get_center().y)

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
	vb.world_scale = vb._ref_scale()
	vb.seat = vb._def_seat()
	vb.xr_cam.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 1.5, 0.0))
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
	vb.blackout = MeshInstance3D.new(); vb.fx_root.add_child(vb.blackout)
	vb.vignette = MeshInstance3D.new(); vb.fx_root.add_child(vb.vignette)
	vb._pause_open()
	# N1: what is there
	var inside := true
	var panel := Rect2(Vector2.ZERO, Vector2(vb.pause_size))
	for id in vb.pause_btns:
		var bb: Button = vb.pause_btns[id]
		inside = inside and panel.encloses(bb.get_global_rect())
	for id in vb.pause_sliders:
		inside = inside and panel.encloses((vb.pause_sliders[id] as HSlider).get_global_rect())
	for tb in vb.pause_tabs.values():
		inside = inside and panel.encloses((tb as Button).get_global_rect())
	var rows_n := 0
	var most := 0
	for pg in vb.PAUSE_PAGES:
		rows_n += (pg[2] as Array).size()
		most = maxi(most, (pg[2] as Array).size())
	print("N1 the pause menu: ", vb.pause_tabs.size(), " tabs (want 11: 3 on the first level, 8 in the VR options), ", rows_n, " rows (want 29: 140 Letter brightness gone, 142 Playtest report), at most ", most, " rows on a page (want 5), ", vb.pause_btns.size(), " buttons, ", vb.pause_sliders.size(), " sliders (want 3), all inside the panel ", inside, " (want true), the panel is ", vb.pause_size, " px")
	# N2: nothing is cut off: every button text fits its button, every title fits one line, every description fits its place
	var bad := []
	for id in vb.pause_btns:
		var b: Button = vb.pause_btns[id]
		for t in (["ON", "OFF", "Open", "Close", "Start", "Leave", "Not here", "Press again", "Reset", "Quit"] if b.text in ["ON", "OFF", "Open", "Close", "Start", "Leave", "Not here", "Press again", "Reset", "Quit"] else [b.text]):
			var f: Font = b.get_theme_font("font")
			var fs := int(b.get_meta("fs", 28))
			while fs > 14 and f.get_string_size(str(t), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > b.size.x - 24.0:
				fs -= 1
			if f.get_string_size(str(t), HORIZONTAL_ALIGNMENT_LEFT, -1, b.get_theme_font_size("font_size")).x > b.size.x - 10.0:
				bad.append("button " + str(id) + " '" + str(t) + "'")
	for id in vb.pause_labels:
		var tl: Label = (vb.pause_labels[id] as Array)[0]
		var dl: Label = (vb.pause_labels[id] as Array)[1]
		var f2: Font = tl.get_theme_font("font")
		if f2.get_string_size(tl.text, HORIZONTAL_ALIGNMENT_LEFT, -1, tl.get_theme_font_size("font_size")).x > tl.size.x:
			bad.append("title " + str(id))
		var h: float = f2.get_multiline_string_size(dl.text, HORIZONTAL_ALIGNMENT_LEFT, dl.size.x, dl.get_theme_font_size("font_size")).y
		if h > dl.size.y:
			bad.append("description " + str(id) + " " + str(h))
		if dl.get_theme_font_size("font_size") < 17:
			bad.append("description " + str(id) + " too small " + str(dl.get_theme_font_size("font_size")))
	print("N2 nothing is cut off (buttons, titles, descriptions): ", bad.is_empty(), " (want true) ", bad)
	# N3: every page shows its rows and the two buttons on top; nothing overlaps
	var ok := true
	var overlap := 0
	for pg in vb.PAUSE_PAGES:
		if str(pg[0]) in ["vr", "back"]:
			continue                                              # (iteration 108) the opener and the way back have no rows of their own
		vb._pause_pressed("tab:" + str(pg[0]))
		var shown: Array = _shown()
		var want := ["resume", "recenter"]
		for row in (pg[2] as Array):
			var rid := str(row[1])
			if str(row[0]) == "seg":
				for k in (row[4] as Array).size():
					want.append(rid + ":" + str(k))
			elif str(row[0]) != "slider":
				want.append(rid)
		if str(pg[0]) == "game":
			want.erase("gamemenu")
		want.sort()
		ok = ok and shown == want and vb.pause_page == str(pg[0])
		var rects := []
		for id in shown:
			rects.append((vb.pause_btns[id] as Button).get_global_rect())
		for id in vb.pause_sliders:
			if (vb.pause_sliders[id] as HSlider).is_visible_in_tree():
				rects.append((vb.pause_sliders[id] as HSlider).get_global_rect())
		for i in rects.size():
			for j in range(i + 1, rects.size()):
				if (rects[i] as Rect2).intersects(rects[j]):
					overlap += 1
		for tb in vb.pause_tabs.values():
			for r in rects:
				if (r as Rect2).intersects((tb as Button).get_global_rect()):
					overlap += 1
	print("N3 every page shows its controls and Resume / Recenter only: ", ok, " (want true), overlapping controls: ", overlap, " (want 0)")
	# N4: a laser click on a tab, then on a switch
	vb._pause_pressed("tab:size")
	_click_at(_center(vb.pause_tabs["comfort"]))
	var on_comfort: bool = vb.pause_page == "comfort"
	var v0: bool = vb.comfort_vignette
	var t0: String = (vb.pause_btns["vignette"] as Button).text
	_click_at(_center(vb.pause_btns["vignette"]))
	print("N4 a laser click on the Comfort tab opens that page: ", on_comfort, " (want true); a click on the vignette switch flips it: ", vb.comfort_vignette != v0, " (want true), ", t0, " -> ", (vb.pause_btns["vignette"] as Button).text, ", filled when ON: ", (vb.pause_btns["vignette"] as Button).has_theme_stylebox_override("normal") == vb.comfort_vignette, " (want true)")
	# N5: a control of another page is out of reach
	var g0: bool = vb.grip_size_match
	_click_at(_center(vb.pause_btns["gripsize:1"]))
	print("N5 a hidden control of the Dev settings page takes no click: ", vb.grip_size_match == g0, " (want true)")
	# N6: the item size choice (iteration 109: on the Dev settings page; 140: back on Controls)
	_click_at(_center(vb.pause_tabs["items"]))
	_click_at(_center(vb.pause_btns["gripsize:1"]))
	var f1: bool = (vb.pause_btns["gripsize:1"] as Button).has_theme_stylebox_override("normal")
	var f0: bool = (vb.pause_btns["gripsize:0"] as Button).has_theme_stylebox_override("normal")
	print("N6 on the Controls page the choice 'As the table's' works: ", not vb.grip_size_match, " (want true), it is drawn chosen: ", f1 and not f0, " (want true); the room button reads ", (vb.pause_btns["room"] as Button).text)
	_click_at(_center(vb.pause_btns["gripsize:0"]))
	print("N6b 'Same everywhere' again: ", vb.grip_size_match, " (want true)")
	# N7: the page is kept while the menu is closed
	vb._pause_close()
	vb._pause_open()
	print("N7 the menu opens on the page it was left on: ", vb.pause_page, " (want items: the page left on)")
	vb._pause_pressed("tab:game")
	vb._pause_pressed("menu")
	var armed: String = vb.pause_confirm
	var armed_text: String = (vb.pause_btns["menu"] as Button).text
	vb._pause_pressed("tab:size")
	print("N8 Main menu was armed (", armed, ", the button said '", armed_text, "') and a tab press clears it: '", vb.pause_confirm, "' (want '')")
	# N9: the world size slider: dragged with the laser, the size changes when it is let go; the menu comes back on the Size page
	if not vb.pause_open:
		vb._pause_open()
	vb._pause_pressed("tab:size")
	var w0: float = vb.world_scale
	var sz: HSlider = vb.pause_sliders["size"]
	print("N9a the size slider at ", sz.value, " (want 100) reads '", (vb.pause_vals["size"] as Label).text, "'")
	_drag(_slider_x("size", 100.0), _slider_x("size", 150.0))
	print("N9 dragging the size slider to 150 %: the readout is ", snappedf(vb._ref_scale() / vb.world_scale * 100.0, 1.0), " % (want about 150), the world scale changed: ", not is_equal_approx(vb.world_scale, w0), " (want true), the menu is open again on the page ", vb.pause_open, " ", vb.pause_page, " (want true size), the slider shows ", snappedf(sz.value, 1.0), " '", (vb.pause_vals["size"] as Label).text, "'")
	# N10: the seat height slider
	var h_before: float = round((vb.seat.y - vb._ref_seat_y()) / vb.world_scale * 100.0)
	var hs: HSlider = vb.pause_sliders["height"]
	_drag(_slider_x("height", h_before), _slider_x("height", h_before - 20.0))
	var h_after: float = round((vb.seat.y - vb._ref_seat_y()) / vb.world_scale * 100.0)
	print("N10 dragging the seat height slider 20 cm lower: the seat went ", snappedf(h_after - h_before, 1.0), " cm (want about -20), the slider reads '", (vb.pause_vals["height"] as Label).text, "' (the seat is now ", h_after, " cm from the reference)")
	# N11: the Reset button
	_click_at(_center(vb.pause_btns["sizereset"]))
	print("N11 Reset: back to the default size ", is_equal_approx(vb.world_scale, vb._def_scale()), " (want true), the seat at its default ", is_equal_approx(vb.seat.y, vb._def_seat().y), " (want true), the slider shows the size again: ", is_equal_approx((vb.pause_sliders["size"] as HSlider).value, snappedf(vb._ref_scale() / vb.world_scale * 100.0, 5.0)), " (want true)")
	# N12: the volume slider is heard while it moves and written when it is let go
	vb._pause_pressed("tab:options")
	var fw := FileAccess.open(vb.GOPT_PATH, FileAccess.WRITE)
	fw.store_var({"setting_volume": 0.5, "setting_language": "en", "setting_music_enabled": true, "setting_colorblind": false, "setting_greyscale_death": true})
	fw.close()
	AudioServer.set_bus_volume_db(0, linear_to_db(0.5))
	var vs: HSlider = vb.pause_sliders["vol"]
	_drag(_slider_x("vol", 50.0), _slider_x("vol", 80.0))
	var fr := FileAccess.open(vb.GOPT_PATH, FileAccess.READ)
	var saved = fr.get_var()
	fr.close()
	print("N12 dragging the volume slider to 80 %: the game volume is ", snappedf(vb._gopt_volume(), 0.01), " (want about 0.8), the options file got ", snappedf(float((saved as Dictionary).get("setting_volume")), 0.01), " (want the same), the rest kept: ", (saved as Dictionary).size() == 5, " (want true), reads '", (vb.pause_vals["vol"] as Label).text, "'")
	# N13: the hands choice
	vb._pause_pressed("tab:look")
	_click_at(_center(vb.pause_btns["handlook:3"]))
	var light: bool = vb.hand_lit and vb.hand_tone == 2
	_click_at(_center(vb.pause_btns["handlook:0"]))
	print("N13 hands: 'Light' makes them lit and light: ", light, " (want true), 'Flat': ", not vb.hand_lit, " (want true), 'Flat' is drawn chosen: ", (vb.pause_btns["handlook:0"] as Button).has_theme_stylebox_override("normal"), " (want true)")
	_click_at(_center(vb.pause_btns["handlook:2"]))
	print("N13b 'Normal' again: ", vb.hand_lit and vb.hand_tone == 1, " (want true)")
	# N14: the game menu row only in a match
	vb._pause_pressed("tab:game")
	var sp_row: bool = (vb.pause_rows["gamemenu"] as Control).visible
	scene.name = "mp_main"
	vb._pause_page_apply()
	var mp_row: bool = (vb.pause_rows["gamemenu"] as Control).visible
	scene.name = "main"
	vb._pause_page_apply()
	print("N14 the game-menu row: single player ", sp_row, " (want false), in a match ", mp_row, " (want true)")
	# N15: the tab of the open page is drawn filled
	var sel: bool = (vb.pause_tabs["game"] as Button).has_theme_stylebox_override("normal")
	var other: bool = (vb.pause_tabs["options"] as Button).has_theme_stylebox_override("normal")
	print("N15 the open page's tab is drawn filled: ", sel, " (want true), the others are not: ", not other, " (want true)")
	# N16 (iteration 108): two levels. The first shows Game / Options / VR options, the VR options show their own pages and a way back
	vb._pause_pressed("tab:game")
	var top_ok: bool = true
	for id in vb.pause_tabs:
		top_ok = top_ok and (vb.pause_tabs[id] as Button).visible == (id in ["game", "options", "vr"])
	_click_at(_center(vb.pause_tabs["vr"]))
	var vr_ok: bool = vb.pause_vr and vb.pause_page == "look"
	for id in vb.pause_tabs:
		vr_ok = vr_ok and (vb.pause_tabs[id] as Button).visible == (id in ["back", "look", "size", "comfort", "items", "hands", "multi", "dev"])
	_click_at(_center(vb.pause_tabs["comfort"]))
	vb._pause_close()
	vb._pause_open()
	var kept: bool = vb.pause_vr and vb.pause_page == "comfort"
	_click_at(_center(vb.pause_tabs["back"]))
	var back_ok: bool = not vb.pause_vr and vb.pause_page == "game"
	_click_at(_center(vb.pause_tabs["vr"]))
	print("N16 levels: first level shows only Game / Options / VR options ", top_ok, " (want true); VR options opens the Display page with its eight tabs ", vr_ok, " (want true); reopening keeps the page ", kept, " (want true); Back returns to Game ", back_ok, " (want true); VR options again comes back to the page left on: ", vb.pause_page, " (want comfort)")
	# N17: the generic names: the first level uses only plain names, every VR page the plain name of what it holds
	var names := []
	for pg in vb.PAUSE_PAGES:
		names.append(str(pg[1]))
	print("N17 page names: ", names)
	vb._pause_close()
	quit()
