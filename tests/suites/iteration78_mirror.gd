extends SceneTree
# (iteration 78) the left hand holds an item as the mirror image of the right hand's hold: the same face of the item outward (the cigarette
# pack used to show its back in the left hand, the handcuffs their other side), the held point mirrored, with the grip tuner's changes too;
# the room shows the left hand's grip on a mirrored bench so that what is set there is what the hand holds.
var vb
var mark_c := {}

func _initialize():
	vb = load("@MOD@").new()
	root.add_child(vb); vb.set_process(false); vb.set_physics_process(false)
	vb.fx_root = Node3D.new(); root.add_child(vb.fx_root)
	vb.origin = XROrigin3D.new(); vb.xr_cam = XRCamera3D.new(); vb.origin.add_child(vb.xr_cam); root.add_child(vb.origin)
	vb.left_hand = vb._make_hand("left", Color.BLUE)
	vb.right_hand = vb._make_hand("right", Color.RED)
	vb._make_dot()
	vb._make_pause()
	vb._load_hand_resources()
	vb._rebuild_hand_visuals()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(vb.GRIPS_PATH))
	vb.world_scale = 1.0
	vb.xr_cam.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 1.5, 0.0))
	var lh = vb.left_hand
	var rh = vb.right_hand
	lh.was_active = true
	rh.was_active = true
	rh.grip.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.3, 1.2, -0.3))
	lh.grip.global_transform = Transform3D(Basis.IDENTITY, Vector3(-0.3, 1.2, -0.3))
	vb.grip_size_match = true
	var scene := Node3D.new(); scene.name = "main"; root.add_child(scene)
	vb.cur_scene = scene
	var keys := ["beer", "cigarettes", "expired medicine", "magnifying glass", "adrenaline", "handcuffs", "handsaw"]
	# M1: the directions of the item's own axes (a: forward, b: up the fist, c: its flat face) in the grip's frame, right and left
	for k in keys:
		var r: Dictionary = _hold(k, rh)
		var l: Dictionary = _hold(k, lh)
		print("M1 ", k, ": right a/b/c ", _v(r["a"]), _v(r["b"]), _v(r["c"]), " left ", _v(l["a"]), _v(l["b"]), _v(l["c"]))
	# M2: the same face outward: the middle of the item's flat face (c) is at the mirror image of the right hand's place; the held point is at the mirror image of the fist's place
	var same := {}
	var held := {}
	for k in keys:
		var r2: Dictionary = _hold(k, rh)
		var l2: Dictionary = _hold(k, lh)
		var mr: Vector3 = (r2["xf"] as Transform3D) * (r2["mark"] as Vector3) - rh.grip.global_transform.origin
		var ml: Vector3 = (l2["xf"] as Transform3D) * (l2["mark"] as Vector3) - lh.grip.global_transform.origin
		same[k] = (Vector3(-ml.x, ml.y, ml.z) - mr).length() < 0.0001
		var gr: Vector3 = (r2["xf"] as Transform3D) * (r2["grasp"] as Vector3) - rh.grip.global_transform.origin
		var gl: Vector3 = (l2["xf"] as Transform3D) * (l2["grasp"] as Vector3) - lh.grip.global_transform.origin
		held[k] = (Vector3(-gl.x, gl.y, gl.z) - gr).length() < 0.0001
	print("M2 the same face outward in both hands: ", same, " (want true for all but the handsaw, which keeps the other face)")
	print("M3 the held point is the mirror image of the right hand's: ", held, " (want true for all)")
	# M4: the same with a changed grip (the left hand follows the right's grip, mirrored)
	vb.grip_tunes["cigarettes"] = vb._tune_new()
	vb.grip_tunes["cigarettes"]["pos"] = Vector3(0.01, 0.02, -0.01)
	vb.grip_tunes["cigarettes"]["rot"] = Vector3(10.0, 25.0, -15.0)
	vb.grip_tunes["cigarettes"]["scale"] = 1.1
	vb.grip_tunes["handcuffs"] = vb._tune_new()
	vb.grip_tunes["handcuffs"]["pos"] = Vector3(-0.01, 0.0, 0.02)
	vb.grip_tunes["handcuffs"]["rot"] = Vector3(-20.0, 5.0, 30.0)
	var same_t := {}
	for k in ["cigarettes", "handcuffs"]:
		var r3: Dictionary = _hold(k, rh)
		var l3: Dictionary = _hold(k, lh)
		var worst := 0.0
		for q in _probes(r3["mark"] as Vector3, r3["dims"] as Vector3):
			var pr: Vector3 = (r3["xf"] as Transform3D) * q - rh.grip.global_transform.origin
			var pq: Vector3 = (l3["xf"] as Transform3D) * _mirror_pt(k, q, r3) - lh.grip.global_transform.origin
			worst = maxf(worst, (Vector3(-pq.x, pq.y, pq.z) - pr).length())
		same_t[k] = worst < 0.0001
	print("M4 with the grip tuner's changes, the left hand's item is the right hand's mirror image (every probe point of the item, the symmetric box): ", same_t, " (want true, true)")
	vb.grip_tunes.clear()
	# M5: the table: each item turns over about one of its own axes
	print("M5 the item mirror table: ", vb.ITEM_MIRROR, ", the reflection for the cigarettes ", vb._item_mirror_s("cigarettes") * Vector3(1.0, 2.0, 3.0), " (want (-1, 2, 3)), the handcuffs ", vb._item_mirror_s("handcuffs") * Vector3(1.0, 2.0, 3.0), " (want (1, 2, -3)), the handsaw ", (vb._item_mirror_s("handsaw") * Vector3(1.0, 2.0, 3.0)).snapped(Vector3.ONE * 0.001), " (want (1, -2, 3))")
	# R: the room
	var bait := Node3D.new(); bait.name = "VRBootBeacon"; vb.fx_root.add_child(bait)
	vb.grip_room_open = false
	print("R1 the room opens: ", vb._gr_open(), " (want true)")
	vb._gr_select("cigarettes")
	var det_r: float = vb._gr_bench_xf().basis.determinant()
	var lt: Dictionary = vb._tune_new()
	lt["pos"] = Vector3(0.012, -0.006, 0.01)
	lt["rot"] = Vector3(8.0, -20.0, 12.0)
	vb.grip_tunes["cigarettes"]["left"] = lt
	vb._gr_set_side("left")
	var det_l: float = vb._gr_bench_xf().basis.determinant()
	print("R2 the bench is a right hand and turned into its mirror image for the left hand's grip: determinant ", snappedf(det_r, 0.01) > 0.0, " (want true) then ", snappedf(det_l, 0.01) < 0.0, " (want true)")
	# the left hand's item on the bench: the real item in the left hand's frame is what the game holds (grip-local coordinates, mirror of the bench's own)
	var room_l: Transform3D = vb._gr_item_local()
	var rs: Vector3 = vb.item_scale
	var bench_xf: Transform3D = vb._gr_bench_xf()
	var par := Node3D.new(); scene.add_child(par)
	par.scale = Vector3.ONE * vb.gr_k0
	var mi := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = vb.ITEM_GRIP["cigarettes"][0]; mi.mesh = bm; par.add_child(mi)
	var keep_hand = vb.item_hand
	vb.item_hand = lh
	vb._item_hold_begin(par, "cigarettes")
	var game_l: Transform3D = vb._item_hold_xf(lh)
	var gl_origin: Vector3 = lh.grip.global_transform.origin
	var worst2 := 0.0
	for q in _probes(Vector3(0.0, 0.0885 * 0.5, 0.0), vb.ITEM_GRIP["cigarettes"][0]):
		var pg: Vector3 = game_l * q - gl_origin               # the game: in the left hand's grip frame
		var pr2: Vector3 = room_l * q                          # the room: in the bench's frame (a right hand's)
		worst2 = maxf(worst2, (Vector3(-pr2.x, pr2.y, pr2.z) - pg).length())
	print("R3 the room's left grip puts the cigarette pack where the game's left hand holds it: worst mismatch ", snappedf(worst2 * 1000.0, 0.01), " mm (want 0)")
	vb.item_hand = null
	par.queue_free()
	# R4: dragging the item with a controller in the room: the item ends up where the controller took it, for both hands
	vb._gr_select("cigarettes")
	var sides := {}
	for sd in ["right", "left"]:
		vb._gr_set_side(sd)
		vb._gr_refresh()
		var c0 := Transform3D(Basis.IDENTITY, vb.gr_item.global_transform.origin + Vector3(0.05, 0.0, 0.1))
		rh.grip.global_transform = c0
		var gs := {"kind": "item", "c0": c0, "w0": vb.gr_item.global_transform}
		var mv := Transform3D(Basis(Vector3(0.3, 1.0, 0.2).normalized(), deg_to_rad(25.0)), c0.origin + Vector3(0.03, -0.02, 0.04))
		rh.grip.global_transform = mv
		var want: Transform3D = (mv * c0.affine_inverse()) * (gs["w0"] as Transform3D)
		vb._gr_move_item(rh, gs)
		vb._gr_refresh()
		var got: Transform3D = vb.gr_item.global_transform
		sides[sd] = [snappedf((got.origin - want.origin).length() * 1000.0, 0.01), snappedf((got.basis.orthonormalized().get_rotation_quaternion().angle_to(want.basis.orthonormalized().get_rotation_quaternion())) * 57.2958, 0.01)]
		rh.grip.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.3, 1.2, -0.3))
	print("R4 the item dragged in the room ends up where the hand took it (mm, degrees): right ", sides["right"], " left ", sides["left"], " (want [0, 0] for both)")
	vb._gr_leave()
	vb.grip_tunes.clear()
	vb.grips_loaded = false
	DirAccess.remove_absolute(ProjectSettings.globalize_path(vb.GRIPS_PATH))
	quit()

