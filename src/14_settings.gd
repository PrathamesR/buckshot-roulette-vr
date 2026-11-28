# Saved settings, scene scan, diagnostics, probes
# (Part of the Buckshot Roulette VR mod. Chain position 14: this file extends 13_name_machine.gd; see src/README.md.)
extends "13_name_machine.gd"

const SETTINGS_PATH := "user://vr_mod/vr_settings.cfg"

var probe_saves := 0

var diag_timer := 0.0

# Looks at the corners of the 2D window texture. A flat grey there is the "grey box" behind the
# menu; it is measured and subtracted on the panel. Also logs what it saw and saves a few PNGs.
func _probe_root() -> void:
	var tex := _ui_tex()
	if tex == null:
		return
	var img := tex.get_image()
	if img == null or img.is_empty() or img.is_compressed():
		print("VRBoot: probe: window texture not readable")
		return
	var w := img.get_width()
	var h := img.get_height()
	var pts: Array[Vector2i] = [Vector2i(3, 3), Vector2i(w - 4, 3), Vector2i(3, h - 4), Vector2i(w - 4, h - 4)]
	var cmin := Color(1, 1, 1, 1)
	var txt := ""
	for p in pts:
		var c := img.get_pixelv(p)
		cmin.r = minf(cmin.r, c.r)
		cmin.g = minf(cmin.g, c.g)
		cmin.b = minf(cmin.b, c.b)
		txt += "(%d,%d,%d,%d) " % [roundi(c.r * 255.0), roundi(c.g * 255.0), roundi(c.b * 255.0), roundi(c.a * 255.0)]
	var mid := img.get_pixelv(Vector2i(w / 2, h / 2))
	var strongest := maxf(cmin.r, maxf(cmin.g, cmin.b))
	var bg := Vector3.ZERO
	if strongest < 0.45:
		bg = Vector3(cmin.r, cmin.g, cmin.b)
	panel_mat.set_shader_parameter("bg", bg)
	print("VRBoot: probe: window ", w, "x", h, " corners ", txt, " centre (", roundi(mid.r * 255.0), ",",
		roundi(mid.g * 255.0), ",", roundi(mid.b * 255.0), ",", roundi(mid.a * 255.0), ") bg subtracted=", bg,
		" scene=", cur_scene.name if cur_scene != null else "-")
	if probe_saves < 3:
		probe_saves += 1
		img.save_png("user://vr_mod/window_probe_%d.png" % probe_saves)


# ------------------------------------------------------------------ misc

# (iteration 35) Is the text still there? The width of a word in the game's font (0 = the font is broken), how many labels are on screen,
# the state of the hint label. A broken font is loaded again and given to the mod's labels.
func _text_diag() -> String:
	var fw := -1.0
	if ui_font != null:
		fw = ui_font.get_string_size("MENU", HORIZONTAL_ALIGNMENT_LEFT, -1, 56).x
		if fw <= 0.0:
			var nf := ResourceLoader.load(UI_FONT_PATH, "", ResourceLoader.CACHE_MODE_IGNORE) as Font
			if nf != null:
				ui_font = nf
				for l in [hint_label, gun_put_label, size_label]:
					if l != null and is_instance_valid(l):
						(l as Label3D).font = nf
				for v in [pause_vp, help_vp]:
					if v != null and is_instance_valid(v) and (v as SubViewport).theme != null:
						(v as SubViewport).theme.default_font = nf
				print("VRBoot: the game's font gave no text width - loaded again")
	var shown := 0
	var total := 0
	for n in get_tree().root.find_children("*", "Label3D", true, false):
		total += 1
		if (n as Label3D).is_visible_in_tree() and str((n as Label3D).text) != "":
			shown += 1
	return str(" text[font_w=", snappedf(fw, 0.1), " labels=", shown, "/", total, " hint=", hint_label != null and hint_label.visible, "] ts=",
		snappedf(Engine.time_scale, 0.01), " tree_paused=", get_tree().paused)

