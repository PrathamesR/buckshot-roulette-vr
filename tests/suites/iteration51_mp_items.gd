extends SceneTree
# (iteration 51, with L: iteration 99) Multiplayer items and the shotgun the single-player way, with mocks of the game's MP_ classes: the frame only
# on what a hand is at, the single-player item laid over the game's item, the use request instead of the single-player
# bookkeeping, the host's answer (the shell), the single-player gun in the hand (grip, barrel, aim, trigger, the game's
# pickup and Shoot, put back, after the shot, second hand), and the single-player pieces read from a scene file.
var vb
func mk(src: String) -> Object:
	var gs := GDScript.new()
	gs.source_code = src
	gs.reload()
	return gs.new()
func mk_branch(parent: Node3D, alias: String, size: Vector3, nm := "mp_interaction branch") -> Node:
	var b = mk("extends Node\nvar interactionAlias := \"\"\nvar interactionAlias_sub := \"\"\nvar itemName := \"\"\nvar interactionAllowed := true\nvar interactionInvalid := false\nvar grid_index := 0\n")
	b.name = nm
	b.interactionAlias = alias
	parent.add_child(b)
	var bd := StaticBody3D.new(); var cs := CollisionShape3D.new(); var bx := BoxShape3D.new()
	bx.size = size; cs.shape = bx; bd.add_child(cs); parent.add_child(bd)
	return b
func mp_item(parent: Node3D, nm: String, pos: Vector3, mesh: Mesh) -> Node3D:
	var p := Node3D.new(); p.name = "item parent_" + nm; parent.add_child(p); p.global_position = pos
	var ind = mk("extends Node\nvar lerpEnabled := true\n"); p.add_child(ind)
	var br = mk_branch(p, "item", Vector3(1.2, 1.4, 1.2)); br.itemName = nm
	p.move_child(br, 1)
	var m := MeshInstance3D.new(); m.name = "mesh_" + nm; m.mesh = mesh; p.add_child(m)
	return p
