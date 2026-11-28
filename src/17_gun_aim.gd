# Gun: pose, two-hand hold, nudge, aim, trigger, slow-motion boost
# (Part of the Buckshot Roulette VR mod. Chain position 17: this file extends 16_locomotion.gd; see src/README.md.)
extends "16_locomotion.gd"

const GUN_SUP_GRAB_M := 0.10                       # (iteration 37) the other hand this close (real metres) to the barrel axis (grip squeeze) holds the gun

const GUN_OFF_R_M := 0.07                          # (iteration 87) with second-hand grips made in the grip room: the hand this close (real metres) to one shows it and takes the gun
const GUN_SUP_MIN_M := 0.10                        # ...at least this far in front of the gun hand

const GUN_SUP_FAR_M := 0.30                        # (iteration 117) ...while the gun moves on its own (firm): this far
const GUN_SUP_GRACE_S := 0.25                       # (iteration 40) the holding hand may loosen its grip this long (real s) before it lets go

const GUN_SUP_PULL_M := 0.16                       # (iteration 40) ...or be pulled this far (real metres) off the spot where it holds the gun

const GUN_AIM_S := 0.35                            # the aim must be steady this long before the trigger fires

const GUN_SELF_DEG := 24.0                         # barrel this close to pointing at your head = "you"

const GUN_DEALER_YAW_DEG := 30.0                   # muzzle within this of straight ahead (sideways) = "dealer"

const GUN_DEALER_PITCH_DEG := 35.0                 # ...and within this up / down

# How the hand sits on the gun: the game's own grip. The game has a hand mesh for exactly this ("dealer hand_shotgun right", a
# child of the gun): the back of the hand on the right of the neck, the fingers under it, the thumb on top, the arm running back
# along the stock. The game's hand is about 1.4 times the size of a real one, so it is shrunk (0.72) around the neck and nudged a
# little so that the fingers do not sink into the wood. Columns = the hand mesh's X, Y, Z axes in model units, ORG = its origin.
# (The left hand is the mirror image: the gun is symmetric.)
const GUN_HAND_LIN := Basis(Vector3(0.14902, -0.67812, 0.19065), Vector3(0.37295, 0.24127, 0.56665), Vector3(-0.59758, -0.01853, 0.40119))

const GUN_HAND_ORG := Vector3(0.05247, -2.70904, -0.33464)

const GUN_MODEL_MUZZLE := Vector3(0.0, 6.6, 0.1)   # the muzzle end of the model

# model -> hand axes (model +Y barrel -> hand -Z forward, model +Z up -> hand +Y, model +X right -> hand +X); the room's gun uses it too
const GUN_TO_HAND := Basis(Vector3(1.0, 0.0, 0.0), Vector3(0.0, 0.0, -1.0), Vector3(0.0, 1.0, 0.0))

const GUN_SLIDE_MAX_Y := 6.0                       # aimed at yourself the hand may slide along the gun up to near the muzzle

const GUN_FACE_R_M := 0.16                         # (iteration 38) the barrel line passes this close to your mouth/face = you aim at yourself

const GUN_MUZZLE_FACE_M := 0.13                    # ...or the muzzle itself is this close to your mouth (in it, at the lips)

const GUN_SELF_GAP_M := 0.14                       # ...so that the muzzle stays this far (real metres) from your eyes

const GUN_SELF_FADE_DEG := 55.0                    # the grip starts to slide when the barrel is this close to pointing at your head

const GUN_SLIDE_RATE := 9.0                        # how fast the gun slides through the hand (per second)

# (iteration 92) The gun must never go through your head: besides the aim-at-yourself slide above, the barrel is held back by two spheres - one round
# the eyes (GUN_SELF_GAP_M, the face) and one round the back of the head - whatever the angle, and a barrel that would be inside one is pushed out
# at once (no sliding lag). The band is where the pull-back starts, just before the barrel touches.
const GUN_HEAD_BACK_M := 0.10                      # centre of the head's body: this far behind the eyes
const GUN_HEAD_BODY_R_M := 0.11                    # ...and its radius
const GUN_HEAD_BAND_M := 0.08

const GUN_FIRE_TS := 8.0                           # game speed while it plays the build-up to the shot (it waits about 2.75 s)

const GUN_CAL_RATE := 0.03                        # nudge mode: real metres per second at full stick

const GUN_HAND_HOLE := Vector3(-0.0066, 0.0038, -0.0171)    # where the neck passes through the hand, from the controller's grip point (real metres, right hand; x is mirrored for the left)

const GUN_FIRE_MAX_S := 2.0                        # real seconds after which the speed-up is dropped whatever happens

var gun_cal_by := false

var gun_sup_b := Basis.IDENTITY

var gun_sup_ref: Hand = null       # the hand that gun_sup_g was measured for

var gun_sup_g := Vector3.ZERO      # where that hand was, from the gun hand, in the gun hand's own frame when it took hold

var gun_sup_rel := Transform3D.IDENTITY   # the holding hand's look, in the gun's frame

var gun_sup_soft := false        # (iteration 115) latched when the shot began (no squeeze needed while the shot runs / the gun is carried down)
var gun_sup_loose := 0.0           # (iteration 40) how long (real s) the holding hand's grip has been open

var gun_sup_goff := Transform3D.IDENTITY   # (iteration 40) the holding hand's look relative to its controller when it took hold

var gun_sup_armed := {}            # (iteration 40) hand side -> its grip has been open since the gun was taken (a held squeeze may take hold)

var gun_pump_node: Node3D = null

var gun_pump_rel := Transform3D.IDENTITY
var gun_pump_rel0 := Transform3D.IDENTITY   # (iteration 91) where the hand was when it took the pump (the glide onto the grip starts here)
var gun_pump_k := 1.0                       # 0..1: how far the hand has glided onto its grip

var gun_muzzle := Vector3.ZERO

var boost_on := false               # Engine.time_scale is raised until the bang

var boost_ms := 0

# The shotgun follows the hand's pointing direction. The game's own model: the hand holds the wrist of the stock;
# aimed at yourself the hand slides along the gun toward the pump so that the muzzle stops short of your face
# (the real gun is about as long as your arm).
# (iteration 114) after the bang, when the pump has to be racked, an opened hand let go at once (0 s): the flinch of the shot loosened it. A short wait.
const GUN_SUP_QUICK_S := 0.15

func _gun_sup_drop() -> void:
	gun_pump_hand = null
	gun_pump_node = null
	gun_pump_n = 0
	if gun_sup_hand != null:
		gun_sup_hand.holding = false
		gun_sup_hand = null
	gun_sup_soft = false
	gun_sup_ref = null
	gun_sup_n = 0
	_gun_prev_clear()

# (iteration 37) The other hand takes hold of the gun in the hand: grip squeeze with the hand on the barrel (10 cm or more in
# front of the gun hand), at any time. The hand stays on the gun where it took hold; the gun follows the line between the hands.
# (The pump keeps its own grab: a hand at the pump racks it - that one is _pump_step.)
func _gun_pump_clone() -> Node3D:
	for n in _pump_nodes():
		for e in gun_pairs:
			var o: Node = e[0]
			if o == n or (n as Node).is_ancestor_of(o):
				return e[1] as Node3D
	return null

