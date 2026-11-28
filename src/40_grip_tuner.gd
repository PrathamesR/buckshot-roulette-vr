# Grip tuner: fingers, palm and item position, turn and size, set by hand in the game; one saved grip per item for every mode
# (Part of the Buckshot Roulette VR mod. Chain position 40: this file extends 39_mp_items.gd; see src/README.md.)
extends "39_mp_items.gd"

# (iteration 75) WHAT THIS IS. The grips of iteration 74 were fitted offline, without a headset. This lets you set them in the
# game: pause menu -> "Grip tuner" while an item is in a hand opens a panel (the item stays in the hand, whatever the grip
# does); the other hand's laser presses the panel's - / + buttons: curl and tip of each finger, the palm, the item's position,
# its turn about three axes and its size. The values are saved per ITEM (not per mode): a grip set while holding the beer on
# the single-player table is the same grip for the multiplayer beer (the multiplayer item is brought to the single-player size,
# 33_items.gd ITEM_GRIP) and for the item taken out of the briefcase.
# HOW THE FINGERS WORK. The hand is the XR Tools rig (assets/hands/rig.json: bones, skin weights, the pose library; the same
# data tools/bake_hands.gd baked the shapes from). A finger's curl value moves every joint of it from the item's baked shape
# toward the closed fist (+) or the open hand (-) along the library's own poses (a slerp: always a real, natural finger
# pose); "tip" does the same for the last two joints only. 0 = the baked shape as it is. The mesh is skinned here in GDScript
# when a value changes (603 vertices) and shown as the hand shape "tuned".
# (iteration 76) EVERY JOINT, EVERY AXIS. Besides the finger values each bone of a finger (and the thumb's three) has its own
# three numbers: bend (the way it closes, + = more closed), side (spread, + = toward the thumb) and twist (about its own length).
# They are added on top of the shape (item_tune["bones"]: bone name -> Vector3 of degrees) inside natural ranges (JOINT_RANGE).
# The grip tuner room (41_grip_room.gd) sets them by pulling a handle on a big hand with the controller (inverse kinematics here).

const RIG_FILE := "rig.json"                       # in assets/hands/ (see _hand_asset_dirs)
const GRIPS_BACKUP_DIR := "user://vr_mod/grips_backup"   # (81) dated copies of the saved grips (when the room opens, and before an item is reset)
const GRIPS_BACKUP_KEEP := 30
const TUNER_RESET_ARM_S := 4.0                     # (81) "Reset item" needs a second press within this time
const GRIPS_PATH := "user://vr_mod/vr_grips.cfg"   # the saved grips: one section per item, only what differs from the built-in grip
# The palm: the library's poses leave Wrist_R and Palm_R alone, and its metacarpals turn only 5 degrees (the thumb's 33) between
# the open hand and the fist. So the palm value cups the palm by turning the five metacarpals further the way the fist turns them
# (+) or back the other way (-), up to PALM_DEG at +/-100 %.
const RIG_PALM := ["Thumb_Metacarpal_R", "Index_Metacarpal_R", "Middle_Metacarpal_R", "Ring_Metacarpal_R", "Little_Metacarpal_R"]
const PALM_DEG := 25.0
const RIG_DIGITS := {
	"thumb": ["Thumb_Metacarpal_R", "Thumb_Proximal_R", "Thumb_Distal_R"],
	"index": ["Index_Metacarpal_R", "Index_Proximal_R", "Index_Intermediate_R", "Index_Distal_R"],
	"middle": ["Middle_Metacarpal_R", "Middle_Proximal_R", "Middle_Intermediate_R", "Middle_Distal_R"],
	"ring": ["Ring_Metacarpal_R", "Ring_Proximal_R", "Ring_Intermediate_R", "Ring_Distal_R"],
	"little": ["Little_Metacarpal_R", "Little_Proximal_R", "Little_Intermediate_R", "Little_Distal_R"]}
const GUN_HAND_N := 4                             # (iteration 87) how many grips the second hand can have on the gun (keys "shotgun~hand1" ...)
const UI_FIT_MIN_FS := 12                         # (iteration 90) the smallest a panel text shrinks to
const GUN_SPOT_POS_M := 0.8                       # (iteration 90) how far (real metres) the gun's neck may be from the hand in a second-hand grip: the forearm is about 30 cm ahead of it
const TUNE_POS_MAX_M := 0.12                      # ... for every other grip
const TUNE_DIGITS := ["thumb", "index", "middle", "ring", "little", "palm"]
const TUNE_ADJ_N := 12                              # (curl, tip) for each of TUNE_DIGITS (the palm has no tip)
# (82) The shotgun's own grip, recreated for the room: the game's rigid gun hand (what the gun is held with before any grip is saved) matched
# by the room's hand (fist shape + this position, turn and finger values) with tools/fit_grips/fit_gun.gd: the two hand surfaces lie
# about 0.8 cm apart on average (the sampled surfaces), where a plain fist is 1.6 cm off and sits inside the stock. Values only (no game data). Fitted for the gun at
# the size 1 / 14.67 of the game's units per metre (the "size" setting at 14.6667); at another size it is a few cm off: adjust it.
# A shotgun grip equal to this is "no grip saved": the game's own gun hand is used then, as before.
const GUN_ORIG_POS := Vector3(0.005, 0.0055, 0.04)       # metres, from the default fist hole (right hand)
const GUN_ORIG_ROT := Vector3(13.3, -15.9, -12.8)        # degrees about the grip's axes
const GUN_ORIG_ADJ := [-0.12, 0.0, 0.0, 0.0, -0.25, 0.0, 0.0, -0.29, 0.0, 0.0, 0.0, 0.0]
# (iteration 76) the natural range of each joint, by its kind: [bend min, bend max (both from the open hand, degrees), side +-, twist +-]
const JOINT_RANGE := {"Metacarpal": [-10.0, 20.0, 10.0, 8.0], "Proximal": [-30.0, 100.0, 25.0, 12.0],
	"Intermediate": [-5.0, 110.0, 3.0, 4.0], "Distal": [-5.0, 85.0, 3.0, 4.0]}
const THUMB_RANGE := {"Metacarpal": [-30.0, 50.0, 30.0, 30.0], "Proximal": [-20.0, 65.0, 15.0, 20.0], "Distal": [-15.0, 85.0, 3.0, 10.0]}
const JOINT_KIND_NAMES := {"Metacarpal": "base", "Proximal": "knuckle", "Intermediate": "middle joint", "Distal": "tip joint"}
# The library poses each baked item shape is made of (tools/bake_hands.gd SHAPES): [pose A] or [pose A, pose B, weight of B].
const GRIP_BASE := {"fist": ["Grip"], "g_beer": ["Cup"], "g_cigarettes": ["Grip", "Grip 1", 0.30],
	"g_medicine": ["Grip", "Grip 1", 0.63], "g_cuffs": ["Grip", "Grip 1", 0.78],
	"tab": ["Straight", "Straight", 0.0, {"thumb": ["Straight", "Grip Shaft", 0.5]}]}      # (87) the jammer: fingers flat, the thumb a little bent (a digit can have its own entry as 4th value)

# The panel: a 2D viewport on a quad, like the pause menu.
const TUNER_PX := Vector2i(760, 1240)               # (83) taller: the "whole hand + item" part
const TUNER_WORLD := Vector2(0.56, 0.9137)           # metres at world scale 1 (0.74 mm a pixel)
const TUNER_REPEAT_S := 0.40                         # a held - / + button starts repeating after this
const TUNER_REPEAT_GAP_S := 0.07
const TUNER_FINGER_ROWS := [["thumb", "Thumb"], ["index", "Index"], ["middle", "Middle"], ["ring", "Ring"], ["little", "Little"], ["palm", "Palm"]]
# [id, label, step fine, step coarse, min, max, unit shown, factor shown]
const TUNER_ITEM_ROWS := {
	"pf": ["Forward", 0.001, 0.005, -0.12, 0.12, " mm", 1000.0], "pu": ["Up", 0.001, 0.005, -0.12, 0.12, " mm", 1000.0],
	"pp": ["To palm", 0.001, 0.005, -0.12, 0.12, " mm", 1000.0], "sz": ["Size", 0.01, 0.05, 0.5, 1.8, " %", 100.0],
	"rx": ["Pitch", 2.0, 10.0, -180.0, 180.0, " deg", 1.0], "ry": ["Yaw", 2.0, 10.0, -180.0, 180.0, " deg", 1.0],
	"rz": ["Roll", 2.0, 10.0, -180.0, 180.0, " deg", 1.0],
	# (83) the whole hand + item (the shotgun): where it stands and how it is turned in the controller's frame (barrel straight ahead)
	"wf": ["Forward", 0.001, 0.005, -0.12, 0.12, " mm", 1000.0], "wu": ["Up", 0.001, 0.005, -0.12, 0.12, " mm", 1000.0],
	"wp": ["To palm", 0.001, 0.005, -0.12, 0.12, " mm", 1000.0],
	"wx": ["Pitch", 0.5, 2.0, -180.0, 180.0, " deg", 1.0], "wy": ["Yaw", 0.5, 2.0, -180.0, 180.0, " deg", 1.0],
	"wz": ["Roll", 0.5, 2.0, -180.0, 180.0, " deg", 1.0]}
const TUNER_ADJ_STEP := [0.04, 0.12]

# ---- the rig (loaded once from rig.json)
var rig_loaded := false
var rig_ok := false
var rig_par := PackedInt32Array()
var rig_o := PackedVector3Array()
var rig_rq: Array = []                               # the rest rotation of each bone (Quaternion)
var rig_idx := {}                                    # bone name -> index
var rig_bind_bone := PackedInt32Array()
var rig_bind: Array = []                             # Transform3D per skin joint
var rig_v := PackedVector3Array()
var rig_bi := PackedInt32Array()
var rig_w := PackedFloat32Array()
var rig_tri := PackedInt32Array()
var rig_weld := PackedInt32Array()                   # vertex -> welded vertex (same place), for the normals
var rig_nweld := 0
var rig_poses := {}                                  # pose name -> {bone name: Quaternion}
var rig_rot := Basis.IDENTITY                        # model frame -> grip frame (with rig_anchor, rig_scale)
var rig_anchor := Vector3.ZERO
var rig_scale := 1.0
var rig_axes := {}                                   # (76) bone name -> {"bend","side","twist": Vector3 (the bone's own frame), "len", "child" (bone index or -1), "digit", "kind"}

