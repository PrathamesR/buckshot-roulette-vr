# On-screen hints, rings, gun label, tutorial messages
# (Part of the Buckshot Roulette VR mod. Chain position 11: this file extends 10_blood.gd; see src/README.md.)
extends "10_blood.gd"

const TUT_KEYS := ["mag_break", "phone_ear", "adr_cap", "rack", "beer_tab", "pill_cap"]   # (iteration 36; 93: + the beer's tab and the pills' cap) the single-player tutorial words
const TUT_KEYS_MP := ["mp_remote", "beer_tab", "pill_cap"]   # (iteration 93) the multiplayer ones: it keeps its own list and its own switch, so finishing one mode never switches off the first playthrough of the other

const TUT_PATH := "user://vr_mod/vr_tutorial.cfg"  # (iteration 34) which tutorial words have been shown already

const RING_SHADER := """
shader_type spatial;
render_mode unshaded, depth_test_disabled, cull_disabled, shadows_disabled;
uniform float frac = -1.0;
uniform float hot = 0.0;
uniform vec4 lime : source_color = vec4(0.776471, 0.87451, 0.380392, 1.0);
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float ang = atan(p.x, -p.y) / 6.2831853;
	if (ang < 0.0) {
		ang += 1.0;
	}
	float px = 0.03;
	float band = (1.0 - smoothstep(0.98 - px, 0.98, r)) * smoothstep(0.52 - px, 0.52, r);
	float track = (1.0 - smoothstep(0.88 - px, 0.88, r)) * smoothstep(0.62 - px, 0.62, r);
	vec3 on_col = vec3(1.0);
	if (hot > 0.5) {
		on_col = lime.rgb;
	}
	if (frac >= 0.0 && ang <= frac) {
		on_col = lime.rgb;
	}
	ALBEDO = mix(vec3(0.0), on_col, track);
	ALPHA = band * 0.95;
}
"""

var ring_mi: MeshInstance3D        # a small round marker (progress ring) instead of words

var ring_mat: ShaderMaterial

var ring_used := false

var tut_seen := {}                 # (iteration 34) tutorial words that have been shown (and done) once (single player)
var tut_seen_mp := {}              # (iteration 93) the same for multiplayer

var hint_used := false             # something asked for the hint this frame

func _make_gun_label() -> void:
	gun_put_label = Label3D.new()
	gun_put_label.name = "VRBootPutDown"
	gun_put_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	gun_put_label.no_depth_test = true
	gun_put_label.shaded = false
	gun_put_label.font = _game_font()
	gun_put_label.font_size = 72
	gun_put_label.outline_size = 16
	gun_put_label.pixel_size = 0.0006
	gun_put_label.modulate = Color(1, 1, 1)
	gun_put_label.outline_modulate = Color(0, 0, 0)
	gun_put_label.render_priority = 105
	gun_put_label.outline_render_priority = 104
	gun_put_label.text = "PUT THE SHOTGUN DOWN"
	gun_put_label.visible = false
	fx_root.add_child(gun_put_label)

func _make_hint_label() -> void:
	hint_label = Label3D.new()
	hint_label.name = "VRBootHint"
	hint_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	hint_label.no_depth_test = true
	hint_label.shaded = false
	hint_label.font = _game_font()
	hint_label.font_size = 56
	hint_label.outline_size = 14
	hint_label.pixel_size = 0.0006
	hint_label.modulate = Color(1, 1, 1)
	hint_label.outline_modulate = Color(0, 0, 0)
	hint_label.render_priority = 105
	hint_label.outline_render_priority = 104
	hint_label.visible = false
	fx_root.add_child(hint_label)

# A round marker instead of words: white = here / this far, lime = now / done; frac >= 0 draws the progress as a lime arc.
# It hides itself when nothing asks for it (see _ring_finish).
func _make_ring() -> void:
	var q := QuadMesh.new()
	q.size = Vector2(1.0, 1.0)
	ring_mat = ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = RING_SHADER
	ring_mat.shader = sh
	ring_mat.render_priority = 100
	ring_mi = MeshInstance3D.new()
	ring_mi.name = "VRBootRing"
	ring_mi.mesh = q
	ring_mi.material_override = ring_mat
	ring_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring_mi.visible = false
	fx_root.add_child(ring_mi)

# (the round markers are gone since iteration 26: the "[ ]" frames are the only highlight; the callers stay as they are)
func _ring_show(_at: Vector3, _frac: float, _hot: bool, _radius_m: float) -> void:
	return

func _ring_finish() -> void:
	if ring_mi != null and not ring_used:
		ring_mi.visible = false
	ring_used = false