# (iteration 40) A squeezed hand at the pump is left to the pump (a held squeeze must not turn a rack into a hold).
func _gun_sup_near_pump(h2: Hand) -> bool:
	if _in_mp_match():
		return false                  # (iteration 93) the multiplayer gun has no hand-worked pump (the game racks it): a hand there takes the grip in the middle of the barrel (spot 1)
	var cl := _gun_pump_clone()
	if cl == null or not is_instance_valid(cl):
		return false
	var bx := _node_world_aabb(cl, true)
	if bx.size.x < 0.0:
		return false
	var reach := h2.grip.global_transform * (Vector3(0.0, 0.0, -0.05) * world_scale)
	return _point_box_dist(reach, bx) <= PUMP_GRAB_M * 1.5 * world_scale

# (iteration 87) Which second-hand grip (index in grips) a point is nearest to, within GUN_OFF_R_M x grow, or -1.
func _gun_off_near(reach: Vector3, grips: Array, grow := 1.0) -> int:
	if gun_prop == null or not is_instance_valid(gun_prop):
		return -1
	var best := -1
	var bd := GUN_OFF_R_M * grow * world_scale
	for i in grips.size():
		var d := reach.distance_to(gun_prop.global_transform * ((grips[i] as Dictionary)["reach"] as Vector3))
		if d <= bd:
			bd = d
			best = i
	return best

# The free hand near a second-hand grip shows it: the hand shape of the grip and its place on the gun, glided onto it (the hand is then
# fixed to the gun, not to the controller, like the holding hand).
func _gun_prev_clear() -> void:
	gun_prev_hand = null
	gun_prev_n = 0
	gun_prev_k = 0.0

func _gun_sup_update(hand: Hand, may_grab: bool, rdt: float = 0.0) -> void:
	if rit_hand != null and (gun_state == 1 or _gun_kept_now()) and not gun_pairs.is_empty() and gun_prop != null and is_instance_valid(gun_prop):
		if gun_pump_hand != rit_hand:
			var cl := _gun_pump_clone()
			if cl != null and is_instance_valid(cl):
				gun_pump_hand = rit_hand
				gun_pump_node = cl
				gun_pump_rel = cl.global_transform.affine_inverse() * rit_hand.visual.global_transform
				gun_pump_rel0 = gun_pump_rel
				gun_pump_k = 1.0
				gun_pump_n = 0
				# (iteration 91) the hand on the pump does not close into a plain fist: it takes the nearest of the second-hand grips made in the
				# grip tuner room (a gun without any keeps the fist) and glides onto it, still riding with the pump
				var gps := _gun2_grips(rit_hand.side)
				if not gps.is_empty():
					var rp := rit_hand.grip.global_transform * (Vector3(0.0, 0.0, -0.05) * world_scale)
					var gb := -1
					var gd := INF
					for gi2 in gps.size():
						var dd := rp.distance_to(gun_prop.global_transform * ((gps[gi2] as Dictionary)["reach"] as Vector3))
						if dd < gd:
							gd = dd
							gb = gi2
					if gb >= 0:
						gun_pump_n = int((gps[gb] as Dictionary)["n"])
						gun_pump_rel = cl.global_transform.affine_inverse() * (gun_prop.global_transform * ((gps[gb] as Dictionary)["rel"] as Transform3D))
						gun_pump_k = 0.0
		if gun_pump_hand == rit_hand and gun_pump_node != null and is_instance_valid(gun_pump_node):
			var prel := gun_pump_rel
			if gun_pump_k < 1.0:
				gun_pump_k = minf(gun_pump_k + rdt / 0.12, 1.0)
				prel = gun_pump_rel0.interpolate_with(gun_pump_rel, smoothstep(0.0, 1.0, gun_pump_k))
			rit_hand.visual.global_transform = gun_pump_node.global_transform * prel     # the hand sits on the pump
	else:
		gun_pump_hand = null
		gun_pump_node = null
		gun_pump_n = 0
	if gun_sup_hand != null:
		var sh := gun_sup_hand
		# (iteration 40) the holding hand stays on through the shot: a grip that loosens for a moment (the kick, the trigger
		# of the other hand) does not drop it; it lets go when the grip has been open GUN_SUP_GRACE_S, or the hand is pulled away
		# (when the pump has to be racked, opening the hand lets go at once, so that hand can go to the pump)
		gun_sup_loose = 0.0 if sh.grip_sq else gun_sup_loose + rdt
		var pulled := false
		# (iteration 114) from the moment the shot is chosen (2) and while you carry the gun to the table (4) the hand stays stuck to the gun: the gun
		# moves on its own then (the kick, the slide along its axis when aimed at yourself, the game's build-up), which pulled it off the hand
		var firm := (gun_state == 2 and not _gun_kept_now()) or gun_state == 4     # (kept after a blank: pulling the hand off to rack still lets go)
		if gun_prop != null and is_instance_valid(gun_prop):
			var held_at: Vector3 = (gun_prop.global_transform * gun_sup_rel).origin
			# (117) while firm the hand may be further off its controller, but not without end (116's latch stretched it 64 cm)
			pulled = (sh.grip.global_transform * gun_sup_goff).origin.distance_to(held_at) > (GUN_SUP_FAR_M if firm else GUN_SUP_PULL_M) * world_scale
		if not sh.was_active or gun_sup_loose > (GUN_SUP_QUICK_S if (gun_need_rack or (_gun_kept_now() and not gun_rack_early)) else GUN_SUP_GRACE_S) or pulled or gun_prop == null or not is_instance_valid(gun_prop) \
				or gun_pairs.is_empty() or gun_cal_on:
			print("VRBoot: ", sh.side, " hand let go of the gun", " (pulled away)" if pulled else "")
			_gun_sup_drop()
		gun_sup_down[sh.side] = sh.grip_sq
		if gun_sup_hand != null:
			return
	var h2: Hand = right_hand if hand == left_hand else left_hand
	# (iteration 115) The video of 2026-11-22: the other hand was AT the gun through the shot but had never taken hold (no "holds the gun too" in the
	# log: the squeeze was not at one of the gun's second-hand grips), so nothing kept it there and it floated off with the real hand. Now, while the
	# shot builds up (2, before the bang), a hand at the gun is stuck to it without a squeeze and stays until the gun is put down.
	if gun_state == 2 and not gun_banged and h2.was_active and h2.grip_sq and not h2.holding and rit == "" and rit_hand == null and not gun_pairs.is_empty() \
			and gun_prop != null and is_instance_valid(gun_prop):
		_gun_sup_latch(hand, h2)
		if gun_sup_hand != null:
			return
	var sq: bool = h2.grip_sq
	var edge: bool = sq and not bool(gun_sup_down.get(h2.side, false))
	gun_sup_down[h2.side] = sq
	# (iteration 40) a hand that is already squeezed takes hold too once it comes onto the barrel (no new squeeze needed),
	# except right after the gun was taken (gun_sup_down was set then, so a squeeze that was already on waits for a new one)
	if sq and not edge and bool(gun_sup_armed.get(h2.side, false)) and not _gun_sup_near_pump(h2):
		edge = true
	if not sq:
		gun_sup_armed[h2.side] = true
		gun_sup_miss_logged[h2.side] = false
	var grips := _gun2_grips(h2.side)
	var gi := -1
	# (iteration 121) only while the grip is held: the free hand used to glide onto a grip of the gun whenever it came near it, unasked
	if sq and not grips.is_empty() and may_grab and not h2.holding and h2.was_active and rit == "" and rit_hand == null \
			and gun_prop != null and is_instance_valid(gun_prop) and not _gun_sup_near_pump(h2):
		var rch := h2.grip.global_transform * (Vector3(0.0, 0.0, -0.05) * world_scale)
		gi = _gun_grip_pick(rch, grips, h2)
	if gi >= 0:
		var gr: Dictionary = grips[gi]
		if gun_prev_hand != h2 or gun_prev_n != int(gr["n"]):
			h2.grip.trigger_haptic_pulse("haptic", 0.0, 0.25, 0.04, 0.0)          # a buzz when the hand comes onto a grip
			print("VRBoot: the ", h2.side, " hand shows second-hand grip ", int(gr["n"]))
			gun_prev_hand = h2
			gun_prev_n = int(gr["n"])
			gun_prev_k = 0.0
		gun_prev_k = minf(gun_prev_k + rdt / 0.12, 1.0)
		var src := h2.grip.global_transform * Transform3D(Basis.from_scale(Vector3.ONE * world_scale), Vector3.ZERO)
		var dst: Transform3D = gun_prop.global_transform * (gr["rel"] as Transform3D)
		h2.visual.global_transform = src.interpolate_with(dst, smoothstep(0.0, 1.0, gun_prev_k))
	elif gun_prev_hand == h2:
		_gun_prev_clear()
	if not may_grab or not edge or not h2.was_active or h2.holding or rit != "" or rit_hand != null or gun_pairs.is_empty() \
			or gun_prop == null or not is_instance_valid(gun_prop):
		return
	var ws := world_scale
	var reach := h2.grip.global_transform * (Vector3(0.0, 0.0, -0.05) * ws)
	var from: Vector3 = hand.grip.global_position
	var tip: Vector3 = gun_muzzle
	var cut_y := _gun_cut_y()
	if cut_y < INF:
		tip = gun_prop.global_transform * Vector3(GUN_MODEL_MUZZLE.x, cut_y, GUN_MODEL_MUZZLE.z)     # (iteration 107) sawn off: the barrel ends at the cut
	var axis: Vector3 = tip - from
	if axis.length() < 0.05:
		return
	var an := axis.normalized()
	if grips.is_empty():
		var p0 := from + an * (GUN_SUP_MIN_M * ws)
		if (reach - from).dot(an) < GUN_SUP_MIN_M * ws:
			return
		var on_axis: Vector3 = Geometry3D.get_closest_point_to_segment(reach, p0, tip)
		if reach.distance_to(on_axis) > GUN_SUP_GRAB_M * ws:
			return
	elif gi < 0:
		# (115) said in the log: a squeeze at the gun that was not at a grip (so the hand does not hold it)
		var nb := INF
		for g2 in grips:
			nb = minf(nb, reach.distance_to(gun_prop.global_transform * ((g2 as Dictionary)["reach"] as Vector3)))
		if not bool(gun_sup_miss_logged.get(h2.side, false)):         # (122) once per squeeze (121 printed it every frame while held)
			gun_sup_miss_logged[h2.side] = true
			print("VRBoot: the ", h2.side, " hand squeezed at the gun but not at a second-hand grip (nearest ", snappedf(nb / ws * 100.0, 0.1), " cm, needs ", snappedf(GUN_OFF_R_M * 100.0, 0.1), ")")
		return                                           # (iteration 87) the gun has second-hand grips: the hand takes it only at one
	gun_sup_hand = h2
	gun_sup_ref = null
	gun_sup_w = 0.0
	gun_sup_loose = 0.0
	if gi >= 0:
		gun_sup_n = int((grips[gi] as Dictionary)["n"])
		gun_sup_rel = (grips[gi] as Dictionary)["rel"]                      # the hand sits on the gun the way the grip says
		gun_sup_goff = h2.grip.global_transform.affine_inverse() * (gun_prop.global_transform * gun_sup_rel)
		_gun_prev_clear()
	else:
		gun_sup_n = 0
		gun_sup_goff = h2.grip.global_transform.affine_inverse() * h2.visual.global_transform
		gun_sup_rel = gun_prop.global_transform.affine_inverse() * h2.visual.global_transform
	h2.holding = true
	gun_sup_in_from = h2.grip.global_transform.affine_inverse() * h2.visual.global_transform   # (121) it glides onto the gun from where it is drawn
	gun_sup_in_k = 0.0
	h2.grip.trigger_haptic_pulse("haptic", 0.0, 0.5, 0.08, 0.0)
	print("VRBoot: the ", h2.side, " hand holds the gun too (", snappedf(reach.distance_to(from) / ws, 0.01), " m from the gun hand", ", grip %d" % gun_sup_n if gun_sup_n > 0 else ", no grip", ")")

