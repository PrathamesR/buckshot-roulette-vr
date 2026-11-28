# Pause menu
# (Part of the Buckshot Roulette VR mod. Chain position 28: this file extends 27_world_size.gd; see src/README.md.)
extends "27_world_size.gd"

const PAUSE_HAND_SCALE := 0.46                     # the pause menu held in the left hand is this share of its full size

var pause_hand_pos := Vector3.ZERO

var pause_hand_ok := false

var pause_tree_paused := false     # (iteration 46) the pause menu paused the game (single player only)

var pause_quad: MeshInstance3D

var pause_btns := {}                         # every button of the menu, by id (the segments of a choice are "id:0", "id:1" ...)

var pause_confirm := ""

var pause_px := NO_HIT

var pause_last := NO_HIT

# (iteration 87) Reworked for an average gamer: tabs down the left, one row for every setting with a plain description, a switch (ON / OFF),
# a slider or a choice on the right of the row; texts shrink to fit their place (nothing is cut off). Resume and "Sit here" stay on top.
var pause_size := Vector2i(1160, 760)

var pause_world := Vector2(1.276, 0.836)     # metres (909 px a metre, as it always was)

# The pages: [page id, tab label, rows]. A row: [kind, id, title, description (, choices for "seg")]; kinds: "toggle" (ON / OFF), "slider",
# "seg" (a choice of a few buttons), "button" (an action). The menu opens on the page it was left on.
const PAUSE_PAGES := [
	["game", "GAME", [
		["seg", "playtest", "Playtest report", "Mark this moment (or click the right stick). Save: logs and notes go to your Desktop.", ["Mark", "Save report"]],
		["button", "practice", "Multiplayer practice", "Play the multiplayer table on your own. It starts from the main menu, outside a lobby."],
		["button", "gamemenu", "Game menu", "The game's Continue / Disconnect menu (multiplayer match only)."],
		["button", "menu", "Main menu", "Leave this game for the main menu. In multiplayer leave with the game's own menu."],
		["button", "quit", "Quit game", "Close the game."]]],
	["options", "OPTIONS", [
		["slider", "vol", "Volume", "The game's own master volume."],
		["toggle", "music", "Music", "The background music."],
		["toggle", "colorblind", "Colour-blind mode", "The game's own setting for colours that are easier to tell apart."],
		["toggle", "greyscale", "Grey on death", "The picture turns grey when you die."]]],
	["vr", "VR OPTIONS", []],
	["back", "< BACK", []],
	["look", "DISPLAY", [
		["toggle", "retro", "Retro colours", "The game's chunky few-colour look. Off gives smooth colours."],
		["toggle", "panel", "Floating panel", "Shows the game's own menus and text as a panel floating in front of you."],
		["seg", "handlook", "Hand lighting", "How your hands are lit. Flat is always bright.", ["Flat", "Dark", "Normal", "Light"]],
		["toggle", "monitor", "PC monitor view", "Lets the PC window show what you see. Off saves a little speed."]]],
	["size", "SIZE & SEAT", [
		["slider", "size", "World size", "100 % is normal. Smaller shrinks the table and the room around you, bigger grows them."],
		["slider", "height", "Seat height", "Moves your eyes up or down. Raise it if the table feels too low."],
		["toggle", "sizegest", "Resize with both hands", "Squeeze both grips and move your hands apart or together. It can start by accident."],
		["button", "sizereset", "Reset size and seat", "Back to the normal size and the normal seat height."]]],
	["comfort", "COMFORT", [
		["toggle", "vignette", "Comfort vignette", "Darkens the edges of your view while you walk. It is easier on the stomach."],
		["toggle", "walk", "Walk with the stick", "Move around the building with the thumbstick."],
		["toggle", "helpsign", "Bathroom sign", "The sign with the controls next to the bathroom door."]]],
	["items", "CONTROLS", [
		["toggle", "tut", "Tutorial messages", "The short how-to words the first time you use an item. Each game mode has its own. Turning it on shows them all once more."],
		["toggle", "hints", "Item hints", "Faint [ ] marks on everything you can pick up or press. Off: only when you point at it."],
		["toggle", "trigani", "Game animation on trigger", "Off: the trigger just takes an item like the grip does. On: it also plays the game's own animation for it."],
		["seg", "gripsize", "Item size in hand", "The same size in every game mode, or the (smaller) size it has on the table.", ["Same everywhere", "As the table's"]]]],
	["hands", "HANDS", [
		["button", "hsetup", "Hand set-up", "Move and tilt the hands you see with buttons, so they sit where your real hands are."],
		["button", "hoffreset", "Reset hand position", "The standard hand position and tilt again."]]],
	["multi", "MULTIPLAYER", [
		["toggle", "mplaser", "Multiplayer laser", "A laser from your hand in a match. Off: touch things with your hands."],
		["toggle", "vrtag", "VR tag in Steam name", "Adds [VR] to your Steam name in a lobby so everyone sees it. Steam lists old names on your profile."]]],
	["dev", "DEV SETTINGS", [
		["button", "room", "Grip tuner room", "For tinkerers: a room where you set how each item sits in your hand."]]]]
# (iteration 140) The user: "game animation on trigger should not be a dev setting, similarly recheck the stuff in other places" and "remove the
# letter brightness setting". Player choices left the DEV page: Game animation on trigger and Item size in hand -> CONTROLS, PC monitor view ->
# DISPLAY; Letter brightness is gone (the god letter keeps the saved paper_tone, default 0.85). Only the grip tuner room is a dev thing.

# (iteration 108) Two levels, like other games: the first has the game's own pages and one "VR OPTIONS" tab; that one opens the second level, where
# every page of the VR mod is, with a "< BACK" tab on top. The tabs of a level, in order.
const PAUSE_TOP_TABS := ["game", "options", "vr"]
const PAUSE_VR_TABS := ["back", "look", "size", "comfort", "items", "hands", "multi", "dev"]

const PM_TAB_X := 24.0
const PM_TAB_W := 220.0
const PM_TAB_H := 64.0
const PM_TOP := 128.0                        # the first row / tab
const PM_CX := 264.0                         # the rows' left edge
const PM_CW := 872.0
const PM_ROW_H := 108.0
const PM_GREY := Color(0.72, 0.72, 0.72)

var pause_page := "game"

var pause_vr := false                        # (iteration 108) the VR options level is open

var pause_vr_page := "look"                   # ...and the page of it that was shown last

var pause_tabs := {}                         # page id -> its tab Button

var pause_page_of := {}                      # control id -> the page it is on (Resume and Recenter are on none)

var pause_pages_node := {}                   # page id -> the node with its rows

var pause_rows := {}                         # row id -> its node

var pause_sliders := {}                      # slider id -> HSlider

var pause_vals := {}                         # slider id -> the Label with its value

var pause_labels := {}                       # row id -> [title Label, description Label]

var pause_grab_tex: ImageTexture = null

# A small 2D menu of our own (the game has none), drawn into its own viewport and shown on a quad.
func _make_pause() -> void:
	pause_vp = SubViewport.new()
	pause_vp.name = "VRBootPauseUI"
	pause_vp.size = pause_size
	pause_vp.disable_3d = true
	pause_vp.transparent_bg = false
	pause_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(pause_vp)

	var th := Theme.new()
	th.default_font = _game_font()
	th.default_font_size = 30
	th.set_stylebox("normal", "Button", _box(UI_BLACK, UI_WHITE, 3))
	th.set_stylebox("hover", "Button", _box(UI_LIME, UI_LIME, 3))
	th.set_stylebox("pressed", "Button", _box(UI_WHITE, UI_WHITE, 3))
	th.set_stylebox("disabled", "Button", _box(UI_BLACK, Color(0.4, 0.4, 0.4), 3))
	th.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	th.set_color("font_color", "Button", UI_WHITE)
	th.set_color("font_hover_color", "Button", UI_BLACK)
	th.set_color("font_pressed_color", "Button", UI_BLACK)
	th.set_color("font_disabled_color", "Button", Color(0.55, 0.55, 0.55))
	th.set_color("font_color", "Label", UI_WHITE)

	var root := Control.new()
	root.theme = th
	root.size = Vector2(pause_size)
	pause_vp.add_child(root)
	var frame := ColorRect.new()
	frame.color = UI_WHITE
	frame.size = Vector2(pause_size)
	root.add_child(frame)
	var bg := ColorRect.new()
	bg.color = UI_BLACK
	bg.position = Vector2(6, 6)
	bg.size = Vector2(pause_size) - Vector2(12, 12)
	root.add_child(bg)
	var title := Label.new()
	title.text = "PAUSED"
	title.add_theme_font_size_override("font_size", 58)
	title.position = Vector2(PM_TAB_X + 12.0, 16.0)
	title.size = Vector2(400, 76)
	root.add_child(title)
	for i in 2:
		var tb := Button.new()
		tb.position = Vector2(548.0 + float(i) * 292.0, 20.0)
		tb.size = Vector2(280, 72)
		tb.text = "Resume" if i == 0 else "Sit here (recenter)"
		tb.set_meta("fs", 32)
		tb.clip_text = true
		tb.focus_mode = Control.FOCUS_NONE
		tb.pressed.connect(_pause_pressed.bind("resume" if i == 0 else "recenter"))
		root.add_child(tb)
		pause_btns["resume" if i == 0 else "recenter"] = tb
	var rule := ColorRect.new()                                  # a line under the header and one between the tabs and the rows
	rule.color = Color(1, 1, 1, 0.35)
	rule.position = Vector2(24, 108)
	rule.size = Vector2(pause_size.x - 48, 2)
	root.add_child(rule)
	var vrule := ColorRect.new()
	vrule.color = Color(1, 1, 1, 0.35)
	vrule.position = Vector2(PM_CX - 10.0, PM_TOP)
	vrule.size = Vector2(2, float(pause_size.y) - PM_TOP - 24.0)
	root.add_child(vrule)
	for pi in PAUSE_PAGES.size():
		var pg: Array = PAUSE_PAGES[pi]
		var tab := Button.new()
		tab.position = Vector2(PM_TAB_X, PM_TOP)                  # (placed by _pause_page_apply for the level that is open)
		tab.size = Vector2(PM_TAB_W, PM_TAB_H)
		tab.text = str(pg[1])
		tab.set_meta("fs", 26)
		tab.clip_text = true
		tab.focus_mode = Control.FOCUS_NONE
		tab.pressed.connect(_pause_pressed.bind("tab:" + str(pg[0])))
		root.add_child(tab)
		pause_tabs[str(pg[0])] = tab
		var pnode := Control.new()
		pnode.name = "page_" + str(pg[0])
		pnode.size = Vector2(pause_size)
		pnode.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(pnode)
		pause_pages_node[str(pg[0])] = pnode
		var rows: Array = pg[2]
		for ri in rows.size():
			_pause_row(pnode, str(pg[0]), rows[ri] as Array, ri)
	_pause_page_apply()

	var shader := Shader.new()
	# (iteration 32) depth-tested again: your other hand, the table and the dealer are in front of it when they are nearer
	shader.code = PAUSE_SHADER.replace("render_mode unshaded, cull_disabled;", "render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;")
	pause_mat = ShaderMaterial.new()
	pause_mat.shader = shader
	pause_mat.render_priority = 102
	pause_mat.set_shader_parameter("tex", pause_vp.get_texture())
	var quad := QuadMesh.new()
	quad.size = pause_world
	pause_quad = MeshInstance3D.new()
	pause_quad.name = "VRBootPauseQuad"
	pause_quad.mesh = quad
	pause_quad.material_override = pause_mat
	pause_quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pause_quad.visible = false
	fx_root.add_child(pause_quad)
	_pause_refresh()

