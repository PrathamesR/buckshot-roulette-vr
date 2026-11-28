# Inverter item
# (Part of the Buckshot Roulette VR mod. Chain position 18: this file extends 17_gun_aim.gd; see src/README.md.)
extends "17_gun_aim.gd"

const INV_GRAB_M := 0.12                           # the other hand's reach (real metres) to the inverter's dial (measured to the dial's box). (iteration 137) was 0.05: with the hand placement set, the real controllers bumped before the hands met

const INV_FLIP := 2.84                             # the game's animation turns the dial about this far (radians)

const INV_GO := 1.07                               # ...and it goes when it has been turned this far (iteration 34: 120 degrees of your own turn feel like 180 on the tracked hand)

const INV_CLICK := 0.26                            # a small click in the controller every time the dial has turned this much

var inv_dial: MeshInstance3D = null  # the inverter's dial (iteration 27)

var inv_rest := 0.0                  # ...its rest turn (around its own y)

var inv_angle := 0.0                 # ...how far it is turned now

var inv_hand: Hand = null            # the hand that holds the dial

var inv_prev_r := Vector3.ZERO       # ...where that hand was around the dial's axis last frame

var inv_prev_b := Basis.IDENTITY

var inv_click := 0.0

var inv_down := true

var inv_grab_loc := Vector3.ZERO   # where the turning hand holds the dial (in the dial's own frame): (iteration 41) the dial's middle

var inv_snap_t := 0.0              # (iteration 41) the turning hand glides onto the dial in INV_SNAP_S

const INV_SNAP_S := 0.12

# (iteration 85) the turn was jumpy (the hand's tracking noise went straight into the dial, and the sweep / twist blend switched as the
# hand came near the axis). Now each frame's turn is limited (a tracking glitch cannot throw the dial) and passed through a
# smoothing filter: the dial follows about INV_SMOOTH_S behind the hand and ends up exactly as far as the hand turned it.
const INV_SMOOTH_S := 0.05
const INV_GAIN := 1.25                                # (iteration 87) the dial turns this much more than the wrist (a small twist is enough)
const INV_DA_MAX := 0.30                             # most the dial may turn in one frame (rad)
var inv_da_f := 0.0                                  # the filtered turn per frame
# (iteration 59) the dial's sound follows the dial: the game's clip "player use inverter" turns the dial in its first
# INV_SND_TURN s (played on as far as the dial has been turned, paused while it stands) and clicks over at INV_SND_CLICK
const INV_SND_PATH := "res://audio/player use inverter.ogg"
const INV_SND_TURN := 1.9
const INV_SND_CLICK := 1.94
# (iteration 71) the dial's lever is taken between the thumb and the index finger (hand shape "pinch"): the point between
# their tips (grip frame, real metres, right hand; x mirrored for the left) is on the lever, the fingertips come down onto
# it from above, and the line thumb tip -> index tip keeps the way it had when the hand took the dial
const INV_PINCH_AT := Vector3(-0.0313, 0.0630, -0.0743)      # (73) the middle between the "pinch" shape's thumb tip and index tip
const INV_PINCH_LINE := Vector3(0.0108, -0.0108, -0.0151)
const INV_PINCH_LIFT := 0.003
var inv_snd: AudioStreamPlayer = null
var inv_snd_still := 0.0
var inv_knob_f0 := Vector3.ZERO       # the hand's fingers' way across the dial when it took the dial
var inv_knob_a0 := 0.0                # the dial's turn then


# ---- the inverter (iteration 27): hold it in one hand and turn its dial with the other, as far as the game's own animation
# turns it. The shell in the chamber is flipped then (live <-> blank); nothing says which it is now.
func _inv_ready(par: Node3D) -> bool:
	if inv_dial != null and is_instance_valid(inv_dial) and inv_dial.get_parent() == par:
		return true
	var d := par.get_node_or_null("inverter dial") as MeshInstance3D
	if d == null or d.mesh == null:
		return false
	inv_dial = d
	inv_rest = d.rotation.y
	inv_angle = 0.0
	inv_hand = null
	inv_prev_r = Vector3.ZERO
	inv_click = 0.0
	inv_down = true
	return true

