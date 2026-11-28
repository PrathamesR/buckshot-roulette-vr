# The pill bottle: a grip for the bottle, a cap you twist off, a grip for the cap
# (Part of the Buckshot Roulette VR mod. Chain position 42: this file extends 41_grip_room.gd; see src/README.md.)
extends "41_grip_room.gd"

# (iteration 91) The "double or nothing" pills in the bathroom. The bottle in your hand sits the way the grip tuner room's "Pill bottle" entry says
# (a plain fist round its body until one is made). It has to be OPENED before it can be swallowed: the other hand squeezes the cap and twists it
# (a wrist turn, either way; the cap turns and rises with the hand, and keeps its turn if you let go and take it again) and it comes off into that
# hand (the room's "Pill bottle cap" grip). Let go of the cap and it falls on the desk. Holding the closed bottle to your mouth only says what to do.
# Only the copies in your hands change; the game's own bottle on the desk is never touched, so putting the bottle back (or the game moving on)
# always leaves it exactly as it was.

const PILL_CAP_GRAB_M := 0.075                     # the other hand's reach point this close (real metres) to the cap: a squeeze takes it
const PILL_TWIST_RAD := 2.4                        # how far the wrist has to turn (in all, either way) to unscrew the cap
const PILL_CAP_LIFT := 0.45                        # the cap rises this far (model units) by the time it is loose
const PILL_GLIDE_S := 0.16                         # the bottle (and the cap) glide into the hand over this long
const PILL_BUZZ_RAD := 0.3                         # a click in the controller for every turn this big
const PILL_HINT_EVERY_S := 4.0                     # the "open it first" buzz comes back this often while the closed bottle is at your mouth
const PILL_HINT_FIRST_S := 6.0                     # (iteration 92) the "open it first" note is up this long after the bottle was taken, and whenever it is near your face
const PILL_HINT_NEAR_M := 0.40                     # ...near = the bottle this close (real metres) to your mouth
const PILL_HAND_LET_GO_M := 0.30                   # (iteration 92) the hand on the cap lets go when the controller is this far (real metres) from it
const PILL_HEAP_N := 46                            # (iteration 92) tablets piled above the rim when the bottle is open
const PILL_HEAP_LOW_N := 28                        # ...and tablets just under the rim (always)

var pill_open := false              # the cap is off: the bottle can be swallowed
var pill_cap_prop: MeshInstance3D = null            # the copy of the cap (the bottle's own copy shows no cap)
var pill_cap_roll := 0.0            # how far the cap has been turned so far (radians, + or -)
var pill_cap_q := Basis.IDENTITY    # the twisting hand's turn last frame
var pill_cap_buzz := 0.0
var pill_cap_down := {}             # side -> the squeeze was on last frame
var pill_cap_glide := 0.0
var pill_cap_from := Transform3D.IDENTITY
var pill_glide_t := 0.0
var pill_dt := 0.0
var pill_hint_t := 0.0
var pill_held_t := 0.0              # (iteration 92) seconds since the bottle was taken
var pill_cap_take_t := 0.0          # (iteration 92) the hand glides onto the cap over PILL_GLIDE_S after it took it
var pill_dome: Node3D = null        # (iteration 92) the tablets piled above the rim: shown once the cap is off (the ones under the rim are always there)

func _update_pill(delta: float) -> void:
	pill_dt = delta
	super(delta)

func _pill_pick(hh: Hand) -> void:
	super(hh)
	if pill_prop == null or not is_instance_valid(pill_prop) or pill_node == null or not is_instance_valid(pill_node) or pill_node.mesh == null:
		return
	pill_open = false
	pill_cap_state = 0
	pill_cap_roll = 0.0
	pill_cap_buzz = 0.0
	pill_cap_hand = null
	pill_glide_t = 0.0
	pill_hint_t = 0.0
	pill_held_t = 0.0
	pill_cap_take_t = 0.0
	pill_dome = null
	pill_cap_down = {"left": left_hand.grip_sq or left_hand.trigger_down, "right": right_hand.grip_sq or right_hand.trigger_down}
	# the bottle's copy loses its cap, which becomes a copy of its own
	var mats: Array = []
	for i in pill_node.mesh.get_surface_count():
		mats.append(pill_node.get_active_material(i))
	var body := _pill_part(pill_node.mesh, mats, [0, 2])
	body.name = "VRBootPillBottle"
	fx_root.add_child(body)
	body.global_transform = pill_rest
	pill_prop.queue_free()
	pill_prop = body
	_pill_heap_make(body)
	pill_cap_prop = _pill_part(pill_node.mesh, mats, [1])
	pill_cap_prop.name = "VRBootPillCap"
	fx_root.add_child(pill_cap_prop)
	pill_cap_prop.global_transform = pill_rest