func _diagnostics(delta: float) -> void:
	diag_timer += delta
	if diag_timer < 5.0:
		return
	diag_timer = 0.0
	print("VRBoot: [5s] scene=", cur_scene.name if cur_scene != null else "-", " mode=", mode,
		" head_local=", xr_cam.position, " hands=", left_hand.was_active, "/", right_hand.was_active,
		" interaction=", interaction != null, " hit=", world_hit, " ui=", ui_active,
		" blackout=", snappedf(blackout_alpha, 0.01), " glide=", glide,
		" walk=", walk_allowed, " to_table=", walk_to_table, " hold=", hold_for_dealer,
		" walk_off=", walk_off, " assist=", assisted, " hints=", hint_nodes.size(),
		" head_xz=(", snappedf(xr_cam.global_position.x, 0.1), ", ", snappedf(xr_cam.global_position.z, 0.1), ")",
		" bounds=", bounds_on, " wall_fade=", snappedf(wall_fade, 0.01), " doors_open=", gap_bath_open, "/", gap_back_open,
		" restroom=", restroom_stage, " pills=", pill_menu_active,
		" tv=", tv_state, " pill=", pill_state, " pause=", pause_open, _text_diag())
	_log_flush("5 s")

func _load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK and int(cfg.get_value("vr", "version", 2)) >= 3:
		scale_big = float(cfg.get_value("vr", "scale_big", DEFAULT_SCALE_BIG))
		seat_big = cfg.get_value("vr", "seat_big", DEFAULT_SEAT_BIG)
		scale_small = float(cfg.get_value("vr", "scale_small", DEFAULT_SCALE_SMALL))
		seat_small = cfg.get_value("vr", "seat_small", DEFAULT_SEAT_SMALL)
		panel_visible = true                           # (iteration 36) the panel always starts on (a saved "off" hid all of the game text for good)
		monitor_view = bool(cfg.get_value("vr", "monitor_view", true))
		retro_look = bool(cfg.get_value("vr", "retro_look", true))
		glide = bool(cfg.get_value("vr", "glide", true))
		stick_walk = bool(cfg.get_value("vr", "stick_walk", true))
		comfort_vignette = bool(cfg.get_value("vr", "vignette", true))
		hint_dim = bool(cfg.get_value("vr", "hint_dim", false))
		hand_lit = bool(cfg.get_value("vr", "hand_lit", true))
		hand_tone = clampi(int(cfg.get_value("vr", "hand_tone", 1)), 0, HAND_TONES.size() - 1)
		fing_on = bool(cfg.get_value("vr", "finger_tracking", true))      # (iteration 105)
		size_gesture = bool(cfg.get_value("vr", "size_gesture2", false))
		help_sign = bool(cfg.get_value("vr", "help_sign", true))
		mp_laser = bool(cfg.get_value("vr", "mp_laser", false))
		vr_name_tag = bool(cfg.get_value("vr", "name_tag", false))
		grip_size_match = bool(cfg.get_value("vr", "grip_size_match", true))
		paper_tone = clampf(float(cfg.get_value("vr", "paper_tone", 0.85)), 0.3, 1.0)
		trigger_anim = bool(cfg.get_value("vr", "trigger_anim", false))
		# (iteration 108) the hand set-up gives all three (sideways and up under their own names: the values iteration 93 left under hand_off_x / _y are not read)
		hand_off = Vector3(clampf(float(cfg.get_value("vr", "hand_match_x", 0.0)), -HAND_OFF_MAX_MM, HAND_OFF_MAX_MM), \
			clampf(float(cfg.get_value("vr", "hand_match_y", 0.0)), -HAND_OFF_MAX_MM, HAND_OFF_MAX_MM), \
			clampf(float(cfg.get_value("vr", "hand_off_z", 0.0)), -HAND_OFF_MAX_MM, HAND_OFF_MAX_MM))
		if not bool(cfg.get_value("vr", "hand_set112", false)):     # (iteration 112) once: the values the user liked in the hand room replace what was saved (the 110 estimate and the sliders are gone)
			hand_off = HAND_DEFAULT_MM
		hand_ctrl_mm = Vector3(float(cfg.get_value("vr", "hctrl_x", 0.0)), float(cfg.get_value("vr", "hctrl_y", 0.0)), float(cfg.get_value("vr", "hctrl_z", 0.0)))
		hand_ctrl_deg = Vector3(float(cfg.get_value("vr", "hctrl_p", 0.0)), float(cfg.get_value("vr", "hctrl_yw", 0.0)), float(cfg.get_value("vr", "hctrl_r", 0.0)))
		hand_tilt_deg = Vector3(clampf(float(cfg.get_value("vr", "hand_tilt_p", HAND_DEFAULT_TILT_DEG.x)), -HAND_TILT_MAX_DEG, HAND_TILT_MAX_DEG), \
			clampf(float(cfg.get_value("vr", "hand_tilt_yw", HAND_DEFAULT_TILT_DEG.y)), -HAND_TILT_MAX_DEG, HAND_TILT_MAX_DEG), \
			clampf(float(cfg.get_value("vr", "hand_tilt_r", HAND_DEFAULT_TILT_DEG.z)), -HAND_TILT_MAX_DEG, HAND_TILT_MAX_DEG))      # (iteration 132)
		var spv = cfg.get_value("vr", "sp_item_vol", {})
		sp_item_vol = (spv as Dictionary).duplicate() if spv is Dictionary else {}
		gun_cal = Vector3(clampf(float(cfg.get_value("vr", "gun_cal_x", 0.0)), -GUN_CAL_MAX, GUN_CAL_MAX), \
			clampf(float(cfg.get_value("vr", "gun_cal_y", 0.0)), -GUN_CAL_MAX, GUN_CAL_MAX), \
			clampf(float(cfg.get_value("vr", "gun_cal_z", 0.0)), -GUN_CAL_MAX, GUN_CAL_MAX))

