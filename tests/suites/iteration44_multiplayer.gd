extends SceneTree
# (iteration 44) The multiplayer match with mocks of the game's MP_ classes: your seat, the laser click, hands, jammer
# buttons, aiming direction, and that the single-player hooks stay out.
var vb
func mk(src: String) -> Object:
	var gs := GDScript.new()
	gs.source_code = src
	gs.reload()
	return gs.new()
func mk_branch(parent: Node3D, alias: String, size: Vector3, sub := "") -> Node:
	var b = mk("extends Node\nvar interactionAlias := \"\"\nvar interactionAlias_sub := \"\"\nvar itemName := \"\"\nvar interactionAllowed := true\nvar interactionInvalid := false\n")
	b.name = "mp_interaction branch"
	b.interactionAlias = alias
	b.interactionAlias_sub = sub
	parent.add_child(b)
	var bd := StaticBody3D.new(); var cs := CollisionShape3D.new(); var bx := BoxShape3D.new()
	bx.size = size; cs.shape = bx; bd.add_child(cs); parent.add_child(bd)
	return b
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
	var scene := Node3D.new(); scene.name = "mp_main"; root.add_child(scene)
	current_scene = scene
	# ---- one user instance (socket 2), turned 90 degrees, like the game puts them round the table
	var inst := Node3D.new(); inst.name = "user instance_main1"; scene.add_child(inst)
	inst.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(90.0)), Vector3(0, 0, 0))
	var managers := Node.new(); managers.name = "user managers"; inst.add_child(managers)
	var props = mk("extends Node\nvar socket_number := 2\nvar is_active := false\nvar major_permission_enabled := true\nvar instance_root\nvar cam\nvar interaction\nvar mouse_raycast\nvar look_manager\nvar item_interaction\nvar item_manager\nvar is_stealing_item := false\nvar is_holding_item_to_place := false\nvar is_holding_shotgun := false\nvar shotgun\n")
	props.name = "user_properties"; managers.add_child(props)
	props.instance_root = inst
	var cmp := Node3D.new(); cmp.name = "camera main parent"; inst.add_child(cmp)
	cmp.position = Vector3(14.19, 8.56, 0); cmp.rotation_degrees = Vector3(-40, 90, 0)
	var ucam := Camera3D.new(); ucam.name = "user camera"; cmp.add_child(ucam)
	var sock = mk("extends Resource\nvar socketName := \"\"\nvar pos := Vector3.ZERO\nvar rot := Vector3.ZERO\nvar fov := 60.0\n")
	sock.socketName = "home"; sock.pos = Vector3(14.19, 8.56, 0); sock.rot = Vector3(-40, 90, 0)
	var sock2 = mk("extends Resource\nvar socketName := \"\"\nvar pos := Vector3.ZERO\nvar rot := Vector3.ZERO\nvar fov := 60.0\n")
	sock2.socketName = "health counter"; sock2.pos = Vector3(9.0, 3.0, 0); sock2.rot = Vector3(-80, 90, 0)
	var cm = mk("extends Node\nvar obj\nvar cam\nvar socketArray := []\n")
	cm.name = "user_camera manager"; managers.add_child(cm)
	cm.obj = cmp; cm.cam = ucam; cm.socketArray = [sock2, sock]
	props.cam = cm
	var im = mk("extends Node\nvar activeInteractionBranch\nvar presses := []\nfunc MainInteractionEvent():\n\tif activeInteractionBranch != null and activeInteractionBranch.interactionAllowed:\n\t\tpresses.append(str(activeInteractionBranch.interactionAlias) + ':' + str(activeInteractionBranch.interactionAlias_sub))\n")
	im.name = "interaction manager"; managers.add_child(im)
	props.interaction = im
	var mr = mk("extends Node\nvar result = null\nvar getting_selection := true\nvar eventpos := Vector2.ZERO\nvar ticks := 0\nfunc _process(_d):\n\tticks += 1\n")
	mr.name = "mouse raycast"; managers.add_child(mr)
	props.mouse_raycast = mr
	var lm = mk("extends Node\nvar checking := false\n")
	lm.name = "user_look manager"; managers.add_child(lm)
	props.look_manager = lm
	# a second (remote) user instance: never yours
	var inst2 := Node3D.new(); scene.add_child(inst2)
	var props2 = mk("extends Node\nvar socket_number := 0\nvar is_active := false\n")
	props2.name = "user_properties"; inst2.add_child(props2)
	# ---- S: the single-player hooks stay out
	vb.t_alive = 1.0
	vb._update_game_refs()
	print("S1 scene is a match: ", vb._in_mp_match(), " (want true); single-player hook to 'interaction manager': ", vb.interaction != null, " (want false)")
	vb._mp_find_props()
	print("S2 no active instance yet: props=", vb.mp_props != null, " (want false)")
	props.is_active = true
	vb.t_alive = 2.0
	vb._mp_find_props()
	print("S3 your instance found: ", vb.mp_props == props, " (want true) mouse ray fed by us=", vb.mouse_ray == mr, " its own processing off=", not mr.is_processing(), " (want true, true)")
	# ---- A: your seat
	vb.game_cam = ucam
	vb._update_anchor(0.016)
	var want_eye: Vector3 = ucam.global_position
	print("A1 seat: mode=", vb.mode, " (want mp) anchor off the home camera by ", snappedf(vb.anchor_pos.distance_to(want_eye), 0.001), " (want 0) big scale=", vb.regime_big)
	var want_yaw: float = vb._heading_of_vec(-ucam.global_transform.basis.z, 0.0)
	print("A2 yaw matches the home camera: ", absf(wrapf(vb.anchor_yaw - want_yaw, -PI, PI)) < 0.001, " (want true)")
	cmp.position = Vector3(9.0, 3.0, 0); cmp.rotation_degrees = Vector3(-80, 90, 0)     # the game pans to the health counter
	vb.needs_recenter = false
	vb._update_anchor(0.016)
	print("A3 the game's camera moved to another socket: seat stays=", vb.anchor_pos.distance_to(want_eye) < 0.001, " re-seat asked=", vb.needs_recenter, " (want true, false)")
	# ---- C: laser click
	var gun_par := Node3D.new(); gun_par.name = "shotgun main parent"; scene.add_child(gun_par); gun_par.position = Vector3(0, 4, 0)
	var gun_br = mk_branch(gun_par, "shotgun", Vector3(4, 0.6, 1))
	im.activeInteractionBranch = gun_br
	vb._world_button(true)
	print("C0 laser off (default in a match, iteration 49): no click: ", im.presses.size() == 0, " (want true)")
	vb.mp_laser = true
	vb._world_button(true)
	print("C1 laser + trigger: game clicks=", im.presses, " (want [shotgun:])")
	im.activeInteractionBranch = null
	vb._world_button(true)
	print("C2 nothing under the laser: clicks=", im.presses.size(), " (want 1)")
	mr.getting_selection = false
	print("C3 the game is not picking 3D things: laser feeds=", vb._mp_feed_ok(), " (want false)")
	vb.mp_laser = false
	mr.getting_selection = true
	# ---- H: hands
	var item_par := Node3D.new(); scene.add_child(item_par); item_par.position = Vector3(3, 4, 2)
	var ind0 = mk("extends Node\nvar lerpEnabled := true\n"); item_par.add_child(ind0)
	var item_br = mk_branch(item_par, "item", Vector3(1, 1, 1)); item_br.itemName = "indicator remote"
	var imesh := MeshInstance3D.new(); imesh.mesh = BoxMesh.new(); item_par.add_child(imesh)
	var ii = mk("extends Node\nvar used := []\nfunc InteractWithItemRequest(p, st := false):\n\tused.append(str(p.get_child(1).itemName) + (\" stolen\" if st else \"\"))\n")
	root.add_child(ii); props.item_interaction = ii
	var jam := Node3D.new(); scene.add_child(jam); jam.position = Vector3(-3, 5, 0)
	var jb = mk_branch(jam, "jammer button", Vector3(0.3, 0.1, 0.3), "left")
	vb._mp_scan_branches()
	print("H0 things found: ", vb.mp_branches.size(), " (want 3)")
	var rh = vb.right_hand
	rh.was_active = true
	var put_reach = func(p: Vector3):
		rh.grip.global_transform = Transform3D(Basis.IDENTITY, p - Vector3(0, 0, -0.05) * ws)
	put_reach.call(Vector3(3, 4, 2)); rh.grip_sq = false; vb._mp_hands(0.016)
	print("H1 hand on the remote, frame shown: ", vb.poke_boxes.size() > 0, " (want true)")
	rh.grip_sq = true; vb._mp_hands(0.016)
	print("H2 squeeze on the remote (iteration 49): in the hand=", vb.mph_mode == "item" and rh.holding, " no click=", im.presses.size() == 1, " (want true, true)")
	vb._mph_update(0.1); vb._mph_update(0.2)
	print("H2b it follows the hand: moved off the table=", item_par.global_position.distance_to(Vector3(3, 4, 2)) > 0.01)
	rh.grip_sq = false; vb._mph_update(0.1)
	print("H3 let go without using it: back on its place=", item_par.global_position.distance_to(Vector3(3, 4, 2)) < 0.001, " hand free=", not rh.holding, " (want true, true)")
	rh.grip_sq = true; vb.mp_sq_down.clear(); vb._mp_hands(0.016); vb._mph_update(0.1)
	rh.grip.set("_trig", 1.0)
	vb.mph_trig["right"] = false
	vb._mph_use(rh, item_par, "trigger")
	print("H3b squeeze again and pull the trigger: the game's use request=", ii.used, " (want [indicator remote])")
	vb.mph_mode = ""; rh.holding = false
	im.presses.append("item:")
	rh.grip_sq = false; vb._mp_hands(0.016)
	put_reach.call(Vector3(3, 4 + 0.3 * ws, 2)); rh.grip_sq = true; vb._mp_hands(0.016)
	print("H4 squeeze 30 cm away: clicks=", im.presses.size(), " (want 2)")
	rh.grip_sq = false; vb._mp_hands(0.016)
	# (H5/H6, the shotgun by hand: iteration51_mp_items)
	# fingertip on the jammer button
	var tip_off: Vector3 = rh.tip_local * ws
	rh.grip.global_transform = Transform3D(Basis.IDENTITY, Vector3(-3, 5 + 0.05 + 0.03 * ws, 0) - tip_off)
	vb._mp_hands(0.016)
	var n0: int = im.presses.size()
	rh.grip.global_transform = Transform3D(Basis.IDENTITY, Vector3(-3, 5.04, 0) - tip_off)
	vb._mp_hands(0.016)
	print("J1 fingertip on the jammer's LEFT button: ", im.presses.slice(n0), " (want [jammer button:left])")
	vb._mp_hands(0.016)
	print("J2 resting on it: no repeat: ", im.presses.size() == n0 + 1, " (want true)")
	# (iteration 58) no misclicks: off and straight back on = not again within 0.35 s; later it counts again
	rh.grip.global_transform = Transform3D(Basis.IDENTITY, Vector3(-3, 5 + 0.05 + 0.03 * ws, 0) - tip_off)
	vb._mp_hands(0.016)
	rh.grip.global_transform = Transform3D(Basis.IDENTITY, Vector3(-3, 5.04, 0) - tip_off)
	vb._mp_hands(0.016)
	var nj3: int = im.presses.size()
	vb.t_alive += 0.5
	rh.grip.global_transform = Transform3D(Basis.IDENTITY, Vector3(-3, 5 + 0.05 + 0.03 * ws, 0) - tip_off)
	vb._mp_hands(0.016)
	rh.grip.global_transform = Transform3D(Basis.IDENTITY, Vector3(-3, 5.04, 0) - tip_off)
	vb._mp_hands(0.016)
	print("J3 tapped again at once: ", nj3 == n0 + 1, " a moment later: ", im.presses.size() == n0 + 2, " (want true, true)")
	# ---- K: the briefcase by hand (iteration 49)
	var spawn := Node3D.new(); scene.add_child(spawn); spawn.position = Vector3(1, 6, 0)
	var case_it := Node3D.new(); spawn.add_child(case_it)
	var cind = mk("extends Node\nvar lerpEnabled := true\n"); case_it.add_child(cind)
	var cbr = mk("extends Node\nvar itemName := \"beer\"\nvar interactionAlias := \"item\"\nvar interactionAllowed := false\nvar interactionInvalid := false\n"); case_it.add_child(cbr)
	var clerp = mk("extends Node\nvar moving := true\nvar to = null\nfunc StopLerp():\n\tmoving = false\nfunc StartLerp(a, b, c, d):\n\tmoving = true\n\tto = b\n"); case_it.add_child(clerp)
	var cm2 := MeshInstance3D.new(); cm2.mesh = BoxMesh.new(); case_it.add_child(cm2)
	var res = mk("extends Resource\nvar pos_out_briefcase_local := Vector3(0, 0.5, 0)\nvar rot_out_briefcase_local := Vector3.ZERO\n")
	var imgr = mk("extends Node\nvar active_instance\nvar active_res\nvar placed := []\nfunc PlaceItemRequest(i):\n\tplaced.append(i)\n")
	imgr.active_instance = case_it; imgr.active_res = res; root.add_child(imgr)
	props.item_manager = imgr
	var slot_par := Node3D.new(); scene.add_child(slot_par); slot_par.position = Vector3(1, 4, 1.0)
	var slot_br = mk_branch(slot_par, "item grid", Vector3(1.5, 0.2, 1.5)); slot_br.set_script(null)
	slot_br = mk("extends Node\nvar interactionAlias := \"item grid\"\nvar interactionAllowed := true\nvar interactionInvalid := false\nvar grid_index := 5\n")
	slot_par.add_child(slot_br); slot_par.move_child(slot_br, 0)
	vb._mp_scan_branches()
	vb.mp_case_hand = rh
	props.is_holding_item_to_place = true
	put_reach.call(Vector3(1, 6, 0)); rh.grip_sq = true; rh.holding = false
	vb._mph_update(0.016)
	print("K1 the item the game hands out comes into the squeezing hand: ", vb.mph_mode == "case", " its glide stopped=", not clerp.moving, " (want true, true)")
	put_reach.call(Vector3(1, 4.6, 1.0)); vb._mph_update(0.2); vb._mph_update(0.2)
	rh.grip_sq = false; vb._mph_update(0.016)
	print("K2 let go over a free slot: the game's place request=", imgr.placed, " (want [5]) hand free=", not rh.holding)
	vb.mph_mode = ""
	props.is_holding_item_to_place = false
	# (G, F: the shotgun in the hand and the frames are tested in iteration51_mp_items)
	# ---- L: aiming left / right while choosing whom to shoot
	vb.active_hand = rh
	lm.checking = true
	for d in [["left", Vector3(-1, 0, -0.2)], ["right", Vector3(1, 0, -0.2)], ["forward", Vector3(0, -0.2, -1)]]:
		rh.ray_d = (Basis(Vector3.UP, vb.anchor_yaw) * (d[1] as Vector3)).normalized()
		vb._mp_look()
		print("L1 laser ", d[0], ": mouse x the game reads=", mr.eventpos.x, " (want ", vb.MP_LOOK_X[d[0]], ")")
	lm.checking = false
	mr.eventpos = Vector2(-50, -50)
	vb._mp_look()
	print("L2 not choosing: mouse x left alone=", mr.eventpos.x, " (want -50)")
	# ---- lobby
	var lobby := Node3D.new(); lobby.name = "mp_lobby"
	vb.cur_scene = lobby
	print("B1 lobby: a multiplayer scene=", vb._in_mp_scene(), " match=", vb._in_mp_match(), " (want true, false)")
	# ---- P: the practice table (iteration 45)
	var gv = mk("extends Node\nvar mp_debugging := false\nvar active_match_customization_dictionary := {}\nvar debug_match_customization := {\"number_of_rounds\": 3}\n")
	gv.name = "GlobalVariables"; root.add_child(gv)
	var gs = mk("extends Node\nvar STEAM_ID := 76561198000000001\nvar HOST_ID := 0\nvar LOBBY_ID := 0\n")
	gs.name = "GlobalSteam"; root.add_child(gs)
	var menu := Node3D.new(); menu.name = "menu"
	vb.cur_scene = menu
	print("P1 in the main menu the button says: ", vb._mp_practice_label())
	gs.LOBBY_ID = 55
	print("P2 inside a Steam lobby it is not offered: ", vb._mp_practice_allowed(), " (want false)")
	gs.LOBBY_ID = 0
	vb.t_alive = 10.0
	vb._mp_practice_toggle()
	print("P3 started: debug switch=", gv.mp_debugging, " your id for the match=", gs.STEAM_ID, " (want true, 1234) settings filled=", gv.active_match_customization_dictionary.size() > 0)
	vb.t_alive = 10.1
	vb._mp_practice_guard()
	print("P4 still in the menu while the match loads: kept=", gv.mp_debugging, " (want true)")
	vb.cur_scene = scene; vb._mp_practice_guard()
	vb.cur_scene = menu; vb._mp_practice_guard()
	print("P5 back in the menu after the match: debug switch=", gv.mp_debugging, " Steam id back=", gs.STEAM_ID == 76561198000000001, " (want false, true)")
	# ---- R: practice table placeholder players (iteration 47)
	var pk = mk("extends Node\nvar got := []\nfunc PipeData(d):\n\tgot.append(str(d[\"packet alias\"]) + \"@\" + str(d[\"sent_from_socket\"]) + (\"->\" + str(d[\"local_grid_index\"]) if d.has(\"local_grid_index\") else \"\") + (\"=>\" + str(d[\"socket_to_shoot\"]) if d.has(\"socket_to_shoot\") else \"\"))\n")
	var gst = mk("extends Node\nvar MAIN_active_current_turn_socket := 5\n")
	var imd = mk("extends Node\nvar packets\nvar game_state\n")
	imd.packets = pk; imd.game_state = gst
	root.add_child(pk); root.add_child(gst); root.add_child(imd)
	var bsrc := "extends Node\nvar socket_number := 1\nvar is_active := false\nvar is_grabbing_items := false\nvar is_holding_item_to_place := false\nvar is_holding_shotgun := false\nvar is_shooting := false\nvar health_current := 4\nvar user_inventory := [{\"x\":1},{},{},{},{},{},{},{}]\nvar intermediary\n"
	var bot = mk(bsrc); bot.name = "user_properties"; var binst := Node3D.new(); scene.add_child(binst); binst.add_child(bot)
	props.set_script(null)
	props = mk("extends Node\nvar socket_number := 0\nvar is_active := true\nvar is_grabbing_items := false\nvar health_current := 4\nvar intermediary\nvar major_permission_enabled := true\nvar cam\nvar interaction\nvar mouse_raycast\nvar look_manager\n")
	props.name = "user_properties"; binst.add_child(props)
	props.intermediary = imd
	inst2.queue_free()
	vb.cur_scene = scene; vb.mp_props = props; vb.mp_prac_on = true; vb.mp_prac_seen = true
	var tick = func(t: float):
		vb.t_alive = t; vb.mp_bot_t = 0.0; vb._mp_bots()
	bot.is_grabbing_items = true; tick.call(100.0)
	bot.is_holding_item_to_place = true; tick.call(102.0)
	bot.is_grabbing_items = false; bot.is_holding_item_to_place = false
	gst.MAIN_active_current_turn_socket = 1; tick.call(104.0)
	bot.is_holding_shotgun = true; bot.is_shooting = true; tick.call(107.0)     # (the game leaves is_shooting on for everyone after any shot)
	print("R1 placeholder player: ", pk.got.slice(0, 3), " (want grab@1, place@1->1, pickup@1)")
	print("R2 ...then shoots: ", pk.got.size() == 4 and str(pk.got[3]).begins_with("shoot user request@1=>"), " (want true)")
	vb.mp_prac_on = false; tick.call(120.0)
	print("R3 not at the practice table: nothing played for others: ", pk.got.size() == 4, " (want true)")
	# ---- Q: the pause menu opens in the menus too, without pausing the game (iteration 46)
	vb._make_pause()
	vb.cur_scene = menu
	vb._pause_open()
	print("Q1 pause menu in the main menu: open=", vb.pause_open, " game paused=", paused, " (want true, false)")
	vb._pause_close()
	vb.cur_scene = scene
	vb._pause_open()
	print("Q2 in a match: open=", vb.pause_open, " game paused=", paused, " main-menu button: ", (vb.pause_btns["menu"] as Button).text)
	vb._pause_pressed("menu"); vb._pause_pressed("menu")
	print("Q3 pressing it twice does not leave the match: scene=", vb.cur_scene.name, " still open=", vb.pause_open)
	vb._pause_close()
	print("V1 ready line: iteration number set: ", vb.VR_ITERATION >= 44, " (want true)")
	quit()