# ---- the saved grips and the item being tuned
const GRIPS_VERSION := 2                            # (77) the version of vr_grips.cfg ([meta] version); 1 (no meta) = made in the room of iteration 76, whose items were 17 % too big
const GRIP_SCALE_MIGRATE := 1.174                   # ...so the saved sizes of a version 1 file are multiplied by this once (the room showed 0.8 / 0.682 times the real size)

var grip_tunes := {}                                 # canonical item name -> {"adj": [12 floats], "pos": Vector3, "rot": Vector3 (deg), "scale": float, "bones": {...}, optional "left": the same (the left hand's own grip)}
var grips_loaded := false
var grips_log := ""
var tuned_base := ""                                 # the baked shape the held item's tuned hand starts from ("" = this hold cannot be tuned)
var tuned_dirty := false
var tuner_key := ""
var tuner_side := "right"                            # (77) which grip the panel edits: the right hand's (also the left's while it has none of its own) or the left hand's own
var tuner_vp: SubViewport
var tuner_quad: MeshInstance3D
var tuner_mat: ShaderMaterial
var tuner_vals := {}                                 # id -> the value Label
var tuner_title: Label
var tuner_step_btn: Button
var tuner_close_btn: Button
var tuner_reset_btn: Button
var tuner_reset_arm := 0.0                           # (81) > 0: "Reset item" has been pressed once and waits for the second press
var tuner_reset_for := ""                            # the item / side that press was for ("key/side")
var tuner_undo := {}                                 # (81) {"key", "side", "tune"}: the values the last reset took away, for "Undo reset"
var tuner_fine := true
var tuner_aim_btns: Array = []                       # (83) the shotgun's own buttons of that part (Straighten gun, Aim line)
var tuner_whole_btns: Array = []                     # (97) the - / + buttons of the whole palm rows (every item)
var tuner_aim_label: Label
var tuner_whole_label: Label                       # (iteration 90) says what the "whole hand + gun" rows do for the open grip
var tuner_aimline_btn: Button
var tuner_aimline := true                            # (83) the room shows the line the controller points along through the gun
var tuner_rep_id := ""
var tuner_rep_t := 0.0
var tuner_save_t := -1.0


# ------------------------------------------------------------------ the rig

func _rig_basis(a: Array) -> Basis:
	return Basis(Vector3(a[0], a[1], a[2]), Vector3(a[3], a[4], a[5]), Vector3(a[6], a[7], a[8]))

func _rig_load() -> bool:
	if rig_loaded:
		return rig_ok
	rig_loaded = true
	var d = null
	for dir in _hand_asset_dirs():
		var p: String = str(dir) + RIG_FILE
		if FileAccess.file_exists(p):
			d = JSON.parse_string(FileAccess.get_file_as_string(p))
			if d is Dictionary:
				break
			d = null
	if d == null:
		print("VRBoot: grip tuner: ", RIG_FILE, " not found: the finger controls are off (item position, turn and size still work)")
		return false
	var bones: Array = d["bones"]
	for i in bones.size():
		var b: Dictionary = bones[i]
		rig_idx[str(b["n"])] = i
		rig_par.append(int(b["p"]))
		var o: Array = b["o"]
		rig_o.append(Vector3(o[0], o[1], o[2]))
		rig_rq.append(_rig_basis(b["b"]).get_rotation_quaternion())
	for bd in d["binds"]:
		var o: Array = bd["o"]
		rig_bind_bone.append(int(bd["bone"]))
		rig_bind.append(Transform3D(_rig_basis(bd["b"]), Vector3(o[0], o[1], o[2])))
	var vf: Array = d["verts"]
	for i in range(0, vf.size(), 3):
		rig_v.append(Vector3(vf[i], vf[i + 1], vf[i + 2]))
	for x in d["bi"]:
		rig_bi.append(int(x))
	for x in d["w"]:
		rig_w.append(float(x))
	for x in d["idx"]:
		rig_tri.append(int(x))
	var key := {}
	rig_weld.resize(rig_v.size())
	for i in rig_v.size():
		var k := Vector3i(roundi(rig_v[i].x * 20000.0), roundi(rig_v[i].y * 20000.0), roundi(rig_v[i].z * 20000.0))
		if not key.has(k):
			key[k] = key.size()
		rig_weld[i] = int(key[k])
	rig_nweld = key.size()
	var poses: Dictionary = d["poses"]
	for pn in poses:
		var pd := {}
		var src: Dictionary = poses[pn]
		for bn in src:
			var q: Array = src[bn]
			pd[str(bn)] = Quaternion(q[0], q[1], q[2], q[3])
		rig_poses[str(pn)] = pd
	rig_rot = _rig_basis(d["rot"])
	var an: Array = d["anchor"]
	rig_anchor = Vector3(an[0], an[1], an[2])
	rig_scale = float(d["scale"])
	rig_ok = rig_poses.has("Grip") and rig_poses.has("Default pose") and rig_v.size() > 0 and rig_bi.size() == rig_v.size() * 4
	if rig_ok:
		_rig_axes_build()
	print("VRBoot: grip tuner: hand rig loaded: ", bones.size(), " bones, ", rig_v.size(), " vertices, ", rig_poses.size(), " poses" if rig_ok else " (INCOMPLETE: finger controls off)")
	return rig_ok

# The local rotation of every bone for a shape (GRIP_BASE entry) plus the tuner's finger values (adj: curl, tip per digit).
func _rig_pose_q(base: Array, adj: Array, joints: Dictionary = {}) -> Array:
	var q: Array = rig_rq.duplicate()
	var closed: Dictionary = rig_poses["Grip"]
	var open: Dictionary = rig_poses["Default pose"]
	for di in 5:
		var spec: Array = base
		if base.size() > 3 and (base[3] as Dictionary).has(TUNE_DIGITS[di]):
			spec = (base[3] as Dictionary)[TUNE_DIGITS[di]]        # (87) this digit has a shape of its own
		var pa: Dictionary = rig_poses[str(spec[0])]
		var pb: Dictionary = rig_poses[str(spec[1])] if spec.size() > 2 else pa
		var w := float(spec[2]) if spec.size() > 2 else 0.0
		var bones: Array = RIG_DIGITS[TUNE_DIGITS[di]]
		var c := float(adj[di * 2]) if adj.size() > di * 2 else 0.0
		var t := float(adj[di * 2 + 1]) if adj.size() > di * 2 + 1 else 0.0
		for bi in bones.size():
			var nm: String = bones[bi]
			var ix: int = rig_idx[nm]
			var qa: Quaternion = pa.get(nm, rig_rq[ix])
			var qb: Quaternion = pb.get(nm, rig_rq[ix])
			var qq := qa.slerp(qb, w) if w != 0.0 else qa
			if absf(c) > 0.0001:
				var tc: Quaternion = (closed if c > 0.0 else open).get(nm, rig_rq[ix])
				qq = qq.slerp(tc, minf(absf(c), 1.0))
			if absf(t) > 0.0001 and bi >= bones.size() - 2:
				var tt: Quaternion = (closed if t > 0.0 else open).get(nm, rig_rq[ix])
				qq = qq.slerp(tt, minf(absf(t), 1.0))
			q[ix] = qq
	var pc := float(adj[10]) if adj.size() > 10 else 0.0
	if absf(pc) > 0.0001:
		for nm in RIG_PALM:
			var ix: int = rig_idx[nm]
			var qo: Quaternion = open.get(nm, rig_rq[ix])
			var qg: Quaternion = closed.get(nm, rig_rq[ix])
			var dq := qo.inverse() * qg                   # the turn the fist adds to this metacarpal (in its own frame)
			if dq.w < 0.0:
				dq = -dq
			if dq.get_angle() > 0.001:
				q[ix] = (q[ix] as Quaternion) * Quaternion(dq.get_axis(), signf(pc) * deg_to_rad(PALM_DEG) * minf(absf(pc), 1.0))
	for bn in joints:                                    # (76) the joint values: bend, side, twist about the bone's own axes
		if not rig_axes.has(bn):
			continue
		var jv: Vector3 = joints[bn]
		if jv.length() < 0.001:
			continue
		var ax: Dictionary = rig_axes[bn]
		var jix: int = rig_idx[bn]
		q[jix] = (q[jix] as Quaternion) * Quaternion(ax["bend"] as Vector3, deg_to_rad(jv.x)) \
			* Quaternion(ax["side"] as Vector3, deg_to_rad(jv.y)) * Quaternion(ax["twist"] as Vector3, deg_to_rad(jv.z))
	return q

# Skins the mesh for those rotations: the vertices in the rig's own space.
func _rig_skin(q: Array) -> PackedVector3Array:
	var g: Array = []
	g.resize(rig_par.size())
	for i in rig_par.size():
		var t := Transform3D(Basis(q[i] as Quaternion), rig_o[i])
		g[i] = t if rig_par[i] < 0 else (g[rig_par[i]] as Transform3D) * t
	var mats: Array = []
	for j in rig_bind_bone.size():
		mats.append((g[rig_bind_bone[j]] as Transform3D) * (rig_bind[j] as Transform3D))
	var out := PackedVector3Array()
	out.resize(rig_v.size())
	for i in rig_v.size():
		var p := Vector3.ZERO
		var ws := 0.0
		var v := rig_v[i]
		for k in 4:
			var w := rig_w[i * 4 + k]
			if w <= 0.0:
				continue
			p += (mats[rig_bi[i * 4 + k]] as Transform3D) * v * w
			ws += w
		out[i] = p / maxf(ws, 0.0001)
	return out

# The surface arrays (grip frame, real metres, normals, indices) of the hand in those rotations; the left hand is the mirror image.
func _rig_arrays(q: Array, left: bool) -> Array:
	var p := _rig_skin(q)
	var n := p.size()
	var acc := PackedVector3Array()
	acc.resize(rig_nweld)
	var vol := 0.0
	var t := 0
	while t + 2 < rig_tri.size():
		var ia := rig_tri[t]
		var ib := rig_tri[t + 1]
		var ic := rig_tri[t + 2]
		var fn := (p[ib] - p[ia]).cross(p[ic] - p[ia])
		vol += fn.dot((p[ia] + p[ib] + p[ic]) / 3.0)
		acc[rig_weld[ia]] = acc[rig_weld[ia]] + fn
		acc[rig_weld[ib]] = acc[rig_weld[ib]] + fn
		acc[rig_weld[ic]] = acc[rig_weld[ic]] + fn
		t += 3
	var sgn := 1.0 if vol > 0.0 else -1.0
	var verts := PackedVector3Array()
	var nrm := PackedVector3Array()
	verts.resize(n)
	nrm.resize(n)
	for i in n:
		var gv := rig_rot * ((p[i] - rig_anchor) * rig_scale)
		var gn := (rig_rot * (acc[rig_weld[i]] * sgn).normalized()).normalized()
		if left:
			gv.x = -gv.x
			gn.x = -gn.x
		verts[i] = gv
		nrm[i] = gn
	var idx := rig_tri.duplicate()
	if left:
		t = 0
		while t + 2 < idx.size():
			var tmp := idx[t + 1]
			idx[t + 1] = idx[t + 2]
			idx[t + 2] = tmp
			t += 3
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = nrm
	arr[Mesh.ARRAY_INDEX] = idx
	return arr

