extends SceneTree
# (iteration 91) The bad ending: the door has a frame of the mod's own, the panel reads the window's real transparency (the game's text there
# is black) and does not take the click meant for the door until RETRY / EXIT can be pressed.
var vb
func mk_box_branch(parent: Node, alias: String, size: Vector3) -> Node:
	var b = load("@MOCKS@/mock_branch2.gd").new()
	b.interactionAlias = alias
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
	var scene := Node3D.new(); scene.name = "heaven"; root.add_child(scene)
	vb.cur_scene = scene
	vb.world_scale = 1.0
	var rh = vb.right_hand
	rh.was_active = true
	vb.active_hand = rh
	# ---- the game's pieces
	var hm = load("@MOCKS@/mock_heaven91.gd").new(); hm.name = "heaven manager"; scene.add_child(hm)
	var b_retry = load("@MOCKS@/mock_button91.gd").new(); scene.add_child(b_retry)
	var b_exit = load("@MOCKS@/mock_button91.gd").new(); scene.add_child(b_exit)
	hm.buttonArray = [b_retry, b_exit]
	var blocker := ColorRect.new(); blocker.visible = false; scene.add_child(blocker); hm.viewblocker = blocker
	var door := Node3D.new(); door.name = "trig_door"; scene.add_child(door); door.global_position = Vector3(-4.0, 1.5, -6.0)
	var dbr = mk_box_branch(door, "heaven door", Vector3(1.3, 6.6, 5.9))
	dbr.interactionAllowed = false
	hm.intbranch_heavendoor = dbr
	vb.xr_cam.global_position = Vector3(0.0, 1.5, 0.0)
	print("E1 the bad ending is told apart: heaven=", vb._in_heaven(), " (want true) main=", vb._in_main_scene(), " (want false) menu live=", vb._heaven_menu_live(), " (want false) door ready=", vb._heaven_door() != null, " (want false)")
	# ---- the door's frame
	vb.bracket_im = ImmediateMesh.new()
	if vb.bracket == null:
		vb.bracket = MeshInstance3D.new(); root.add_child(vb.bracket)
	vb.hint_dim = false; vb.world_hit = false; vb.ui_active = false
	vb._update_brackets()
	print("E2 the door cannot be clicked yet: frame vertices=", vb.br_verts.size(), " (want 0)")
	dbr.interactionAllowed = true
	vb._update_brackets()
	var n_idle: int = vb.br_verts.size()
	var white: bool = vb.br_cols.size() > 0 and vb.br_cols[0].r > 0.9 and vb.br_cols[0].g > 0.9
	print("E3 the door can be clicked: frame vertices>0=", n_idle > 0, " (want true) white while not pointed at=", white, " (want true) door ready=", vb._heaven_door() != null, " (want true)")
	vb.world_hit = true; vb.world_hit_alias = "heaven door"
	vb._update_brackets()
	var green: bool = vb.br_cols.size() > 0 and vb.br_cols[0].g > 0.9 and vb.br_cols[0].r < 0.5
	print("E4 the laser on the door: the frame turns green=", green, " (want true)")
	vb.world_hit = false; vb.world_hit_alias = ""
	# ---- the panel
	vb.panel_visible = true
	vb._make_panel()
	vb._update_panel()
	var pm: ShaderMaterial = vb.panel_mat
	print("E5 the panel reads the window's own transparency: alpha mode=", pm.get_shader_parameter("alpha_mode"), " (want 1) flag=", vb.panel_alpha_on, " (want true) shown=", vb.panel.visible, " (want true)")
	blocker.visible = true
	vb._update_panel()
	print("E6 the black cover of the first second: panel hidden=", not vb.panel.visible, " (want true) covered=", vb._heaven_covered(), " (want true)")
	blocker.visible = false
	vb._update_panel()
	# ---- the laser on the panel: no click taken until the buttons are live
	var pz: Vector3 = vb.panel.global_transform.basis.z.normalized()
	rh.ray_o = vb.panel.global_position + pz * 1.8
	rh.ray_d = -pz
	vb._update_pointer()
	print("E7 the panel is shown but the laser on it takes nothing yet: ui_active=", vb.ui_active, " (want false)")
	b_retry.isActive = true; b_exit.isActive = true
	vb._update_pointer()
	print("E8 RETRY / EXIT are live: menu live=", vb._heaven_menu_live(), " (want true) the laser on the panel works: ui_active=", vb.ui_active, " (want true)")
	# ---- leaving the bad ending
	var scene2 := Node3D.new(); scene2.name = "death"; root.add_child(scene2); vb.cur_scene = scene2
	vb._update_panel()
	print("E9 another scene: panel back to the normal reading, alpha mode=", pm.get_shader_parameter("alpha_mode"), " (want 0) flag=", vb.panel_alpha_on, " (want false) heaven=", vb._in_heaven(), " (want false)")
	quit()
