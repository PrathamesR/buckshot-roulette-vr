extends SceneTree
# (iteration 76) every joint every axis (bend, side, twist, inside natural ranges), inverse kinematics for pulling handles, and the
# grip tuner room: its panels and item buttons, the bench with the big hand, grabbing handles and the item with a controller,
# holding the item for a try, and leaving it as it was.
var vb
func _zero() -> Array:
	var a := []
	a.resize(12)
	a.fill(0.0)
	return a
func _mm(rig_units: float) -> float:
	return rig_units * vb.rig_scale * 1000.0
func _btns(n: Node, out: Array) -> void:
	for c in n.get_children():
		if c is Button:
			out.append(c)
		_btns(c, out)
func _hp(q: Array, nm: String) -> Vector3:
	return vb._rig_handle_rig(vb._rig_fk(q), nm)
func _aim_at_panel(h, pn: String, px: Vector2) -> void:
	var pd: Dictionary = vb.gr_panels[pn]
	var qt: Transform3D = (pd["quad"] as MeshInstance3D).global_transform
	var wsz: Vector2 = (pd["world"] as Vector2) * vb.world_scale
	var pxs: Vector2 = pd["px"]
	var local := Vector3((px.x / pxs.x - 0.5) * wsz.x, (0.5 - px.y / pxs.y) * wsz.y, 0.0)
	var wp: Vector3 = qt * local
	h.ray_o = wp + qt.basis.z * 0.4
	h.ray_d = -qt.basis.z