# (iteration 92) The bottle was see-through empty: this fills it. A dark filler in the body (so there is no hollow to look into), a layer of tablets
# just under the rim (always) and, in pill_dome, a heap of them above the rim that shows once the cap is off. All in the bottle's own units (the
# bottle's origin is the middle of its base, PILL_BODY_H is the rim) and children of the bottle's copy, so they go where it goes and vanish with it.
func _pill_heap_make(body: MeshInstance3D) -> void:
	var mats: Array = []
	for c in [Color(0.80, 0.77, 0.69), Color(0.70, 0.66, 0.58), Color(0.86, 0.84, 0.78)]:
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 0.7
		mats.append(m)
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.24, 0.21, 0.17)
	dark.roughness = 1.0
	var fm := CylinderMesh.new()
	fm.top_radius = PILL_BODY_R * 0.9
	fm.bottom_radius = PILL_BODY_R * 0.9
	fm.height = PILL_BODY_H - 0.30 - 0.14
	fm.radial_segments = 16
	fm.rings = 1
	var filler := MeshInstance3D.new()
	filler.name = "VRBootPillFiller"
	filler.mesh = fm
	filler.material_override = dark
	filler.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	filler.position = Vector3(0.0, 0.30 + fm.height * 0.5, 0.0)
	body.add_child(filler)
	var tm := CylinderMesh.new()
	tm.top_radius = 0.19
	tm.bottom_radius = 0.19
	tm.height = 0.09
	tm.radial_segments = 10
	tm.rings = 1
	var rng := RandomNumberGenerator.new()
	rng.seed = 92
	var low := Node3D.new()
	low.name = "VRBootPillLow"
	body.add_child(low)
	pill_dome = Node3D.new()
	pill_dome.name = "VRBootPillHeap"
	pill_dome.visible = false
	body.add_child(pill_dome)
	var rmax := PILL_BODY_R * 0.84
	for i in PILL_HEAP_LOW_N + PILL_HEAP_N:
		var is_low := i < PILL_HEAP_LOW_N
		var n := PILL_HEAP_LOW_N if is_low else PILL_HEAP_N
		var j := i if is_low else i - PILL_HEAP_LOW_N
		var r := rmax * sqrt((float(j) + 0.5) / float(n))
		var a := float(j) * 2.39996 + (0.0 if is_low else 1.1)
		var y := PILL_BODY_H - 0.12 - rng.randf_range(0.0, 0.10)
		if not is_low:
			var q := r / rmax
			y = PILL_BODY_H + 0.04 + 0.30 * (1.0 - q * q) + rng.randf_range(-0.04, 0.05)
		var mi := MeshInstance3D.new()
		mi.mesh = tm
		mi.material_override = mats[i % mats.size()]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.transform = Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)) * Basis(Vector3.RIGHT, rng.randf_range(-0.55, 0.55)) * Basis(Vector3.BACK, rng.randf_range(-0.55, 0.55)),
			Vector3(cos(a) * r, y, sin(a) * r))
		(low if is_low else pill_dome).add_child(mi)

# Where the cap stands on the bottle: turned by what it has been turned and lifted by the same share.
func _pill_cap_on_bottle() -> Transform3D:
	var k := clampf(absf(pill_cap_roll) / PILL_TWIST_RAD, 0.0, 1.0)
	return pill_prop.global_transform * Transform3D(Basis(Vector3.UP, pill_cap_roll), Vector3(0.0, PILL_CAP_LIFT * k, 0.0))

