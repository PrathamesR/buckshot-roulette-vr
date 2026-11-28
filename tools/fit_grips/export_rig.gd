# Bakes the mod's hand shapes from the rigged hand of Godot XR Tools (MIT, see assets_src/hands/LICENSE.xrtools.txt).
# Run: godot --headless --path <project dir> -s bake_hands.gd   (reads res://xrt/..., writes res://out/R_<shape>.res and landmarks.txt)
extends SceneTree

const SRC_DIR := "res://xrt/"
const OUT_DIR := "res://out/"
const FINGERS := ["Thumb", "Index", "Middle", "Ring", "Little"]
const BONES := ["Metacarpal", "Proximal", "Intermediate", "Distal"]   # (the thumb has no Intermediate)

# The shapes: the pose each digit takes from the library (slerp between two by t). "base" is every digit not listed (and the palm).
const SHAPES := {
	"open": {"base": ["Default pose"]},
	"relaxed": {"base": ["Default pose", "Grip", 0.30], "thumb": ["Default pose", "Grip", 0.45]},
	"trigger_rest": {"base": ["Default pose", "Grip", 0.45], "index": ["Default pose", "Grip", 0.20]},
	"trigger": {"base": ["Default pose", "Grip", 0.45], "index": ["Default pose", "Grip", 0.70]},
	"point": {"base": ["Sign_Point"]},
	"finger_gun": {"base": ["Sign_Point"], "thumb": ["Thumb"]},
	"thumbsup": {"base": ["Thumb"]},
	"flip": {"base": ["Middle"]},
	"fist": {"base": ["Grip Shaft"]},
	"cig": {"base": ["Grip Shaft"], "index": ["Straight", "Peace", 0.20], "middle": ["Straight", "Peace", 0.20]},
	"pinch": {"base": ["Pinch Tight"]},
	"tab": {"base": ["Straight"], "thumb": ["Straight", "Grip Shaft", 0.5]},
}

# Where the hand sits in the controller's grip frame (-Z forward, +Y thumb up, palm turned to -X): the orientation of the game's
# open dealer hand (its palm normal and finger line, measured in iteration 41-43), 0.19 m long like it, its palm middle on the grip point.
const TARGET_F := Vector3(0.1418899, -0.0525, -0.9885)     # fingers
const TARGET_N := Vector3(-0.927017, 0.343190, -0.151194)  # palm normal (out of the palm)
const HAND_LEN_M := 0.19
const ANCHOR_FWD_M := 0.0475                               # the grip point lies this far in front of the wrist cut

var sk: Skeleton3D
var mi: MeshInstance3D
var rot_cache := {}

func _load_hand() -> void:
	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	doc.append_from_file(SRC_DIR + "model/Hand_low_R.gltf", st)
	var scene: Node = doc.generate_scene(st)
	var stack := [scene]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Skeleton3D: sk = n
		if n is MeshInstance3D: mi = n
		for c in n.get_children(): stack.append(c)

func _anim_rots(name: String) -> Dictionary:
	if rot_cache.has(name):
		return rot_cache[name]
	var anim: Animation = load(SRC_DIR + "animations/right/" + name + ".res")
	var d := {}
	for t in anim.get_track_count():
		if anim.track_get_type(t) == Animation.TYPE_ROTATION_3D:
			d[str(anim.track_get_path(t)).get_slice(":", 1)] = anim.rotation_track_interpolate(t, 0.0)
	rot_cache[name] = d
	return d

func _bone_names_of(digit: String) -> Array:
	var out := []
	for b in BONES:
		var nm := "%s_%s_R" % [digit, b]
		if sk.find_bone(nm) >= 0:
			out.append(nm)
	return out

