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
	vb.grip_size_match = false      # (75) the mock items are not the game's real sizes: no size match to the single-player box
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
	var t2 := danim.add_track(Animation.TYPE_VALUE); danim.track_set_path(t2, NodePath("dealer hands parent/hand parent_right:position"))
	danim.track_insert_key(t2, 0.0, Vector3(-0.03, -0.018, -2.83)); danim.track_insert_key(t2, 0.7, Vector3(-25.03, -0.018, 0.019)); danim.track_insert_key(t2, 1.14667, Vector3(-25.03, -0.018, 0.019))
	danim.track_insert_key(t2, 1.55, Vector3(-7.29, 2.11, -2.0)); danim.track_insert_key(t2, 2.1, Vector3(-0.03, -8.4, -2.83))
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
	var hold_err = func(par: Node3D, h) -> float:
		return (par.global_transform.origin - vb._item_hold_xf(h).origin).length() / ws
	# ---- C: the handcuffs held out to the dealer stay in the hand (they used to glide up again from the table)
	free_hands.call(); far.call(); vb.item_down.clear()
	put_reach.call(rh, Vector3(-5.0, 0.3, -4)); rh.grip_sq = false; step.call(3)
	rh.grip_sq = true; step.call(3)
	print("C1 took the handcuffs: ", vb.item_br != null and str(vb.item_br.get("itemName")))
	var cuffs_par: Node3D = vb.item_node
	var hold_p := Vector3(0.0, 1.6, -7.0)
	for i in 40:
		rh.grip.global_transform = Transform3D(Basis.IDENTITY, Vector3(-5.0, 1.0, -4).lerp(hold_p, float(i) / 39.0))
		step.call(1)
	var used_at := -1
	for i in 120:
		step.call(1)
		if vb.item_handoff:
			used_at = i
			break
	var worst := 0.0
	for i in 30:
		step.call(1)
		if is_instance_valid(cuffs_par):
			worst = maxf(worst, hold_err.call(cuffs_par, rh))
	print("C2 held out to the dealer: taken=", used_at >= 0, " (want true) furthest the cuffs got from the hand afterwards=", snappedf(worst, 0.001), " m (want 0)")
	print("C3 the hand-over clock runs: handoff_t>0=", vb.handoff_t > 0.0, " item_t past the glide=", vb.item_t >= vb.ITEM_BLEND_S, " (want true true)")
	vb._titem_end(false, "test"); free_hands.call(); far.call()
	if is_instance_valid(cuffs_par):
		cuffs_par.get_child(1).interactionAllowed = true
	# ---- M: the magnifying glass breaks only on a real hit
	vb.item_down.clear(); vb.rit_down.clear()
	spw.sequenceArray = ["live", "blank"]
	sg.collider_shotgun.collision_layer = 1; vb.gun_col_seen = true
	put_reach.call(rh, Vector3(-2.5, 0.5, -4)); rh.grip_sq = false; step.call(3)
	rh.grip_sq = true; step.call(3)
	print("M1 took the glass: ", vb.item_br != null and str(vb.item_br.get("itemName")))
	var mpar: Node3D = vb.item_node
	var tyy: float = vb._item_table_y()
	var low_of = func():
		var lw := INF
		for i in 8:
			lw = minf(lw, (mpar.global_transform * vb.item_loc.get_endpoint(i)).y)
		return lw
	var lift_to = func(h_m: float):
		var cl: float = low_of.call()
		rh.grip.global_transform = Transform3D(rh.grip.global_transform.basis, rh.grip.global_position + Vector3(0, tyy + h_m * ws - cl, 0)); step.call(20)
	# fast swing that stops 4 cm above the table
	lift_to.call(0.25)
	for i in 40:
		if float(low_of.call()) - tyy <= 0.045 * ws:
			break
		rh.grip.global_transform = Transform3D(rh.grip.global_transform.basis, rh.grip.global_position + Vector3(0, -0.021 * ws, 0))
		step.call(1)
	step.call(20)
	print("M2 fast swing that stops 4 cm short of the table: stage=", vb.mag_stage, " (want 0) lowest above table=", snappedf((float(low_of.call()) - tyy) / ws, 0.001), " m")
	# a gentle tap: 0.5 m/s onto the table
	lift_to.call(0.08)
	for i in 14:
		rh.grip.global_transform = Transform3D(rh.grip.global_transform.basis, rh.grip.global_position + Vector3(0, -0.008 * ws, 0))
		step.call(1)
	step.call(10)
	print("M3 gentle tap on the table (0.5 m/s): stage=", vb.mag_stage, " (want 0)")
	# real smash: 1.9 m/s into the table
	lift_to.call(0.25)
	for i in 14:
		rh.grip.global_transform = Transform3D(rh.grip.global_transform.basis, rh.grip.global_position + Vector3(0, -0.03 * ws, 0))
		step.call(1)
		if vb.mag_stage == 1:
			break
	print("M4 hard hit on the table: stage=", vb.mag_stage, " (want 1)")
	rh.grip_sq = false; step.call(6); free_hands.call(); far.call()
	# ---- S: the saw sticks to the barrel and drags
	vb.item_down.clear(); vb.rit_down.clear()
	spw.sequenceArray = ["live", "blank"]; rm.barrelSawedOff = false
	put_reach.call(rh, Vector3(5.0, 0.5, -4)); rh.grip_sq = false; step.call(3)
	rh.grip_sq = true; step.call(3)
	print("S1 took the saw: ", vb.item_br != null and str(vb.item_br.get("itemName")))
	var spar: Node3D = vb.item_node
	var segc: Vector3 = vb._node_world_aabb(seg, false).get_center()
	rh.grip.global_transform = Transform3D((Basis(Vector3.UP, deg_to_rad(90.0)) * Basis(Vector3.RIGHT, PI)), segc + Vector3(0, 0.03 * ws, 0)); step.call(30)
	var gax: Vector3 = (vb._gun_xf().basis * Vector3.UP).normalized()
	var sx: Vector3 = (spar.global_transform.basis * Vector3(1, 0, 0)).normalized()
	var want_b: Basis = vb._item_hold_xf(rh).basis.orthonormalized()
	var turned: float = rad_to_deg(want_b.get_rotation_quaternion().angle_to(spar.global_transform.basis.orthonormalized().get_rotation_quaternion()))
	print("S2 saw at the cut: caught=", vb.saw_eng >= 0.99, " (want true) the saw is turned by ", snappedf(turned, 0.1), " deg (want 0: it stays as the hand holds it)")
	rh.visual.transform = Transform3D(Basis.from_scale(Vector3.ONE * ws), Vector3.ZERO); step.call(1)     # (the mod does this every frame in _update_hand_poses)
	var vis_off: Vector3 = rh.visual.global_position - rh.grip.global_position
	var saw_off: Vector3 = spar.global_position - vb._item_hold_xf(rh).origin
	# the blade's edge lies on the barrel: the lowest point of the saw's box above the barrel's middle line = the barrel's half thickness
	var sgb: AABB = vb._saw_local_box(seg, vb.gun_main.global_transform)
	var bxs: AABB = vb._saw_local_box(spar, spar.global_transform)
	var cutp: Vector3 = vb._gun_xf() * Vector3(sgb.get_center().x, sgb.position.y if absf(sgb.position.y) < absf(sgb.end.y) else sgb.end.y, sgb.get_center().z)
	var nn: Vector3 = sx.cross(gax).normalized()
	if nn.dot(spar.global_transform * bxs.get_center() - cutp) < 0.0:
		nn = -nn
	var low := INF
	for i in 8:
		low = minf(low, (spar.global_transform * bxs.get_endpoint(i) - cutp).dot(nn))
	var gxs: Transform3D = vb._gun_xf()
	var radn: float = Vector2(nn.dot(gxs.basis.x.normalized()) * sgb.size.x * 0.5 * gxs.basis.x.length(), nn.dot(gxs.basis.z.normalized()) * sgb.size.z * 0.5 * gxs.basis.z.length()).length()
	print("S3 the hand goes with the saw: moved ", snappedf(vis_off.length() / ws * 100.0, 0.1), " cm, the saw ", snappedf(saw_off.length() / ws * 100.0, 0.1), " cm (want the same, under 8); the edge is ", snappedf((low - radn) / ws * 1000.0, 0.1), " mm off the barrel (want 0)")
	var base: Vector3 = rh.grip.global_position
	var axis_w: Vector3 = sx
	var n_frames := 0
	for i in 600:
		var off: float = sin(float(i) * 0.2) * 0.06 * ws
		rh.grip.global_transform = Transform3D((Basis(Vector3.UP, deg_to_rad(90.0)) * Basis(Vector3.RIGHT, PI)), base + axis_w * off)
		step.call(1)
		n_frames += 1
		if vb.rit != "" or rm.barrelSawedOff:
			break
	print("S4 sawing while caught: sawn off=", rm.barrelSawedOff, " (want true) after ", n_frames, " frames dmg=", rm.currentShotgunDamage, " (want 2)")
	await create_timer(1.2).timeout
	step.call(60); free_hands.call(); far.call()
	# pulled off: the saw lets go of the barrel
	seg.visible = true; rm.barrelSawedOff = false; vb.item_down.clear(); vb.rit_down.clear()
	var saw2 = mk_item(spawn, "handsaw", Vector3(5.0, 0.0, -6), Vector3(5.2, 0.4, 1.1), Vector3(0.5, 0, 0))
	im.items_dynamicInteractionArray.append(saw2[1])
	put_reach.call(rh, Vector3(5.0, 0.5, -6)); rh.grip_sq = false; step.call(3)
	rh.grip_sq = true; step.call(3)
	segc = vb._node_world_aabb(seg, false).get_center()
	rh.grip.global_transform = Transform3D((Basis(Vector3.UP, deg_to_rad(90.0)) * Basis(Vector3.RIGHT, PI)), segc + Vector3(0, 0.03 * ws, 0)); step.call(30)
	var c_before: bool = vb.saw_eng >= 0.99
	rh.grip.global_transform = Transform3D((Basis(Vector3.UP, deg_to_rad(90.0)) * Basis(Vector3.RIGHT, PI)), segc + Vector3(0, 0.25 * ws, 0)); step.call(30)
	print("S5 second saw caught=", c_before, " (want true); pulled 22 cm up: let go of the barrel=", vb.saw_eng == 0.0, " (want true)")
	rh.grip_sq = false; step.call(6); free_hands.call(); far.call()
	# ---- L: the briefcase latches are plain buttons again
	var latch_p := Node3D.new(); scene.add_child(latch_p); latch_p.global_position = Vector3(8, 1.0, -3)
	var latch = mk_box_branch(latch_p, "latch left", Vector3(0.3, 0.3, 0.3))
	latch.interactionAllowed = true
	vb.hint_nodes.append(latch)
	vb.shape_cache.clear()
	var tip_put = func(h, wp: Vector3):
		h.grip.global_transform = Transform3D(Basis.IDENTITY, wp - h.tip_local * ws)
	var pressed0: int = inter.pressed.size()
	tip_put.call(rh, latch_p.global_position + Vector3(1.0, 0, 0)); vb._update_poke(0.016); vb._update_poke(0.016)
	tip_put.call(rh, latch_p.global_position + Vector3(0.12, 0, 0)); vb._update_poke(0.016); vb._update_poke(0.016)
	print("L1 fingertip touches the latch from the side: clicks=", inter.pressed.size() - pressed0, " (want 1) alias=", inter.pressed.back() if inter.pressed.size() > pressed0 else "-")
	for i in 10:
		vb._update_poke(0.016)
	print("L2 keeping the finger there does not click again: clicks=", inter.pressed.size() - pressed0, " (want 1)")
	vb.hint_nodes.erase(latch); far.call()
	# ---- P: the god letter sits in the fist, lit like the room
	var gsrc := MeshInstance3D.new(); var gq := BoxMesh.new(); gq.size = Vector3(0.21 * ws, 0.30 * ws, 0.002 * ws); gsrc.mesh = gq
	var gmat := StandardMaterial3D.new(); gmat.albedo_color = Color(0.9, 0.88, 0.8); gq.material = gmat
	scene.add_child(gsrc); gsrc.global_position = Vector3(0, 1.0, -6)
	rh.grip.global_transform = Transform3D(Basis.IDENTITY, Vector3(1.5, 1.2, -5.0)); lh.grip.global_transform = Transform3D(Basis.IDENTITY, Vector3(-30, 1.2, -5.0))
	rh.holding = false; lh.holding = false
	vb._paper_begin("god", gsrc)
	print("P1 god letter is in a hand: ", vb.pp_hand == rh, " (want right)")
	for i in 3:
		vb._paper_update(0.016)
	var gb: Basis = rh.grip.global_transform.basis.orthonormalized()
	var hole: Vector3 = rh.grip.global_transform.origin + gb * (vb.PP_FIST_HOLE * ws)
	var pc: Vector3 = vb.pp_root.global_transform * vb.pp_c
	var upv: Vector3 = (vb.pp_root.global_transform.basis * vb.pp_u).normalized()
	var hgt: float = absf(vb.pp_size.dot(vb.pp_u)) * vb.pp_k
	var bottom_mid: Vector3 = pc - upv * (hgt * 0.5)
	var rel: Vector3 = gb.inverse() * (bottom_mid - hole)
	print("P2 the bottom edge runs through the fist: up offset=", snappedf(rel.y / ws, 0.001), " (want about -0.018) across=", snappedf(rel.x / ws, 0.001), " (want 0)")
	var nrm: Vector3 = (vb.pp_root.global_transform.basis * vb.pp_f).normalized()
	var rgt: Vector3 = upv.cross(nrm).normalized()
	print("P3 the sheet stands up out of the fist: up side=", upv.dot(gb.y + Vector3.UP) > 0.0, " edge along the fist's channel |right . grip z|=", snappedf(absf(rgt.dot(gb.z)), 0.01), " (want 1) faces the head: ", nrm.dot(vb.xr_cam.global_position - pc) > 0.0)
	var graded := 0
	var lights := 0
	for c in vb.pp_root.find_children("*", "", true, false):
		if c is OmniLight3D:
			lights += 1
		if c is MeshInstance3D:
			for s in (c as MeshInstance3D).mesh.get_surface_count():
				var m = (c as MeshInstance3D).get_surface_override_material(s)
				if m is ShaderMaterial and (m as ShaderMaterial).shader.code.contains("render_mode unshaded, cull_disabled"):
					graded += 1
	print("P4 paper look (iteration 93: unshaded, the game's grading taken out): graded surfaces=", graded, " (want 1) own lights=", lights, " (want 0)")
	# P6: (iteration 93) the copy's colour on the SCREEN is a fixed one (paper_tone): unshaded shader with the grading taken out, both sides, the letter-brightness setting is its tone
	var tone_ok := true
	var nsurf := 0
	for c in vb.pp_root.find_children("*", "MeshInstance3D", true, false):
		for s in (c as MeshInstance3D).mesh.get_surface_count():
			var m = (c as MeshInstance3D).get_surface_override_material(s)
			if m is ShaderMaterial:
				nsurf += 1
				tone_ok = tone_ok and is_equal_approx(float((m as ShaderMaterial).get_shader_parameter("tone")), vb.paper_tone) and vb.paper_tone < 0.9 and vb.paper_tone > 0.4
	print("P6 the copy is drawn at a fixed brightness on the screen: ", nsurf, " surface (want 1), tone = the letter brightness setting and neither white nor dim ", tone_ok, " (want true)")
	vb._paper_end("test", false)
	# P5: (iteration 88) the god letter is in the hand at once: no rise from the box, no flight into the hand. In the very frame it begins it
	# stands exactly where it stays, turned and sized as it stays (a sheet bigger than the hand size is already shrunk), and it does not move in the hand afterwards.
	gsrc.global_transform = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(50.0)) * Basis(Vector3.UP, deg_to_rad(120.0)), Vector3(0, 1.0, -6))
	rh.holding = false; lh.holding = false
	gq.size = Vector3(0.42 * ws, 0.60 * ws, 0.002 * ws)
	vb._paper_begin("god", gsrc)
	var gb5: Basis = rh.grip.global_transform.basis.orthonormalized()
	var q_held: Quaternion = vb.pp_rel_b.orthonormalized().get_rotation_quaternion()
	var q_now: Quaternion = (gb5.inverse() * vb.pp_root.global_transform.basis).orthonormalized().get_rotation_quaternion()
	var off_turn := rad_to_deg(q_held.angle_to(q_now))
	var c_now: Vector3 = gb5.inverse() * ((vb.pp_root.global_transform * vb.pp_c) - rh.grip.global_position)
	var off_pos: float = c_now.distance_to(vb.pp_goal_o) / ws
	var sz_now: float = vb.pp_root.global_transform.basis.get_scale().x
	var c_first := c_now
	for i in 6:
		vb._paper_update(0.05)
	var c_later: Vector3 = gb5.inverse() * ((vb.pp_root.global_transform * vb.pp_c) - rh.grip.global_position)
	print("P5 the god letter is in the hand in its first frame: hand=", vb.pp_hand == rh, " (want true) off its held place by ", snappedf(off_turn, 0.1), " degrees (want 0) and ", snappedf(off_pos, 0.001), " m (want 0), size ", snappedf(sz_now, 0.001), " (want the hand size ", snappedf(vb.pp_k, 0.001), "), moved in the hand over the next 6 frames by ", snappedf(c_first.distance_to(c_later) / ws, 0.001), " m (want 0), game clock ", Engine.time_scale)
	vb._paper_end("test", false)
	# P7: (iteration 88) the game's form is still down in the box when its sound starts: the copy is made as the form will stand in front of the camera
	# (the "grab form" animation's last keys), so it is the same copy, in the same place in the hand, as one made from a form already standing there
	var mk_god := func(gname: String, gat: Vector3, ganim: bool):
		var gpar := Node3D.new(); gpar.name = gname; scene.add_child(gpar)
		gpar.global_transform = Transform3D(Basis.from_scale(Vector3.ONE * 1.5), gat)
		var gnode := MeshInstance3D.new(); gnode.name = "release form1_001"; var gmesh := BoxMesh.new(); gmesh.size = Vector3(0.773, 0.01, 1.0); gnode.mesh = gmesh
		var gmat2 := StandardMaterial3D.new(); gmesh.material = gmat2
		gpar.add_child(gnode)
		var gp0 := Vector3(93.3437, -1.37467, 0.620878)
		var gr0 := Vector3(1.25946, 1.5708, 3.14159)
		var gs0 := Vector3(2.25431, 2.64509, 2.64509)
		var gp1 := Vector3(92.8055, 1.96682, 0.446629)
		var gr1 := Vector3(0.28585, -1.5708, 0.0)
		var gs1 := Vector3(2.94527, 3.45584, 3.45584)
		if ganim:
			gnode.position = gp0; gnode.rotation = gr0; gnode.scale = gs0
			var gan := AnimationPlayer.new(); gan.name = "animator_god release form"; gpar.add_child(gan)
			var glib := AnimationLibrary.new(); var ganim_a := Animation.new(); ganim_a.length = 0.65
			var gvals := {"position": [gp0, gp1], "rotation": [gr0, gr1], "scale": [gs0, gs1]}
			for gkey in ["position", "rotation", "scale"]:
				var gtrack := ganim_a.add_track(Animation.TYPE_VALUE)
				ganim_a.track_set_path(gtrack, NodePath("release form1_001:" + gkey))
				ganim_a.track_insert_key(gtrack, 0.0, (gvals[gkey] as Array)[0])
				ganim_a.track_insert_key(gtrack, 0.65, (gvals[gkey] as Array)[1])
			glib.add_animation("grab form", ganim_a); gan.add_animation_library("", glib)
		else:
			gnode.position = gp1; gnode.rotation = gr1; gnode.scale = gs1
		return gnode
	rh.holding = false; lh.holding = false
	var g_box: MeshInstance3D = mk_god.call("god_box", Vector3(0, 1.0, -9), true)
	var g_front: MeshInstance3D = mk_god.call("god_front", Vector3(0, 1.0, -9), false)
	vb._paper_begin("god", g_box)
	var box_res := [vb.pp_f, vb.pp_u, vb.pp_k, vb.pp_size, vb.pp_root.global_transform, vb.pp_hand == rh]
	vb._paper_end("test", false)
	rh.holding = false; lh.holding = false
	vb._paper_begin("god", g_front)
	var d_f: float = (box_res[0] as Vector3).distance_to(vb.pp_f)
	var d_u: float = (box_res[1] as Vector3).distance_to(vb.pp_u)
	var d_k: float = absf(float(box_res[2]) - vb.pp_k)
	var d_sz: float = (box_res[3] as Vector3).distance_to(vb.pp_size)
	var xa: Transform3D = box_res[4]
	var xb: Transform3D = vb.pp_root.global_transform
	var d_x: float = xa.origin.distance_to(xb.origin) / ws + (xa.basis[0] - xb.basis[0]).length() + (xa.basis[1] - xb.basis[1]).length() + (xa.basis[2] - xb.basis[2]).length()
	print("P7 a form still in the box gives the same copy as one standing in front: front axis off by ", snappedf(d_f, 0.001), ", up axis ", snappedf(d_u, 0.001), ", hand size ", snappedf(d_k, 0.001), ", sheet size ", snappedf(d_sz, 0.001), ", pose in the hand ", snappedf(d_x, 0.001), " (want all 0), in the hand: ", box_res[5], " (want true)")
	vb._paper_end("test", false)
	# ---- G: the second hand on the gun
	take_gun.call(rh)
	rh.grip.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 1.5, -1.0))
	lh.grip.global_transform = Transform3D(Basis.IDENTITY, Vector3(-5.0, 1.5, 2.0)); lh.grip_sq = false
	for i in 6:
		step.call(1)
	var gpos: Vector3 = rh.grip.global_position
	var axis: Vector3 = (vb.gun_muzzle - gpos).normalized()
	var line_pt := func(t_m): return gpos + axis * (float(t_m) * ws)
	lh.grip_sq = true; step.call(3)
	lh.grip.global_transform = Transform3D(Basis.IDENTITY, (line_pt.call(0.18) as Vector3) + Vector3(0, -0.03 * ws, 0.05 * ws)); step.call(3)
	print("G1 a hand that is already squeezed comes onto the barrel: holds=", vb.gun_sup_hand == lh, " (want true)")
	lh.grip_sq = false; step.call(6)
	print("G2 grip opened for 0.1 s: still holds=", vb.gun_sup_hand == lh, " (want true)")
	lh.grip_sq = true; step.call(3)
	lh.grip_sq = false
	for i in 40:
		step.call(1)
	print("G3 grip open for 0.64 s: let go=", vb.gun_sup_hand == null, " (want true)")
	lh.grip_sq = true; step.call(3)
	print("G4 squeezed again on the barrel: holds=", vb.gun_sup_hand == lh, " (want true)")
	var held: Vector3 = lh.grip.global_position
	lh.grip.global_transform = Transform3D(Basis.IDENTITY, held + axis * (0.30 * ws)); step.call(3)
	print("G5 hand slid 30 cm further out along the barrel while squeezing: let go=", vb.gun_sup_hand == null, " (want true)")
	lh.grip_sq = false; step.call(3)
	# the trigger is pulled while holding with both hands: the second hand stays on through the shot
	lh.grip.global_transform = Transform3D(Basis.IDENTITY, (line_pt.call(0.18) as Vector3) + Vector3(0, -0.03 * ws, 0.05 * ws)); step.call(2)
	lh.grip_sq = true; step.call(3)
	vb.gun_state = 2; vb.gun_t = 0.0
	lh.grip_sq = false; step.call(10)
	print("G6 during the shot (state 2) a short loosening: still holds=", vb.gun_sup_hand == lh, " (want true)")
	lh.grip_sq = true; step.call(2)
	vb._gun_release("test"); free_hands.call(); far.call()
	quit()