# One bone's position in the grip frame (right hand) for those rotations: for the tests and the panel's checks.
func _rig_bone_grip(q: Array, bone: String) -> Vector3:
	var g: Array = []
	g.resize(rig_par.size())
	for i in rig_par.size():
		var t := Transform3D(Basis(q[i] as Quaternion), rig_o[i])
		g[i] = t if rig_par[i] < 0 else (g[rig_par[i]] as Transform3D) * t
	return rig_rot * (((g[int(rig_idx[bone])] as Transform3D).origin - rig_anchor) * rig_scale)

# ------------------------------------------------------------------ (76) the joint axes and inverse kinematics

# The global transforms of every bone (rig space) for those rotations.
func _rig_fk(q: Array) -> Array:
	var g: Array = []
	g.resize(rig_par.size())
	for i in rig_par.size():
		var t := Transform3D(Basis(q[i] as Quaternion), rig_o[i])
		g[i] = t if rig_par[i] < 0 else (g[rig_par[i]] as Transform3D) * t
	return g

func _rig_to_grip(p: Vector3) -> Vector3:
	return rig_rot * ((p - rig_anchor) * rig_scale)

func _grip_to_rig(p: Vector3) -> Vector3:
	return (rig_rot.inverse() * p) / rig_scale + rig_anchor

# Each finger bone's three axes in its own frame. Twist runs along the bone (toward the next joint); bend is the axis the library's
# own fist closes the bone about (so + closes it); side is the third axis, signed so that + swings the finger toward the thumb
# (the thumb: toward the index finger). "len" is the bone's length, the last bone's reaching to the fingertip. Done once per run.
func _rig_axes_build() -> void:
	rig_axes.clear()
	var open: Array = _rig_pose_q(["Default pose"], [])
	var closed: Array = _rig_pose_q(["Grip"], [])
	var g := _rig_fk(open)
	var sk := _rig_skin(open)
	var dom := PackedInt32Array()                        # the bone each vertex is skinned to most
	dom.resize(rig_v.size())
	for i in rig_v.size():
		var best_w := -1.0
		var best_b := -1
		for k in 4:
			var w := rig_w[i * 4 + k]
			if w > best_w:
				best_w = w
				best_b = rig_bind_bone[rig_bi[i * 4 + k]]
		dom[i] = best_b
	var raw := {}
	for di in 5:
		var bones: Array = RIG_DIGITS[TUNE_DIGITS[di]]
		for bi in bones.size():
			var nm: String = bones[bi]
			var ix: int = rig_idx[nm]
			var gt := g[ix] as Transform3D
			var tl := Vector3.ZERO
			var ln := 0.0
			var child := -1
			if bi + 1 < bones.size():
				child = int(rig_idx[bones[bi + 1]])
				var co: Vector3 = rig_o[child]
				tl = co.normalized()
				ln = co.length()
			else:
				tl = ((rig_rq[ix] as Quaternion).inverse() * rig_o[ix].normalized()).normalized()
				var dw: Vector3 = (gt.basis * tl).normalized()
				for i in rig_v.size():
					if dom[i] == ix:
						ln = maxf(ln, (sk[i] - gt.origin).dot(dw))
				ln = ln * 0.92 if ln > 0.0 else rig_o[ix].length() * 0.6
			var dq: Quaternion = (open[ix] as Quaternion).inverse() * (closed[ix] as Quaternion)
			if dq.w < 0.0:
				dq = -dq
			var a := Vector3.ZERO
			if dq.get_angle() > deg_to_rad(3.0):
				a = dq.get_axis()
			raw[nm] = {"a": a, "t": tl, "ln": ln, "child": child}
	var thumb_meta: Vector3 = (g[int(rig_idx["Thumb_Metacarpal_R"])] as Transform3D).origin
	var index_prox: Vector3 = (g[int(rig_idx["Index_Proximal_R"])] as Transform3D).origin
	for di in 5:
		var bones: Array = RIG_DIGITS[TUNE_DIGITS[di]]
		var ref_ix := -1                                 # the bone whose own closing axis the weak ones borrow (through the open pose's frames)
		for bi in [1, 2, 0]:
			if bi < bones.size() and (raw[bones[bi]]["a"] as Vector3).length() > 0.5:
				ref_ix = int(rig_idx[bones[bi]])
				break
		var ref_w := Vector3.RIGHT
		if ref_ix >= 0:
			for bi in bones.size():
				if int(rig_idx[bones[bi]]) == ref_ix:
					ref_w = ((g[ref_ix] as Transform3D).basis * (raw[bones[bi]]["a"] as Vector3)).normalized()
		for bi in bones.size():
			var nm: String = bones[bi]
			var ix: int = rig_idx[nm]
			var gt := g[ix] as Transform3D
			var r: Dictionary = raw[nm]
			var tl: Vector3 = r["t"]
			var a: Vector3 = r["a"]
			if a.length() < 0.5:
				a = gt.basis.inverse() * ref_w
			var b := a - tl * a.dot(tl)
			if b.length() < 0.2:
				b = tl.cross(Vector3.RIGHT if absf(tl.x) < 0.9 else Vector3.UP)
			b = b.normalized()
			var sd := tl.cross(b).normalized()
			var ln := float(r["ln"])
			var pos: Vector3 = gt.origin
			var tip: Vector3 = pos + gt.basis * (tl * ln)
			var axw: Vector3 = (gt.basis * sd).normalized()
			var tip2: Vector3 = pos + Basis(axw, 0.1) * (tip - pos)
			if (tip2 - tip).dot((index_prox if di == 0 else thumb_meta) - tip) < 0.0:
				sd = -sd
			rig_axes[nm] = {"bend": b, "side": sd, "twist": tl, "len": ln, "child": int(r["child"]), "digit": TUNE_DIGITS[di],
				"kind": nm.split("_")[1]}

func _bone_offset_q(nm: String, v: Vector3) -> Quaternion:
	var ax: Dictionary = rig_axes[nm]
	return Quaternion(ax["bend"] as Vector3, deg_to_rad(v.x)) * Quaternion(ax["side"] as Vector3, deg_to_rad(v.y)) \
		* Quaternion(ax["twist"] as Vector3, deg_to_rad(v.z))

# [bend min, bend max, side +-, twist +-] of a bone
func _joint_range(nm: String) -> Array:
	var ax: Dictionary = rig_axes[nm]
	var tab: Dictionary = THUMB_RANGE if str(ax["digit"]) == "thumb" else JOINT_RANGE
	return tab.get(str(ax["kind"]), [-10.0, 90.0, 10.0, 10.0])

# How far the bone is bent from the open hand in the shape q_pre (degrees, + = closed).
func _bone_pre_bend(q_pre: Array, nm: String) -> float:
	var ix: int = rig_idx[nm]
	var qo: Quaternion = (rig_poses["Default pose"] as Dictionary).get(nm, rig_rq[ix])
	var dq: Quaternion = qo.inverse() * (q_pre[ix] as Quaternion)
	if dq.w < 0.0:
		dq = -dq
	var ang := dq.get_angle()
	if ang < 0.0001:
		return 0.0
	return rad_to_deg(ang) * signf(dq.get_axis().dot((rig_axes[nm] as Dictionary)["bend"] as Vector3))

# The joint values kept inside the natural range (the range always includes the value 0: the shape itself).
func _joint_clamp(nm: String, v: Vector3, q_pre: Array) -> Vector3:
	var r := _joint_range(nm)
	var pre := _bone_pre_bend(q_pre, nm)
	var lo := minf(float(r[0]) - pre, 0.0)
	var hi := maxf(float(r[1]) - pre, 0.0)
	return Vector3(clampf(v.x, lo, hi), clampf(v.y, -float(r[2]), float(r[2])), clampf(v.z, -float(r[3]), float(r[3])))

# Where the handle of a bone is (rig space): the joint at its end, the last bone's fingertip.
func _rig_handle_rig(g: Array, nm: String) -> Vector3:
	var ax: Dictionary = rig_axes[nm]
	var gt := g[int(rig_idx[nm])] as Transform3D
	var ch := int(ax["child"])
	if ch >= 0:
		return (g[ch] as Transform3D).origin
	return gt.origin + gt.basis * ((ax["twist"] as Vector3) * float(ax["len"]))

# Pulling a handle toward target (rig space): cyclic coordinate descent over the bones of chain (the handle's own bone first),
# each turning about its bend axis (and its side axis where it has any) so the handle comes nearer. bones is changed in place.
func _ik_pull(chain: Array, effector: String, target: Vector3, bones: Dictionary, base: Array, adj: Array, passes := 3) -> void:
	var q_pre := _rig_pose_q(base, adj)
	var q := _rig_pose_q(base, adj, bones)
	for pass_i in passes:
		for nm in chain:
			var ax: Dictionary = rig_axes[nm]
			var ix: int = rig_idx[nm]
			for axn in ["bend", "side"]:
				if axn == "side" and float(_joint_range(nm)[2]) < 5.0:
					continue
				var g := _rig_fk(q)
				var gt := g[ix] as Transform3D
				var axw := (gt.basis * (ax[axn] as Vector3)).normalized()
				var a: Vector3 = _rig_handle_rig(g, effector) - gt.origin
				var b: Vector3 = target - gt.origin
				a -= axw * a.dot(axw)
				b -= axw * b.dot(axw)
				if a.length() < 0.00001 or b.length() < 0.00001:
					continue
				var ang := rad_to_deg(atan2(axw.dot(a.cross(b)), a.dot(b))) * 0.8
				var v: Vector3 = bones.get(nm, Vector3.ZERO)
				if axn == "bend":
					v.x += ang
				else:
					v.y += ang
				v = _joint_clamp(nm, v, q_pre)
				bones[nm] = v
				q[ix] = (q_pre[ix] as Quaternion) * _bone_offset_q(nm, v)

