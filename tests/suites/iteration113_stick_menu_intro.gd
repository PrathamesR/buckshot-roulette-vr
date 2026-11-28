extends SceneTree
# (iteration 113) (A) the hand stays stuck to the gun while it moves away after you let go, then glides back; (B) the controller model in the hand set-up stands
# at the frame the hand is drawn in; (C) the intro of a match: the head is kept off the ground at the big scale; (D) the game's menu node is found by its
# `viewing_ui` variable (any path), or by the visible Disconnect / Kick words; the press is repeated with a real Escape key.
var vb
func mk(src: String) -> Object:
	var gs := GDScript.new()
	gs.source_code = src
	gs.reload()
	return gs.new()
func setup(v) -> void:
	root.add_child(v); v.set_process(false); v.set_physics_process(false)
	v.fx_root = Node3D.new(); root.add_child(v.fx_root)
	v._make_gun_label(); v._make_hint_label(); v._make_ring()
	v.origin = XROrigin3D.new(); v.xr_cam = XRCamera3D.new(); v.origin.add_child(v.xr_cam); root.add_child(v.origin)
	v.left_hand = v._make_hand("left", Color.BLUE)
	v.right_hand = v._make_hand("right", Color.RED)
	v._make_dot()
	v._make_pause()
	v._load_hand_resources()
	v._rebuild_hand_visuals()
