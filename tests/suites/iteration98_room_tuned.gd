extends SceneTree
# (iteration 98) The giant inverter / phone in the grip room. An item with a saved grip that changes its fingers was held with the hand shape "tuned" (a shape made
# at run time, not one of the baked GRIP_BASE shapes); the room took that name for the baked shape the bench hand starts from, so it could not draw the bench hand
# and left the item at its raw scale inside the bench (which is scaled up by the zoom and the world size): the item was 20 times too big. Only the items held
# with a hand in the room (the inverter, the phone, the jammer) were affected, and only once a grip with changed fingers was saved for them.
var vb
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
	vb.world_scale = 13.2
	vb.xr_cam.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 1.5, 0.0))
	var lh = vb.left_hand
	var rh = vb.right_hand
	lh.was_active = true
	rh.was_active = true
	var scene := Node3D.new(); scene.name = "main"; root.add_child(scene)
	vb.cur_scene = scene
	var bait := Node3D.new(); bait.name = "VRBootBeacon"; vb.fx_root.add_child(bait)
	var opened: bool = vb._gr_open()
	# a grip with changed fingers is saved for the inverter, the phone (and the jammer)
	for key in ["inverter", "burner phone", "jammer"]:
		vb._gr_select(key)
		var t: Dictionary = vb.item_tune
		t["adj"][3] = 0.3
		vb._gr_changed()
	vb._grips_save()
	vb.grips_loaded = false
	vb.grip_tunes = {}
	vb._grips_load()
	print("M1 the room opens: ", opened, " (want true), grips saved for ", vb.grip_tunes.keys().size(), " items (want 5: 3 + the built-in burner phone~open and pill cap, 140)")
	# the bench shows each of them at the size the room means (the zoom times the real size), with a hand
	var rows := []
	for key in ["inverter", "burner phone", "jammer", "beer"]:
		vb._gr_select(key)
		var base_ok: bool = vb.GRIP_BASE.has(vb.gr_base)
		var nominal: Vector3 = (vb.ITEM_GRIP[key] as Array)[0] if vb.ITEM_GRIP.has(key) else (vb.GR_NOMINAL.get(key, Vector3.ZERO) as Vector3)
		var bb: AABB = vb._item_local_aabb(vb.gr_item)
		var gs: float = vb.gr_item.global_transform.basis.get_scale().x
		var longest: float = maxf(bb.size.x, maxf(bb.size.y, bb.size.z)) * gs / vb.world_scale / vb.gr_zoom          # real metres
		var want: float = maxf(nominal.x, maxf(nominal.y, nominal.z))
		rows.append([key, base_ok, snappedf(longest / want, 0.01), vb.gr_mesh_key != ""])
	print("M2 the hand shape is a baked one for every row: ", rows.map(func(r): return r[1]), " (want [true, true, true, true]); the item is 1 times its real size: ", rows.map(func(r): return r[2]), " (want [1, 1, 1, 1]); the bench hand is drawn: ", rows.map(func(r): return r[3]), " (want [true, true, true, true])")
	# whatever the hand shape says, the item is never left at its raw scale: an unknown shape name still gets the item placed
	vb._gr_select("inverter")
	vb.gr_base = "no such shape"
	vb._gr_refresh()
	var gs2: float = vb.gr_item.global_transform.basis.get_scale().x
	var bb2: AABB = vb._item_local_aabb(vb.gr_item)
	var l2: float = maxf(bb2.size.x, maxf(bb2.size.y, bb2.size.z)) * gs2 / vb.world_scale / vb.gr_zoom
	print("M3 an unknown hand shape: the inverter still stands at ", snappedf(l2 / 0.197, 0.01), " times its size (want 1)")
	# in a hand and back on the bench: the same size, the baked shape
	vb._gr_select("inverter")
	vb._gr_hold(rh)
	var held: bool = vb.gr_hold_hand != null
	vb._gr_to_bench()
	var bb3: AABB = vb._item_local_aabb(vb.gr_item)
	var l3: float = maxf(bb3.size.x, maxf(bb3.size.y, bb3.size.z)) * vb.gr_item.global_transform.basis.get_scale().x / vb.world_scale / vb.gr_zoom
	print("M4 taken in the hand (", held, ", want true) and put back: the inverter is ", snappedf(l3 / 0.197, 0.01), " times its size (want 1), the shape ", vb.gr_base, " (want fist), the bench hand is baked: ", vb.GRIP_BASE.has(vb.gr_base), " (want true)")
	# the same at the world size of the menu
	vb._gr_leave("test")
	vb.world_scale = 1.8
	vb._gr_open()
	vb._gr_select("burner phone")
	var bb4: AABB = vb._item_local_aabb(vb.gr_item)
	var l4: float = maxf(bb4.size.x, maxf(bb4.size.y, bb4.size.z)) * vb.gr_item.global_transform.basis.get_scale().x / vb.world_scale / vb.gr_zoom
	print("M5 small world: the phone is ", snappedf(l4 / 0.14, 0.01), " times its size (want 1), the hand shape ", vb.gr_base, " (want fist)")
	vb._gr_leave("test")
	# the lobby's VHS overlay (its shader cannot be compiled here) is switched off with the other screen-copy effects; other shaders stay
	var lobby := Node3D.new(); lobby.name = "mp_lobby"; root.add_child(lobby)
	var vhs := ColorRect.new(); vhs.name = "rect vhs grain"
	var sh := Shader.new()
	sh.code = "shader_type canvas_item;\nvec3 vhx_tex_2D(vec3 c) { return c; }\nvoid fragment() { COLOR = vec4(vhx_tex_2D(vec3(1.0)), 1.0); }\n"
	var mat := ShaderMaterial.new(); mat.shader = sh; vhs.material = mat
	var other := ColorRect.new(); other.name = "posterization"
	var sh2 := Shader.new(); sh2.code = "shader_type canvas_item;\nvoid fragment() { COLOR = vec4(1.0); }\n"
	var mat2 := ShaderMaterial.new(); mat2.shader = sh2; other.material = mat2
	var plain := ColorRect.new(); plain.name = "plain"
	var ui := CanvasLayer.new(); ui.name = "ui"
	lobby.add_child(ui); ui.add_child(vhs); ui.add_child(other); ui.add_child(plain)
	vb.cur_scene = lobby
	vb.scan_times = [0.0]
	vb.t_alive = 5.0
	vb._update_scene_scan()
	print("N1 the lobby's VHS overlay is hidden: ", not vhs.visible, " (want true), the other shader and a plain rectangle stay: ", other.visible and plain.visible, " (want true), found ", vb._broken_screen_shaders().size(), " (want 1)")
	# a tutorial file with no "seen" section reads without an error
	var cfg := ConfigFile.new()
	cfg.set_value("seen_mp", "beer_tab", true)
	cfg.set_value("tut", "on", true)
	cfg.save(vb.TUT_PATH)
	vb.tut_seen = {}
	vb.tut_seen_mp = {}
	vb._tut_load()
	print("N2 a tutorial file without a 'seen' section: single player has seen ", vb.tut_seen.size(), " (want 0), multiplayer ", vb.tut_seen_mp.keys(), " (want [beer_tab])")
	quit()