func _inv_reset() -> void:
	inv_knob_hand = null
	_inv_snd_stop()
	inv_dealer = false
	dealer_key = ""
	dealer_sp = {}
	if inv_dial != null and is_instance_valid(inv_dial) and not inv_dial.is_queued_for_deletion():
		var r := inv_dial.rotation
		r.y = inv_rest
		inv_dial.rotation = r
	inv_dial = null
	inv_hand = null
	inv_angle = 0.0
	inv_click = 0.0
	inv_prev_r = Vector3.ZERO
	inv_down = true

# (iteration 43) +1, or -1 when the dial's parent is mirrored (the inverter held the dealer's way in the hand his mesh is not
# of): a turn about the dial's own y then goes the other way round in the world, so the dial turned against the hand.
func _inv_sign() -> float:
	var p := inv_dial.get_parent() as Node3D
	return -1.0 if p != null and p.global_transform.basis.determinant() < 0.0 else 1.0

func _inv_apply() -> void:
	var r := inv_dial.rotation
	# (iteration 43) the dial turns exactly as far as the hand does (it used to show 2.65 x the hand's turn, so it did not
	# follow the hand); the last part of the game's turn is done at the end (_inv_finish)
	r.y = inv_rest + _inv_sign() * clampf(inv_angle, -INV_GO, INV_GO)
	inv_dial.rotation = r

# (iteration 87) The turn can be made with the grip or the trigger of the turning hand.
func _inv_squeeze(h2: Hand) -> bool:
	return h2.grip_sq or h2.trigger_down or h2.grip.get_float("trigger") > 0.6

# (iteration 87) How far the turning controller turned this frame about its own palm -> pinch axis, as turn of the dial (signed, with the gain).
func _inv_twist(h2: Hand, gb: Basis, axis: Vector3, par: Node3D) -> float:
	var al := INV_PINCH_AT
	if h2.side != "right":
		al.x = -al.x
	al = al.normalized()
	var rel := (inv_prev_b.inverse() * gb).get_rotation_quaternion()
	if rel.w < 0.0:
		rel = Quaternion(-rel.x, -rel.y, -rel.z, -rel.w)
	var phi := 2.0 * atan2(rel.x * al.x + rel.y * al.y + rel.z * al.z, rel.w)
	var kw: Vector3 = inv_dial.global_transform * inv_grab_loc
	var out := axis
	if (kw - par.global_transform * item_loc.get_center()).dot(axis) < 0.0:
		out = -axis
	return phi * (-out).dot(axis) * INV_GAIN                   # the shown hand turns about -out; the dial about the axis

# Where a point is around the dial's axis (the part of the way from the dial's pivot that is across the axis).
func _inv_radial(p: Vector3, pivot: Vector3, axis: Vector3) -> Vector3:
	var v := p - pivot
	return v - axis * v.dot(axis)