const GUN_LATCH_M := 0.12          # (iteration 115) a hand this close (real m) to the line of the gun when the shot begins is stuck to it
const GUN_LATCH_GROW := 1.6         # ...or this many times the usual reach of a second-hand grip

func _gun_sup_latch(hand: Hand, h2: Hand) -> void:
	var ws := world_scale
	var reach := h2.grip.global_transform * (Vector3(0.0, 0.0, -0.05) * ws)
	var grips := _gun2_grips(h2.side)
	var gi := -1
	if gun_prev_hand == h2:
		for i in grips.size():
			if int((grips[i] as Dictionary)["n"]) == gun_prev_n:
				gi = i
	if gi < 0 and not grips.is_empty():
		gi = _gun_off_near(reach, grips, GUN_LATCH_GROW)
	var dist := INF
	if gi < 0:
		var on := Geometry3D.get_closest_point_to_segment(reach, hand.grip.global_position, gun_muzzle)
		dist = reach.distance_to(on)
		if dist > GUN_LATCH_M * ws:
			return
	gun_sup_hand = h2
	gun_sup_soft = true
	gun_sup_ref = null
	gun_sup_w = 0.0
	gun_sup_loose = 0.0
	if gi >= 0:
		gun_sup_n = int((grips[gi] as Dictionary)["n"])
		gun_sup_rel = (grips[gi] as Dictionary)["rel"]
	else:
		gun_sup_n = 0
		gun_sup_rel = gun_prop.global_transform.affine_inverse() * h2.visual.global_transform     # where it is now
	gun_sup_goff = h2.grip.global_transform.affine_inverse() * (gun_prop.global_transform * gun_sup_rel)
	_gun_prev_clear()
	h2.holding = true
	gun_sup_in_from = h2.grip.global_transform.affine_inverse() * h2.visual.global_transform   # (121) it glides onto the gun from where it is drawn
	gun_sup_in_k = 0.0
	h2.grip.trigger_haptic_pulse("haptic", 0.0, 0.4, 0.06, 0.0)
	print("VRBoot: the ", h2.side, " hand is at the gun with its grip held as the shot begins: it holds the gun (", "grip %d" % gun_sup_n if gi >= 0 else "%.1f cm from the barrel" % (dist / ws * 100.0), ")")

