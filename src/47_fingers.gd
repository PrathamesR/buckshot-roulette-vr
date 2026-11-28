# Finger tracking: each finger of a hand follows the finger data of the controller, when the runtime reports it
# (Part of the Buckshot Roulette VR mod. Chain position 47: this file extends 46_wave.gd; see src/README.md.)
extends "46_wave.gd"

# (iteration 105) The user: "also add full finger tracking for each finger if the controller supports it". A Touch controller senses three fingers (the grip = middle
# finger, the trigger = index finger, the thumb's buttons) and the shapes of the mod are built from those. Some controllers (the Valve Index's, through SteamVR) and
# hand tracking give every finger's joints. Godot 4.1 has no call for that data (OpenXRInterface.get_hand_joint_* came with 4.3); the only way in is its OpenXRHand
# node, which writes the 26 tracked joints into a Skeleton3D whose bones have the joint names (Palm_R, Wrist_R, Thumb_Metacarpal_R ... Little_Tip_R). So:
#   - READING (_fing_reader, _fing_poll): per hand a hidden Skeleton3D (the bones of the hand rig, every rest rotation the identity, so a flat open hand reads as the
#     identity whatever the engine's formula is) and an OpenXRHand node that fills it. Every frame the finger bones are read and then set to a sentinel rotation: a
#     bone that is not the sentinel any more was written by the engine this frame (data is live; it is not when the runtime reports nothing: a Touch controller).
#     A finger's curl is how far its joints are bent (the sum of their rotation angles) against how far the hand rig's own "Straight" -> "Grip" travel bends it
#     (fing_travel), 0 (flat) to 1 (the rig's fist).
#   - TRUST: the data counts after FING_ON_S of live frames and only while it is not stale (FING_STALE_S), and it is checked against the controller: a squeezed
#     grip (trigger) with an open middle (index) finger for FING_BAD_S means the data is not this hand's (hand tracking left over while a Quest's controllers are
#     held, a wrong skeleton): finger tracking is then off for FING_RETRY_S. Off by setting "finger_tracking" false in vr_settings.cfg ([vr]).
#   - SHOWING (_fing_build, _fing_apply): hh.poses["fingers"] is the hand rig's mesh, skinned on the graphics card (a Skeleton3D, the bones' weights in the mesh), its 26
#     bones posed from the five curls with the grip tuner's own function _rig_pose_q (each digit blended from "Straight" (thumb: "Sign 5") to "Grip" by its curl,
#     curls rounded to 1/32 and the 26 rotations cached). The left hand is the right one mirrored: the mesh, the binds and the bones are mirrored about the rig's own
#     plane, so no transform has a negative determinant (the hands' shaders draw both faces, which a mirrored transform would shade the wrong way round).
#     While the fingers are shown the shapes and the gestures (middle finger, wave, victory) are not used: the real fingers show them. A hand that holds
#     something keeps the shapes fitted to it.
#   - SHARING: the shape name "fingers" (the last of the shared list) and the five curls of each hand in 4 bits each in the six bytes after the 146 byte packet
#     (45_pose_share.gd): older mods ignore the tail and show the open hand.
# Nothing here is verified with a finger-tracking controller (the author has Touch Plus controllers, which report no finger data): see CHANGELOG.

const FING_STALE_S := 0.4                           # no live frame for this long: the data is gone
const FING_ON_S := 0.5                              # ... live for this long before it is trusted
const FING_BAD_S := 0.6                             # the controller's squeeze says "closed" while the tracked finger is open for this long: the data is not trusted
const FING_RETRY_S := 10.0                          # ... and tried again after this long
const FING_DEAD := 0.04                             # a curl below this is a flat finger
const FING_SMOOTH_TAU := 0.03                       # the curls are smoothed with this time constant
const FING_QUANT := 32.0                            # the displayed curls are rounded to 1 / this
const FING_SENTINEL := Quaternion(0.5, 0.5, 0.5, 0.5)
const FING_BASE := ["Straight", "Straight", 0.0, {"thumb": ["Sign 5"]}]   # the open end of a curl (the thumb out); the closed end is the library's "Grip" (the fist shape)
const FING_DIGITS := ["thumb", "index", "middle", "ring", "little"]
const FING_AABB := AABB(Vector3(-0.5, -0.5, -0.5), Vector3(1.0, 1.0, 1.0))   # the skinned hand is never culled by its rest pose's box (rig space)
const FING_CACHE_MAX := 600