func _initialize():
	vb = load("@MOD@").new()
	vb.hand_cfg_glove = true          # (134) these tests are about the glove matching
	setup(vb)
	vb.world_scale = 2.0
	vb.seat = vb._def_seat()
	vb.xr_cam.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 1.5, 0.0))
	var lh = vb.left_hand
	var rh = vb.right_hand
	lh.was_active = true; rh.was_active = true
	var scene := Node3D.new(); scene.name = "main"; root.add_child(scene); vb.cur_scene = scene
	var vp := SubViewport.new(); root.add_child(vp); vb.xr_vp = vp
	DirAccess.remove_absolute(vb.SETTINGS_PATH)
	vb.t_alive = 10.0

	# ---- A: the hand stuck to the gun
	var gp := Node3D.new(); root.add_child(gp)
	vb.gun_prop = gp
	gp.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 1.0, -1.0))
	rh.visual.global_transform = Transform3D(Basis.from_scale(Vector3.ONE * 2.0), Vector3(0.2, 1.0, -1.0))
	vb.gun_rest_xf = Transform3D(Basis.IDENTITY, Vector3(1.0, 1.0, -2.0))
	vb.gun_rest_ok = true
	vb.gun_hand = rh; vb.gun_state = 4; vb.gun_hold_on = false
	vb.gun_hold_ms = Time.get_ticks_msec()
	vb._gun_put_down("test")
	print("A1 letting go of the gun keeps the hand stuck to it: ", vb.gun_stick_hand == rh, " (want true), the gun's hand is free: ", vb.gun_hand == null, " (want true), state ", vb.gun_state, " (want 5)")
	var rel0: Vector3 = rh.visual.global_position - gp.global_position
	gp.global_position = Vector3(1.0, 1.0, -2.0)
	vb._gun_stick_update(0.016)
	print("A2 the gun moves: the hand goes with it (same place on the gun): ", rh.visual.global_position.distance_to(gp.global_position + rel0) < 0.001, " (want true)")
	print("A3 the hand code leaves a stuck hand alone (it is not put back on the controller): ", vb.gun_stick_hand == rh, " (want true)")
	# the game's own gun takes over: the hand goes on with it
	var gm := Node3D.new(); root.add_child(gm); vb.gun_main = gm
	gm.global_transform = Transform3D(Basis.IDENTITY, Vector3(1.0, 1.0, -2.0))
	vb._gun_stick_rebase(gm)
	gm.global_position = Vector3(1.0, 0.9, -2.0)
	vb._gun_stick_update(0.016)
	print("A4 handed to the game's gun: the hand rides with it: ", rh.visual.global_position.distance_to(gm.global_position + rel0) < 0.001, " (want true)")
	vb.gun_state = 0                                 # the game's gun is back on the table
	vb._gun_stick_update(0.016)
	print("A5 when the gun has come to rest the hand glides back: ", vb.gun_stick_back > 0.0, " (want true), still stuck as hand: ", vb.gun_stick_hand == rh, " (want true)")
	for k in 20:
		vb._gun_stick_update(0.02)
	print("A6 after the glide it is the normal hand again: ", vb.gun_stick_hand == null, " (want true), on the controller: ", rh.visual.global_position.distance_to(rh.grip.global_position) < 0.001, " (want true)")
	vb.gun_prop = gp
	vb.gun_state = 5
	rh.visual.global_transform = Transform3D(Basis.from_scale(Vector3.ONE * 2.0), Vector3(0.2, 1.0, -1.0))
	vb._gun_stick_begin(rh)
	vb.gun_hand = rh
	vb._gun_stick_update(0.016)
	print("A7 a hand that takes the gun again is let go of by the stick: ", vb.gun_stick_hand == null, " (want true)")
	vb.gun_hand = null; vb.gun_state = 0

	# ---- B: the controller model stands at the drawn hand
	vb._pause_open()
	vb._hand_cfg_start()
	rh.grip.global_transform = Transform3D(Basis(Vector3.UP, deg_to_rad(-30.0)), Vector3(0.3, 1.1, -0.5))
	vb.hand_off_out["right"] = rh.grip.transform
	vb.hand_off_raw["right"] = Transform3D(Basis(Vector3.UP, deg_to_rad(-30.0)), Vector3(0.3, 1.1, -0.45))     # the tracked pose is behind the drawn hand
	vb._hand_cfg_tick(0.016)
	var cn: Node3D = vb.hand_cfg_ctrls[1]
	print("B1 the model stands where the hand is drawn, not at the raw tracked pose: ", cn.global_position.distance_to(rh.grip.global_position) < 0.001, " (want true)")
	vb.hand_off_out.erase("right"); vb.hand_off_raw.erase("right")
	vb._hand_cfg_end(false)
	vb._pause_close()

	# ---- C: the intro height of a match
	var mp := Node3D.new(); mp.name = "mp_main"; root.add_child(mp)
	vb.cur_scene = mp
	vb.scale_big = 13.2; vb.scale_small = 1.8
	vb.seat_small = Vector3(0.0, 0.91, 0.12)
	vb.seat_big = Vector3(0.0, 2.6, 1.37)
	vb.regime_big = true
	vb.world_scale = 13.2
	vb.seat = vb.seat_big
	vb.mode = "follow"
	vb.anchor_pos = Vector3(0.0, 50.0, 0.0)
	vb.anchor_yaw = 0.0
	vb.walk_off = Vector3.ZERO
	vb.mp_raise_set = true; vb.mp_raise_from = vb.anchor_pos     # (114) at the start of the intro
	vb.xr_cam.position = Vector3(0.0, 1.6 * 13.2, 0.0)           # a person 1.6 m tall at this scale
	vb._place_origin(true)
	var floor_big: float = vb.origin.position.y
	vb.regime_big = false
	vb.world_scale = 1.8
	vb.seat = vb.seat_small
	vb.xr_cam.position = Vector3(0.0, 1.6 * 1.8, 0.0)
	vb._place_origin(true)
	var floor_small: float = vb.origin.position.y
	print("C1 at the big scale the floor is where the small scale had it: ", absf(floor_big - floor_small) < 0.01, " (want true) (", snappedf(floor_big, 0.01), " ", snappedf(floor_small, 0.01), ")")
	vb.regime_big = true
	vb.world_scale = 13.2
	vb.seat = vb.seat_big
	vb.xr_cam.position = Vector3(0.0, 1.6 * 13.2, 0.0)
	vb.cur_scene = scene
	vb._place_origin(true)
	print("C2 outside a match nothing changed: the head is at the big seat: ", absf(vb.origin.position.y + vb.xr_cam.position.y - (50.0 + 2.6)) < 0.01, " (want true)")
	vb.cur_scene = mp

	# ---- D: the game's menu node
	if not InputMap.has_action("exit game"):
		InputMap.add_action("exit game")
	var holder := Node3D.new(); holder.name = "somewhere else"; mp.add_child(holder)
	var lobby = mk("extends Node\nvar viewing_ui := false\n")
	lobby.name = "menu thing"; holder.add_child(lobby)
	vb.mp_menu_n = null
	vb.t_alive = 30.0
	var found: Node = vb._mp_menu_node()
	print("D1 a node with viewing_ui is found wherever it is: ", found == lobby, " (want true)")
	print("D2 closed: ", not vb._mp_menu_open(), " (want true)")
	lobby.viewing_ui = true
	print("D3 open when its flag is: ", vb._mp_menu_open(), " (want true)")
	lobby.viewing_ui = false
	holder.remove_child(lobby)
	lobby.queue_free()
	vb.mp_menu_n = null
	vb.mp_menu_scan_t = 0.0
	vb.t_alive = 40.0
	vb.mp_menu_txt_t = 0.0
	print("D4 no such node and no words: closed: ", not vb._mp_menu_open(), " (want true)")
	var btn := Button.new(); btn.text = "DISCONNECT"; mp.add_child(btn)
	vb.t_alive = 41.0
	vb.mp_menu_txt_t = 0.0
	vb.mp_menu_scan_t = 0.0
	print("D5 with a visible Disconnect button it counts as open: ", vb._mp_menu_open(), " (want true)")
	btn.visible = false
	vb.t_alive = 42.0
	vb.mp_menu_txt_t = 0.0
	print("D6 hidden: closed again: ", not vb._mp_menu_open(), " (want true)")
	vb.mp_menu_live_t = 0.0
	vb.t_alive = 50.0
	vb._mp_menu_toggle()
	print("D7 asking for the menu keeps the panel live for a moment even if the flag cannot be read: ", vb._mp_panel_live(), " (want true)")
	vb.t_alive = 60.0
	print("D8 and not for ever: ", not vb._mp_panel_live(), " (want true)")
	quit()