# (iteration 116) Which second-hand grip the free hand shows / takes. The video of 2026-11-22: the hand was shown on a barrel grip, the squeeze took
# the grip by the receiver (hand4, 9 cm from the gun hand) because the real controller was nearest to that one at that moment, so the hand jumped off
# the barrel to an open hand beside the gun. Now the grip that is shown is kept while the hand stays within GUN_PREV_KEEP x its reach, unless the
# hand is right at another grip (half the reach); the squeeze takes the grip that is shown.
const GUN_PREV_KEEP := 2.0

func _gun_grip_pick(rch: Vector3, grips: Array, h2: Hand) -> int:
	var r := GUN_OFF_R_M * world_scale
	var keep := -1
	if gun_prev_hand == h2:
		for i in grips.size():
			if int((grips[i] as Dictionary)["n"]) == gun_prev_n:
				keep = i
	var near := _gun_off_near(rch, grips, 1.0)
	if keep >= 0 and rch.distance_to(gun_prop.global_transform * ((grips[keep] as Dictionary)["reach"] as Vector3)) <= r * GUN_PREV_KEEP:
		if near < 0 or near == keep or rch.distance_to(gun_prop.global_transform * ((grips[near] as Dictionary)["reach"] as Vector3)) > r * 0.5:
			return keep
	return near if near >= 0 else _gun_off_near(rch, grips, 1.3 if gun_prev_hand == h2 else 1.0)

# (iteration 92) How far the muzzle may stand in front of the hand (world units) before the barrel goes into the head: [reach, hard]. reach is INF when the
# line of the barrel misses the head by more than the band; hard = the barrel line really crosses a sphere (so the muzzle must not be beyond the limit now).
func _gun_head_limit(hp: Vector3, dir: Vector3) -> Array:
	var ws := world_scale
	var cb: Basis = xr_cam.global_transform.basis.orthonormalized()
	var cam := xr_cam.global_position
	var full := (GUN_MODEL_MUZZLE.y - GUN_MODEL_GRIP.y) * gun_k
	var best := INF
	var hard := false
	var spheres := [[cam, GUN_SELF_GAP_M * ws], [cam + cb.z * (GUN_HEAD_BACK_M * ws), GUN_HEAD_BODY_R_M * ws]]
	for sp in spheres:
		var tc: Vector3 = (sp[0] as Vector3) - hp
		var r: float = sp[1]
		var t := tc.dot(dir)
		if t <= 0.0:
			continue
		var h := (tc - dir * t).length()
		var band := GUN_HEAD_BAND_M * ws
		if h >= r + band:
			continue
		var lim := t - sqrt(maxf(r * r - h * h, 0.0))
		if h > r:
			lim = lerpf(full, lim, smoothstep(r + band, r, h))
		else:
			hard = true
		best = minf(best, lim)
	return [best, hard]

# (iteration 121) recoil: [muzzle up deg, to the side deg, back metres, peak time s]
const GUN_KICK_1H := [16.0, 4.0, 0.06, 0.055]
const GUN_KICK_2H := [5.0, 1.2, 0.025, 0.04]
var gun_kick: Array = [0.0, 0.0, 0.0, 0.05]
var gun_kick_t := -1.0                       # seconds since the kick began (-1: none)
var gun_kick_side := 1.0
const GUN_SUP_IN_S := 0.12                   # (iteration 121) the second hand glides onto the gun after the squeeze in this long
var gun_sup_in_from := Transform3D.IDENTITY
var gun_sup_in_k := 1.0
var gun_sup_miss_logged := {}              # (iteration 122) side -> the missed squeeze was logged
var gun_lock_on := false                     # (iteration 120) the gun's angle in the hand is kept (trigger to put-down)
var gun_lock_rel := Basis.IDENTITY           # ...this one, against the controller's aim
var gun_lock_k := 0.0                        # 1 while kept, then fades out if the gun is held on
var gun_last_rel := Basis.IDENTITY          # the angle the gun was shown at on the last frame, against the controller's aim
var gun_last_ok := false

