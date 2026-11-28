extends SceneTree
# (iteration 140) the pause menu pressed with a fingertip; the built-in open-phone grip; the DEV page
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
	vb.world_scale = 1.0
	vb.pause_open = true
	vb.pause_quad.visible = true
	vb.pause_hand_ok = false                         # not held: it stands where it opened
	vb.pause_quad.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 1.4, -0.5))   # facing +z (you)
	var rh = vb.right_hand
	rh.was_active = true
	vb.active_hand = rh
	var sz: Vector2 = vb._pause_size()
	var resume: Button = vb.pause_btns["resume"] if vb.pause_btns.has("resume") else null
	# the fingertip over a spot of the menu, at a distance d in front of it
	var hits := []
	vb.pause_vp.gui_embed_subwindows = false
	var tip0: Vector3 = rh.tip_local
	var place := func(px: Vector2, d: float):
		var lp := Vector3((px.x / vb.pause_size.x - 0.5) * sz.x, (0.5 - px.y / vb.pause_size.y) * sz.y, d)
		var want_tip: Vector3 = vb.pause_quad.global_transform * lp
		rh.grip.global_transform = Transform3D(Basis.IDENTITY, want_tip - rh.tip_local * vb.world_scale)
	var px := Vector2(600, 400)
	place.call(px, 0.2)
	print("P1 the tip 20 cm away: the finger is not at the menu: ", vb._pause_poke(), " (want false)")
	place.call(px, 0.04)
	var at: bool = vb._pause_poke()
	print("P2 4 cm in front: at the menu ", at, ", points ", rh.near_poke, ", hovered px ", vb.pause_px.round(), " (want true true (600, 400)), not pressed ", not vb.pm_poke_down)
	place.call(px, 0.002)
	vb._pause_poke()
	print("P3 touching: pressed ", vb.pm_poke_down, " (want true)")
	place.call(px, 0.03)
	vb._pause_poke()
	print("P4 out again: released ", not vb.pm_poke_down, " (want true)")
	vb.pause_hand_ok = true
	place.call(px, 0.002)
	vb.right_hand.was_active = false
	vb.left_hand.was_active = true
	vb.left_hand.grip.global_transform = rh.grip.global_transform
	print("P5 the hand holding the menu does not press it: ", vb._pause_poke(), " (want false)")
	var dev := []
	for pg in vb.PAUSE_PAGES:
		if str(pg[0]) == "dev":
			for r in pg[2]: dev.append(str(r[1]))
	print("M1 DEV page: ", dev, " (want [room]); trigani on Controls, monitor on Display, no Letter brightness: ", vb.pause_page_of.get("trigani", ""), " ", vb.pause_page_of.get("monitor", ""), " ", vb.pause_sliders.has("paper"), " (want items look false)")
	vb.grips_loaded = false
	DirAccess.remove_absolute(ProjectSettings.globalize_path(vb.GRIPS_PATH))
	vb._grips_load()
	var op: Dictionary = vb._grip_tune_for("burner phone", "right", "open")
	print("G1 no saved grips: the open phone has the built-in grip: ", is_equal_approx((op.get("arot", Vector3.ZERO) as Vector3).z, -31.5), " (want true); the closed phone has none: ", (vb._grip_tune_for("burner phone", "right") as Dictionary).is_empty(), " (want true)")
	print("G2 Reset goes back to it: ", vb._tune_same(vb._tune_base("burner phone~open"), vb._tune_builtin("burner phone~open")), " (want true)")
	vb._grips_save()
	var cfg := ConfigFile.new()
	cfg.load(vb.GRIPS_PATH)
	print("G3 the built-in grip is not written to the file: ", not cfg.has_section("burner phone~open"), " (want true)")
	(vb.grip_tunes["burner phone~open"] as Dictionary)["pos"] = Vector3(0.0, 0.02, 0.0)
	vb._grips_save()
	cfg = ConfigFile.new(); cfg.load(vb.GRIPS_PATH)
	print("G4 changed in the room: it is saved: ", cfg.has_section("burner phone~open"), " (want true)")
	vb.grips_loaded = false
	DirAccess.remove_absolute(ProjectSettings.globalize_path(vb.GRIPS_PATH))
	vb._grips_load()
	var cr: Dictionary = vb._grip_tune_for("pill cap", "right")
	var cl: Dictionary = vb._grip_tune_for("pill cap", "left")
	print("C1 the pill cap's built-in grip, both hands: right adj[10] ", cr.get("adj", [])[10], " (want 0.76), left rot ", cl.get("rot", Vector3.ZERO), " (want (-20.7619, -15.0645, -124.208))")
	vb._grips_save()
	var c2 := ConfigFile.new(); c2.load(vb.GRIPS_PATH)
	print("C2 unchanged it is not written: ", not c2.has_section("pill cap"), " (want true)")
	var lt: Dictionary = (vb.grip_tunes["pill cap"] as Dictionary)["left"]
	lt["pos"] = Vector3(0.0, 0.03, 0.0)
	vb.tuner_key = "pill cap"; vb.tuner_side = "left"; vb.item_tune = lt; vb.tuner_undo = {}
	vb._tuner_reset_do()
	print("C3 Reset of the left hand: back to the built-in left grip: ", (lt["pos"] as Vector3).is_equal_approx(Vector3(0.00928126, 0.00818388, 0.00392761)), " (want true), no grip inside the grip: ", not lt.has("left"), " (want true)")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(vb.GRIPS_PATH))
	quit()