func _joint_label(nm: String) -> String:
	if not rig_axes.has(nm):
		return ""
	var ax: Dictionary = rig_axes[nm]
	return str(ax["digit"]).capitalize() + " " + str(JOINT_KIND_NAMES.get(str(ax["kind"]), ""))


# ------------------------------------------------------------------ the saved grips

func _grip_key(iname: String) -> String:
	return str(MPI_SP_NAME.get(iname, iname))          # the multiplayer name of an item is the same grip as the single-player one

# (iteration 90) The most the item may stand away from the hand (per axis, real metres): a second-hand grip holds the gun far from the stock's neck.
func _tune_pos_max(key: String) -> float:
	return GUN_SPOT_POS_M if key.begins_with("shotgun~hand") else TUNE_POS_MAX_M

func _tune_new() -> Dictionary:
	var adj: Array = []
	adj.resize(TUNE_ADJ_N)
	adj.fill(0.0)
	return {"adj": adj, "pos": Vector3.ZERO, "rot": Vector3.ZERO, "scale": 1.0, "bones": {}, "apos": Vector3.ZERO, "arot": Vector3.ZERO}


# (iteration 140) Grips built into the mod: the user's "make them the default" grips, copied from their vr_grips.cfg. Used when nothing of the key
# is saved (a fresh install, a deleted section) and what the room's "Reset item" goes back to. A saved grip of the key still wins.
# "burner phone~open" (user, Sat 2026-11-28 14:23 IST): the open phone, the closed phone's hold turned -29 degrees more about z (arot).
# "pill cap" (user, Sat 2026-11-28 15:13 IST): the bottle cap, both hands (the left hand has a grip of its own: "left").
const GRIPS_BUILTIN := {
	"pill cap": {
		"adj": [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.76, 0.0], "pos": Vector3(-0.0260235, 0.0193893, 0.000959773), "rot": Vector3(-136.58, 23.4195, -67.6055), "scale": 1.0, "apos": Vector3.ZERO, "arot": Vector3.ZERO,
		"bones": {"Index_Distal_R": Vector3(-43.6395, 0, -3.5664), "Index_Intermediate_R": Vector3(-38.4579, 0, -2.82286), "Index_Proximal_R": Vector3(-88.4556, -15.8805, 0.637993), "Little_Distal_R": Vector3(-53.1818, 0, -3.00092), "Little_Intermediate_R": Vector3(-32.9478, 0, 0), "Little_Proximal_R": Vector3(-38.2293, -4.62795, 0), "Middle_Distal_R": Vector3(-50.1482, 0, 0.255657), "Middle_Intermediate_R": Vector3(-26.7924, 0, 4), "Middle_Proximal_R": Vector3(-92.8823, -10.716, 0.79715), "Ring_Distal_R": Vector3(-41.5452, 0, -3.62544), "Ring_Intermediate_R": Vector3(-47.0576, 0, 4), "Ring_Proximal_R": Vector3(-69.1175, -11.3281, 0), "Thumb_Distal_R": Vector3(-58.9695, 0, 6.39295), "Thumb_Metacarpal_R": Vector3(-11.7799, -13.3429, 0), "Thumb_Proximal_R": Vector3(8.00379, 4.48113, 11.6764)},
		"left": {"adj": [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0], "pos": Vector3(0.00928126, 0.00818388, 0.00392761), "rot": Vector3(-20.7619, -15.0645, -124.208), "scale": 1.0, "apos": Vector3.ZERO, "arot": Vector3.ZERO,
		"bones": {"Index_Distal_R": Vector3(-22.5432, 0, -0.984145), "Index_Intermediate_R": Vector3(-60.0363, 0, -1.84646), "Index_Metacarpal_R": Vector3(-9.45311, 10, -8), "Index_Proximal_R": Vector3(-55.2587, -25, -0.646328), "Little_Distal_R": Vector3(0, 0, 0.114972), "Little_Intermediate_R": Vector3(-61.2844, 0, -1.20161), "Little_Proximal_R": Vector3(-14.7543, -10.7851, -5.62416), "Middle_Distal_R": Vector3(-52.2902, 0, -2.03464), "Middle_Intermediate_R": Vector3(-12.8447, 0, 1.46964), "Middle_Metacarpal_R": Vector3(-7.86843, -1.70871, 1.11975), "Middle_Proximal_R": Vector3(-82.2715, -16.8492, 0.411429), "Ring_Distal_R": Vector3(-71.4276, 0, -1.81496), "Ring_Intermediate_R": Vector3(-3.64194, 0, -4), "Ring_Metacarpal_R": Vector3(-14.9997, 0.763824, -1.89596), "Ring_Proximal_R": Vector3(-60.2205, -5.50313, -12), "Thumb_Distal_R": Vector3(-74.0667, 0, -2.35385), "Thumb_Metacarpal_R": Vector3(-7.9374, -17.4522, 0), "Thumb_Proximal_R": Vector3(9.70105, 12.4261, 0)}}},
	"burner phone~open": {
		"adj": [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0],
		"pos": Vector3(-0.000230681, 0.0137283, 0.00559573), "rot": Vector3(-5.95486, -8.22543, -11.1849), "scale": 0.89,
		"apos": Vector3.ZERO, "arot": Vector3(0, 26, -31.5),
		"bones": {
			"Index_Distal_R": Vector3(-47.254, 0, 2.77942), "Index_Intermediate_R": Vector3(-56.9466, 0, 0),
			"Index_Proximal_R": Vector3(-47.9802, 3.07195, 5.23481), "Little_Distal_R": Vector3(-57.3988, 0, -0.656062),
			"Little_Intermediate_R": Vector3(-57.3743, 0, 4), "Little_Proximal_R": Vector3(-50.7119, 25, -2.63108),
			"Middle_Distal_R": Vector3(-70.0996, 0, 0.99336), "Middle_Intermediate_R": Vector3(-14.0449, 0, 0),
			"Middle_Proximal_R": Vector3(-64.2861, 17.0162, 3.61085), "Ring_Distal_R": Vector3(-29.3464, 0, -1.88341),
			"Ring_Intermediate_R": Vector3(-40.798, 0, 1.1966), "Ring_Proximal_R": Vector3(-60.898, 24.8177, 3.46274),
			"Thumb_Distal_R": Vector3(-5.16471, 0, -0.537119), "Thumb_Metacarpal_R": Vector3(14.3616, -29.7867, -12.5433),
			"Thumb_Proximal_R": Vector3(-3.06598, 2.0806, 0.209488)}}}

func _tune_builtin(key: String) -> Dictionary:
	var b: Dictionary = GRIPS_BUILTIN[key]
	var t := _tune_copy(b)
	if b.has("left"):
		t["left"] = _tune_copy(b["left"])          # (140) a left hand grip of its own
	return t

# (140) A grip that is the built-in one itself (both hands).
func _tune_is_builtin(key: String, t: Dictionary) -> bool:
	if not GRIPS_BUILTIN.has(key):
		return false
	var b := _tune_builtin(key)
	if t.has("left") != b.has("left"):
		return false
	return _tune_same(t, b) and (not t.has("left") or _tune_same(t["left"], b["left"]))

func _grips_seed() -> void:
	for k in GRIPS_BUILTIN:
		if not grip_tunes.has(k):
			grip_tunes[k] = _tune_builtin(k)

# (86) A state's grip with nothing of its own is the item's plain grip.
func _tune_plain(key: String) -> Dictionary:
	var bk := key.get_slice("~", 0)
	return _tune_copy(grip_tunes[bk]) if grip_tunes.has(bk) else _tune_base(bk)

# (82) The grip a new entry of an item starts with (and "Reset item" goes back to): all zero, except the shotgun's: the game's own gun hand.
func _tune_base(key: String) -> Dictionary:
	if GRIPS_BUILTIN.has(key):
		return _tune_builtin(key)                      # (140)
	if key.contains("~"):
		# (86) the grip of a state ("handsaw~open") starts as a copy of the item's plain grip, and goes back to it
		var bk := key.get_slice("~", 0)
		return _tune_copy(grip_tunes[bk]) if grip_tunes.has(bk) else _tune_base(bk)
	var t := _tune_new()
	if key == "shotgun":
		for i in TUNE_ADJ_N:
			t["adj"][i] = float(GUN_ORIG_ADJ[i])
		t["pos"] = GUN_ORIG_POS
		t["rot"] = GUN_ORIG_ROT
		_tune_straighten(t)
	return t

# (83) The euler angles (degrees, the order of _tune_basis) of a basis.
func _tune_euler(b: Basis) -> Vector3:
	var e := b.get_euler(EULER_ORDER_XYZ)
	return Vector3(rad_to_deg(e.x), rad_to_deg(e.y), rad_to_deg(e.z))

# (83) The whole hand + item turn that makes the barrel point straight along the controller (the gun's turn in the hand, "rot", is undone),
# and the whole shift that keeps the gun's grip point where it is. The gun then stays in the hand at its own place and only its direction changes.
func _tune_straighten(t: Dictionary) -> void:
	var pos: Vector3 = t.get("pos", Vector3.ZERO)
	var a_old := _tune_basis(t.get("arot", Vector3.ZERO) as Vector3, false)
	var a_new := _tune_basis(t.get("rot", Vector3.ZERO) as Vector3, false).inverse()
	t["apos"] = (t.get("apos", Vector3.ZERO) as Vector3) + a_old * pos - a_new * pos
	t["arot"] = _tune_euler(a_new).clamp(Vector3.ONE * -180.0, Vector3.ONE * 180.0)

# (83) How far the barrel points off the controller's forward direction (degrees) with a grip.
func _tune_barrel_off(t: Dictionary) -> float:
	var a := _tune_basis(t.get("arot", Vector3.ZERO) as Vector3, false) * _tune_basis(t.get("rot", Vector3.ZERO) as Vector3, false)
	return rad_to_deg((a * Vector3(0.0, 0.0, -1.0)).angle_to(Vector3(0.0, 0.0, -1.0)))

func _tune_hand_changed(t: Dictionary) -> bool:
	for v in (t.get("adj", []) as Array):
		if absf(float(v)) > 0.0001:
			return true
	var bn = t.get("bones", {})
	if bn is Dictionary:
		for k in bn:
			if (bn[k] as Vector3).length() > 0.05:
				return true
	return false