func _gun_pose(hh: Hand, delta: float) -> void:
	var src: XRController3D = hh.aim if hh.aim.get_has_tracking_data() else hh.grip
	var b: Basis = src.global_transform.basis.orthonormalized()
	var src_b := b
	# (iteration 37) Two hands: the other hand - on the pump or holding the barrel anywhere (see _gun_sup_update) - keeps the point it
	# holds on the line from the gun hand to it, whatever it is: the gun turns the least that does it (the roll stays the gun hand's).
	var sup: Hand = rit_hand if (rit_hand != null and rit_hand != hh) else gun_sup_hand
	if (gun_state == 1 or gun_state == 2) and sup != null and sup != hh and sup.was_active and not gun_pairs.is_empty() and not (gun_sup_soft and sup == gun_sup_hand):   # (115) a latched hand only rides along
		var sv: Vector3 = sup.grip.global_position - hh.grip.global_position
		if sup != gun_sup_ref:
			gun_sup_ref = sup
			gun_sup_g = b.inverse() * sv                  # at this moment the gun is exactly where the gun hand has it: no jump
			gun_sup_w = 0.0
		var cur: Vector3 = b * gun_sup_g
		if sv.length() > 0.08 * world_scale and cur.length() > 0.001 and cur.normalized().angle_to(sv.normalized()) < deg_to_rad(80.0):
			gun_sup_b = (Basis(Quaternion(cur.normalized(), sv.normalized())) * b).orthonormalized()
			gun_sup_ok = true
			gun_sup_w = minf(gun_sup_w + delta * 8.0, 1.0)
		else:
			gun_sup_w = maxf(gun_sup_w - delta * 6.0, 0.0)
	else:
		gun_sup_ref = null
		gun_sup_w = maxf(gun_sup_w - delta * 6.0, 0.0)
	if gun_sup_w > 0.0 and gun_sup_ok:
		b = Basis(Quaternion(b).slerp(Quaternion(gun_sup_b), gun_sup_w)).orthonormalized()
	# (iteration 77) the grip made in the grip tuner room: the gun is turned in the hand's frame and the hand is the room's hand (below)
	var gtune: Array = [] if gun_pairs.is_empty() else _gun_tune_pose(hh)
	if not gtune.is_empty():
		var gb0: Basis = hh.grip.global_transform.basis.orthonormalized()
		b = (gb0 * ((gtune[2] as Basis) * (gtune[1] as Basis)) * gb0.inverse() * b).orthonormalized()      # (83) the whole hand + gun turn, then the gun's turn in the hand
	# (iteration 120) From the trigger to the put-down the gun keeps the angle it had in the hand at the trigger. The log of 2026-11-22 11:28: the
	# left hand steered the gun (two-hand aim 0.95) until the trigger dropped it (the trigger resets the pump, and with it the hand on the pump), and
	# the gun snapped 12 deg / 4.6 cm to the side in one frame, for the whole shot. Now the second hand can come, go or be latched without moving it.
	if gun_state == 2 or gun_state == 4:
		if not gun_lock_on:
			gun_lock_on = true
			gun_lock_rel = gun_last_rel if gun_last_ok else src_b.inverse() * b      # the angle shown on the frame before (no step at all)
			print("VRBoot: shotgun angle in the hand kept for the shot (two-hand aim was ", snappedf(gun_sup_w, 0.01), ")")
		b = (src_b * gun_lock_rel).orthonormalized()
		gun_lock_k = 1.0
	else:
		gun_lock_on = false
		if gun_lock_k > 0.0:                          # taken again after the shot: back to the hand's own aim, gently
			gun_lock_k = maxf(gun_lock_k - delta / 0.25, 0.0)
			b = Basis(Quaternion(b).slerp(Quaternion((src_b * gun_lock_rel).orthonormalized()), smoothstep(0.0, 1.0, gun_lock_k))).orthonormalized()
	gun_last_rel = (src_b.inverse() * b).orthonormalized()
	gun_last_ok = true
	var aimed := b
	# (iteration 121) The recoil of a live shell (a blank has none): gun_recoil = 1 (set at the bang) starts it. The muzzle jumps up, a little to one side,
	# and the gun is pushed back into the hand, then settles: a fast rise and a damped return (f = x * e^(1 - x), x = t / peak time, 1 at the peak).
	# One hand: hard (GUN_KICK_1H). Two hands (a second hand on the gun, barrel / pump / latched): tighter, smaller and quicker (GUN_KICK_2H).
	# (107's 14 deg kick, off with two hands, is replaced.)
	if gun_recoil > 0.0:
		var two := gun_sup_hand != null or (rit_hand != null and rit_hand != hh)
		gun_kick = (GUN_KICK_2H if two else GUN_KICK_1H).duplicate()
		gun_kick_side = -1.0 if randf() < 0.5 else 1.0
		gun_kick_t = 0.0
		gun_recoil = 0.0
		print("VRBoot: shotgun recoil (", "two hands" if two else "one hand", ")")
	var kick_back := 0.0
	if gun_kick_t >= 0.0:
		gun_kick_t += delta
		var x: float = gun_kick_t / float(gun_kick[3])
		var f := x * exp(1.0 - x)
		if gun_kick_t > float(gun_kick[3]) * 9.0:
			gun_kick_t = -1.0
			f = 0.0
		b = Basis(b.x.normalized(), deg_to_rad(float(gun_kick[0])) * f) * b                   # muzzle up
		b = Basis(b.y.normalized(), deg_to_rad(float(gun_kick[1])) * f * gun_kick_side) * b   # and a little to the side
		kick_back = float(gun_kick[2]) * f
	gun_dir_cache = -aimed.z
	var hp := hh.grip.global_position
	if gun_pairs.is_empty():
		# fallback model of our own (metres, scaled by the world size)
		gun_prop.global_transform = Transform3D(b.scaled(Vector3.ONE * world_scale), hp)
		gun_muzzle = gun_prop.global_transform * Vector3(0.0, 0.035, -0.56)
		return
	var ws := world_scale
	# the game's fist closes a little ahead of the controller's grip point: the stock goes there
	var sgn := -1.0 if hh.side == "left" else 1.0
	var hole := Vector3((GUN_HAND_HOLE.x + gun_cal.x) * sgn, GUN_HAND_HOLE.y + gun_cal.y, GUN_HAND_HOLE.z + gun_cal.z)
	if not gtune.is_empty():
		hole = (gtune[0] as Vector3) + Vector3(gun_cal.x * sgn, gun_cal.y, gun_cal.z)
	hp = hh.grip.global_transform * (hole * ws)
	if kick_back > 0.0:
		hp += aimed.z.normalized() * (kick_back * ws)       # (121) pushed back into the hand
	var to_head := xr_cam.global_position - hp
	var d := to_head.length()
	var want := 0.0
	if d > 0.05 and d < 1.2 * ws:
		want = clampf(inverse_lerp(deg_to_rad(GUN_SELF_FADE_DEG), deg_to_rad(GUN_SELF_DEG), gun_dir_cache.angle_to(to_head)), 0.0, 1.0)
	if _gun_face_aim(hp, gun_dir_cache, false):
		want = 1.0                                       # (iteration 38) the barrel line runs through the mouth: slide the gun short of the face
	var target := GUN_MODEL_GRIP.y
	if want > 0.0:
		var reach := maxf(d - GUN_SELF_GAP_M * ws, 0.5)          # how far the muzzle may stand in front of the hand
		var gy_self := clampf(GUN_MODEL_MUZZLE.y - reach / gun_k, GUN_MODEL_GRIP.y, GUN_SLIDE_MAX_Y)
		target = lerpf(GUN_MODEL_GRIP.y, gy_self, want)
	# (iteration 92) the barrel is held back from the head whatever the angle (see _gun_head_limit); inside a sphere it is pushed out at once
	var hl := _gun_head_limit(hp, gun_dir_cache)
	var gy_head := -INF
	if float(hl[0]) < INF:
		gy_head = clampf(GUN_MODEL_MUZZLE.y - float(hl[0]) / gun_k, GUN_MODEL_GRIP.y, GUN_SLIDE_MAX_Y)
		target = maxf(target, gy_head)
	gun_gy = target if delta <= 0.0 else lerpf(gun_gy, target, clampf(1.0 - exp(-GUN_SLIDE_RATE * delta), 0.0, 1.0))
	if bool(hl[1]):
		gun_gy = maxf(gun_gy, gy_head)
	# model +Y (barrel) -> hand -Z (forward), model +Z (up) -> hand +Y, model +X (right) -> hand +X
	var mb: Basis = b * (GUN_TO_HAND * gun_k)
	var grip := Vector3(GUN_MODEL_GRIP.x, gun_gy, GUN_MODEL_GRIP.z)
	gun_prop.global_transform = Transform3D(mb, hp - mb * grip)
	if gun_put_t > GUN_PUT_DELAY_S:
		# after the shot: glide into the game's own gun (wherever its animation has it right now)
		var w := clampf((gun_put_t - GUN_PUT_DELAY_S) / GUN_PUT_S, 0.0, 1.0)
		w = w * w * (3.0 - 2.0 * w)
		var tgt := gun_main.global_transform
		var qb := Basis(Quaternion(mb.orthonormalized()).slerp(Quaternion(tgt.basis.orthonormalized()), w)) * gun_k
		gun_prop.global_transform = Transform3D(qb, gun_prop.global_transform.origin.lerp(tgt.origin, w))
	gun_muzzle = gun_prop.global_transform * GUN_MODEL_MUZZLE
	if not gtune.is_empty():
		# (77) the room's hand holds the gun the way the room showed it: the hand is fixed to the gun like the game's gun hand is
		var kk := gun_k / maxf(ws, 0.0001)
		var pb: Basis = (gtune[1] as Basis) * GUN_TO_HAND * kk
		var pt := Transform3D(pb, (gtune[3] as Vector3) - pb * GUN_MODEL_GRIP)           # (83) the hand sits on the gun as before the whole turn (gtune[3]); the gun is then moved and turned with it
		hh.visual.global_transform = gun_prop.global_transform * pt.affine_inverse()
	elif hh.poses.has("gun") or not _in_mp_match():
		_gun_hand_follow(hh, ws)                       # (iteration 51: without the game's gun hand - multiplayer - the fist stays on the controller)
	if gun_sup_hand != null and is_instance_valid(gun_sup_hand.visual):
		var sup_at: Transform3D = gun_prop.global_transform * gun_sup_rel                     # the holding hand sits on the gun
		if gun_sup_in_k < 1.0:
			gun_sup_in_k = minf(gun_sup_in_k + delta / GUN_SUP_IN_S, 1.0)              # (121) gliding onto it after the squeeze
			sup_at = (gun_sup_hand.grip.global_transform * gun_sup_in_from).interpolate_with(sup_at, smoothstep(0.0, 1.0, gun_sup_in_k))
		gun_sup_hand.visual.global_transform = sup_at
	# the parts of the game's gun (the pump slides, the muzzle flash model flashes) follow their originals
	# (iteration 92) between the trigger and the bang the game's own animations (the pick-up, "player shoot dealer / self") work the pump and the
	# other moving parts of ITS gun; the copy in your hands used to follow them, so the gun slid away from the hand on the barrel. Now its parts stay
	# as they were until the bang (visibility still follows).
	var frozen := gun_state == 2 and not gun_banged
	var inv := gun_main.global_transform.affine_inverse()
	# (iteration 118, undone in 124) the game's movement of the gun body since the copy was made: only measured (the shot trace prints it)
	var undo := Transform3D.IDENTITY
	gun_body_off = 0.0
	if gun_body_i >= 0 and gun_body_i < gun_pairs.size() and not _in_mp_match():
		var bo: MeshInstance3D = gun_pairs[gun_body_i][0]
		if is_instance_valid(bo):
			var moved: Transform3D = (inv * bo.global_transform) * gun_body_rest.affine_inverse()
			# (iteration 124) only measured now, no longer undone: the "rest" was taken when the copy was made, and a gun taken while the game's own gun was
			# still settling on the table (after its put-down) had its body 3 cm off then: the whole copy was then drawn 3 cm off the hand that holds it
			# (the user's screenshot, the 12:41 run: "body moved 3 cm" on every line). 119 showed that the game does not move the body in a shot (0-0.2 cm).
			gun_body_off = moved.origin.length() * gun_k / maxf(world_scale, 0.0001) * 100.0   # cm, real
	for e in gun_pairs:
		var o: MeshInstance3D = e[0]
		var c: MeshInstance3D = e[1]
		if not is_instance_valid(o) or not is_instance_valid(c):
			continue
		if not frozen:
			c.transform = undo * (inv * o.global_transform)
		c.visible = _gun_part_vis(o)