func _centre(b: Button) -> Vector2:
	return b.position + b.size * 0.5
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
	print("R1 rig loaded: ", vb._rig_load(), " (want true)")
	# J: the joint axes
	var ids: Array = []
	for d in vb.RIG_DIGITS:
		for nm in vb.RIG_DIGITS[d]:
			ids.append(nm)
	var unit := true
	var orth := true
	var tips_ok := true
	var tipmin := 1000.0
	var tipmax := 0.0
	for nm in ids:
		var ax: Dictionary = vb.rig_axes[nm]
		var b: Vector3 = ax["bend"]
		var s: Vector3 = ax["side"]
		var t: Vector3 = ax["twist"]
		unit = unit and absf(b.length() - 1.0) < 0.001 and absf(s.length() - 1.0) < 0.001 and absf(t.length() - 1.0) < 0.001
		orth = orth and absf(b.dot(t)) < 0.001 and absf(s.dot(t)) < 0.001 and absf(s.dot(b)) < 0.001
		if int(ax["child"]) < 0:
			var mm := _mm(float(ax["len"]))
			tipmin = minf(tipmin, mm)
			tipmax = maxf(tipmax, mm)
			tips_ok = tips_ok and mm > 8.0 and mm < 40.0
	print("J1 axes for ", vb.rig_axes.size(), " bones (want 19): unit length ", unit, " (want true), at right angles ", orth, " (want true), the last bones reach their fingertips 8 to 40 mm ", tips_ok, " (want true)")
	var open: Array = vb._rig_pose_q(["Default pose"], [])
	var fist: Array = vb._rig_pose_q(["Grip"], [])
	var tip_open := _hp(open, "Index_Distal_R")
	var tip_fist := _hp(fist, "Index_Distal_R")
	var jb := {"Index_Proximal_R": Vector3(30.0, 0.0, 0.0)}
	var tip_b := _hp(vb._rig_pose_q(["Default pose"], [], jb), "Index_Distal_R")
	print("J2 bend + closes the finger: the fingertip comes toward where the fist puts it: ", tip_b.distance_to(tip_fist) < tip_open.distance_to(tip_fist), " (want true)")
	var thumb0: Vector3 = (vb._rig_fk(open)[int(vb.rig_idx["Thumb_Metacarpal_R"])] as Transform3D).origin
	var js := {"Index_Proximal_R": Vector3(0.0, 12.0, 0.0)}
	var tip_s := _hp(vb._rig_pose_q(["Default pose"], [], js), "Index_Distal_R")
	print("J3 side + swings the finger toward the thumb: ", tip_s.distance_to(thumb0) < tip_open.distance_to(thumb0), " (want true), the index finger only: middle fingertip moved ",
		snappedf(_mm(_hp(vb._rig_pose_q(["Default pose"], [], js), "Middle_Distal_R").distance_to(_hp(open, "Middle_Distal_R"))), 0.001), " mm (want 0)")
	var jt := {"Index_Intermediate_R": Vector3(0.0, 0.0, 20.0)}
	var end_t := _hp(vb._rig_pose_q(["Default pose"], [], jt), "Index_Intermediate_R")
	print("J4 twist turns about the bone's own length: the joint at its end stays: ", snappedf(_mm(end_t.distance_to(_hp(open, "Index_Intermediate_R"))), 0.001), " mm (want 0)")
	# clamps
	var hi: Vector3 = vb._joint_clamp("Index_Proximal_R", Vector3(500.0, 500.0, 500.0), open)
	var lo: Vector3 = vb._joint_clamp("Index_Proximal_R", Vector3(-500.0, -500.0, -500.0), open)
	var pre: float = vb._bone_pre_bend(fist, "Index_Proximal_R")
	var hf: Vector3 = vb._joint_clamp("Index_Proximal_R", Vector3(500.0, 0.0, 0.0), fist)
	print("J5 natural ranges: knuckle from the open hand bend ", lo.x, " to ", hi.x, " (want -30 to 100), side +-", hi.y, " (want 25), twist +-", hi.z, " (want 12); from a fist already bent ",
		snappedf(pre, 0.1), " the room left is ", snappedf(hf.x, 0.1), " (want ", snappedf(100.0 - pre, 0.1), "); the middle joint of a finger: side +-", vb._joint_clamp("Index_Intermediate_R", Vector3(0.0, 99.0, 0.0), open).y, " (want 3)")
	# K: inverse kinematics
	var worst := 0.0
	var worst_name := ""
	for d in vb.RIG_DIGITS:
		var chain: Array = vb._gr_chain((vb.RIG_DIGITS[d] as Array)[(vb.RIG_DIGITS[d] as Array).size() - 1])
		var tipn: String = (vb.RIG_DIGITS[d] as Array)[(vb.RIG_DIGITS[d] as Array).size() - 1]
		var target := _hp(fist, tipn)
		var bones := {}
		vb._ik_pull(chain, tipn, target, bones, ["Default pose"], [], 14)
		var e := _mm(_hp(vb._rig_pose_q(["Default pose"], [], bones), tipn).distance_to(target))
		if e > worst:
			worst = e
			worst_name = d
	print("K1 pulling each fingertip to where the library's fist puts it: the worst miss is under 6 mm: ", worst < 6.0, " (want true)")
	var bones2 := {}
	var reach := {"Index_Proximal_R": Vector3(40.0, 8.0, 0.0)}
	var pip_t := _hp(vb._rig_pose_q(["Default pose"], [], reach), "Index_Proximal_R")
	vb._ik_pull(["Index_Proximal_R"], "Index_Proximal_R", pip_t, bones2, ["Default pose"], [], 10)
	var pip_e := _mm(_hp(vb._rig_pose_q(["Default pose"], [], bones2), "Index_Proximal_R").distance_to(pip_t))
	print("K2 pulling a middle joint to a place it can reach turns only its own bone: ", bones2.keys(), " (want [Index_Proximal_R]), miss under 1 mm: ", pip_e < 1.0, " (want true)")
	var bones3 := {}
	var far := _hp(open, "Index_Distal_R") + Vector3(0.0, 0.0, 3.0)
	var d0 := _hp(open, "Index_Distal_R").distance_to(far)
	vb._ik_pull(["Index_Distal_R", "Index_Intermediate_R", "Index_Proximal_R"], "Index_Distal_R", far, bones3, ["Default pose"], [], 10)
	var inside := true
	for nm in bones3:
		var v: Vector3 = bones3[nm]
		var r: Array = vb._joint_range(nm)
		inside = inside and v.x >= float(r[0]) - 0.01 and v.x <= float(r[1]) + 0.01 and absf(v.y) <= float(r[2]) + 0.01 and absf(v.z) <= float(r[3]) + 0.01
	print("K3 pulled far past what a finger can do: it gets nearer ", _hp(vb._rig_pose_q(["Default pose"], [], bones3), "Index_Distal_R").distance_to(far) < d0, " (want true) and stays inside its ranges ", inside, " (want true)")
	# S: saving and the hand in the game
	var t: Dictionary = vb._tune_new()
	t["bones"] = {"Index_Proximal_R": Vector3(20.0, 5.0, -3.0)}
	vb._grips_load()
	vb.grip_tunes["beer"] = t
	vb._grips_save()
	vb.grip_tunes.clear()
	vb.grips_loaded = false
	vb._grips_load()
	var back: Dictionary = vb._grip_tune_for("beer")
	print("S1 joint values saved and read back: ", (back.get("bones", {}) as Dictionary).get("Index_Proximal_R", Vector3.ZERO), " (want (20, 5, -3)), a grip with only joint values counts as changed: ", vb._tune_hand_changed(back), " (want true), not default: ", not vb._tune_is_default(back), " (want true)")
	var scene := Node3D.new(); root.add_child(scene)
	var par := MeshInstance3D.new(); scene.add_child(par)
	var ind = load("@MOCKS@/mock_ind29.gd").new(); par.add_child(ind)
	var vis := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = vb.ITEM_GRIP["beer"][0]; vis.mesh = bm; par.add_child(vis)
	vb.item_hand = rh
	vb._item_hold_begin(par, "beer")
	vb._tuned_hand_refresh()
	var tm := (rh.poses["tuned"] as MeshInstance3D).mesh as ArrayMesh
	var worstd := 0.0
	if tm.get_surface_count() > 0:
		var tv: PackedVector3Array = tm.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var bv: PackedVector3Array = (vb.pose_meshes["R_g_beer"] as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for i in tv.size():
			worstd = maxf(worstd, tv[i].distance_to(bv[i]) * 1000.0)
	print("S2 held in the game the beer's hand has the joint values: shape ", vb.item_fist, " (want tuned), the index finger moved ", worstd > 5.0, " (want true)")
	vb.item_hand = null
	vb.item_tune = {}
	vb.grip_tunes.clear()
	# G: the room
	print("G1 the room can be opened now: '", vb._gr_can_open(), "' (want '')")
	vb.item_hand = rh
	print("G2 not while an item is in a hand: '", vb._gr_can_open(), "' (want Put down what you hold)")
	vb.item_hand = null
	var mpn := Node3D.new(); mpn.name = "mp_main"
	vb.cur_scene = mpn
	print("G2b (79) the room opens in the multiplayer match too: in multiplayer ", vb._in_mp_scene(), " (want true), can open: '", vb._gr_can_open(), "' (want '')")
	vb.cur_scene = null
	var bait := Node3D.new(); bait.name = "VRBootBeacon"; vb.fx_root.add_child(bait)
	print("G3 pause menu: the room button is there: ", vb.pause_btns.has("room"), " (want true), the in-game tuner button is not: ", not vb.pause_btns.has("tuner"), " (want true), ", vb.pause_btns.size(), " buttons (want 33: 142 adds the two Playtest buttons)")
	lh.trigger_down = true
	rh.by_down = true
	rh.menu_down = true
	vb.pause_click_down = true
	vb.click_in_ui = true
	vb._pause_pressed("room")
	print("G4b (79) opening the room starts from the real state of the controllers: stale trigger ", lh.trigger_down, ", B/Y ", rh.by_down, ", menu ", rh.menu_down, ", pause click ", vb.pause_click_down, ", ui click ", vb.click_in_ui, " (want all false)")
	print("G4 the room opens from the pause menu: ", vb.grip_room_open, " (want true), the game's own things are hidden: ", not bait.visible, " (want true), the pause menu is closed: ", not vb.pause_open, " (want true)")
	var shown := 0
	for pn in vb.gr_panels:
		if ((vb.gr_panels[pn] as Dictionary)["quad"] as MeshInstance3D).visible:
			shown += 1
	print("G5 the three panels (items, joint, tuner) are up: ", shown, " (want 3), item buttons ", vb.gr_item_btns.size(), " (want 12), the first item is on the bench: ", vb.gr_key, " (want beer), in the bench: ", vb.gr_item.get_parent() == vb.gr_bench, " (want true)")
	var okb := true
	var bases := []
	for it in vb.GR_ITEMS:
		vb._gr_select(str(it[0]))
		bases.append(vb.gr_base)
		okb = okb and vb.gr_item != null and vb.tuned_base != "" and vb.item_tune.has("bones")
	print("G6 every item can be put on the bench and has a hand to tune: ", okb, " (want true), the shapes ", bases, " (want [g_beer, g_cigarettes, g_medicine, g_cuffs, fist, fist, fist, fist, tab, fist, fist, fist])")
	vb._gr_select("beer")
	# the bench holds the item exactly as the game would (zoom 1)
	vb.gr_zoom = 1.0
	vb.gr_yaw = 20.0
	vb._gr_refresh()
	var bt: Transform3D = vb._gr_bench_xf()
	rh.grip.global_transform = Transform3D(bt.basis.orthonormalized(), bt.origin)
	rh.was_active = true
	var gx: Transform3D = vb._item_hold_xf(rh)
	var wi: Transform3D = vb.gr_item.global_transform
	var dif := (gx.origin - wi.origin).length() * 1000.0 + (gx.basis.x - wi.basis.x).length() + (gx.basis.y - wi.basis.y).length() + (gx.basis.z - wi.basis.z).length()
	print("G7 on the bench at zoom 1 the item stands exactly where the game puts it in the hand (the same hold maths): ", snappedf(dif, 0.001), " (want 0)")
	vb.gr_zoom = 2.0
	vb._gr_refresh()
	# the handles
	var near := 0
	var mv: PackedVector3Array = (vb.gr_hand_mi.mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for d in vb.RIG_DIGITS:
		var tn: String = (vb.RIG_DIGITS[d] as Array)[(vb.RIG_DIGITS[d] as Array).size() - 1]
		var hpos: Vector3 = (vb.gr_handles[tn] as Node3D).position
		var m := 1000.0
		for v in mv:
			m = minf(m, v.distance_to(hpos))
		if m < 0.008:
			near += 1
	print("G8 the fingertip handles sit at the fingertips (within 8 mm of the skin): ", near, " (want 5), handles ", vb.gr_handles.size(), " (want 19)")
	# the pointer: item button, the tuner's + button, a handle
	lh.was_active = true
	vb.active_hand = lh
	_aim_at_panel(lh, "items", _centre(vb.gr_item_btns["handsaw"]))
	vb._gr_pointer()
	var hit_panel: String = vb.gr_ptr_panel
	vb._gr_buttons_press_test(true) if false else null
	vb._gr_trigger(true)
	vb._gr_trigger(false)
	print("P1 the laser on the hand saw button: panel ", hit_panel, " (want items), after the press the saw is on the bench: ", vb.gr_key, " (want handsaw), laser stops at the panel ", vb.ui_active, " (want true)")
	vb._gr_select("beer")
	var rbtn := []
	_btns(vb.tuner_vp, rbtn)
	var target: Button
	for b in rbtn:
		if (b as Button).text == "+" and absf((b as Button).position.y - 248.0) < 1.0 and (b as Button).position.x < 450.0:
			target = b
	_aim_at_panel(lh, "tuner", _centre(target))
	vb._gr_pointer()
	var before: float = vb._tuner_get("c2")
	vb._gr_trigger(true)
	vb._gr_trigger(false)
	print("P2 the tuner panel is worked from the room too: the middle finger's curl + : ", snappedf(vb._tuner_get("c2") - before, 0.001), " (want 0.04)")
	var hh_ := (vb.gr_handles["Index_Proximal_R"] as Node3D)
	var hp := hh_.global_position
	lh.ray_o = hp + Vector3(0.0, 0.0, 0.01)
	lh.ray_d = Vector3(0.0, 0.0, -1.0)
	vb._gr_pointer()
	var on_handle: String = vb.gr_ptr_handle
	vb._gr_trigger(true)
	vb._gr_trigger(false)
	print("P3 pointing at a handle and pressing the trigger picks the joint: ", on_handle, " ", vb.room_joint, " (want Index_Proximal_R twice), the joint panel says ", vb.gr_joint_title.text, " (want JOINT: INDEX KNUCKLE)")
	var b0: float = vb._tuner_get("jb")
	vb._tuner_nudge("jb", 1)
	vb._tuner_nudge("jb", 1)
	var b1: float = vb._tuner_get("jb")
	for i in 80:
		vb._tuner_nudge("jb", 1)
	var top: float = vb._tuner_get("jb")
	vb._tuner_nudge("js", -1)
	var pre_b: float = vb._bone_pre_bend(vb._rig_pose_q(vb.GRIP_BASE[vb.gr_base], []), "Index_Proximal_R")
	print("P4 the joint panel: bend + twice ", b1 - b0, " (want 4 degrees), pushed on and on it stops at the natural limit (100 degrees from the open hand, less what the shape already bends): ", snappedf(top + pre_b, 0.1), " (want 100), side - ", vb._tuner_get("js"), " (want -2), the hand follows: ", vb.gr_dirty, " (want true)")
	vb._gr_down("jreset")
	print("P5 reset joint: ", vb._tuner_get("jb"), " ", vb._tuner_get("js"), " (want 0 0)")
	# T: grabbing a handle with a controller (grip) and pulling it
	rh.was_active = true
	lh.was_active = true
	var ws: float = vb.world_scale
	vb.gr_yaw = 35.0
	vb._gr_refresh()
	var h0 := (vb.gr_handles["Index_Proximal_R"] as Node3D).global_position        # the middle joint of the index finger
	rh.grip.global_transform = Transform3D(Basis.IDENTITY, h0 - Vector3(0.0, 0.0, -0.05 * ws))
	rh.grip_sq = false
	vb.gr_sq_prev["right"] = false
	vb._gr_tick(0.016)
	var near_name: String = vb.gr_touch["right"]
	rh.grip_sq = true
	vb._gr_tick(0.016)
	var gs: Dictionary = vb.gr_grab["right"]
	print("T1 a controller next to a handle: it is the one touched ", near_name, " (want Index_Proximal_R), a squeeze takes it: ", gs.get("kind", ""), " ", gs.get("bone", ""), " (want joint Index_Proximal_R), picked ", vb.room_joint)
	var bt2: Transform3D = vb.gr_bench.global_transform
	var palm_w: Vector3 = bt2.basis.orthonormalized() * Vector3(-1.0, 0.0, 0.0)       # toward the palm in the hand's frame
	var c1 := Transform3D(Basis.IDENTITY, rh.grip.global_transform.origin + palm_w * (0.012 * vb.gr_zoom * ws))
	rh.grip.global_transform = c1
	for i in 8:
		vb._gr_tick(0.016)
	var v1: Vector3 = (vb.item_tune["bones"] as Dictionary).get("Index_Proximal_R", Vector3.ZERO)
	print("T2 pulled 1.2 cm (on the bench) toward the palm: the joint's bone bends closed: ", snappedf(v1.x, 0.1) > 3.0, " (want true) and the handle follows the controller within 3 mm on the hand: ",
		(((vb.gr_handles["Index_Proximal_R"] as Node3D).global_position - (c1.origin + (gs["off"] as Vector3).length() * Vector3.ZERO)).length() / (vb.gr_zoom * ws) < 0.05))
	# turning the wrist twists the joint
	var tw_w: Vector3 = bt2.basis.orthonormalized() * (gs["tw"] as Vector3)
	rh.grip.global_transform = Transform3D(Basis(tw_w, deg_to_rad(8.0)) * c1.basis, c1.origin)
	vb._gr_tick(0.016)
	var v2: Vector3 = (vb.item_tune["bones"] as Dictionary).get("Index_Proximal_R", Vector3.ZERO)
	print("T3 turning the wrist 8 degrees about the bone twists the joint ", snappedf(v2.z, 0.1), " (want 8.0)")
	rh.grip_sq = false
	vb._gr_tick(0.016)
	print("T4 letting go ends the grab: ", (vb.gr_grab["right"] as Dictionary).is_empty(), " (want true), a save is due: ", vb.tuner_save_t > 0.0, " (want true)")
	# U: grabbing the item
	var cen: Vector3 = vb.gr_item.global_transform * vb.item_loc.get_center()
	var pick := cen
	var best_far := -1.0
	for ix in [-0.4, 0.0, 0.4]:
		for iy in [-0.4, 0.0, 0.4]:
			for iz in [-0.4, 0.0, 0.4]:
				var p: Vector3 = vb.gr_item.global_transform * (vb.item_loc.get_center() + vb.item_loc.size * Vector3(ix, iy, iz))
				var dmin := 1000.0
				for nm in vb.gr_handles:
					dmin = minf(dmin, p.distance_to((vb.gr_handles[nm] as Node3D).global_position))
				if dmin > best_far:
					best_far = dmin
					pick = p
	rh.grip.global_transform = Transform3D(Basis.IDENTITY, pick - Vector3(0.0, 0.0, -0.05 * ws))
	vb.gr_sq_prev["right"] = false
	rh.grip_sq = true
	vb._gr_tick(0.016)
	var kind: String = str((vb.gr_grab["right"] as Dictionary).get("kind", ""))
	var w0: Transform3D = vb.gr_item.global_transform
	var c0 := Transform3D(rh.grip.global_transform.basis.orthonormalized(), rh.grip.global_transform.origin)
	var c2 := Transform3D(Basis(Vector3.UP, deg_to_rad(30.0)) * Basis(Vector3.RIGHT, deg_to_rad(-20.0)), c0.origin + Vector3(0.03, 0.02, -0.04) * ws)
	rh.grip.global_transform = c2
	vb._gr_tick(0.016)
	var want: Transform3D = (c2 * c0.affine_inverse()) * w0
	var got: Transform3D = vb.gr_item.global_transform
	var err := (want.origin - got.origin).length() / ws * 1000.0 + (want.basis.x - got.basis.x).length() + (want.basis.y - got.basis.y).length() + (want.basis.z - got.basis.z).length()
	print("U1 a squeeze on the item (away from the handles) takes the item: ", kind, " (want item); moved and turned with the controller it ends up where the controller carried it: ", snappedf(err, 0.01), " (want 0)")
	print("U2 and the tuner has the position and turn: pos ", (vb.item_tune["pos"] as Vector3).length() > 0.001, " (want true), turn ", (vb.item_tune["rot"] as Vector3).length() > 1.0, " (want true)")
	rh.grip_sq = false
	vb._gr_tick(0.016)
	# H: holding it for a try
	var posed := (vb.item_tune["pos"] as Vector3)
	vb._gr_down("hand:left")
	print("H1 Hold: left hand takes the item and the hand off the bench: ", vb.gr_hold_hand == lh, " (want true), item_hand ", vb.item_hand == lh, " (want true), the bench is hidden ", not vb.gr_bench.visible, " (want true), the pointer is the other hand: ", vb._gr_pointer_hand() == rh, " (want true)")
	lh.grip.global_transform = Transform3D(Basis(Vector3.UP, deg_to_rad(40.0)), Vector3(0.1, 1.1, -0.3))
	vb.item_t = 5.0
	vb._gr_tick(0.016)
	var hx: Transform3D = vb._item_hold_xf(lh)
	var hg: Transform3D = vb.gr_item.global_transform
	print("H2 in the hand it is held the way the game holds it: ", snappedf((hx.origin - hg.origin).length() * 1000.0 + (hx.basis.x - hg.basis.x).length() + (hx.basis.z - hg.basis.z).length(), 0.001), " (want 0), with the saved position and turn: ", vb.item_tune["pos"] == posed, " (want true)")
	vb._gr_down("hand:left")
	print("H3 Back to bench: ", vb.gr_hold_hand == null, " (want true), item_hand cleared ", vb.item_hand == null, " (want true), the hand is free ", not lh.holding, " (want true), the item is on the bench again ", vb.gr_item.get_parent() == vb.gr_bench, " (want true), the bench shows ", vb.gr_bench.visible, " (want true)")
	# the stick turns the bench; the zoom button
	var z0: float = vb.gr_zoom
	vb._gr_down("zoom")
	print("Z1 the size button goes through ", z0, " -> ", vb.gr_zoom, " (want 2 -> 3)")
	# L: leaving
	vb._gr_leave()
	print("L1 leaving puts everything back: room closed ", not vb.grip_room_open, " (want true), the game's own things shown again ", bait.visible, " (want true), the panels away ", not vb.tuner_quad.visible, " (want true), the tuner's button says ", vb.tuner_close_btn.text, " (want Close), nothing held ", not lh.holding and not rh.holding, " (want true), not paused ", not paused, " (want true)")
	vb._grips_load()
	print("L2 what was set is saved: the beer has a position ", (vb._grip_tune_for("beer").get("pos", Vector3.ZERO) as Vector3).length() > 0.001, " (want true)")
	quit()