func _tune_is_default(t: Dictionary, key := "") -> bool:
	if key == "shotgun" or key.contains("~"):          # (87) "shotgun~handN": a grip of the second hand, default = the shotgun's own grip
		return not t.has("left") and _tune_same(t, _tune_base(key) if key == "shotgun" else _tune_plain(key))   # (140) a state: the same as the plain grip
	return not t.has("left") and not _tune_hand_changed(t) and (t.get("pos", Vector3.ZERO) as Vector3).length() < 0.00005 \
		and (t.get("rot", Vector3.ZERO) as Vector3).length() < 0.05 and absf(float(t.get("scale", 1.0)) - 1.0) < 0.0005 \
		and (t.get("apos", Vector3.ZERO) as Vector3).length() < 0.00005 and (t.get("arot", Vector3.ZERO) as Vector3).length() < 0.05

# (77) A copy of the grip values of a tune (without the left hand's own grip).
func _tune_copy(t: Dictionary) -> Dictionary:
	var c := _tune_new()
	var a: Array = t.get("adj", [])
	for i in mini(a.size(), TUNE_ADJ_N):
		c["adj"][i] = float(a[i])
	c["pos"] = t.get("pos", Vector3.ZERO)
	c["rot"] = t.get("rot", Vector3.ZERO)
	c["scale"] = float(t.get("scale", 1.0))
	c["apos"] = t.get("apos", Vector3.ZERO)
	c["arot"] = t.get("arot", Vector3.ZERO)
	var bn = t.get("bones", {})
	if bn is Dictionary:
		for k in bn:
			c["bones"][str(k)] = bn[k]
	return c

# The grip values of two tunes are the same (the left hand's own grip is dropped when it is).
func _tune_same(a: Dictionary, b: Dictionary) -> bool:
	var aa: Array = a.get("adj", [])
	var ba: Array = b.get("adj", [])
	for i in TUNE_ADJ_N:
		if absf(float(aa[i] if i < aa.size() else 0.0) - float(ba[i] if i < ba.size() else 0.0)) > 0.0001:
			return false
	if ((a.get("pos", Vector3.ZERO) as Vector3) - (b.get("pos", Vector3.ZERO) as Vector3)).length() > 0.00005:
		return false
	if ((a.get("rot", Vector3.ZERO) as Vector3) - (b.get("rot", Vector3.ZERO) as Vector3)).length() > 0.05:
		return false
	if absf(float(a.get("scale", 1.0)) - float(b.get("scale", 1.0))) > 0.0005:
		return false
	if ((a.get("apos", Vector3.ZERO) as Vector3) - (b.get("apos", Vector3.ZERO) as Vector3)).length() > 0.00005:
		return false
	if ((a.get("arot", Vector3.ZERO) as Vector3) - (b.get("arot", Vector3.ZERO) as Vector3)).length() > 0.05:
		return false
	var ab: Dictionary = a.get("bones", {})
	var bb: Dictionary = b.get("bones", {})
	var keys := {}
	for k in ab:
		keys[k] = true
	for k in bb:
		keys[k] = true
	for k in keys:
		var va: Vector3 = ab.get(k, Vector3.ZERO)
		var vb2: Vector3 = bb.get(k, Vector3.ZERO)
		if (va - vb2).length() > 0.05:
			return false
	return true

# The values of one tune from the file; prefix "" = the right hand's (or the shared) grip, "l_" = the left hand's own.
func _tune_read(cfg: ConfigFile, sec: String, pre: String) -> Dictionary:
	var t := _tune_new()
	var a = cfg.get_value(sec, pre + "adj", [])
	if a is Array:
		for i in mini((a as Array).size(), TUNE_ADJ_N):
			t["adj"][i] = clampf(float(a[i]), -1.0, 1.0)
	var p = cfg.get_value(sec, pre + "pos", Vector3.ZERO)
	if p is Vector3:
		var pm := _tune_pos_max(sec)
		t["pos"] = (p as Vector3).clamp(Vector3.ONE * -pm, Vector3.ONE * pm)
	var r = cfg.get_value(sec, pre + "rot", Vector3.ZERO)
	if r is Vector3:
		t["rot"] = (r as Vector3).clamp(Vector3.ONE * -180.0, Vector3.ONE * 180.0)
	t["scale"] = clampf(float(cfg.get_value(sec, pre + "scale", 1.0)), 0.5, 1.8)
	var ap = cfg.get_value(sec, pre + "apos", Vector3.ZERO)             # (83) the whole hand + item (absent = none)
	if ap is Vector3:
		t["apos"] = (ap as Vector3).clamp(Vector3.ONE * -0.12, Vector3.ONE * 0.12)
	var ar = cfg.get_value(sec, pre + "arot", Vector3.ZERO)
	if ar is Vector3:
		t["arot"] = (ar as Vector3).clamp(Vector3.ONE * -180.0, Vector3.ONE * 180.0)
	var bd = cfg.get_value(sec, pre + "bones", {})
	if bd is Dictionary:
		for k in bd:
			if bd[k] is Vector3:
				t["bones"][str(k)] = (bd[k] as Vector3).clamp(Vector3.ONE * -120.0, Vector3.ONE * 120.0)
	return t

func _tune_write(cfg: ConfigFile, sec: String, pre: String, t: Dictionary) -> void:
	cfg.set_value(sec, pre + "adj", t["adj"])
	cfg.set_value(sec, pre + "pos", t["pos"])
	cfg.set_value(sec, pre + "rot", t["rot"])
	cfg.set_value(sec, pre + "scale", t["scale"])
	if (t.get("apos", Vector3.ZERO) as Vector3).length() > 0.00005:
		cfg.set_value(sec, pre + "apos", t["apos"])
	if (t.get("arot", Vector3.ZERO) as Vector3).length() > 0.05:
		cfg.set_value(sec, pre + "arot", t["arot"])
	var sb := {}
	for bk in (t.get("bones", {}) as Dictionary):
		if ((t["bones"] as Dictionary)[bk] as Vector3).length() > 0.05:
			sb[bk] = (t["bones"] as Dictionary)[bk]
	if not sb.is_empty():
		cfg.set_value(sec, pre + "bones", sb)

func _grips_load() -> void:
	if grips_loaded:
		return
	grips_loaded = true
	grip_tunes.clear()
	var cfg := ConfigFile.new()
	if cfg.load(GRIPS_PATH) != OK:
		_grips_seed()                                  # (140) the built-in grips
		return
	var old := int(cfg.get_value("meta", "version", 1)) < GRIPS_VERSION
	var secs0: Array = Array(cfg.get_sections())
	secs0.sort_custom(func(a, b): return int(str(a).contains("~")) < int(str(b).contains("~")))   # (86) the plain grips first: a state's grip is compared with its plain one
	for sec in secs0:
		if str(sec) == "meta":
			continue
		var t := _tune_read(cfg, str(sec), "")
		if bool(cfg.get_value(sec, "l_own", false)):
			t["left"] = _tune_read(cfg, str(sec), "l_")
		if old:
			t["scale"] = clampf(float(t["scale"]) * GRIP_SCALE_MIGRATE, 0.5, 1.8)
			if t.has("left"):
				t["left"]["scale"] = clampf(float((t["left"] as Dictionary)["scale"]) * GRIP_SCALE_MIGRATE, 0.5, 1.8)
		if not _tune_is_default(t, str(sec)):
			grip_tunes[str(sec)] = t
	_grips_seed()                                      # (140) the built-in grips where nothing is saved
	if old and not grip_tunes.is_empty():
		print("VRBoot: grips: the saved item sizes of the old room are converted once (x", GRIP_SCALE_MIGRATE, ")")
		_grips_save()

# (77) A left hand grip of its own that is the same as the right hand's is no grip of its own.
func _grips_prune() -> void:
	for k in grip_tunes:
		var t: Dictionary = grip_tunes[k]
		if t.has("left") and _tune_same(t, t["left"]):
			t.erase("left")

# (81) "Reset item" in three states: "normal" (one press arms it), "armed" (a second press within TUNER_RESET_ARM_S resets), "undo" (the item
# of the last reset is open again: the button brings the old values back).
func _tuner_reset_id() -> String:
	return tuner_key + "/" + tuner_side

func _tuner_reset_state() -> String:
	if not tuner_undo.is_empty() and str(tuner_undo["key"]) + "/" + str(tuner_undo["side"]) == _tuner_reset_id():
		return "undo"
	if tuner_reset_arm > 0.0 and tuner_reset_for == _tuner_reset_id():
		return "armed"
	return "normal"

func _tuner_reset_do() -> void:
	_grips_save()                                      # what is waiting to be saved goes into the file first, then a dated copy of the file is kept
	_grips_backup("reset")
	tuner_undo = {"key": tuner_key, "side": tuner_side, "tune": _tune_copy(item_tune)}
	tuner_reset_arm = 0.0
	var f := _tune_base(tuner_key)
	if tuner_side == "left" and f.has("left"):
		f = f["left"]                                  # (140) a built-in grip with a left hand of its own: the left hand's part
	f.erase("left")                                    # the hand being reset only
	for k in f:
		item_tune[k] = f[k]
	tuned_dirty = true
	gr_dirty = true
	_grips_save()
	print("VRBoot: grip reset for '", tuner_key, "' (", tuner_side, "); a copy of the saved grips is in ", GRIPS_BACKUP_DIR, ", the button now says Undo reset")

func _tuner_reset_undo() -> void:
	_grips_save()
	_grips_backup("undo")                              # what the undo replaces is kept too
	var t: Dictionary = _tune_copy(tuner_undo["tune"])
	for k in t:
		item_tune[k] = t[k]
	tuner_undo = {}
	tuned_dirty = true
	gr_dirty = true
	_grips_save()
	print("VRBoot: grip reset undone for '", tuner_key, "' (", tuner_side, ")")