# One row of a page: the title and the description on the left, the control on the right.
func _pause_row(pnode: Control, page: String, row: Array, ri: int) -> void:
	var kind := str(row[0])
	var id := str(row[1])
	var rn := Control.new()
	rn.name = "row_" + id
	rn.position = Vector2(PM_CX, PM_TOP + float(ri) * PM_ROW_H)
	rn.size = Vector2(PM_CW, PM_ROW_H - 6.0)
	rn.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pnode.add_child(rn)
	pause_rows[id] = rn
	var seg_n := (row[4] as Array).size() if kind == "seg" else 0
	# (iteration 90) the width of the texts: up to the control of the row (a slider starts 306 px, a switch 200 px, a choice 396 px from the right edge)
	var text_w := 440.0 if kind == "seg" else (500.0 if kind == "slider" else 600.0)
	var tl := Label.new()
	tl.text = str(row[2])
	tl.clip_text = true                                          # (90) a label that is cut keeps its place; one that is not grows under the control next to it
	tl.position = Vector2(16.0, 3.0)
	tl.size = Vector2(text_w, 40.0)
	tl.set_meta("fs", 30)
	rn.add_child(tl)
	var dl := Label.new()
	dl.text = str(row[3])
	dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dl.clip_text = true
	dl.position = Vector2(16.0, 42.0)
	dl.size = Vector2(text_w, 58.0)
	dl.set_meta("fs", 21)
	dl.add_theme_color_override("font_color", PM_GREY)
	rn.add_child(dl)
	pause_labels[id] = [tl, dl]
	var sep := ColorRect.new()
	sep.color = Color(1, 1, 1, 0.18)
	sep.position = Vector2(16.0, PM_ROW_H - 8.0)
	sep.size = Vector2(PM_CW - 32.0, 2.0)
	rn.add_child(sep)
	pause_page_of[id] = page
	var ry := (PM_ROW_H - 6.0 - 60.0) * 0.5
	match kind:
		"toggle", "button":
			var b := Button.new()
			b.position = Vector2(PM_CW - 16.0 - 200.0, ry)
			b.size = Vector2(200.0, 60.0)
			b.set_meta("fs", 28)
			b.clip_text = true
			b.focus_mode = Control.FOCUS_NONE
			b.pressed.connect(_pause_pressed.bind(id))
			rn.add_child(b)
			pause_btns[id] = b
		"seg":
			var ch: Array = row[4]
			var sw := 396.0
			var bw := (sw - 8.0 * float(seg_n - 1)) / float(seg_n)
			for k in seg_n:
				var b := Button.new()
				b.position = Vector2(PM_CW - 16.0 - sw + float(k) * (bw + 8.0), ry)
				b.size = Vector2(bw, 60.0)
				b.text = str(ch[k])
				b.set_meta("fs", 26)
				b.clip_text = true
				b.focus_mode = Control.FOCUS_NONE
				b.pressed.connect(_pause_pressed.bind(id + ":" + str(k)))
				rn.add_child(b)
				pause_btns[id + ":" + str(k)] = b
				pause_page_of[id + ":" + str(k)] = page
		"slider":
			var sl := _pause_slider_make(id)
			sl.position = Vector2(PM_CW - 16.0 - 306.0, ry + 8.0)
			sl.size = Vector2(210.0, 44.0)
			rn.add_child(sl)
			pause_sliders[id] = sl
			var vl := Label.new()
			vl.position = Vector2(PM_CW - 16.0 - 90.0, ry)
			vl.size = Vector2(90.0, 60.0)
			vl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			vl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			vl.set_meta("fs", 28)
			vl.clip_text = true
			rn.add_child(vl)
			pause_vals[id] = vl

# A slider the laser can drag: a lime filled track and a round handle. It changes the number at once and does the work when it is let go
# (the size and the seat height reopen the menu at the new size, volume is heard at once and written to the game's options at the end).
func _pause_slider_make(id: String) -> HSlider:
	var sl := HSlider.new()
	sl.focus_mode = Control.FOCUS_NONE
	match id:
		"size":
			sl.min_value = SIZE_MIN * 100.0
			sl.max_value = SIZE_MAX * 100.0
			sl.step = SIZE_STEP * 100.0
			sl.value = 100.0
		"paper":
			sl.min_value = 30.0
			sl.max_value = 100.0
			sl.step = 5.0
			sl.value = 85.0
		"height":
			sl.min_value = -HEIGHT_DOWN_M * 100.0
			sl.max_value = HEIGHT_UP_M * 100.0
			sl.step = 1.0
			sl.value = 0.0
		_:
			sl.min_value = 0.0
			sl.max_value = 100.0
			sl.step = 5.0
			sl.value = 100.0
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.25, 0.25, 0.25)
	track.set_corner_radius_all(6)
	track.content_margin_top = 6.0
	track.content_margin_bottom = 6.0
	var fill := StyleBoxFlat.new()
	fill.bg_color = UI_LIME
	fill.set_corner_radius_all(6)
	fill.content_margin_top = 6.0
	fill.content_margin_bottom = 6.0
	sl.add_theme_stylebox_override("slider", track)
	sl.add_theme_stylebox_override("grabber_area", fill)
	sl.add_theme_stylebox_override("grabber_area_highlight", fill)
	if pause_grab_tex == null:
		var n := 44
		var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
		var c := Vector2(n * 0.5 - 0.5, n * 0.5 - 0.5)
		for y in n:
			for x in n:
				var d := Vector2(float(x), float(y)).distance_to(c)
				var a := clampf(float(n) * 0.5 - d, 0.0, 1.0)
				var col := UI_WHITE if d > float(n) * 0.5 - 6.0 else UI_BLACK
				img.set_pixel(x, y, Color(col.r, col.g, col.b, a))
		pause_grab_tex = ImageTexture.create_from_image(img)
	for ic in ["grabber", "grabber_highlight", "grabber_disabled"]:
		sl.add_theme_icon_override(ic, pause_grab_tex)
	sl.value_changed.connect(_pause_slider_moved.bind(id))
	sl.drag_started.connect(func(): sl.set_meta("dragging", true))
	sl.drag_ended.connect(_pause_slider_done.bind(id))
	return sl

func _pause_slider_text(id: String, v: float) -> String:
	match id:
		"size":
			return "%d %%" % int(round(v))
		"height":
			return "%+d cm" % int(round(v))
	return "%d %%" % int(round(v))

# The number beside the slider follows the handle; the volume is heard while you drag.
func _pause_slider_moved(v: float, id: String) -> void:
	(pause_vals[id] as Label).text = _pause_slider_text(id, v)
	if id == "vol":
		_gopt_volume_set(v / 100.0, false)
	elif id == "paper":
		_paper_tone_set(v / 100.0)                       # (iteration 93) the letter follows the handle

# The handle was let go: do what the slider is for.
func _pause_slider_done(changed: bool, id: String) -> void:
	var sl: HSlider = pause_sliders[id]
	sl.set_meta("dragging", false)
	if not changed:
		return
	match id:
		"size":
			_size_nudge(sl.value / 100.0 - _ref_scale() / world_scale, 0.0)
		"height":
			_size_nudge(0.0, sl.value - round((seat.y - _ref_seat_y()) / world_scale * 100.0))
		"vol":
			_gopt_volume_set(sl.value / 100.0, true)
		"paper":
			_save_settings()
	_pause_refresh()

# Only the rows of the page that is open are shown (a hidden control gets no laser clicks); its tab is drawn filled.
func _pause_page_apply() -> void:
	for pg in pause_pages_node:
		(pause_pages_node[pg] as Control).visible = str(pg) == pause_page
	var lvl: Array = PAUSE_VR_TABS if pause_vr else PAUSE_TOP_TABS
	for pg in pause_tabs:
		var tbx: Button = pause_tabs[pg]
		var ix := lvl.find(str(pg))
		tbx.visible = ix >= 0
		if ix >= 0:
			tbx.position = Vector2(PM_TAB_X, PM_TOP + float(ix) * (PM_TAB_H + 8.0))
	(pause_rows["gamemenu"] as Control).visible = _in_mp_match()      # (iteration 85) only in a match
	for pgd in PAUSE_PAGES:                                           # (iteration 109) no gap where a row is hidden: the shown rows stack from the top
		var slot := 0
		for rowd in (pgd[2] as Array):
			var rnode: Control = pause_rows[str(rowd[1])]
			if rnode.visible:
				rnode.position.y = PM_TOP + float(slot) * PM_ROW_H
				slot += 1
	for pg in pause_tabs:
		var tb: Button = pause_tabs[pg]
		if str(pg) == pause_page:
			for st in ["normal", "hover", "pressed"]:
				tb.add_theme_stylebox_override(st, _box(UI_WHITE, UI_WHITE, 3))
			for cn in ["font_color", "font_hover_color", "font_pressed_color"]:
				tb.add_theme_color_override(cn, UI_BLACK)
		else:
			for st in ["normal", "hover", "pressed"]:
				tb.remove_theme_stylebox_override(st)
			for cn in ["font_color", "font_hover_color", "font_pressed_color"]:
				tb.remove_theme_color_override(cn)

