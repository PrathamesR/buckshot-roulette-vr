extends SceneTree
const M = preload("@MOCKS@/mocks22.gd")
var vb
var inter
func mk_box_branch(parent: Node, alias: String, size: Vector3) -> Node:
	var b = load("@MOCKS@/mock_branch2.gd").new()
	b.interactionAlias = alias
	parent.add_child(b)
	var bd := StaticBody3D.new(); var cs := CollisionShape3D.new(); var bx := BoxShape3D.new()
	bx.size = size; cs.shape = bx; bd.add_child(cs); parent.add_child(bd)
	return b
func mk_item(spawn: Node3D, nm: String, pos: Vector3, msize: Vector3, moff: Vector3):
	var par := MeshInstance3D.new(); spawn.add_child(par); par.position = pos
	var ind = load("@MOCKS@/mock_ind29.gd").new(); par.add_child(ind)
	var b = mk_box_branch(par, "item", Vector3(1.0, 1.0, 1.0))
	b.itemName = nm
	var vis := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = msize; vis.mesh = bm; vis.position = moff; par.add_child(vis)
	return [par, b]
func _initialize():
	vb = load("@MOD@").new()
	root.add_child(vb); vb.set_process(false); vb.set_physics_process(false)
	vb.fx_root = Node3D.new(); root.add_child(vb.fx_root)
	vb._make_gun_label(); vb._make_hint_label(); vb._make_ring()
	vb.origin = XROrigin3D.new(); vb.xr_cam = XRCamera3D.new(); vb.origin.add_child(vb.xr_cam); root.add_child(vb.origin)
	vb.dot = MeshInstance3D.new(); vb.blackout = MeshInstance3D.new(); vb.vignette = MeshInstance3D.new()
	root.add_child(vb.dot); root.add_child(vb.blackout); root.add_child(vb.vignette)
	vb.left_hand = vb._make_hand("left", Color.BLUE)
	vb.right_hand = vb._make_hand("right", Color.RED)
	var scene := Node3D.new(); scene.name = "main"; root.add_child(scene)
	vb.cur_scene = scene
	inter = load("@MOCKS@/mock_inter23.gd").new(); scene.add_child(inter); vb.interaction = inter
	vb.regime_big = true; vb.world_scale = 13.2; vb.mode = "table"; vb.walk_to_table = false
	var ws := 13.2
	for h in [vb.left_hand, vb.right_hand]:
		h.was_active = true; h.holding = false
	vb.xr_cam.global_position = Vector3(0, 2.0, 0)
	# ---- the gun: a long body along Y, a pump, a cut segment
	var gun_main := Node3D.new(); gun_main.name = "shotgun main parent"; scene.add_child(gun_main)
	gun_main.position = Vector3(0, 0.5, -8)
	gun_main.transform = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-90)) * Basis.from_scale(Vector3.ONE * 0.9), Vector3(0, 0.5, -8))   # barrel +Y lies along -Z... (model Y -> world -Z)
	var body := MeshInstance3D.new(); body.name = "shotgun parent new"; gun_main.add_child(body)
	var bm := BoxMesh.new(); bm.size = Vector3(0.45, 13.0, 1.2); body.mesh = bm
	var br = mk_box_branch(body, "shotgun", Vector3(40, 40, 40))     # the huge click box
	var col = body.get_child(body.get_child_count() - 1)
	var pump := MeshInstance3D.new(); pump.name = "shotgun-forearm_003"; var pm := BoxMesh.new(); pm.size = Vector3(0.6, 2.0, 0.6); pump.mesh = pm
	body.add_child(pump); pump.position = Vector3(0, 3.08, 0)
	var shp := MeshInstance3D.new(); shp.name = "shell parent"; var shm := BoxMesh.new(); shm.size = Vector3(0.3, 0.8, 0.3); shp.mesh = shm; pump.add_child(shp); shp.visible = false; shp.position = Vector3(0.5, 0, 0)
	var mflash := Node3D.new(); mflash.name = "muzzle flash"; body.add_child(mflash); mflash.position = Vector3(0, 6.6, 0)
	var mfm := MeshInstance3D.new(); mfm.name = "muzzle flash mesh"; var mfq := QuadMesh.new(); mfm.mesh = mfq; mflash.add_child(mfm)
	var seg := MeshInstance3D.new(); seg.name = "shotgun cut segment"; var sm := BoxMesh.new(); sm.size = Vector3(0.4, 1.0, 0.4); seg.mesh = sm
	body.add_child(seg); seg.position = Vector3(0, 6.2, 0)
	var segmgr = M.MockSeg.new(); segmgr.name = "segment manager"; seg.add_child(segmgr)
	var spark := MeshInstance3D.new(); spark.name = "spark"; var spq := QuadMesh.new(); var spm := StandardMaterial3D.new(); spm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; spq.material = spm; spark.mesh = spq; body.add_child(spark)
	var okm := StandardMaterial3D.new(); okm.albedo_color = Color(0.3, 0.3, 0.3); bm.material = okm
	var gh := MeshInstance3D.new(); gh.name = "dealer hand_shotgun right"; gh.mesh = SphereMesh.new(); gh.visible = false; body.add_child(gh)
	var sg = load("@MOCKS@/mock_sg2.gd").new(); scene.add_child(sg)
	sg.collider_shotgun = col
	sg.speaker_live = load("@MOCKS@/mock_speaker.gd").new(); sg.add_child(sg.speaker_live)
	sg.speaker_blank = load("@MOCKS@/mock_speaker.gd").new(); sg.add_child(sg.speaker_blank)
	inter.shotgun = sg
	vb.hint_nodes.append(br)
	# ---- the game's item machinery
	var im = load("@MOCKS@/mock_im29.gd").new(); scene.add_child(im)
	var intake = mk_box_branch(Node3D.new(), "briefcase intake", Vector3(1, 1, 1))
	scene.add_child(intake.get_parent()); intake.get_parent().global_position = Vector3(-30, 0, 0)
	im.interaction_intake = intake
	var spawn := Node3D.new(); scene.add_child(spawn); im.itemSpawnParent = spawn
	inter.itemManager = im
	var ii = load("@MOCKS@/mock_ii29.gd").new(); scene.add_child(ii); inter.itemInteraction = ii
	var rm = M.MockRM.new(); scene.add_child(rm); ii.roundManager = rm
	var spw = M.MockSpawner.new(); scene.add_child(spw); rm.shellSpawner = spw
	ii.perm = M.MockPerm.new(); scene.add_child(ii.perm)
	ii.cursor = M.MockCursor.new(); scene.add_child(ii.cursor)
	ii.amounts = M.MockAmounts.new(); scene.add_child(ii.amounts)
	ii.itemManager = M.MockIMgr.new()
	var hcount = M.MockHealth.new(); hcount.name = "health counter"; scene.add_child(hcount)
	for n in ["beer", "magnifying glass", "handsaw", "handcuffs", "cigarettes", "inverter", "expired medicine"]:
		var a = M.MockAmount.new(); a.itemName = n; ii.amounts.array_amounts.append(a)
	# shell machinery
	var holder := MeshInstance3D.new(); holder.name = "shell parent_ejecting player side"; holder.mesh = SphereMesh.new(); scene.add_child(holder)
	var em = M.MockEject.new(); em.name = "shell eject manager"; holder.add_child(em)
	em.shellSpawner = spw; em.mesh = holder; em.animator = AnimationPlayer.new(); holder.add_child(em.animator)
	var lib := AnimationLibrary.new(); lib.add_animation("RESET", Animation.new()); em.animator.add_animation_library("", lib)
	var ex = M.MockExamine.new(); ex.name = "shell examine"; scene.add_child(ex); ex.shellParent = shp
	# dealer hands animation (the handcuffs hand-over)
	var dh_root := Node3D.new(); dh_root.name = "dealer hands root"; scene.add_child(dh_root)
	var dhp := Node3D.new(); dhp.name = "dealer hands parent"; dh_root.add_child(dhp); dhp.position = Vector3(0, 1, -20)
	var cuffprop := Node3D.new(); cuffprop.name = "handcuffs dealer hand2"; dhp.add_child(cuffprop)
	var dan := AnimationPlayer.new(); dh_root.add_child(dan); dan.root_node = NodePath("..")
	var danim := Animation.new(); danim.length = 3.1
	var t5 := danim.add_track(Animation.TYPE_VALUE); danim.track_set_path(t5, NodePath("dealer hands parent/handcuffs dealer hand2:position"))
	danim.track_insert_key(t5, 0.6, Vector3(1, 1, 1)); danim.track_insert_key(t5, 0.9, Vector3(2, 2, 2))
	var t4 := danim.add_track(Animation.TYPE_VALUE); danim.track_set_path(t4, NodePath("dealer hands parent/handcuffs dealer hand2:visible"))
	danim.track_insert_key(t4, 0.0, false); danim.track_insert_key(t4, 0.6, true); danim.track_insert_key(t4, 0.9, false)
	var hpr := Node3D.new(); hpr.name = "hand parent_right"; dhp.add_child(hpr)
	var tb := danim.add_track(Animation.TYPE_VALUE); danim.track_set_path(tb, NodePath("dealer hands parent/hand parent_right:position"))
	danim.track_insert_key(tb, 0.0, Vector3(-0.03, -0.018, -2.83)); danim.track_insert_key(tb, 0.7, Vector3(-25.03, -0.018, 0.019)); danim.track_insert_key(tb, 1.14667, Vector3(-25.03, -0.018, 0.019))
	danim.track_insert_key(tb, 1.55, Vector3(-7.29, 2.11, -2.0)); danim.track_insert_key(tb, 2.1, Vector3(-0.03, -8.4, -2.83))
	var dlib := AnimationLibrary.new(); dlib.add_animation("dealer get handcuffed", danim); dan.add_animation_library("", dlib)
	ii.animator_dealerHands = dan
	ii.animator_playerHands = AnimationPlayer.new(); scene.add_child(ii.animator_playerHands)
	var cpar := MeshInstance3D.new(); cpar.name = "player cuff bar"; scene.add_child(cpar); cpar.position = Vector3(-6.0, 1.0, -3.0)
	var cbar := MeshInstance3D.new(); cbar.name = "handcuffs player bar"; cpar.add_child(cbar); cbar.position = vb.CUFF_POS_A; cbar.rotation = vb.CUFF_ROT_A; cbar.visible = false
	var can := AnimationPlayer.new(); can.name = "animator_handcuffs player bar"; cpar.add_child(can)
	var clib := AnimationLibrary.new(); clib.add_animation("RESET", Animation.new()); var chk := Animation.new(); chk.length = 1.0; clib.add_animation("check handcuffs", chk); can.add_animation_library("", clib)
	var dealer := Node3D.new(); dealer.name = "dealer model parent"; scene.add_child(dealer); dealer.global_position = Vector3(0, 0, -30)
	# ---- items on the table
	var beer = mk_item(spawn, "beer", Vector3(2.5, 0.0, -4), Vector3(1.45, 2.65, 1.49), Vector3(0, 1.3, 0))
	var mag = mk_item(spawn, "magnifying glass", Vector3(-2.5, 0.0, -4), Vector3(0.3, 3.9, 1.7), Vector3(0, 0.3, 0))
	var saw = mk_item(spawn, "handsaw", Vector3(5.0, 0.0, -4), Vector3(5.2, 0.4, 1.1), Vector3(0.5, 0, 0))
	var cuf = mk_item(spawn, "handcuffs", Vector3(-5.0, 0.0, -4), Vector3(3.0, 0.6, 3.0), Vector3(0, 0, 0))
	im.items_dynamicInteractionArray = [beer[1], mag[1], saw[1], cuf[1]]
	vb.shape_cache.clear()
	vb.gun_state = 0
	var rh = vb.right_hand
	var lh = vb.left_hand
	var reach_off := Vector3(0.0, 0.0, -0.05) * ws
	var put_reach = func(h, wp: Vector3):
		h.grip.global_transform = Transform3D(Basis.IDENTITY, wp - reach_off)
	var step = func(n: int, dt := 0.016):
		for i in n:
			vb.t_alive += dt
			vb.poke_boxes.clear()
			vb._flick_update(dt)
			vb._update_gun(dt)
			vb._update_items(dt)
			vb._update_cuffs(dt)
			vb._hint_finish()
			vb._ring_finish()
	vb.t_alive = 10.0
	vb.item_down.clear(); vb.gun_down.clear()
	var _tdc := DirAccess.make_dir_recursive_absolute('user://vr_mod'); DirAccess.remove_absolute(vb.TUT_PATH)
	step.call(2)
	var wav := AudioStreamWAV.new(); wav.format = AudioStreamWAV.FORMAT_8_BITS; wav.mix_rate = 8000; wav.stereo = false
	var wd := PackedByteArray(); wd.resize(800); wd.fill(128); wav.data = wd
	ii.sound_use_burnerphone = wav; ii.sound_use_adrenaline = wav; ii.sound_use_inverter = wav
	ii.items = im
	ii.hands = load("@MOCKS@/mock_hands.gd").new(); scene.add_child(ii.hands)
	ii.camera = load("@MOCKS@/mock_cam.gd").new(); scene.add_child(ii.camera)
	var free_hands = func():
		rh.grip_sq = false; lh.grip_sq = false
		for i in 6:
			step.call(1)
		vb.item_down.clear(); vb.gun_down.clear(); vb.rit_down.clear(); vb.pp_down.clear()
		rh.holding = false; lh.holding = false
	var far = func():
		rh.grip.global_transform = Transform3D(Basis.IDENTITY, Vector3(30, 1, 30)); lh.grip.global_transform = Transform3D(Basis.IDENTITY, Vector3(-30, 1, 30)); step.call(3)
	var gun_main_n: Node3D = scene.find_child("shotgun main parent", true, false)
	# ---- gun setup
	var take_gun = func(hand):
		free_hands.call(); far.call(); vb._gun_release("test")
		sg.collider_shotgun.collision_layer = 1; vb.gun_col_seen = true
		spw.sequenceArray = ["blank", "live", "blank"]; rm.barrelSawedOff = false
		hand.grip_sq = false; step.call(3); vb.gun_down.clear()
		put_reach.call(hand, vb._gun_xf() * Vector3(0.0, -2.0, 0.0)); step.call(3)
		hand.grip_sq = true; step.call(3)
	take_gun.call(rh)
	rh.grip.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 1.5, -1.0))
	lh.grip.global_transform = Transform3D(Basis.IDENTITY, Vector3(-5.0, 1.5, 2.0)); lh.grip_sq = false
	for i in 6:
		step.call(1)
	var gpos: Vector3 = rh.grip.global_position
	print("S0 gun in the right hand: state=", vb.gun_state, " (want 1) sup=", vb.gun_sup_hand, " (want null) muzzle ahead=", snappedf((vb.gun_muzzle - gpos).length() / ws, 0.01), " m")
	# the muzzle point is where? use the axis from grip to muzzle
	var axis: Vector3 = (vb.gun_muzzle - gpos).normalized()
	var line_pt := func(t_m): return gpos + axis * (float(t_m) * ws)
	# a squeeze at the stock (5 cm from the gun hand): no hold
	lh.grip.global_transform = Transform3D(Basis.IDENTITY, (line_pt.call(0.07) as Vector3) + Vector3(0, 0, 0.05 * ws)); lh.grip_sq = false; step.call(2)
	# ---- (iteration 87) the second hand's grips on the gun: "shotgun~hand1".."hand4" (made in the grip room), the free hand takes the gun at one of them
	var tgt := func(t_m, side_m := -0.04) -> Vector3:
		return (line_pt.call(t_m) as Vector3) + Vector3(0.0, float(side_m) * ws, 0.0)
	var try_grab = func(target: Vector3, hand = null) -> int:
		var h2 = lh if hand == null else hand
		h2.grip_sq = false; step.call(3)
		h2.grip.global_transform = Transform3D(Basis.IDENTITY, target + Vector3(0.0, 0.0, 0.05 * ws)); step.call(2)
		h2.grip_sq = true; step.call(3)
		var n: int = vb.gun_sup_n if vb.gun_sup_hand == h2 else -1
		h2.grip_sq = false; step.call(60)
		return n
	var reach_of = func(i: int, side = "left") -> Vector3:
		var g: Array = vb._gun2_grips(side)
		return vb.gun_prop.global_transform * ((g[i] as Dictionary)["reach"] as Vector3)
	vb.grips_loaded = true
	vb.grip_tunes = {}
	print("H0 no grip for the second hand: ", (vb._gun2_grips("left") as Array).size(), " grips (want 0), the free hand takes the gun on the barrel at 16 cm: ", try_grab.call(tgt.call(0.16)), " and at 22 cm: ", try_grab.call(tgt.call(0.22)), " (want 0 0: held, the plain way)")
	# an untouched copy of the main grip is no grip
	var ta: Dictionary = vb._tune_entry("shotgun~hand1")
	print("H1 an untouched spot (a copy of the shotgun's grip) is no grip: ", (vb._gun2_grips("left") as Array).size(), " grips (want 0), counts as default=", vb._tune_is_default(ta, "shotgun~hand1"), " (want true)")
	# two grips: the hand 8 cm further along the gun / 6 cm the other way
	ta["pos"] = (ta["pos"] as Vector3) + Vector3(0.0, 0.0, 0.09)
	var tsb: Dictionary = vb._tune_entry("shotgun~hand2")
	tsb["pos"] = (tsb["pos"] as Vector3) + Vector3(0.0, 0.0, -0.07)
	tsb["adj"][0] = 0.5
	var gl: Array = vb._gun2_grips("left")
	var gr_: Array = vb._gun2_grips("right")
	print("H2 two grips set: ", gl.size(), " (want 2) for the left hand, ", gr_.size(), " for the right; numbers ", (gl[0] as Dictionary)["n"], ",", (gl[1] as Dictionary)["n"], " (want 1,2)")
	var w1: Vector3 = reach_of.call(0)
	var w2: Vector3 = reach_of.call(1)
	print("H3 the two places on the gun are ", snappedf(w1.distance_to(w2) / ws, 0.01), " m apart (want 0.16), the hand's own place (stock) ", snappedf(w1.distance_to(gpos) / ws, 0.01), " m / ", snappedf(w2.distance_to(gpos) / ws, 0.01), " m from the gun hand")
	var nr0: int = vb._gun_off_near(w1, gl)
	var nr1: int = vb._gun_off_near(w2, gl)
	var nrx: int = vb._gun_off_near((w1 + w2) * 0.5, gl)
	print("H4 which grip a point is at: on 1=", nr0, " (want 0), on 2=", nr1, " (want 1), halfway=", nrx, " (want -1)")
	# the free hand takes the gun there, and has that grip
	var got1: int = try_grab.call(w1)
	var got2: int = try_grab.call(w2)
	print("H5 the free hand at the first place holds grip ", got1, " (want 1), at the second ", got2, " (want 2)")
	# no hold elsewhere any more
	var a_far: int = try_grab.call(tgt.call(0.45))
	var a_mid: int = try_grab.call((w1 + w2) * 0.5)
	print("H6 elsewhere on the barrel no hold: far ahead=", a_far, ", between the places=", a_mid, " (want -1 -1)")
	var a_near: int = try_grab.call(w1 + Vector3(0.0, 0.0, 0.025 * ws))
	print("H7 2.5 cm off a place still takes it: grip ", a_near, " (want 1)")
	# the preview: the free hand comes near, is not squeezed
	lh.grip_sq = false
	lh.grip.global_transform = Transform3D(Basis.IDENTITY, w2 + Vector3(0.0, 0.0, 0.05 * ws)); step.call(40)
	var prev_hand_ok: bool = vb.gun_prev_hand == lh and vb.gun_prev_n == 2
	var want_vis: Transform3D = vb.gun_prop.global_transform * ((vb._gun2_grips("left")[1] as Dictionary)["rel"] as Transform3D)
	var dvis: float = (lh.visual.global_transform.origin - want_vis.origin).length() / ws
	print("H8 (121) the free hand near the second place, grip not held: no preview: ", vb.gun_prev_hand == null, " (want true)")
	lh.grip_sq = true; step.call(10)
	print("H8b with the grip held it is on grip ", vb.gun_sup_n if vb.gun_sup_hand == lh else vb.gun_prev_n, " (want 2)")
	lh.grip_sq = false; step.call(20)
	var pose_c: String = vb._choose_pose(lh)
	print("H9 its hand shape: ", pose_c, " (want tuned when this hand has the tuned shape: ", lh.poses.has("tuned"), ")")
	lh.grip.global_transform = Transform3D(Basis.IDENTITY, tgt.call(0.45) + Vector3(0.0, 0.0, 0.05 * ws)); step.call(6)
	print("H10 moved away: no preview=", vb.gun_prev_hand == null and vb.gun_prev_n == 0, " (want true), shape ", vb._choose_pose(lh), " (want not tuned)")
	# held: the hand stays on the gun with that grip and the gun follows the main hand; the pump area still works as before
	lh.grip_sq = false; step.call(4)
	lh.grip.global_transform = Transform3D(Basis.IDENTITY, w1 + Vector3(0.0, 0.0, 0.05 * ws)); step.call(3)
	lh.grip_sq = true; step.call(10)
	var held: bool = vb.gun_sup_hand == lh and vb.gun_sup_n == 1
	var vis_on: float = (lh.visual.global_transform.origin - (vb.gun_prop.global_transform * ((vb._gun2_grips("left")[0] as Dictionary)["rel"] as Transform3D)).origin).length() / ws
	print("H11 held with grip 1=", held, " (want true), the hand on the gun within ", snappedf(vis_on, 0.01), " m (want 0)")
	lh.grip_sq = false; step.call(60)
	print("H12 let go: n back to ", vb.gun_sup_n, " (want 0), hand=", vb.gun_sup_hand, " (want <null>)")
	# saved and read back
	vb.grips_loaded = true
	vb._grips_save()
	vb.grips_loaded = false
	vb.grip_tunes = {}
	vb._grips_load()
	var back: Array = vb._gun2_grips("left")
	print("H13 saved and read back: ", back.size(), " grips (want 2), numbers ", (back[0] as Dictionary)["n"], ",", (back[1] as Dictionary)["n"], ", same place=", (vb.gun_prop.global_transform * ((back[0] as Dictionary)["reach"] as Vector3)).distance_to(w1) / ws < 0.01, " (want true)")
	# the left hand's own grip
	var tl: Dictionary = vb._tune_entry("shotgun~hand1")
	tl["left"] = vb._tune_copy(tl)
	(tl["left"] as Dictionary)["pos"] = (tl["pos"] as Vector3) + Vector3(0.0, 0.0, 0.03)
	var left_t: Dictionary = vb._gun2_tune(1, "left")
	var right_t: Dictionary = vb._gun2_tune(1, "right")
	print("H14 the left hand's own grip is used by the left hand=", (left_t["pos"] as Vector3).is_equal_approx((tl["left"] as Dictionary)["pos"]), " (want true), the right hand's is the main one=", (right_t["pos"] as Vector3).is_equal_approx(tl["pos"]), " (want true)")
	# the mirrored case: the left hand has the gun, the right hand is the second one
	vb.grips_loaded = true
	vb._gun_release("test"); free_hands.call(); far.call()
	take_gun.call(lh)
	lh.grip.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 1.5, -1.0))
	rh.grip.global_transform = Transform3D(Basis.IDENTITY, Vector3(5.0, 1.5, 2.0)); rh.grip_sq = false
	for i in 6:
		step.call(1)
	var wr: Vector3 = reach_of.call(0, "right")
	var wr2: Vector3 = reach_of.call(1, "right")
	var m1: int = try_grab.call(wr, rh)
	var m2: int = try_grab.call(wr2, rh)
	var m3: int = try_grab.call(wr + (wr - wr2).normalized() * (0.4 * ws) + Vector3(0.0, 0.2 * ws, 0.0), rh)
	print("H15 left hand has the gun: the right hand at the first place holds grip ", m1, " (want 1), at the second ", m2, " (want 2), 20 cm off ", m3, " (want -1)")
	vb._gun_release("test"); free_hands.call(); far.call()
	# ---- (iteration 91) the free hand that takes the pump keeps a second-hand grip instead of closing into the plain fist
	vb.grips_loaded = true
	take_gun.call(rh)
	rh.grip.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 1.5, -1.0))
	lh.grip.global_transform = Transform3D(Basis.IDENTITY, Vector3(-5.0, 1.5, 2.0)); lh.grip_sq = false
	for i in 6:
		step.call(1)
	var pcl = vb._gun_pump_clone()
	var pbx: AABB = vb._node_world_aabb(pcl, true)
	var pump_c: Vector3 = pbx.get_center()
	lh.grip_sq = false; step.call(3)
	lh.grip.global_transform = Transform3D(Basis.IDENTITY, pump_c + Vector3(0.0, 0.0, 0.05 * ws)); step.call(3)
	lh.grip_sq = true; step.call(4)
	var near_i: int = vb._gun_off_near(pump_c, vb._gun2_grips("left"), 100.0)
	var gl91: Array = vb._gun2_grips("left")
	var best_n := -1
	var best_d := INF
	for g in gl91:
		var dd: float = pump_c.distance_to(vb.gun_prop.global_transform * ((g as Dictionary)["reach"] as Vector3))
		if dd < best_d:
			best_d = dd
			best_n = int((g as Dictionary)["n"])
	print("P1 the free hand squeezes at the pump: it holds the pump=", vb.rit_hand == lh and vb.gun_pump_hand == lh, " (want true), it shows second-hand grip ", vb.gun_pump_n, " (want ", best_n, ", the nearest), the grip's place was found=", near_i >= 0, " (want true)")
	vb.gun_pump_k = 1.0
	step.call(3)
	var on_pump: Transform3D = vb.gun_pump_node.global_transform * vb.gun_pump_rel
	print("P2 the hand sits on the pump with its grip within ", snappedf((lh.visual.global_transform.origin - on_pump.origin).length() / ws, 0.01), " m (want 0)")
	var tmi := MeshInstance3D.new(); tmi.mesh = ArrayMesh.new(); lh.poses["tuned"] = tmi; lh.visual.add_child(tmi)
	print("P3 its hand shape: ", vb._choose_pose(lh), " (want tuned when the grip's shape could be built: ", vb._gun2_ready(lh, vb.gun_pump_n), ")")
	lh.grip_sq = false; step.call(8)
	print("P4 let go of the pump: no grip kept=", vb.gun_pump_n == 0 and vb.gun_pump_hand == null, " (want true)")
	vb.grip_tunes = {}
	lh.grip_sq = false; step.call(3)
	lh.grip.global_transform = Transform3D(Basis.IDENTITY, pump_c + Vector3(0.0, 0.0, 0.05 * ws)); step.call(3)
	lh.grip_sq = true; step.call(4)
	print("P5 a gun without second-hand grips: the hand holds the pump=", vb.gun_pump_hand == lh, " (want true) and keeps the plain fist, grip ", vb.gun_pump_n, " (want 0)")
	vb._gun_release("test"); free_hands.call(); far.call()
	quit()
