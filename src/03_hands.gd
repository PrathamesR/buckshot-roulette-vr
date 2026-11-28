# The hands: building, shaders, poses, inputs, per-frame visuals
# (Part of the Buckshot Roulette VR mod. Chain position 03: this file extends 02_common.gd; see src/README.md.)
extends "02_common.gd"

const LASER_IDLE_M := 4.0                          # laser length when it hits nothing (metres)

# (iteration 73) The hands are one rigged, artist-made hand (the "Hand_low" model of Godot XR Tools, MIT licence, see assets/hands/
# LICENSE): tools/bake_hands.gd poses it with its own finger animations and writes one mesh per shape into assets/hands/,
# already in the controller's grip frame and in real metres (-Z fingers forward, +Y thumb up, palm to -X, wrist at +Z). The
# left hand is the same mesh mirrored. Nothing is bent at run time any more (iterations 41-72 bent the game's dealer hand).
const HAND_ASSET_DIR := "assets/hands/"            # next to vr_boot.gd

const HAND_SKIN := Color(0.90, 0.72, 0.47)         # the skin: the dealer hand's own flat tan (the shader grades it to the screen)

const TIP_RIGHT := Vector3(0.0445, 0.0182, -0.1370)   # the index fingertip of the "point" shape in the controller's grip frame (metres)

const GRIP_ON := 0.6

const GRIP_OFF := 0.4

const HAND_TONES := [0.55, 1.0, 1.8]              # (iteration 74) the lit hands' albedo gain for "dark", "normal", "light" (pause menu button)

const HAND_TONE := 0.58                            # how bright the skin ends up on screen (after the game's colour grading)

const HAND_FORM := 0.45                            # edge darkening that gives the flat-lit hand some shape

# (iteration 74) The baked hands have no UV map, so the skin is made in the shader from the position on the hand (grip frame,
# metres): a dingy brown skin with grime blotches, streaks along the fingers and dirty fingertips (a poor gambler's hands).
# The same functions are in tools/hand_look.py, which previews them through the game's grading.
const HAND_NOISE := """
vec3 hn_s2l(vec3 c) {
	return mix(c / 12.92, pow((c + vec3(0.055)) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}
float hn_hash(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}
float hn_noise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	float a = mix(hn_hash(i), hn_hash(i + vec3(1.0, 0.0, 0.0)), f.x);
	float b = mix(hn_hash(i + vec3(0.0, 1.0, 0.0)), hn_hash(i + vec3(1.0, 1.0, 0.0)), f.x);
	float c = mix(hn_hash(i + vec3(0.0, 0.0, 1.0)), hn_hash(i + vec3(1.0, 0.0, 1.0)), f.x);
	float d = mix(hn_hash(i + vec3(0.0, 1.0, 1.0)), hn_hash(i + vec3(1.0, 1.0, 1.0)), f.x);
	return mix(mix(a, b, f.y), mix(c, d, f.y), f.z);
}
float hn_fbm(vec3 p) {
	float s = 0.0;
	float w = 0.5;
	for (int i = 0; i < 4; i++) {
		s += w * hn_noise(p);
		p = p * 2.03 + vec3(7.1, 3.7, 1.3);
		w *= 0.5;
	}
	return s / 0.9375;
}
vec3 hand_dirty(vec3 p) {
	vec3 skin = hn_s2l(vec3(0.60, 0.43, 0.29));
	vec3 mud = hn_s2l(vec3(0.20, 0.14, 0.09));
	float blot = hn_fbm(p * 24.0);
	float streak = hn_fbm(vec3(p.x * 80.0, p.y * 80.0, p.z * 22.0) + 5.0);
	float d = smoothstep(0.35, 0.70, blot) * 0.55 + smoothstep(0.40, 0.75, streak) * 0.30;
	d += smoothstep(-0.10, -0.17, p.z) * 0.35;
	return mix(skin, mud, clamp(d, 0.0, 0.85));
}
"""