# A switch: ON is filled lime with black letters, OFF is the plain outline.
func _pause_switch(id: String, on: bool) -> void:
	var b: Button = pause_btns[id]
	b.text = "ON" if on else "OFF"
	_pause_fill(b, on)

# A button drawn filled (on / chosen) or plain.
func _pause_fill(b: Button, filled: bool) -> void:
	if filled:
		for st in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(st, _box(UI_LIME, UI_LIME, 3))
		for cn in ["font_color", "font_hover_color", "font_pressed_color"]:
			b.add_theme_color_override(cn, UI_BLACK)
	else:
		for st in ["normal", "hover", "pressed"]:
			b.remove_theme_stylebox_override(st)
		for cn in ["font_color", "font_hover_color", "font_pressed_color"]:
			b.remove_theme_color_override(cn)

# The font of a button shrinks until its text fits inside it (never cut off).
func _pause_fit_button(b: Button) -> void:
	var fs := int(b.get_meta("fs", 28))
	var f: Font = b.get_theme_font("font")
	if f == null:
		return
	while fs > 14 and f.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > b.size.x - 24.0:
		fs -= 1
	b.add_theme_font_size_override("font_size", fs)

# The font of a label shrinks until its text fits its place (one line when it has no wrapping, else the height).
func _pause_fit_label(l: Label) -> void:
	var fs := int(l.get_meta("fs", 24))
	var f: Font = l.get_theme_font("font")
	if f == null:
		return
	while fs > 13:
		var sz: Vector2
		if l.autowrap_mode == TextServer.AUTOWRAP_OFF:
			sz = f.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
			if sz.x <= l.size.x - 4.0:
				break
		else:
			sz = f.get_multiline_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, l.size.x, fs)
			if sz.y <= l.size.y - 4.0:
				break
		fs -= 1
	l.add_theme_font_size_override("font_size", fs)

# The state of a switch.
func _pause_flag(id: String) -> bool:
	match id:
		"vignette":
			return comfort_vignette
		"walk":
			return stick_walk
		"panel":
			return panel_visible
		"hints":
			return hint_dim
		"sizegest":
			return size_gesture
		"helpsign":
			return help_sign and not help_hidden_run
		"retro":
			return retro_look
		"monitor":
			return monitor_view
		"music":
			return _gopt_flag("music_enabled", true)
		"colorblind":
			return _gopt_flag("colorblind", false)
		"greyscale":
			return _gopt_flag("greyscale_death", true)
		"trigani":
			return trigger_anim
		"tut":
			return _tut_on()
		"mplaser":
			return mp_laser
		"vrtag":
			return vr_name_tag
	return false

func _pause_refresh() -> void:
	for pg in PAUSE_PAGES:
		for row in (pg[2] as Array):
			if str(row[0]) == "toggle":
				_pause_switch(str(row[1]), _pause_flag(str(row[1])))
	var look_i := (hand_tone + 1) if hand_lit else 0
	for k in 4:
		_pause_fill(pause_btns["handlook:%d" % k], k == look_i)
	for k in 2:
		_pause_fill(pause_btns["gripsize:%d" % k], (k == 0) == grip_size_match)
	var ptt := _pt_button_texts()                      # (iteration 142)
	for k in 2:
		(pause_btns["playtest:%d" % k] as Button).text = str(ptt[k])
	var vals := {"size": _ref_scale() / world_scale * 100.0, "height": round((seat.y - _ref_seat_y()) / world_scale * 100.0), "vol": _gopt_volume() * 100.0, "paper": paper_tone * 100.0}
	for id in pause_sliders:
		var sl: HSlider = pause_sliders[id]
		if not bool(sl.get_meta("dragging", false)):
			sl.set_value_no_signal(float(vals[id]))
			(pause_vals[id] as Label).text = _pause_slider_text(id, float(vals[id]))
	(pause_btns["sizereset"] as Button).text = "Reset"
	(pause_btns["hoffreset"] as Button).text = "Reset"
	(pause_btns["hsetup"] as Button).text = "Start"
	(pause_btns["room"] as Button).text = gr_msg if (gr_msg_t > 0.0 and gr_msg != "") else "Open"
	(pause_btns["gamemenu"] as Button).text = "Close" if _mp_menu_open() else "Open"
	var pl := _mp_practice_label()
	(pause_btns["practice"] as Button).text = "Leave" if pl.begins_with("Leave") else ("Not here" if pl.contains(":") else "Start")
	(pause_btns["practice"] as Button).disabled = pause_btns["practice"].text == "Not here"
	var in_mp := _in_mp_scene()
	(pause_btns["menu"] as Button).text = "Not here" if in_mp else ("Press again" if pause_confirm == "menu" else "Leave")
	(pause_btns["menu"] as Button).disabled = in_mp
	(pause_btns["quit"] as Button).text = "Press again" if pause_confirm == "quit" else "Quit"
	_pause_fill(pause_btns["menu"], pause_confirm == "menu")
	_pause_fill(pause_btns["quit"], pause_confirm == "quit")
	for id in pause_btns:
		_pause_fit_button(pause_btns[id])
	for tb in pause_tabs.values():
		_pause_fit_button(tb)
	for id in pause_labels:
		for l in (pause_labels[id] as Array):
			_pause_fit_label(l)
	for id in pause_vals:
		_pause_fit_label(pause_vals[id])

func _pause_toggle() -> void:
	if grip_room_open:
		_gr_leave("menu button")                        # (iteration 76) the menu button leaves the grip tuner room
		return
	if pause_open:
		_pause_close()
	else:
		_pause_open()

func _pause_open() -> void:
	if pause_open or xr_cam == null:
		return
	# (iteration 46) also in the menus and in multiplayer (it was single-player only, so the practice table button could not
	# be reached). Only the single-player game is paused under it: pausing the menus' or a multiplayer match's scene tree
	# would stop the game talking to Steam and the other players.
	pause_open = true
	pause_confirm = ""
	_pause_page_apply()
	_pause_refresh()
	var ws := world_scale
	var cam := xr_cam.global_transform
	var fwd := -cam.basis.z
	fwd.y = 0.0
	if fwd.length() < 0.2:
		fwd = Vector3(-sin(anchor_yaw), 0.0, -cos(anchor_yaw))
	fwd = fwd.normalized()
	var pos := cam.origin + fwd * (1.1 * ws)
	pos.y = cam.origin.y - 0.08 * ws
	(pause_quad.mesh as QuadMesh).size = pause_world * ws
	pause_quad.global_transform = Transform3D(Basis.looking_at(fwd, Vector3.UP), pos)
	pause_quad.visible = true
	pause_hand_ok = false
	_pause_follow()
	pause_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	pause_tree_paused = _in_main_scene()
	if pause_tree_paused:
		get_tree().paused = true
	print("VRBoot: paused" if pause_tree_paused else "VRBoot: pause menu open (the game keeps running)")
	_log_flush("pause menu open")

func _pause_close() -> void:
	if not pause_open:
		return
	if hand_cfg_on:
		_hand_cfg_end(hand_cfg_step >= 2)          # (93) closing the menu any other way leaves the room as it was; (94) once the result is shown it is kept
	pause_open = false
	pause_confirm = ""
	pause_hand_ok = false
	if pause_tree_paused:
		get_tree().paused = false
	pause_tree_paused = false
	pause_quad.visible = false
	pause_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_pause_leave()
	print("VRBoot: resumed")
	_log_flush("pause menu closed")