func _pose(shape: Dictionary) -> void:
	sk.reset_bone_poses()
	var rest := {}
	for i in sk.get_bone_count():
		rest[sk.get_bone_name(i)] = sk.get_bone_rest(i).basis.get_rotation_quaternion()
	var digits := {"palm": ["Wrist_R", "Palm_R"]}
	for f in FINGERS:
		digits[f.to_lower()] = _bone_names_of(f)
	for key in digits:
		var spec: Array = shape.get(key, shape["base"])
		var a := _anim_rots(str(spec[0]))
		var b := a
		var w := 0.0
		if spec.size() == 3:
			b = _anim_rots(str(spec[1]))
			w = float(spec[2])
		for nm in digits[key]:
			var qa: Quaternion = a.get(nm, rest[nm])
			var qb: Quaternion = b.get(nm, rest[nm])
			sk.set_bone_pose_rotation(sk.find_bone(nm), qa.slerp(qb, w))
	sk.force_update_all_bone_transforms()

func _skinned() -> PackedVector3Array:
	var skin: Skin = mi.skin
	var a := mi.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var bones = a[Mesh.ARRAY_BONES]
	var wts = a[Mesh.ARRAY_WEIGHTS]
	var mats: Array = []
	for j in skin.get_bind_count():
		var bi := sk.find_bone(skin.get_bind_name(j))
		if bi < 0:
			bi = skin.get_bind_bone(j)
		mats.append(sk.get_bone_global_pose(bi) * skin.get_bind_pose(j))
	var out := PackedVector3Array()
	out.resize(v.size())
	for i in v.size():
		var p := Vector3.ZERO
		var ws := 0.0
		for k in 4:
			var w: float = wts[i * 4 + k]
			if w <= 0.0: continue
			p += (mats[int(bones[i * 4 + k])] as Transform3D) * v[i] * w
			ws += w
		out[i] = p / maxf(ws, 0.0001)
	return out

func _gpos(name: String) -> Vector3:
	return sk.get_bone_global_pose(sk.find_bone(name)).origin

func _normals(v: PackedVector3Array, idx: PackedInt32Array) -> PackedVector3Array:
	var key := {}
	var accum := []
	var vid := PackedInt32Array()
	vid.resize(v.size())
	for i in v.size():
		var k := Vector3i(roundi(v[i].x * 20000.0), roundi(v[i].y * 20000.0), roundi(v[i].z * 20000.0))
		if not key.has(k):
			key[k] = accum.size()
			accum.append(Vector3.ZERO)
		vid[i] = key[k]
	var vol := 0.0
	var t := 0
	while t + 2 < idx.size():
		var a := v[idx[t]]
		var b := v[idx[t + 1]]
		var c := v[idx[t + 2]]
		var fn := (b - a).cross(c - a)
		vol += fn.dot((a + b + c) / 3.0)
		for q in 3:
			accum[vid[idx[t + q]]] = (accum[vid[idx[t + q]]] as Vector3) + fn
		t += 3
	var sgn := 1.0 if vol > 0.0 else -1.0
	var out := PackedVector3Array()
	out.resize(v.size())
	for i in v.size():
		out[i] = ((accum[vid[i]] as Vector3) * sgn).normalized()
	return out


func _q(q: Quaternion) -> Array:
	return [q.x, q.y, q.z, q.w]

