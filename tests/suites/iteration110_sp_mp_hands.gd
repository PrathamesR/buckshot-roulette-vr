extends SceneTree
# (iteration 110) (B) in a match the game's own camera (intro / end screen)
# is followed and the panel is live; (C) the hand sliders write the hand correction and move the hands; (D) the first correction from the screenshot is
# added once to a saved correction; (E) the iteration-109 changes that did nothing are gone.
var vb
func mk(src: String) -> Object:
	var gs := GDScript.new()
	gs.source_code = src
	gs.reload()
	return gs.new()
func _initialize():
	vb = load("@MOD@").new()
	root.add_child(vb); vb.set_process(false); vb.set_physics_process(false)
	vb.fx_root = Node3D.new(); root.add_child(vb.fx_root)
	vb._make_gun_label(); vb._make_hint_label(); vb._make_ring()
	vb.origin = XROrigin3D.new(); vb.xr_cam = XRCamera3D.new(); vb.origin.add_child(vb.xr_cam); root.add_child(vb.origin)
	vb.left_hand = vb._make_hand("left", Color.BLUE)
	vb.right_hand = vb._make_hand("right", Color.RED)
	vb._make_dot()
	vb._make_pause()
	vb._load_hand_resources()
	vb._rebuild_hand_visuals()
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

	# ---- A (the armed put-down), C (hand sliders), D (the 110 estimate) were replaced in iteration 112: see iteration112_*.gd

	# ---- B: the game's own camera in a match
	var mp := Node3D.new(); mp.name = "mp_main"; root.add_child(mp)
	var inst := Node3D.new(); inst.name = "user"; mp.add_child(inst)
	var um := Node3D.new(); um.name = "user managers"; inst.add_child(um)
	var props = mk("extends Node\nvar cam\nvar is_active := true\nvar socket_number := 1\nvar is_stealing_item := false\n")
	props.name = "user_properties"; um.add_child(props)
	var ucam := Camera3D.new(); ucam.name = "user camera"; inst.add_child(ucam)
	var sub := Camera3D.new(); sub.name = "sub camera"; ucam.add_child(sub)
	var gcam := Camera3D.new(); gcam.name = "global camera"; mp.add_child(gcam)
	var other_inst := Node3D.new(); other_inst.name = "user2"; mp.add_child(other_inst)
	var ocam := Camera3D.new(); other_inst.add_child(ocam)
	var camobj = mk("extends Node\nvar obj\nvar cam\nvar socketArray := []\n")
	camobj.obj = Node3D.new(); camobj.cam = ucam; inst.add_child(camobj.obj); mp.add_child(camobj)
	props.cam = camobj
	vb.cur_scene = mp; vb.mp_props = props
	vb.game_cam = ucam
	var b1: bool = not vb._mp_other_cam()
	vb.game_cam = gcam
	var b2: bool = vb._mp_other_cam()
	vb.game_cam = sub
	var b3: bool = not vb._mp_other_cam()
	vb.game_cam = ocam
	var b4: bool = vb._mp_other_cam()
	print("B1 your own user camera is current: not 'other' ", b1, " (want true); the global camera (intro / end): other ", b2, " (want true); a camera under your own camera: not other ", b3, " (want true); another player's camera: other ", b4, " (want true)")
	vb.game_cam = gcam
	print("B2 with the global camera the seat does not hold you (anchor false): ", not vb._mp_anchor(0.1), " (want true), follow flag ", vb.mp_cam_other, " (want true)")
	print("B3 the panel is live (the game's end screen can be pointed at) with the global camera: ", vb._mp_panel_live(), " (want true)")
	vb.game_cam = ucam
	vb.mp_laser = false
	print("B4 at your seat the panel is not live again: ", not vb._mp_panel_live(), " (want true)")
	vb.cur_scene = scene
	vb.game_cam = gcam
	print("B5 outside a match nothing changes: other ", vb._mp_other_cam(), " (want false)")

	vb.cur_scene = scene

	# ---- E: what did nothing is gone
	print("E1 the 109 track switch-off is gone: ", not vb.has_method("_gun_shoot_tracks_off"), " (want true); the 109 probe is gone: ", not vb.has_method("_mpa_probe"), " (want true)")
	quit()