func _pause_pressed(id: String) -> void:
	if id != "menu" and id != "quit":
		pause_confirm = ""
	if id.begins_with("tab:"):
		var tid := id.substr(4)
		if tid == "vr":                                    # (iteration 108) into the VR options: the page it was left on (the first when none)
			pause_vr = true
			tid = pause_vr_page if PAUSE_VR_TABS.has(pause_vr_page) and pause_vr_page != "back" else "look"
		elif tid == "back":
			pause_vr = false
			tid = "game"
		elif PAUSE_VR_TABS.has(tid):                       # a page of the other level: switch the level with it
			pause_vr = true
		elif PAUSE_TOP_TABS.has(tid):
			pause_vr = false
		pause_page = tid                                   # (iteration 84)
		if pause_vr and tid != "vr":
			pause_vr_page = tid
		_pause_page_apply()
		_pause_refresh()
		return
	if id.begins_with("playtest:"):                        # (iteration 142) 48_playtest.gd: a mark in the log / the report zip
		if id == "playtest:0":
			_pt_mark("pause menu")
		else:
			_pt_report_start()
		_pause_refresh()
		return
	if id.begins_with("handlook:"):                        # (iteration 87) the hands: flat / dark / normal / light
		var hl := int(id.substr(9))
		hand_lit = hl > 0
		if hand_lit:
			hand_tone = hl - 1
		_apply_hand_shader()
		_save_settings()
		_pause_refresh()
		return
	if id.begins_with("hcmove:") or id.begins_with("hcturn:"):   # (iteration 114) move / turn the controller model, one step a press
		var k := int(id.get_slice(":", 1))
		var axis := k / 2
		var sgn := 1.0 if k % 2 == 1 else -1.0
		if id.begins_with("hcmove:"):
			hand_ctrl_mm[axis] += sgn * HCTRL_STEP_MM
		else:
			hand_ctrl_deg[axis] += sgn * HCTRL_STEP_DEG
		print("VRBoot: controller model moved ", hand_ctrl_mm, " mm, turned ", hand_ctrl_deg, " deg")
		_save_settings()
		_pause_refresh()
		return
	if id.begins_with("hmove:") or id.begins_with("hturn:"):     # (iteration 132) move / tilt the hand against the controller, one step a press
		var k2 := int(id.get_slice(":", 1))
		var ax2 := k2 / 2
		var sg2 := 1.0 if k2 % 2 == 1 else -1.0
		if id.begins_with("hmove:"):
			hand_off[ax2] = clampf(hand_off[ax2] + sg2 * HAND_STEP_MM, -HAND_M_MAX_MM, HAND_M_MAX_MM)
		else:
			hand_tilt_deg[ax2] = clampf(hand_tilt_deg[ax2] + sg2 * HAND_STEP_DEG, -HAND_TILT_MAX_DEG, HAND_TILT_MAX_DEG)
		_hand_off_apply()
		print("VRBoot: hand moved ", hand_off, " mm, tilted ", hand_tilt_deg, " deg")
		_save_settings()
		_pause_refresh()
		return
	if id.begins_with("gripsize:"):
		grip_size_match = id.ends_with(":0")
		_save_settings()
		_pause_refresh()
		return
	match id:
		"resume":
			_pause_close()
		"recenter":
			_pause_close()
			_recenter_by_hand()
		"vignette":
			comfort_vignette = not comfort_vignette
			_save_settings()
		"walk":
			stick_walk = not stick_walk
			_save_settings()
		"panel":
			panel_visible = not panel_visible
			_save_settings()
		"hints":
			hint_dim = not hint_dim
			_save_settings()
		"sizegest":
			size_gesture = not size_gesture
			_save_settings()
		"sizereset":
			_size_reset()
		"trigani":
			trigger_anim = not trigger_anim            # (iteration 93)
			_save_settings()
		"tut":
			_tut_toggle()                              # (iteration 93) for the mode you are in; it saves itself
		"hoffreset":
			hand_off = HAND_DEFAULT_MM                 # (iteration 93; 112: the standard position is the one the user chose)
			hand_tilt_deg = HAND_DEFAULT_TILT_DEG       # (132; 135 the default tilt)
			_hand_off_apply()
			_save_settings()
		"hsetup":
			_hand_cfg_start()
		"hreset":
			hand_off = HAND_DEFAULT_MM                 # (iteration 132) the hand's place and tilt back to the standard
			hand_tilt_deg = HAND_DEFAULT_TILT_DEG
			_hand_off_apply()
			print("VRBoot: hand place and tilt reset")
			_save_settings()
		"hcreset":
			hand_ctrl_mm = Vector3.ZERO
			hand_ctrl_deg = Vector3.ZERO
			print("VRBoot: controller model reset")
			_save_settings()
		"helpsign":
			if help_hidden_run:
				help_hidden_run = false
				help_sign = true
			else:
				help_sign = not help_sign
			_save_settings()
		"retro":
			retro_look = not retro_look
			retro_t = 0.0
			_save_settings()
		"monitor":
			monitor_view = not monitor_view
			_monitor_apply()
			_save_settings()
		"menu":
			if _in_mp_scene():
				pass                     # (iteration 46) leave a lobby or match through the game's own menu (it tells Steam)
			elif pause_confirm == "menu":
				_pause_close()
				print("VRBoot: leaving to the main menu")
				get_tree().change_scene_to_file("res://scenes/menu.tscn")
				return
			else:
				pause_confirm = "menu"
		"mplaser":
			mp_laser = not mp_laser
			_save_settings()
		"vrtag":
			vr_name_tag = not vr_name_tag
			_save_settings()
			print("VRBoot: VR tag in the Steam name = ", "on" if vr_name_tag else "off")
		"music":
			_gopt_flag_set("music_enabled", not _gopt_flag("music_enabled", true))
		"colorblind":
			_gopt_flag_set("colorblind", not _gopt_flag("colorblind", false))
		"greyscale":
			_gopt_flag_set("greyscale_death", not _gopt_flag("greyscale_death", true))
		"gamemenu":
			if _in_mp_match():
				_pause_close()
				_mp_menu_toggle()
				return
		"room":
			if _gr_can_open() == "":
				_pause_close()
				_gr_open()
				return
			gr_msg = _gr_can_open()
			gr_msg_t = 2.5
		"practice":
			if _mp_practice_toggle():
				_pause_close()
				return
		"quit":
			if pause_confirm == "quit":
				print("VRBoot: quit from the pause menu")
				_online_restore_now()                          # (iteration 100) your Steam name is put back first
				get_tree().paused = false
				get_tree().quit()
				return
			pause_confirm = "quit"
	_pause_refresh()

# World-space ray against a quad: returns (u, v, distance), or (-1, -1, INF) when it misses.
func _ray_quad(o: Vector3, d: Vector3, t: Transform3D, size: Vector2) -> Vector3:
	var n := t.basis.z.normalized()
	var denom := d.dot(n)
	if absf(denom) < 0.0001:
		return Vector3(-1.0, -1.0, INF)
	var dist := (t.origin - o).dot(n) / denom
	if dist < 0.0:
		return Vector3(-1.0, -1.0, INF)
	var local := t.affine_inverse() * (o + d * dist)
	var u := local.x / size.x + 0.5
	var v := 0.5 - local.y / size.y
	if u < 0.0 or u > 1.0 or v < 0.0 or v > 1.0:
		return Vector3(-1.0, -1.0, INF)
	return Vector3(u, v, dist)

# The menu is held in the left hand like a tablet (above it, a little towards you, turned to your face). Without a left
# controller it stays where it opened.
func _pause_follow() -> void:
	var lh := left_hand
	if lh == null or lh.grip == null or not lh.was_active or xr_cam == null or not is_instance_valid(xr_cam):
		return
	var ws := world_scale
	var head := xr_cam.global_position
	var want := lh.grip.global_transform.origin + Vector3.UP * (0.11 * ws)
	var tow := head - want
	if tow.length() > 0.001:
		want += tow.normalized() * (0.05 * ws)
	if head.distance_to(want) < 0.30 * ws:
		want = head + (want - head).normalized() * (0.30 * ws)       # never nearer than a reading distance
	if not pause_hand_ok:
		pause_hand_pos = want
	else:
		pause_hand_pos = pause_hand_pos.lerp(want, 1.0 - exp(-get_process_delta_time() * 22.0))
	var away := (pause_hand_pos - head).normalized()
	var upref := Vector3.UP if absf(away.y) < 0.98 else Vector3.BACK
	(pause_quad.mesh as QuadMesh).size = pause_world * ws * PAUSE_HAND_SCALE
	pause_quad.global_transform = Transform3D(Basis.looking_at(away, upref), pause_hand_pos)
	pause_hand_ok = true

func _pause_size() -> Vector2:
	return pause_world * world_scale * (PAUSE_HAND_SCALE if pause_hand_ok else 1.0)

func _pause_pointer() -> void:
	_pause_follow()
	if gr_msg_t > 0.0:
		gr_msg_t -= get_process_delta_time()
		if gr_msg_t <= 0.0:
			_pause_refresh()
	var h := active_hand
	ui_active = false
	ui_px = NO_HIT
	world_hit = false
	world_hit_dist = INF
	if mouse_ray != null and is_instance_valid(mouse_ray):
		mouse_ray.set("result", {})
	if _pause_poke():
		return                            # (iteration 140) a fingertip is at the menu: it, not the laser, points
	if h == null or not h.was_active:
		_pause_leave()
		return
	var hit := _ray_quad(h.ray_o, h.ray_d, pause_quad.global_transform, _pause_size())
	if hit.x < 0.0:
		_pause_leave()
		return
	ui_active = true                      # the laser turns blue and stops at the menu
	last_panel_dist = hit.z
	pause_px = Vector2(hit.x, hit.y) * Vector2(pause_size)
	if pause_last.distance_to(pause_px) > 0.4:
		var ev := InputEventMouseMotion.new()
		ev.position = pause_px
		ev.global_position = pause_px
		if pause_last.x >= 0.0:
			ev.relative = pause_px - pause_last
		pause_last = pause_px
		pause_vp.push_input(ev, true)

# (iteration 140) The user: "user should be able to use his fingers to click on the pause menu buttons". The hand that does not hold the menu
# (both, when it is not held) presses with its index fingertip: within PM_POKE_NEAR_M in front of the menu it points and the spot under the tip
# is hovered; at PM_POKE_IN_M (or through the face) the mouse button goes down there, back out past PM_POKE_OUT_M it comes up (a click; drag a
# slider by moving along the face while pressed). Real metres.
const PM_POKE_NEAR_M := 0.06
const PM_POKE_IN_M := 0.004
const PM_POKE_OUT_M := 0.012
const PM_POKE_BEHIND_M := 0.05
var pm_poke_down := false
var pm_poke_side := ""

func _pause_poke() -> bool:
	var ws := world_scale
	var t := pause_quad.global_transform
	var inv := t.affine_inverse()
	var sz := _pause_size()
	var best: Hand = null
	var best_z := INF
	var best_uv := Vector2.ZERO
	for hv in [right_hand, left_hand]:
		var h: Hand = hv
		if h == null or not h.was_active or h.grip == null:
			continue
		if pause_hand_ok and h == left_hand:
			continue                                  # that hand holds the menu
		var lp := inv * _hand_tip(h)
		var u := lp.x / sz.x + 0.5
		var v := 0.5 - lp.y / sz.y
		if u < 0.0 or u > 1.0 or v < 0.0 or v > 1.0:
			continue
		var near := PM_POKE_NEAR_M if h.side != pm_poke_side else PM_POKE_NEAR_M + 0.03
		if lp.z > near * ws or lp.z < -PM_POKE_BEHIND_M * ws:
			continue
		if lp.z < best_z:
			best = h
			best_z = lp.z
			best_uv = Vector2(u, v)
	if best == null:
		if pm_poke_down:
			pm_poke_down = false
			_pause_button(false)
		pm_poke_side = ""
		return false
	if pm_poke_side != "" and pm_poke_side != best.side and pm_poke_down:
		pm_poke_down = false
		_pause_button(false)
	pm_poke_side = best.side
	best.near_poke = true                             # the hand points (and bends its index a little: 47)
	ui_active = true
	last_panel_dist = maxf(best_z, 0.0)
	pause_px = best_uv * Vector2(pause_size)
	if pause_last.distance_to(pause_px) > 0.4:
		var ev := InputEventMouseMotion.new()
		ev.position = pause_px
		ev.global_position = pause_px
		if pause_last.x >= 0.0:
			ev.relative = pause_px - pause_last
		ev.button_mask = MOUSE_BUTTON_MASK_LEFT if pm_poke_down else 0
		pause_last = pause_px
		pause_vp.push_input(ev, true)
	if not pm_poke_down and best_z <= PM_POKE_IN_M * ws:
		pm_poke_down = true
		_pause_button(true)
		best.grip.trigger_haptic_pulse("haptic", 0.0, 0.25, 0.04, 0.0)
	elif pm_poke_down and best_z > PM_POKE_OUT_M * ws:
		pm_poke_down = false
		_pause_button(false)
	return true

func _pause_leave() -> void:
	if pause_last.x < 0.0:
		return
	var ev := InputEventMouseMotion.new()
	ev.position = Vector2(-50, -50)
	ev.global_position = ev.position
	pause_last = NO_HIT
	pause_vp.push_input(ev, true)