var fing_rd := {}                                   # side -> the reader {"hand", "skel", "idx" (the bones of each digit that bend), "live_t", "since", "ok", "sm", "bad_t", "bad_until"}
var fing_travel := PackedFloat32Array()             # per digit: how far (radians) the rig's own "Straight" -> "Grip" bends its joints
var fing_q_cache := {}                              # quantised curls -> the 26 bone rotations
var fing_data := {}                                 # left (bool) -> {"mesh", "skin", "inst", "mxb", "rest"}
var fing_hand := {}                                 # side -> the hand's built fingers {"mi", "skel", "left", "key"}
var fing_make_nodes := true                         # false: the tests do not add OpenXRHand nodes (no hand tracker in a headless run)
var fing_ctl_test := Vector2(-1.0, -1.0)            # the tests: (grip, trigger) of the controller (-1: ask it)
var fing_logged := {}

func _fing_name(i: int, left: bool) -> String:
	var n := ""
	for k in rig_idx:
		if int(rig_idx[k]) == i:
			n = str(k)
	return (n.substr(0, n.length() - 2) + "_L") if left else n

# The bones of each digit that bend (the thumb: its three; a finger: its three after the metacarpal).
func _fing_bend_idx() -> Array:
	var out: Array = []
	for d in FING_DIGITS:
		var names: Array = RIG_DIGITS[d]
		var l: Array = []
		for k in names.size():
			if d != "thumb" and k == 0:
				continue
			l.append(int(rig_idx[str(names[k])]))
		out.append(l)
	return out

func _fing_angle(q: Quaternion) -> float:
	var w := clampf(absf(q.normalized().w), 0.0, 1.0)
	return 2.0 * acos(w)

# How far each digit's joints bend between the library's "Straight" (the thumb: "Sign 5") and its "Grip": the curl 1.
func _fing_travel_build() -> void:
	fing_travel = PackedFloat32Array()
	var idxs := _fing_bend_idx()
	var qs: Array = _rig_pose_q(FING_BASE, [])
	var qg: Array = _rig_pose_q(["Grip"], [])
	for di in 5:
		var s := 0.0
		for bi in idxs[di]:
			s += _fing_angle((qs[bi] as Quaternion).inverse() * (qg[bi] as Quaternion))
		fing_travel.append(maxf(s, 0.5))

# The reader of one hand (made when first asked for); {} without the hand rig.
func _fing_reader(side: String) -> Dictionary:
	if fing_rd.has(side):
		return fing_rd[side]
	if not _rig_load():
		return {}
	if fing_travel.is_empty():
		_fing_travel_build()
	var left := side == "left"
	var sk := Skeleton3D.new()
	sk.name = "FingReaderSkel"
	for i in rig_par.size():
		sk.add_bone(_fing_name(i, left))
	for i in rig_par.size():
		sk.set_bone_parent(i, rig_par[i])
		sk.set_bone_rest(i, Transform3D(Basis.IDENTITY, rig_o[i]))
	sk.reset_bone_poses()
	var rd := {"skel": sk, "hand": null, "idx": _fing_bend_idx(), "live_t": -100.0, "since": -1.0, "ok": false, "sm": [0.0, 0.0, 0.0, 0.0, 0.0], "bad_t": 0.0, "bad_until": -1.0, "fresh": true}
	_fing_rearm(sk)
	if fing_make_nodes and origin != null and is_instance_valid(origin):
		var h := OpenXRHand.new()
		h.name = "FingReader_" + side
		h.hand = 0 if left else 1
		h.motion_range = 0                                           # unobstructed: the fingers as they are, not shaped to a controller
		h.add_child(sk)
		h.hand_skeleton = NodePath("FingReaderSkel")
		origin.add_child(h)
		rd["hand"] = h
	fing_rd[side] = rd
	return rd

# Every bone of the reader to the sentinel: whatever the engine writes next frame shows as different.
func _fing_rearm(sk: Skeleton3D) -> void:
	for i in sk.get_bone_count():
		sk.set_bone_pose_rotation(i, FING_SENTINEL)