# Nudge mode (click the stick of the hand that holds the shotgun): the gun - and the hand fixed to it - moves in your hand
# until it feels right. Stick of the gun hand: sideways / up-down. Stick of the other hand: in / out (along the barrel).
# B / Y of the other hand: back to the standard place. Click again: saved. Nothing can fire meanwhile.
func _gun_cal_toggle() -> void:
	if gun_cal_on:
		_gun_cal_end()
		return
	gun_cal_on = true
	gun_cal_by = false
	if gun_hand != null:
		gun_hand.grip.trigger_haptic_pulse("haptic", 0.0, 0.5, 0.08, 0.0)
	print("VRBoot: gun hand nudge mode on (now ", gun_cal, ")")

func _gun_cal_end() -> void:
	if not gun_cal_on:
		return
	gun_cal_on = false
	_save_settings()
	print("VRBoot: gun hand nudge saved: ", gun_cal)

func _gun_cal_tick(hand: Hand, dt: float) -> void:
	var other: Hand = left_hand if hand == right_hand else right_hand
	var s := hand.grip.get_vector2("primary")
	var s2 := Vector2.ZERO
	if other.was_active:
		s2 = other.grip.get_vector2("primary")
	if s.length() < 0.2:
		s = Vector2.ZERO
	if absf(s2.y) < 0.2:
		s2.y = 0.0
	var sgn := -1.0 if hand.side == "left" else 1.0
	gun_cal.x = clampf(gun_cal.x + s.x * GUN_CAL_RATE * dt * sgn, -GUN_CAL_MAX, GUN_CAL_MAX)
	gun_cal.y = clampf(gun_cal.y + s.y * GUN_CAL_RATE * dt, -GUN_CAL_MAX, GUN_CAL_MAX)
	gun_cal.z = clampf(gun_cal.z - s2.y * GUN_CAL_RATE * dt, -GUN_CAL_MAX, GUN_CAL_MAX)
	var by := other.was_active and other.grip.is_button_pressed("by_button")
	if by and not gun_cal_by:
		gun_cal = Vector3.ZERO
		hand.grip.trigger_haptic_pulse("haptic", 0.0, 0.5, 0.08, 0.0)
	gun_cal_by = by
	var cb: Basis = xr_cam.global_transform.basis.orthonormalized()
	var at: Vector3 = xr_cam.global_position - cb.z * (0.55 * world_scale) - cb.y * (0.16 * world_scale)
	_hint_show("MOVE THE GUN IN YOUR HAND\nSTICK: SIDE / UP   OTHER STICK: IN / OUT\nB / Y: RESET   CLICK: SAVE", at, true)

# The hand is fixed to the gun's neck, not to the controller: it moves, turns and kicks with the gun, and when the gun
# slides away from you while you point it at yourself the hand goes with it (nothing glides through the fist).
func _gun_hand_follow(hh: Hand, _ws: float) -> void:
	var lin := GUN_HAND_LIN
	var org := GUN_HAND_ORG
	if hh.side == "left":
		# the mirror image (x -> -x before and after; the hand mesh itself is mirrored in _ensure_gun_pose)
		lin = Basis(Vector3(lin.x.x, -lin.x.y, -lin.x.z), Vector3(-lin.y.x, lin.y.y, lin.y.z), Vector3(-lin.z.x, lin.z.y, lin.z.z))
		org = Vector3(-org.x, org.y, org.z)
	hh.visual.global_transform = gun_prop.global_transform * Transform3D(lin, org)

# The game's own gun hand (a mesh inside the game's gun node: borrowed at run time, nothing is copied) as one more shape of
# this hand. Its units are the gun model's, so it sits on the gun's transform (see _gun_hand_follow).
func _ensure_gun_pose(hh: Hand) -> void:
	if hh.poses.has("gun") or gun_main == null or not is_instance_valid(gun_main):
		return
	var src := gun_main.find_child("dealer hand_shotgun right", true, false) as MeshInstance3D
	if src == null or src.mesh == null:
		return
	var mesh: Mesh = src.mesh
	var mi := MeshInstance3D.new()
	mi.name = "VRBootGunHand_" + hh.side
	mi.mesh = mesh
	if hh.side == "left":
		mi.transform = Transform3D(Basis.from_scale(Vector3(-1.0, 1.0, 1.0)), Vector3.ZERO)
	var mat := _make_hand_material(mesh.surface_get_material(0))
	for i in mesh.get_surface_count():
		mi.set_surface_override_material(i, mat)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	hh.visual.add_child(mi)
	hh.poses["gun"] = mi
	print("VRBoot: the game's gun hand is the ", hh.side, " hand's grip shape")