func _pause_button(pressed: bool) -> void:
	var at := pause_px if pause_px.x >= 0.0 else (pause_last if pause_last.x >= 0.0 else Vector2(-50, -50))
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = pressed
	ev.position = at
	ev.global_position = at
	ev.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	pause_vp.push_input(ev, true)

# Sit down where you are: the same as clicking the left stick.
func _recenter_by_hand() -> void:
	needs_recenter = false
	walk_off = Vector3.ZERO
	walk_to_table = false
	hold_for_dealer = false
	_place_origin(false)
	print("VRBoot: recentered by hand")


# ------------------------------------------------------------------ fades


# (iteration 52) The user: in the main menu a line "VR Mod by SkoomaEveryday" with the version (0.<iteration> for now).
# (iteration 53) It was on a CanvasLayer, which only the PC window draws (the VR panel copies the window's main canvas):
# now it is a copy of the game's own version label (same font), just above it, so the panel shows it. Plus "VR" under the
# game's 3D title (a Label3D, unshaded, facing the menu camera).
func _menu_credit(iteration: int) -> void:
	if cur_scene == null or cur_scene.name != "menu" or cur_scene.get_node_or_null("VRBootCreditDone") != null:
		return
	var mark := Node.new()
	mark.name = "VRBootCreditDone"
	cur_scene.add_child(mark)
	var txt := "VR Mod by SkoomaEveryday   v0.%d" % iteration
	var ver := cur_scene.get_node_or_null("Camera/dialogue UI/menu ui/main screen/version") as Label
	var lb: Label
	if ver != null:
		lb = ver.duplicate(0) as Label
		lb.name = "VRBootCredit"
		lb.offset_top = ver.offset_top - 30.0
		lb.offset_bottom = ver.offset_bottom - 30.0
		ver.get_parent().add_child(lb)
	else:
		lb = Label.new()
		lb.name = "VRBootCredit"
		lb.add_theme_font_size_override("font_size", 14)
		lb.position = Vector2(12, 500)
		cur_scene.add_child(lb)
	lb.text = txt
	lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var title := cur_scene.get_node_or_null("title") as Node3D
	var cam := cur_scene.get_node_or_null("Camera") as Node3D
	if title != null and cam != null:
		# (iteration 55) "VR" as a red rubber stamp, slightly turned, under the right end of the logo (below "BY MIKE
		# KLUBNIKA", above START). The logo picture
		# is 1920 x 1080 on the title's plane; its text ends at row 1050 and column 1744.
		var px := func(x: float, y: float) -> Vector3:
			return title.global_transform * Vector3(x / 1920.0 * 2.0 - 1.0, 0.0, y / 1080.0 * 2.0 - 1.0)
		# (iteration 57) on the logo itself (60 % of the way to it floated in front of it), a hair in front of its plane
		var t := 0.995
		var row_len: float = (px.call(0.0, 1.0) - px.call(0.0, 0.0)).length() * t   # one picture row, as seen
		var at: Vector3 = cam.global_position.lerp(px.call(1560.0, 1150.0), t)
		var root := Node3D.new()
		root.name = "VRBootTitleVR"
		cur_scene.add_child(root)
		var xa := title.global_transform.basis.x.normalized()
		var ya := (-title.global_transform.basis.z).normalized()
		var za := xa.cross(ya).normalized()
		if za.dot(cam.global_position - at) < 0.0:
			za = -za
			xa = -xa
		var b := Basis(xa, ya, za) * Basis(Vector3(0, 0, 1), deg_to_rad(8.0))    # turned like a stamp
		root.global_transform = Transform3D(b, at)
		var red := Color(0.80, 0.10, 0.08)
		var cap := 120.0 * row_len                     # the letters: 120 picture rows high
		var vr := Label3D.new()
		vr.text = "VR"
		var fnt = load("res://fonts/AveriaSerif-Bold.ttf") if ResourceLoader.exists("res://fonts/AveriaSerif-Bold.ttf") else null
		if fnt is Font:
			vr.font = fnt
		vr.font_size = 160
		vr.outline_size = 0
		vr.modulate = red
		vr.pixel_size = cap / (0.70 * 160.0)
		vr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vr.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		root.add_child(vr)
		# the stamp's frame: four thin bars round the letters
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = red
		var hw := cap * 0.98
		var hh := cap * 0.72
		var th := cap * 0.09
		for e in [[Vector3(0, hh, 0), Vector3(hw * 2.0 + th, th, th * 0.2)], [Vector3(0, -hh, 0), Vector3(hw * 2.0 + th, th, th * 0.2)],
				[Vector3(-hw, 0, 0), Vector3(th, hh * 2.0 + th, th * 0.2)], [Vector3(hw, 0, 0), Vector3(th, hh * 2.0 + th, th * 0.2)]]:
			var bar := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = e[1]
			bar.mesh = bm
			bar.material_override = mat
			bar.position = e[0]
			root.add_child(bar)
	print("VRBoot: main menu credit line shown (", txt, ")", "" if title != null else " - no 3D title found")


# ---- the hand room (iterations 93, 94, rebuilt in 108) ----------------------------------------------------------------------
# "Hand set-up" (HANDS page): the game is paused, the menu hides, and the headset gets a plain room with two glowing hands floating in front of you (your
# own hands are hidden). You put each controller where its hand is, as if you wore the hand like a glove, and hold still for HAND_M_HOLD_S seconds (or press
# A / X): where the glowing hand is, seen from the controller, is where your hand has to be drawn. So the hand is placed on the controller from where it
# really is (sideways, up and forward), not from body proportions (94 worked the forward move out from the arm span; it did not fit for everybody).
const HAND_M_HOLD_S := 1.4                      # both controllers in their hands and still this long: the set-up is taken
const HAND_M_NEAR_M := 0.30                     # a controller counts as "at" its hand this far (real metres) from the hand's grip point
const HAND_M_STEADY_MM := 20.0                  # ...and the result stays within this of its average while it is held
const HAND_M_FWD_M := 0.42                      # the glowing hands: ahead of the eyes...
const HAND_M_DOWN_M := 0.32                     # ...under them...
const HAND_M_SIDE_M := 0.19                     # ...and this far to each side of the middle (real metres)
const HAND_M_DONE_S := 2.0                      # the result stays in front of the eyes this long before the room closes
const HAND_M_MAX_MM := 200.0                    # the largest correction taken (mm, each way)

func _hand_room_make() -> void:
	_hand_room_free()
	var r := Node3D.new()
	r.name = "VRBootHandRoom"
	# the room is a world of its own for the headset's viewport (like the grip tuner room's): the table and the building are not in it
	hand_cfg_world = World3D.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.04, 0.045, 0.06)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.62, 0.68)
	env.ambient_light_energy = 0.9
	hand_cfg_world.environment = env
	for ang in [Vector3(-55.0, 25.0, 0.0), Vector3(-25.0, 200.0, 0.0)]:
		var dl := DirectionalLight3D.new()
		dl.rotation_degrees = ang
		dl.light_energy = 0.9 if ang.y < 100.0 else 0.5
		dl.shadow_enabled = false
		r.add_child(dl)
	hand_cfg_balls = []
	hand_cfg_ghosts = []
	hand_cfg_ctrls = []
	hand_cfg_lines = []
	for i in 2:
		var cn := _hand_ctrl_make("left" if i == 0 else "right")   # (iteration 109) the controller itself, where it really is
		r.add_child(cn)
		hand_cfg_ctrls.append(cn)
		var ln := MeshInstance3D.new()
		var lc := CylinderMesh.new()
		lc.top_radius = 0.0025
		lc.bottom_radius = 0.0025
		lc.height = 1.0
		lc.radial_segments = 6
		ln.mesh = lc
		var lm := StandardMaterial3D.new()
		lm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		lm.albedo_color = Color(1.0, 0.8, 0.2)
		ln.material_override = lm
		ln.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		r.add_child(ln)
		hand_cfg_lines.append(ln)
	for i in 2:
		var b := MeshInstance3D.new()                    # the glowing mark at the hand's grip point: lime when the controller is in the hand
		var bs := SphereMesh.new()
		bs.radius = 0.012
		bs.height = 0.024
		b.mesh = bs
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(0.45, 0.45, 0.45)
		b.material_override = m
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		r.add_child(b)
		hand_cfg_balls.append(b)
		var hh: Hand = left_hand if i == 0 else right_hand
		var g := Node3D.new()                            # the glowing hand: the hand's own shape, flat-coloured
		var src := (hh.poses.get("relaxed", hh.poses.get("open", null)) if hh != null else null) as MeshInstance3D
		if src != null and is_instance_valid(src):
			var d := src.duplicate() as MeshInstance3D
			d.visible = true
			d.transform = src.transform
			var gm := StandardMaterial3D.new()
			gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			gm.albedo_color = Color(0.25, 0.85, 1.0, 0.55)
			gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			gm.cull_mode = BaseMaterial3D.CULL_DISABLED
			d.material_override = gm
			d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			g.add_child(d)
		r.add_child(g)
		hand_cfg_ghosts.append(g)
	hand_cfg_hidden = []
	for c in fx_root.get_children():
		if c is Node3D and (c as Node3D).visible and c != hint_label and c != dot and c != left_hand.laser and c != right_hand.laser:
			(c as Node3D).visible = false
			hand_cfg_hidden.append(c)
	fx_root.add_child(r)
	hand_cfg_room = r
	hand_cfg_prev_world = null
	if xr_vp != null:
		hand_cfg_prev_world = xr_vp.world_3d
		xr_vp.world_3d = hand_cfg_world
	_hand_room_place()
	_hcb_make(r)

func _hand_room_free() -> void:
	if hand_cfg_room != null and is_instance_valid(hand_cfg_room):
		hand_cfg_room.queue_free()
		if xr_vp != null:
			xr_vp.world_3d = hand_cfg_prev_world        # null is right too: the headset viewport has no world of its own and follows the game's
		for c in hand_cfg_hidden:
			if c != null and is_instance_valid(c):
				(c as Node3D).visible = true
	hand_cfg_hidden = []
	hand_cfg_prev_world = null
	hand_cfg_world = null
	hand_cfg_room = null
	hand_cfg_balls = []
	hand_cfg_ghosts = []
	hand_cfg_ctrls = []
	hand_cfg_lines = []
	hcb_root = null
	hcb_btns = []
	hcb_info = null

