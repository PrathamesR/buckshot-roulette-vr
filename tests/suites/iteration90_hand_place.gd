extends SceneTree
# (iteration 90) The second hand on the gun: the grip of a spot may stand far from the gun's neck (the old +-12 cm cap made the forearm unreachable),
# "Put the hand where my controller is" takes the grip's place and turn from the free controller held on the big gun, "hand ahead / back" moves the
# hand along the barrel, and what the room sets is what the game's second-hand logic (17 _gun_sup_update via 40 _gun2_grips) uses.
var vb
func _close(a: Transform3D, b: Transform3D, tol: float) -> bool:
	return a.origin.distance_to(b.origin) < tol and (a.basis.x - b.basis.x).length() < tol and (a.basis.y - b.basis.y).length() < tol and (a.basis.z - b.basis.z).length() < tol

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
	vb._gr_open()
	vb._gr_select("shotgun~hand1")
	var hp: Vector2i = vb.GR_HANDS_PX
	print("H0 the panel is taller (", hp, ") and has the new buttons: ", not vb.gr_hpos_label == null, " (want true), the hand starts where the main grip holds it, ", snappedf(vb._gr_hands_along() * 100.0, 0.1), " cm ahead of the neck (want about 3.5), label: ", vb.gr_hpos_label.text)
	# the reach of a spot's position: the old cap
	vb._tuner_set("pf", -0.30)
	var p_spot: Vector3 = (vb.item_tune["pos"] as Vector3)
	print("H1 a second-hand grip may have the gun's neck 30 cm from the hand: pos.z ", snappedf(p_spot.z, 0.001), " (want 0.3)")
	vb._gr_select("shotgun")
	vb._tuner_set("pf", -0.30)
	print("H2 the main grip is still held to 12 cm: pos.z ", snappedf((vb.item_tune["pos"] as Vector3).z, 0.001), " (want 0.12)")
	vb._tuner_set("pf", 0.0)
	vb._gr_select("shotgun~hand2")
	vb._tuner_set("pf", -0.45)
	vb.item_tune["adj"][0] = 0.3
	vb._gr_changed()
	vb._grips_save()
	vb.grips_loaded = false
	vb.grip_tunes = {}
	vb._grips_load()
	var read2 = vb._gun2_tune(2, "right")
	print("H3 saved and read back: the spot keeps its 45 cm: pos.z ", snappedf(((read2["pos"]) as Vector3).z, 0.001), " (want 0.45)")
	vb.tuner_fine = false
	var st_coarse: float = vb._tuner_step("pf")
	vb.tuner_fine = true
	var st_fine: float = vb._tuner_step("pf")
	vb.tuner_fine = false
	print("H4 position steps on a second-hand grip: big ", snappedf(st_coarse, 0.0001), " (want 0.01), small ", snappedf(st_fine, 0.0001), " (want 0.002)")
	# put the hand where the free controller is
	vb._gr_select("shotgun~hand1")
	vb.gr_yaw = 20.0
	vb._gr_refresh()
	var g0: Transform3D = vb.gr_item.global_transform
	var kk: float = float(vb.gr_item.get_meta("kk", 1.0))
	var gn: Basis = g0.basis.orthonormalized()
	# a controller held on the forearm (about 3 model units ahead of the gun's own origin), its barrel direction along its own -Z
	var cpos: Vector3 = g0 * Vector3(0.0, 3.0, -0.2)
	var cxf := Transform3D(gn * (vb.GUN_TO_HAND as Basis).inverse(), cpos)
	rh.grip.global_transform = cxf
	vb.active_hand = lh                                  # the left controller points at the panel: the right one is the free hand
	var want_l: Transform3D = Transform3D(cxf.basis * Basis.from_scale(Vector3.ONE * vb.gr_zoom * vb.world_scale), cxf.origin).affine_inverse() * g0
	vb._gr_down("hplace")
	vb._gr_refresh()
	var got_l: Transform3D = vb._gr_item_local()
	print("H5 the hand is put where the right controller is: the gun stands in the hand as the controller stood on it: ", _close(got_l, want_l, 0.002), " (want true), grip is set: ", not (vb._gun2_tune(1, "right") as Dictionary).is_empty(), " (want true), side ", vb.gr_side, " (want right)")
	print("H6 the label tells where: ", vb.gr_hpos_label.text, " (about 44 cm ahead of the neck; ", snappedf(vb._gr_hands_along() * 100.0, 1.0), " cm)")
	var turn: Vector3 = vb.item_tune["rot"]
	print("H7 the barrel along the controller's forward means no extra turn: ", snappedf(turn.length(), 0.5), " deg (want 0)")
	# what the game's second-hand logic does with it: the hand's place on the gun is the place the controller was held
	vb.gun_prop = Node3D.new()
	root.add_child(vb.gun_prop)
	vb.gun_k = vb.world_scale * kk
	var grips: Array = []
	for gd in vb._gun2_grips("right"):
		if int(gd["n"]) == 1:
			grips.append(gd)
	var ok_g := grips.size() == 1
	var rel: Transform3D = (grips[0]["rel"] as Transform3D) if ok_g else Transform3D.IDENTITY
	var phys: Vector3 = g0.affine_inverse() * cpos         # the controller on the gun, in the gun's own units
	print("H8 the game finds the spot's grip for the right hand: ", ok_g, " (want true), its hand is on the gun where the controller was: ", rel.origin.distance_to(phys) < 0.02, " (want true) (", snappedf(rel.origin.distance_to(phys), 0.001), " units apart)")
	# far away: refused, nothing changes
	var before: Vector3 = vb.item_tune["pos"]
	rh.grip.global_transform = Transform3D(cxf.basis, g0.origin + Vector3(30.0, 0.0, 0.0))
	vb._gr_down("hplace")
	print("H9 a controller far from the gun changes nothing: ", (vb.item_tune["pos"] as Vector3).is_equal_approx(before), " (want true), label: ", vb.gr_hpos_label.text)
	# a controller that is not tracked
	rh.was_active = false
	vb._gr_down("hplace")
	print("H10 an untracked free controller changes nothing: ", (vb.item_tune["pos"] as Vector3).is_equal_approx(before), " (want true), label: ", vb.gr_hpos_label.text)
	rh.was_active = true
	# hand ahead / back
	vb._gr_refresh()
	var a0: float = vb._gr_hands_along()
	vb._tuner_down("ha+")
	vb._tuner_up()
	var a1: float = vb._gr_hands_along()
	vb._tuner_down("ha-")
	vb._tuner_up()
	vb._tuner_down("ha-")
	vb._tuner_up()
	var a2: float = vb._gr_hands_along()
	vb.tuner_fine = true
	vb._tuner_down("ha+")
	vb._tuner_up()
	var a3: float = vb._gr_hands_along()
	vb.tuner_fine = false
	print("H11 hand ahead / back: +", snappedf((a1 - a0) * 100.0, 0.01), " cm (want 1), then -", snappedf((a1 - a2) * 100.0, 0.01), " cm for two presses (want 2), small step +", snappedf((a3 - a2) * 100.0, 0.01), " cm (want 0.2)")
	var rot_after: Vector3 = vb.item_tune["rot"]
	print("H12 the hand's turn did not change: ", rot_after.is_equal_approx(turn), " (want true)")
	# the left controller as the free hand: the left hand's own grip of this spot is edited
	vb.active_hand = rh
	vb._gr_refresh()
	var g1: Transform3D = vb.gr_item.global_transform         # the gun as it is shown now (the first placement moved it on the bench)
	var gn1: Basis = g1.basis.orthonormalized()
	var lxf := Transform3D(gn1 * (vb.GUN_TO_HAND as Basis).inverse(), g1 * Vector3(0.0, 2.0, 0.3))
	lh.grip.global_transform = lxf
	vb._gr_down("hplace")
	vb._gr_refresh()
	var lwant: Transform3D = Transform3D(lxf.basis * Basis.from_scale(Vector3(-1.0, 1.0, 1.0) * vb.gr_zoom * vb.world_scale), lxf.origin).affine_inverse() * g1
	print("H13 with the left controller the left hand's own grip is edited: side ", vb.gr_side, " (want left), the gun stands in the mirrored hand as held: ", _close(vb._gr_item_local(), lwant, 0.002), " (want true)")
	print("H14 the right hand's grip of the spot did not move: ", (vb._tune_entry("shotgun~hand1")["pos"] as Vector3).distance_to(before) < 0.2, " (want true), the left has its own: ", vb._tune_entry("shotgun~hand1").has("left"), " (want true)")
	var lgrips: Array = []
	for gd in vb._gun2_grips("left"):
		if int(gd["n"]) == 1:
			lgrips.append(gd)
	var lphys: Vector3 = g1.affine_inverse() * lh.grip.global_transform.origin
	print("H15 the left hand's grip of the spot in the game: ", lgrips.size(), " (want 1), its hand is on the gun where the left controller was: ", lgrips.size() == 1 and ((lgrips[0]["rel"] as Transform3D).origin.distance_to(lphys) < 0.02), " (want true)")
	# the whole hand rows are the room's view only; the second hand ignores them
	var wt: Dictionary = vb._tune_entry("shotgun~hand1")
	var rel_before: Transform3D = vb._gun2_grips("right").filter(func(gq): return int(gq["n"]) == 1)[0]["rel"]
	wt["apos"] = Vector3(0.0, 0.0, -0.1)
	wt["arot"] = Vector3(0.0, 25.0, 0.0)
	var rel_after: Transform3D = vb._gun2_grips("right").filter(func(gq): return int(gq["n"]) == 1)[0]["rel"]
	print("H16 the whole hand + gun rows do not change the second hand's place: ", _close(rel_before, rel_after, 0.0001), " (want true)")
	quit()