func _pill_held() -> void:
	var hh := pill_hand
	if hh == null or not is_instance_valid(pill_prop):
		_pill_reset()
		return
	if not hh.was_active or not (hh.grip_sq or hh.trigger_down):
		_pill_release()
		return
	var tgt := _pill_hold_xf(hh, "pills")
	pill_glide_t = minf(pill_glide_t + pill_dt, PILL_GLIDE_S)
	var u := pill_glide_t / PILL_GLIDE_S
	u = u * u * (3.0 - 2.0 * u)
	pill_prop.global_transform = tgt if u >= 1.0 else pill_rest.interpolate_with(tgt, u)
	pill_held_t += pill_dt
	if pill_dome != null and is_instance_valid(pill_dome):
		pill_dome.visible = pill_open
	_pill_cap_update()
	var ws := world_scale
	var mouth := xr_cam.global_transform * (PILL_MOUTH * ws)
	var d := mouth.distance_to(pill_prop.global_transform * pill_center)
	if d < PILL_EAT_M * ws and (pill_open or pill_cap_prop == null):
		_pill_eat(hh)                                   # (no cap copy = the bottle could not be split: it works as it always did)
		return
	if not pill_open and pill_cap_prop != null and pill_cap_state == 0 and (pill_held_t < PILL_HINT_FIRST_S or d < PILL_HINT_NEAR_M * ws) and _tut_new("pill_cap"):
		# (iteration 92) in front of your eyes and up every frame (at the mouth the note was inside the bottle and lasted one frame)
		_hint_front("OPEN THE CAP FIRST\nTWIST IT WITH YOUR OTHER HAND", 0.9)
		if d < PILL_EAT_M * ws:
			pill_hint_t -= pill_dt
			if pill_hint_t <= 0.0:
				pill_hint_t = PILL_HINT_EVERY_S
				hh.grip.trigger_haptic_pulse("haptic", 0.0, 0.3, 0.08, 0.0)
	if d >= PILL_EAT_M * ws and d < 0.35 * ws and t_alive - pill_tick > 0.12:
		pill_tick = t_alive
		hh.grip.trigger_haptic_pulse("haptic", 0.0, 0.15 + 0.35 * (1.0 - d / (0.35 * ws)), 0.03, 0.0)

# The other hand and the cap (the bottle is in pill_hand, being held).
func _pill_cap_update() -> void:
	if pill_cap_prop == null or not is_instance_valid(pill_cap_prop):
		return
	var ws := world_scale
	var other: Hand = right_hand if pill_hand == left_hand else left_hand
	var sq: bool = other.grip_sq or other.trigger_down
	var edge: bool = sq and not bool(pill_cap_down.get(other.side, false))
	pill_cap_down[other.side] = sq
	if pill_cap_state == 0:
		pill_cap_prop.global_transform = _pill_cap_on_bottle()
		if edge and other.was_active and not other.holding and not size_active:
			var cc: Vector3 = pill_cap_prop.global_transform * PILL_CAP_BB.get_center()
			var reach := other.grip.global_transform * (Vector3(0.0, 0.0, -0.05) * ws)
			if reach.distance_to(cc) <= PILL_CAP_GRAB_M * ws:
				pill_cap_state = 1
				pill_cap_hand = other
				pill_cap_take_t = 0.0
				other.holding = true
				pill_cap_q = other.grip.global_transform.basis.orthonormalized()
				pill_cap_buzz = 0.0
				other.grip.trigger_haptic_pulse("haptic", 0.0, 0.4, 0.06, 0.0)
				print("VRBoot: the ", other.side, " hand took the pill bottle's cap")
	elif pill_cap_state == 1:
		var hh := pill_cap_hand
		if hh == null or not hh.was_active or not sq:
			if hh != null:
				hh.holding = false
			pill_cap_hand = null
			pill_cap_state = 0                          # let go half way: the cap keeps its turn
			pill_cap_prop.global_transform = _pill_cap_on_bottle()
			return
		var reach1 := hh.grip.global_transform * (Vector3(0.0, 0.0, -0.05) * ws)
		if reach1.distance_to(pill_cap_prop.global_transform * PILL_CAP_BB.get_center()) > PILL_HAND_LET_GO_M * ws:
			hh.holding = false                          # (iteration 92) the hand has gone far from the cap: it lets go (the hand is drawn on the cap)
			pill_cap_hand = null
			pill_cap_state = 0
			pill_cap_prop.global_transform = _pill_cap_on_bottle()
			return
		var axis := pill_prop.global_transform.basis.y.normalized()
		var cur := hh.grip.global_transform.basis.orthonormalized()
		var dq := (cur * pill_cap_q.inverse()).get_rotation_quaternion()
		var tw := wrapf(2.0 * atan2(Vector3(dq.x, dq.y, dq.z).dot(axis), dq.w), -PI, PI)      # the turn of the hand about the bottle's axis
		pill_cap_q = cur
		pill_cap_roll += tw
		pill_cap_buzz += absf(tw)
		if pill_cap_buzz >= PILL_BUZZ_RAD:
			pill_cap_buzz = 0.0
			hh.grip.trigger_haptic_pulse("haptic", 0.0, 0.25, 0.03, 0.0)
		pill_cap_prop.global_transform = _pill_cap_on_bottle()
		_pill_cap_hand_follow(hh)
		if absf(pill_cap_roll) >= PILL_TWIST_RAD:
			pill_cap_state = 2
			pill_open = true
			pill_cap_glide = 0.0
			pill_cap_from = pill_cap_prop.global_transform
			hh.grip.trigger_haptic_pulse("haptic", 0.0, 0.8, 0.12, 0.0)
			print("VRBoot: the pill bottle is open")
			_tut_done("pill_cap")                           # (iteration 93)
	elif pill_cap_state == 2:
		var hc := pill_cap_hand
		if hc == null or not hc.was_active or not sq:
			_pill_cap_drop()
			return
		pill_cap_glide = minf(pill_cap_glide + pill_dt, PILL_GLIDE_S)
		var ug := pill_cap_glide / PILL_GLIDE_S
		ug = ug * ug * (3.0 - 2.0 * ug)
		var ctg := _pill_hold_xf(hc, "pill cap")
		pill_cap_prop.global_transform = ctg if ug >= 1.0 else pill_cap_from.interpolate_with(ctg, ug)
		_pill_cap_hand_follow(hc)