# Reads the five curls (0 flat .. 1 the rig's fist) when the engine wrote the finger bones since the last call; [] when it did not (or wrote nothing but the identity).
func _fing_poll(rd: Dictionary) -> Array:
	var sk: Skeleton3D = rd["skel"]
	var idxs: Array = rd["idx"]
	var wrote := false
	var out: Array = []
	var total := 0.0
	var good := true
	for di in 5:
		var s := 0.0
		for bi in idxs[di]:
			var q := sk.get_bone_pose_rotation(int(bi))
			if not (is_finite(q.x) and is_finite(q.y) and is_finite(q.z) and is_finite(q.w)) or q.length() < 0.5:
				good = false
				continue
			if not q.is_equal_approx(FING_SENTINEL):
				wrote = true
			s += _fing_angle(q)
		total += s
		var c := clampf(s / maxf(float(fing_travel[di]), 0.001), 0.0, 1.0)
		out.append(0.0 if c < FING_DEAD else c)
	_fing_rearm(sk)
	if not wrote or not good or total < 0.02:
		return []
	return out

func _fing_ctl(hh: Hand) -> Vector2:
	if fing_ctl_test.x >= 0.0:
		return fing_ctl_test
	return Vector2(hh.grip.get_float("grip"), hh.grip.get_float("trigger"))

# Every frame of an active hand (_update_hand_poses, before the shape is chosen): reads the finger data, decides whether it is trusted and poses the fingers.
func _fingers_update(hh: Hand, dt := -1.0) -> void:
	var side := hh.side
	if not fing_on:
		if fing_rd.has(side) and bool((fing_rd[side] as Dictionary).get("ok", false)):
			(fing_rd[side] as Dictionary)["ok"] = false
		return
	var rd := _fing_reader(side)
	if rd.is_empty():
		return
	var d := dt if dt >= 0.0 else get_process_delta_time()
	var c := _fing_poll(rd)
	var sm: Array = rd["sm"]
	if not c.is_empty():
		var k := 1.0 - exp(-d / FING_SMOOTH_TAU) if d > 0.0 and not bool(rd["fresh"]) else 1.0
		rd["fresh"] = false
		for i in 5:
			sm[i] = lerpf(float(sm[i]), float(c[i]), k)
		rd["live_t"] = t_alive
		if float(rd["since"]) < 0.0:
			rd["since"] = t_alive
	elif t_alive - float(rd["live_t"]) > FING_STALE_S:
		rd["since"] = -1.0
		rd["fresh"] = true
	var ok := float(rd["since"]) >= 0.0 and t_alive - float(rd["since"]) >= FING_ON_S - 0.001 and t_alive - float(rd["live_t"]) <= FING_STALE_S \
		and t_alive >= float(rd["bad_until"])
	if ok:
		# the controller's own squeeze against the tracked fingers: a hand that is clearly closed on the controller and open in the data is not this data
		var ctl := _fing_ctl(hh)
		if (ctl.x > 0.9 and float(sm[2]) < 0.25) or (ctl.y > 0.9 and float(sm[1]) < 0.25):
			rd["bad_t"] = float(rd["bad_t"]) + d
			if float(rd["bad_t"]) >= FING_BAD_S:
				ok = false
				rd["bad_until"] = t_alive + FING_RETRY_S
				rd["bad_t"] = 0.0
				print("VRBoot: ", side, " hand: the finger data does not match the squeezed controller: finger tracking off for ", int(FING_RETRY_S), " s")
		else:
			rd["bad_t"] = 0.0
	if ok != bool(rd["ok"]):
		print("VRBoot: ", side, " hand: finger tracking ", "on (each finger follows your hand)" if ok else "off (no finger data: the shapes are used)")
	rd["ok"] = ok
	if ok and fing_hand.has(side):
		_fing_apply(fing_hand[side] as Dictionary, sm)

# True while the fingers of this hand are shown (finger data is trusted and the fingers' mesh exists).
func _fingers_shown(hh: Hand) -> bool:
	return bool((fing_rd.get(hh.side, {}) as Dictionary).get("ok", false)) and hh.poses.has("fingers") and not grip_room_open and not hand_cfg_on

# The five curls as sent to the other players: 4 bits each; the left hand's five and then the right hand's five (bit 0 of byte 0 is the left hand's first).
func _fing_curls(hh: Hand) -> Array:
	return (fing_rd[hh.side] as Dictionary)["sm"] if fing_rd.has(hh.side) else [0.0, 0.0, 0.0, 0.0, 0.0]