# (iteration 109, rebuilt in 112) A Quest 3 controller (Touch Plus: no tracking ring) drawn in real metres (the node is scaled by the world size where it is
# placed), in the grip frame the game tracks. OpenXR's grip pose is the centre of the palm of a hand that holds the controller, so the handle passes through
# the origin along y, the top of it (head, thumbstick, buttons) up and leaning a little forward (-z), the trigger on the front of the handle under the head
# and the grip button on the palm side (-x for the right hand; the left hand is the mirror image). Sizes are the published ones for the Touch Plus (about
# 126 mm long, 67 mm wide, 43 mm deep); the shape is built from simple solids, not Meta's model (that is only available as a download from Meta).
# The yellow ball is the tracked grip point itself (the very point that is measured), the little cone points the way the controller aims (-z).
const HAND_CTRL_TILT_DEG := 20.0               # how far the top of the handle leans forward

func _hand_ctrl_part(parent: Node3D, mesh: Mesh, col: Color, pos: Vector3, rot_deg: Vector3 = Vector3.ZERO, rough: float = 0.55) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	mi.material_override = m
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

func _hand_ctrl_make(side: String = "right") -> Node3D:
	var root := Node3D.new()
	root.name = "VRBootHandCtrl"
	var sg := -1.0 if side == "left" else 1.0         # the palm side of the right hand is -x; of the left hand +x
	var body := Node3D.new()
	body.rotation_degrees = Vector3(-HAND_CTRL_TILT_DEG, 0.0, 0.0)   # about x: negative leans the top forward (-z)
	root.add_child(body)
	var white := Color(0.88, 0.88, 0.9)
	var dark := Color(0.1, 0.1, 0.12)
	var grey := Color(0.45, 0.45, 0.5)
	var hc := CylinderMesh.new()                      # the handle: about 33 mm across, 100 mm long, a little thinner at the bottom
	hc.top_radius = 0.0170
	hc.bottom_radius = 0.0150
	hc.height = 0.100
	hc.radial_segments = 20
	_hand_ctrl_part(body, hc, white, Vector3(0.0, -0.004, 0.0))
	var hm := CapsuleMesh.new()                       # the head: a rounded pod on top, 67 mm wide, reaching forward over the knuckles
	hm.radius = 0.0215
	hm.height = 0.067
	var head := _hand_ctrl_part(body, hm, white, Vector3(0.0, 0.052, -0.010), Vector3(0.0, 0.0, 90.0))
	head.scale = Vector3(1.0, 1.0, 1.0)
	var fm := CylinderMesh.new()                      # the dark top face with the thumbstick and the two buttons
	fm.top_radius = 0.0205
	fm.bottom_radius = 0.0205
	fm.height = 0.004
	_hand_ctrl_part(body, fm, dark, Vector3(0.0, 0.0735, -0.006), Vector3(-12.0, 0.0, 0.0))
	var sm := CylinderMesh.new()                      # thumbstick
	sm.top_radius = 0.0075
	sm.bottom_radius = 0.0055
	sm.height = 0.009
	_hand_ctrl_part(body, sm, grey, Vector3(sg * 0.002, 0.0785, 0.004), Vector3(-12.0, 0.0, 0.0))
	for k in 2:                                       # the two face buttons (A / B on the right, X / Y on the left), toward the thumb side of the thumbstick
		var bm := SphereMesh.new()
		bm.radius = 0.0052
		bm.height = 0.0104
		_hand_ctrl_part(body, bm, grey, Vector3(sg * (0.0105 + 0.002 * k), 0.0775, -0.012 - 0.0085 * k), Vector3.ZERO)
	var tm := BoxMesh.new()                           # the trigger: on the front of the handle, under the head
	tm.size = Vector3(0.014, 0.030, 0.010)
	_hand_ctrl_part(body, tm, dark, Vector3(0.0, 0.030, -0.0215), Vector3(18.0, 0.0, 0.0))
	var gm := BoxMesh.new()                           # the grip button: on the palm side of the handle
	gm.size = Vector3(0.007, 0.040, 0.016)
	_hand_ctrl_part(body, gm, grey, Vector3(-sg * 0.0175, 0.010, 0.0), Vector3.ZERO)
	var dm := StandardMaterial3D.new()
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dm.albedo_color = Color(1.0, 0.8, 0.2)
	dm.no_depth_test = true
	var dot := MeshInstance3D.new()                   # the tracked grip point
	var ds := SphereMesh.new()
	ds.radius = 0.008
	ds.height = 0.016
	dot.mesh = ds
	dot.material_override = dm
	dot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(dot)
	var ar := MeshInstance3D.new()                    # the cone along -z
	var ac := CylinderMesh.new()
	ac.top_radius = 0.0
	ac.bottom_radius = 0.008
	ac.height = 0.04
	ar.mesh = ac
	ar.position = Vector3(0.0, 0.0, -0.07)
	ar.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	ar.material_override = dm
	ar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(ar)
	return root

# Where the glowing hand of a side is (world; its grip frame: -z ahead, +y up, turned with the head's yaw only). It follows the head.
func _hand_goal(side: String) -> Transform3D:
	var ws := world_scale
	var head := xr_cam.global_position if xr_cam != null and is_instance_valid(xr_cam) else Vector3.ZERO
	var cb: Basis = xr_cam.global_transform.basis.orthonormalized() if xr_cam != null and is_instance_valid(xr_cam) else Basis.IDENTITY
	var right := cb.x
	right.y = 0.0
	right = right.normalized() if right.length() > 0.1 else Vector3.RIGHT
	var fwd := Vector3.UP.cross(right).normalized()           # horizontal, ahead of the head
	var sgn := -1.0 if side == "left" else 1.0
	var pos := head + fwd * (HAND_M_FWD_M * ws) + right * (sgn * HAND_M_SIDE_M * ws) + Vector3(0.0, -HAND_M_DOWN_M * ws, 0.0)
	return Transform3D(Basis(right, Vector3.UP, -fwd).orthonormalized(), pos)

# The glowing hands and their marks stand where _hand_goal says.
func _hand_room_place() -> void:
	if hand_cfg_room == null or not is_instance_valid(hand_cfg_room) or xr_cam == null or not is_instance_valid(xr_cam):
		return
	var ws := world_scale
	for i in hand_cfg_balls.size():
		var side := "left" if i == 0 else "right"
		var gt := _hand_goal(side)
		var b: Node3D = hand_cfg_balls[i]
		b.global_position = gt.origin
		b.scale = Vector3.ONE * ws
		if i < hand_cfg_ghosts.size():
			var g: Node3D = hand_cfg_ghosts[i]
			g.global_transform = Transform3D(gt.basis * Basis.from_scale(Vector3.ONE * ws), gt.origin)
		# (iteration 109) the controller at its real tracked pose, and a line from its grip point to the glowing hand's mark
		var hhc: Hand = left_hand if i == 0 else right_hand
		if i < hand_cfg_ctrls.size() and hhc != null:
			var cn: Node3D = hand_cfg_ctrls[i]
			var shown: bool = hhc.was_active
			cn.visible = shown
			if i < hand_cfg_lines.size():
				(hand_cfg_lines[i] as Node3D).visible = shown
			if shown:
				# (iteration 113) the model stands at the frame the hand is DRAWN in (the grip frame with the correction in it), not at the raw tracked
				# pose: the raw pose is a few cm behind and below the hand you see, so the model and your real hand were never together.
				var rw: Transform3D = hhc.grip.global_transform
				cn.global_transform = _hctrl_xf(hhc, rw)          # (114) with the +/- move and turn of the Hands page
				if i < hand_cfg_lines.size():
					var ln: Node3D = hand_cfg_lines[i]
					var seg := gt.origin - rw.origin
					var len := seg.length()
					ln.visible = len > 0.01 * ws
					if len > 0.0001:
						var up := seg / len
						var ref := Vector3.RIGHT if absf(up.dot(Vector3.RIGHT)) < 0.9 else Vector3.FORWARD
						var bx := ref.cross(up).normalized()
						var bz := bx.cross(up).normalized()
						ln.global_transform = Transform3D(Basis(bx, up * len, bz) * Basis.from_scale(Vector3(ws, 1.0, ws)), rw.origin + seg * 0.5)

# (iteration 114) Where the controller model is drawn for a hand frame: moved and turned by hand_ctrl_mm / hand_ctrl_deg (the left hand mirrored).
func _hctrl_xf(hh: Hand, frame: Transform3D) -> Transform3D:
	var ws := world_scale
	var sg := -1.0 if hh.side == "left" else 1.0
	var p := Vector3(hand_ctrl_mm.x * sg, hand_ctrl_mm.y, -hand_ctrl_mm.z) * 0.001 * ws
	var rb := Basis.from_euler(Vector3(deg_to_rad(hand_ctrl_deg.x), deg_to_rad(hand_ctrl_deg.y * sg), deg_to_rad(hand_ctrl_deg.z * sg)))
	var b := frame.basis.orthonormalized()
	return Transform3D(b * rb * Basis.from_scale(Vector3.ONE * ws), frame.origin + b * p)

# (iteration 115) The +/- buttons for the controller model float in the hand set-up room (they were rows of the Hands page in 114): a panel in
# front of you, below eye height, pressed by touching a button with the front of a controller (the controller models are seen there).
const HCB_W := 0.05                 # a button, real metres
const HCB_H := 0.04
const HCB_GAP := 0.012
const HCB_FWD_M := 0.50
const HCB_DOWN_M := 0.06
const HCB_TOUCH_Z := 0.03           # how far in front of / behind the panel a touch counts
var hcb_root: Node3D = null
var hcb_btns: Array = []            # [id, MeshInstance3D, Vector2 centre]
var hcb_info: Label3D = null
var hcb_in := {}                    # side -> the button the controller is in now ("" none)
var hcb_cd := 0.0

const HCB_ROWS := [
	["HAND MOVE", [["L", "hmove:0"], ["R", "hmove:1"], ["DOWN", "hmove:2"], ["UP", "hmove:3"], ["BACK", "hmove:4"], ["FWD", "hmove:5"]]],     # (iteration 132)
	["HAND TILT", [["PITCH-", "hturn:0"], ["PITCH+", "hturn:1"], ["YAW-", "hturn:2"], ["YAW+", "hturn:3"], ["ROLL-", "hturn:4"], ["ROLL+", "hturn:5"]]],
	["", [["HAND RESET", "hreset"]]]]          # (iteration 134) the controller model's rows are gone with the model (the user sets the hand by itself)