# Holds a box (the item's single-player size) in a hand: {xf, a, b, c (the item's axes in the grip's frame), mark (the middle of its c face), grasp, dims}.
func _hold(key: String, hh) -> Dictionary:
	var dims: Vector3 = (vb.ITEM_GRIP[key][0] as Vector3)
	var par := Node3D.new(); root.add_child(par)
	var mi := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = dims; mi.mesh = bm; par.add_child(mi)
	vb.item_hand = hh
	vb._item_hold_begin(par, key)
	var xf: Transform3D = vb._item_hold_xf(hh)
	var spec: Array = vb.ITEM_HOLD[key]
	var a: Vector3 = (spec[1] as Vector3).normalized()
	var b: Vector3 = (spec[2] as Vector3).normalized()
	var c: Vector3 = a.cross(b).normalized()
	var out := {"xf": xf, "a": (xf.basis * a).normalized(), "b": (xf.basis * b).normalized(), "c": (xf.basis * c).normalized(),
		"mark": c * (absf(c.x) * dims.x + absf(c.y) * dims.y + absf(c.z) * dims.z) * 0.5, "grasp": vb.item_grasp, "dims": dims}
	vb.item_hand = null
	par.queue_free()
	return out

func _v(v: Vector3) -> String:
	return str((v.snapped(Vector3.ONE * 0.01) + Vector3.ZERO)) + " "

# Points over the box: the middle, the middle of every face and the corners (the box is the same on both sides of each of its middle planes).
func _probes(mark: Vector3, dims: Vector3) -> Array:
	var out: Array = [Vector3.ZERO, mark]
	for sx in [-0.5, 0.5]:
		for sy in [-0.5, 0.5]:
			for sz in [-0.5, 0.5]:
				out.append(Vector3(sx * dims.x, sy * dims.y, sz * dims.z))
	return out

# The point of the left hand's item that stands for the right hand's item's point q: the point turned over about the middle of the item's axis
# (the box is the same on both sides of its middle planes, so the real item is held where the mirror image of the right one would be).
func _mirror_pt(key: String, q: Vector3, _r: Dictionary) -> Vector3:
	return vb._item_mirror_s(key) * q