# ------------------------------------------------------------------ the item box by hand
# The game hands out an item when its "briefcase intake" is clicked (ItemManager.GrabItem) and puts it into a slot of the
# table when a slot is clicked (PlaceDownItem). By hand: squeeze the grip with a hand inside the box to take an item, carry
# it, and let go over the table: it goes into the free slot nearest to it. Both steps are the game's own functions.

# The game waits about 2.75 s (timers) between "shoot at the dealer/yourself" and the bang. Its timers and animations
# follow Engine.time_scale, so we run the game faster until the speaker plays, then back to normal.
func _gun_boost_start() -> void:
	if boost_on or not is_equal_approx(Engine.time_scale, 1.0):
		return
	boost_on = true
	boost_ms = Time.get_ticks_msec()
	_game_ts_stop()
	Engine.time_scale = GUN_FIRE_TS
	print("VRBoot: shotgun - the game's build-up to the shot runs x", GUN_FIRE_TS, " faster")

func _gun_boost_end(why: String) -> void:
	if not boost_on:
		return
	boost_on = false
	if is_equal_approx(Engine.time_scale, GUN_FIRE_TS):
		Engine.time_scale = 1.0           # (if the game has set its own slow motion meanwhile we leave that alone)
	print("VRBoot: shotgun - normal game speed again (", why, ", ", Time.get_ticks_msec() - boost_ms, " ms real)")

func _gun_boost_watch() -> void:
	if not boost_on:
		return
	if Time.get_ticks_msec() - boost_ms > int(GUN_FIRE_MAX_S * 1000.0):
		_gun_boost_end("timeout")
	elif gun_state != 2 or not _in_main_scene():
		_gun_boost_end("state changed")

# (iteration 38) Aimed at your face, measured at the mouth: the line of the barrel passes within GUN_FACE_R_M of it. The old test (angle to
# the eyes, hand >= 12 cm away) failed when the gun was held close or low: the angle grows as the muzzle comes nearer.
func _gun_face_aim(hp: Vector3, dir: Vector3, muzzle_too: bool, loose := 1.0) -> bool:
	var ws := world_scale
	var mp := _mouth_point()
	var to := mp - hp
	var d := to.length()
	if d < 0.02 * ws or d > 1.25 * ws:
		return false
	var t := to.dot(dir)
	if t > 0.0 and (to - dir * t).length() <= GUN_FACE_R_M * ws * loose:
		return true
	return muzzle_too and gun_muzzle.distance_to(mp) <= GUN_MUZZLE_FACE_M * ws * loose and dir.dot(to / d) > 0.3

func _gun_aim_update(hh: Hand, delta: float) -> void:
	var ws := world_scale
	var dir: Vector3 = gun_dir_cache
	var head := xr_cam.global_position
	var to_head := head - hh.grip.global_position
	var cand := ""
	# "you": the barrel line runs through your head and the hand is held out at about the gun's length from it
	if to_head.length() > 0.12 * ws and to_head.length() < 1.1 * ws and dir.angle_to(to_head) < deg_to_rad(GUN_SELF_DEG):
		cand = "self"
	elif _gun_face_aim(hh.grip.global_position, dir, true, 1.5 if gun_aim == "self" else 1.0):
		cand = "self"                                    # (iteration 38) at / in the mouth
	else:
		var fwd := Basis(Vector3.UP, HOME_YAW) * Vector3(0.0, 0.0, -1.0)
		var flat := Vector3(dir.x, 0.0, dir.z)
		if flat.length() > 0.2:
			var pitch := rad_to_deg(asin(clampf(dir.y, -1.0, 1.0)))
			var ahead := (gun_muzzle - head).dot(fwd)
			if flat.normalized().angle_to(fwd) < deg_to_rad(GUN_DEALER_YAW_DEG) \
					and absf(pitch) < GUN_DEALER_PITCH_DEG and ahead > 0.25 * ws:
				cand = "dealer"
	if cand != gun_aim:
		gun_aim = cand
		gun_aim_t = 0.0
	else:
		gun_aim_t += delta
	var locked := gun_aim != "" and gun_aim_t >= GUN_AIM_S
	if locked != gun_locked:
		gun_locked = locked
		if locked:
			hh.grip.trigger_haptic_pulse("haptic", 0.0, 0.35, 0.05, 0.0)
			print("VRBoot: shotgun aimed at ", "the dealer" if gun_aim == "dealer" else "yourself", " - the trigger fires")

func _gun_trigger(hh: Hand) -> void:
	if gun_state != 1 or _in_mp_match():
		return                                         # (iteration 55: multiplayer has its own trigger, _mpg_held)
	if gun_need_rack:
		hh.grip.trigger_haptic_pulse("haptic", 0.0, 0.2, 0.04, 0.0)
		print("VRBoot: shotgun trigger - the pump has to be racked first")
		return
	if not gun_locked:
		hh.grip.trigger_haptic_pulse("haptic", 0.0, 0.2, 0.04, 0.0)
		print("VRBoot: shotgun trigger - not aimed at the dealer or at you yet")
		return
	var alias := "text dealer" if gun_aim == "dealer" else "text you"
	if not gun_game:
		# the game learns of the shotgun only now: its own pick-up (items off, the words), the shot follows a moment later
		if rit != "" or item_hand != null or not _allowed(gun_branch):
			hh.grip.trigger_haptic_pulse("haptic", 0.0, 0.2, 0.04, 0.0)
			print("VRBoot: shotgun trigger - not now (an item is in use, or the game does not allow it)")
			return
		gun_game = true
		_pump_reset()
		interaction.call("InteractWith", "shotgun")
		gun_fire_alias = alias
		gun_fire_t = 0.25
		gun_state = 2
		gun_t = 0.0
		gun_bang_prev = false
		hh.grip.trigger_haptic_pulse("haptic", 0.0, 0.5, 0.08, 0.0)
		print("VRBoot: shotgun fired at ", "the dealer" if gun_aim == "dealer" else "yourself", " ('", alias, "') after the game's pick-up")
		return
	gun_state = 2
	gun_t = 0.0
	gun_bang_prev = false
	hh.grip.trigger_haptic_pulse("haptic", 0.0, 0.5, 0.08, 0.0)
	print("VRBoot: shotgun fired at ", "the dealer" if gun_aim == "dealer" else "yourself", " ('", alias, "')")
	interaction.call("InteractWith", alias)
	_gun_boost_start()

# ---- (iteration 93) the dealer aims at YOUR head ------------------------------------------------------------------------------
# The game aims the dealer's gun at the place where your head is when you sit still (its animation moves the gun and turns it by
# fixed numbers). Moved away - leaning, standing, walking around the table - the gun still pointed at the old spot. After the game's
# animation has run each frame, the gun it draws is turned about the dealer's grip so that the barrel points at the headset. The turn
# fades in while the dealer lifts the gun and out when he puts it down / does anything else with it; the game's own transform of the
# gun is remembered each frame (the animation writes it only while it plays), so the turn never builds up.
const DEALER_AIM_MAX_DEG := 80.0                   # never turn the gun more than this from where the game put it
const DEALER_AIM_FADE_RATE := 5.0                  # how fast the turn fades out (per second)
const DEALER_AIM_SRC := "extends Node\nvar cb: Callable\nfunc _process(delta: float) -> void:\n\tif cb.is_valid():\n\t\tcb.call(delta)\n"