func _save_settings() -> void:
	_store_regime()
	var cfg := ConfigFile.new()
	cfg.set_value("vr", "version", 3)
	cfg.set_value("vr", "scale_big", scale_big)
	cfg.set_value("vr", "seat_big", seat_big)
	cfg.set_value("vr", "scale_small", scale_small)
	cfg.set_value("vr", "seat_small", seat_small)
	cfg.set_value("vr", "panel_visible", panel_visible)
	cfg.set_value("vr", "monitor_view", monitor_view)
	cfg.set_value("vr", "retro_look", retro_look)
	cfg.set_value("vr", "glide", glide)
	cfg.set_value("vr", "stick_walk", stick_walk)
	cfg.set_value("vr", "vignette", comfort_vignette)
	cfg.set_value("vr", "hint_dim", hint_dim)
	cfg.set_value("vr", "hand_lit", hand_lit)
	cfg.set_value("vr", "hand_tone", hand_tone)
	cfg.set_value("vr", "finger_tracking", fing_on)
	cfg.set_value("vr", "size_gesture2", size_gesture)
	cfg.set_value("vr", "help_sign", help_sign)
	cfg.set_value("vr", "mp_laser", mp_laser)
	cfg.set_value("vr", "name_tag", vr_name_tag)
	cfg.set_value("vr", "grip_size_match", grip_size_match)
	cfg.set_value("vr", "paper_tone", paper_tone)
	cfg.set_value("vr", "trigger_anim", trigger_anim)
	cfg.set_value("vr", "hand_set112", true)
	cfg.set_value("vr", "hand_off_z", hand_off.z)
	cfg.set_value("vr", "hand_match_x", hand_off.x)
	cfg.set_value("vr", "hand_match_y", hand_off.y)
	cfg.set_value("vr", "sp_item_vol", sp_item_vol)
	for k in 3:
		cfg.set_value("vr", ["hctrl_x", "hctrl_y", "hctrl_z"][k], hand_ctrl_mm[k])
		cfg.set_value("vr", ["hctrl_p", "hctrl_yw", "hctrl_r"][k], hand_ctrl_deg[k])
		cfg.set_value("vr", ["hand_tilt_p", "hand_tilt_yw", "hand_tilt_r"][k], hand_tilt_deg[k])   # (iteration 132)
	cfg.set_value("vr", "gun_cal_x", gun_cal.x)
	cfg.set_value("vr", "gun_cal_y", gun_cal.y)
	cfg.set_value("vr", "gun_cal_z", gun_cal.z)
	DirAccess.make_dir_recursive_absolute(SETTINGS_PATH.get_base_dir())   # (iteration 41) a fresh install may not have the folder yet
	var err := cfg.save(SETTINGS_PATH)
	print("VRBoot: saved (err ", err, ") big: scale=", scale_big, " seat=", seat_big,
		"  small: scale=", scale_small, " seat=", seat_small)