# (iteration 92) The hand that twists the cap (and then holds it) is drawn ON the cap, turning with it: where it sits on the cap is where the
# "Pill bottle cap" grip puts it (the cap's place in the controller, backwards). After the cap came loose the cap glides to the controller and the
# hand goes with it, so it ends exactly on the controller. The hand also glides onto the cap over PILL_GLIDE_S when it takes it.
func _pill_cap_hand_follow(hc: Hand) -> void:
	if hc == null or hc.visual == null or pill_cap_prop == null or not is_instance_valid(pill_cap_prop):
		return
	var p := hc.grip.global_transform
	var scale_xf := Transform3D(Basis.from_scale(Vector3.ONE * world_scale), Vector3.ZERO)
	var rel := (p.affine_inverse() * _pill_hold_xf(hc, "pill cap")).affine_inverse() * scale_xf
	var on_cap := pill_cap_prop.global_transform * rel
	pill_cap_take_t = minf(pill_cap_take_t + pill_dt, PILL_GLIDE_S)
	var u := pill_cap_take_t / PILL_GLIDE_S
	u = u * u * (3.0 - 2.0 * u)
	hc.visual.global_transform = on_cap if u >= 1.0 else (p * scale_xf).interpolate_with(on_cap, u)

# The cap is let go of: it falls on the desk and fades (the bottle stays open).
func _pill_cap_drop() -> void:
	if pill_cap_hand != null:
		pill_cap_hand.holding = false
	pill_cap_hand = null
	pill_cap_state = 3
	if pill_cap_prop != null and is_instance_valid(pill_cap_prop):
		var ws := world_scale
		_fx_fall(pill_cap_prop, Vector3(0.0, 0.12 * ws, 0.0), Vector3(5.0, 3.0, 6.0), pill_rest.origin.y + 0.01 * ws, 1.4, true)
		print("VRBoot: the pill bottle's cap fell on the desk")
	pill_cap_prop = null

func _pill_slide(delta: float) -> void:
	super(delta)
	if pill_cap_state == 0 and pill_cap_prop != null and is_instance_valid(pill_cap_prop) and is_instance_valid(pill_prop):
		pill_cap_prop.global_transform = _pill_cap_on_bottle()      # a closed bottle goes back with its cap

func _pill_release() -> void:
	if pill_cap_hand != null:
		pill_cap_hand.holding = false
		pill_cap_hand = null
	if pill_cap_state == 2:
		_pill_cap_drop()
	elif pill_cap_state == 1:
		pill_cap_state = 0
	super()

func _pill_reset() -> void:
	if pill_cap_hand != null:
		pill_cap_hand.holding = false
	pill_cap_hand = null
	if pill_cap_prop != null and is_instance_valid(pill_cap_prop):
		pill_cap_prop.queue_free()
	pill_cap_prop = null
	pill_dome = null
	pill_cap_state = 0
	pill_cap_roll = 0.0
	pill_open = false
	super()