var dealer_aim_w := 0.0                            # 0..1: how much of the turn is on
var dealer_aim_on := false                         # the gun's transform is ours right now
var dealer_aim_base := Transform3D.IDENTITY        # the game's own transform of the gun (before the turn)
var dealer_aim_out := Transform3D.IDENTITY         # what was written
var dealer_aim_node: Node = null                   # runs after the game's animation players (see _dealer_aim_ensure)
var dealer_aim_deg := 0.0                          # (for the log / tests) the turn that was made last

# A small node that runs AFTER the game's animation players (this mod runs before them, which is why a turn made in _process would be
# overwritten): its _process has a late priority and calls _dealer_aim_apply.
func _dealer_aim_ensure() -> void:
	if dealer_aim_node != null and is_instance_valid(dealer_aim_node):
		return
	var g := GDScript.new()
	g.source_code = DEALER_AIM_SRC
	if g.reload() != OK:
		return
	var n := Node.new()
	n.name = "VRBootDealerAim"
	n.set_script(g)
	n.process_mode = Node.PROCESS_MODE_ALWAYS
	n.process_priority = 1000
	n.set("cb", Callable(self, "_dealer_aim_apply"))
	add_child(n)
	dealer_aim_node = n
	print("VRBoot: the dealer's gun will point at your head")

# 0..1: is the dealer holding the gun up toward the player right now?
# (iteration 112) The dealer did not aim in single player: the names "grab shotgun_pointing enemy" / "enemy shoot player" / "enemy put down shotgun" were
# guesses and no log ever showed one (the logs only know the player's: "player grab shotgun", "player place on table after eject"). The weight no longer
# needs a name: the game's own gun leaves the table (its collider layer goes to 0 only while the gun rests there) and is not yours when
# gun_state is 0 and the animation is not one of the player's ("player ..."). It then grows with how far the gun is from its resting place: the dealer
# lifts it, and the turn comes in on the way (0.05 m -> 0.25 m of world scale) and fades out when it is back on the table. A name that says
# "enemy" or "dealer" still counts as certain (weight 1). The animation names the dealer uses are logged (dealer_aim_names) for the next iteration.
var dealer_aim_nm := ""
var dealer_aim_logged := false

func _dealer_aim_target() -> float:
	if gun_ctl == null or not is_instance_valid(gun_ctl):
		return 0.0
	var ap = gun_ctl.get("animator_shotgun")
	var nm := ""
	var pos := 1e9
	if ap is AnimationPlayer:
		var a := ap as AnimationPlayer
		nm = str(a.assigned_animation)
		pos = float(a.current_animation_position) if a.is_playing() else 1e9
		if not dealer_aim_logged:
			dealer_aim_logged = true
			print("VRBoot: dealer aim - the gun's animations: ", ", ".join(Array(a.get_animation_list())))
	if nm.begins_with("player") or nm.contains("self"):
		return 0.0                                     # yours, or the dealer shooting himself: no turn toward your head
	var w := 0.0
	match nm:
		"grab shotgun_pointing enemy":              # the names of iteration 93 (they may well be right): kept as they were
			w = smoothstep(0.15, 0.4, pos)
		"enemy shoot player":
			w = 1.0
		"enemy put down shotgun":
			w = 1.0 - smoothstep(0.0, 0.2, pos)
		_:
			if nm.contains("enemy") or nm.contains("dealer"):
				w = 1.0
				if nm.contains("put down"):
					w = 1.0 - smoothstep(0.0, 0.2, pos)
	if gun_main != null and is_instance_valid(gun_main) and gun_main.is_inside_tree() and gun_rest_ok:
		var d := gun_main.global_position.distance_to(gun_rest_xf.origin) / maxf(world_scale, 0.0001)
		w = maxf(w, smoothstep(0.05, 0.25, d))
	return w

func _dealer_aim_names_log() -> void:
	if gun_ctl == null or not is_instance_valid(gun_ctl):
		return
	var ap = gun_ctl.get("animator_shotgun")
	if not (ap is AnimationPlayer):
		return
	var nm := str((ap as AnimationPlayer).assigned_animation)
	if nm != dealer_aim_nm:
		dealer_aim_nm = nm
		print("VRBoot: dealer aim - the gun's animation is '", nm, "' (weight ", snappedf(dealer_aim_w, 0.01), ", turn ", snappedf(dealer_aim_deg, 0.1), " deg)")

func _dealer_aim_apply(delta: float) -> void:
	if gun_main == null or not is_instance_valid(gun_main) or xr_cam == null or not is_instance_valid(xr_cam) or not gun_main.is_inside_tree():
		dealer_aim_on = false
		dealer_aim_w = 0.0
		return
	var cur := gun_main.global_transform
	var base := cur
	if dealer_aim_on and cur.is_equal_approx(dealer_aim_out):
		base = dealer_aim_base                  # nothing wrote it since: the game's transform is the one we kept
	var tgt := _dealer_aim_target()
	var held_by_us: bool = gun_state != 0 or not gun_main.visible or (gun_col != null and is_instance_valid(gun_col) and gun_col.collision_layer != 0)
	if held_by_us:
		tgt = 0.0
		dealer_aim_w = 0.0                       # on the table / in your hand: the game's transform exactly
	elif tgt >= dealer_aim_w:
		dealer_aim_w = tgt
	else:
		dealer_aim_w = move_toward(dealer_aim_w, tgt, DEALER_AIM_FADE_RATE * clampf(delta, 0.0, 0.1))
	if dealer_aim_w <= 0.001:
		if dealer_aim_on:
			gun_main.global_transform = base
			dealer_aim_on = false
			dealer_aim_deg = 0.0
		return
	var xf := base
	var pivot: Vector3 = base * GUN_MODEL_GRIP             # the dealer's hand closes round the neck of the stock
	var a: Vector3 = base.basis.y.normalized()             # the barrel
	var d: Vector3 = xr_cam.global_position - pivot
	var ang := 0.0
	if d.length() > 0.01:
		d = d.normalized()
		ang = a.angle_to(d)
		if ang > 0.0005:
			var axis := a.cross(d)
			if axis.length_squared() < 0.000001:
				axis = base.basis.x
			axis = axis.normalized()
			var turn := minf(ang, deg_to_rad(DEALER_AIM_MAX_DEG)) * dealer_aim_w
			var rot := Basis(axis, turn)
			xf = Transform3D(rot * base.basis, pivot + rot * (base.origin - pivot))
			dealer_aim_deg = rad_to_deg(turn)
	dealer_aim_base = base
	_dealer_aim_names_log()
	gun_main.global_transform = xf
	dealer_aim_out = gun_main.global_transform
	dealer_aim_on = true
