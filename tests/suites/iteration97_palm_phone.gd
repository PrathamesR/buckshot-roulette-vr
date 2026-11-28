extends SceneTree
# (iteration 97) The grip room's items stay the size they were made for (a world size change while the room is open, a hold code that writes item_scale, a model with
# no box), the burner phone has an open state (room row, grip, game switch), the indicator remote ("dialer") has its room row, and every item's grip has the
# whole-palm turn (the hand and the item turn together about the fist point; it was the shotgun's alone).
var vb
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
	DirAccess.remove_absolute(ProjectSettings.globalize_path(vb.GR_GUN_CACHE))
	vb.world_scale = 1.0
	vb.xr_cam.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 1.5, 0.0))
	var lh = vb.left_hand
	var rh = vb.right_hand
	lh.was_active = true
	rh.was_active = true
	vb.active_hand = rh
	var scene := Node3D.new(); scene.name = "main"; root.add_child(scene)
	vb.cur_scene = scene
	var bait := Node3D.new(); bait.name = "VRBootBeacon"; vb.fx_root.add_child(bait)
	var opened: bool = vb._gr_open()
	var pxy: Vector2i = vb.GR_ITEMS_PX
	var rows: int = vb.GR_ITEMS.size()
	print("L1 the room opens: ", opened, " (want true), ", vb.gr_item_btns.size(), " item buttons (want 18), the open-phone row ", vb.gr_item_btns.has("burner phone~open"), " and the remote row ", vb.gr_item_btns.has("indicator remote"), " (want true, true), the items panel is ", pxy.y, " px high for ", rows, " rows (want ", 92 + 62 * rows + 204, "), its world height ", snappedf(vb.GR_ITEMS_WORLD.y, 0.0001), " (want ", snappedf(float(pxy.y) * vb.GR_ITEMS_WORLD.x / float(pxy.x), 0.0001), ")")

	# ---- the sizes on the bench (real metres), every non-special row
	var sizes := {}
	var bad: Array = []
	for it in vb.GR_ITEMS:
		var key := str(it[0])
		var base := key.get_slice("~", 0)
		if vb.GR_SPECIAL.has(base) or key.begins_with("shotgun"):
			continue
		vb._gr_select(key)
		var bb: AABB = vb._item_local_aabb(vb.gr_item)
		var d: Vector3 = bb.size * vb.gr_k0 / vb.world_scale
		var longest := maxf(d.x, maxf(d.y, d.z))
		sizes[key] = d
		if longest < 0.02 or longest > 0.6:
			bad.append(key)
	print("L2 sizes on the bench: inverter ", (sizes["inverter"] as Vector3).snapped(Vector3.ONE * 0.001), " (want (0.197, 0.046, 0.113)), phone ", (sizes["burner phone"] as Vector3).snapped(Vector3.ONE * 0.001), " (want (0.14, 0.025, 0.075)), open phone ", (sizes["burner phone~open"] as Vector3).snapped(Vector3.ONE * 0.001), " (want (0.14, 0.025, 0.075)), remote ", (sizes["indicator remote"] as Vector3).snapped(Vector3.ONE * 0.001), " (want (0.148, 0.023, 0.073)), items with a longest side outside 2 to 60 cm: ", bad, " (want [])")

	# ---- the size rule itself
	var ws: float = vb.world_scale
	var k_broken: float = vb._gr_size_k(AABB(Vector3.ZERO, Vector3(-1.0, -1.0, -1.0)), Vector3(0.2, 0.05, 0.1))
	var k_flat: float = vb._gr_size_k(AABB(Vector3.ZERO, Vector3(2.0, 0.0, 1.0)), Vector3.ZERO)
	var k_unknown: float = vb._gr_size_k(AABB(Vector3.ZERO, Vector3(2.0, 0.5, 1.0)), Vector3.ZERO)
	var k_nominal: float = vb._gr_size_k(AABB(Vector3.ZERO, Vector3(2.0, 0.5, 1.0)), Vector3(0.2, 0.05, 0.1))
	var k_absurd: float = vb._gr_size_k(AABB(Vector3.ZERO, Vector3(2.0, 0.5, 1.0)), Vector3(5.0, 1.2, 2.5))
	var k_small: float = vb._gr_size_k(AABB(Vector3.ZERO, Vector3(2.0, 0.5, 1.0)), Vector3(0.01, 0.005, 0.004))
	print("L3 the size rule: a box with nothing to measure gives a 20 cm item ", snappedf(k_broken / ws, 0.001), " (want 0.2) and so does a flat one ", snappedf(k_flat / ws, 0.001), " (want 0.2), an item of unknown size has a longest side of ", snappedf(2.0 * k_unknown / ws, 0.001), " m (want 0.2), the known size ", snappedf(2.0 * k_nominal / ws, 0.001), " m (want 0.2), an absurd known size (5 m) ", snappedf(2.0 * k_absurd / ws, 0.001), " m (want 0.2), a speck of 1 cm ", snappedf(2.0 * k_small / ws, 0.001), " m (want 0.2), a box is ok / not ok: ", vb._gr_box_ok(AABB(Vector3.ZERO, Vector3.ONE)), " ", vb._gr_box_ok(AABB(Vector3.ZERO, Vector3(-1.0, -1.0, -1.0))), " (want true false)")

	# ---- the world size changes while the room is open: the room is laid out again, the item keeps its size against the hand
	vb._gr_select("inverter")
	var k_a: float = vb.gr_k0
	vb.world_scale = 4.0
	var relaid: bool = vb._gr_world_check()
	var relaid_again: bool = vb._gr_world_check()
	var d2: Vector3 = (vb._item_local_aabb(vb.gr_item)).size * vb.gr_k0 / vb.world_scale
	var shown: float = vb.gr_item.global_transform.basis.get_scale().x
	var expect: float = vb.gr_zoom * vb.gr_k0
	print("L4 the world size went 1 -> 4 with the room open: laid out again ", relaid, " (want true) once only ", not relaid_again, " (want true), for the new size ", is_equal_approx(vb.gr_ws, 4.0), " (want true), the item sized for it (k x ", snappedf(vb.gr_k0 / k_a, 0.001), ", want 4), still ", d2.snapped(Vector3.ONE * 0.001), " m (want (0.197, 0.046, 0.113)), its size on the bench ", snappedf(shown / expect, 0.001), " of the zoomed size (want 1)")
	# the bench's own size is not the hold code's: another part of the mod writes item_scale while the room is open
	var keep_scale: Vector3 = vb.item_scale
	vb.item_scale = Vector3.ONE * 77.0
	vb.gr_dirty = true
	vb._gr_refresh()
	var shown2: float = vb.gr_item.global_transform.basis.get_scale().x
	vb.item_scale = keep_scale
	print("L5 item_scale clobbered by other code (77): the item on the bench stays ", snappedf(shown2 / expect, 0.001), " of its size (want 1)")
	vb.world_scale = 1.0
	vb._gr_world_check()

	# ---- the phone's open state
	var ph := MeshInstance3D.new(); ph.name = "phone body"
	var pv := MeshInstance3D.new(); pv.name = "burner phone pivot"; pv.rotation = Vector3(0.1, 0.2, 0.3)
	ph.add_child(pv)
	scene.add_child(ph)
	vb._gr_variant_set(ph, "open", true)
	var r_open: float = pv.rotation.z
	vb._gr_variant_set(ph, "open", false)
	var r_shut: float = pv.rotation.z
	vb._gr_variant_set(ph, "open", true)
	vb._gr_variant_set(ph, "open", true)
	var r_twice: float = pv.rotation.z
	print("L6 the phone's flip part in the room: open at ", snappedf(r_open, 0.0001), " (want ", snappedf(0.3 + vb.PHONE_OPEN, 0.0001), "), shut again at ", snappedf(r_shut, 0.0001), " (want 0.3), opened twice still ", snappedf(r_twice, 0.0001), " (want ", snappedf(0.3 + vb.PHONE_OPEN, 0.0001), "), x and y untouched ", is_equal_approx(pv.rotation.x, 0.1) and is_equal_approx(pv.rotation.y, 0.2), " (want true)")
	scene.remove_child(ph)
	ph.free()
	vb._gr_select("burner phone~open")
	var key_open: String = vb.tuner_key
	var var_open: String = vb._gr_variant_of(vb.gr_key)
	var sp_open: String = vb._gr_sp_name(vb.gr_key)
	vb._gr_select("burner phone")
	print("L7 the open phone row: grip key ", key_open, " (want burner phone~open), state ", var_open, " (want open), item ", sp_open, " (want burner phone), the plain row's key ", vb.tuner_key, " (want burner phone)")

	# a grip for the open phone is its own entry; the game takes it when the phone is flicked open
	vb._gr_select("burner phone")
	var tp: Dictionary = vb.item_tune
	tp["pos"] = Vector3(0.0, 0.0, 0.004)
	vb._gr_changed()
	vb._gr_select("burner phone~open")
	var to: Dictionary = vb.item_tune
	to["pos"] = Vector3(0.0, 0.02, 0.0)
	to["arot"] = Vector3(0.0, 20.0, 0.0)
	vb._gr_changed()
	vb._grips_save()
	vb.grips_loaded = false
	vb.grip_tunes = {}
	vb._grips_load()
	var so: Dictionary = vb._grip_tune_for("burner phone", "right", "open")
	var sp2: Dictionary = vb._grip_tune_for("burner phone", "right")
	print("L8 grips saved and read back: the open phone's ", (so.get("pos", Vector3.ZERO) as Vector3).snapped(Vector3.ONE * 0.001), " (want (0, 0.02, 0)) with the whole-palm turn ", (so.get("arot", Vector3.ZERO) as Vector3).snapped(Vector3.ONE * 0.1), " (want (0, 20, 0)), the plain phone's ", (sp2.get("pos", Vector3.ZERO) as Vector3).snapped(Vector3.ONE * 0.001), " (want (0, 0, 0.004)) with no turn ", (sp2.get("arot", Vector3.ZERO) as Vector3).length() < 0.05, " (want true)")
	vb.phone_state = 0
	var v0: String = vb._item_variant("burner phone")
	vb.phone_state = 1
	var v1: String = vb._item_variant("burner phone")
	vb.phone_state = 2
	var v2: String = vb._item_variant("burner phone")
	vb.phone_state = 0
	print("L9 the game's state of the phone: shut '", v0, "' (want empty), open '", v1, "' (want open), screen animation '", v2, "' (want open), another item '", vb._item_variant("beer"), "' (want empty)")
	vb._gr_leave("test")

	# the held phone switches its grip when it opens
	var par := MeshInstance3D.new(); par.name = "burner phone"; var bm := BoxMesh.new(); bm.size = Vector3(1.4, 0.25, 0.75); par.mesh = bm; scene.add_child(par)
	vb.world_scale = 13.2
	vb.item_hand = rh
	vb._item_hold_begin(par, "burner phone")
	var plain_pos: Vector3 = vb.item_tune.get("pos", Vector3.ZERO)
	vb.phone_state = 1
	vb._item_var_tick(rh)
	var open_pos: Vector3 = vb.item_tune.get("pos", Vector3.ZERO)
	var st_open: String = vb.item_var
	vb.phone_state = 0
	vb._item_var_tick(rh)
	var back_pos: Vector3 = vb.item_tune.get("pos", Vector3.ZERO)
	print("L10 the held phone: plain grip ", plain_pos.snapped(Vector3.ONE * 0.001), " (want (0, 0, 0.004)), flicked open ", open_pos.snapped(Vector3.ONE * 0.001), " in state '", st_open, "' (want (0, 0.02, 0), open), shut again ", back_pos.snapped(Vector3.ONE * 0.001), " (want (0, 0, 0.004))")

	# ---- the whole-palm turn
	var none: Array = vb._whole_hand_local({"apos": Vector3.ZERO, "arot": Vector3.ZERO}, false)
	var wr: Array = vb._whole_hand_local({"apos": Vector3(0.0, 0.01, 0.0), "arot": Vector3(0.0, 90.0, 0.0)}, false)
	var wl: Array = vb._whole_hand_local({"apos": Vector3(0.0, 0.01, 0.0), "arot": Vector3(0.0, 90.0, 0.0)}, true)
	var hole: Vector3 = vb.ITEM_FIST_HOLE
	var moved_r: Vector3 = (wr[0] as Basis) * hole + (wr[1] as Vector3)
	var hole_l := Vector3(-hole.x, hole.y, hole.z)
	var moved_l: Vector3 = (wl[0] as Basis) * hole_l + (wl[1] as Vector3)
	print("L11 the whole-palm maths: nothing set gives nothing ", none.is_empty(), " (want true), the fist point stays where it is, only the shift moves it: right ", (moved_r - hole).snapped(Vector3.ONE * 0.0001), " left ", (moved_l - hole_l).snapped(Vector3.ONE * 0.0001), " (want (0, 0.01, 0) both)")
	# an item in the hand: the same hold with and without the turn
	vb.phone_state = 0
	vb.item_hand = rh
	vb._item_hold_begin(par, "burner phone")
	vb.item_tune = {"adj": [0.0], "pos": Vector3.ZERO, "rot": Vector3.ZERO, "scale": 1.0, "bones": {}, "apos": Vector3.ZERO, "arot": Vector3.ZERO}
	rh.grip.global_transform = Transform3D(Basis(Vector3.UP, 0.7), Vector3(1.0, 2.0, 3.0))
	var x0: Transform3D = vb._item_hold_xf(rh)
	vb.item_tune["arot"] = Vector3(10.0, 25.0, 40.0)
	vb.item_tune["apos"] = Vector3(0.01, -0.02, 0.03)
	var x1: Transform3D = vb._item_hold_xf(rh)
	var wl2: Array = vb._whole_hand_local(vb.item_tune, false)
	var x2: Transform3D = vb._whole_hand_world(rh, wl2) * x0
	print("L12 the item follows the turn: with it ", x1.is_equal_approx(x0), " the same as without (want false), and it is the whole turn put on the plain hold ", x1.origin.is_equal_approx(x2.origin) and x1.basis.is_equal_approx(x2.basis), " (want true)")
	# the hand follows it (once, then it is back on the controller)
	vb._item_hold_apply(rh, par)
	var asked: bool = vb.hand_whole.has("right")
	vb._update_hand_poses()
	lh.was_active = true
	rh.was_active = true
	var vt: Transform3D = rh.visual.transform
	var want_t := Transform3D(wl2[0] as Basis, (wl2[1] as Vector3) * vb.world_scale) * Transform3D(Basis.from_scale(Vector3.ONE * vb.world_scale), Vector3.ZERO)
	var taken: bool = not vb.hand_whole.has("right")
	vb._update_hand_poses()
	lh.was_active = true
	rh.was_active = true
	var vt2: Transform3D = rh.visual.transform
	print("L13 the hand turns with the item: asked by the hold ", asked, " (want true), the visual turned and shifted the same way ", vt.basis.is_equal_approx(want_t.basis) and vt.origin.is_equal_approx(want_t.origin), " (want true), taken once ", taken, " (want true), back on the controller the next frame when nothing asks ", vt2.basis.is_equal_approx(Basis.from_scale(Vector3.ONE * vb.world_scale)) and vt2.origin.length() < 0.0001, " (want true)")
	vb.item_hand = null
	# the pill bottle goes through the same turn
	vb._grips_load()
	vb.grip_tunes["pills"] = {"adj": [0.0], "pos": Vector3.ZERO, "rot": Vector3.ZERO, "scale": 1.0, "bones": {}, "apos": Vector3.ZERO, "arot": Vector3.ZERO}
	var p0: Transform3D = vb._pill_hold_xf(rh, "pills")
	vb.hand_whole.clear()
	(vb.grip_tunes["pills"] as Dictionary)["arot"] = Vector3(0.0, 30.0, 0.0)
	var p1: Transform3D = vb._pill_hold_xf(rh, "pills")
	print("L14 the pill bottle turns with the palm: ", not p1.basis.is_equal_approx(p0.basis), " (want true), the hand asked for it ", vb.hand_whole.has("right"), " (want true)")
	vb.hand_whole.clear()

	# ---- the grip room: the whole-palm rows work for every item, the bench turns hand and item together
	vb._gr_open()
	vb._gr_select("inverter")
	vb.tuner_fine = true
	var off_btns := 0
	for b in vb.tuner_whole_btns:
		if (b as Button).disabled:
			off_btns += 1
	var ident_before: bool = vb._gr_asm_local().is_equal_approx(Transform3D.IDENTITY)
	vb._tuner_nudge("wy", 1)
	vb._tuner_nudge("wy", 1)
	vb._tuner_nudge("wf", 1)
	var turned: Vector3 = vb.item_tune.get("arot", Vector3.ZERO)
	var shifted: Vector3 = vb.item_tune.get("apos", Vector3.ZERO)
	var txt: String = vb._tuner_text("wy")
	vb._gr_refresh()
	var bench_turned: bool = not vb._gr_asm_local().is_equal_approx(Transform3D.IDENTITY)
	var gun_btns_off := 0
	for b in vb.tuner_aim_btns:
		if (b as Button).disabled:
			gun_btns_off += 1
	print("L15 the room's whole-palm rows on the inverter: ", off_btns, " greyed-out (want 0), the gun's own buttons greyed out ", gun_btns_off, " of ", vb.tuner_aim_btns.size(), " (want 2 of 2), before ", ident_before, " (want true), two nudges of yaw ", turned.snapped(Vector3.ONE * 0.1), " (want (0, 1, 0)), one of forward ", shifted.snapped(Vector3.ONE * 0.0001), " (want (0, 0, -0.001)), the label ", txt, " (want +1.0 deg), the bench turns with it ", bench_turned, " (want true)")
	vb._gr_select("handsaw")
	var asm_other: bool = vb._gr_asm_local().is_equal_approx(Transform3D.IDENTITY)
	vb._gr_select("inverter")
	var kept: Vector3 = vb.item_tune.get("arot", Vector3.ZERO)
	print("L16 another item has its own turn (the saw starts with none ", asm_other, " (want true)), the inverter's is kept ", kept.snapped(Vector3.ONE * 0.1), " (want (0, 1, 0))")
	vb._gr_leave("test")
	vb._grips_save()
	vb.grips_loaded = false
	vb.grip_tunes = {}
	vb._grips_load()
	var back: Dictionary = vb._grip_tune_for("inverter", "right")
	print("L17 the whole-palm turn is saved with the grip: ", (back.get("arot", Vector3.ZERO) as Vector3).snapped(Vector3.ONE * 0.1), " (want (0, 1, 0)), ", (back.get("apos", Vector3.ZERO) as Vector3).snapped(Vector3.ONE * 0.0001), " (want (0, 0, -0.001))")

	# ---- the indicator remote
	vb._gr_open()
	vb._gr_select("indicator remote")
	var rg: Dictionary = vb.item_tune
	rg["pos"] = Vector3(0.0, 0.0, 0.006)
	vb._gr_changed()
	vb._grips_save()
	vb.grips_loaded = false
	vb.grip_tunes = {}
	vb._grips_load()
	print("L18 the remote ('the dialer') on the bench: key ", vb.gr_key, " (want indicator remote), item ", vb._gr_sp_name(vb.gr_key), ", grip saved ", not (vb._grip_tune_for("indicator remote", "right") as Dictionary).is_empty(), " (want true), a hold for each hand ", vb.gr_hb.has("left") and vb.gr_hb.has("right"), " (want true), hand shape ", vb.gr_base)
	# held in the room with the grip made for a state
	vb._gr_select("burner phone~open")
	vb._gr_hold(rh)
	var held_state: String = vb.item_var
	var held_pos: Vector3 = vb.item_tune.get("pos", Vector3.ZERO)
	vb._gr_to_bench()
	print("L19 the open phone held in the room: state '", held_state, "' (want open), the open grip is the one in the hand ", held_pos.snapped(Vector3.ONE * 0.001), " (want (0, 0.02, 0)), after leaving the hold the room holds no state '", vb.gr_variant_on, "' (want empty)")
	vb._gr_leave("test")
	quit()
