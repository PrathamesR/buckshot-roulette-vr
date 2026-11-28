extends SceneTree
# (iteration 80) the room's own gun and the button that hides the joint balls.
# The gun: read from a game-like scene (a saved scene with the gun's nodes in the game's layout: hidden dealer hands, a hidden spare copy of the
# gun, a muzzle flash, a scaled gun node), threaded, built into parts in the gun's own units, kept in a cache file and swapped onto the bench.
# The balls: hidden by the button, they cannot be touched, grabbed or picked with the ray; a grab in progress ends when they are hidden.
var vb

func _box(sz: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = sz
	return b

func _mesh(par: Node, nm: String, pos: Vector3, sz: Vector3, vis := true) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = nm
	m.mesh = _box(sz)
	m.position = pos
	m.visible = vis
	par.add_child(m)
	return m

func _make_game_scene(path: String) -> void:
	var main := Node3D.new(); main.name = "main"
	var tt := Node3D.new(); tt.name = "tabletop parent"; main.add_child(tt)
	var table := _mesh(tt, "table", Vector3(5.0, 0.0, 0.0), Vector3(3, 3, 3))
	var gun := Node3D.new(); gun.name = "shotgun main parent"
	gun.transform = Transform3D(Basis(Vector3(0, 0, 1), deg_to_rad(90.0)) * Basis.from_scale(Vector3(2.0, 2.0, 2.0)), Vector3(-1.7, -0.3, 0.0))
	tt.add_child(gun)
	var body := _mesh(gun, "shotgun parent new", Vector3.ZERO, Vector3(1.0, 6.0, 1.0))
	_mesh(body, "dealer hand_shotgun right", Vector3(0.1, -2.8, 0.0), Vector3(1, 1, 1), false)
	var cut := _mesh(body, "shotgun cut segment", Vector3(0.0, 5.5, 0.0), Vector3(0.6, 1.0, 0.6))
	var red := StandardMaterial3D.new(); red.albedo_color = Color(1, 0, 0)
	cut.material_override = red
	var fore := _mesh(body, "shotgun-forearm_003", Vector3(0.0, 3.0, 0.0), Vector3(0.8, 1.5, 0.8))
	_mesh(fore, "dealer hand shotgun_left", Vector3(0.2, 0.2, 0.2), Vector3(1, 1, 1), false)
	_mesh(fore, "shotgun_bolt carrier_003", Vector3(0.1, -2.9, 0.4), Vector3(0.3, 0.6, 0.3))
	var spare := _mesh(gun, "shotgun parent_001", Vector3.ZERO, Vector3(1.0, 6.0, 1.0), false)
	_mesh(spare, "shotgun-forearm_001", Vector3(0.0, 3.0, 0.0), Vector3(0.8, 1.5, 0.8))      # shown itself, but its parent is hidden
	var mf := Node3D.new(); mf.name = "muzzle flash parent"; gun.add_child(mf)
	_mesh(mf, "flash", Vector3(0.0, 7.0, 0.0), Vector3(1, 1, 1))
	for n in main.find_children("*", "", true, false):
		n.owner = main
	var ps := PackedScene.new()
	ps.pack(main)
	ResourceSaver.save(ps, path)
	main.free()

func _pos_of(inst: Node3D, nm: String) -> Vector3:
	for c in inst.get_children():
		if str(c.name).contains(nm):
			return (c as Node3D).position
	return Vector3(99, 99, 99)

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
	var scene_path := "user://t80_main.tscn"
	var cache_path := "user://t80_gun.scn"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(cache_path))
	_make_game_scene(scene_path)
	vb.gr_gun_scene = scene_path
	vb.gr_gun_cache = cache_path
	vb.scale_big = 10.0
	print("G0 the room opens: ", vb._gr_open(), " (want true)")
	# G1 the parts straight from the scene
	var ps := load(scene_path) as PackedScene
	var g: Node3D = vb._gr_gun_from_state(ps, vb.GR_GUN_NODE, 10.0)
	print("G1 parts of the gun: ", g.get_child_count(), " (want 4: the body, the cut piece, the forearm, the bolt; not the hidden dealer hands, the hidden spare, the flash, the table)")
	var names := []
	for c in g.get_children():
		names.append(str(c.name))
	print("G1b the bolt in the gun's own units (the forearm's place plus its own): ", (_pos_of(g, "bolt") as Vector3).snapped(Vector3.ONE * 0.001), " (want (0.1, 0.1, 0.4)), the cut piece ", (_pos_of(g, "cut") as Vector3).snapped(Vector3.ONE * 0.001), " (want (0, 5.5, 0))")
	print("G1c game units per model unit ", g.get_meta("gk"), " (want 2.0), real metres per unit at 10 units per metre ", snappedf(float(g.get_meta("kk")), 0.0001), " (want 0.2)")
	var red_ok := false
	for c in g.get_children():
		if str(c.name).contains("cut") and (c as MeshInstance3D).material_override != null:
			red_ok = ((c as MeshInstance3D).material_override as StandardMaterial3D).albedo_color == Color(1, 0, 0)
	print("G1d the cut piece keeps its own material: ", red_ok, " (want true)")
	g.free()
	ps = null
	# G2 no scene, no cache: the stand-in, nothing started
	var bad: Node3D = vb._gr_gun_from_state(PackedScene.new(), vb.GR_GUN_NODE, 10.0)
	print("G2 an empty scene gives no gun: ", bad == null, " (want true)")
	# G3 the room: the stand-in first, the read in the background, then the real parts on the bench
	vb._gr_select("shotgun")
	print("G3 first press: the stand-in (", vb.gr_item.get_child_count(), " boxes, want 6), the read has started: ", vb.gr_gun_state, " (want loading)")
	var n := 0
	while vb.gr_gun_state == "loading" and n < 600:
		vb._gr_gun_poll()
		OS.delay_msec(10)
		n += 1
	print("G3b the read is done: ", vb.gr_gun_state, " (want done), the file is kept: ", FileAccess.file_exists(cache_path), " (want true)")
	print("G3c the bench shows the game's gun now: ", vb.gr_item.get_child_count(), " parts (want 4), size per unit ", snappedf(float(vb.gr_item.get_meta("kk")), 0.0001), " (want 0.2), still the shotgun on the bench: ", vb.gr_key, " (want shotgun)")
	# G4 a later session: no memory copy, the file gives the gun, at the size of the day
	vb._gr_clear_item()
	vb.gr_gun_mem.free()
	vb.gr_gun_mem = null
	vb.gr_gun_state = ""
	vb.scale_big = 20.0
	var c2: Node3D = vb._gr_gun_cached()
	print("G4 from the file: ", c2.get_child_count() if c2 != null else -1, " parts (want 4), the bolt ", (_pos_of(c2, "bolt") as Vector3).snapped(Vector3.ONE * 0.001) if c2 != null else Vector3.ZERO, " (want (0.1, 0.1, 0.4)), size per unit ", snappedf(float(c2.get_meta("kk")), 0.0001) if c2 != null else -1.0, " (want 0.1: 2.0 game units at 20 units per metre)")
	if c2 != null:
		c2.free()
	vb._gr_select("shotgun")
	print("G4b pressing Shotgun again takes the file's gun at once: ", vb.gr_item.get_child_count(), " parts (want 4), nothing read again: ", vb.gr_gun_state, " (want empty)")
	# G5 where the game has no such scene the stand-in stays
	DirAccess.remove_absolute(ProjectSettings.globalize_path(cache_path))
	vb.gr_gun_scene = "user://t80_none.tscn"
	vb._gr_clear_item()
	vb._gr_select("shotgun")
	print("G5 no scene, no file: the stand-in ", vb.gr_item.get_child_count(), " boxes (want 6), state ", vb.gr_gun_state, " (want failed)")
	# G6 the balls
	vb._gr_select("cigarettes")
	var all_on := true
	for nm in vb.gr_handles:
		all_on = all_on and (vb.gr_handles[nm] as Node3D).visible
	print("G6 the balls are shown at first: ", all_on, " (want true), the button says ", vb.gr_balls_btn.text, " (want Balls: shown)")
	var ws: float = vb.world_scale
	vb.gr_yaw = 35.0
	vb._gr_refresh()
	var h0 := (vb.gr_handles["Index_Proximal_R"] as Node3D).global_position
	rh.grip.global_transform = Transform3D(Basis.IDENTITY, h0 - Vector3(0.0, 0.0, -0.05 * ws))
	rh.grip_sq = true
	vb.gr_sq_prev["right"] = false
	vb._gr_tick(0.016)
	print("G6b with the balls shown a squeeze next to one takes it: ", (vb.gr_grab["right"] as Dictionary).get("kind", ""), " (want joint)")
	vb._gr_down("balls")
	var all_off := true
	for nm in vb.gr_handles:
		all_off = all_off and not (vb.gr_handles[nm] as Node3D).visible
	print("G7 the button hides them: ", all_off, " (want true), says ", vb.gr_balls_btn.text, " (want Balls: hidden), the grab that was going on has ended: ", (vb.gr_grab["right"] as Dictionary).is_empty(), " (want true)")
	rh.grip_sq = false
	vb._gr_tick(0.016)
	vb.gr_sq_prev["right"] = false
	rh.grip_sq = true
	vb._gr_tick(0.016)
	print("G7b hidden balls cannot be grabbed (no joint grab): ", str((vb.gr_grab["right"] as Dictionary).get("kind", "")) != "joint", " (want true), touched: '", vb.gr_touch["right"], "' (want empty)")
	rh.grip_sq = false
	vb._gr_tick(0.016)
	vb.gr_ptr_handle = ""
	vb.gr_panels["items"]["quad"].visible = false
	var hand = rh
	vb.gr_hold_hand = null
	hand.ray_o = h0 + Vector3(0.0, 0.0, 0.3 * ws)
	hand.ray_d = Vector3(0.0, 0.0, -1.0)
	vb.active_hand = hand
	vb._gr_pointer()
	print("G7c the ray goes through the hidden balls: picked '", vb.gr_ptr_handle, "' (want empty)")
	vb._gr_down("balls")
	vb.gr_ptr_handle = ""
	vb._gr_pointer()
	print("G8 shown again: ", (vb.gr_handles["Index_Proximal_R"] as Node3D).visible, " (want true), says ", vb.gr_balls_btn.text, " (want Balls: shown), the ray picks one: ", vb.gr_ptr_handle != "", " (want true)")
	vb._gr_leave()
	vb.grip_tunes.clear()
	vb.grips_loaded = false
	DirAccess.remove_absolute(ProjectSettings.globalize_path(vb.GRIPS_PATH))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(cache_path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(scene_path))
	quit()
