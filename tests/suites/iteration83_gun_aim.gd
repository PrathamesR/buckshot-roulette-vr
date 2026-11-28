extends SceneTree
# (iteration 83) The whole hand + gun turn and shift of the shotgun's grip ("apos" / "arot" of the tune): the barrel can be made to point straight along
# the controller. The shotgun's grip starts straight; the six rows, "Straighten gun" and the aim line work in the room; the game holds the gun with the
# whole turn; the values are saved only when they are not zero; the other items have none of it.
var vb

func _near(a: float, b: float, tol := 0.01) -> bool:
	return absf(a - b) <= tol

func _off(gp: Array) -> float:
	return rad_to_deg((((gp[2] as Basis) * (gp[1] as Basis)) * Vector3(0.0, 0.0, -1.0)).angle_to(Vector3(0.0, 0.0, -1.0)))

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
	var bait := Node3D.new(); bait.name = "VRBootBeacon"; vb.fx_root.add_child(bait)
	# L1: the euler angles of a turn come back as the same turn
	var worst := 0.0
	for e in [Vector3(13.3, -15.9, -12.8), Vector3(-40.0, 70.0, 100.0), Vector3(179.0, -30.0, 5.0), Vector3(0.0, 0.0, 0.0), Vector3(-16.8, 12.1, 16.5)]:
		var bb: Basis = vb._tune_basis(e, false)
		var b2: Basis = vb._tune_basis(vb._tune_euler(bb), false)
		worst = maxf(worst, (bb.x - b2.x).length() + (bb.y - b2.y).length() + (bb.z - b2.z).length())
	print("L1 euler angles and back: the turns are the same ", worst < 0.0001, " (want true)")
	# L2: the shotgun's grip starts straight
	var base: Dictionary = vb._tune_base("shotgun")
	var fresh: Dictionary = vb._tune_base("paper")
	print("L2 the shotgun's grip is straight: ", snappedf(vb._tune_barrel_off(base), 0.001), " deg off (want 0), the grip itself is still the game's gun grip ", base["pos"] == vb.GUN_ORIG_POS and base["rot"] == vb.GUN_ORIG_ROT, " (want true), the paper has no whole turn ", (fresh["arot"] as Vector3).length() == 0.0 and (fresh["apos"] as Vector3).length() == 0.0, " (want true)")
	vb._gr_open()
	vb._gr_select("shotgun")
	print("L3 the room opens on it: ", snappedf(vb._tune_barrel_off(vb.item_tune), 0.001), " deg off (want 0), nothing saved: ", vb._tune_is_default(vb.item_tune, "shotgun"), " (want true)")
	print("L3b the panel says so: ", vb.tuner_aim_label.text, ", row text ", vb._tuner_text("wx"), " / ", vb._tuner_text("wf"), ", the buttons work ", not (vb.tuner_aim_btns[0] as Button).disabled, " (want true)")
	# L4: the rows move the whole hand + gun: a step turns by half a degree (fine) and 2 (coarse); positions by 1 and 5 mm
	vb._tuner_nudge("wx", 1)
	var ar1: Vector3 = vb.item_tune["arot"]
	var ar0: Vector3 = vb._tune_base("shotgun")["arot"]
	vb._tuner_nudge("wy", -1)
	vb._tuner_nudge("wz", 1)
	vb.tuner_fine = false
	vb._tuner_nudge("wx", 1)
	var ar2: Vector3 = vb.item_tune["arot"]
	vb.tuner_fine = true
	print("L4 pitch row: fine step ", snappedf(ar1.x - ar0.x, 0.001), " deg (want 0.5), then coarse ", snappedf(ar2.x - ar1.x, 0.001), " (want 2), yaw ", snappedf(vb.item_tune["arot"].y - ar0.y, 0.001), " (want -0.5), roll ", snappedf(vb.item_tune["arot"].z - ar0.z, 0.001), " (want 0.5)")
	var ap0: Vector3 = vb._tune_base("shotgun")["apos"]
	vb._tuner_nudge("wf", 1)
	vb._tuner_nudge("wu", 1)
	vb._tuner_nudge("wp", 1)
	var dp: Vector3 = (vb.item_tune["apos"] as Vector3) - ap0
	print("L5 position rows (a step is 1 mm, rounded to a tenth): forward ", absf(-dp.z * 1000.0 - 1.0) < 0.2, " (want true), up ", absf(dp.y * 1000.0 - 1.0) < 0.2, " (want true), to the palm ", absf(-dp.x * 1000.0 - 1.0) < 0.2, " (want true), the row shows ", vb._tuner_text("wx"))
	# L6: Straighten gun: the barrel is straight again and the gun's grip point has not moved
	vb._tuner_nudge("pf", 1)
	var hole_before: Vector3 = (vb._gun_tune_pose(rh) as Array)[0]
	var off_before: float = vb._tune_barrel_off(vb.item_tune)
	vb._gr_down("straight")
	var gp: Array = vb._gun_tune_pose(rh)
	print("L6 the barrel was ", snappedf(off_before, 0.01), " deg off, now ", snappedf(vb._tune_barrel_off(vb.item_tune), 0.001), " (want 0); the gun's grip point moved ", snappedf(hole_before.distance_to(gp[0]) * 1000.0, 0.001), " mm (want 0); the game pose has ", gp.size(), " parts (want 4), A*T off ", snappedf(_off(gp), 0.001), " deg (want 0)")
	# L7: a grip turned by the gun's own turn: the whole turn undoes it; the hand sits on the gun, so the hand turns by the whole turn
	vb.item_tune["rot"] = Vector3(20.0, 30.0, -10.0)
	vb._gr_down("straight")
	gp = vb._gun_tune_pose(rh)
	var kk := 0.07
	var pb: Basis = (gp[1] as Basis) * vb.GUN_TO_HAND * kk
	var pt := Transform3D(pb, (gp[3] as Vector3) - pb * vb.GUN_MODEL_GRIP)
	var pb2: Basis = ((gp[2] as Basis) * (gp[1] as Basis)) * vb.GUN_TO_HAND * kk
	var pt2 := Transform3D(pb2, (gp[0] as Vector3) - pb2 * vb.GUN_MODEL_GRIP)
	var hand_move: Transform3D = pt2 * pt.affine_inverse()
	var asm: Transform3D = vb._gr_asm_local()
	var dmax := 0.0
	for v in [Vector3.ZERO, Vector3(0.1, 0.0, 0.0), Vector3(0.0, 0.1, 0.0), Vector3(0.0, 0.0, -0.1), Vector3(-0.03, 0.05, 0.07)]:
		dmax = maxf(dmax, (hand_move * v).distance_to(asm * v))
	print("L7 the barrel is ", snappedf(vb._tune_barrel_off(vb.item_tune), 0.001), " deg off after turning the grip and straightening (want 0); the hand the game draws is moved like the room's bench: the largest difference ", snappedf(dmax * 1000.0, 0.001), " mm (want 0)")
	# L8: the left hand: the mirror image
	var lp: Array = vb._gun_tune_pose(lh)
	var rb: Vector3 = ((gp[2] as Basis) * (gp[1] as Basis)) * Vector3(0.0, 0.0, -1.0)
	var lb: Vector3 = ((lp[2] as Basis) * (lp[1] as Basis)) * Vector3(0.0, 0.0, -1.0)
	print("L8 the left hand: the grip point is the mirror image ", _near(lp[0].x, -gp[0].x, 0.00001) and _near(lp[0].y, gp[0].y, 0.00001) and _near(lp[0].z, gp[0].z, 0.00001), " (want true), the barrel direction is the mirror image ", _near(lb.x, -rb.x, 0.00001) and _near(lb.y, rb.y, 0.00001) and _near(lb.z, rb.z, 0.00001), " (want true), straight ", snappedf(_off(lp), 0.001), " deg off (want 0)")
	# L9: saved only when it is not zero, and read back
	vb._grips_save()
	var f1: String = FileAccess.get_file_as_string(vb.GRIPS_PATH)
	var want_arot: Vector3 = vb.item_tune["arot"]
	var want_apos: Vector3 = vb.item_tune["apos"]
	vb.grips_loaded = false
	vb.grip_tunes.clear()
	vb._grips_load()
	var back: Dictionary = vb.grip_tunes.get("shotgun", {})
	print("L9 saved with the whole turn: ", f1.contains("arot") and f1.contains("apos"), " (want true); read back the same: ", (back.get("arot", Vector3.ZERO) as Vector3).distance_to(want_arot) < 0.001 and (back.get("apos", Vector3.ZERO) as Vector3).distance_to(want_apos) < 0.00001, " (want true), straight ", snappedf(vb._tune_barrel_off(back), 0.01), " deg off (want 0)")
	# L10: a grip saved before the whole turn existed has none: it points where the grip turns the gun, until it is straightened
	var cfg := ConfigFile.new()
	cfg.set_value("meta", "version", vb.GRIPS_VERSION)
	cfg.set_value("shotgun", "adj", vb._tune_base("shotgun")["adj"])
	cfg.set_value("shotgun", "pos", Vector3(0.01, 0.0, 0.04))
	cfg.set_value("shotgun", "rot", Vector3(10.0, -20.0, -5.0))
	cfg.set_value("shotgun", "scale", 1.0)
	cfg.save(vb.GRIPS_PATH)
	vb.grips_loaded = false
	vb.grip_tunes.clear()
	vb._grips_load()
	var old: Dictionary = vb.grip_tunes["shotgun"]
	var off_old: float = vb._tune_barrel_off(old)
	var had_none: bool = (old["arot"] as Vector3).length() == 0.0 and (old["apos"] as Vector3).length() == 0.0
	vb._tune_straighten(old)
	print("L10 an older saved grip: it has no whole turn ", had_none, " (want true), it pointed ", snappedf(off_old, 0.01), " deg off (want about 22), now ", snappedf(vb._tune_barrel_off(old), 0.001), " (want 0)")
	vb.grip_tunes.erase("shotgun")
	# L11: (97) the other items have the whole-palm rows too; the gun-only buttons (Straighten, Aim line) stay off
	DirAccess.remove_absolute(ProjectSettings.globalize_path(vb.GRIPS_PATH))
	vb.grips_loaded = true
	vb._gr_select("paper")
	var arp: Vector3 = vb.item_tune["arot"]
	vb._tuner_nudge("wx", 1)
	print("L11 the paper: the rows show ", vb._tuner_text("wx"), " (want +0.5 deg), a press turns the whole palm ", (vb.item_tune["arot"] as Vector3) != arp, " (want true), the gun's buttons are off ", (vb.tuner_aim_btns[0] as Button).disabled, " (want true), the label says ", vb.tuner_aim_label.text)
	# L12: the aim line: on the shotgun's bench, along the controller's forward direction through the muzzle
	vb._gr_select("shotgun")
	vb._gr_refresh()
	var base_xf: Transform3D = vb._gr_bench_base_xf()
	var ln: MeshInstance3D = vb.gr_aim
	var along: Vector3 = ln.global_transform.basis.z.normalized()
	var muzzle: Vector3 = vb._gr_bench_xf() * (vb._gr_item_local() * vb.GUN_MODEL_MUZZLE)
	var rel: Vector3 = muzzle - ln.global_transform.origin
	var dist_line: float = (rel - along * rel.dot(along)).length()
	print("L12 the aim line is shown ", ln.visible, " (want true), along the controller's forward direction ", along.distance_to(-base_xf.basis.z.normalized()) < 0.0001, " (want true), through the muzzle ", snappedf(dist_line, 0.0001), " (want 0)")
	vb._gr_down("aimline")
	vb._gr_down("aimline")
	vb._gr_down("aimline")
	vb._gr_refresh()
	print("L13 the button switches it: shown ", ln.visible, " (want false), the button says ", vb.tuner_aimline_btn.text)
	vb._gr_down("aimline")
	vb._gr_select("paper")
	print("L14 on the paper there is no line: ", not ln.visible, " (want true)")
	# L15: with the gun straight the barrel on the bench lies along the line; the muzzle ahead of the neck of the stock goes the same way
	vb._gr_select("shotgun")
	vb.item_tune["rot"] = Vector3(20.0, 30.0, -10.0)
	vb._gr_down("straight")
	vb._gr_refresh()
	var neck: Vector3 = vb._gr_bench_xf() * (vb._gr_item_local() * vb.GUN_MODEL_GRIP)
	var muz: Vector3 = vb._gr_bench_xf() * (vb._gr_item_local() * vb.GUN_MODEL_MUZZLE)
	var barrel: Vector3 = (muz - neck).normalized()
	var fwd: Vector3 = -base_xf.basis.z.normalized()
	print("L15 straightened: the barrel on the bench points ", snappedf(rad_to_deg(barrel.angle_to(fwd)), 0.1), " deg from the controller's forward direction (the model's barrel line leans a little from the neck: want under 4)")
	quit()