# ------------------------------------------------------------------ the skinned hand

func _fing_cr(curls: Array) -> Array:
	var out: Array = []
	for i in 5:
		out.append(roundf(clampf(float(curls[i]) if i < curls.size() else 0.0, 0.0, 1.0) * FING_QUANT) / FING_QUANT)
	return out

# The 26 bone rotations (right hand's frame) for these (rounded) curls.
func _fing_q(cr: Array) -> Array:
	var key := "%d,%d,%d,%d,%d" % [roundi(float(cr[0]) * FING_QUANT), roundi(float(cr[1]) * FING_QUANT), roundi(float(cr[2]) * FING_QUANT), roundi(float(cr[3]) * FING_QUANT), roundi(float(cr[4]) * FING_QUANT)]
	if fing_q_cache.has(key):
		return fing_q_cache[key]
	if fing_q_cache.size() > FING_CACHE_MAX:
		fing_q_cache.clear()
	var adj: Array = []
	for i in 5:
		adj.append(float(cr[i]))
		adj.append(0.0)
	adj.append(0.0)
	adj.append(0.0)
	var q: Array = _rig_pose_q(FING_BASE, adj)
	fing_q_cache[key] = q
	return q

# The mirror about the rig's own plane that is the grip frame's x = 0 plane: the basis (a reflection through the rig's origin) and the shift left over.
func _fing_mirror() -> Array:
	var mb := rig_rot * rig_scale
	var mo := -(mb * rig_anchor)
	var fx := Basis.from_scale(Vector3(-1.0, 1.0, 1.0))
	var mxb := mb.inverse() * fx * mb
	var shift := mb.inverse() * ((fx * mo) - mo)
	return [mxb, shift, mb, mo, fx]

# The mesh, the skin, the placement and the bones' rests of the skinned hand (one per side, shared by every hand of that side).
func _fing_data(left: bool) -> Dictionary:
	if fing_data.has(left):
		return fing_data[left]
	if not _rig_load():
		return {}
	var mi_ := _fing_mirror()
	var mxb: Basis = mi_[0]
	var mb: Basis = mi_[2]
	var mo: Vector3 = mi_[3]
	var fx: Basis = mi_[4]
	var arr0 := _rig_arrays(rig_rq.duplicate(), false)               # the rest hand with its normals (grip frame, right hand): back to the rig's own frame
	var gn: PackedVector3Array = arr0[Mesh.ARRAY_NORMAL]
	var rinv := rig_rot.inverse()
	var n := rig_v.size()
	var verts := PackedVector3Array()
	var nrm := PackedVector3Array()
	verts.resize(n)
	nrm.resize(n)
	for i in n:
		var v := rig_v[i]
		var nn := rinv * gn[i]
		if left:
			v = mxb * v
			nn = mxb * nn
		verts[i] = v
		nrm[i] = nn
	var idx := rig_tri.duplicate()
	if left:
		var t := 0
		while t + 2 < idx.size():
			var tmp := idx[t + 1]
			idx[t + 1] = idx[t + 2]
			idx[t + 2] = tmp
			t += 3
	var bones := PackedInt32Array()
	var wts := PackedFloat32Array()
	bones.resize(n * 4)
	wts.resize(n * 4)
	for i in n:
		var ws := 0.0
		for k in 4:
			ws += maxf(rig_w[i * 4 + k], 0.0)
		for k in 4:
			bones[i * 4 + k] = rig_bi[i * 4 + k]
			wts[i * 4 + k] = maxf(rig_w[i * 4 + k], 0.0) / maxf(ws, 0.0001)
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = nrm
	arr[Mesh.ARRAY_BONES] = bones
	arr[Mesh.ARRAY_WEIGHTS] = wts
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var skin := Skin.new()
	skin.set_bind_count(rig_bind.size())
	for j in rig_bind.size():
		var b: Transform3D = rig_bind[j]
		if left:
			b = Transform3D(mxb * b.basis * mxb, mxb * b.origin)
		skin.set_bind_bone(j, int(rig_bind_bone[j]))
		skin.set_bind_pose(j, b)
	var rest: Array = []
	for i in rig_par.size():
		var lb := Basis(rig_rq[i] as Quaternion)
		var lo := rig_o[i]
		if left:
			lb = mxb * lb * mxb
			lo = mxb * lo
		rest.append(Transform3D(lb, lo))
	var inst := Transform3D(mb, fx * mo) if left else Transform3D(mb, mo)    # the rig's frame -> the grip frame (the left hand's mirror is in the data, not here)
	var d := {"mesh": mesh, "skin": skin, "inst": inst, "mxb": mxb, "rest": rest}
	fing_data[left] = d
	return d

