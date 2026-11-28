# Bakes the mod's hand shapes from the rigged hand of Godot XR Tools (MIT, see assets/hands/LICENSE). How: copy addons/godot-xr-tools/hands/model and /animations from XR Tools to res://xrt/ of a scratch Godot 4.1 project, put this script next to it, run it, copy out/R_*.res to assets/hands/.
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
	"point": {"base": ["Sign_Point"], "thumb": ["Grip"]},        # (85) the thumb folds in like the fist's; the library's Sign_Point leaves it stretched out
	"finger_gun": {"base": ["Sign_Point"], "thumb": ["Thumb"]},
	"thumbsup": {"base": ["Thumb"]},
	"flip": {"base": ["Middle"]},
	"fist": {"base": ["Grip"]},                                  # (74) a real closed fist; was "Grip Shaft", a loose C round a rod
	# (74) the shapes that hold an item, fitted offline by tools/fit_grips.py (library poses, blended by the numbers found there)
	"g_beer": {"base": ["Cup"]},
	"g_cigarettes": {"base": ["Grip", "Grip 1", 0.30]},
	"g_medicine": {"base": ["Grip", "Grip 1", 0.63]},
	"g_cuffs": {"base": ["Grip", "Grip 1", 0.78]},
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

func _initialize() -> void:
	_load_hand()
	var a0 := mi.mesh.surface_get_arrays(0)
	var idx: PackedInt32Array = a0[Mesh.ARRAY_INDEX]
	# the frame: fingers f, thumb side t, palm normal n (the way the fingers curl)
	_pose({"base": ["Default pose"]})
	var wrist := _gpos("Wrist_R")
	var f := (_gpos("Middle_Tip_R") - wrist).normalized()
	var t0 := _gpos("Thumb_Metacarpal_R") - _gpos("Little_Metacarpal_R")
	var t := (t0 - f * t0.dot(f)).normalized()
	var mid_rest := _gpos("Middle_Intermediate_R")
	_pose({"base": ["Grip"]})
	var disp := _gpos("Middle_Intermediate_R") - mid_rest
	var n := (disp - f * disp.dot(f) - t * disp.dot(t)).normalized()
	print("BAKE frame: f ", f, " t ", t, " n ", n, "  t x f . n = ", t.cross(f).dot(n), " (want +1: a right hand)")
	# native -> grip frame
	var tf := TARGET_F.normalized()
	var tn := (TARGET_N - tf * TARGET_N.dot(tf)).normalized()
	var tt := tf.cross(tn)
	var nat := Basis(f, n, t)            # columns
	var tgt := Basis(tf, tn, tt)
	var rot: Basis = tgt * nat.transposed()
	_pose({"base": ["Default pose"]})
	var tip_mid := _gpos("Middle_Tip_R")
	
	# wrist cut = the mesh's back end along f
	var back := 1.0e9
	for p in _skinned():
		back = minf(back, (p - wrist).dot(f))
	var total := (tip_mid - wrist).dot(f) - back
	var scale := HAND_LEN_M / total
	var lat := 0.5 * ((_gpos("Thumb_Metacarpal_R") - wrist).dot(t) + (_gpos("Little_Metacarpal_R") - wrist).dot(t))
	var anchor := wrist + f * (back + ANCHOR_FWD_M / scale) + t * lat
	print("BAKE hand length ", total, " m -> scale ", scale, " anchor ", anchor)
	var lm := FileAccess.open(OUT_DIR + "landmarks.txt", FileAccess.WRITE)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	for shape in SHAPES:
		_pose(SHAPES[shape])
		var v := _skinned()
		var nm := _normals(v, idx)
		var gv := PackedVector3Array()
		var gn := PackedVector3Array()
		gv.resize(v.size())
		gn.resize(v.size())
		for i in v.size():
			gv[i] = rot * ((v[i] - anchor) * scale)
			gn[i] = (rot * nm[i]).normalized()
		var arr: Array = []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = gv
		arr[Mesh.ARRAY_NORMAL] = gn
		arr[Mesh.ARRAY_INDEX] = idx
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var err := ResourceSaver.save(m, OUT_DIR + "R_%s.res" % shape)
		var line: String = "%s" % shape
		for jn in ["Thumb_Tip_R", "Index_Tip_R", "Middle_Tip_R", "Ring_Tip_R", "Little_Tip_R", "Thumb_Distal_R", "Index_Distal_R", "Index_Proximal_R", "Middle_Proximal_R", "Wrist_R"]:
			var q: Vector3 = rot * ((_gpos(jn) - anchor) * scale)
			line += " %s=(%.4f,%.4f,%.4f)" % [jn.trim_suffix("_R"), q.x, q.y, q.z]
		lm.store_line(line)
		print("BAKE ", shape, " save err ", err)
		# text dump for the viewer (grip frame, file frame (x, -z, y))
		var f2 := FileAccess.open(OUT_DIR + "view_R_%s.txt" % shape, FileAccess.WRITE)
		f2.store_line("%d %d" % [gv.size(), idx.size()])
		for p in gv: f2.store_line("%f %f %f" % [p.x, -p.z, p.y])
		for i in idx: f2.store_line(str(i))
		f2.close()
	lm.close()
	quit()