func _rit_inv_tick(hh: Hand, par: Node3D, delta: float) -> int:
	var ws := world_scale
	var ii = _ii()
	var rm = ii.get("roundManager") if ii != null else null
	var seq = rm.get("shellSpawner").get("sequenceArray") if rm != null else null
	if _in_mp_match():
		seq = ["?"]                                    # (iteration 51) multiplayer: the host flips the shell (this is only a stand-in)
	if not (seq is Array) or seq.is_empty() or not _inv_ready(par):
		return 2
	var h2: Hand = right_hand if hh == left_hand else left_hand
	var sq: bool = _inv_squeeze(h2)                       # (iteration 87) the grip OR the trigger
	var edge: bool = sq and not inv_down
	inv_down = sq
	var axis := ((inv_dial.get_parent() as Node3D).global_transform.basis * Vector3.UP).normalized()
	var pivot := inv_dial.global_position
	var reach := h2.grip.global_transform * (Vector3(0.0, 0.0, -0.05) * ws)
	var gb := h2.grip.global_transform.basis.orthonormalized()
	if inv_hand == null:
		if absf(inv_angle) > 0.0001:                       # let go too early: the dial springs back
			inv_angle = move_toward(inv_angle, 0.0, delta * 9.0)
			_inv_apply()
		if h2.was_active and not h2.holding:
			var bx := _node_world_aabb(inv_dial, true)
			if bx.size.x >= 0.0:
				var dd := _point_box_dist(reach, bx)
				if dd <= INV_GRAB_M * ws * 1.5:
					poke_boxes.append(bx)                  # frame it: it can be turned
				if edge and dd <= INV_GRAB_M * ws:
					inv_hand = h2
					h2.holding = true
					rit_hand2 = h2
					inv_prev_r = _inv_radial(reach, pivot, axis)
					inv_prev_b = gb
					# (iteration 41) the hand goes ONTO the dial (its middle), wherever within reach it squeezed: before, it kept the
					# gap it had when it squeezed, so with the smaller inverter it hung next to the dial instead of holding it
					inv_grab_loc = inv_dial.global_transform.affine_inverse() * bx.get_center()
					inv_snap_t = 0.0
					inv_da_f = 0.0
					inv_click = floorf(absf(inv_angle) / INV_CLICK)
					inv_knob_hand = h2
					var pl := INV_PINCH_LINE
					if h2.side != "right":
						pl.x = -pl.x
					var fw := gb * pl.normalized()             # (iteration 71) the pinch line (thumb -> index), as the hand held it
					inv_knob_f0 = (fw - axis * fw.dot(axis)).normalized()
					if inv_knob_f0.length() < 0.5:
						inv_knob_f0 = axis.cross(gb.x).normalized()
					inv_knob_a0 = inv_angle
					h2.grip.trigger_haptic_pulse("haptic", 0.0, 0.5, 0.08, 0.0)
					print("VRBoot: inverter dial taken with the ", h2.side, " hand")
		return 0
	# the dial is in the other hand: it follows the turn of that hand around the dial's axis (a sweep of the hand around the
	# dial, or a twist of the hand when it is right at the dial)
	var still: bool = h2.was_active and sq
	if still:
		inv_snap_t += delta
		var ks := smoothstep(0.0, 1.0, clampf(inv_snap_t / INV_SNAP_S, 0.0, 1.0))
		var kt := _inv_knob_xf(h2, par, axis)
		h2.visual.global_transform = h2.visual.global_transform.interpolate_with(kt, ks)   # (iteration 59) on the dial, turning with it
	if still:
		var rv := _inv_radial(reach, pivot, axis)
		# (iteration 87) the hand shown on the dial has its palm -> pinch axis on the dial's axis (_inv_knob_xf), so what turns the
		# dial is the real controller's turn about THAT axis of its own (a wrist twist, however the arm is held), not about the
		# dial's axis in the world (which a twist about the forearm only partly is). The sign: the shown hand turns about -out.
		var tw := _inv_twist(h2, gb, axis, par)
		var da := tw
		var sweep := 0.0
		var rl := rv.length() / ws
		var prl := inv_prev_r.length() / ws
		var wgt := smoothstep(0.0, 1.0, clampf((minf(rl, prl) - 0.015) / 0.015, 0.0, 1.0))
		if wgt > 0.0:
			sweep = wgt * inv_prev_r.signed_angle_to(rv, axis)
		if absf(sweep) > absf(da):
			da = sweep                                         # a sweep of the hand around the dial counts too, when it is the bigger turn
		da = clampf(da, -INV_DA_MAX, INV_DA_MAX)
		inv_da_f += (da - inv_da_f) * (1.0 - exp(-delta / INV_SMOOTH_S))
		da = inv_da_f
		inv_prev_r = rv
		inv_prev_b = gb
		var a_was := inv_angle
		inv_angle = clampf(inv_angle + da, -INV_GO, INV_GO)
		_inv_apply()
		_inv_snd_follow(absf(inv_angle) - absf(a_was), delta)
		var stp := floorf(absf(inv_angle) / INV_CLICK)
		if stp != inv_click:
			inv_click = stp
			h2.grip.trigger_haptic_pulse("haptic", 0.0, 0.3, 0.03, 0.0)       # a click of the dial
	if absf(inv_angle) >= INV_GO:
		return _inv_finish(hh, h2, par, seq)
	if not still:
		inv_da_f = 0.0
		inv_hand = null
		inv_knob_hand = null
		_inv_snd_pause()
		h2.holding = false
		if rit_hand2 == h2:
			rit_hand2 = null
		print("VRBoot: inverter dial let go (", snappedf(inv_angle, 0.01), " rad) - it springs back")
	return 0