# (81) A dated copy of the saved grips file (user data, vr_mod/grips_backup), so that a reset or a slip never costs a grip for good: copy one
# back over vr_grips.cfg (with the game closed) to get those grips again. A copy equal to the newest one is not made again; the newest
# GRIPS_BACKUP_KEEP are kept.
func _grips_backup(why: String) -> void:
	if not FileAccess.file_exists(GRIPS_PATH):
		return
	DirAccess.make_dir_recursive_absolute(GRIPS_BACKUP_DIR)
	var files := Array(DirAccess.get_files_at(GRIPS_BACKUP_DIR))
	files.sort()
	if not files.is_empty() and FileAccess.get_md5(GRIPS_BACKUP_DIR + "/" + str(files[files.size() - 1])) == FileAccess.get_md5(GRIPS_PATH):
		return
	var stamp := Time.get_datetime_string_from_system(false).replace(":", "-").replace("T", "_")
	var dst := "%s/vr_grips.%s.%s.cfg" % [GRIPS_BACKUP_DIR, stamp, why]
	if DirAccess.copy_absolute(GRIPS_PATH, dst) != OK:
		print("VRBoot: could not keep a copy of the saved grips at ", dst)
		return
	files.append(dst.get_file())
	files.sort()
	while files.size() > GRIPS_BACKUP_KEEP:
		DirAccess.remove_absolute(GRIPS_BACKUP_DIR + "/" + str(files[0]))
		files.remove_at(0)

func _grips_save() -> void:
	tuner_save_t = -1.0
	var cfg := ConfigFile.new()
	cfg.set_value("meta", "version", GRIPS_VERSION)
	for k in grip_tunes:
		var t: Dictionary = grip_tunes[k]
		if _tune_is_default(t, str(k)):
			continue
		if _tune_is_builtin(str(k), t):
			continue                                   # (140) the built-in grip itself: not written (it comes back from GRIPS_BUILTIN)
		_tune_write(cfg, str(k), "", t)
		if t.has("left"):
			cfg.set_value(str(k), "l_own", true)
			_tune_write(cfg, str(k), "l_", t["left"])
	DirAccess.make_dir_recursive_absolute(GRIPS_PATH.get_base_dir())
	var err := cfg.save(GRIPS_PATH)
	var secs := Array(cfg.get_sections())
	secs.erase("meta")
	var logged := str(err) + str(secs)
	if logged != grips_log:
		grips_log = logged
		print("VRBoot: grips saved (err ", err, "): ", secs)

# ---- (iteration 87) the second hand's grips on the gun: "shotgun~hand1" ... "shotgun~hand4" (made in the room like any grip; the hand's place on
# the gun is what the grip says). Only a grip that differs from the shotgun's own counts. In the game the free hand takes the shape and the place
# of the nearest one when it comes near, and a squeeze there holds the gun with that grip (17 _gun_sup_update).
func _is_gun_key(k: String) -> bool:
	return k == "shotgun" or k.begins_with("shotgun~")

func _gun2_key(n: int) -> String:
	return "shotgun~hand%d" % n

# The grip n of the second hand for a side: {} = none. (The left hand's own grip when it has one, else the right's.)
func _gun2_tune(n: int, side: String) -> Dictionary:
	_grips_load()
	var t = grip_tunes.get(_gun2_key(n), null)
	if not (t is Dictionary) or _tune_is_default(t as Dictionary, _gun2_key(n)):
		return {}
	if side == "left" and (t as Dictionary).has("left"):
		return (t as Dictionary)["left"]
	return t

# Every grip the second hand has now, for the gun in the hand (gun_prop): [{n, t, rel, reach}], rel = the hand shown on the gun (in gun_prop's
# units, like gun_sup_rel), reach = the hand's reach point on the gun (gun model units).
func _gun2_grips(side: String) -> Array:
	var out: Array = []
	if gun_prop == null or not is_instance_valid(gun_prop):
		return out
	var cut_y := _gun_cut_y()
	for n in range(1, GUN_HAND_N + 1):
		var t := _gun2_tune(n, side)
		if t.is_empty():
			continue
		var pose := _gun_tune_arr(t, side == "left")
		var kk := gun_k / maxf(world_scale, 0.0001)
		var pb: Basis = (pose[1] as Basis) * GUN_TO_HAND * kk
		var rel := (Transform3D(pb, (pose[3] as Vector3) - pb * GUN_MODEL_GRIP)).affine_inverse()
		var rch: Vector3 = rel * Vector3(0.0, 0.0, -0.05)
		if rch.y > cut_y:
			continue                                   # (iteration 107) a grip on the barrel end that has been sawn off: there is nothing to hold
		out.append({"n": n, "t": t, "rel": rel, "reach": rch})
	return out

# The hand shape of that grip on the hand (the "tuned" shape); true when it is there.
func _gun2_ready(hh: Hand, n: int) -> bool:
	if hh == null or not hh.poses.has("tuned"):
		return false
	var t := _gun2_tune(n, hh.side)
	if t.is_empty():
		return false
	var vals := t.duplicate()
	vals.erase("left")
	var sig := _gun2_key(n) + "|" + hh.side + "|" + str(hash(vals))
	var mi := hh.poses["tuned"] as MeshInstance3D
	if str(mi.get_meta("sig", "")) == sig:
		return true
	return _tuned_mesh_make(hh, t, "fist", sig)

# The saved changes of this item ({} = none): the same for every game mode. (77) side "left": the left hand's own grip when it has one.
func _grip_tune_for(iname: String, side := "right", variant := "") -> Dictionary:
	_grips_load()
	var t = null
	if variant != "":
		t = grip_tunes.get(_grip_key(iname) + "~" + variant, null)      # (86) the grip for a state of the item (the open saw); none saved: the plain one
	if not (t is Dictionary):
		t = grip_tunes.get(_grip_key(iname), {})
	if not (t is Dictionary):
		return {}
	if side == "left" and (t as Dictionary).has("left"):
		return (t as Dictionary)["left"]
	return t

# (77) The entry of an item for editing (made when there is none) and the grip a hand edits: the left hand's own when it has one.
func _tune_entry(key: String) -> Dictionary:
	_grips_load()
	if not grip_tunes.has(key):
		grip_tunes[key] = _tune_base(key)
	return grip_tunes[key]

func _tune_side(key: String, side: String) -> Dictionary:
	var t := _tune_entry(key)
	if side == "left" and t.has("left"):
		return t["left"]
	return t


# ------------------------------------------------------------------ the tuned hand shape

# Added to each hand's shapes (hh.poses["tuned"]): empty until a held item has finger changes.
func _tuned_pose_add(hh: Hand, skin: ShaderMaterial) -> void:
	var mi := _make_hand_mi(ArrayMesh.new(), hh.side == "left", skin)
	mi.visible = false
	mi.set_meta("tuned_mat", skin)
	hh.visual.add_child(mi)
	hh.poses["tuned"] = mi
	tuned_dirty = true

# At the end of _item_hold_begin: remember which baked shape this hold starts from, and make the tuned one if fingers were changed.
func _tuned_hand_apply() -> void:
	tuned_base = ""
	if inv_dealer or item_hand == null or not GRIP_BASE.has(item_fist):
		return
	tuned_base = item_fist
	if not item_tune.is_empty() and _tune_hand_changed(item_tune):
		_tuned_hand_refresh()

# (iteration 86) The held item changed its state (the saw opened): the hand shape follows the new grip.
func _tuned_variant_switch() -> void:
	if tuned_base == "":
		return
	item_fist = tuned_base
	if item_tune.is_empty():
		tuned_dirty = false
	else:
		_tuned_hand_refresh()                          # "tuned" again when this grip changes the fingers

func _tuned_hand_refresh() -> void:
	tuned_dirty = false
	var hh := item_hand
	if hh == null or tuned_base == "" or not hh.poses.has("tuned") or item_tune.is_empty():
		return
	if not _tune_hand_changed(item_tune):
		if item_fist == "tuned":
			item_fist = tuned_base                       # all finger values back to 0: the baked shape itself
		return
	if _tuned_mesh_make(hh, item_tune, tuned_base, "item"):
		item_fist = "tuned"

# (77) The hand shape of hh.poses["tuned"] from a grip (the finger values on a baked shape). `sig` says what it was made for.
func _tuned_mesh_make(hh: Hand, t: Dictionary, base: String, sig: String) -> bool:
	if hh == null or not hh.poses.has("tuned") or t.is_empty() or not GRIP_BASE.has(base) or not _rig_load():
		return false
	var arr := _rig_arrays(_rig_pose_q(GRIP_BASE[base], t["adj"] as Array, t.get("bones", {}) as Dictionary), hh.side == "left")
	var mi := hh.poses["tuned"] as MeshInstance3D
	var m := mi.mesh as ArrayMesh
	m.clear_surfaces()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	mi.set_surface_override_material(0, mi.get_meta("tuned_mat") as Material)
	mi.set_meta("sig", sig)
	return true

# (77) The shotgun and the paper letter (grips "shotgun" and "paper" of the grip tuner room): once the grip was changed in the room, the
# game holds them with the room's hand (the fist shape plus the finger values) at the room's place. True when hh holds one of them that
# way; the hand shape is made here, once for each grip value.
func _hold_tuned_ready(hh: Hand, key: String) -> bool:
	if hh == null or not hh.poses.has("tuned"):
		return false
	var t := _grip_tune_for(key, hh.side)
	var vals := t.duplicate()
	vals.erase("left")
	if t.is_empty() or _tune_is_default(vals, key):
		return false                                     # nothing changed: the game's own way of holding it
	var sig := key + "|" + hh.side + "|" + str(hash(vals))
	var mi := hh.poses["tuned"] as MeshInstance3D
	if str(mi.get_meta("sig", "")) == sig:
		return true
	return _tuned_mesh_make(hh, t, "fist", sig)

# (77) Where the shotgun stands in the hand that holds it when its grip was changed in the room: [where the neck of the stock is in the
# grip frame (real metres, x mirrored for the left hand), the turn of the gun from the standard direction (a basis in the grip frame),
# (83) the whole hand + item turn (a basis in the grip frame), (83) where the neck of the stock is in the hand before that whole turn];
# [] = the game's own gun hand as before. The gun stands turned by (whole turn * gun turn); the hand is fixed to the gun as the room shows it
# (so the hand is turned by the whole turn). The whole turn is about the fist point (ITEM_FIST_HOLE), the whole shift then moves everything.
func _gun_tune_pose(hh: Hand) -> Array:
	if hh == null or not _hold_tuned_ready(hh, "shotgun"):
		return []
	return _gun_tune_arr(_grip_tune_for("shotgun", hh.side), hh.side == "left")