# (iteration 34) Tutorial words are shown the first time a tool is used, never again after it has been done once.
# (iteration 93) Every note that teaches something goes through here (the beer's tab, the pills' cap, the multiplayer remote too), and single player and
# multiplayer each have their own switch (both on at the start) and their own list, so each one's first playthrough has the words.
func _tut_load() -> void:
	tut_loaded = true
	var cfg := ConfigFile.new()
	if cfg.load(TUT_PATH) == OK:
		for k in (cfg.get_section_keys("seen") if cfg.has_section("seen") else PackedStringArray()):      # (98) a missing section is not an error
			tut_seen[k] = true
		if cfg.has_section("seen_mp"):
			for k in cfg.get_section_keys("seen_mp"):
				tut_seen_mp[k] = true
		tut_enabled = bool(cfg.get_value("tut", "on", true))
		tut_enabled_mp = bool(cfg.get_value("tut", "mp_on", true))
	if _tut_all_seen_in(TUT_KEYS, tut_seen):
		tut_enabled = false
	if _tut_all_seen_in(TUT_KEYS_MP, tut_seen_mp):
		tut_enabled_mp = false

func _tut_all_seen_in(keys: Array, seen: Dictionary) -> bool:
	for k in keys:
		if not seen.has(k):
			return false
	return true

# the list, the seen words and the switch of the mode you are in
func _tut_is_mp() -> bool:
	return _in_mp_scene()

func _tut_all_seen() -> bool:
	return _tut_all_seen_in(TUT_KEYS_MP if _tut_is_mp() else TUT_KEYS, tut_seen_mp if _tut_is_mp() else tut_seen)

func _tut_on() -> bool:
	if not tut_loaded:
		_tut_load()
	return tut_enabled_mp if _tut_is_mp() else tut_enabled

func _tut_save() -> void:
	var cfg := ConfigFile.new()
	for k in tut_seen:
		cfg.set_value("seen", str(k), true)
	for k in tut_seen_mp:
		cfg.set_value("seen_mp", str(k), true)
	cfg.set_value("tut", "on", tut_enabled)
	cfg.set_value("tut", "mp_on", tut_enabled_mp)
	DirAccess.make_dir_recursive_absolute(TUT_PATH.get_base_dir())      # (iteration 41) a fresh install may not have the folder yet
	cfg.save(TUT_PATH)

# The check box on the bathroom sign and the pause menu's switch: tutorial words on again (every one is shown once more) or off - for the mode you are in.
func _tut_set(on: bool) -> void:
	if not tut_loaded:
		_tut_load()
	if _tut_is_mp():
		tut_enabled_mp = on
		if on:
			tut_seen_mp.clear()
	else:
		tut_enabled = on
		if on:
			tut_seen.clear()
	_tut_save()
	print("VRBoot: ", "multiplayer " if _tut_is_mp() else "", "tutorial messages ", "on (all of them will show once more)" if on else "off")

func _tut_toggle() -> void:
	_tut_set(not _tut_on())

func _tut_new(key: String) -> bool:
	return _tut_on() and not (tut_seen_mp if _tut_is_mp() else tut_seen).has(key)

func _hint_tut(key: String, text: String, at: Vector3, size_k := 1.0) -> void:
	if _tut_new(key):
		_hint_show(text, at, true, size_k)

func _tut_done(key: String) -> void:
	if not _tut_new(key):
		return
	(tut_seen_mp if _tut_is_mp() else tut_seen)[key] = true
	if _tut_all_seen():
		if _tut_is_mp():
			tut_enabled_mp = false
		else:
			tut_enabled = false                       # (iteration 36) the check box turns itself off once all of them have been played
	_tut_save()
	print("VRBoot: tutorial words '", key, "' shown once - not shown again", " (multiplayer)" if _tut_is_mp() else "")

# Show the hint for this frame (white = how, lime = "now"). It hides itself when nothing asks for it.
func _hint_show(text: String, at: Vector3, lime: bool, size_k := 1.0) -> void:
	if hint_label == null:
		return
	hint_used = true
	hint_label.visible = true
	hint_label.scale = Vector3.ONE * world_scale * size_k
	hint_label.global_position = at
	hint_label.text = text
	hint_label.modulate = UI_LIME if lime else Color(1, 1, 1)

# (iteration 92) A note straight in front of your eyes, a little above the middle: for notes about something held at the mouth (the pill bottle, the can),
# where a note placed at the mouth ended up inside the thing in your hand. Like _hint_show it lasts one frame: ask for it every frame it should stay.
func _hint_front(text: String, size_k := 1.0) -> void:
	if xr_cam == null or not is_instance_valid(xr_cam):
		return
	var cb: Basis = xr_cam.global_transform.basis.orthonormalized()
	_hint_show(text, xr_cam.global_position - cb.z * (0.55 * world_scale) + cb.y * (0.07 * world_scale), true, size_k)

func _hint_finish() -> void:
	if hint_label != null and not hint_used:
		hint_label.visible = false
	hint_used = false
