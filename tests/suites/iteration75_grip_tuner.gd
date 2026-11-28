extends SceneTree
# (iteration 75) the grip tuner: the hand rig skinned in GDScript matches the baked hand shapes, the finger values move the
# fingers the right way and stay natural, one saved grip per item for every mode, the hold maths, the panel and its pointer.
var vb
func _arr_of(sh: String) -> Array:
	return (vb.pose_meshes["R_" + sh] as ArrayMesh).surface_get_arrays(0)
func _max_mm(a: PackedVector3Array, b: PackedVector3Array) -> float:
	var d := 0.0
	for i in a.size():
		d = maxf(d, a[i].distance_to(b[i]) * 1000.0)
	return d
func _zero() -> Array:
	var a := []
	a.resize(12)
	a.fill(0.0)
	return a
func _mk_item(spawn: Node3D, size: Vector3) -> Node3D:
	var par := MeshInstance3D.new(); spawn.add_child(par)
	var ind = load("@MOCKS@/mock_ind29.gd").new(); par.add_child(ind)
	var vis := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = size; vis.mesh = bm; par.add_child(vis)
	return par
func _btns(n: Node, out: Array) -> void:
	for c in n.get_children():
		if c is Button:
			out.append(c)
		_btns(c, out)
func _initialize():
	vb = load("@MOD@").new()
	root.add_child(vb); vb.set_process(false); vb.set_physics_process(false)
	vb.fx_root = Node3D.new(); root.add_child(vb.fx_root)
	vb.origin = XROrigin3D.new(); vb.xr_cam = XRCamera3D.new(); vb.origin.add_child(vb.xr_cam); root.add_child(vb.origin)
	vb.left_hand = vb._make_hand("left", Color.BLUE)
	vb.right_hand = vb._make_hand("right", Color.RED)
	vb._load_hand_resources()
	vb._rebuild_hand_visuals()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(vb.GRIPS_PATH))
	# R1: the rig loads
	print("R1 rig loaded: ", vb._rig_load(), " (want true)")
	# R2: the rig, posed as each baked item shape, gives that shape's mesh (vertices in mm, normals in degrees)
	var worst := 0.0
	var worst_n := 0.0
	var same_idx := true
	for sh in vb.GRIP_BASE:
		var arr: Array = vb._rig_arrays(vb._rig_pose_q(vb.GRIP_BASE[sh], _zero()), false)
		var ref: Array = _arr_of(sh)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var rn: PackedVector3Array = ref[Mesh.ARRAY_NORMAL]
		worst = maxf(worst, _max_mm(v, ref[Mesh.ARRAY_VERTEX]))
		var ang := 0.0
		for i in v.size():
			ang += rad_to_deg(n[i].angle_to(rn[i]))
		worst_n = maxf(worst_n, ang / v.size())
		same_idx = same_idx and (arr[Mesh.ARRAY_INDEX] as PackedInt32Array) == (ref[Mesh.ARRAY_INDEX] as PackedInt32Array) and v.size() == 603
	print("R2 the five baked item shapes made at run time: vertices within 0.05 mm ", worst < 0.05, " (want true), normals within 3 degrees ", worst_n < 3.0, " (want true), same triangles ", same_idx, " (want true)")
	# A: the finger values
	var all_closed := _zero()
	var all_open := _zero()
	for i in 5:
		all_closed[i * 2] = 1.0
		all_open[i * 2] = -1.0
	var fist: Array = vb._rig_arrays(vb._rig_pose_q(["Default pose"], all_closed), false)
	var opened: Array = vb._rig_arrays(vb._rig_pose_q(["Grip"], all_open), false)
	print("A1 every curl +100 % from the open hand is the fist: ", _max_mm(fist[Mesh.ARRAY_VERTEX], _arr_of("fist")[Mesh.ARRAY_VERTEX]) < 0.05, " (want true); every curl -100 % from the fist is the open hand: ", _max_mm(opened[Mesh.ARRAY_VERTEX], (vb.pose_meshes["R_open"] as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]) < 0.05, " (want true)")
	var d := []
	for c in [-1.0, -0.5, 0.0, 0.5, 1.0]:
		var a := _zero()
		a[2] = c
		d.append(vb._rig_bone_grip(vb._rig_pose_q(vb.GRIP_BASE["g_beer"], a), "Index_Tip_R").length())
	print("A2 the index fingertip comes toward the palm as its curl goes up: ", d[0] > d[1] and d[1] > d[2] and d[2] > d[3] and d[3] > d[4], " (want true)")
	var base_q: Array = vb._rig_pose_q(vb.GRIP_BASE["g_beer"], _zero())
	var tip_adj := _zero()
	tip_adj[3] = 0.6
	var tip_q: Array = vb._rig_pose_q(vb.GRIP_BASE["g_beer"], tip_adj)
	var mid_move: float = vb._rig_bone_grip(base_q, "Index_Intermediate_R").distance_to(vb._rig_bone_grip(tip_q, "Index_Intermediate_R")) * 1000.0
	var tip_move: float = vb._rig_bone_grip(base_q, "Index_Tip_R").distance_to(vb._rig_bone_grip(tip_q, "Index_Tip_R")) * 1000.0
	print("A3 index tip value: the joint before the last two stays (", snappedf(mid_move, 0.01), " mm, want 0), the fingertip moves (", tip_move > 3.0, " want true)")
	var mid_adj := _zero()
	mid_adj[4] = 0.5
	var mq: Array = vb._rig_pose_q(vb.GRIP_BASE["g_beer"], mid_adj)
	var palm_adj := _zero()
	palm_adj[10] = 0.5
	var pq: Array = vb._rig_pose_q(vb.GRIP_BASE["g_beer"], palm_adj)
	var idx_still: float = vb._rig_bone_grip(base_q, "Index_Tip_R").distance_to(vb._rig_bone_grip(mq, "Index_Tip_R")) * 1000.0
	var mid_tip: float = vb._rig_bone_grip(base_q, "Middle_Tip_R").distance_to(vb._rig_bone_grip(mq, "Middle_Tip_R")) * 1000.0
	var palm_idx: float = vb._rig_bone_grip(base_q, "Index_Tip_R").distance_to(vb._rig_bone_grip(pq, "Index_Tip_R")) * 1000.0
	print("A4 fingers are independent (middle curl leaves the index tip ", snappedf(idx_still, 0.01), " mm, want 0; moves its own tip ", mid_tip > 5.0, " want true); the palm value moves the fingers with it: ", palm_idx > 2.0, " (want true)")
	var rq: Array = vb._rig_pose_q(vb.GRIP_BASE["g_cuffs"], mid_adj)
	var ra: Array = vb._rig_arrays(rq, false)
	var la: Array = vb._rig_arrays(rq, true)
	var rv: PackedVector3Array = ra[Mesh.ARRAY_VERTEX]
	var lv: PackedVector3Array = la[Mesh.ARRAY_VERTEX]
	var mir := true
	for i in rv.size():
		mir = mir and absf(rv[i].x + lv[i].x) < 0.00001 and absf(rv[i].y - lv[i].y) < 0.00001
	var ri: PackedInt32Array = ra[Mesh.ARRAY_INDEX]
	var li: PackedInt32Array = la[Mesh.ARRAY_INDEX]
	print("A5 the left hand is the right one mirrored (vertices ", mir, ", triangle order turned ", li[1] == ri[2] and li[2] == ri[1] and li[0] == ri[0], "): want true true")
	# S: the saved grips, one per item for every mode
	vb.world_scale = 1.0
	vb.regime_big = false
	print("S1 nothing saved yet: ", vb._grip_tune_for("beer").is_empty(), " (want true); the multiplayer magnifier is the single-player magnifying glass: ", vb._grip_key("magnifier"), " (want magnifying glass)")
	var scene := Node3D.new(); root.add_child(scene)
	var rh = vb.right_hand
	var lh = vb.left_hand
	rh.grip.global_transform = Transform3D(Basis.IDENTITY, Vector3(0, 1, 0))
	lh.grip.global_transform = Transform3D(Basis.IDENTITY, Vector3(0, 1, 0))
	rh.was_active = true
	lh.was_active = true
	var beer := _mk_item(scene, Vector3(0.18, 0.1015, 0.099))
	vb.item_hand = rh
	vb._item_hold_begin(beer, "beer")
	print("S2 the beer without changes: shape ", vb.item_fist, " (want g_beer), tune ", vb.item_tune.is_empty(), " (want true), size ", snappedf(vb.item_scale.x, 0.001), " (want 1)")
	# the tuner opens on it, a finger is changed, the shape is made
	vb.item_node = beer
	vb.item_br = null
	vb._grips_load()
	vb.tuner_key = vb._grip_key("beer")
	vb.item_tune = vb._tune_side(vb.tuner_key, rh.side)
	vb._tuner_make()
	vb.grip_room_open = true                            # (79) the panel's edits run while the room is open (the room itself is tested in iteration76_grip_room)
	print("S3 the panel edits the held beer: the room flag ", vb.grip_room_open, " (want true), the item's tune is the stored one ", vb.item_tune == vb.grip_tunes["beer"], " (want true)")
	vb._tuner_nudge("c1", 1)
	vb._tuner_nudge("c1", 1)
	vb._tuner_nudge("t1", -1)
	vb._tuner_tick(0.016)
	var tmi: MeshInstance3D = rh.poses["tuned"]
	print("S4 index curl +8 %, tip -4 %: the hand shape is now ", vb.item_fist, " (want tuned), made of ", (tmi.mesh as ArrayMesh).get_surface_count(), " surface (want 1) with ", ((tmi.mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size(), " vertices (want 603)")
	rh.holding = true
	print("S5 holding: ", vb._choose_pose(rh), " (want tuned); the other hand: ", vb._choose_pose(lh), " (want relaxed)")
	rh.holding = false
	vb._tuner_nudge("c1", -1)
	vb._tuner_nudge("c1", -1)
	vb._tuner_nudge("t1", 1)
	vb._tuner_tick(0.016)
	print("S6 all finger values back to 0: the baked shape again: ", vb.item_fist, " (want g_beer)")
	# position, turn and size (right-hand grip axes: forward = -z, up = y, toward the palm = -x)
	vb._tuner_nudge("pf", 1)
	vb._tuner_nudge("pu", 1)
	vb._tuner_nudge("pp", 1)
	vb._tuner_nudge("pp", 1)
	var t: Dictionary = vb.item_tune
	print("S7 forward, up, to palm x2 by 1 mm: pos ", (t["pos"] as Vector3).snapped(Vector3.ONE * 0.0001), " (want (-0.002, 0.001, -0.001))")
	vb._tuner_nudge("sz", 1)
	vb._tuner_nudge("rz", 1)
	vb.tuner_fine = false
	vb._tuner_nudge("ry", -1)
	vb.tuner_fine = true
	print("S8 size +1 %, roll +2 deg, yaw -10 deg (big step): scale ", t["scale"], " (want 1.01), rot ", (t["rot"] as Vector3).snapped(Vector3.ONE * 0.01), " (want (0, -10, 2)); text ", vb._tuner_text("sz"), " | ", vb._tuner_text("rz"), " | ", vb._tuner_text("pp"), " | ", vb._tuner_text("c1"))
	for i in 40:
		vb._tuner_nudge("pf", 1)
		vb._tuner_nudge("c3", 1)
		vb._tuner_nudge("rx", 1)
	print("S9 the values stop at their limits: forward ", snappedf(vb._tuner_get("pf"), 0.001), " (want 0.041), curl ", vb._tuner_get("c3"), " (want 1.0), pitch ", vb._tuner_get("rx"), " (want 80)")
	# H: the hold maths
	vb.item_rb = Basis.IDENTITY
	vb.item_grasp = Vector3.ZERO
	vb.item_shift = Vector3.ZERO
	vb.item_scale = Vector3.ONE
	vb.item_tune = {}
	var plain_r: Transform3D = vb._item_hold_xf(rh)
	var plain_l: Transform3D = vb._item_hold_xf(lh)
	vb.item_tune = {"pos": Vector3(0.01, 0.0, 0.0), "rot": Vector3.ZERO, "scale": 1.0}
	var sr: Transform3D = vb._item_hold_xf(rh)
	var sl: Transform3D = vb._item_hold_xf(lh)
	print("H1 a position change of +10 mm along the grip's x: the right hand's item moves ", ((sr.origin - plain_r.origin) * 1000.0).snapped(Vector3.ONE * 0.1), " mm, the left hand's ", ((sl.origin - plain_l.origin) * 1000.0).snapped(Vector3.ONE * 0.1), " mm (want (10, 0, 0) and (-10, 0, 0): mirrored)")
	vb.item_grasp = Vector3(0.05, 0.02, -0.03)
	vb.item_tune = {"pos": Vector3.ZERO, "rot": Vector3(30.0, 45.0, 60.0), "scale": 1.3}
	var hole_r: Vector3 = vb.ITEM_FIST_HOLE
	var hole_l := Vector3(-hole_r.x, hole_r.y, hole_r.z)
	var xr: Transform3D = vb._item_hold_xf(rh)
	var xl: Transform3D = vb._item_hold_xf(lh)
	print("H2 turned 30/45/60 and 1.3 times as big: the held point of the item stays at the fist's middle: right ", (xr * vb.item_grasp - (rh.grip.global_position + hole_r)).length() < 0.00001, " left ", (xl * vb.item_grasp - (lh.grip.global_position + hole_l)).length() < 0.00001, " (want true true); size ", snappedf(xr.basis.x.length(), 0.001), " (want 1.3)")
	var mr: Basis = vb._tune_basis(Vector3(0, 0, 90), true)
	var rr: Basis = vb._tune_basis(Vector3(0, 0, 90), false)
	print("H3 a roll of +90 turns the right hand's item ", (rr * Vector3.RIGHT).snapped(Vector3.ONE * 0.01), " and the left hand's the mirror image ", (mr * Vector3.RIGHT).snapped(Vector3.ONE * 0.01), " (want (0, 1, 0) and (0, -1, 0))")
	# Z: the size match
	var ref: Vector3 = vb.ITEM_GRIP["beer"][0]
	var f0: Array = vb._item_grip_pick("beer", ref)
	var f1: Array = vb._item_grip_pick("beer", ref * 0.8)
	var f2: Array = vb._item_grip_pick("beer", ref * 0.4)
	var f3: Array = vb._item_grip_pick("beer", ref * 1.02)
	print("Z1 size factors: single-player size ", f0[2], ", 0.8 of it ", snappedf(float(f1[2]), 0.001), ", 0.4 of it ", snappedf(float(f2[2]), 0.001), " (no limit now), within 3 % ", f3[2], " (want 1.0 1.25 2.5 1.0: iteration 85 raised the upper limit from 1.5)")
	vb.item_hand = rh
	var small := _mk_item(scene, ref * 0.8)
	vb.item_tune = {}
	vb.grip_size_match = true
	vb._item_hold_begin(small, "beer")
	var on: float = vb.item_scale.x
	vb.grip_size_match = false
	vb._item_hold_begin(small, "beer")
	var off: float = vb.item_scale.x
	vb.grip_size_match = true
	print("Z2 a multiplayer-size beer (0.8) is held at ", snappedf(on, 0.001), " times with the size match on (want 1.25), ", snappedf(off, 0.001), " with it off (want 1)")
	# P: the panel
	var rbtn := []
	_btns(vb.tuner_vp, rbtn)
	var inside := true
	var overlap := 0
	for i in rbtn.size():
		var r: Rect2 = Rect2((rbtn[i] as Button).position, (rbtn[i] as Button).size)
		inside = inside and Rect2(Vector2.ZERO, Vector2(vb.TUNER_PX)).encloses(r)
		for j in range(i + 1, rbtn.size()):
			if r.intersects(Rect2((rbtn[j] as Button).position, (rbtn[j] as Button).size)):
				overlap += 1
	print("P1 the panel: ", rbtn.size(), " buttons (want 3 + 2 x (6 + 5 + 7) + 14 (the whole hand + gun part, 83) = 53), all inside it: ", inside, " (want true), overlapping: ", overlap, " (want 0), values shown: ", vb.tuner_vals.size(), " (want 18 + 6 = 24)")
	# a click on the "+" of the middle finger's curl (pushed into the panel's viewport like the room does): the value goes up
	var target: Button
	for b in rbtn:
		if (b as Button).text == "+" and absf((b as Button).position.y - 248.0) < 1.0 and (b as Button).position.x < 450.0:
			target = b
	var pc: Vector2 = target.position + target.size * 0.5
	vb.item_tune = vb.grip_tunes["beer"]
	var before: float = vb._tuner_get("c2")
	for kind in ["move", "down", "up"]:
		var ev: InputEvent
		if kind == "move":
			var mm := InputEventMouseMotion.new()
			mm.position = pc
			mm.global_position = pc
			ev = mm
		else:
			var mb := InputEventMouseButton.new()
			mb.button_index = MOUSE_BUTTON_LEFT
			mb.pressed = kind == "down"
			mb.position = pc
			mb.global_position = pc
			mb.button_mask = MOUSE_BUTTON_MASK_LEFT if kind == "down" else 0
			ev = mb
		vb.tuner_vp.push_input(ev, true)
	print("P4 a click on the middle finger's curl +: ", snappedf(vb._tuner_get("c2") - before, 0.001), " (want 0.04)")
	# a held button repeats
	vb.tuner_rep_id = "c2+"
	vb.tuner_rep_t = 0.0
	var b2: float = vb._tuner_get("c2")
	vb._tuner_tick(0.5)
	vb._tuner_tick(0.1)
	print("P5 a held + button repeats after 0.4 s: ", vb._tuner_get("c2") > b2 + 0.039, " (want true), a released one does not: ", (func(): vb._tuner_up(); var x: float = vb._tuner_get("c2"); vb._tuner_tick(1.0); return x == vb._tuner_get("c2")).call(), " (want true)")
	vb.grip_room_open = false
	vb._grips_prune()
	vb._grips_save()
	print("P7 saved: ", FileAccess.file_exists(vb.GRIPS_PATH), " (want true)")
	vb.grips_loaded = false
	vb.grip_tunes.clear()
	var again: Dictionary = vb._grip_tune_for("beer")
	print("P8 loaded again: scale ", snappedf(float(again["scale"]), 0.001), ", forward ", snappedf(-(again["pos"] as Vector3).z, 0.001), ", middle curl ", snappedf(float(again["adj"][4]), 0.001), ", the other items untouched: ", vb._grip_tune_for("handsaw").is_empty(), " (want true)")
	# reset: back to the built-in grip, and the section leaves the file
	vb.item_hand = rh
	vb.item_node = beer
	vb.tuner_key = vb._grip_key("beer")
	vb.item_tune = vb._tune_side(vb.tuner_key, rh.side)
	vb.grip_room_open = true
	vb._tuner_down("reset")
	vb._tuner_down("reset")                          # (81) the first press arms it, the second resets
	var cfg := ConfigFile.new()
	cfg.load(vb.GRIPS_PATH)
	print("P9 reset: the item's values are the defaults ", vb._tune_is_default(vb.item_tune), " (want true), the file has no beer section: ", not cfg.has_section("beer"), " (want true)")
	vb.grip_room_open = false
	# M: the pause menu's buttons
	vb._make_pause()
	vb.item_hand = null
	vb._pause_open()
	print("M1 the pause menu has no in-game grip tuner button any more: ", not vb.pause_btns.has("tuner"), " (want true), the room button is there: ", vb.pause_btns.has("room"), " (want true), still paused: ", vb.pause_open, " (want true)")
	var last: Button = vb.pause_btns["gripsize:1"]
	print("M2 the pause menu's item size choice fits in the panel: ", Rect2(Vector2.ZERO, Vector2(vb.pause_size)).encloses(last.get_global_rect()), " (want true), buttons ", vb.pause_btns.size(), " (want 33: 142 adds the two Playtest buttons), choice: ", last.text)
	vb._pause_pressed("gripsize:1")
	print("M3 'As the table's' turns the match off: ", vb.grip_size_match, " (want false)")
	vb.grip_size_match = true
	quit()