func n_frames() -> int:
	return vb.poke_boxes.size()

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
	var ws := 13.2
	vb.world_scale = ws
	var scene := Node3D.new(); scene.name = "mp_main"; root.add_child(scene)
	current_scene = scene
	vb.cur_scene = scene
	vb.t_alive = 5.0
	vb.xr_cam.global_transform = Transform3D(Basis(Vector3.UP, deg_to_rad(90.0)), Vector3(10, 9, 0))     # looking along -x, over the table
	# ---- your user instance
	var inst := Node3D.new(); inst.name = "user instance_main1"; scene.add_child(inst)
	var props = mk("extends Node\nvar socket_number := 2\nvar is_active := true\nvar major_permission_enabled := true\nvar instance_root\nvar cam\nvar interaction\nvar mouse_raycast\nvar look_manager\nvar item_interaction\nvar item_manager\nvar is_stealing_item := false\nvar is_holding_item_to_place := false\nvar is_holding_shotgun := false\nvar is_interacting_with_item := false\nvar is_viewing_jammer := false\nvar shotgun\nvar intermediary\nvar health_current := 4\nvar has_turn := true\nvar permissions\nvar turn_prompts := 0\nfunc SetTurnControllerPrompts(b):\n\tturn_prompts += 1\n")
	props.name = "user_properties"; inst.add_child(props)
	props.instance_root = inst
	var im = mk("extends Node\nvar activeInteractionBranch\nvar presses := []\nfunc MainInteractionEvent():\n\tif activeInteractionBranch != null and activeInteractionBranch.interactionAllowed:\n\t\tpresses.append(str(activeInteractionBranch.interactionAlias))\n")
	root.add_child(im); props.interaction = im
	var lm = mk("extends Node\nvar checking := false\n"); root.add_child(lm); props.look_manager = lm
	var ii = mk("extends Node\nvar used := []\nfunc InteractWithItemRequest(p, st := false):\n\tused.append(str(p.get_child(1).itemName) + (\" stolen\" if st else \"\"))\n")
	root.add_child(ii); props.item_interaction = ii
	var gst = mk("extends Node\nvar MAIN_shell_to_eject := \"\"\nvar MAIN_active_current_turn_socket := 2\n"); root.add_child(gst)
	var imd = mk("extends Node\nvar game_state\n"); imd.game_state = gst; root.add_child(imd)
	props.intermediary = imd
	var spk_live = mk("extends Node\nvar playing := false\n"); root.add_child(spk_live)
	var sgm = mk("extends Node\nvar shots := []\nvar picks := 0\nvar speaker_live\nvar speaker_blank\nfunc Shoot(b, s := 5):\n\tshots.append(s)\nfunc PickupShotgun():\n\tpicks += 1\n"); root.add_child(sgm)
	sgm.speaker_live = spk_live
	props.shotgun = sgm
	var perm = mk("extends Node\nvar calls := []\nfunc SetMainPermission(b):\n\tcalls.append(b)\n"); root.add_child(perm); props.permissions = perm
	vb.mp_props = props
	# the game's first-person things (hidden while an item is used by hand)
	var fpv := Node3D.new(); fpv.name = "user first person view"; inst.add_child(fpv)
	var fpi := Node3D.new(); fpi.name = "items"; fpv.add_child(fpi)
	var fp_beer := MeshInstance3D.new(); fp_beer.name = "beer can main"; fp_beer.mesh = BoxMesh.new(); fpi.add_child(fp_beer)
	var fp_jam := MeshInstance3D.new(); fp_jam.name = "jammer interactable parent"; fp_jam.mesh = BoxMesh.new(); fpi.add_child(fp_jam)
	var sbr = mk("extends Node\nvar shell\nvar mat_live_default\nvar mat_blank_default\n"); inst.add_child(sbr)
	var shm := MeshInstance3D.new(); shm.mesh = BoxMesh.new(); sbr.add_child(shm); sbr.shell = shm
	sbr.mat_live_default = StandardMaterial3D.new(); sbr.mat_blank_default = StandardMaterial3D.new()
	# another player (seat 3) across the table
	var other := Node3D.new(); scene.add_child(other)
	var op = mk("extends Node\nvar socket_number := 3\nvar health_current := 4\nvar cam\n"); op.name = "user_properties"; other.add_child(op)
	var ocm = mk("extends Node\nvar cam\n"); var ocam := Node3D.new(); other.add_child(ocam); ocam.global_position = Vector3(-14, 8.5, 0)
	ocm.cam = ocam; op.cam = ocm; root.add_child(ocm)
	# ---- the table's shotgun (the centerpiece): the single-player model, moved by MPG_OFF
	var cpv := Node3D.new(); cpv.name = "main centerpiece pivot parent"; scene.add_child(cpv); cpv.position = Vector3(0, 4, 0)
	var smp := Node3D.new(); smp.name = "shotgun main parent"; cpv.add_child(smp)
	var ssp := Node3D.new(); ssp.name = "shotgun secondary parent"; smp.add_child(ssp)
	ssp.transform = Transform3D(Basis(Vector3(0.999391, 0.0348995, 0), Vector3(0, 0, 1), Vector3(0.0348995, -0.999391, 0)), Vector3(0, 0.92, -0.29))
	var gvis := Node3D.new(); gvis.name = "shotgun visible model parent"; ssp.add_child(gvis)
	gvis.transform = Transform3D(Basis(Vector3(0, -1, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0)), Vector3(-0.09, -0.13, -0.16))
	gvis.scale = Vector3.ONE * 0.6
	var gmb := MeshInstance3D.new(); gmb.name = "shotgun mesh_base"; gvis.add_child(gmb)
	var gmi := MeshInstance3D.new(); gmi.name = "shotgun mesh_base"; var gbm := BoxMesh.new(); gbm.size = Vector3(0.43, 13.0, 1.9); gmi.mesh = gbm; gmb.add_child(gmi)
	gmi.position = Vector3(0.04, -0.3, -0.5)
	var gcp := Node3D.new(); gcp.name = "shotgun cut segment parent"; gmi.add_child(gcp)
	var gcut := MeshInstance3D.new(); gcut.name = "shotgun mesh_cut segment"; var gcm := BoxMesh.new(); gcm.size = Vector3(0.3, 1.5, 0.3); gcut.mesh = gcm; gcp.add_child(gcut)
	gcut.position = Vector3(0, 5.5, 0.2)
	var gra := Node3D.new(); gra.name = "rotator arm parent_fore stock"; ssp.add_child(gra); gra.position = Vector3(-3.1, -0.66, -0.25)
	var gfore := MeshInstance3D.new(); gfore.name = "shotgun forestock"; gfore.mesh = BoxMesh.new(); gra.add_child(gfore)
	var gcol := Node3D.new(); gcol.name = "shotgun base collider"; ssp.add_child(gcol)
	var gbr = mk_branch(gcol, "shotgun", Vector3(1.2, 1.0, 8.0), "mp_interaction branch (shotgun)")
	# ---- items on your side of the table (on slots)
	var slot := Node3D.new(); slot.name = "slot"; scene.add_child(slot)
	var cyl := CylinderMesh.new(); cyl.top_radius = 0.3; cyl.bottom_radius = 0.3; cyl.height = 1.2
	var beer := mp_item(slot, "beer", Vector3(3, 4.6, 2), cyl)
	var remote := mp_item(slot, "indicator remote", Vector3(3, 4.6, 2.9), BoxMesh.new())
	var rbp := Node3D.new(); rbp.name = "indicator remote button parent"; remote.get_node("mesh_indicator remote").add_child(rbp)
	var rbm := MeshInstance3D.new(); var rbb := BoxMesh.new(); rbb.size = Vector3(0.3, 0.1, 0.3); rbm.mesh = rbb; rbp.add_child(rbm); rbm.position = Vector3(-0.3, 0.5, 0)
	# the single-player beer as a scene file (the game's is res://instances/item_beer can.tscn)
	var f := FileAccess.open("user://t51_ib.gd", FileAccess.WRITE)
	f.store_string("extends Node\nvar interactionAlias := \"\"\nvar itemName := \"\"\nvar interactionAllowed := false\nvar interactionInvalid := false\n")
	f.close()
	var spb := MeshInstance3D.new(); spb.name = "beer can parent"; spb.mesh = cyl
	var spi := Node.new(); spi.name = "pickup indicator"; spb.add_child(spi); spi.owner = spb
	var spr := Node.new(); spr.name = "interaction branch"; spr.set_script(load("user://t51_ib.gd")); spb.add_child(spr); spr.owner = spb
	var spt := MeshInstance3D.new(); spt.name = "beer can_tab"; spt.mesh = BoxMesh.new(); spt.scale = Vector3.ONE * 0.1; spt.position = Vector3(0, 0.6, 0); spb.add_child(spt); spt.owner = spb
	var sps := StaticBody3D.new(); spb.add_child(sps); sps.owner = spb
	var ps := PackedScene.new(); ps.pack(spb)
	ResourceSaver.save(ps, "user://t51_beer.tscn")
	vb.mpi_scenes["beer"] = "user://t51_beer.tscn"
	vb._mp_scan_branches()
	print("I0 things found: ", vb.mp_branches.size(), " (want 3)")
	var rh = vb.right_hand
	var lh = vb.left_hand
	rh.was_active = true
	lh.was_active = true
	var put_reach = func(hh, p: Vector3, b := Basis.IDENTITY):
		hh.grip.global_transform = Transform3D(b, p - b * (Vector3(0, 0, -0.05) * ws))
	put_reach.call(lh, Vector3(-30, 0, 0))
	# ---- F: frames
	put_reach.call(rh, Vector3(-30, 0, 0)); vb.poke_boxes.clear(); vb._mp_hands(0.016)
	print("F1 hand far from everything: frames=", n_frames(), " (want 0)")
	put_reach.call(rh, Vector3(3, 4.6, 2.45)); vb.poke_boxes.clear(); vb._mp_hands(0.016)
	print("F2 hand between two items: frames=", n_frames(), " (want 1, the nearer one only)")
	put_reach.call(lh, Vector3(3, 4.6, 3.4)); vb.poke_boxes.clear(); vb._mp_hands(0.016)
	print("F3 the other hand at the other item: frames=", n_frames(), " (want 2: one per hand)")
	put_reach.call(lh, Vector3(-30, 0, 0))
	# ---- the gun's frame of reference
	vb._mpg_nodes()
	print("G0 table shotgun found: anchor=", vb.gun_main != null and vb.gun_main.name == "VRBootGunAnchor", " meshes from=", vb.gun_src == gmb, " (want true, true)")
	vb.mpg_dt = 0.016; vb._mph_gun({})
	# ---- I: the beer, the single-player way
	put_reach.call(rh, Vector3(3, 4.6, 2.0)); rh.grip_sq = false; vb.mp_sq_down.clear(); vb._mp_hands(0.016)
	rh.grip_sq = true; vb._mp_hands(0.016)
	var px: Node3D = vb.mpi_proxy
	print("I1 squeeze on the beer: single-player beer in the hand=", px != null and vb.item_hand == rh and vb.item_name == "beer", " game's beer hidden=", not beer.visible, " no click=", im.presses.is_empty(), " (want true, true, true)")
	var pb: AABB = vb._node_world_aabb(px, false)
	var mb: AABB = vb._node_world_aabb(beer, false)
	print("I2 laid exactly over the game's beer: off by ", snappedf(pb.get_center().distance_to(mb.get_center()), 0.001), " size ", snappedf(pb.size.y / mb.size.y, 0.01), " (want 0, 1); next to it on the table=", px.get_parent() == slot)
	print("I3 its single-player scripts swapped: indicator itemName=", px.get_child(0).get("itemName"), " colliders off=", (px.get_child(3) as StaticBody3D).collision_layer == 0)
	for i in 4:
		vb._update_items(0.1)
	print("I4 it follows the hand: moved off the table=", px.global_position.distance_to(Vector3(3, 4.6, 2)) > 0.1)
	rh.grip_sq = false; vb._update_items(0.1)
	print("I5 let go without using it: copy gone=", not is_instance_valid(px) or px.is_queued_for_deletion(), " game's beer back=", beer.visible, " requests=", ii.used, " hand free=", not rh.holding, " (want true, true, [], true)")
	await process_frame
	vb.mp_sq_down.clear(); put_reach.call(rh, Vector3(3, 4.6, 2.0)); vb._mp_hands(0.016); rh.grip_sq = true; vb._mp_hands(0.016)
	px = vb.mpi_proxy
	vb._update_items(0.1)
	px.set_meta("vrb_beer_open", true)                 # (iteration 91) the can has to be opened first: it is
	vb.rit_drink = 99.0                                # (drunk: the single-player tick is done)
	vb._update_items(0.016)
	print("I6 drunk: the game's use request=", ii.used, " (want [beer]) copy gone=", not is_instance_valid(px) or px.is_queued_for_deletion(), " hand free=", not rh.holding, " game's beer still hidden=", not beer.visible)
	print("I6b now rack the gun, as in single player: ", vb.rit, " (want beer_rack)")
	print("I6c the laser makes no click meanwhile: ", vb._mp_world_click(true) and im.presses.is_empty(), " (want true)")
	vb.mpg_dt = 0.016; vb._mph_gun({})
	print("I6d the table gun you see is the mod's copy: ", vb.mpg_table != null and vb.mpg_table.visible, " the game's own never drawn=", gmi.layers == 0, " its pump found by the single-player code=", vb._pump_nodes().size(), " (want true, true, 1)")
	rh.grip_sq = false; vb.mp_sq_down.clear(); put_reach.call(rh, vb.gun_main.global_transform * vb.GUN_MODEL_GRIP); vb._mp_hands(0.016)
	rh.grip_sq = true; vb._mp_hands(0.016)
	var pn0 = vb._pump_nodes()[0] if vb._pump_nodes().size() > 0 else null
	var in_hand := false
	for e in vb.gun_pairs:
		if e[0] == pn0:
			in_hand = true
	print("I6e after the beer the gun can be taken in the other hand (single player): ", vb.gun_state == 1, " the pump racked is the one in your hand=", in_hand, " (want true, true)")
	vb._mpg_release("test"); rh.grip_sq = false; vb.mp_sq_down.clear()
	var nfx: int = vb.fx_list.size()
	props.is_interacting_with_item = true; gst.MAIN_shell_to_eject = "live"
	fp_beer.visible = true
	gmi.visible = false
	vb._update_items(0.016)
	var am: Array = vb._mpi_axis_match(Vector3(0.31, 3.96, 1.77), Vector3(3.14, 0.245, 1.41))
	print("I7b a model lying another way: turned=", ((am[0] as Basis) * Vector3(0.31, 3.96, 1.77)).abs().snapped(Vector3.ONE * 0.01), " scale=", snappedf(am[1], 0.01))
	print("I7 the host answers: shell=", vb.mpi_shell, " (want live) no shell yet before the rack=", vb.fx_list.size() == nfx, " game's first-person beer not drawn=", fp_beer.layers == 0, " jammer kept=", fp_jam.layers != 0)
	vb.rit_t = 95.0; vb._update_items(0.016)
	print("I7c racked: the shell flies out=", vb.fx_list.size() > nfx, " (want true)")
	vb.rit_t = 2.0; vb._update_items(0.016)
	props.is_interacting_with_item = false
	vb._update_items(0.016)
	vb._mph_gun({})
	print("I7d all done: the copy still shown=", vb.mpg_table.visible, " (want true)")
	print("I8 the game's use is over: waiting done=", vb.mpi_wait == null, " (want true)")
	# not allowed any more while it is in the hand
	var beer2 := mp_item(slot, "beer", Vector3(3, 4.6, 1.2), cyl)
	vb._mp_scan_branches()
	rh.grip_sq = false; vb.mp_sq_down.clear(); put_reach.call(rh, Vector3(3, 4.6, 1.2)); vb._mp_hands(0.016); rh.grip_sq = true; vb._mp_hands(0.016)
	print("I9 second beer in the hand: ", vb.mpi_par == beer2, " (want true)")
	beer2.get_child(1).interactionAllowed = false
	vb._update_items(0.016)
	print("I10 the game takes the turn away: put back=", beer2.visible and not rh.holding, " requests=", ii.used.size(), " (want true, 1)")
	beer2.get_child(1).interactionAllowed = true
	rh.grip_sq = false; vb.mp_sq_down.clear()
	# the remote has no single-player model: hold it and pull the trigger (38)
	put_reach.call(rh, Vector3(3, 4.6, 2.9)); vb._mp_hands(0.016); rh.grip_sq = true; vb._mp_hands(0.016)
	print("I11 the remote (multiplayer only): held the multiplayer way=", vb.mph_mode == "item", " (want true)")
	for i in 3:
		vb._mph_item_tick(0.1, false)
	var nused: int = ii.used.size()
	lh.grip.global_transform = Transform3D(Basis.IDENTITY, rbm.global_position - Basis.IDENTITY * (lh.tip_local * ws))
	vb._mph_item_tick(0.016, false)
	var pressed_down: bool = vb.mph_btn != null
	vb._mph_item_tick(0.2, false)
	print("I12b (iteration 59) the button went down first: ", pressed_down, " and is up again: ", vb.mph_btn == null, " (want true, true)")
	print("I12 the other hand's fingertip presses the remote's buttons: the game's use request=", ii.used.size() == nused + 1 and str(ii.used[ii.used.size() - 1]) == "indicator remote", " remote hidden while the game uses it=", not remote.visible, " (want true, true)")
	put_reach.call(lh, Vector3(-30, 0, 0)); rh.grip_sq = false; vb.mp_sq_down.clear(); vb.mpi_wait = null
	# the jammer: used, then its device stays in your hand
	var jam := mp_item(slot, "jammer", Vector3(3, 4.6, 0.2), BoxMesh.new())
	var jcb := MeshInstance3D.new(); jcb.name = "jammer button_confirm"; var jbb := BoxMesh.new(); jbb.size = Vector3(0.2, 0.1, 0.2); jcb.mesh = jbb; jam.get_node("mesh_jammer").add_child(jcb); jcb.position = Vector3(0, 0.5, 0.4)
	var fjm := MeshInstance3D.new(); fjm.name = "mesh_jammer"; fjm.mesh = BoxMesh.new(); fp_jam.add_child(fjm)
	vb._mp_scan_branches()
	put_reach.call(rh, Vector3(3, 4.6, 0.2)); vb._mp_hands(0.016); rh.grip_sq = true; vb._mp_hands(0.016)
	print("I13 the jammer in the hand: ", vb.mph_mode == "item" and vb.mph_name == "jammer", " (want true)")
	var nused_j: int = ii.used.size()
	for i in 6:
		vb._mph_item_tick(0.1, false)
	print("I13b (93) 0.6 s in the hand and the jammer has not switched itself on: ", vb.mph_mode == "item" and ii.used.size() == nused_j, " (want true)")
	rh.grip_sq = false
	vb._mph_item_tick(0.016, false)
	print("I13c (93) let go: it is put back (hand free ", not rh.holding, ", mode '", vb.mph_mode, "') (want true, '')")
	vb.mp_sq_down.clear(); put_reach.call(rh, Vector3(3, 4.6, 0.2)); vb._mp_hands(0.016); rh.grip_sq = true; vb._mp_hands(0.016)
	for i in 3:
		vb._mph_item_tick(0.1, false)
	vb._mph_item_tick(0.016, true)
	var jtarget: Transform3D = jam.get_node("mesh_jammer").global_transform
	props.set("is_viewing_jammer", true)
	vb._mpj_tick(0.016)
	print("I14 used: the game's jammer device is now where the jammer was in your hand: off by ", snappedf(fjm.global_position.distance_to(jtarget.origin), 0.01), " (want 0) hand still holds it=", rh.holding, " (want true)")
	vb._mpj_end("test"); rh.grip_sq = false; vb.mp_sq_down.clear(); vb.mpi_wait = null
	# the cuffs are held out over the table's middle; the saw cuts the multiplayer gun's barrel
	var dd: Array = vb._dealer_from_head()
	print("D1 'to the dealer' is towards the table's middle: ", snappedf((dd[0] as Vector3).dot(Vector3(-1, 0, 0)), 0.01), " (want 1)")
	var sseg = vb._saw_segment()
	print("S1 the saw's piece is the table copy of the gun's cut segment: ", sseg != null and sseg.get_meta("vrboot_src") == gcut, " (want true)")
	# ---- T: whether the table gun is shown (iteration 55)
	other.remove_child(op); op.free()
	op = mk("extends Node\nvar socket_number := 3\nvar health_current := 4\nvar cam\nvar is_holding_shotgun := false\nvar is_interacting_with_item := false\n")
	op.name = "user_properties"; other.add_child(op); op.cam = ocm
	var op2 = op
	var op_busy := func(hold: bool, busy: bool):
		op2.set("is_holding_shotgun", hold); op2.set("is_interacting_with_item", busy)
	vb.mpg_users = []; vb.mpg_users_t = 0.0
	op_busy.call(true, false); vb._mph_gun({})
	print("T1 another player holds the gun: table gun shown=", vb.mpg_table.visible, " (want false)")
	op_busy.call(false, true); gmi.visible = false; vb._mph_gun({})
	print("T2 another player uses the beer (the game hides the table gun for it): shown=", vb.mpg_table.visible, " (want false)")
	op_busy.call(false, false); vb._mph_gun({})
	print("T3 the game's hide flag left over, nobody busy: shown=", vb.mpg_table.visible, " (want true)")
	gmi.visible = true; vb._mph_gun({})
	# ---- G: the shotgun, the single-player way
	var grip_w: Vector3 = vb.gun_main.global_transform * vb.GUN_MODEL_GRIP
	put_reach.call(rh, grip_w); vb.poke_boxes.clear(); vb._mp_hands(0.016)
	print("G1 hand at the gun's stock: frames=", n_frames(), " (want 1)")
	rh.grip_sq = true; vb._mp_hands(0.016)
	print("G2 squeeze: in the hand=", vb.gun_state == 1 and vb.gun_prop != null and rh.holding, " the table's gun hidden=", not vb.mpg_table.visible, " the game not asked yet=", im.presses.is_empty(), " copy of its meshes=", vb.gun_pairs.size(), " pump too, the game's never drawn=", gfore.layers == 0, " (want true, true, true, 3, true)")
	gmi.visible = false
	vb._mph_gun({})
	print("G2b the game hides its own table gun: your copy still shown=", (vb.gun_pairs[0][1] as Node3D).visible, " (want true)")
	gmi.visible = true
	var aim_at = func(target: Vector3):
		var p: Vector3 = Vector3(5, 8.0, 0)
		rh.grip.global_transform = Transform3D(Basis.looking_at(target - p, Vector3.UP), p)
	aim_at.call(Vector3(-14, 8.5, 0))
	vb.mpg_dt = 0.016; vb._mph_gun({})
	var hole: Vector3 = rh.grip.global_transform * (vb.GUN_HAND_HOLE * ws)
	var gp: Vector3 = vb.gun_prop.global_transform * Vector3(vb.GUN_MODEL_GRIP.x, vb.gun_gy, vb.GUN_MODEL_GRIP.z)
	print("G3 the stock is in your fist: off by ", snappedf(gp.distance_to(hole) / ws * 100.0, 0.1), " cm (want 0); the barrel points with the hand: ", snappedf(rad_to_deg(vb.gun_dir_cache.angle_to(-rh.grip.global_transform.basis.z)), 0.1), " deg (want 0)")
	vb.mpg_dt = 0.5; vb._mph_gun({}); vb._mph_gun({})
	print("G4 aimed at the player in seat 3: target=", vb.mpg_target, " locked=", vb.mpg_locked, " (want 3, true)")
	vb._mph_gun({"right": true})
	print("G5 trigger: the game's pickup request=", im.presses, " (want [shotgun]) no shot before the game has lifted it=", sgm.shots.is_empty(), " (111) the gun is held still and the hand beats while it waits: recoil=", vb.gun_recoil, " waiting=", vb.mpg_pre, " (want 0, true)")
	props.is_holding_shotgun = true; lm.checking = true
	vb._mph_gun({})
	print("G6 the game has lifted it: Shoot for seat ", sgm.shots, " (want [3])")
	spk_live.playing = true; vb.mpg_dt = 0.016; vb._mph_gun({})
	print("G7 the bang (111: the kick comes now, the wait is over): recoil=", vb.gun_recoil, " wait flag used up=", not vb.mpg_pre, " (want 1, true)")
	spk_live.playing = false; props.is_holding_shotgun = false; lm.checking = false
	vb.mpg_dt = 0.6; vb._mph_gun({}); vb.mpg_dt = 0.016; vb.poke_boxes.clear(); vb._mph_gun({})
	print("G8 after the shot it stays in your hand: ", vb.gun_state == 1 and rh.holding, " its place on the table framed=", vb.poke_boxes.size() > 0, " table gun hidden=", not vb.mpg_table.visible, " (want true, true, true)")
	gbr.interactionAllowed = false; vb._mph_gun({})
	print("G8b the turn passes: still in your hand (not put back by itself)=", vb.gun_state == 1, " (want true)")
	vb._mph_gun({"right": true})
	print("G8c trigger when it is not your turn: no request=", im.presses.size() == 1, " (want true)")
	rh.grip_sq = false; rh.grip.global_transform = Transform3D(Basis.IDENTITY, vb.gun_rest_xf * vb.GUN_MODEL_GRIP); vb._mph_gun({})
	print("G8d open the hand over its place: put back=", vb.gun_state == 0 and vb.mpg_table.visible and not rh.holding, " (want true)")
	gbr.interactionAllowed = true; rh.grip_sq = true
	vb.mpg_dt = 0.016; vb._mph_gun({})
	# (iteration 66) held on your turn for a while: the game is not asked to lift it (items stay free for the other hand)
	vb._mpg_take(rh, false)
	vb.mpg_dt = 0.5; vb._mph_gun({}); vb._mph_gun({}); vb.mpg_dt = 0.016
	print("G8e held 1 s on your turn: no lift request=", im.presses.size() == 1, " other hand may take items=", vb._gun_held_free(), " (want true, true)")
	vb._mpg_release("test")
	# put back before the trigger
	vb._mpg_take(rh, false)
	rh.grip_sq = false
	rh.grip.global_transform = Transform3D(Basis.IDENTITY, vb.gun_rest_xf * vb.GUN_MODEL_GRIP)
	vb._mph_gun({})
	vb._mph_gun({})
	print("G9 open the hand over its place: put back=", vb.gun_state == 0 and vb.mpg_table.visible, " no request=", im.presses.size() == 1, " (want true, true)")
	# at yourself
	vb._mpg_take(rh, false)
	rh.grip_sq = true
	var head: Vector3 = vb.xr_cam.global_position
	var p2: Vector3 = head + Vector3(-0.5 * ws, -0.1 * ws, 0)
	rh.grip.global_transform = Transform3D(Basis.looking_at(head - p2, Vector3.UP), p2)
	vb.mpg_dt = 0.5; vb._mph_gun({}); vb._mph_gun({})
	print("G10 the barrel at your own head: target=", vb.mpg_target, " (want 2, yourself)")
	# the second hand holds the barrel
	aim_at.call(Vector3(-14, 8.5, 0)); vb.mpg_dt = 0.016; vb._mph_gun({})
	var front: Vector3 = rh.grip.global_position + vb.gun_dir_cache * (0.3 * ws)
	lh.grip.global_transform = Transform3D(Basis.IDENTITY, front + Vector3(0, 0, 0.05 * ws)); lh.grip_sq = false; vb._mph_gun({})
	lh.grip_sq = true; vb._mph_gun({})
	print("G11 the other hand takes the barrel: ", vb.gun_sup_hand == lh, " (want true)")
	vb._mph_gun({})
	var d0: Vector3 = vb.gun_dir_cache
	var sv0: Vector3 = lh.grip.global_position - rh.grip.global_position
	lh.grip.global_transform = Transform3D(Basis.IDENTITY, front + Vector3(0, 0.08 * ws, 0.05 * ws))
	for i in 10:
		vb._mph_gun({})
	var sv1: Vector3 = lh.grip.global_position - rh.grip.global_position
	print("G12 the gun turns with the other hand: ", absf(rad_to_deg(vb.gun_dir_cache.angle_to(d0)) - rad_to_deg(sv1.angle_to(sv0))) < 2.0, " (want true) still held=", vb.gun_sup_hand == lh)
	lh.grip_sq = false; rh.grip_sq = false
	gbr.interactionAllowed = false
	vb.mpg_dt = 0.5; vb._mph_gun({}); vb._mph_gun({})
	print("G13 not your turn any more: stays in your hand until you put it back (single player)=", vb.gun_state == 1, " (want true)")
	vb._mpg_release("test")
	gbr.interactionAllowed = true
	# ---- L: (iteration 99) a guest's request while the host still plays the last item (the saw): waits, is asked again, and the
	# gun and items are switched on again when the host never answers (the game had switched them off for the request)
	var lreset = func():
		perm.calls.clear(); props.turn_prompts = 0; sgm.picks = 0; props.has_turn = true; props.is_holding_shotgun = false
		gst.MAIN_active_current_turn_socket = 2; vb.mpg_trig_wait = false; vb.mpi_wait = null; vb.mp_prac_on = false
	lreset.call()
	var l_n0: int = im.presses.size()
	vb._mpg_take(rh, false); rh.grip_sq = true
	aim_at.call(Vector3(-14, 8.5, 0))
	vb.mpg_dt = 0.5; vb._mph_gun({}); vb._mph_gun({})
	vb.mpi_wait = beer                                  # the host is still playing your last item
	vb._mph_gun({"right": true})
	var l1a: bool = im.presses.size() == l_n0 and vb.mpg_trig_wait and not vb.mpg_committed
	vb.mpg_dt = 0.2; vb._mph_gun({})
	var l1b: bool = im.presses.size() == l_n0 and vb.mpg_trig_wait
	vb.mpi_wait = null                                  # the host is done
	vb._mph_gun({})
	print("L1 trigger while the host plays your item: kept, no request=", l1a and l1b, " goes off when it is done=", im.presses.size() == l_n0 + 1 and vb.mpg_committed and not vb.mpg_trig_wait, " (want true, true)")
	vb.mpg_dt = 1.6; vb._mph_gun({})
	var l2a: int = sgm.picks
	for i in 4:
		vb._mph_gun({})
	print("L2 no answer: the gun is asked for again after 1.5 s: ", l2a, " (want 1), five times in all by 8 s: ", sgm.picks, " (want 5), still waiting=", vb.gun_state == 1 and vb.mpg_committed, " (want true)")
	vb.mpg_dt = 0.5; vb._mph_gun({})
	print("L3 still nothing after 8 s: the gun is back on the table=", vb.gun_state == 0, " your gun and items switched on again=", perm.calls, " prompts=", props.turn_prompts, " (want true, [true], 1)")
	# not your turn there: no new request, nothing switched on
	lreset.call(); props.has_turn = false
	vb._mpg_take(rh, false); rh.grip_sq = true
	aim_at.call(Vector3(-14, 8.5, 0))
	vb.mpg_dt = 0.5; vb._mph_gun({}); vb._mph_gun({}); vb._mph_gun({"right": true})
	for i in 6:
		vb.mpg_dt = 1.6; vb._mph_gun({})
	print("L4 the turn is not yours: asked again=", sgm.picks, " switched on=", perm.calls, " gun down=", vb.gun_state == 0, " (want 0, [], true)")
	# the turn went to somebody else meanwhile
	lreset.call(); gst.MAIN_active_current_turn_socket = 3
	vb._mp_turn_back("test")
	print("L5 another player's turn: nothing switched on=", perm.calls.is_empty(), " (want true)")
	lreset.call(); props.is_holding_shotgun = true
	vb._mp_turn_back("test")
	print("L5b the game holds the gun: nothing switched on=", perm.calls.is_empty(), " (want true)")
	lreset.call()
	vb._mp_turn_back("test")
	print("L5c your turn, nothing going on: switched on=", perm.calls, " (want [true])")
	# the host (or the practice table) answers at once: the trigger is not kept
	lreset.call(); vb.mp_prac_on = true; vb.mpi_wait = beer
	var l_n1: int = im.presses.size()
	vb._mpg_take(rh, false); rh.grip_sq = true
	aim_at.call(Vector3(-14, 8.5, 0))
	vb.mpg_dt = 0.5; vb._mph_gun({}); vb._mph_gun({}); vb._mph_gun({"right": true})
	print("L6 you are the host: the trigger asks at once=", im.presses.size() == l_n1 + 1 and not vb.mpg_trig_wait, " (want true)")
	vb._mpg_release("test"); lreset.call()
	# the item's use request: asked again, then shown again and switched on again
	var l_u0: int = ii.used.size()
	vb.mpi_wait = beer; vb.mpi_wait_name = "beer"; vb.mpi_wait_t = 0.0; vb.mpi_ask_t = 0.0; vb.mpi_stealing = false; vb.mpi_seen = false
	vb._mpi_watch(1.6)
	var l7a: Array = (ii.used as Array).slice(l_u0)
	vb._mpi_watch(7.0)
	print("L7 the use request got no answer: asked again=", l7a, " (want [beer]) after 8 s the item is shown again=", vb.mpi_wait == null and beer.visible, " switched on=", perm.calls, " (want true, [true])")
	lreset.call(); beer.visible = true
	# ---- K: the single-player pieces from a scene file
	var kr := Node3D.new(); kr.name = "main"
	var kh := MeshInstance3D.new(); kh.name = "dealer hand left_inverter"; kh.mesh = BoxMesh.new(); kr.add_child(kh); kh.owner = kr
	var ka := Node3D.new(); ka.name = "player item interaction parent"; kr.add_child(ka); ka.owner = kr
	var kb := Node3D.new(); kb.name = "burner phone"; ka.add_child(kb); kb.owner = kr
	var kc := Node3D.new(); kc.name = "burner phone parent"; kb.add_child(kc); kc.owner = kr
	var kd := Node3D.new(); kd.name = "burner phone pivot"; kc.add_child(kd); kd.owner = kr
	var ke := MeshInstance3D.new(); ke.name = "burner phone screen_main"; ke.mesh = BoxMesh.new(); kd.add_child(ke); ke.owner = kr
	for nm in ["phone screen_UI", "phone screen_UI2"]:
		var kf := MeshInstance3D.new(); kf.name = nm; kf.mesh = QuadMesh.new(); kf.position = Vector3(0, 0.1, 0); ke.add_child(kf); kf.owner = kr
	var kt := Node3D.new(); kt.name = "tabletop parent"; kr.add_child(kt); kt.owner = kr
	var ku := Node3D.new(); ku.name = "shotgun main parent"; kt.add_child(ku); ku.owner = kr
	var kv := MeshInstance3D.new(); kv.name = "shotgun parent new"; ku.add_child(kv); kv.owner = kr
	var kw := MeshInstance3D.new(); kw.name = "dealer hand_shotgun right"; kw.mesh = BoxMesh.new(); kv.add_child(kw); kw.owner = kr
	var kf3 := MeshInstance3D.new(); kf3.name = "shotgun-forearm_003"; kf3.position = Vector3(0.01, 3.08, -0.09); kv.add_child(kf3); kf3.owner = kr
	var kbc := Node3D.new(); kbc.name = "shotgun_bolt carrier_003"; kbc.position = Vector3(0, 0.5, 0); kf3.add_child(kbc); kbc.owner = kr
	var kps3 := Node3D.new(); kps3.name = "shotgun_pos shell_003"; kps3.position = Vector3(0, 0, 0.1); kbc.add_child(kps3); kps3.owner = kr
	var ksp := MeshInstance3D.new(); ksp.name = "shell parent"; ksp.mesh = CylinderMesh.new(); kps3.add_child(ksp); ksp.owner = kr
	var fx := FileAccess.open("user://t51_ex.gd", FileAccess.WRITE); fx.store_string("extends Node\n@export var mat_live: Material\n@export var mat_blank: Material\n"); fx.close()
	var kex := Node.new(); kex.name = "shell examine"; kex.set_script(load("user://t51_ex.gd")); kr.add_child(kex); kex.owner = kr
	kex.set("mat_live", StandardMaterial3D.new()); kex.set("mat_blank", StandardMaterial3D.new())
	var kps := PackedScene.new(); kps.pack(kr)
	vb._mpk_extract(kps)
	vb._mpk_install()
	print("K1 pieces read: ", vb.mpk.keys())
	print("K2 where the single-player code looks: dealer hand=", scene.find_child("dealer hand left_inverter", true, false) != null,
		" phone screen=", scene.get_node_or_null("player item interaction parent/burner phone/burner phone parent/burner phone pivot/burner phone screen_main/phone screen_UI2") != null,
		" gun hand on the gun=", vb.gun_main.find_child("dealer hand_shotgun right", true, false) != null, " (want true, true, true)")
	var wantb: Vector3 = vb.gun_main.global_transform * Vector3(0.01, 3.58, 0.01)
	var exn = scene.find_child("shell examine", true, false)
	print("K4 the single-player shell in the breech: ", vb.gun_main.get_node_or_null("shell parent") != null, " where the magnifier looks=", snappedf(vb._mag_breech().distance_to(wantb), 0.001), " (want 0) its colours=", exn != null and exn.get("mat_live") != null)
	print("K3 none of it is drawn: ", not (scene.get_node("VRBootSPKit") as Node3D).visible, " (want true)")
	print("V1 ready line: iteration ", vb.VR_ITERATION, " (want 73)")
	# (iteration 52) the credit line in the main menu
	var menu := Node3D.new(); menu.name = "menu"; root.add_child(menu)
	var mcam := Camera3D.new(); mcam.name = "Camera"; menu.add_child(mcam); mcam.position = Vector3(2.3, -0.6, 12.2)
	var mcui := Control.new(); mcui.name = "dialogue UI"; mcam.add_child(mcui)
	var mmu := Control.new(); mmu.name = "menu ui"; mcui.add_child(mmu)
	var mms := Control.new(); mms.name = "main screen"; mmu.add_child(mms)
	var mver := Label.new(); mver.name = "version"; mver.offset_top = 515.0; mver.offset_bottom = 591.0; mver.text = "v2.2.0.6"; mms.add_child(mver)
	var mtitle := MeshInstance3D.new(); mtitle.name = "title"; mtitle.mesh = PlaneMesh.new(); menu.add_child(mtitle)
	mtitle.transform = Transform3D(Basis(Vector3(1.07333e-07, 2.05147e-08, -0.805206), Vector3(0.0466058, -0.00797819, 6.00925e-09), Vector3(-0.0797819, -0.466058, -2.25089e-08)), Vector3(-0.0654853, 0.117597, 12.1568))
	mcam.transform = Transform3D(Basis(Vector3(0.0211867, 4.65251e-10, -0.999776), Vector3(0.156399, 0.987688, 0.00331432), Vector3(0.987467, -0.156434, 0.0209258)), Vector3(2.30247, -0.618707, 12.1781))
	vb.cur_scene = menu
	vb._menu_credit(vb.VR_ITERATION); vb._menu_credit(vb.VR_ITERATION)
	var cr = mms.get_node_or_null("VRBootCredit") as Label
	print("M1 main menu credit (on the game's menu screen, the panel copies it): ", cr.text if cr != null else "none", " above the version=", cr != null and cr.offset_top < mver.offset_top, " (once: ", mms.get_child_count(), ")")
	var tvr = menu.get_node_or_null("VRBootTitleVR") as Node3D
	var tl = tvr.get_child(0) as Label3D if tvr != null else null
	var tw: Vector3 = mtitle.global_transform * Vector3(1560.0 / 1920.0 * 2.0 - 1.0, 0.0, 1050.0 / 1080.0 * 2.0 - 1.0)
	var cup: Vector3 = mcam.global_transform.basis.y
	print("M3 'VR' stamp: ", tl != null and tl.text == "VR", " red=", tl != null and tl.modulate.r > 0.6 and tl.modulate.g < 0.3, " on the logo=", tvr != null and mcam.global_position.distance_to(tvr.global_position) > mcam.global_position.distance_to(mtitle.global_position) * 0.95, " below the logo's text as seen=", tvr != null and (tvr.global_position - mcam.global_position).normalized().dot(cup) < (tw - mcam.global_position).normalized().dot(cup), " faces the camera=", tvr != null and (tvr.global_transform.basis.z).dot(mcam.global_position - tvr.global_position) > 0.0, " frame bars=", tvr.get_child_count() - 1 if tvr != null else 0)
	vb.cur_scene = scene; vb._menu_credit(vb.VR_ITERATION)
	print("M2 not in a match: ", scene.get_node_or_null("VRBootCredit") == null, " (want true)")
	# (iteration 58) the gun holder waits while the gun is in your hand (a stand-in for the game's MP_CenterPiece)
	var fc := FileAccess.open("user://t58_cp.gd", FileAccess.WRITE)
	fc.store_string("extends Node\n@export var dur := 1.0\nvar moving := false\nvar moved := []\nfunc MoveToSocket(socket_next: float, direction: String = \"\"):\n\tmoved.append(int(socket_next))\nfunc MoveToLoadingDock():\n\tmoved.append(-1)\n")
	fc.close()
	var cp := Node.new(); cp.name = "centerpiece"; cp.set_script(load("user://t58_cp.gd")); scene.add_child(cp)
	cp.set("dur", 2.5); cp.set("moved", [7])
	vb.mpc_base = "user://t58_cp.gd"; vb.mpc_node = null; vb.mpc_find_t = 0.0; vb.gun_state = 0
	for i in 4:
		vb._mpc_tick(0.6)
	print("C1 its script waits now: ", cp.get("vr_hold") == false, " values kept: dur=", cp.get("dur"), " moved=", cp.get("moved"), " (want true, 2.5, [7])")
	vb.gun_state = 1; vb._mpc_tick(0.016)
	cp.call("MoveToSocket", 3.0)
	print("C2 gun in your hand: the turn to socket 3 waits: ", cp.get("moved"), " (want [7])")
	vb.gun_state = 0; vb._mpc_tick(0.016)
	print("C3 gun down: it turns now: ", cp.get("moved"), " (want [7, 3])")
	cp.call("MoveToSocket", 1.0)
	print("C4 and later turns at once: ", cp.get("moved"), " (want [7, 3, 1])")
	# (iteration 60) the middle finger without finger tracking: hand up by the face, fingers up, palm to the face, grip let go
	var fh = vb.right_hand
	var headp: Vector3 = vb.xr_cam.global_position
	var to_face: Vector3 = (headp - (headp + Vector3(0, -0.05, -0.35) * ws)).normalized()
	var gx := Basis(-to_face, Vector3(0, 0, 1).cross(-to_face).normalized(), Vector3(0, -1, 0))
	gx = Basis(gx.x, gx.z.cross(gx.x), gx.z)
	fh.grip.global_transform = Transform3D(gx, headp + Vector3(0, -0.05, -0.35) * ws)
	fh.grip_sq = false; fh.thumb_on = true
	var f1: bool = vb._flip_gesture(fh, true, 0.1)
	var f2: bool = vb._flip_gesture(fh, true, 0.2)
	fh.thumb_on = false
	fh.grip.global_transform = Transform3D(Basis.IDENTITY, headp + Vector3(0, -0.6, -0.35) * ws)
	var f3: bool = vb._flip_gesture(fh, false, 0.2)
	fh.grip_sq = true; fh.grip_only = true
	var f4: bool = vb._flip_gesture(fh, false, 0.2)
	fh.grip_sq = false; fh.grip_only = false
	var f5: bool = vb._flip_gesture(fh, true, 0.5)
	print("F1 middle finger: not at once=", not f1, " after a moment=", f2, " (62) kept with the hand down, thumb and trigger off=", f3, " the grip ends it=", not f4, " hand down and forward=", not f5, " (want true x5)")
	# (iteration 61) the dealer's hand shape only while the hand holds the item (else it is drawn huge)
	var dh = vb.right_hand
	var dmi := MeshInstance3D.new(); dh.visual.add_child(dmi); dh.poses["dealer_test"] = dmi
	vb.inv_dealer = true; vb.dealer_key = "dealer_test"; vb.mph_dealer_hand = dh
	dh.holding = true
	var dp1: String = vb._choose_pose(dh)
	dh.holding = false
	var dp2: String = vb._choose_pose(dh)
	print("D2 dealer hand shape: while held=", dp1 == "dealer_test", " empty hand=", dp2 != "dealer_test", " (want true, true)")
	dh.poses.erase("dealer_test"); dmi.queue_free(); vb.inv_dealer = false; vb.dealer_key = ""; vb.mph_dealer_hand = null
	# (iteration 67) the turn ends only after the gun is down (host): the shotgun interaction's end-of-turn check waits
	var fs2 := FileAccess.open("user://t67_sg.gd", FileAccess.WRITE)
	fs2.store_string("extends Node\nvar calls := []\nfunc CheckIfEndingTurn(packet_dictionary: Dictionary):\n\tcalls.append(packet_dictionary.get(\"n\", 0))\n")
	fs2.close()
	var sgn := Node.new(); sgn.name = "sg_test"; sgn.set_script(load("user://t67_sg.gd")); scene.add_child(sgn)
	var sg_was = vb.mp_props.get("shotgun")
	vb.mp_props["shotgun"] = sgn
	vb.mpe_base = "user://t67_sg.gd"; vb.mpe_node = null; vb.mpe_idle_t = 0.0; vb.gun_state = 0
	vb._mpe_tick(1.0); vb._mpe_tick(1.1)
	var e1: bool = sgn.get("vr_hold") == false
	vb.gun_state = 1; vb._mpe_tick(0.016)
	sgn.call("CheckIfEndingTurn", {"n": 7})
	for i in 3:
		await process_frame
	var e2: Array = (sgn.get("calls") as Array).duplicate()
	vb.gun_state = 0; vb._mpe_tick(0.016)
	for i in 3:
		await process_frame
	print("E1 end of turn waits for the gun: swapped=", e1, " while held=", e2, " after put down=", sgn.get("calls"), " (want true, [], [7])")
	vb.mp_props["shotgun"] = sg_was
	# (iteration 71) an item used by hand gives the turn back after the pick-up glide; the game's own late end is skipped
	var fs3 := FileAccess.open("user://t71_ii.gd", FileAccess.WRITE)
	fs3.store_string("extends Node\nvar properties: Node = null\nvar active_item_has_secondary_interaction := false\nvar ends := []\nfunc InteractWithItem_FirstPerson(packet: Dictionary):\n\tproperties.set(\"is_interacting_with_item\", true)\n\tawait get_tree().create_timer(1.3, false).timeout\n\tEndItemInteraction(packet)\nfunc EndItemInteraction(with_packet: Dictionary):\n\tends.append(with_packet.get(\"n\", 0))\n\tproperties.set(\"is_interacting_with_item\", false)\n")
	fs3.close()
	var pr := Node.new(); var prs := GDScript.new(); prs.source_code = "extends Node\nvar is_interacting_with_item := false\n"; prs.reload(); pr.set_script(prs); scene.add_child(pr)
	var iin := Node.new(); iin.name = "ii_test"; iin.set_script(load("user://t71_ii.gd")); scene.add_child(iin); iin.set("properties", pr)
	var ii_was = vb.mp_props.get("item_interaction")
	vb.mp_props["item_interaction"] = iin
	vb.mpii_base = "user://t71_ii.gd"; vb.mpii_node = null; vb.mpii_idle_t = 0.0
	vb._mpii_tick(0.6); vb._mpii_tick(0.6)
	var i1: bool = iin.get("vr_early") == true
	iin.call("InteractWithItem_FirstPerson", {"n": 5})
	await create_timer(0.95).timeout
	var i2: Array = (iin.get("ends") as Array).duplicate()
	await create_timer(0.7).timeout
	print("I1 item turn back early: swapped=", i1, " after the glide=", i2, " after the game's own end=", iin.get("ends"), " (want true, [5], [5])")
	vb.mp_props["item_interaction"] = ii_was
	# the shoot animation's bang key
	var an := Animation.new(); var tr := an.add_track(Animation.TYPE_METHOD)
	an.track_insert_key(tr, 1.9, {"method": &"ShotgunBarrel_Grow", "args": []}); an.track_insert_key(tr, 0.95, {"method": &"ShootingOutcome", "args": []})
	print("A1 the bang in the game's shoot animation at ", vb._anim_method_time(an, "ShootingOutcome"), " s (want 0.95)")
	quit()
