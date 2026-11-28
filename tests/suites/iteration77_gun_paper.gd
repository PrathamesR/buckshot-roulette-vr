extends SceneTree
# (iteration 77) the grips of the shotgun and of the god letter / waiver: they are in the grip tuner room, and the game holds them the way the
# room shows them (the same transform in the room's hold and in the game's own gun / paper code), for each hand; nothing changed = the game's own
# way as before.
var vb
func _close(a: Transform3D, b: Transform3D) -> float:
	return (a.origin - b.origin).length() * 1000.0 + (a.basis.x - b.basis.x).length() + (a.basis.y - b.basis.y).length() + (a.basis.z - b.basis.z).length()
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
	# the room: the two new items
	var bait := Node3D.new(); bait.name = "VRBootBeacon"; vb.fx_root.add_child(bait)
	print("A1 the room opens: ", vb._gr_open(), " (want true), ", vb.gr_item_btns.size(), " item buttons (want 12), shotgun ", vb.gr_item_btns.has("shotgun"), " (want true), paper ", vb.gr_item_btns.has("paper"), " (want true)")
	vb._gr_select("shotgun")
	var zero0: Dictionary = vb._tune_new()                          # (82) the shotgun starts with the game's own gun grip: these checks are of the plain hold (all zero)
	for zk in zero0:
		vb.item_tune[zk] = zero0[zk]
	vb._gr_refresh()
	var gx0: Transform3D = vb._gr_item_local()
	var neck: Vector3 = gx0 * vb.GUN_MODEL_GRIP
	print("A2 the shotgun (a stand-in: no game gun here) is on the bench with the grip 'shotgun': key ", vb.tuner_key, " (want shotgun), shape ", vb.gr_base, " (want fist), the neck of the stock is in the middle of the fist: ", snappedf(neck.distance_to(vb.ITEM_FIST_HOLE) * 1000.0, 0.01), " mm (want 0), the barrel points forward: ", (gx0.basis.y.normalized().dot(Vector3(0.0, 0.0, -1.0)) > 0.99), " (want true), up is up ", (gx0.basis.z.normalized().dot(Vector3.UP) > 0.99), " (want true)")
	vb._gr_select("paper")
	var px0: Transform3D = vb._gr_item_local()
	var fr0: Array = vb._paper_tune_frame(false, vb.GR_PAPER_M.y, vb.GR_PAPER_M.x, {})
	print("A3 the paper letter is on the bench (grip 'paper'): key ", vb.tuner_key, " (want paper), the sheet's middle is where the game stands it with nothing changed ", snappedf((px0.origin - (fr0[2] as Vector3)).length() * 1000.0, 0.01), " mm (want 0), its face points to the palm side ", (px0.basis.z.normalized().dot(Vector3(-1.0, 0.0, 0.0)) > 0.99), " (want true), the top is up ", (px0.basis.y.normalized().dot(Vector3.UP) > 0.99), " (want true)")
	var bar: Vector3 = px0 * Vector3(0.0, 0.0, 0.0)
	var hole_m: Vector3 = px0 * vb.item_grasp
	print("A4 the sheet's bottom edge is in the fist: the held point of the sheet is at the fist's channel ", snappedf(hole_m.distance_to(vb.PP_FIST_HOLE) * 1000.0, 0.01), " mm (want 0) and the sheet's middle is ", snappedf(bar.distance_to(hole_m) * 100.0, 0.1), " cm from it (want 14.5)")
	# the size row does nothing for the gun, and works for the paper
	vb._tuner_nudge("sz", 1)
	var paper_scale: float = float(vb.item_tune["scale"])
	vb._gr_select("shotgun")
	vb._tuner_nudge("sz", 1)
	print("A5 the size row: the paper letter's size changed ", snappedf(paper_scale, 0.001) != 1.0, " (want true), the gun's did not ", snappedf(float(vb.item_tune["scale"]), 0.001), " (want 1)")
	vb._gr_leave()
	vb.grip_tunes.clear()
	vb.grips_loaded = false
	DirAccess.remove_absolute(ProjectSettings.globalize_path(vb.GRIPS_PATH))
	# the game's gun: a copy of this one in the room
	var gm := Node3D.new(); scene.add_child(gm); gm.name = "shotgun main parent"
	gm.transform = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-90.0)) * Basis.from_scale(Vector3.ONE * 0.065), Vector3(0.0, 0.5, -4.0))
	var body := MeshInstance3D.new(); var bmm := BoxMesh.new(); bmm.size = Vector3(0.45, 13.0, 1.2); body.mesh = bmm; gm.add_child(body)
	var fl := Node3D.new(); fl.name = "muzzle flash"; gm.add_child(fl)
	var fm := MeshInstance3D.new(); var fq := QuadMesh.new(); fm.mesh = fq; fl.add_child(fm)
	vb.gun_main = gm
	print("B1 the room opens with the game's gun in the scene: ", vb._gr_open(), " (want true)")
	vb._gr_select("shotgun")
	var cnt: int = vb.gr_item.get_child_count()
	print("B2 the bench gun is a copy of the game's meshes (the muzzle flash left out): ", cnt, " (want 1), its size in metres per unit ", snappedf(float(vb.gr_item.get_meta("kk")), 0.0001), " (want 0.065), the live copy is not kept in a file any more (the file holds the game-scene gun, 80) ", ResourceLoader.exists(vb.GR_GUN_CACHE), " (want false)")
	vb._gr_leave()
	vb.gun_main = null
	print("B3 the room opens without the game's gun: ", vb._gr_open(), " (want true)")
	vb._gr_select("shotgun")
	print("B4 no gun in the scene, no kept file, no game scene: the stand-in of boxes: ", vb.gr_item.get_child_count(), " (want 6), size ", snappedf(float(vb.gr_item.get_meta("kk")), 0.0001), " (want 0.065)")
	vb._gr_leave()
	vb.gun_main = gm
	# C: holding the gun in the game
	vb.grip_tunes.clear()
	vb.grips_loaded = false
	vb.gun_prop = vb._gun_clone()
	vb.fx_root.add_child(vb.gun_prop)
	vb.gun_state = 1
	vb.gun_hand = rh
	rh.holding = true
	rh.grip.global_transform = Transform3D(Basis(Vector3.UP, deg_to_rad(10.0)), Vector3(0.3, 1.0, -0.3))
	lh.grip.global_transform = Transform3D(Basis(Vector3.UP, deg_to_rad(-10.0)), Vector3(-0.3, 1.0, -0.3))
	vb._gun_pose(rh, 0.0)
	var t0: Transform3D = vb.gun_prop.global_transform
	print("C1 nothing changed: the game's own way (no tuned hand): ", vb._gun_tune_pose(rh).is_empty(), " (want true), the hand shape ", vb._choose_pose(rh) != "tuned", " (want true)")
	var t: Dictionary = vb._tune_new()
	t["pos"] = Vector3(0.01, 0.02, -0.015)
	t["rot"] = Vector3(8.0, 25.0, -12.0)
	t["bones"] = {"Index_Proximal_R": Vector3(30.0, 0.0, 0.0), "Thumb_Metacarpal_R": Vector3(0.0, 10.0, 0.0)}
	vb._grips_load()
	vb.grip_tunes["shotgun"] = t
	vb._gun_pose(rh, 0.0)
	var t1: Transform3D = vb.gun_prop.global_transform
	var gp: Array = vb._gun_tune_pose(rh)
	print("C2 a grip saved for the gun: the tuned hand is used ", not gp.is_empty(), " (want true), the hand shape ", vb._choose_pose(rh), " (want tuned), the gun moved ", snappedf(_close(t0, t1), 0.01) > 5.0, " (want true)")
	var tm := (rh.poses["tuned"] as MeshInstance3D).mesh as ArrayMesh
	var worst := 0.0
	var tv: PackedVector3Array = tm.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var bv: PackedVector3Array = (vb.pose_meshes["R_fist"] as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for i in tv.size():
		worst = maxf(worst, tv[i].distance_to(bv[i]) * 1000.0)
	print("C3 the hand has the fingers of the grip (the index finger moved from the fist) ", worst > 5.0, " (want true)")
	# the room's hold of the same grip is the same transform as the game's
	vb.world_scale = 1.0
	vb._gr_open()
	vb._gr_select("shotgun")
	vb.grip_tunes["shotgun"] = t
	vb.item_tune = vb.grip_tunes["shotgun"]
	vb.item_hand = rh
	vb._gr_special_setup("shotgun", "right", vb.gr_item)
	vb.gr_item.scale = Vector3.ONE * vb.gr_k0
	var rx: Transform3D = vb._item_hold_xf(rh)
	print("C4 the room's hold of the gun (right hand) is the game's: the gun stands where the room put it in the hand, difference ", snappedf(_close(rx, t1), 0.01), " (want 0)")
	var v1: Transform3D = rh.visual.global_transform
	var rel_game: Transform3D = v1.affine_inverse() * t1
	var rel_room: Transform3D = vb._gr_item_local()
	print("C5 and the hand sits on the gun like the room's hand does (the gun in the hand's frame, difference to the bench) ", snappedf(_close(rel_game, rel_room), 0.01), " (want 0)")
	vb.item_hand = null
	vb._gr_leave()
	# the left hand
	vb.gun_hand = lh
	rh.holding = false
	lh.holding = true
	vb.gun_gy = vb.GUN_MODEL_GRIP.y
	vb._gun_pose(lh, 0.0)
	var tl: Transform3D = vb.gun_prop.global_transform
	var vl: Transform3D = lh.visual.global_transform
	vb._gr_open()
	vb._gr_select("shotgun")
	vb.grip_tunes["shotgun"] = t
	vb.item_tune = vb.grip_tunes["shotgun"]
	vb.item_hand = lh
	vb._gr_special_setup("shotgun", "left", vb.gr_item)
	vb.gr_item.scale = Vector3.ONE * vb.gr_k0
	var lx: Transform3D = vb._item_hold_xf(lh)
	print("C6 the left hand holds the gun with the same grip (mirrored): the room's hold is the game's, difference ", snappedf(_close(lx, tl), 0.01), " (want 0), the hand shape ", vb._choose_pose(lh), " (want tuned)")
	# mirror: the left hand's gun is the right hand's gun mirrored (grips at the same height, turned the other way)
	rh.grip.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.3, 1.0, -0.3))
	lh.grip.global_transform = Transform3D(Basis.IDENTITY, Vector3(-0.3, 1.0, -0.3))
	vb.item_hand = null
	vb._gr_leave()
	vb.gun_hand = rh
	rh.holding = true
	lh.holding = false
	vb._gun_pose(rh, 0.0)
	var mr: Transform3D = vb.gun_prop.global_transform
	vb.gun_hand = lh
	rh.holding = false
	lh.holding = true
	vb.gun_gy = vb.GUN_MODEL_GRIP.y
	vb._gun_pose(lh, 0.0)
	var ml: Transform3D = vb.gun_prop.global_transform
	var mx := Basis.from_scale(Vector3(-1.0, 1.0, 1.0))
	var mb: Basis = mx * mr.basis * mx
	print("C7 the left hand's gun is the right hand's mirrored (barrel and up directions) ", snappedf((mb.y.normalized() - ml.basis.y.normalized()).length(), 0.001), " (want 0), ", snappedf((mb.z.normalized() - ml.basis.z.normalized()).length(), 0.001), " (want 0), and the neck sits at the mirrored place relative to the hand (within half a millimetre) ", absf((ml.origin - lh.grip.global_transform.origin).length() - (mr.origin - rh.grip.global_transform.origin).length()) * 1000.0 < 0.5, " (want true)")
	vb.gun_state = 0
	vb.gun_hand = null
	lh.holding = false
	rh.holding = false
	vb.grip_tunes.clear()
	vb.grips_loaded = false
	# D: the paper letter
	var pr := Node3D.new(); scene.add_child(pr)
	var sm := MeshInstance3D.new(); var sbm := BoxMesh.new(); sbm.size = Vector3(0.21, 0.297, 0.003); sm.mesh = sbm; pr.add_child(sm)
	vb.pp_root = pr
	vb.pp_f = Vector3(0.0, 0.0, 1.0)
	vb.pp_u = Vector3(0.0, 1.0, 0.0)
	vb.pp_c = Vector3.ZERO
	vb.pp_size = Vector3(0.21, 0.297, 0.003)
	vb.pp_k = 1.0
	vb.pp_kind = "god"
	vb.pp_auto = false
	rh.grip.global_transform = Transform3D(Basis(Vector3.UP, deg_to_rad(15.0)), Vector3(0.2, 1.0, -0.4))
	lh.grip.global_transform = Transform3D(Basis(Vector3.UP, deg_to_rad(-15.0)), Vector3(-0.2, 1.0, -0.4))
	vb._paper_take(rh)
	var gb_r: Basis = rh.grip.global_transform.basis
	var face_old: Vector3 = gb_r * (vb.pp_rel_b * Vector3(0.0, 0.0, 1.0))
	var to_head: Vector3 = vb.xr_cam.global_position - (rh.grip.global_transform * vb.PP_FIST_HOLE)
	print("D1 nothing changed: the sheet faces your head as before ", face_old.dot(to_head.normalized()) > 0.5, " (want true), no tuned hand ", vb._choose_pose(rh) != "tuned", " (want true)")
	vb.pp_hand = null
	rh.holding = false
	var pt: Dictionary = vb._tune_new()
	pt["pos"] = Vector3(0.01, -0.015, 0.02)
	pt["rot"] = Vector3(10.0, 25.0, -15.0)
	pt["scale"] = 1.15
	pt["bones"] = {"Middle_Proximal_R": Vector3(-20.0, 0.0, 0.0)}
	vb._grips_load()
	vb.grip_tunes["paper"] = pt
	for side in ["right", "left"]:
		var hh = rh if side == "right" else lh
		vb.pp_hand = null
		hh.holding = false
		vb._paper_take(hh)
		var pose_name: String = vb._choose_pose(hh)
		var gxf: Transform3D = hh.grip.global_transform
		var gbb: Basis = gxf.basis.orthonormalized()
		var game_xf := Transform3D(gbb * vb.pp_rel_b, gxf.origin + gbb * vb.pp_goal_o - (gbb * vb.pp_rel_b) * vb.pp_c)
		vb._gr_open()
		vb._gr_select("paper")
		vb.grip_tunes["paper"] = pt
		vb.item_tune = vb.grip_tunes["paper"]
		vb.item_hand = hh
		vb._gr_special_setup("paper", side, vb.gr_item)
		vb.gr_item.scale = Vector3.ONE * vb.gr_k0
		var room_xf: Transform3D = vb._item_hold_xf(hh)
		print("D2 ", side, " hand: the sheet is held where the room puts it, difference ", snappedf(_close(game_xf, room_xf), 0.01), " (want 0), the tuned hand ", pose_name, " (want tuned), turned about 1.15 times bigger ", snappedf((gbb * vb.pp_rel_b).x.length(), 0.001), " (want 1.15)")
		vb.item_hand = null
		vb._gr_leave()
		vb.pp_hand = null
		hh.holding = false
	# the letter in the left hand is the right hand's mirrored: its face points to the other side
	vb.pp_hand = null
	vb._paper_take(rh)
	var fr_r: Vector3 = rh.grip.global_transform.basis.orthonormalized() * (vb.pp_rel_b * Vector3(0.0, 0.0, 1.0))
	vb.pp_hand = null
	rh.holding = false
	vb._paper_take(lh)
	var fr_l: Vector3 = lh.grip.global_transform.basis.orthonormalized() * (vb.pp_rel_b * Vector3(0.0, 0.0, 1.0))
	var fl_r: Vector3 = rh.grip.global_transform.basis.orthonormalized().inverse() * fr_r
	var fl_l: Vector3 = lh.grip.global_transform.basis.orthonormalized().inverse() * fr_l
	print("D3 in the hand's frame the left hand's sheet faces are the right's mirrored: ", snappedf((Vector3(-fl_r.x, fl_r.y, fl_r.z) - fl_l).length(), 0.001), " (want 0)")
	# E: trying the paper letter and the gun in the room's own hold buttons
	vb.grip_tunes.clear()
	vb.grips_loaded = false
	vb.pp_hand = null
	lh.holding = false
	rh.holding = false
	vb.gun_state = 0
	vb.gun_hand = null
	vb.item_hand = null
	vb.item_node = null
	vb.pp_kind = ""
	vb._gr_open()
	vb._gr_select("paper")
	vb._gr_down("hand:left")
	var held_left: bool = vb.gr_hold_hand == lh
	var left_rb: Vector3 = vb.item_rb.z
	vb._gr_down("hand:left")
	print("E1 the paper letter in the left hand for a try: ", held_left, " (want true), its face points to the +X side in the left hand ", snappedf(left_rb.x, 0.01), " (want 1), back on the bench it is the right hand's again ", snappedf(vb.item_rb.z.x, 0.01), " (want -1), the bench shows it ", vb.gr_item.get_parent() == vb.gr_bench, " (want true)")
	vb._gr_select("shotgun")
	var zero2: Dictionary = vb._tune_new()
	for zk in zero2:
		vb.item_tune[zk] = zero2[zk]
	vb._gr_down("hand:right")
	print("E2 the shotgun in the right hand for a try: ", vb.gr_hold_hand == rh, " (want true), the hand shape ", vb.item_fist, " (want fist), the gun is held by the neck of the stock: ", snappedf(((vb._item_hold_xf(rh) * vb.item_grasp) - (rh.grip.global_transform * vb.ITEM_FIST_HOLE)).length() * 1000.0, 0.01), " mm from the middle of the fist (want 0)")
	vb._gr_down("hand:right")
	vb._gr_leave()
	# a grip saved for the paper does not change what the key 'paper' means for a hand with nothing changed
	vb.grip_tunes.clear()
	vb.grips_loaded = false
	DirAccess.remove_absolute(ProjectSettings.globalize_path(vb.GRIPS_PATH))
	print("D4 with no grip the paper and the gun are not tuned: ", vb._hold_tuned_ready(rh, "paper"), " ", vb._hold_tuned_ready(rh, "shotgun"), " (want false false)")
	quit()