# ---- (iteration 85) the game's own options (pause menu, OPTIONS tab), the same in every mode. The game keeps them in one file
# (a stored Dictionary) that its main menu reads and applies; a change is applied at once and written there too, so the main menu agrees.
const GOPT_PATH := "user://buckshotroulette_options_12.shell"
const GOPT_VOL_STEP := 0.05
const GOPT_MUSIC_BUSES := [1, 2, 4]                           # music, music secondary, music resolve (OptionsManager.ApplySettings_music)
const GOPT_KEYS := {"music_enabled": "setting_music_enabled", "colorblind": "setting_colorblind", "greyscale_death": "setting_greyscale_death"}

func _gopt_gv() -> Node:
	return get_node_or_null("/root/GlobalVariables")

func _gopt_volume() -> float:
	return clampf(snappedf(db_to_linear(AudioServer.get_bus_volume_db(0)), 0.05), 0.0, 1.0)

func _gopt_volume_step(d: float) -> void:
	_gopt_volume_set(_gopt_volume() + d, true)

# (iteration 87) The volume slider: heard at once (save = false while the handle moves), written to the game's options when it is let go.
func _gopt_volume_set(v0: float, save: bool) -> void:
	var v := clampf(snappedf(v0, 0.05), 0.0, 1.0)
	AudioServer.set_bus_volume_db(0, linear_to_db(v))
	if not save:
		return
	var saved := _gopt_save("setting_volume", v)
	print("VRBoot: volume ", int(round(v * 100.0)), " % (game options file ", "updated" if saved else "not found: not changed", ")")

func _gopt_flag(name: String, dflt: bool) -> bool:
	var gv := _gopt_gv()
	if gv != null and gv.get(name) != null:
		return bool(gv.get(name))
	return dflt

func _gopt_flag_set(name: String, on: bool) -> void:
	var gv := _gopt_gv()
	if gv != null:
		gv.set(name, on)
	if name == "music_enabled":
		for b in GOPT_MUSIC_BUSES:
			if int(b) < AudioServer.bus_count:
				AudioServer.set_bus_mute(int(b), not on)
	var saved := _gopt_save(str(GOPT_KEYS[name]), on)
	print("VRBoot: game option ", name, " = ", on, " (game options file ", "updated" if saved else "not found: not changed", ")")

# Changes one key of the game's options file and keeps everything else. A missing or odd file is left alone: the game writes it
# itself the first time and its loader needs every key, so a partial file would break it. One copy of the file is kept the first time.
func _gopt_save(key: String, value) -> bool:
	if not FileAccess.file_exists(GOPT_PATH):
		return false
	var f := FileAccess.open(GOPT_PATH, FileAccess.READ)
	if f == null:
		return false
	var d = f.get_var()
	f.close()
	if not (d is Dictionary) or not (d as Dictionary).has("setting_volume") or not (d as Dictionary).has("setting_language"):
		return false
	var back := "user://vr_mod/game_options.first-backup.shell"
	if not FileAccess.file_exists(back):
		DirAccess.make_dir_recursive_absolute(back.get_base_dir())
		DirAccess.copy_absolute(GOPT_PATH, back)
	(d as Dictionary)[key] = value
	var w := FileAccess.open(GOPT_PATH, FileAccess.WRITE)
	if w == null:
		return false
	w.store_var(d)
	w.close()
	return true
