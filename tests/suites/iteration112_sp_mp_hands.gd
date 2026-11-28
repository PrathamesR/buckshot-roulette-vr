extends SceneTree
# (iteration 112) (A) the shotgun goes down at once again when the hand is at the place with the grip open, and the wait starts even while the game's own
# slow-motion runs; (B) the dealer aim does not need animation names; (C) the hand set-up: standard position, sticks fine-tune, the Hands page has no sliders;
# (D) the controller model has no ring; (E) the game's menu press is held and checked; (F) the hands stop with the gun while the host answers;
# (G) the intro of a match is seen at the world scale of the match.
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
func _pressed() -> bool:
	Input.flush_buffered_events()
	return Input.is_action_pressed("exit game")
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

	# ---- A: put-down
	vb.gun_prop = Node3D.new(); root.add_child(vb.gun_prop)
	vb.gun_rest_xf = Transform3D(Basis.IDENTITY, Vector3(0.0, 1.0, -2.0))
	vb.gun_rest_box = AABB(Vector3(-0.5, 0.9, -2.5), Vector3(1.0, 0.2, 1.0))
	vb.gun_rest_ok = true
	var spot: Vector3 = vb.gun_rest_xf * vb.GUN_MODEL_GRIP
	rh.grip.global_position = spot
	rh.grip_sq = false
	vb.gun_hand = rh; vb.gun_state = 4; vb.gun_hold_on = false
	vb.gun_hold_ms = Time.get_ticks_msec()
	vb._gun_put_update(rh)
	print("A1 the hand on the place with the grip open: the gun goes down at once: state ", vb.gun_state, " (want 5), hand free ", vb.gun_hand == null, " (want true)")
	vb.gun_state = 4; vb.gun_hand = rh; rh.grip_sq = true
	vb._gun_put_update(rh)
	print("A2 grip squeezed on the place: it waits: state ", vb.gun_state, " (want 4)")
	rh.grip_sq = false
	vb._gun_put_update(rh)
	print("A3 let go on the place: down: state ", vb.gun_state, " (want 5)")
	vb.gun_state = 4; vb.gun_hand = rh
	rh.grip.global_position = spot + Vector3(2.0, 0.0, 0.0)
	vb._gun_put_update(rh)
	print("A4 a hand away from the place: it waits: state ", vb.gun_state, " (want 4)")
	vb.gun_state = 0; vb.gun_hand = rh
	Engine.time_scale = 0.4                         # the game's slow-motion after a live shot
	vb._gun_put_start()
	print("A5 the wait starts although the game's slow-motion runs: state ", vb.gun_state, " (want 4), time scale ", Engine.time_scale, " (want ", vb.GUN_HOLD_TS, ")")
	Engine.time_scale = 0.5                         # the game writes its own speed again a moment later
	vb._gun_hold_watch()
	print("A6 the hold speed is put back: ", is_equal_approx(Engine.time_scale, vb.GUN_HOLD_TS), " (want true), still waiting: state ", vb.gun_state, " (want 4)")
	vb.gun_hold_ms = Time.get_ticks_msec() - 10000   # long after the start: the game's speed is accepted and the gun goes down by itself
	Engine.time_scale = 0.5
	vb._gun_hold_watch()
	print("A7 later the game's own speed is left alone: ", is_equal_approx(Engine.time_scale, 0.5), " (want true), state ", vb.gun_state, " (want 5)")
	Engine.time_scale = 1.0
	vb.gun_state = 0; vb.gun_hand = null; vb.gun_hold_on = false

	# ---- B: the dealer aim without names
	var gm := Node3D.new(); gm.name = "shotgun main parent"; scene.add_child(gm)
	var ap := AnimationPlayer.new(); scene.add_child(ap); ap.playback_process_mode = AnimationPlayer.ANIMATION_PROCESS_MANUAL
	var lib := AnimationLibrary.new()
	for nm in ["zz lift", "player grab shotgun", "dealer shoot self", "enemy zz"]:
		var an := Animation.new(); an.length = 1.0
		lib.add_animation(nm, an)
	ap.add_animation_library("", lib)
	var sg = load("@MOCKS@/mock_sg2.gd").new(); scene.add_child(sg); sg.animator_shotgun = ap
	vb.gun_ctl = sg; vb.gun_main = gm
	gm.global_position = vb.gun_rest_xf.origin
	ap.play("zz lift"); ap.advance(0.1)
	print("B1 an unknown animation with the gun on its place: no turn: ", vb._dealer_aim_target(), " (want 0)")
	gm.global_position = vb.gun_rest_xf.origin + Vector3(0.0, 0.0, 2.0 * 0.5)     # 0.5 m of world scale away (world scale 2)
	print("B2 the same animation with the gun lifted away from its place: full turn: ", vb._dealer_aim_target(), " (want 1)")
	gm.global_position = vb.gun_rest_xf.origin + Vector3(0.0, 0.0, 2.0 * 0.15)
	var mid: float = vb._dealer_aim_target()
	print("B3 half way: ", mid > 0.0 and mid < 1.0, " (want true)")
	gm.global_position = vb.gun_rest_xf.origin + Vector3(0.0, 0.0, 1.0)
	ap.play("player grab shotgun"); ap.advance(0.1)
	print("B4 one of your own animations: no turn even far from the place: ", vb._dealer_aim_target(), " (want 0)")
	ap.play("dealer shoot self"); ap.advance(0.1)
	print("B5 the dealer shooting himself: no turn: ", vb._dealer_aim_target(), " (want 0)")
	ap.play("enemy zz"); ap.advance(0.1)
	gm.global_position = vb.gun_rest_xf.origin
	print("B6 a name with 'enemy' counts as the dealer's even near the place: ", vb._dealer_aim_target(), " (want 1)")

	# ---- C: the hand set-up
	vb.cur_scene = scene
	print("C1 the standard position is the one the user chose: ", vb.hand_off == Vector3(54.0, -24.0, -93.0), " (want true; 135: the user's calibration)")
	vb._pause_open()
	vb._pause_pressed("tab:vr")
	vb._pause_pressed("tab:hands")
	print("C2 the Hands page has no sliders any more: ", not (vb.pause_sliders.has("hx") or vb.pause_sliders.has("hy") or vb.pause_sliders.has("hz")), " (want true)")
	vb.hand_off = Vector3(30.0, 20.0, 10.0)
	vb._pause_pressed("hoffreset")
	print("C3 reset gives the standard position: ", vb.hand_off == vb.HAND_DEFAULT_MM, " (want true)")
	vb._pause_close()
	vb.hand_off = Vector3(30.0, 20.0, 10.0)
	vb.hand_cfg_step = 2
	vb.hand_cfg_res = vb.hand_off
	vb.hand_cfg_fake = {"left": {"stick": Vector2(1.0, 0.0)}, "right": {"stick": Vector2(0.0, 1.0)}}
	var moved: bool = vb._hand_cfg_nudge(1.0)
	var want := Vector3(30.0 + vb.HAND_M_NUDGE_MM_S, 20.0, 10.0 + vb.HAND_M_NUDGE_MM_S)
	print("C4 the sticks nudge the result (left stick sideways, right stick forward): ", moved, " (want true), ", vb.hand_off.is_equal_approx(want), " (want true), shown ", vb.hand_cfg_res.is_equal_approx(want), " (want true)")
	vb.hand_cfg_fake = {"left": {"stick": Vector2(0.1, 0.1)}, "right": {"stick": Vector2(0.0, 0.2)}}
	print("C5 a stick near the middle changes nothing: ", not vb._hand_cfg_nudge(1.0), " (want true)")
	vb.hand_cfg_fake = {"left": {"stick": Vector2(0.0, 1.0)}, "right": {"stick": Vector2.ZERO}}
	vb._hand_cfg_nudge(100.0)
	print("C6 the nudge stops at the largest correction: ", is_equal_approx(vb.hand_off.y, vb.HAND_M_MAX_MM), " (want true)")
	vb.hand_cfg_fake = {}
	vb.hand_cfg_step = -1
	var cfg := ConfigFile.new()
	cfg.set_value("vr", "version", 3)
	cfg.set_value("vr", "hand_match_x", 10.0)
	cfg.set_value("vr", "hand_match_y", 5.0)
	cfg.set_value("vr", "hand_off_z", -10.0)
	cfg.save(vb.SETTINGS_PATH)
	vb._load_settings()
	print("C7 an old saved correction is replaced once by the standard position: ", vb.hand_off == vb.HAND_DEFAULT_MM, " (want true)")
	vb.hand_off = Vector3(1.0, 2.0, 3.0)
	vb._save_settings()
	vb.hand_off = Vector3.ZERO
	vb._load_settings()
	print("C8 after a save the value is kept: ", vb.hand_off, " (want (1, 2, 3))")
	DirAccess.remove_absolute(vb.SETTINGS_PATH)

	# ---- D: the controller model
	var cn: Node3D = vb._hand_ctrl_make("right")
	var cl: Node3D = vb._hand_ctrl_make("left")
	var tori := 0
	var meshes := 0
	for c in cn.find_children("*", "MeshInstance3D", true, false):
		meshes += 1
		if (c as MeshInstance3D).mesh is TorusMesh:
			tori += 1
	print("D1 no tracking ring (Quest 3 controller): ", tori == 0, " (want true), parts: ", meshes >= 9, " (want true)")
	var gx_r := 0.0
	var gx_l := 0.0
	for c in cn.find_children("*", "MeshInstance3D", true, false):
		if (c as MeshInstance3D).mesh is BoxMesh and absf(((c as MeshInstance3D).mesh as BoxMesh).size.y - 0.040) < 0.001:
			gx_r = (c as Node3D).position.x
	for c in cl.find_children("*", "MeshInstance3D", true, false):
		if (c as MeshInstance3D).mesh is BoxMesh and absf(((c as MeshInstance3D).mesh as BoxMesh).size.y - 0.040) < 0.001:
			gx_l = (c as Node3D).position.x
	print("D2 the grip button is on the palm side: right hand ", gx_r < 0.0, " (want true), left hand ", gx_l > 0.0, " (want true)")

	# ---- E: the game's menu press
	if not InputMap.has_action("exit game"):
		InputMap.add_action("exit game")
	var mp := Node3D.new(); mp.name = "mp_main"; root.add_child(mp)
	var gman := Node3D.new(); gman.name = "global managers"; mp.add_child(gman)
	var lobby = mk("extends Node\nvar viewing_ui := false\n")
	lobby.name = "in game lobby ui"; gman.add_child(lobby)
	vb.cur_scene = mp
	vb.t_alive = 20.0
	vb._mp_menu_toggle()
	print("E1 the press is held (not let go in the same frame): ", _pressed(), " (want true)")
	vb.t_alive = 20.3
	vb._mp_menu_tick()
	print("E2 and let go a little later: ", not _pressed(), " (want true)")
	vb.t_alive = 21.0
	vb._mp_menu_tick()
	print("E3 the menu did not come up: the press is repeated once, held longer: ", _pressed(), " (want true), hold ", snappedf(vb.mp_menu_hold, 0.01), " s (want ", snappedf(vb.MP_MENU_HOLD_S * 3.0, 0.01), ")")
	vb.t_alive = 21.5
	vb._mp_menu_tick()
	lobby.viewing_ui = true
	vb.t_alive = 22.5
	vb._mp_menu_tick()
	print("E4 when it is up nothing is pressed again: ", not _pressed(), " (want true), check pending: ", vb.mp_menu_chk_t == 0.0, " (want true)")
	vb.cur_scene = scene

	# ---- F: the hands hold still with the gun
	var sub = mk("extends \"@MOD@\"\nfunc _mpg_beat(h, a, d):\n\tpass\n")
	setup(sub)
	var h1 = sub.right_hand
	var h2 = sub.left_hand
	sub.gun_prop = Node3D.new(); root.add_child(sub.gun_prop)
	sub.gun_hand = h1; sub.gun_sup_hand = h2
	sub.mpg_pre = false
	sub._mpg_prefire(h1, "test")
	sub.mpg_freeze_xf = Transform3D(Basis.IDENTITY, Vector3(1.0, 1.0, 1.0))
	sub._mpg_wait_tick(h1, 0.016)
	var p1: Vector3 = h1.visual.global_position
	var q1: Vector3 = h2.visual.global_position
	h1.grip.global_position += Vector3(0.5, 0.2, 0.0)
	h2.grip.global_position += Vector3(-0.4, 0.1, 0.0)
	sub._mpg_wait_tick(h1, 0.016)
	print("F1 the gun hand and the supporting hand do not follow the controllers while waiting: ", h1.visual.global_position.is_equal_approx(p1), " (want true), ", h2.visual.global_position.is_equal_approx(q1), " (want true)")
	sub.mpg_pre = false
	h1.visual.transform = Transform3D(Basis.IDENTITY, Vector3.ZERO)
	print("F2 after the wait they are free again (nothing holds them): ", not sub.mpg_pre, " (want true)")
	sub.queue_free()

	# ---- G: the intro of a match at the match's world scale
	var gcam := Camera3D.new(); gcam.name = "global camera"; mp.add_child(gcam)
	gcam.global_position = Vector3(-19.4, 23.5, -179.6)
	vb.cur_scene = mp
	vb.mp_props = null
	vb.game_cam = gcam
	vb.blackout = MeshInstance3D.new(); vb.vignette = MeshInstance3D.new(); root.add_child(vb.blackout); root.add_child(vb.vignette)
	vb.regime_big = false
	vb.scale_big = 1.7; vb.scale_small = 0.9
	vb.world_scale = vb.scale_small
	vb._update_anchor(0.016)
	print("G1 in a match with the game's own camera on: the big (match) scale ", vb.regime_big, " (want true), world scale ", snappedf(vb.world_scale, 0.01), " (want 1.7)")
	quit()
