# The waiver / GOD letter (paper) and its reading
# (Part of the Buckshot Roulette VR mod. Chain position 35: this file extends 34_pointer.gd; see src/README.md.)
extends "34_pointer.gd"

const PP_GRAB_M := 0.12                            # a hand this close (real metres) to a paper letter takes it with a grip squeeze (iteration 32)

const PP_MIN_M := 0.22                             # a paper letter in the hand is at least this long (real metres)...

const PP_MAX_M := 0.32                             # ...and at most this long

const PP_READ_M := 0.38                            # the waiver this close to your eyes counts as read...

const PP_READ_S := 0.5                             # ...after this long

const PP_AUTO_S := 5.0                             # a waiver held this long counts as read anyway

const PP_GOD_SLOW_S := 0.9                         # (iteration 88) the game's clock is slowed this long after the god letter has come up (the game's own timers run as before)

const PP_CAP_S := 20.0                             # a floating god form nobody takes goes away after this long

const PAPER_DIM_MIN := 0.22                        # (iteration 91) the copy's brightness never drops below this share while the game's lights fade (so it is not pitch black)

const PAPER_LIGHT_EVERY_S := 0.2                   # (iteration 91) how often the lights around the letter are read to set that brightness


# (iteration 93) Why the letter stayed white however far its colour was lowered (0.64 with the room's lights in 91, 0.80 unshaded in 92, "still the same"):
# the game grades the whole picture afterwards (brightness 1.49, contrast 0.8, saturation 0.26, ACES), and that lifts any albedo above about 0.5 to the
# top of the retro steps (254). The hands are made right by a shader that takes the grading back out, so the colour on the SCREEN is the one asked for
# (HAND_SHADER). The letter copy now has the same kind of shader: unshaded, its paper texture, and `tone` = the brightness of white paper on screen
# (paper_tone, 0.3 .. 1.0, default 0.85: white paper lands on the sixth of the seven retro steps, about 185, a notch under the brightest two; the pause menu's LOOK page has a slider "Letter brightness").
const PAPER_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_enable;
uniform float has_tex = 1.0;
uniform vec3 base_col = vec3(1.0, 1.0, 1.0);
uniform float tone = 0.85;
uniform float dim = 1.0;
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
	vec3 raw = base_col;
	if (has_tex > 0.5) {
		raw = lin_to_srgb(texture(tex, UV).rgb) * base_col;
	}
	vec3 t = raw * tone * dim;
	vec3 m = vec3((t.r + t.g + t.b) / 3.0);
	vec3 c2 = m + (t - m) / max(bcs.z, 0.05);
	vec3 c1 = vec3(0.5) + (c2 - vec3(0.5)) / max(bcs.y, 0.05);
	vec3 p = clamp(c1 / max(bcs.x, 0.05), 0.0, 1.0);
	ALBEDO = inv_tonemap(srgb_to_lin(p));
}
"""
var paper_shader: Shader = null

# (iteration 74) the channel of the new closed fist ("fist" = the library's tight Grip): where a thin rod (the magnifier's handle, fitted
# in the picture of that shape) lies along grip Z, next to ITEM_FIST_HOLE's old, wider loop. Grip frame, right hand, real metres.
const PP_FIST_HOLE := Vector3(-0.014, 0.005, -0.055)

const PP_FIST_IN_M := 0.018                        # (iteration 40) the sheet's bottom edge sits this far (real metres) inside the closed fist

# (iteration 85) The letter was "in the fist" of the new tight fist (iteration 74's closed fist has no channel any more), so it passed through
# the fingers and only seemed to follow the hand. Now it is held the way you hold a letter: its bottom edge pinched between the thumb and the
# index finger (hand shape "pinch", the point between the two fingertips, as the inverter's lever), the sheet standing up out of the pinch.
const PP_PINCH_IN_M := 0.008                        # the sheet's bottom edge sits this far (real metres) inside the pinch

const PP_FIST_ALONG := 0.30                        # ...held this share of its width away from its middle (near a corner, not by the middle)

# (77) pp_kind and pp_hand are in 00_core.gd (03_hands.gd needs them)

var pp_root: Node3D = null         # its copy that floats or sits in your hand

var pp_src: Node3D = null          # the game's own paper (see-through meanwhile)

var pp_hid: Dictionary = {}

var pp_f := Vector3(0.0, 0.0, 1.0) # in the copy's own frame: the front of the sheet...

var pp_u := Vector3(0.0, 1.0, 0.0) # ...and its up

var pp_c := Vector3.ZERO           # its middle

var pp_size := Vector3.ONE

var pp_k := 1.0

var pp_pose := Transform3D.IDENTITY

var pp_t := 0.0

var pp_held_t := 0.0

var pp_read := 0.0

var pp_fired := false

var pp_down := {}

var pp_slow := false

var pp_wv_wait := 0.0

var pp_fb := false

var pp_god_done := false

var pp_scene: Node = null

var pp_rel_b := Basis.IDENTITY     # (iteration 34) the paper's place in the hand (rigid)

var pp_rel_o := Vector3.ZERO

var pp_goal_o := Vector3.ZERO

var pp_from_b := Basis.IDENTITY    # (iteration 87) the paper's turn and size (in the grip's frame) when the hand took it: it glides from there to pp_rel_b, no snap

var pp_rel_t := 0.0

var pp_auto := false               # (iteration 36) the god form flew into the hand by itself: no grip squeeze needed yet

var pp_rel_dur := 0.22

var pp_snap := false               # (iteration 88) the first frame of a floating god letter: it stands in front of you at once (no gliding from where the game had it)

# ---- the two paper letters (iteration 32) ----------------------------------------------------------------------------------
# The name machine's waiver and the "god" form that comes up at the first item grab: each is picked up with one hand (grip
# squeeze next to it) and held. The game's own paper is hidden meanwhile (made see-through) and a copy sits in your hand.
#   waiver: bring it up to your eyes (or just hold it a few seconds): the game's own pick-up runs (the machine comes up).
#           Open the hand: the paper falls away. Open it before that: it lies back on the table.
#   god:    the game's form floats up in front of you and waits (the game's clock is nearly stopped meanwhile). Take it,
#           read it, open the hand: the game goes on and puts it away.
func _paper_local_box(root: Node3D) -> AABB:
	var out := AABB()
	var first := true
	for c in root.get_children():
		if c is MeshInstance3D and (c as MeshInstance3D).mesh != null:
			var bb: AABB = (c as MeshInstance3D).transform * (c as MeshInstance3D).mesh.get_aabb()
			out = bb if first else out.merge(bb)
			first = false
	if first:
		out = AABB(Vector3(-0.1, -0.1, -0.1), Vector3(0.2, 0.2, 0.2))
	return out

# The signed unit axis (in the node's own frame) that points most along w, leaving out the axis `skip` (-1 = none).
func _paper_axis(bs: Basis, w: Vector3, skip: int) -> int:
	var bi := -1
	var bd := -1.0
	for i in 3:
		if i == skip:
			continue
		var d := absf(bs[i].normalized().dot(w))
		if d > bd:
			bd = d
			bi = i
	return bi

func _paper_xf(nw: Vector3, uw: Vector3, centre: Vector3, k: float) -> Transform3D:
	var n := nw.normalized() if nw.length() > 0.0001 else Vector3.BACK
	var u := uw - n * uw.dot(n)
	if u.length() < 0.01:
		u = n.cross(Vector3.RIGHT)
	u = u.normalized()
	var r := u.cross(n).normalized()
	var fn := Basis(r, u, n)
	var fr := pp_u.cross(pp_f)
	var fl := Basis(fr, pp_u, pp_f)
	var bs := fn * fl.transposed() * Basis.from_scale(Vector3.ONE * k)
	return Transform3D(bs, centre - bs * pp_c)

func _paper_god_node() -> MeshInstance3D:
	if cur_scene == null:
		return null
	var rf := cur_scene.find_child("release form_god", true, false)
	if rf == null:
		return null
	var g := rf.get_node_or_null("release form1_001") as MeshInstance3D
	if g == null or g.mesh == null:
		return null
	return g

# (iteration 88) Where the game's god form ends up when its "grab form" animation has run: the pose it holds in front of the game's camera.
# The copy is made in that pose (not in the box it rises from), so it can go straight into the hand the moment the game starts the sequence.
func _paper_god_final(g: Node3D) -> Transform3D:
	var par := g.get_parent() as Node3D
	if par == null:
		return g.global_transform
	var an := par.get_node_or_null("animator_god release form") as AnimationPlayer
	if an == null or not an.has_animation("grab form"):
		return g.global_transform
	var anim := an.get_animation("grab form")
	var pos := g.position
	var rot := g.rotation
	var scl := g.scale
	var pre := str(g.name) + ":"
	for t in anim.get_track_count():
		if anim.track_get_type(t) != Animation.TYPE_VALUE or anim.track_get_key_count(t) == 0:
			continue
		var tp := str(anim.track_get_path(t))
		if not tp.begins_with(pre):
			continue
		var v = anim.track_get_key_value(t, anim.track_get_key_count(t) - 1)
		if tp.ends_with(":position") and v is Vector3:
			pos = v
		elif tp.ends_with(":rotation") and v is Vector3:
			rot = v
		elif tp.ends_with(":scale") and v is Vector3:
			scl = v
	return par.global_transform * Transform3D(Basis.from_euler(rot, g.rotation_order) * Basis.from_scale(scl), pos)

# Puts the copy (made from src as it is now) where src would be at fin, keeping each mesh's place relative to src.
func _paper_repose(root: Node3D, src: Node3D, fin: Transform3D) -> void:
	var d := fin * src.global_transform.affine_inverse()
	var olds := {}
	for c in root.get_children():
		if c is Node3D:
			olds[c] = (c as Node3D).global_transform
	root.global_transform = Transform3D(fin.basis.orthonormalized(), fin.origin)
	for c in olds:
		(c as Node3D).global_transform = d * (olds[c] as Transform3D)

func _paper_unhide(hid: Dictionary) -> void:
	for k in hid:
		if k is GeometryInstance3D and is_instance_valid(k):
			(k as GeometryInstance3D).transparency = float(hid[k])

# (iteration 36) The copy of the paper in the hand was dark whenever the room's lights did not reach it (and black from the front).
# (iteration 40) Unshaded plus its own light looked far too bright and out of place: it was then lit by the room like everything
# else (shadows included), double-sided, with only a faint glow of its own paper colour. (iteration 92) That came out as pure white 255
# in the headset (the room's lights add up to more than the paper can show): the copy is now UNSHADED at a darker paper colour
# (PAPER_TINT), double-sided, so its brightness no longer depends on the lights; _paper_light_follow still dims it with them.
var pp_mats: Array = []            # (iteration 91) the copy's own materials with their first paper colour: [material, colour]
var pp_lights: Array = []          # ... the game's lights that can reach it
var pp_light_ref := 0.0            # ... the most light it has had so far (its brightness is the share of this the lights give now)
var pp_light_t := 0.0
var pp_light_k := 1.0

func _paper_bright(root: Node3D) -> void:
	pp_mats.clear()
	paper_gmats.clear()
	pp_lights.clear()
	pp_light_ref = 0.0
	pp_light_t = 0.0
	pp_light_k = 1.0
	if cur_scene != null and is_instance_valid(cur_scene):
		for o in cur_scene.find_children("*", "Light3D", true, false):
			if (o as Light3D).light_cull_mask & 1 != 0:
				pp_lights.append(o)
	var meshes: Array = []
	_collect_meshes(root, meshes)
	for o in meshes:
		var mi: MeshInstance3D = o
		if mi.mesh == null:
			continue
		var base: Material = mi.material_override
		for i in mi.mesh.get_surface_count():
			var m: Material = base
			if m == null:
				m = mi.get_surface_override_material(i)
			if m == null:
				m = mi.mesh.surface_get_material(i)
			if m is StandardMaterial3D:
				var sm := _paper_gmat_make(m as StandardMaterial3D)
				pp_mats.append([sm, 1.0])
				mi.set_surface_override_material(i, sm)
		if base is StandardMaterial3D:
			mi.material_override = null
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_paper_light_note(root)

# (iteration 93) The letter's material: the game's own paper texture and colour through PAPER_SHADER (see there).
func _paper_gmat_make(src: StandardMaterial3D) -> ShaderMaterial:
	if paper_shader == null:
		paper_shader = Shader.new()
		paper_shader.code = PAPER_SHADER
	var sm := ShaderMaterial.new()
	sm.shader = paper_shader
	var tex: Texture2D = src.albedo_texture
	sm.set_shader_parameter("has_tex", 1.0 if tex != null else 0.0)
	if tex != null:
		sm.set_shader_parameter("tex", tex)
	sm.set_shader_parameter("base_col", Vector3(src.albedo_color.r, src.albedo_color.g, src.albedo_color.b))
	sm.set_shader_parameter("tone", paper_tone)
	sm.set_shader_parameter("dim", 1.0)
	var g := _grade_now()
	sm.set_shader_parameter("bcs", g[0] as Vector3)
	sm.set_shader_parameter("aces_on", float(g[1]))
	paper_gmats.append(sm)
	return sm

# (iteration 91) How much light the game's lights give the middle of the letter now: each light's energy and colour by how near it is (the
# game's own fall-off), a directional light in full. Only the changes matter (see _paper_light_follow), so the unit is not important.
func _paper_light_sum(c: Vector3) -> float:
	var sum := 0.0
	for o in pp_lights:
		var l := o as Light3D
		if l == null or not is_instance_valid(l) or not l.is_visible_in_tree() or l.light_energy <= 0.0:
			continue
		var e := l.light_energy * l.light_color.get_luminance()
		if l is DirectionalLight3D:
			sum += e
			continue
		var rng := 0.0
		var att := 1.0
		if l is OmniLight3D:
			rng = (l as OmniLight3D).omni_range
			att = (l as OmniLight3D).omni_attenuation
		elif l is SpotLight3D:
			rng = (l as SpotLight3D).spot_range
			att = (l as SpotLight3D).spot_attenuation
		var d := l.global_position.distance_to(c)
		if rng <= 0.0 or d >= rng:
			continue
		sum += e * pow(1.0 - d / rng, maxf(att, 0.1))
	return sum

# (iteration 91) The copy follows the game's lights: its paper colour is scaled by the share of the light it had at first that is there now,
# so it dims when the game dims its lights (the god event does) and brightens near a lamp. Without this the copy kept one brightness whatever
# the room did (the room's ambient light does not change, and it carries a white sheet).
func _paper_light_follow(delta: float) -> void:
	if pp_mats.is_empty() or pp_root == null or not is_instance_valid(pp_root):
		return
	pp_light_t -= delta
	if pp_light_t > 0.0:
		return
	pp_light_t = PAPER_LIGHT_EVERY_S
	var s := _paper_light_sum(pp_root.global_transform * pp_c)
	pp_light_ref = maxf(pp_light_ref, s)
	var lvl := 1.0 if pp_light_ref <= 0.0001 else clampf(s / pp_light_ref, 0.0, 1.0)
	pp_light_k = lerpf(PAPER_DIM_MIN, 1.0, lvl)
	for e in pp_mats:
		var m = (e as Array)[0]
		if m is ShaderMaterial and is_instance_valid(m):
			(m as ShaderMaterial).set_shader_parameter("dim", pp_light_k * float((e as Array)[1]))

# (iteration 87) One log line per paper: which of the game's lights reach the copy (a copy that looks fully bright or black can be told apart from
# the log: lights counted = in range of its middle and on a layer the copy is drawn on).
func _paper_light_note(root: Node3D) -> void:
	if root == null or not is_instance_valid(root) or cur_scene == null:
		return
	var c := root.global_transform * pp_c
	var n := 0
	var near := INF
	var dirs := 0
	for o in cur_scene.find_children("*", "Light3D", true, false):
		var l := o as Light3D
		if l == null or not l.is_visible_in_tree() or l.light_energy <= 0.0:
			continue
		if (l.light_cull_mask & 1) == 0:
			continue
		if l is DirectionalLight3D:
			dirs += 1
			n += 1
			continue
		var rng := 0.0
		if l is OmniLight3D:
			rng = (l as OmniLight3D).omni_range
		elif l is SpotLight3D:
			rng = (l as SpotLight3D).spot_range
		var d := l.global_position.distance_to(c)
		if d <= rng:
			n += 1
			near = minf(near, d)
	var m0 := ""
	if not pp_mats.is_empty() and (pp_mats[0] as Array)[0] is ShaderMaterial:
		var m1 := (pp_mats[0] as Array)[0] as ShaderMaterial
		m0 = str(" first material: graded shader, white paper on screen at ", paper_tone, ", colour ", m1.get_shader_parameter("base_col"), ", texture ", float(m1.get_shader_parameter("has_tex")) > 0.5, ", grading ", m1.get_shader_parameter("bcs"), " ACES ", m1.get_shader_parameter("aces_on"))
	print("VRBoot: paper '", pp_kind, "' - ", n, " of the game's lights reach it (", dirs, " directional, nearest in range ", snappedf(near, 0.1) if near < INF else "none", " away), drawn with the grading taken out (iteration 93), ", pp_mats.size(), " materials,", m0)

# The hand that takes the god form by itself: the free hand that is nearest to it (a hand that holds something is left alone).
func _paper_auto_hand() -> Hand:
	var c := pp_root.global_transform * pp_c
	var best: Hand = null
	var bd := INF
	for h in [right_hand, left_hand]:
		var hh: Hand = h
		if not hh.was_active or hh.holding or (gun_state != 0 and gun_hand == hh):
			continue
		var d := hh.grip.global_position.distance_to(c)
		if d < bd - 0.001:
			bd = d
			best = hh
	return best

func _paper_begin(kind: String, src: Node3D) -> bool:
	if xr_cam == null or not is_instance_valid(xr_cam) or fx_root == null:
		return false
	var root := _fx_clone_visual(src)
	if root.get_child_count() == 0:
		root.queue_free()
		return false
	if kind == "god":
		_paper_repose(root, src, _paper_god_final(src))
	var bb := _paper_local_box(root)
	var rb := root.global_transform.basis
	var cw := root.global_transform * bb.get_center()
	var head := xr_cam.global_position
	var nw := (head - cw).normalized() if kind == "god" else Vector3.UP
	var uw := Vector3.UP
	if kind != "god":
		uw = Vector3(cw.x - head.x, 0.0, cw.z - head.z)
		if uw.length() < 0.01:
			uw = -xr_cam.global_transform.basis.z
	# the thin side of the sheet is its front; its up is the other side that points most along "up"
	var ti := 0
	for i in 3:
		if bb.size[i] < bb.size[ti]:
			ti = i
	var fa := rb[ti].normalized()
	if fa.dot(nw) < 0.0:
		fa = -fa
	var ui := _paper_axis(rb, uw, ti)
	var ua := rb[ui].normalized()
	if ua.dot(uw) < 0.0:
		ua = -ua
	pp_f = rb.transposed() * fa
	pp_u = rb.transposed() * ua
	pp_c = bb.get_center()
	pp_size = bb.size
	var ws := world_scale
	var lmax := maxf(bb.size.x, maxf(bb.size.y, bb.size.z))
	pp_k = clampf(lmax, PP_MIN_M * ws, PP_MAX_M * ws) / maxf(lmax, 0.0001)
	pp_root = root
	pp_src = src
	pp_kind = kind
	pp_hand = null
	pp_pose = root.global_transform
	pp_t = 0.0
	pp_held_t = 0.0
	pp_read = 0.0
	pp_fired = false
	pp_down.clear()
	pp_hid = {}
	var meshes: Array = []
	if src is MeshInstance3D:
		meshes.append(src)
	_collect_meshes(src, meshes)
	for o in meshes:
		var gi := o as GeometryInstance3D
		if gi != null:
			pp_hid[gi] = gi.transparency
			gi.transparency = 1.0
	print("VRBoot: paper '", kind, "' ready to be taken: ", (bb.size * pp_k / ws).snapped(Vector3.ONE * 0.001), " m")
	_paper_bright(root)
	pp_auto = false
	pp_snap = kind == "god"
	if kind == "god":
		var ah := _paper_auto_hand()
		if ah != null:
			pp_auto = true
			_paper_take(ah)                                # (iteration 36) a free hand has it; (iteration 88) at once, it does not fly there
		_paper_tick(0.0)                                   # (iteration 88) and it stands there in this very frame: no animation at all
	return true

func _paper_end(why: String, fall: bool) -> void:
	if pp_slow:
		if is_equal_approx(Engine.time_scale, GUN_HOLD_TS):
			Engine.time_scale = 1.0
		pp_slow = false
	var hid := pp_hid
	pp_hid = {}
	if pp_hand != null:
		pp_hand.holding = false
	if pp_root != null and is_instance_valid(pp_root):
		if fall and xr_cam != null and is_instance_valid(xr_cam):
			var ws := world_scale
			var fy := minf(pp_root.global_position.y, xr_cam.global_position.y - 0.4 * ws) - 0.3 * ws
			_fx_fall(pp_root, Vector3(0.0, -0.2 * ws, 0.0), Vector3(0.6, 0.3, 0.5), fy, 1.4, true)
		else:
			pp_root.queue_free()
	var later := pp_fired or pp_kind == "god"
	pp_root = null
	pp_src = null
	pp_hand = null
	var kind := pp_kind
	pp_kind = ""
	if kind == "god":
		pp_god_done = true
	if later:
		get_tree().create_timer(3.5).timeout.connect(func(): _paper_unhide(hid))     # (the game puts its own paper away first)
	else:
		_paper_unhide(hid)
	print("VRBoot: paper '", kind, "' ended (", why, ")")

# (iteration 77) Where the sheet stands in the hand's grip frame (real metres, right hand coordinates mirrored for the left hand) for a
# sheet hgt tall and wid wide (real metres, before the grip's size): [face direction, up direction, middle, size factor]. Untouched
# it is the standing sheet of iteration 40 (bottom edge in the fist, the sheet standing out of the thumb side, face to the palm side);
# the grip made in the grip tuner room (t: pos, rot, scale) moves and turns it about the fist. The room draws the same.
func _paper_tune_frame(left: bool, hgt: float, wid: float, t: Dictionary) -> Array:
	var sgn := -1.0 if left else 1.0
	var hole := Vector3(PP_FIST_HOLE.x * sgn, PP_FIST_HOLE.y, PP_FIST_HOLE.z)
	var n0 := Vector3(-sgn, 0.0, 0.0)
	var u0 := Vector3.UP
	var c0 := hole + u0 * (hgt * 0.5 - PP_FIST_IN_M) - Vector3(0.0, 0.0, 1.0) * (wid * PP_FIST_ALONG)
	if t.is_empty():
		return [n0, u0, c0, 1.0]
	var tb := _tune_basis(t.get("rot", Vector3.ZERO) as Vector3, left)
	var tk := float(t.get("scale", 1.0))
	var p: Vector3 = t.get("pos", Vector3.ZERO)
	p.x *= sgn
	return [tb * n0, tb * u0, hole + p + tb * ((c0 - hole) * tk), tk]

func _paper_take(hh: Hand) -> void:
	pp_hand = hh
	hh.holding = true
	pp_held_t = 0.0
	# (iteration 34) the sheet is fixed in the hand from now on: it faces you as it did when you took it, then it turns, moves and
	# tilts exactly with the hand (it used to turn back towards your head all the time)
	if pp_root != null and is_instance_valid(pp_root) and xr_cam != null and is_instance_valid(xr_cam):
		# (iteration 40) it is really IN the fist now: the bottom edge of the sheet runs through the closed fist (along the channel
		# the fingers close around, near one corner) and the sheet stands up out of the thumb side, its face towards your head.
		# (It used to stand 4 cm in front of the hand, which looked as if it only followed the hand.)
		var ws := world_scale
		var gx := hh.grip.global_transform
		var gb := gx.basis.orthonormalized()
		var sgn := -1.0 if hh.side == "left" else 1.0
		var pinch := hh.poses.has("pinch") and hh != item_hand
		var hp: Vector3 = INV_PINCH_AT if pinch else PP_FIST_HOLE
		var hole: Vector3 = gx.origin + gb * (Vector3(hp.x * sgn, hp.y, hp.z) * ws)
		# the sheet turns about that edge (the fist's channel, grip Z) to face your head as well as it can
		var toh := xr_cam.global_position - hole
		var nrm := toh - gb.z * toh.dot(gb.z)
		nrm = nrm.normalized() if nrm.length() > 0.001 * ws else gb.x
		var u := nrm.cross(gb.z).normalized()
		if u.dot(gb.y + Vector3.UP) < 0.0:
			u = -u
		var hgt := absf(pp_size.dot(pp_u)) * pp_k
		var wid := absf(pp_size.dot(pp_u.cross(pp_f))) * pp_k
		var c0 := hole + u * (hgt * 0.5 - (PP_PINCH_IN_M if pinch else PP_FIST_IN_M) * ws) - gb.z * (wid * PP_FIST_ALONG)
		var face := _paper_xf(nrm, u, c0, pp_k)
		if _hold_tuned_ready(hh, "paper"):
			# (77) the grip made in the grip tuner room: the sheet stands where the room put it in the hand (it does not turn to your head)
			var pt := _grip_tune_for("paper", hh.side)
			var fr: Array = _paper_tune_frame(hh.side == "left", hgt / ws, wid / ws, pt)
			var wl := _whole_hand_local(pt, hh.side == "left")         # (97) the whole palm turn takes the sheet with the hand
			var fn: Vector3 = fr[0]
			var fu: Vector3 = fr[1]
			var fc: Vector3 = fr[2]
			if not wl.is_empty():
				fn = (wl[0] as Basis) * fn
				fu = (wl[0] as Basis) * fu
				fc = (wl[0] as Basis) * fc + (wl[1] as Vector3)
			c0 = gx.origin + gb * (fc * ws)
			face = _paper_xf(gb * fn, gb * fu, c0, pp_k * float(fr[3]))
		pp_rel_b = gb.inverse() * face.basis
		pp_from_b = gb.inverse() * pp_root.global_transform.basis      # (iteration 87) where it turns and how big it is now: a letter you reach for glides from here
		pp_rel_o = gb.inverse() * ((pp_root.global_transform * pp_c) - gx.origin)
		pp_goal_o = gb.inverse() * (c0 - gx.origin)
		pp_rel_t = 0.0
		pp_rel_dur = 0.22
		if pp_auto:
			# (iteration 88) the god letter is simply in the hand like any item that is held: no rise from the box, no flight into the hand
			pp_rel_o = pp_goal_o
			pp_from_b = pp_rel_b
			pp_rel_t = pp_rel_dur
	hh.grip.trigger_haptic_pulse("haptic", 0.0, 0.5, 0.08, 0.0)
	print("VRBoot: paper '", pp_kind, "' taken with the ", hh.side, " hand")

# (iteration 87) A basis between two turns-and-sizes: the turn by a spherical blend, the size by a straight one. (The paper used to turn and
# change size in one frame when the hand took it: it came up from the box in the game's size and pose, then jumped into the hand's.)
func _paper_blend_basis(a: Basis, b: Basis, k: float) -> Basis:
	var qa := a.orthonormalized().get_rotation_quaternion()
	var qb := b.orthonormalized().get_rotation_quaternion()
	var sc := a.get_scale().lerp(b.get_scale(), k)
	return Basis(qa.slerp(qb, k)) * Basis.from_scale(sc)

func _paper_update(delta: float) -> void:
	if pp_scene != cur_scene:
		pp_scene = cur_scene
		pp_god_done = false
		pp_fb = false
		pp_wv_wait = 0.0
	if not _in_main_scene() or cur_scene == null or xr_cam == null:
		if pp_kind != "":
			_paper_end("left the scene", false)
		return
	if pp_kind == "":
		_paper_idle(delta)
	else:
		_paper_tick(delta)

func _paper_idle(delta: float) -> void:
	var ws := world_scale
	# the god form: the moment the game's form comes up (its sound or its animation runs), the copy is in your hand (or in front of you)
	var nodes := _item_nodes()
	var g := _paper_god_node()
	if not pp_god_done and not nodes.is_empty() and g != null and g.visible:
		var sp = (nodes[0] as Node).get("speaker_god")
		var an := g.get_parent().get_node_or_null("animator_god release form") as AnimationPlayer
		var live: bool = (sp is AudioStreamPlayer2D and (sp as AudioStreamPlayer2D).playing) or (an != null and an.is_playing())
		if live:
			_paper_begin("god", g)
			return
	# (iteration 34) the waiver on the table is not picked up by hand any more: a fingertip on it (see FINGER_ALIASES)
	pp_wv_wait = 0.0

func _paper_tick(delta: float) -> void:
	var ws := world_scale
	var rd := delta / maxf(Engine.time_scale, 0.001) if pp_slow else delta
	pp_t += rd
	if pp_kind == "god" and not pp_slow and pp_t >= PP_GOD_SLOW_S and is_equal_approx(Engine.time_scale, 1.0):
		Engine.time_scale = GUN_HOLD_TS                    # (iteration 88) the game's clock is nearly stopped from here (it used to be from the moment the copy began)
		pp_slow = true
	if pp_root == null or not is_instance_valid(pp_root) or pp_src == null or not is_instance_valid(pp_src):
		_paper_end("lost", false)
		return
	_paper_light_follow(rd)
	if pp_kind == "waiver" and nm_locked:
		_paper_end("the name is in", true)
		return
	if pp_t > PP_CAP_S and pp_hand == null:
		_paper_end("nobody took it", true)
		return
	if pp_held_t > 120.0:
		_paper_end("held too long", true)
		return
	var head := xr_cam.global_position
	var edges := {}
	for h in [left_hand, right_hand]:
		var hh: Hand = h
		edges[hh.side] = hh.grip_sq and not bool(pp_down.get(hh.side, false))
		pp_down[hh.side] = hh.grip_sq
	var tgt := pp_pose
	if pp_hand == null:
		# floating in front of you (the god form)
		var f := -xr_cam.global_transform.basis.z
		f.y = 0.0
		f = f.normalized() if f.length() > 0.01 else Vector3.FORWARD
		var c := head + f * (0.42 * ws) + Vector3.DOWN * (0.10 * ws)
		tgt = _paper_xf(head - c, Vector3.UP, c, pp_k)
		var bx := _node_world_aabb(pp_root, true)
		for h in [left_hand, right_hand]:
			var hh: Hand = h
			if not hh.was_active or hh.holding or bx.size.x < 0.0:
				continue
			var reach := hh.grip.global_transform * (Vector3(0.0, 0.0, -0.05) * ws)
			var dd := _point_box_dist(reach, bx)
			if dd <= PP_GRAB_M * 2.5 * ws:
				poke_boxes.append(bx)
			if bool(edges[hh.side]) and dd <= PP_GRAB_M * ws and pp_t > 0.3:
				_paper_take(hh)
				break
	else:
		var hh := pp_hand
		pp_held_t += rd
		if pp_auto and hh.grip_sq:
			pp_auto = false                            # you have squeezed: from now on letting go lets it fall
		if pp_auto and pp_held_t > PP_CAP_S:
			_paper_end("nobody gripped it", true)
			return
		if not hh.was_active or (not hh.grip_sq and not pp_auto):
			if pp_kind == "waiver" and not pp_fired:
				_paper_end("put back", false)
			else:
				_paper_end("let go", true)
			return
		var gx := hh.grip.global_transform
		var gb := gx.basis.orthonormalized()
		if _hold_tuned_ready(hh, "paper"):
			var wl := _whole_hand_local(_grip_tune_for("paper", hh.side), hh.side == "left")
			if not wl.is_empty():
				hand_whole[hh.side] = wl                       # (97) the hand turns with the sheet
		pp_rel_t += rd
		var kk := smoothstep(0.0, 1.0, clampf(pp_rel_t / pp_rel_dur, 0.0, 1.0))
		var cw := gx.origin + gb * pp_rel_o.lerp(pp_goal_o, kk)
		var pbs := gb * (_paper_blend_basis(pp_from_b, pp_rel_b, kk) if kk < 1.0 else pp_rel_b)
		tgt = Transform3D(pbs, cw - pbs * pp_c)
		pp_pose = tgt                              # no smoothing: it is in your hand
		if pp_kind == "waiver" and not pp_fired:
			var ctr := pp_root.global_transform * pp_c
			if ctr.distance_to(head) <= PP_READ_M * ws:
				pp_read += rd
			else:
				pp_read = maxf(pp_read - rd, 0.0)
			if pp_read >= PP_READ_S or pp_held_t >= PP_AUTO_S:
				var br = nm_sign.get("intrbranch_waiver") if nm_sign != null and is_instance_valid(nm_sign) else null
				if _allowed(br):
					pp_fired = true
					hh.grip.trigger_haptic_pulse("haptic", 0.0, 0.6, 0.1, 0.0)
					interaction.set("activeInteractionBranch", br)
					interaction.call("MainInteractionEvent")
					print("VRBoot: the waiver is read - the game's pick-up runs (the name machine comes up)")
				else:
					pp_held_t = 0.0
	pp_pose = tgt if (pp_hand != null or pp_snap) else pp_pose.interpolate_with(tgt, 1.0 - exp(-rd * 12.0))
	pp_snap = false
	pp_root.global_transform = pp_pose
