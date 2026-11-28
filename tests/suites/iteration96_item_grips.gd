extends SceneTree
# (iteration 96) The inverter and the burner phone have grips of their own: the grip room rows are no longer greyed out ("the dealer's hand"),
# your own hand holds them in every mode with the grip made there, and a grip made for them is what an item taken out of the multiplayer box
# (or off the table) is held with. The old dealer-hand hold is behind `dealer_hand_items` (off).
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
	var scene := Node3D.new(); scene.name = "main"; root.add_child(scene)
	vb.cur_scene = scene
	var bait := Node3D.new(); bait.name = "VRBootBeacon"; vb.fx_root.add_child(bait)
	var opened: bool = vb._gr_open()
	var off := []
	for k in vb.gr_item_btns:
		if (vb.gr_item_btns[k] as Button).disabled:
			off.append(k)
	print("K1 the room opens: ", opened, " (want true), ", vb.gr_item_btns.size(), " item buttons (want 18), the inverter row ", vb.gr_item_btns.has("inverter"), " and the phone row ", vb.gr_item_btns.has("burner phone"), " (want true, true), greyed-out buttons: ", off, " (want [])")
	# the phone on the bench
	vb._gr_select("burner phone")
	var left_in: bool = vb.gr_hb.has("left")
	var rb_r: Basis = (vb.gr_hb["right"] as Array)[0]
	print("K2 the phone on the bench: grip ", vb.tuner_key, " (want burner phone), hand shape ", vb.gr_base, " (want fist), can be tuned: ", not vb.item_tune.is_empty(), " (want true), a hold for each hand: ", left_in, " (want true), the bench has no hand holding it: ", vb.item_hand == null, " (want true)")
	# the left hand's hold on the bench is the one the game works out for a left hand (the phone's screen faces the palm of that hand too), not only the mirror of the right's
	var gl: Array = vb.gr_hb["left"]
	var keep_item = vb.gr_item
	vb.item_hand = lh
	vb._item_hold_begin(keep_item, "burner phone")
	var game_rb: Basis = vb.item_rb
	var game_g: Vector3 = vb.item_grasp
	var mirror_only: Array = vb._item_left_hold("burner phone", rb_r, (vb.gr_hb["right"] as Array)[1], vb.item_loc.get_center())
	vb.item_hand = null
	print("K3 the bench's left hold = the game's left hold: ", (gl[0] as Basis).is_equal_approx(game_rb) and (gl[1] as Vector3).is_equal_approx(game_g), " (want true); a plain mirror of the right hold would be different: ", not (mirror_only[0] as Basis).is_equal_approx(game_rb), " (want true)")
	# a grip is made (a finger bent, the item moved) and saved
	vb._gr_select("burner phone")
	var t: Dictionary = vb.item_tune
	t["pos"] = (t["pos"] as Vector3) + Vector3(0.0, 0.0, 0.01)
	t["adj"][0] = 0.4
	vb._gr_changed()
	vb._grips_save()
	vb.grips_loaded = false
	vb.grip_tunes = {}
	vb._grips_load()
	var saved: Dictionary = vb._grip_tune_for("burner phone", "right")
	print("K4 the phone grip is saved and read back: ", not saved.is_empty(), " (want true), keys ", vb.grip_tunes.keys(), " (want [burner phone] + the built-in burner phone~open and pill cap, 140), the position ", (saved.get("pos", Vector3.ZERO) as Vector3).snapped(Vector3.ONE * 0.001), " (want (0, 0, 0.01))")
	vb._gr_select("inverter")
	var ti: Dictionary = vb.item_tune
	ti["adj"][3] = 0.3
	vb._gr_changed()
	vb._grips_save()
	vb.grips_loaded = false
	vb.grip_tunes = {}
	vb._grips_load()
	print("K5 the inverter grip is saved and read back: ", not (vb._grip_tune_for("inverter", "right") as Dictionary).is_empty(), " (want true), keys ", vb.grip_tunes.keys(), " (want [burner phone, inverter] + the built-in burner phone~open and pill cap, 140)")
	vb._gr_leave("test")
	# an item taken in the game (single player or a match) with those grips: the hand follows the item grip, not the plain fist
	var par := MeshInstance3D.new(); par.name = "burner phone"; var bm := BoxMesh.new(); bm.size = Vector3(1.4, 0.25, 0.75); par.mesh = bm; scene.add_child(par)
	vb.world_scale = 13.2
	vb.item_hand = rh
	vb._item_hold_begin(par, "burner phone")
	var shape_r: String = vb.item_fist
	var tune_r: bool = not vb.item_tune.is_empty()
	vb.item_hand = null
	vb.mph_hand = rh
	vb.mph_mode = "case"
	rh.holding = true                                # (the multiplayer code sets this when the hand takes the item)
	var pose_case: String = vb._choose_pose(rh)
	rh.holding = false
	vb.mph_mode = ""
	print("K6 the phone taken in the game: its grip is used: ", tune_r, " (want true), hand shape ", shape_r, " (want tuned), out of the multiplayer box the hand shows ", pose_case, " (want tuned), not the dealer's hand: ", not vb.inv_dealer, " (want true)")
	# the inverter, single player and a match alike
	var inv := MeshInstance3D.new(); inv.name = "inverter"; var im := BoxMesh.new(); im.size = Vector3(2.0, 0.47, 1.17); inv.mesh = im; scene.add_child(inv)
	var dh := MeshInstance3D.new(); dh.name = "dealer hand left_inverter"; dh.mesh = SphereMesh.new(); dh.visible = false; scene.add_child(dh)
	vb.item_hand = rh
	vb._item_hold_begin(inv, "inverter")
	var sp_dealer: bool = vb.inv_dealer
	var sp_shape: String = vb.item_fist
	vb.item_hand = null
	scene.name = "mp_main"
	vb.item_hand = rh
	vb._item_hold_begin(inv, "inverter")
	var mp_dealer: bool = vb.inv_dealer
	var mp_shape: String = vb.item_fist
	vb.item_hand = null
	scene.name = "main"
	print("K7 the inverter: no dealer hand in single player (", sp_dealer, ") or in a match (", mp_dealer, ") (want false, false), hand shape ", sp_shape, " / ", mp_shape, " (want tuned / tuned)")
	# the size: the single-player size in the hand is known from the start (no longer learnt first)
	var nominal: Vector3 = (vb.ITEM_GRIP["inverter"] as Array)[0]
	var pick_same: Array = vb._item_grip_pick("inverter", nominal)
	var pick_small: Array = vb._item_grip_pick("inverter", nominal * pow(0.7, 1.0 / 3.0))
	print("K8 inverter size: the same size gives factor ", snappedf(float(pick_same[2]), 0.01), " (want 1), a match item with 0.7 of the volume ", snappedf(float(pick_small[2]), 0.01), " (want 1.13), shape ", pick_same[0], " (want fist)")
	quit()