# The game grades its picture (brightness 1.49, contrast 0.8, saturation 0.26, ACES) after everything is
# drawn, which turns an unlit skin texture into plain white. This shader works backwards through that
# grading so the hand lands on the screen as the skin texture's own colour.
const HAND_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled;
//NOISE
varying vec3 opos;
void vertex() {
	opos = VERTEX;
}
uniform sampler2D skin : source_color, filter_linear_mipmap, repeat_enable;
uniform float has_skin = 1.0;
uniform vec3 base_col = vec3(0.90, 0.72, 0.47);
uniform float tone = 0.58;
uniform float form = 0.45;
uniform vec3 bcs = vec3(1.49, 0.8, 0.26);
uniform float aces_on = 1.0;
vec3 lin_to_srgb(vec3 c) {
	c = max(c, vec3(0.0));
	return mix(c * 12.92, 1.055 * pow(c, vec3(1.0 / 2.4)) - 0.055, step(vec3(0.0031308), c));
}
vec3 srgb_to_lin(vec3 c) {
	return mix(c / 12.92, pow((c + vec3(0.055)) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}
vec3 inv_tonemap(vec3 y) {
	if (aces_on < 0.5) {
		return y;
	}
	vec3 yw = clamp(y, vec3(0.0), vec3(0.97)) * 0.78107;
	vec3 qa = vec3(1.0) - yw * 0.983729;
	vec3 qb = vec3(0.0245786) - yw * 0.432951;
	vec3 qc = vec3(0.000090537) + yw * 0.238081;
	vec3 a = (-qb + sqrt(qb * qb + 4.0 * qa * qc)) / (2.0 * qa);
	return a / 1.8;
}
void fragment() {
	vec3 raw = clamp(lin_to_srgb(hand_dirty(opos)) * 1.6, 0.0, 1.0);
	if (has_skin > 0.5) {
		raw = lin_to_srgb(texture(skin, UV).rgb);
	}
	float facing = abs(dot(normalize(NORMAL), normalize(VIEW)));
	vec3 t = raw * tone * mix(1.0 - form, 1.0, sqrt(facing));
	vec3 m = vec3((t.r + t.g + t.b) / 3.0);
	vec3 c2 = m + (t - m) / max(bcs.z, 0.05);
	vec3 c1 = vec3(0.5) + (c2 - vec3(0.5)) / max(bcs.y, 0.05);
	vec3 p = clamp(c1 / max(bcs.x, 0.05), 0.0, 1.0);
	ALBEDO = inv_tonemap(srgb_to_lin(p));
}
"""

# The same hand, lit like every other thing in the room: it takes the colour and brightness of the game's
# own lights (dim in the lobby, warm and bright at the table, a flash when the shotgun fires). A little
# self-light keeps it from ever going completely black.
const HAND_LIT_SHADER := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
//NOISE
varying vec3 opos;
void vertex() {
	opos = VERTEX;
}
uniform sampler2D skin : source_color, filter_linear_mipmap, repeat_enable;
uniform float has_skin = 1.0;
uniform vec3 base_col = vec3(0.90, 0.72, 0.47);
uniform float tone = 0.58;
uniform float form = 0.45;
uniform vec3 bcs = vec3(1.49, 0.8, 0.26);
uniform float aces_on = 1.0;
uniform float lit_gain = 1.0;
uniform float lit_floor = 0.12;
void fragment() {
	vec3 a = hand_dirty(opos);
	if (has_skin > 0.5) {
		a = texture(skin, UV).rgb;
	}
	ALBEDO = a * lit_gain;
	ROUGHNESS = 0.9;
	SPECULAR = 0.10;
	EMISSION = ALBEDO * lit_floor;
}
"""

const FLIP_HOLD_S := 0.12                    # (iteration 60) the middle-finger gesture: held this long
const FLIP_UP_DOT := 0.20                    # fingers at least this much up (cos of ~57 degrees from straight up)
const FLIP_PALM_DOT := 0.0                  # palm this much toward your face
const FLIP_BELOW_HEAD_M := 0.60              # hand no lower than this under your eyes (real metres)
const FLIP_REACH_M := 1.1
const FLIP_TRIG_RISE := 0.30                  # (iteration 102) the trigger pulled this much harder than its lowest value since the gesture was shown ends it (no need to let go first)
var flip_t := {}
var flip_logged := {}
var flip_latch := {}                # (iteration 62) hand side -> the middle finger is kept
var flip_trig_was := {}
var flip_trig_min := {}             # (iteration 102) hand side -> the lowest trigger value since the gesture was shown
var flip_block := {}                # (iteration 102) hand side -> the gesture was ended on purpose: it is not shown again until the hand's posture or fingers change

# The hand shapes (one baked mesh each; see tools/bake_hands.gd for which of the model's poses makes which):
# open, relaxed (resting on the controller), trigger_rest / trigger (index on / pulling the trigger), point, finger_gun,
# thumbsup, flip (the middle finger), fist (closed round an item), cig (a cigarette between two fingers), pinch (thumb and
# index on the inverter's lever), tab (the jammer like a tablet by its edge).
const POSES := ["open", "relaxed", "trigger_rest", "trigger", "point", "finger_gun", "thumbsup", "flip", "fist", "cig", "pinch", "tab"]

# (iteration 74) "fist" is now a real closed fist (the library's "Grip"); the saw, the magnifier and the adrenaline are held in it. Four items
# have a hand shape of their own, fitted offline to the item (tools/fit_grips: the fingers and palm wrap it and it looks natural); ITEM_GRIP (33_items) names the shape and shift
# for each item and size. These are optional files: without one the item is held in the plain fist.
const ITEM_SHAPES := ["g_beer", "g_cigarettes", "g_medicine", "g_cuffs"]

var laser_on := false              # the laser is drawn this frame

var pose_meshes := {}              # "R_point", "L_open", ... -> the baked hand mesh (left: the right one mirrored)

var hand_shader: Shader

var hand_mats: Array = []          # the ShaderMaterials on the hands (their grading is refreshed a few times a second)

var grade_t := 0.0

var skin_logged := false

var hand_dirty := false

var hand_shader_lit: Shader

func _make_hand(side: String, color: Color) -> Hand:
	var h := Hand.new()
	h.side = side
	h.tip_local = TIP_RIGHT if side == "right" else Vector3(-TIP_RIGHT.x, TIP_RIGHT.y, TIP_RIGHT.z)
	var tracker := "left_hand" if side == "left" else "right_hand"

	h.grip = XRController3D.new()
	h.grip.name = "Grip_" + side
	h.grip.tracker = tracker
	origin.add_child(h.grip)

	h.aim = XRController3D.new()
	h.aim.name = "Aim_" + side
	h.aim.tracker = tracker
	h.aim.pose = "aim"
	origin.add_child(h.aim)

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	var vis := Node3D.new()
	var box_root := Node3D.new()
	var body := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.05, 0.035, 0.13)
	body.mesh = box
	body.position = Vector3(0, 0, 0.03)
	body.material_override = mat
	box_root.add_child(body)
	var tip := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.02
	ball.height = 0.04
	tip.mesh = ball
	tip.position = Vector3(0, 0, -0.05)
	tip.material_override = mat
	box_root.add_child(tip)
	vis.add_child(box_root)
	h.box_root = box_root
	h.grip.add_child(vis)
	h.visual = vis

	h.laser_mat = StandardMaterial3D.new()
	h.laser_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	h.laser_mat.albedo_color = Color(1, 1, 1)
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.003
	cyl.bottom_radius = 0.003
	cyl.height = 1.0
	cyl.radial_segments = 6
	cyl.rings = 1
	h.laser = MeshInstance3D.new()
	h.laser.mesh = cyl
	h.laser.material_override = h.laser_mat
	h.laser.visible = false
	fx_root.add_child(h.laser)
	return h

func _make_dot() -> void:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1, 1, 1)
	mat.no_depth_test = true
	var s := SphereMesh.new()
	s.radius = 0.01
	s.height = 0.02
	s.radial_segments = 8
	s.rings = 4
	dot = MeshInstance3D.new()
	dot.mesh = s
	dot.material_override = mat
	dot.visible = false
	fx_root.add_child(dot)