# (87) the maths of _gun_tune_pose for any grip of the gun (the main hand's or a second-hand grip)
func _gun_tune_arr(t: Dictionary, left: bool) -> Array:
	var piv := ITEM_FIST_HOLE
	var pos: Vector3 = t.get("pos", Vector3.ZERO)
	var ar := _tune_basis(t.get("arot", Vector3.ZERO) as Vector3, false)
	var hole_rel := piv + pos
	var hole := piv + ar * pos + (t.get("apos", Vector3.ZERO) as Vector3)
	if left:
		hole.x = -hole.x
		hole_rel.x = -hole_rel.x
	return [hole, _tune_basis(t.get("rot", Vector3.ZERO) as Vector3, left), _tune_basis(t.get("arot", Vector3.ZERO) as Vector3, left), hole_rel]


# ------------------------------------------------------------------ the panel

func _tuner_label(root: Control, text: String, pos: Vector2, size: Vector2, fs: int, center := true, wrap := false) -> Label:
	var l := Label.new()
	l.text = text
	l.clip_text = true                               # (iteration 90) a label keeps its place (its text shrinks to fit, see _ui_fit) instead of growing under its neighbour
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.position = pos
	l.size = size
	l.add_theme_font_size_override("font_size", fs)
	l.set_meta("fs0", fs)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(l)
	return l

func _tuner_button_at(root: Control, id: String, text: String, pos: Vector2, size: Vector2, fs := 30) -> Button:
	var b := Button.new()
	b.position = pos
	b.size = size
	b.text = text
	b.add_theme_font_size_override("font_size", fs)
	b.set_meta("fs0", fs)
	b.clip_text = true
	b.focus_mode = Control.FOCUS_NONE
	b.button_down.connect(_tuner_down.bind(id))
	b.button_up.connect(_tuner_up)
	root.add_child(b)
	return b

# (iteration 90) The text of a label or button of the panels shrinks (down to UI_FIT_MIN_FS) until it fits its place: one line the width of the control, a wrapping
# label its height. Done again only when the text or the size changed. Nothing is cut off, nothing runs under the control next to it.
func _ui_fit(c: Control) -> void:
	if not c.has_meta("fs0"):
		return
	var txt := (c as Label).text if c is Label else (c as Button).text
	var key := txt + "|" + str(c.size)
	if str(c.get_meta("fit_key", "")) == key:
		return
	var f: Font = c.get_theme_font("font")
	if f == null:
		return
	c.set_meta("fit_key", key)
	var fs := int(c.get_meta("fs0"))
	var wrap := c is Label and (c as Label).autowrap_mode != TextServer.AUTOWRAP_OFF
	var pad := 24.0 if c is Button else 6.0
	while fs > UI_FIT_MIN_FS:
		if wrap:
			if f.get_multiline_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, c.size.x - pad, fs).y <= c.size.y - 4.0:
				break
		elif f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x <= c.size.x - pad:
			break
		fs -= 1
	c.add_theme_font_size_override("font_size", fs)

func _ui_fit_tree(n: Node) -> void:
	for ch in n.get_children():
		if ch is Label or ch is Button:
			_ui_fit(ch as Control)
		elif ch.get_child_count() > 0:
			_ui_fit_tree(ch)

# - [value] + at (x, y), width w (label of lw first)
func _tuner_row(root: Control, id: String, text: String, x: float, y: float, lw: float, w: float) -> Array:
	if lw > 0.0:
		_tuner_label(root, text, Vector2(x, y), Vector2(lw, 52), 26, false)
	var bx := x + lw
	var bw := 58.0
	var bm := _tuner_button_at(root, id + "-", "-", Vector2(bx, y), Vector2(bw, 52), 34)
	tuner_vals[id] = _tuner_label(root, "0", Vector2(bx + bw + 2.0, y), Vector2(w - lw - bw * 2.0 - 4.0, 52), 26)
	var bp := _tuner_button_at(root, id + "+", "+", Vector2(bx + w - lw - bw, y), Vector2(bw, 52), 34)
	return [bm, bp]

func _tuner_make() -> void:
	if tuner_vp != null:
		return
	tuner_vp = SubViewport.new()
	tuner_vp.name = "VRBootTunerUI"
	tuner_vp.size = TUNER_PX
	tuner_vp.disable_3d = true
	tuner_vp.transparent_bg = false
	tuner_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(tuner_vp)
	var th := Theme.new()
	th.default_font = _game_font()
	th.default_font_size = 28
	th.set_stylebox("normal", "Button", _box(UI_BLACK, UI_WHITE, 3))
	th.set_stylebox("hover", "Button", _box(UI_LIME, UI_LIME, 3))
	th.set_stylebox("pressed", "Button", _box(UI_WHITE, UI_WHITE, 3))
	th.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	th.set_color("font_color", "Button", UI_WHITE)
	th.set_color("font_hover_color", "Button", UI_BLACK)
	th.set_color("font_pressed_color", "Button", UI_BLACK)
	th.set_color("font_color", "Label", UI_WHITE)
	var root := Control.new()
	root.theme = th
	root.size = Vector2(TUNER_PX)
	tuner_vp.add_child(root)
	var frame := ColorRect.new()
	frame.color = UI_WHITE
	frame.size = Vector2(TUNER_PX)
	root.add_child(frame)
	var bg := ColorRect.new()
	bg.color = UI_BLACK
	bg.position = Vector2(6, 6)
	bg.size = Vector2(TUNER_PX) - Vector2(12, 12)
	root.add_child(bg)
	tuner_title = _tuner_label(root, "GRIP", Vector2(0, 8), Vector2(TUNER_PX.x, 46), 38)
	_tuner_label(root, "saved by itself, the same grip in every mode", Vector2(0, 52), Vector2(TUNER_PX.x, 28), 21)
	_tuner_label(root, "FINGERS", Vector2(24, 88), Vector2(130, 36), 24, false)
	_tuner_label(root, "curl", Vector2(160, 88), Vector2(270, 36), 24)
	_tuner_label(root, "tip", Vector2(450, 88), Vector2(270, 36), 24)
	for i in TUNER_FINGER_ROWS.size():
		var y := 128.0 + float(i) * 60.0
		_tuner_label(root, str(TUNER_FINGER_ROWS[i][1]), Vector2(24, y), Vector2(130, 52), 26, false)
		_tuner_row(root, "c%d" % i, "", 160.0, y, 0.0, 270.0)
		if i < 5:
			_tuner_row(root, "t%d" % i, "", 450.0, y, 0.0, 270.0)
	_tuner_label(root, "ITEM IN HAND", Vector2(24, 496), Vector2(300, 36), 24, false)
	var left_ids := ["pf", "pu", "pp", "sz"]
	var right_ids := ["rx", "ry", "rz"]
	for i in left_ids.size():
		_tuner_row(root, str(left_ids[i]), str(TUNER_ITEM_ROWS[left_ids[i]][0]), 24.0, 540.0 + float(i) * 60.0, 120.0, 350.0)
	for i in right_ids.size():
		_tuner_row(root, str(right_ids[i]), str(TUNER_ITEM_ROWS[right_ids[i]][0]), 386.0, 540.0 + float(i) * 60.0, 120.0, 350.0)
	# (83) the whole hand + item (the shotgun: the barrel is made to point straight ahead of the controller); (97) every item has the turn and the shift of the whole palm
	_tuner_label(root, "WHOLE PALM + ITEM", Vector2(24, 788), Vector2(300, 36), 24, false)
	tuner_whole_label = _tuner_label(root, "turns the palm and the item together", Vector2(330, 788), Vector2(406, 36), 18, false)
	tuner_aim_btns.clear()
	tuner_whole_btns.clear()
	var aim_left := ["wf", "wu", "wp"]
	var aim_right := ["wx", "wy", "wz"]
	for i in aim_left.size():
		tuner_whole_btns.append_array(_tuner_row(root, str(aim_left[i]), str(TUNER_ITEM_ROWS[aim_left[i]][0]), 24.0, 830.0 + float(i) * 60.0, 120.0, 350.0))
	for i in aim_right.size():
		tuner_whole_btns.append_array(_tuner_row(root, str(aim_right[i]), str(TUNER_ITEM_ROWS[aim_right[i]][0]), 386.0, 830.0 + float(i) * 60.0, 120.0, 350.0))
	tuner_aim_label = _tuner_label(root, "", Vector2(24, 1012), Vector2(712, 40), 24)
	tuner_aim_btns.append(_tuner_button_at(root, "gr:straight", "Straighten gun", Vector2(24, 1058), Vector2(350, 62), 26))
	tuner_aimline_btn = _tuner_button_at(root, "gr:aimline", "", Vector2(386, 1058), Vector2(350, 62), 26)
	tuner_aim_btns.append(tuner_aimline_btn)
	tuner_step_btn = _tuner_button_at(root, "step", "", Vector2(24, 1150), Vector2(230, 62), 26)
	tuner_reset_btn = _tuner_button_at(root, "reset", "Reset item", Vector2(265, 1150), Vector2(230, 62), 26)
	tuner_close_btn = _tuner_button_at(root, "close", "Close", Vector2(506, 1150), Vector2(230, 62), 26)
	var shader := Shader.new()
	shader.code = PAUSE_SHADER.replace("render_mode unshaded, cull_disabled;", "render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;")
	tuner_mat = ShaderMaterial.new()
	tuner_mat.shader = shader
	tuner_mat.render_priority = 102
	tuner_mat.set_shader_parameter("tex", tuner_vp.get_texture())
	var quad := QuadMesh.new()
	quad.size = TUNER_WORLD
	tuner_quad = MeshInstance3D.new()
	tuner_quad.name = "VRBootTunerQuad"
	tuner_quad.mesh = quad
	tuner_quad.material_override = tuner_mat
	tuner_quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tuner_quad.visible = false
	fx_root.add_child(tuner_quad)

# The value of a control: curl "c<digit>", tip "t<digit>", position "pf"/"pu"/"pp" (forward, up, toward the palm; right-hand
# grip axes -z, y, -x), turn "rx"/"ry"/"rz" (degrees about the grip's axes), size "sz".
func _tuner_get(id: String) -> float:
	var t := item_tune
	if t.is_empty():
		return 0.0
	if id.begins_with("c"):
		return float(t["adj"][int(id.substr(1)) * 2])
	if id.begins_with("t"):
		return float(t["adj"][int(id.substr(1)) * 2 + 1])
	if id.begins_with("j"):                              # (76) the selected joint: bend, side, twist (degrees)
		var jv: Vector3 = (t["bones"] as Dictionary).get(room_joint, Vector3.ZERO) if room_joint != "" else Vector3.ZERO
		return jv.x if id == "jb" else (jv.y if id == "js" else jv.z)
	var p: Vector3 = t["pos"]
	var r: Vector3 = t["rot"]
	var wp: Vector3 = t.get("apos", Vector3.ZERO)
	var wr: Vector3 = t.get("arot", Vector3.ZERO)
	match id:
		"wf":
			return -wp.z
		"wu":
			return wp.y
		"wp":
			return -wp.x
		"wx":
			return wr.x
		"wy":
			return wr.y
		"wz":
			return wr.z
		"pf":
			return -p.z
		"pu":
			return p.y
		"pp":
			return -p.x
		"rx":
			return r.x
		"ry":
			return r.y
		"rz":
			return r.z
		"sz":
			return float(t["scale"])
	return 0.0

