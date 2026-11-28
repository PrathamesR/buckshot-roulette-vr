extends SceneTree
# (iteration 87) Multiplayer: while you steal after the adrenaline the seat goes on from the game's "steal item view" until the middle of the
# others' items is within arm's reach (the game's own view was about 0.65 m short of the table's middle).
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

	# ---- (iteration 87) stealing: the seat goes to the others' items
	var sock3 = mk("extends Resource\nvar socketName := \"\"\nvar pos := Vector3.ZERO\nvar rot := Vector3.ZERO\nvar fov := 60.0\n")
	sock3.socketName = "steal item view"; sock3.pos = Vector3(8.542, 10.276, 0); sock3.rot = Vector3(-55.4, 90, 0)
	cm.socketArray = [sock2, sock3, sock]
	cmp.position = Vector3(14.19, 8.56, 0); cmp.rotation_degrees = Vector3(-40, 90, 0)
	vb._update_anchor(0.016)
	var home_eye: Vector3 = vb.anchor_pos
	var look: Vector3 = -ucam.global_transform.basis.z
	look.y = 0.0
	look = look.normalized()
	var steal_eye: Vector3 = inst.global_transform * Vector3(8.542, 10.276, 0)
	var mk_other = func(sock_no: int, at: Vector3) -> Node3D:
		var par := Node3D.new(); scene.add_child(par); par.global_position = at
		var br = mk("extends Node\nvar interactionAlias := \"item\"\nvar interactionAlias_sub := \"\"\nvar itemName := \"beer\"\nvar interactionAllowed := true\nvar interactionInvalid := false\nvar socket_number := 0\nvar local_grid_index := 0\n")
		br.socket_number = sock_no
		par.add_child(br)
		return par
	var flat = func(v: Vector3) -> Vector3:
		return Vector3(v.x, 0.0, v.z)
	var far_a: Node3D = mk_other.call(0, home_eye + look * 21.0 + Vector3(0, -4.5, 3.0))
	var far_b: Node3D = mk_other.call(1, home_eye + look * 23.0 + Vector3(0, -4.5, -3.0))
	var own: Node3D = mk_other.call(2, home_eye + look * 4.0 + Vector3(0, -4.5, 0.0))      # your own: no business of the steal
	vb._mp_scan_branches()
	print("T0 items seen: ", vb.mp_branches.size(), " branches (want 3), your seat is socket ", props.socket_number, " (want 2)")
	props.is_stealing_item = true
	for i in 300:
		vb._update_anchor(0.016)
	var mid: Vector3 = (far_a.global_position + far_b.global_position) * 0.5
	var ahead: float = (flat.call(mid) - flat.call(vb.anchor_pos)).dot(look) / ws
	var side: float = absf((flat.call(mid) - flat.call(vb.anchor_pos)).cross(look).y) / ws
	var game_view: float = (flat.call(steal_eye) - flat.call(home_eye)).dot(look) / ws
	var moved: float = (flat.call(vb.anchor_pos) - flat.call(home_eye)).dot(look) / ws
	print("T1 stealing: the seat is at the steal view=", vb.mp_sock == "steal item view", " (want true), made from ", vb.mp_steal_n, " items of the others (want 2), glide over=", not vb.mp_glide, " (want true)")
	print("T2 the middle of their items is ", snappedf(ahead, 0.01), " m in front of your head (want 0.42), ", snappedf(side, 0.01), " m to the side")
	print("T3 you are ", snappedf(moved - game_view, 0.01), " m further than the game's own view (which is ", snappedf(game_view, 0.01), " m from the seat) (want 0.81), at the same height: ", absf(vb.anchor_pos.y - steal_eye.y) < 0.01, " (want true)")
	# an item is taken: the middle changes, the seat does not jump
	var before: Vector3 = vb.anchor_pos
	far_a.visible = false
	vb._mp_scan_branches()
	vb.needs_recenter = false
	for i in 60:
		vb._update_anchor(0.016)
	print("T4 an item taken: the seat stays (", snappedf(vb.anchor_pos.distance_to(before) / ws, 0.001), " m moved, want 0), no re-seat asked=", not vb.needs_recenter, " (want true)")
	# over: back at your seat
	props.is_stealing_item = false
	for i in 300:
		vb._update_anchor(0.016)
	print("T5 the steal is over: back at the home seat within ", snappedf(vb.anchor_pos.distance_to(home_eye) / ws, 0.001), " m (want 0), mp_sock=", vb.mp_sock, " (want home)")
	# nothing of the others to see: the game's own view
	far_a.visible = false; far_b.visible = false
	vb._mp_scan_branches()
	props.is_stealing_item = true
	for i in 300:
		vb._update_anchor(0.016)
	print("T6 no items of the others: you stay at the game's own view within ", snappedf(vb.anchor_pos.distance_to(steal_eye) / ws, 0.001), " m (want 0), items used ", vb.mp_steal_n, " (want 0)")
	props.is_stealing_item = false
	for i in 300:
		vb._update_anchor(0.016)
	# their items are already close: no extra push
	far_a.visible = true; far_b.visible = true
	far_a.global_position = steal_eye + look * 3.5 + Vector3(0, -4.5, 1.0)
	far_b.global_position = steal_eye + look * 4.5 + Vector3(0, -4.5, -1.0)
	vb._mp_scan_branches()
	props.is_stealing_item = true
	for i in 300:
		vb._update_anchor(0.016)
	print("T7 their items are already in reach of the game's view: no extra push (", snappedf(vb.anchor_pos.distance_to(steal_eye) / ws, 0.001), " m, want 0)")
	# far away items: the extra push has a limit
	props.is_stealing_item = false
	for i in 300:
		vb._update_anchor(0.016)
	far_a.global_position = home_eye + look * 60.0 + Vector3(0, -4.5, 0)
	far_b.global_position = home_eye + look * 62.0 + Vector3(0, -4.5, 0)
	vb._mp_scan_branches()
	props.is_stealing_item = true
	for i in 400:
		vb._update_anchor(0.016)
	print("T8 items very far: the extra push stops at ", snappedf(vb.anchor_pos.distance_to(steal_eye) / ws, 0.01), " m (want ", vb.MP_STEAL_MORE_M, ")")
	quit()