func _inv_finish(hh: Hand, h2: Hand, par: Node3D, seq: Array) -> int:
	var ii = _ii()
	var r := inv_dial.rotation
	r.y = inv_rest + _inv_sign() * signf(inv_angle) * INV_FLIP
	inv_dial.rotation = r                                      # (the used inverter that falls has its dial turned right over)
	if not _titem_consume(par, "inverter", true):
		return 2
	if not _in_mp_match():
		seq[0] = "blank" if str(seq[0]) == "live" else "live"     # the game's own effect
	inv_knob_hand = null
	_inv_snd_stop()
	var snd := _inv_stream()
	if snd != null:
		_fx_play(snd, -2.0, INV_SND_CLICK)                    # (iteration 59) the click over; the turning was heard while you turned
	hh.grip.trigger_haptic_pulse("haptic", 0.0, 0.6, 0.12, 0.0)
	h2.grip.trigger_haptic_pulse("haptic", 0.0, 0.6, 0.12, 0.0)
	_titem_end(false, "inverted")
	get_tree().create_timer(1.2).timeout.connect(_perm_back)
	print("VRBoot: inverter turned - the shell in the chamber is flipped")
	return 1

# (iteration 59) the single-player clip (also in a match, where the game's item code does not have it)
func _inv_stream() -> AudioStream:
	var ii = _ii()
	var snd = ii.get("sound_use_inverter") if ii != null else null
	if snd is AudioStream:
		return snd
	if ResourceLoader.exists(INV_SND_PATH):
		return load(INV_SND_PATH) as AudioStream
	return null

# The sound goes on while the dial turns on, to the point of the clip that belongs to how far it is turned.
func _inv_snd_follow(d_abs: float, delta: float) -> void:
	var at := clampf(absf(inv_angle) / INV_GO, 0.0, 1.0) * INV_SND_TURN
	if d_abs > 0.004:
		inv_snd_still = 0.0
		if inv_snd == null or not is_instance_valid(inv_snd):
			inv_snd = _fx_play(_inv_stream(), -2.0, at)
			return
		if inv_snd.stream_paused:
			inv_snd.stream_paused = false
		if not inv_snd.playing:
			inv_snd.play(at)
		elif absf(inv_snd.get_playback_position() - at) > 0.15:
			inv_snd.seek(at)
	else:
		inv_snd_still += delta
		if inv_snd_still > 0.08 or (inv_snd != null and is_instance_valid(inv_snd) and inv_snd.get_playback_position() > at + 0.08):
			_inv_snd_pause()

func _inv_snd_pause() -> void:
	if inv_snd != null and is_instance_valid(inv_snd):
		inv_snd.stream_paused = true

func _inv_snd_stop() -> void:
	if inv_snd != null and is_instance_valid(inv_snd):
		inv_snd.queue_free()
	inv_snd = null

# Where the turning hand is: palm toward the dial (on the dial's outer side), fingers across it, turned as far as the dial.
func _inv_knob_xf(h2: Hand, par: Node3D, axis: Vector3) -> Transform3D:
	var ws := world_scale
	var kw: Vector3 = inv_dial.global_transform * inv_grab_loc
	var out := axis
	if (kw - par.global_transform * item_loc.get_center()).dot(axis) < 0.0:
		out = -axis
	var g: Vector3 = Basis(axis, inv_angle - inv_knob_a0) * inv_knob_f0
	g = (g - out * g.dot(out)).normalized()
	var k := INV_PINCH_AT
	var pl := INV_PINCH_LINE
	if h2.side != "right":
		k.x = -k.x
		pl.x = -pl.x
	# (iteration 71) hand frame: a = palm -> pinch point, p = thumb -> index; world: a goes down onto the lever, p keeps its way
	var a := k.normalized()
	var p := (pl - a * pl.dot(a)).normalized()
	var lb := Basis(a, p, a.cross(p))
	var wa := -out
	var wb := Basis(wa, g, wa.cross(g))
	var b := wb * lb.transposed()
	var bs := b * Basis.from_scale(Vector3.ONE * ws)
	return Transform3D(bs, kw + out * (INV_PINCH_LIFT * ws) - bs * k)