func _hcb_mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	return m

func _hcb_label(txt: String, size: int) -> Label3D:
	var l := Label3D.new()
	l.text = txt
	l.font_size = size
	l.pixel_size = 0.0006
	l.outline_size = 6
	l.modulate = Color.WHITE
	l.double_sided = false
	return l

func _hcb_make(r: Node3D) -> void:
	hcb_btns = []
	hcb_in = {}
	hcb_aim = {}
	hcb_trig = {}
	for h in [left_hand, right_hand]:                # (133) a trigger already held when the room opens is not a press
		if h != null and (h as Hand).was_active:
			hcb_trig[(h as Hand).side] = _hcb_trig_val(h) > HCB_TRIG_OFF
	hcb_cd = 0.0
	var ws := world_scale
	var cam := xr_cam.global_transform
	var fwd := -cam.basis.z
	fwd.y = 0.0
	if fwd.length() < 0.2:
		fwd = Vector3(-sin(anchor_yaw), 0.0, -cos(anchor_yaw))
	fwd = fwd.normalized()
	hcb_root = Node3D.new()
	hcb_root.name = "VRBootHandCtrlButtons"
	r.add_child(hcb_root)
	# 50 cm ahead, a little under the eyes: above the glowing hands (42 cm ahead, 32 cm down), so putting the controllers into them does not touch it
	var b := Basis.looking_at(fwd, Vector3.UP) * Basis(Vector3.RIGHT, deg_to_rad(-10.0))
	hcb_root.global_transform = Transform3D(b * Basis.from_scale(Vector3.ONE * ws), cam.origin + fwd * (HCB_FWD_M * ws) + Vector3.UP * (-HCB_DOWN_M * ws))
	var top := 0.075                                 # (134) three rows again
	for ri in HCB_ROWS.size():
		var row: Array = HCB_ROWS[ri]
		var y := top - float(ri) * (HCB_H + HCB_GAP)
		var items: Array = row[1]
		if str(row[0]) != "":
			var tl := _hcb_label(str(row[0]), 28)
			tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			tl.position = Vector3(-3.0 * (HCB_W + HCB_GAP) - 0.004, y, 0.0)
			hcb_root.add_child(tl)
		var wide := items.size() <= 2
		for ci in items.size():
			var it: Array = items[ci]
			var bw := HCB_W * (2.0 if wide else 1.0)
			var x := (float(ci) - float(items.size() - 1) * 0.5) * (bw + HCB_GAP)
			var bm := MeshInstance3D.new()
			var box := BoxMesh.new()
			box.size = Vector3(bw, HCB_H, 0.01)
			bm.mesh = box
			bm.material_override = _hcb_mat(Color(0.22, 0.22, 0.25))
			bm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			bm.position = Vector3(x, y, -0.006)
			hcb_root.add_child(bm)
			var lb := _hcb_label(str(it[0]), 22 if str(it[0]).length() > 4 else 30)
			lb.position = Vector3(x, y, 0.001)
			hcb_root.add_child(lb)
			hcb_btns.append([str(it[1]), bm, Vector2(x, y), box.size.x])
	hcb_info = _hcb_label("", 26)
	hcb_info.position = Vector3(0.0, top + HCB_H + 0.02, 0.0)
	hcb_root.add_child(hcb_info)
	_hcb_info_set()

func _hcb_info_set() -> void:
	if hcb_info == null or not is_instance_valid(hcb_info):
		return
	hcb_info.text = "POINT AT A BUTTON AND PULL THE TRIGGER, OR TOUCH IT   (B / Y: DONE)\nHAND  side %+d  up %+d  fwd %+d mm      tilt  pitch %+d  yaw %+d  roll %+d deg" % \
		[int(hand_off.x), int(hand_off.y), int(hand_off.z), int(hand_tilt_deg.x), int(hand_tilt_deg.y), int(hand_tilt_deg.z)]

# The front of a controller (the touch point), in the world.
func _hcb_tip(hh: Hand) -> Vector3:
	return hh.grip.global_transform * (Vector3(0.0, 0.0, -0.06) * world_scale)

# (iteration 133) The user: "add laser pointers to the hand calibration room - physically pressing the buttons when the hand position isn't right is
# pretty daunting." Each controller's laser (its aim ray) points at the panel; the button under it is lit pale and the trigger presses it. Touching a
# button with the front of a controller still works. HCB_TRIG_ON / _OFF: the trigger's press and let-go points.
const HCB_TRIG_ON := 0.6
const HCB_TRIG_OFF := 0.35
const HCB_LASER_IDLE_M := 0.6           # the laser's length when it is not on the panel (real metres)
const HCB_LASER_FAR_M := 3.0            # the panel is reached up to this far
var hcb_trig := {}                      # side -> the trigger is down
var hcb_aim := {}                       # side -> the button under the laser ("" none)

# The button at a point of the panel (its frame, real metres), "" none. pad: how much around a button still counts.
func _hcb_at(lp: Vector2, pad: float) -> String:
	for e in hcb_btns:
		var c: Vector2 = e[2]
		if absf(lp.x - c.x) <= float(e[3]) * 0.5 + pad and absf(lp.y - c.y) <= HCB_H * 0.5 + pad:
			return str(e[0])
	return ""

func _hcb_trig_val(hh: Hand) -> float:
	if hand_cfg_fake.has(hh.side):
		return float((hand_cfg_fake[hh.side] as Dictionary).get("trig", 0.0))
	return hh.grip.get_float("trigger")

# The laser of one hand at the panel: draws it (to the panel, or short when it misses) and gives the button under it.
func _hcb_laser(hh: Hand, inv: Transform3D) -> String:
	var ws := world_scale
	var o := hh.ray_o
	var d := hh.ray_d.normalized()
	var lo: Vector3 = inv * o
	var ld: Vector3 = inv.basis * d
	var length := HCB_LASER_IDLE_M * ws
	var id := ""
	if ld.z < -0.0001 or ld.z > 0.0001:
		var t := -lo.z / ld.z                           # where the ray meets the panel's plane (t in world units: d is a unit vector in the world)
		if t > 0.0 and t <= HCB_LASER_FAR_M * ws:
			var lp := lo + ld * t
			id = _hcb_at(Vector2(lp.x, lp.y), 0.002)
			var on_panel := absf(lp.x) <= 4.5 * (HCB_W + HCB_GAP) and lp.y <= 0.075 + 3.0 * (HCB_H + HCB_GAP) and lp.y >= 0.075 - 3.0 * (HCB_H + HCB_GAP)
			if id != "" or on_panel:
				length = t
	var ref := Vector3.UP if absf(d.y) < 0.98 else Vector3.RIGHT
	var bx := ref.cross(d).normalized()
	var bz := bx.cross(d).normalized()
	var thick := ws * (1.0 if id != "" else 0.6)
	hh.laser.global_transform = Transform3D(Basis(bx * thick, d * length, bz * thick), o + d * (length * 0.5))
	hh.laser_mat.albedo_color = UI_LIME if id != "" else Color(0.75, 0.75, 0.8)
	hh.laser.visible = true
	return id

func _hcb_tick(delta: float) -> void:
	if hcb_root == null or not is_instance_valid(hcb_root):
		return
	hcb_cd = maxf(hcb_cd - delta, 0.0)
	var inv := hcb_root.global_transform.affine_inverse()
	var hot := {}
	var aimed := {}
	for h in [left_hand, right_hand]:
		var hh: Hand = h
		if hh == null:
			continue
		var now := ""
		var at := ""
		if hh.was_active:
			var lp: Vector3 = inv * _hcb_tip(hh)           # real metres in the panel's frame (the panel is scaled by the world size)
			if absf(lp.z) <= HCB_TOUCH_Z:
				now = _hcb_at(Vector2(lp.x, lp.y), 0.004)
			at = _hcb_laser(hh, inv)                    # (iteration 133) the laser
		else:
			hh.laser.visible = false
		if now != "":
			hot[now] = true
		if at != "":
			aimed[at] = true
		var was := str(hcb_in.get(hh.side, ""))
		if now != "" and now != was and hcb_cd <= 0.0:
			hcb_cd = 0.2
			hh.grip.trigger_haptic_pulse("haptic", 0.0, 0.5, 0.05, 0.0)
			_hcb_press(now)
		hcb_in[hh.side] = now
		hcb_aim[hh.side] = at
		var tv := _hcb_trig_val(hh) if hh.was_active else 0.0
		var down := bool(hcb_trig.get(hh.side, false))
		var nd := tv > (HCB_TRIG_OFF if down else HCB_TRIG_ON)
		if nd and not down and at != "":               # the trigger pressed while the laser is on a button
			hh.grip.trigger_haptic_pulse("haptic", 0.0, 0.5, 0.05, 0.0)
			hot[at] = true
			_hcb_press(at)
		elif nd and at != "":
			hot[at] = true
		hcb_trig[hh.side] = nd
	for e in hcb_btns:
		var col := Color(0.22, 0.22, 0.25)
		if hot.has(str(e[0])):
			col = UI_LIME
		elif aimed.has(str(e[0])):
			col = Color(0.42, 0.48, 0.36)
		((e[1] as MeshInstance3D).material_override as StandardMaterial3D).albedo_color = col

func _hcb_press(id: String) -> void:
	_pause_pressed(id)                  # the same work as the old rows: one step, saved, logged
	if hand_cfg_step != 3:
		print("VRBoot: hand room: calibrating with the buttons (your hands and the controller models are shown; B / Y ends)")
	hand_cfg_step = 3                   # (iteration 132) the buttons' own step: your hands shown, no glove matching, no closing on its own
	hand_cfg_done_t = 0.0
	_hcb_info_set()

# The controller's own tracked pose in the world (before the hand correction moves the grip frame).
func _hand_raw_world(hh: Hand) -> Transform3D:
	var cur: Transform3D = hh.grip.transform
	var raw := cur
	if hand_off_out.has(hh.side) and cur.is_equal_approx(hand_off_out[hh.side] as Transform3D):
		raw = hand_off_raw[hh.side] as Transform3D
	var par := hh.grip.get_parent() as Node3D
	return (par.global_transform * raw) if par != null else raw