# One hand's skinned fingers: {"mi" (the MeshInstance3D), "skel", "left", "key"}; {} without the hand rig.
func _fing_build(left: bool, mat: Material) -> Dictionary:
	var dt := _fing_data(left)
	if dt.is_empty():
		return {}
	var sk := Skeleton3D.new()
	sk.name = "FingSkel"
	for i in rig_par.size():
		sk.add_bone(_fing_name(i, false))
	var rest: Array = dt["rest"]
	for i in rig_par.size():
		sk.set_bone_parent(i, rig_par[i])
		sk.set_bone_rest(i, rest[i] as Transform3D)
	sk.reset_bone_poses()
	var mi := _make_hand_mi(dt["mesh"] as Mesh, left, mat)
	mi.add_child(sk)
	mi.skin = dt["skin"] as Skin
	mi.skeleton = NodePath("FingSkel")
	mi.transform = dt["inst"] as Transform3D
	mi.custom_aabb = FING_AABB
	var h := {"mi": mi, "skel": sk, "left": left, "key": ""}
	_fing_apply(h, [0.0, 0.0, 0.0, 0.0, 0.0])
	return h

# Poses the 26 bones for these curls (nothing when they round to what is posed already).
func _fing_apply(h: Dictionary, curls: Array) -> void:
	var cr := _fing_cr(curls)
	var key := str(cr)
	if key == str(h.get("key", "")):
		return
	h["key"] = key
	var q := _fing_q(cr)
	var sk: Skeleton3D = h["skel"]
	var left := bool(h["left"])
	var mxb: Basis = (fing_data[left] as Dictionary)["mxb"]
	for i in q.size():
		var qi: Quaternion = q[i]
		if left:
			var v := mxb * Vector3(qi.x, qi.y, qi.z)                # a turn seen in a mirror: its axis is mirrored and the angle reversed (-axis)
			qi = Quaternion(-v.x, -v.y, -v.z, qi.w)
		sk.set_bone_pose_rotation(i, qi)

# Added to each hand's shapes (hh.poses["fingers"]) when the hand visuals are built (_rebuild_hand_visuals).
func _fingers_pose_add(hh: Hand, skin: ShaderMaterial) -> void:
	var h := _fing_build(hh.side == "left", skin)
	if h.is_empty():
		fing_hand.erase(hh.side)
		return
	var mi: MeshInstance3D = h["mi"]
	mi.visible = false
	hh.visual.add_child(mi)
	hh.poses["fingers"] = mi
	fing_hand[hh.side] = h
	var ps := _pt_soft_build(hh.side == "left")      # (iteration 135) the relaxed point. (136c) the baked point with only its index bent
	if ps.size() == 2:
		var mi2 := _make_hand_mi((ps[0] as Array)[0] as Mesh, hh.side == "left", skin)
		mi2.visible = false
		hh.visual.add_child(mi2)
		hh.poses["point_soft"] = mi2
		pt_soft_mi[hh.side] = mi2