func _initialize() -> void:
	_load_hand()
	var a0 := mi.mesh.surface_get_arrays(0)
	var out := {}
	var bones := []
	for i in sk.get_bone_count():
		var r := sk.get_bone_rest(i)
		bones.append({"name": sk.get_bone_name(i), "parent": sk.get_bone_parent(i), "basis": [r.basis.x.x, r.basis.x.y, r.basis.x.z, r.basis.y.x, r.basis.y.y, r.basis.y.z, r.basis.z.x, r.basis.z.y, r.basis.z.z], "origin": [r.origin.x, r.origin.y, r.origin.z]})
	out["bones"] = bones
	var skin: Skin = mi.skin
	var binds := []
	for j in skin.get_bind_count():
		var bi := sk.find_bone(skin.get_bind_name(j))
		if bi < 0:
			bi = skin.get_bind_bone(j)
		var bp := skin.get_bind_pose(j)
		binds.append({"bone": bi, "basis": [bp.basis.x.x, bp.basis.x.y, bp.basis.x.z, bp.basis.y.x, bp.basis.y.y, bp.basis.y.z, bp.basis.z.x, bp.basis.z.y, bp.basis.z.z], "origin": [bp.origin.x, bp.origin.y, bp.origin.z]})
	out["binds"] = binds
	var v: PackedVector3Array = a0[Mesh.ARRAY_VERTEX]
	var vv := []
	for p in v: vv.append([p.x, p.y, p.z])
	out["verts"] = vv
	var bb = a0[Mesh.ARRAY_BONES]
	var ww = a0[Mesh.ARRAY_WEIGHTS]
	var bl := []
	var wl := []
	for i in bb.size(): bl.append(int(bb[i]))
	for i in ww.size(): wl.append(float(ww[i]))
	out["bones_idx"] = bl
	out["weights"] = wl
	var idx: PackedInt32Array = a0[Mesh.ARRAY_INDEX]
	var il := []
	for i in idx: il.append(int(i))
	out["index"] = il
	# animations (rotation tracks, first key)
	var anims := {}
	var dir := DirAccess.open(SRC_DIR + "animations/right/")
	for fn in dir.get_files():
		if fn.ends_with(".res"):
			var nm := fn.get_basename()
			var d := _anim_rots(nm)
			var rec := {}
			for k in d: rec[k] = _q(d[k])
			anims[nm] = rec
	out["anims"] = anims
	# frame data like the bake: f, n, t, rot, anchor, scale
	_pose({"base": ["Default pose"]})
	var wrist := _gpos("Wrist_R")
	var f := (_gpos("Middle_Tip_R") - wrist).normalized()
	var t0 := _gpos("Thumb_Metacarpal_R") - _gpos("Little_Metacarpal_R")
	var t := (t0 - f * t0.dot(f)).normalized()
	var mid_rest := _gpos("Middle_Intermediate_R")
	_pose({"base": ["Grip"]})
	var disp := _gpos("Middle_Intermediate_R") - mid_rest
	var n := (disp - f * disp.dot(f) - t * disp.dot(t)).normalized()
	var tf := TARGET_F.normalized()
	var tn := (TARGET_N - tf * TARGET_N.dot(tf)).normalized()
	var tt := tf.cross(tn)
	var nat := Basis(f, n, t)
	var tgt := Basis(tf, tn, tt)
	var rot: Basis = tgt * nat.transposed()
	_pose({"base": ["Default pose"]})
	var tip_mid := _gpos("Middle_Tip_R")
	var back := 1.0e9
	for p in _skinned():
		back = minf(back, (p - wrist).dot(f))
	var total := (tip_mid - wrist).dot(f) - back
	var scale := HAND_LEN_M / total
	var lat := 0.5 * ((_gpos("Thumb_Metacarpal_R") - wrist).dot(t) + (_gpos("Little_Metacarpal_R") - wrist).dot(t))
	var anchor := wrist + f * (back + ANCHOR_FWD_M / scale) + t * lat
	out["rot"] = [rot.x.x, rot.x.y, rot.x.z, rot.y.x, rot.y.y, rot.y.z, rot.z.x, rot.z.y, rot.z.z]
	out["anchor"] = [anchor.x, anchor.y, anchor.z]
	out["scale"] = scale
	# reference: native skinned verts of two shapes for validating the python replica
	var ref := {}
	for shape in ["fist", "point"]:
		_pose(SHAPES[shape] if SHAPES.has(shape) else {"base": ["Default pose"]})
		var sv := _skinned()
		var l := []
		for p in sv: l.append([p.x, p.y, p.z])
		ref[shape] = l
	out["ref"] = ref
	var fa := FileAccess.open("res://out/rig.json", FileAccess.WRITE)
	fa.store_string(JSON.stringify(out))
	fa.close()
	quit()