# ------------------------------------------------------------------ the hands (baked meshes, see HAND_ASSET_DIR)

# Where the baked meshes are: assets/hands/ next to the script this was loaded from (so the offline tests find them in the
# repository too), else user://vr_mod/assets/hands/.
func _hand_asset_dirs() -> Array:
	var dirs: Array = []
	var sc: Script = get_script()
	if sc != null and sc.resource_path != "":
		dirs.append(sc.resource_path.get_base_dir() + "/" + HAND_ASSET_DIR)
	dirs.append("user://vr_mod/" + HAND_ASSET_DIR)
	return dirs

# Loads R_<shape>.res for every shape and makes the left hand's meshes from them. One shape missing: plain box hands.
func _load_hand_resources() -> void:
	pose_meshes.clear()
	var dirs := _hand_asset_dirs()
	for pname in POSES + ITEM_SHAPES:
		var m: ArrayMesh = null
		for d in dirs:
			var path: String = str(d) + "R_%s.res" % str(pname)
			if ResourceLoader.exists(path):
				m = ResourceLoader.load(path) as ArrayMesh
				if m != null:
					break
		if m == null:
			if ITEM_SHAPES.has(pname):
				continue                         # an item shape is optional: that item is held in the plain fist
			print("VRBoot: hand shape '", pname, "' not found in ", dirs, ": plain box hands")
			pose_meshes.clear()
			return
		pose_meshes["R_" + str(pname)] = m
		pose_meshes["L_" + str(pname)] = _mirror_hand_mesh(m)
	_pose_meshes_adjust()                        # (iteration 138) 47_fingers.gd: the flip's middle finger straighter
	print("VRBoot: hand shapes loaded: ", POSES, " item shapes: ", ITEM_SHAPES.filter(func(n): return pose_meshes.has("R_" + str(n))))

# The left hand: the right hand's mesh mirrored across the grip frame's x = 0 plane (the triangles turn inside out, so their
# order is flipped back).
func _mirror_hand_mesh(src: ArrayMesh) -> ArrayMesh:
	var arr: Array = src.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var oi: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	for i in v.size():
		var p := v[i]
		p.x = -p.x
		v[i] = p
	for i in n.size():
		var q := n[i]
		q.x = -q.x
		n[i] = q
	var t := 0
	while t + 2 < oi.size():
		var tmp := oi[t + 1]
		oi[t + 1] = oi[t + 2]
		oi[t + 2] = tmp
		t += 3
	var out: Array = []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = v
	out[Mesh.ARRAY_NORMAL] = n
	out[Mesh.ARRAY_INDEX] = oi
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
	return m

func _rebuild_hand_visuals() -> void:
	hand_dirty = false
	hand_mats.clear()
	for h in [left_hand, right_hand]:
		var hh: Hand = h
		for k in hh.poses:
			(hh.poses[k] as Node).queue_free()
		hh.poses.clear()
		hh.pose = ""
		var is_left := hh.side == "left"
		var prefix := "L_" if is_left else "R_"
		if not pose_meshes.is_empty():
			var skin := _make_hand_material()
			for pname in POSES + ITEM_SHAPES:
				if not pose_meshes.has(prefix + str(pname)):
					continue
				var mi := _make_hand_mi(pose_meshes[prefix + str(pname)], is_left, skin)
				mi.visible = false
				hh.visual.add_child(mi)
				hh.poses[pname] = mi
			_tuned_pose_add(hh, skin)                # (iteration 75) the shape the grip tuner makes at run time (hh.poses["tuned"])
			_wave_pose_add(hh, skin)                 # (iteration 102) the spread open hand of a wave (hh.poses["wave"]; none without the hand rig)
			_fingers_pose_add(hh, skin)              # (iteration 105) the hand with its five fingers posed one by one (hh.poses["fingers"]; 47_fingers.gd)
			(hh.poses["open"] as MeshInstance3D).visible = true
			hh.pose = "open"
		hh.box_root.visible = hh.poses.is_empty()