# (iteration 135) The user: "whenever I am clicking a button my pose changes to the pointing pose ... the fingers are too rigid. Whenever I am clicking on
# something that's lower than my headset make it more natural by relaxing the index finger a little." The plain "point" shape has the index dead straight.
# When the hand points below the horizontal (its laser direction), the point is drawn with the index bent by PT_SOFT_MIN at the
# horizontal up to PT_SOFT_MAX when pointing PT_SOFT_FULL_DEG down (136c: only the index; see below). Pointing level or up keeps the
# straight shape. Others in multiplayer see the plain point (45). (136c) The poke point follows the bent fingertip (hh.tip_bend).
const PT_SOFT_MIN := 0.05                       # (the fingertip about 13 mm toward the palm: a natural point, not curled)
const PT_SOFT_MAX := 0.09                       # (about 21 mm; checked against the skinned mesh offline. The user: "not too rigid, not too curled")
const PT_SOFT_FULL_DEG := 60.0
# (iteration 136c) The user: "you changed all the poses?? I was only talking about the index finger". 135 drew the relaxed point with the finger-tracking hand
# (another hand: palm, thumb and the other fingers not those of the point). Now it is the baked "point" itself (pose_meshes R_/L_point) in PT_SOFT_STEPS bent copies
# that move only the index: the rig posed as tools/bake_hands.gd posed "point" (PT_POINT_BASE; it reproduces the baked mesh to 0.001 mm) with the
# index curled PT_SOFT_MAX, minus the same without the curl (about 80 vertices move, all on the index). The step nearest the curl is shown.
# The poke point follows the bent fingertip (hh.tip_bend, used by _hand_tip while the pose is point_soft): with the tip left at the straight finger
# the TV buttons were pressed ~2 cm beyond the fingertip you saw ("the TV buttons are not easily clickable now").
const PT_POINT_BASE := ["Sign_Point", "Sign_Point", 0.0, {"thumb": ["Grip"]}]
const PT_SOFT_STEPS := 5                            # bent meshes made between PT_SOFT_MIN and PT_SOFT_MAX (a blend shape could not be checked offline)
var pt_soft_mesh := {}                              # "R"/"L" -> [[ArrayMesh per step], [fingertip shift per step (grip frame, real metres)]] or []
var pt_soft_mi := {}                                # side -> its MeshInstance3D

func _pt_soft_build(left: bool) -> Array:
	var key := "L" if left else "R"
	if pt_soft_mesh.has(key):
		return pt_soft_mesh[key]
	pt_soft_mesh[key] = []
	var src = pose_meshes.get(key + "_point")
	if not (src is ArrayMesh) or not _rig_load() or not rig_poses.has("Sign_Point"):
		return []
	var arr: Array = (src as ArrayMesh).surface_get_arrays(0)
	var bv: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var bn: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var a0: Array = _rig_arrays(_rig_pose_q(PT_POINT_BASE, []), left)
	var v0: PackedVector3Array = a0[Mesh.ARRAY_VERTEX]
	var n0: PackedVector3Array = a0[Mesh.ARRAY_NORMAL]
	if v0.size() != bv.size() or bn.size() != bv.size():
		print("VRBoot: relaxed point: the hand rig does not match the point shape - the point stays straight")
		return []
	var tip := TIP_RIGHT if not left else Vector3(-TIP_RIGHT.x, TIP_RIGHT.y, TIP_RIGHT.z)
	var ti := 0
	var td := INF
	for i in bv.size():
		var d := bv[i].distance_to(tip)
		if d < td:
			td = d
			ti = i
	var meshes: Array = []
	var tips: Array = []
	for k in PT_SOFT_STEPS:
		var c := lerpf(PT_SOFT_MIN, PT_SOFT_MAX, float(k) / float(PT_SOFT_STEPS - 1))
		var a1: Array = _rig_arrays(_rig_pose_q(PT_POINT_BASE, [0.0, 0.0, c, 0.0]), left)
		var v1: PackedVector3Array = a1[Mesh.ARRAY_VERTEX]
		var n1: PackedVector3Array = a1[Mesh.ARRAY_NORMAL]
		var tv := bv.duplicate()
		var tn := bn.duplicate()
		for i in bv.size():
			tv[i] = bv[i] + (v1[i] - v0[i])
			tn[i] = (bn[i] + (n1[i] - n0[i])).normalized()
		var out := arr.duplicate()
		out[Mesh.ARRAY_VERTEX] = tv
		out[Mesh.ARRAY_NORMAL] = tn
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
		meshes.append(m)
		tips.append(tv[ti] - bv[ti])
	pt_soft_mesh[key] = [meshes, tips]
	return pt_soft_mesh[key]

# (iteration 136) The user: "this should mainly happen when the finger is pointing at a button: TV buttons, name entry etc." So the bend only applies
# while this hand's laser is on something to press: a panel / pill menu / pause menu / help sign button, or a game interaction (TV buttons, name keys,
# doors...) that is allowed. Items and the gun are not buttons.
func _point_on_button(hh: Hand) -> bool:
	if hh.near_poke:
		return true                          # (iteration 136b) the fingertip is at a key / TV button / door: pressed by touch, no laser target needed
	if hh != active_hand:
		return false
	if ui_active or pill_menu_active or pause_open or help_hover:
		return true
	if interaction == null or not is_instance_valid(interaction):
		return false
	var br = interaction.get("activeInteractionBranch")
	if br == null or not is_instance_valid(br):
		return false
	if not bool(br.get("interactionAllowed")) or bool(br.get("interactionInvalid")):
		return false
	var al := str(br.get("interactionAlias"))
	if al == "item" or al.contains("briefcase intake"):
		return false
	var nm = br.get("itemName")
	return nm == null or str(nm) == ""