func _tuner_set(id: String, v: float) -> void:
	var t := item_tune
	if t.is_empty():
		return
	if id.begins_with("c") or id.begins_with("t"):
		t["adj"][int(id.substr(1)) * 2 + (0 if id.begins_with("c") else 1)] = clampf(v, -1.0, 1.0)
		tuned_dirty = true
		gr_dirty = true
		return
	if id.begins_with("j"):
		if room_joint == "" or not rig_axes.has(room_joint) or tuned_base == "" or not GRIP_BASE.has(tuned_base):
			return
		var bones: Dictionary = t["bones"]
		var jv: Vector3 = bones.get(room_joint, Vector3.ZERO)
		if id == "jb":
			jv.x = v
		elif id == "js":
			jv.y = v
		else:
			jv.z = v
		bones[room_joint] = _joint_clamp(room_joint, jv, _rig_pose_q(GRIP_BASE[tuned_base], t["adj"]))
		tuned_dirty = true
		gr_dirty = true
		return
	var row: Array = TUNER_ITEM_ROWS.get(id, [])
	if row.is_empty():
		return
	var lo := float(row[3])
	var hi := float(row[4])
	if id == "pf" or id == "pu" or id == "pp":
		hi = _tune_pos_max(tuner_key)                # (90) a second-hand grip may stand far from the gun's neck
		lo = -hi
	v = clampf(v, lo, hi)
	var p: Vector3 = t["pos"]
	var r: Vector3 = t["rot"]
	var wp: Vector3 = t.get("apos", Vector3.ZERO)
	var wr: Vector3 = t.get("arot", Vector3.ZERO)
	match id:
		"wf":
			wp.z = -v
		"wu":
			wp.y = v
		"wp":
			wp.x = -v
		"wx":
			wr.x = v
		"wy":
			wr.y = v
		"wz":
			wr.z = v
		"pf":
			p.z = -v
		"pu":
			p.y = v
		"pp":
			p.x = -v
		"rx":
			r.x = v
		"ry":
			r.y = v
		"rz":
			r.z = v
		"sz":
			t["scale"] = v
	t["pos"] = p
	t["rot"] = r
	t["apos"] = wp
	t["arot"] = wr
	gr_dirty = true

func _tuner_step(id: String) -> float:
	var fi := 0 if tuner_fine else 1
	if id.begins_with("c") or id.begins_with("t"):
		return float(TUNER_ADJ_STEP[fi])
	if id.begins_with("j"):
		return 2.0 if tuner_fine else 8.0
	var st := float((TUNER_ITEM_ROWS[id] as Array)[1 + fi])
	if (id == "pf" or id == "pu" or id == "pp") and tuner_key.begins_with("shotgun~hand"):
		st *= 2.0                                    # (90) the places of a second hand are further apart
	return st

func _tuner_nudge(id: String, dir: int) -> void:
	if not grip_room_open or item_tune.is_empty():
		return
	if id == "ha":
		_gr_hand_nudge(dir)                          # (90) the second hand along the gun (41_grip_room.gd)
		return
	if id == "sz" and _is_gun_key(tuner_key):
		return                                       # (77) the gun is held at its own size
	_tuner_set(id, snappedf(_tuner_get(id) + float(dir) * _tuner_step(id), 0.0001))
	tuner_save_t = 0.8
	_tuner_refresh()

func _tuner_text(id: String) -> String:
	var v := _tuner_get(id)
	if id.begins_with("j"):
		return "-" if room_joint == "" else "%+d deg" % int(roundf(v))
	if id.begins_with("c") or id.begins_with("t"):
		return "%+d %%" % int(roundf(v * 100.0))
	var row: Array = TUNER_ITEM_ROWS[id]
	var shown := v * float(row[6])
	if id.begins_with("w"):
		if item_tune.is_empty():
			return "-"
		if id == "wx" or id == "wy" or id == "wz":
			return "%+.1f" % shown + str(row[5])
	return ("%d" % int(roundf(shown)) if id == "sz" else "%+d" % int(roundf(shown))) + str(row[5])

func _tuner_refresh() -> void:
	if tuner_vp == null:
		return
	for id in tuner_vals:
		(tuner_vals[id] as Label).text = _tuner_text(str(id))
	tuner_title.text = "GRIP: " + tuner_key.replace("~", " / ").to_upper() + (" - LEFT HAND" if tuner_side == "left" else "")
	tuner_step_btn.text = "Step: small" if tuner_fine else "Step: big"
	if tuner_reset_btn != null:
		tuner_reset_btn.text = {"normal": "Reset item", "armed": "Press again!", "undo": "Undo reset"}[_tuner_reset_state()]
	var gun := _is_gun_key(tuner_key) and not item_tune.is_empty()
	for b in tuner_aim_btns:
		(b as Button).disabled = not gun
	for b in tuner_whole_btns:
		(b as Button).disabled = item_tune.is_empty()           # (97) the whole palm rows work for every item
	if tuner_aimline_btn != null:
		tuner_aimline_btn.text = "Aim line: on" if tuner_aimline else "Aim line: off"
	if tuner_whole_label != null:
		tuner_whole_label.text = "only turns the view: a second hand ignores it" if tuner_key.begins_with("shotgun~hand") else ("turns hand and gun together" if _is_gun_key(tuner_key) else "turns the palm and the item together")
	if tuner_aim_label != null:
		tuner_aim_label.text = ("barrel is %.1f deg off straight ahead" % _tune_barrel_off(item_tune)) if gun else "(Straighten gun and the aim line are for the shotgun)"

# A press on a panel button: the action at once; a - / + button repeats while it is held.
func _tuner_down(id: String) -> void:
	if id.begins_with("gr:"):
		_gr_down(id.substr(3))                       # (76) a button of the grip tuner room's panels
		return
	match id:
		"step":
			tuner_fine = not tuner_fine
			_tuner_refresh()
		"reset":
			# (81) one press only arms it (the label asks for a second one), and a reset can be undone: the values it took away are kept
			match _tuner_reset_state():
				"normal":
					tuner_reset_arm = TUNER_RESET_ARM_S
					tuner_reset_for = _tuner_reset_id()
				"armed":
					_tuner_reset_do()
				"undo":
					_tuner_reset_undo()
			_tuner_refresh()
		"close":
			_gr_leave("Close button")
		_:
			if id.length() >= 2:
				var dir := 1 if id.ends_with("+") else -1
				_tuner_nudge(id.substr(0, id.length() - 1), dir)
				tuner_rep_id = id
				tuner_rep_t = 0.0

func _tuner_up() -> void:
	tuner_rep_id = ""

# (79) the in-game tuner (a panel for the held item, opened from the pause menu) is gone: the room (41_grip_room.gd) is the one place where grips are set.

# (iteration 92) The grip in use for a held item, checked once 0.5 s after it was taken (the log line is the evidence when a hold "does not follow the
# grip tuner"): the shape the hand really shows, the finger values' shape, and how far the item is from where the saved grip puts it. A hand whose
# "tuned" shape was made for something else meanwhile (the gun's or the letter's grip) gets the item's own again.
func _hold_check() -> void:
	var hh := item_hand
	if hh == null or item_node == null or not is_instance_valid(item_node) or inv_dealer or grip_room_open:
		item_check_node = null
		return
	if item_t < 0.5:
		return
	if tuned_base != "" and not item_tune.is_empty() and hh.poses.has("tuned") and _tune_hand_changed(item_tune):
		var mi := hh.poses["tuned"] as MeshInstance3D
		if str(mi.get_meta("sig", "")) != "item" or item_fist != "tuned":
			_tuned_hand_refresh()
			print("VRBoot: the '", item_name, "' hand shape was not the grip's: made again from the saved grip")
	if item_check_node == item_node:
		return
	item_check_node = item_node
	var want := _item_hold_xf(hh)
	var got := (item_node as Node3D).global_transform
	var mm := (got.origin - want.origin).length() / maxf(world_scale, 0.0001) * 1000.0
	print("VRBoot: hold check: '", item_name, "' in the ", hh.side, " hand shows the shape '", hh.pose, "' (fist '", item_fist, "', base '", tuned_base,
		"'), grip pos ", (item_tune.get("pos", Vector3.ZERO) as Vector3).snapped(Vector3.ONE * 0.001), " turn ", (item_tune.get("rot", Vector3.ZERO) as Vector3).snapped(Vector3.ONE * 0.1),
		" size ", snappedf(float(item_tune.get("scale", 1.0)), 0.001), ", the item is ", snappedf(mm, 0.1), " mm off that grip")

# Every frame (vr_boot.gd): the hand shape follows the finger values, a held button repeats, the changes are saved a moment after the last one.
func _tuner_tick(delta: float) -> void:
	if tuned_dirty and item_hand != null:
		_tuned_hand_refresh()
	_hold_check()
	if not grip_room_open:
		return
	if tuner_reset_arm > 0.0:
		tuner_reset_arm -= delta
		if tuner_reset_arm <= 0.0:
			tuner_reset_arm = 0.0
			_tuner_refresh()
	if tuner_rep_id != "":
		tuner_rep_t += delta
		if tuner_rep_t >= TUNER_REPEAT_S:
			tuner_rep_t -= TUNER_REPEAT_GAP_S
			_tuner_nudge(tuner_rep_id.substr(0, tuner_rep_id.length() - 1), 1 if tuner_rep_id.ends_with("+") else -1)
	if tuner_save_t >= 0.0:
		tuner_save_t -= delta
		if tuner_save_t < 0.0:
			_grips_save()
	if pause_mat != null and tuner_mat != null:
		for pn in ["bcs", "aces_on", "retro"]:
			tuner_mat.set_shader_parameter(pn, pause_mat.get_shader_parameter(pn))