# What the correction (hand_off, mm) has to be for this hand to be drawn where its glowing hand is, seen from where the controller is. The left hand is
# mirrored, so both give the same kind of number. {"ok": the controller is at its hand, "mm": Vector3 (right-hand frame)}.
func _hand_match(hh: Hand) -> Dictionary:
	var out := {"ok": false, "mm": Vector3.ZERO, "dist": INF}
	if hh == null or not hh.was_active or xr_cam == null or not is_instance_valid(xr_cam):
		return out
	var ws := maxf(world_scale, 0.001)
	var gt := _hand_goal(hh.side)
	var c := _hand_raw_world(hh)
	var cb := c.basis.orthonormalized()
	var v: Vector3 = cb.inverse() * (gt.origin - c.origin) / ws            # real metres, in the controller's frame
	out["dist"] = (gt.origin - c.origin).length() / ws
	out["ok"] = float(out["dist"]) <= HAND_M_NEAR_M
	var sgn := -1.0 if hh.side == "left" else 1.0
	var off := Vector3(v.x * sgn, v.y, -v.z) * 1000.0                       # mm: what _hand_off_apply turns back into this move
	out["mm"] = off + Vector3(0.0, 0.0, HAND_BASE_BACK_MM)                  # (the fixed move back is added there, not part of hand_off)
	return out

func _hand_cfg_start() -> void:
	if hand_cfg_on or not pause_open:
		return
	hand_cfg_on = true
	hand_cfg_step = -1
	hand_cfg_t = 0.0
	hand_cfg_sum = 0.0
	hand_cfg_n = 0
	hand_cfg_done_t = 0.0
	hand_cfg_span = 0.0
	hand_cfg_est_mm = 0.0
	hand_cfg_vsum = Vector3.ZERO
	hand_cfg_prev = hand_off
	pause_quad.visible = false
	_hand_room_make()
	if not hand_cfg_glove:                          # (iteration 134) straight into the manual buttons: no glowing hands, no controller models
		hand_cfg_step = 3
		_hcb_info_set()
		print("VRBoot: hand room: set the hand with the floating buttons (place ", hand_off, " mm, tilt ", hand_tilt_deg, " deg)")
	print("VRBoot: hand room started (offset now ", hand_off, " mm)")

func _hand_cfg_end(save: bool) -> void:
	hand_cfg_on = false
	if save:
		_save_settings()
	else:
		hand_off = hand_cfg_prev
	_hand_room_free()
	if pause_open:
		pause_quad.visible = true
		_pause_refresh()
	print("VRBoot: hand room ", "done" if save else "cancelled", " (offset ", hand_off, " mm, tilt ", hand_tilt_deg, " deg, controller model ", hand_ctrl_mm, " mm ", hand_ctrl_deg, " deg)")

# B / Y on either controller (the tests give it through hand_cfg_fake).
func _hand_cfg_by(hh: Hand) -> bool:
	if hand_cfg_fake.has(hh.side):
		return bool((hand_cfg_fake[hh.side] as Dictionary).get("by", false))
	return hh.was_active and hh.grip.is_button_pressed("by_button")

# A / X on either controller (the tests give it through hand_cfg_fake): take it now.
func _hand_cfg_ax(hh: Hand) -> bool:
	if hand_cfg_fake.has(hh.side):
		return bool((hand_cfg_fake[hh.side] as Dictionary).get("ax", false))
	return hh.was_active and hh.grip.is_button_pressed("ax_button")

# The two hands' answers become one correction: the left one is mirrored, so they are alike; the mean of the two (clamped) is taken.
func _hand_cfg_take(ml: Vector3, mr: Vector3) -> void:
	var mm := (ml + mr) * 0.5
	mm.x = clampf(mm.x, -HAND_M_MAX_MM, HAND_M_MAX_MM)
	mm.y = clampf(mm.y, -HAND_M_MAX_MM, HAND_M_MAX_MM)
	mm.z = clampf(mm.z, -HAND_M_MAX_MM, HAND_M_MAX_MM)
	hand_off = mm
	hand_cfg_res = mm
	hand_cfg_step = 2
	hand_cfg_done_t = 0.0
	print("VRBoot: hand room: the hands are set ", mm.snapped(Vector3.ONE * 0.1), " mm (right-hand frame: sideways, up, forward; left ", ml.snapped(Vector3.ONE * 0.1), " right ", mr.snapped(Vector3.ONE * 0.1), ")")

const HAND_M_NUDGE_MM_S := 30.0                  # (112) fine-tuning speed with the sticks (mm per second at full deflection)
const HAND_M_NUDGE_DEAD := 0.35

# (iteration 112) After the result, the thumbsticks move both hands a little: the left stick sideways (right = toward the thumb side) and up (push forward), the
# right stick forward (push forward). It replaces the Hands-page sliders, which could not be used: the pause panel follows the hand that points at it, so the
# handle was dragged away. True while a stick is out.
func _hand_cfg_stick(hh: Hand) -> Vector2:
	if hand_cfg_fake.has(hh.side):
		var v = (hand_cfg_fake[hh.side] as Dictionary).get("stick", Vector2.ZERO)
		return v if v is Vector2 else Vector2.ZERO
	return hh.grip.get_vector2("primary") if hh.was_active else Vector2.ZERO

func _hand_cfg_nudge(delta: float) -> bool:
	var l := _hand_cfg_stick(left_hand)
	var r := _hand_cfg_stick(right_hand)
	var d := Vector3(l.x if absf(l.x) > HAND_M_NUDGE_DEAD else 0.0, l.y if absf(l.y) > HAND_M_NUDGE_DEAD else 0.0, r.y if absf(r.y) > HAND_M_NUDGE_DEAD else 0.0)
	if d == Vector3.ZERO:
		return false
	var o := hand_off + d * (HAND_M_NUDGE_MM_S * delta)
	o.x = clampf(o.x, -HAND_M_MAX_MM, HAND_M_MAX_MM)
	o.y = clampf(o.y, -HAND_M_MAX_MM, HAND_M_MAX_MM)
	o.z = clampf(o.z, -HAND_M_MAX_MM, HAND_M_MAX_MM)
	hand_off = o
	hand_cfg_res = o
	_hand_off_apply()
	return true

func _hand_cfg_tick(delta: float) -> void:
	for h in [left_hand, right_hand]:
		(h as Hand).laser.visible = false
		(h as Hand).visual.visible = false          # your own hands stay out of it: only the glowing ones are seen
	if dot != null:
		dot.visible = false
	_hand_room_place()
	_hcb_tick(delta)
	if hand_cfg_step == 3:                          # (iteration 132) calibrating with the floating buttons: your hands against the controller models
		for h in [left_hand, right_hand]:
			(h as Hand).visual.visible = (h as Hand).was_active
		for arr in [hand_cfg_ghosts, hand_cfg_balls, hand_cfg_ctrls, hand_cfg_lines]:
			for g in arr:
				if g != null and is_instance_valid(g):
					(g as Node3D).visible = false   # (134) only your own hands: no glowing hands, marks or controller models
		_hint_front("HAND CALIBRATION\nMOVE AND TILT YOUR HAND WITH THE BUTTONS\nB / Y: DONE", 1.0)
		for h in [left_hand, right_hand]:
			if _hand_cfg_by(h):
				_hand_cfg_end(true)
				return
		return
	if hand_cfg_step == 2:                          # the result is shown, then the room closes
		hand_cfg_done_t += delta
		if _hand_cfg_nudge(delta):                  # (iteration 112) the sticks fine-tune it, the room stays while you do
			hand_cfg_done_t = 0.0
		for h in [left_hand, right_hand]:
			(h as Hand).visual.visible = (h as Hand).was_active   # your own hands are seen again, so the nudge shows against the glowing ones
		for b in hand_cfg_balls:
			((b as MeshInstance3D).material_override as StandardMaterial3D).albedo_color = UI_LIME
		_hint_front("HANDS SET\nSIDEWAYS %+.0f   UP %+.0f   FORWARD %+.0f MM\nSTICKS FINE-TUNE" % [hand_cfg_res.x, hand_cfg_res.y, hand_cfg_res.z], 1.0)
		if hand_cfg_done_t >= HAND_M_DONE_S:
			_hand_cfg_end(true)
		return
	for h in [left_hand, right_hand]:
		if _hand_cfg_by(h):
			_hand_cfg_end(false)
			return
	var ml := _hand_match(left_hand)
	var mr := _hand_match(right_hand)
	var both := bool(ml["ok"]) and bool(mr["ok"])
	for i in hand_cfg_balls.size():
		var bi: MeshInstance3D = hand_cfg_balls[i]
		((bi.material_override) as StandardMaterial3D).albedo_color = UI_LIME if bool((ml if i == 0 else mr)["ok"]) else Color(0.45, 0.45, 0.45)
	var cand := ((ml["mm"] as Vector3) + (mr["mm"] as Vector3)) * 0.5
	var pressed := _hand_cfg_ax(left_hand) or _hand_cfg_ax(right_hand)
	if both and pressed:
		_hand_cfg_take(ml["mm"], mr["mm"])               # A / X: take it now
		return
	var steady := true
	if both:
		if hand_cfg_n > 0 and (cand - hand_cfg_vsum / float(hand_cfg_n)).length() > HAND_M_STEADY_MM:
			steady = false                              # moving about: the hold starts again
		if steady:
			hand_cfg_t += delta
			hand_cfg_vsum += cand
			hand_cfg_n += 1
	if not both or not steady:
		hand_cfg_t = 0.0
		hand_cfg_vsum = Vector3.ZERO
		hand_cfg_n = 0
	var line := "PUT EACH WHITE CONTROLLER INTO ITS BLUE HAND"
	if both:
		line = "HOLD STILL  %.1f S   (A / X: DONE)" % maxf(HAND_M_HOLD_S - hand_cfg_t, 0.0)
	_hint_front("HAND SET-UP\nWEAR THE GLOWING HANDS LIKE GLOVES\n%s\nOR USE THE FLOATING BUTTONS (POINT + TRIGGER) TO SET IT BY HAND\nB / Y: CANCEL" % line, 1.0)
	if hand_cfg_t >= HAND_M_HOLD_S and hand_cfg_n > 0:
		var mean := hand_cfg_vsum / float(hand_cfg_n)
		_hand_cfg_take(mean, mean)

# The "Letter brightness" slider: the letter in the hand follows it at once.
func _paper_tone_set(v: float) -> void:
	paper_tone = clampf(v, 0.3, 1.0)
	for m in paper_gmats:
		if m != null and is_instance_valid(m):
			(m as ShaderMaterial).set_shader_parameter("tone", paper_tone)