func _point_soft_curl(hh: Hand) -> float:
	if not _point_on_button(hh):
		return 0.0
	var d := hh.ray_d
	if d.length() < 0.5:
		d = Vector3(0.0, 0.0, -1.0)          # (136b) no laser direction (poking): level
	var down := rad_to_deg(asin(clampf(-d.normalized().y, -1.0, 1.0)))
	down = maxf(down, 0.0)                   # (136b) on a button the bend is there even when level (PT_SOFT_MIN), more the further down
	return lerpf(PT_SOFT_MIN, PT_SOFT_MAX, clampf(down / PT_SOFT_FULL_DEG, 0.0, 1.0))

func _point_pick(hh) -> String:
	var c := _point_soft_curl(hh)
	var mi = pt_soft_mi.get(hh.side)
	var ps: Array = pt_soft_mesh.get("L" if hh.side == "left" else "R", [])
	if c <= 0.0 or mi == null or not is_instance_valid(mi) or ps.size() != 2 or not hh.poses.has("point_soft"):
		hh.tip_bend = Vector3.ZERO
		return "point"
	var k := clampi(roundi((c - PT_SOFT_MIN) / (PT_SOFT_MAX - PT_SOFT_MIN) * float(PT_SOFT_STEPS - 1)), 0, PT_SOFT_STEPS - 1)
	var m: Mesh = (ps[0] as Array)[k]
	if (mi as MeshInstance3D).mesh != m:
		(mi as MeshInstance3D).mesh = m
	hh.tip_bend = (ps[1] as Array)[k]
	return "point_soft"

# (iteration 138) The user: "the middle finger is still too curled up, can you straighten it a bit". The flip shape (tools/bake_hands.gd: the library's
# "Middle" pose) bends the middle finger 31 / 16 degrees at its first two joints (the pointing index: 14 / 7). Its middle finger alone is slerped
# FLIP_MIDDLE_STRAIGHT of the way to the library's "Straight" (16 / 9 degrees): the baked mesh plus (rig with that middle - rig as baked); the rig
# reproduces the baked flip to 0.001 mm, so nothing but the middle finger moves. Run once when the shapes load (_load_hand_resources, 03).
const FLIP_MIDDLE_STRAIGHT := 0.5

func _pose_meshes_adjust() -> void:
	var src = pose_meshes.get("R_flip")
	if not (src is ArrayMesh) or not _rig_load() or not rig_poses.has("Middle") or not rig_poses.has("Straight"):
		return
	var arr: Array = (src as ArrayMesh).surface_get_arrays(0)
	var bv: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var bn: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var a0: Array = _rig_arrays(_rig_pose_q(["Middle"], []), false)
	var a1: Array = _rig_arrays(_rig_pose_q(["Middle", "Middle", 0.0, {"middle": ["Middle", "Straight", FLIP_MIDDLE_STRAIGHT]}], []), false)
	var v0: PackedVector3Array = a0[Mesh.ARRAY_VERTEX]
	var v1: PackedVector3Array = a1[Mesh.ARRAY_VERTEX]
	var n0: PackedVector3Array = a0[Mesh.ARRAY_NORMAL]
	var n1: PackedVector3Array = a1[Mesh.ARRAY_NORMAL]
	if v0.size() != bv.size() or bn.size() != bv.size():
		print("VRBoot: flip shape: the hand rig does not match it - left as baked")
		return
	var tv := bv.duplicate()
	var tn := bn.duplicate()
	for i in bv.size():
		tv[i] = bv[i] + (v1[i] - v0[i])
		tn[i] = (bn[i] + (n1[i] - n0[i])).normalized()
	var out := arr.duplicate()
	out[Mesh.ARRAY_VERTEX] = tv
	out[Mesh.ARRAY_NORMAL] = tn
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
	pose_meshes["R_flip"] = m
	pose_meshes["L_flip"] = _mirror_hand_mesh(m)