# A hand shape on a controller. The baked meshes are in the grip frame and in real metres already: no turn, no scale (the hand's
# visual node carries the world scale).
func _make_hand_mi(mesh: Mesh, is_left: bool, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "VRBootHand_" + ("left" if is_left else "right")
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in mesh.get_surface_count():
		mi.set_surface_override_material(i, mat)
	return mi


func _hand_shader() -> Shader:
	if hand_lit:
		if hand_shader_lit == null:
			hand_shader_lit = Shader.new()
			hand_shader_lit.code = HAND_LIT_SHADER.replace("//NOISE\n", HAND_NOISE)
		return hand_shader_lit
	if hand_shader == null:
		hand_shader = Shader.new()
		hand_shader.code = HAND_SHADER.replace("//NOISE\n", HAND_NOISE)
	return hand_shader

func _apply_hand_shader() -> void:
	var sh := _hand_shader()
	for m in hand_mats:
		(m as ShaderMaterial).shader = sh
		(m as ShaderMaterial).set_shader_parameter("lit_gain", float(HAND_TONES[hand_tone]))

# The pause menu's hand button: lit dark -> lit normal -> lit light -> flat -> lit dark ...
func _hand_look_next() -> void:
	var s := HAND_TONES.size() if not hand_lit else hand_tone
	s = (s + 1) % (HAND_TONES.size() + 1)
	hand_lit = s < HAND_TONES.size()
	if hand_lit:
		hand_tone = s

func _make_hand_material(src: Material = null) -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.shader = _hand_shader()
	sm.set_shader_parameter("base_col", Vector3(HAND_SKIN.r, HAND_SKIN.g, HAND_SKIN.b))
	var tex: Texture2D = null
	if src is BaseMaterial3D:
		tex = (src as BaseMaterial3D).albedo_texture
	if tex == null and src != null:
		var fallback_path := "res://models/dealer hands main/dealer hands main1_skin base hand_left.png"
		if ResourceLoader.exists(fallback_path):
			tex = ResourceLoader.load(fallback_path) as Texture2D
	if tex != null:
		sm.set_shader_parameter("skin", tex)
		sm.set_shader_parameter("has_skin", 1.0)
	else:
		sm.set_shader_parameter("has_skin", 0.0)
	sm.set_shader_parameter("tone", HAND_TONE)
	sm.set_shader_parameter("form", HAND_FORM)
	sm.set_shader_parameter("lit_gain", float(HAND_TONES[hand_tone]))
	hand_mats.append(sm)
	grade_t = 0.0
	if not skin_logged:
		skin_logged = true
		print("VRBoot: hand skin: ", "texture %dx%d" % [tex.get_width(), tex.get_height()] if tex != null else "plain colour")
	return sm

# Keeps the hands' (and the pause menu's) colour matched to the game's current grading (it animates in some scenes).
# (iteration 93) The game's grading now: [brightness / contrast / saturation, ACES on (1 / 0)] (what the hand and the letter shaders take back out).
func _grade_now() -> Array:
	var bcs := Vector3(1.0, 1.0, 1.0)
	var aces := 0.0
	var world := get_tree().root.world_3d
	var env: Environment = world.environment if world != null else null
	if env != null:
		if env.adjustment_enabled:
			bcs = Vector3(env.adjustment_brightness, env.adjustment_contrast, env.adjustment_saturation)
		aces = 1.0 if env.tonemap_mode == Environment.TONE_MAPPER_ACES else 0.0
	return [bcs, aces]

func _update_hand_grade(delta: float) -> void:
	grade_t -= delta
	if grade_t > 0.0 or (hand_mats.is_empty() and paper_gmats.is_empty() and pause_mat == null and help_mat == null):
		return
	grade_t = 0.25
	var bcs := Vector3(1.0, 1.0, 1.0)
	var aces := 0.0
	var world := get_tree().root.world_3d
	var env: Environment = world.environment if world != null else null
	if env != null:
		if env.adjustment_enabled:
			bcs = Vector3(env.adjustment_brightness, env.adjustment_contrast, env.adjustment_saturation)
		aces = 1.0 if env.tonemap_mode == Environment.TONE_MAPPER_ACES else 0.0
		if not env_logged:
			env_logged = true
			print("VRBoot: environment: fog=", env.fog_enabled, " density=", env.fog_density, " colour=", env.fog_light_color,
				" volumetric=", env.volumetric_fog_enabled, " glow=", env.glow_enabled, " tonemap=", env.tonemap_mode)
	for m in hand_mats:
		var sm: ShaderMaterial = m
		sm.set_shader_parameter("bcs", bcs)
		sm.set_shader_parameter("aces_on", aces)
	for m in paper_gmats:
		if m != null and is_instance_valid(m):
			(m as ShaderMaterial).set_shader_parameter("bcs", bcs)
			(m as ShaderMaterial).set_shader_parameter("aces_on", aces)
	var retro_on := 1.0 if (retro_look and retro_levels != Vector3.ZERO) else 0.0
	if pause_mat != null:
		pause_mat.set_shader_parameter("bcs", bcs)
		pause_mat.set_shader_parameter("aces_on", aces)
		pause_mat.set_shader_parameter("retro", retro_on)
	if help_mat != null:
		help_mat.set_shader_parameter("bcs", bcs)
		help_mat.set_shader_parameter("aces_on", aces)
		help_mat.set_shader_parameter("retro", retro_on)

# (iteration 93, 95) Where your hand sits against the controller. The hand (and whatever it holds, and the point it reaches with) all hang on the
# controller's grip frame, so the whole frame is moved: one place, everything stays together. Two parts: the fixed move back
# (HAND_BASE_BACK_MM: the baked hand sits that far ahead of its grip point) and the small size correction the hand room works out
# (hand_off, only forward / back). The controller's own tracked transform is remembered (the tracking writes it anew each frame; if it
# did not, the shift is not added twice).
func _hand_off_apply() -> void:
	var off := hand_off + Vector3(0.0, 0.0, -HAND_BASE_BACK_MM)   # (iteration 95) the fixed move back, plus what the hand room worked out
	var on := off != Vector3.ZERO or hand_tilt_deg != Vector3.ZERO    # (iteration 132) or a tilt
	for h in [left_hand, right_hand]:
		var hh: Hand = h
		if hh == null or hh.grip == null or not is_instance_valid(hh.grip):
			continue
		var key: String = hh.side
		var cur: Transform3D = hh.grip.transform
		var raw := cur
		if hand_off_out.has(key) and cur.is_equal_approx(hand_off_out[key] as Transform3D):
			raw = hand_off_raw[key] as Transform3D
		if not on:
			if hand_off_out.has(key):
				hh.grip.transform = raw
				hand_off_out.erase(key)
				hand_off_raw.erase(key)
			continue
		var sgn := -1.0 if hh.side == "left" else 1.0
		var v := Vector3(off.x * sgn, off.y, -off.z) * 0.001 * world_scale
		var tb := Basis.from_euler(Vector3(deg_to_rad(hand_tilt_deg.x), deg_to_rad(hand_tilt_deg.y * sgn), deg_to_rad(hand_tilt_deg.z * sgn)))   # (132) turned about its own centre
		hh.grip.transform = Transform3D(raw.basis * tb, raw.origin + raw.basis * v)
		hand_off_raw[key] = raw
		hand_off_out[key] = hh.grip.transform

# The hand back on its controller (iteration 117: gliding there over HAND_BACK_S when it was drawn on the gun until now).
func _hand_home(hh: Hand, active: bool, whole: Array, dt: float) -> void:
	if bool(hand_role_prev.get(hh.side, false)) and active and not hh.holding:
		hand_back[hh.side] = [hh.visual.global_transform, 0.0]       # it was on the gun until now: glide from there
	hand_role_prev[hh.side] = false
	hh.visual.transform = Transform3D(Basis.from_scale(Vector3.ONE * world_scale), Vector3.ZERO)   # back on the controller
	if not whole.is_empty():
		hh.visual.transform = Transform3D(whole[0] as Basis, (whole[1] as Vector3) * world_scale) * hh.visual.transform   # the hand turns about the fist point; the item goes with it
	if hand_back.has(hh.side):
		var hb: Array = hand_back[hh.side]
		if hh.holding or not active:
			hand_back.erase(hh.side)             # something else has the hand now
		else:
			hb[1] = float(hb[1]) + dt
			var w := smoothstep(0.0, 1.0, clampf(float(hb[1]) / HAND_BACK_S, 0.0, 1.0))
			hh.visual.global_transform = (hb[0] as Transform3D).interpolate_with(hh.visual.global_transform, w)
			if w >= 1.0:
				hand_back.erase(hh.side)

func _update_hand_poses() -> void:
	if hand_dirty:
		_rebuild_hand_visuals()
	for h in [left_hand, right_hand]:
		var hh: Hand = h
		var active: bool = hh.grip.get_is_active()
		if active != hh.was_active:
			hh.was_active = active
			print("VRBoot: ", hh.side, " controller ", "tracked" if active else "lost",
				"  aim_pose_ok=", hh.aim.get_has_tracking_data())
		hh.visual.visible = active
		var whole: Array = hand_whole.get(hh.side, [])       # (iteration 97) the item in this hand asked for a turn of the whole palm (set by the hold code last frame)
		hand_whole.erase(hh.side)
		if hh != gun_hand and hh != gun_sup_hand and hh != gun_pump_hand and hh != gun_prev_hand and hh != gun_stick_hand:
			_hand_home(hh, active, whole, get_process_delta_time())
		else:
			hand_role_prev[hh.side] = true
			hand_back.erase(hh.side)
		if not active:
			continue
		_read_hand_inputs(hh)
		if not hh.poses.is_empty():
			_fingers_update(hh)                       # (iteration 105) the finger data of this hand (when the runtime has any), before the shape is chosen
			var want := _choose_pose(hh)
			if want != hh.pose:
				for k in hh.poses:
					(hh.poses[k] as MeshInstance3D).visible = str(k) == want
				hh.pose = want
				if not hh.pose_seen.has(want):
					hh.pose_seen[want] = true
					print("VRBoot: ", hh.side, " hand shape: ", want)
		var src: XRController3D = hh.aim if hh.aim.get_has_tracking_data() else hh.grip
		var t := src.global_transform
		hh.ray_o = t.origin
		hh.ray_d = (-t.basis.z).normalized()
	if not active_hand.was_active:
		if left_hand.was_active and not right_hand.was_active:
			active_hand = left_hand
		elif right_hand.was_active:
			active_hand = right_hand

# Squeeze and thumb state for the hand shapes. Thumb contact needs the touch sensors; the log says
# whether this headset's controllers report them.
func _read_hand_inputs(hh: Hand) -> void:
	var c := hh.grip
	_squeeze_update(hh, c.get_float("grip"), c.get_float("trigger"))
	hh.thumb_on = c.is_button_pressed("ax_touch") or c.is_button_pressed("by_touch") \
		or c.is_button_pressed("primary_touch") or c.is_button_pressed("ax_button") \
		or c.is_button_pressed("by_button") or c.is_button_pressed("primary_click")
	hh.thumb_press = c.is_button_pressed("ax_button") or c.is_button_pressed("by_button")   # (iteration 105) pressed, not just touched
	hh.active_frames += 1
	if hh.active_frames == 90:
		var have := []
		for nm in ["trigger_touch", "grip_touch", "ax_touch", "by_touch", "primary_touch"]:
			if c.get_input(nm) != null:
				have.append(nm)
		hh.touch_ok = c.get_input("ax_touch") != null and c.get_input("by_touch") != null
		print("VRBoot: ", hh.side, " controller touch sensors reported: ", have,
			"  thumbs-up shape ", "on" if hh.touch_ok else "off (no thumb sensing; a squeezed fist stays a fist)")

# (iteration 93) The squeeze of a hand from the grip and the trigger (the two numbers are given apart so that tests can give them). With the
# game's trigger animation off (the default) the trigger is another way to squeeze the grip: everything that is taken, held and let go by the
# grip is also taken, held and let go by the trigger (`grip_sq`; `grip_only` is the grip alone, for the hand's shapes). Not while a panel or the
# menus are pointed at (there the trigger is a click), and not in the grip room or the hand set-up.
func _squeeze_update(hh: Hand, g: float, tg: float) -> void:
	if hh.grip_only:
		if g < GRIP_OFF:
			hh.grip_only = false
	elif g > GRIP_ON:
		hh.grip_only = true
	var trig_on := not trigger_anim and not ui_active and not help_hover and not pause_open and not grip_room_open and not hand_cfg_on
	if hh.trig_sq:
		if tg < TRIGGER_OFF or not trig_on:
			hh.trig_sq = false
	elif trig_on and tg > TRIGGER_ON:
		hh.trig_sq = true
	hh.grip_sq = hh.grip_only or hh.trig_sq

func _choose_pose(hh: Hand) -> String:
	# (iteration 61) only while the hand really holds it: the dealer's hand mesh is drawn at its size only by _dealer_follow,
	# so left on an empty hand it showed huge (the remote put from the briefcase onto a slot left it on)
	if inv_dealer and ((hh == item_hand and item_node != null) or (hh == mph_dealer_hand and hh.holding)) and dealer_key != "" and hh.poses.has(dealer_key):
		return dealer_key
	if hh == gun_stick_hand and gun_stick_pose != "" and hh.poses.has(gun_stick_pose):
		return gun_stick_pose                    # (iteration 113) stuck to the gun while it moves away: the shape it had in the hand
	if hh == gun_hand and gun_state != 0 and gun_prop != null:
		if not gun_pairs.is_empty() and _hold_tuned_ready(hh, "shotgun"):
			return "tuned"                       # (iteration 77) the grip made for the shotgun in the grip tuner room
		_ensure_gun_pose(hh)
		if hh.poses.has("gun"):
			return "gun"
	var g2 := gun_sup_n if hh == gun_sup_hand else (gun_prev_n if hh == gun_prev_hand else (gun_pump_n if hh == gun_pump_hand else 0))
	if g2 > 0 and gun_prop != null and _gun2_ready(hh, g2):
		return "tuned"                           # (iteration 87) the second hand's grip on the gun, made in the grip tuner room
	if hh == pill_hand and pill_state == 1 and _hold_tuned_ready(hh, "pills"):
		return "tuned"                           # (iteration 91) the grip made for the pill bottle in the grip tuner room
	if hh == pill_cap_hand and (pill_cap_state == 1 or pill_cap_state == 2) and _hold_tuned_ready(hh, "pill cap"):
		return "tuned"                           # (iteration 91) ... and the one for its cap
	var want := "open"
	var trig := hh.trigger_down or hh.grip.get_float("trigger") > 0.6
	var tt := _trig_touch(hh)                    # (iteration 104) the index finger on the trigger at all (touch sensor, or pulled a little)
	var flip := _flip_gesture(hh, trig)          # (iteration 62) every frame, so a button press always ends the kept gesture
	var wave := _wave_gesture(hh, trig, tt)      # (iteration 102) every frame (it counts the swings of the hand): see 46_wave.gd (104: only with every sensed finger open)
	var victory := _victory_gesture(hh, trig, tt)   # (iteration 104) a raised hand, palm out, thumb down, nothing else pressed (46_wave.gd)
	var hup := _handsup_gesture(hh)              # (iteration 106) both hands up and open (46_wave.gd)
	var fing := _fingers_shown(hh)               # (iteration 105) the finger data of this hand is trusted: every finger as it really is (47_fingers.gd)
	if hh.holding:
		want = "fist"
		if (hh == item_hand or (hh == mph_hand and mph_mode != "")) and item_fist != "" and hh.poses.has(item_fist):
			want = item_fist                     # (iteration 74) the fist fitted to this item; (93) also for an item from the multiplayer briefcase or slot (its hand is mph_hand: item_hand is cleared after the set-up)
		elif hh == mpj_hand and mpj_fist != "" and hh.poses.has(mpj_fist):
			want = mpj_fist                      # (iteration 93) the jammer's screen is in the hand: the shape it was taken with
		if hh == pp_hand and pp_kind != "" and hh != item_hand and _hold_tuned_ready(hh, "paper"):
			return "tuned"                       # (iteration 77) the grip made for the paper letter in the grip tuner room
		if hh == pp_hand and pp_kind != "" and hh != item_hand and hh.poses.has("pinch"):
			return "pinch"                       # (iteration 85) the letter is pinched between thumb and index finger
		if hh == tab_hand and hh.poses.has("tab") and want != "tuned":
			return "tab"                         # (iteration 71) the jammer by its edge like a tablet
		if hh == inv_knob_hand and hh.poses.has("pinch"):
			return "pinch"                       # (iteration 71) the inverter's dial lever between thumb and index (59: "knob")
		if hh == rit_hand2 and cig_pk_state == 2:
			want = "cig"                         # (iteration 43) the cigarette is held between two fingers, not in the fist
		if hh == rit_hand2 and beer_tab_state == 1 and hh.poses.has("pinch"):
			want = "pinch"                       # (iteration 91) the beer can's pull tab between thumb and index finger
		if hh == med_hand and hh != item_hand:
			# (iteration 92) the other hand of the medicine: the strip's end is pinched while it is pulled out; the pill lies on a flat open hand
			if (med_state == 0 or med_state == 1) and hh.poses.has("pinch"):
				want = "pinch"
			elif (med_state == 2 or med_state == 3) and hh.poses.has("open"):
				want = "open"
	elif fing:
		want = "fingers"                         # (iteration 105) not while something is held (above: its own shape); the real fingers show the middle finger, the wave and the victory sign by themselves
	elif hup:
		want = "handsup"                          # (iteration 106) the spread open hand of both hands up
	elif hh.grip_only:
		if trig:
			if hh.ax_down and hh.by_down:
				want = "flip"
			elif hh.touch_ok and not hh.thumb_on:
				want = "thumbsup"
			else:
				want = "fist"
		elif hh.touch_ok and not hh.thumb_on and not hh.near_poke:
			want = "finger_gun"                  # (iteration 60) index and thumb out. (104) The thumb follows the thumb's own sensors only: a finger resting on the trigger used to fold it in (point)
		else:
			want = _point_pick(hh)               # (iteration 135) a little relaxed when it points down
	elif flip:
		want = "flip"                            # (iteration 60) see _flip_gesture
	elif victory:
		want = "victory"                         # (iteration 104) index and middle finger out, the others folded. (106) before the wave: a victory sign that stays has priority over the wave that would start under it
	elif wave:
		want = "wave"                            # (iteration 102) the open hand of a wave; the plain open hand when the hand rig is missing (below)
	elif trig:
		want = "trigger"
	elif hh.near_poke:
		want = _point_pick(hh)                   # (iteration 135)
	elif _trig_touch(hh):
		want = "trigger_rest"                    # (iteration 60) index resting on the trigger
	else:
		want = "relaxed"
	if not hh.poses.has(want):
		want = "open"
	return want

var trig_touch_test := -1                       # (iteration 104) the tests: 0 / 1 = the index finger is off / on the trigger (-1: ask the controller)

func _trig_touch(hh: Hand) -> bool:
	if trig_touch_test >= 0:
		return trig_touch_test == 1
	return hh.grip.is_button_pressed("trigger_touch") or hh.grip.get_float("trigger") > 0.15

# (iteration 60) The middle finger without finger tracking. On a controller the middle finger lies on the grip, so "grip let
# go" is the middle finger out; the index stays on the trigger and the thumb on its buttons (the other fingers cannot be
# sensed). That alone is how you hold a controller you just pull the trigger of, so the hand also has to show it: lifted
# (above the chin), fingers pointing up, the back of the hand turned to the others (palm to your face), held for
# FLIP_HOLD_S. Pressing A + B (or X + Y) with grip and trigger squeezed still gives it at once (iteration 32).
const FLIP_LIFT_S := 0.1
var flip_lift_t := {}

func _flip_gesture(hh: Hand, trig: bool, dt := -1.0, tf_in := -1.0) -> bool:     # (iteration 102) tf_in: the trigger's value (-1: read it from the controller; the tests give it)
	# (iteration 62) once shown it stays until another button is pressed: the grip, A / B (X / Y), the stick, or the
	# trigger pulled again after it was let go (posture alone made it drop back to the open hand too quickly)
	if bool(flip_latch.get(hh.side, false)):
		var c := hh.grip
		var trig_now := trig
		var tf := tf_in if tf_in >= 0.0 else c.get_float("trigger")
		flip_trig_min[hh.side] = minf(float(flip_trig_min.get(hh.side, tf)), tf)
		# (iteration 102) any other finger ends it, also with the trigger still held: the trigger pulled harder than its lowest value since the
		# gesture was shown (before: only after letting go and pulling again), or the index finger pointing at something (near_poke)
		var other := hh.holding or hh.grip_only or hh.ax_down or hh.by_down or c.is_button_pressed("primary_click") \
			or (trig_now and not bool(flip_trig_was.get(hh.side, true))) \
			or tf > float(flip_trig_min[hh.side]) + FLIP_TRIG_RISE or hh.near_poke
		flip_trig_was[hh.side] = trig_now
		# (iteration 122) the user: "the middle finger pose doesn't update when I lift the trigger": letting the trigger go (index finger up, off the
		# trigger) ends it too, after FLIP_LIFT_S (a flicker of the sensor does not)
		var lifted := not trig_now and not _trig_touch(hh) and tf < 0.15
		flip_lift_t[hh.side] = float(flip_lift_t.get(hh.side, 0.0)) + (dt if dt >= 0.0 else get_process_delta_time()) if lifted else 0.0
		if float(flip_lift_t[hh.side]) >= FLIP_LIFT_S:
			other = true
		if not other:
			return true
		flip_lift_t[hh.side] = 0.0
		flip_latch[hh.side] = false
		flip_t[hh.side] = 0.0
		flip_logged[hh.side] = false
		flip_block[hh.side] = true                 # (iteration 102) the posture alone must not bring it back at once
		print("VRBoot: ", hh.side, " hand: middle finger ended (another finger or button)")
	var ok := (trig or _trig_touch(hh)) and hh.thumb_on and not hh.grip_only and xr_cam != null and is_instance_valid(xr_cam)
	if ok:
		var gx := hh.grip.global_transform
		var up := Vector3.UP
		var fingers := (-gx.basis.z).normalized()
		var palm := (gx.basis.x if hh.side == "left" else -gx.basis.x).normalized()
		var to_head := xr_cam.global_position - gx.origin
		var ws := world_scale
		ok = fingers.dot(up) > FLIP_UP_DOT and palm.dot(to_head.normalized()) > FLIP_PALM_DOT \
			and gx.origin.y > xr_cam.global_position.y - FLIP_BELOW_HEAD_M * ws and to_head.length() < FLIP_REACH_M * ws
	if bool(flip_block.get(hh.side, false)):
		# (iteration 102) it was ended on purpose (another finger): the posture has to be left (hand lowered, trigger and thumb off, grip squeezed) before it can come again
		if not ok:
			flip_block[hh.side] = false
		flip_t[hh.side] = 0.0
		flip_logged[hh.side] = false
		return false
	var t := float(flip_t.get(hh.side, 0.0))
	t = t + (dt if dt >= 0.0 else get_process_delta_time()) if ok else 0.0
	flip_t[hh.side] = t
	if ok and t >= FLIP_HOLD_S and not bool(flip_logged.get(hh.side, false)):
		flip_logged[hh.side] = true
		flip_latch[hh.side] = true
		flip_trig_was[hh.side] = trig
		flip_trig_min[hh.side] = tf_in if tf_in >= 0.0 else hh.grip.get_float("trigger")
		print("VRBoot: ", hh.side, " hand: middle finger (gesture)")
	if not ok:
		flip_logged[hh.side] = false
	return ok and t >= FLIP_HOLD_S


# ------------------------------------------------------------------ pointer

func _update_visuals() -> void:
	var tint := Color(0.85, 0.85, 0.85)
	var hover := 0
	if interaction != null and is_instance_valid(interaction):
		var br = interaction.get("activeInteractionBranch")
		if br != null and is_instance_valid(br) and bool(br.get("interactionAllowed")) and not _hint_hidden(br):
			if bool(br.get("interactionInvalid")):
				tint = Color(1.0, 0.3, 0.3)
				hover = 2
			else:
				tint = Color(0.3, 1.0, 0.4)
				hover = 1
	if ui_active or help_hover:
		tint = Color(0.4, 0.8, 1.0)

	# in the bathroom everything is pressed with a finger: no laser until the pill question appears
	var hide_laser := _physical_only() or (restroom_stage and not ui_active and not pause_open and not help_hover) \
		or not _laser_wanted() or (_in_mp_match() and not mp_laser and not ui_active and not pause_open)
	laser_on = not hide_laser
	for h in [left_hand, right_hand]:
		var hh: Hand = h
		if not hh.was_active or hide_laser or (gun_state != 0 and hh == gun_hand) or hh == item_hand:
			hh.laser.visible = false
			continue
		var is_active := hh == active_hand
		var length := LASER_IDLE_M * world_scale * (1.0 if is_active else 0.3)
		if is_active:
			if ui_active:
				length = last_panel_dist
			elif help_hover:
				length = help_hit_dist
			elif world_hit:
				length = world_hit_dist
		var d := hh.ray_d
		var ref := Vector3.UP if absf(d.y) < 0.98 else Vector3.RIGHT
		var bx := ref.cross(d).normalized()
		var bz := bx.cross(d).normalized()
		var thick := world_scale * (1.0 if is_active else 0.5)
		hh.laser.global_transform = Transform3D(Basis(bx * thick, d * length, bz * thick), hh.ray_o + d * (length * 0.5))
		hh.laser_mat.albedo_color = tint if is_active else Color(0.5, 0.5, 0.55)
		hh.laser.visible = true

		if is_active:
			if hover != hh.hover_id and hover != 0:
				hh.grip.trigger_haptic_pulse("haptic", 0.0, 0.25, 0.04, 0.0)
			hh.hover_id = hover

	var ah := active_hand
	if ah != null and ah.was_active and not hide_laser and (ui_active or help_hover or world_hit):
		dot.visible = true
		var dd := last_panel_dist if ui_active else (help_hit_dist if help_hover else world_hit_dist)
		dot.global_position = ah.ray_o + ah.ray_d * dd
		(dot.material_override as StandardMaterial3D).albedo_color = tint
	else:
		dot.visible = false
