extends SceneTree
# (iteration 87) The grip room has the jammer (held by its edge like a tablet) and the second hand's grips on the gun ("Shotgun: 2nd hand":
# spots 1-4 are the grips "shotgun~hand1".."shotgun~hand4", each is the shotgun's own grip until it is changed).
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
	vb.world_scale = 1.0
	vb.xr_cam.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 1.5, 0.0))
	var lh = vb.left_hand
	var rh = vb.right_hand
	lh.was_active = true
	rh.was_active = true
	var scene := Node3D.new(); scene.name = "main"; root.add_child(scene)
	vb.cur_scene = scene
	var bait := Node3D.new(); bait.name = "VRBootBeacon"; vb.fx_root.add_child(bait)
	print("R0 the room opens: ", vb._gr_open(), " (want true), ", vb.gr_item_btns.size(), " item buttons (want 12), jammer ", vb.gr_item_btns.has("jammer"), " (want true), 2nd hand ", vb.gr_item_btns.has("shotgun~hand1"), " (want true), spot buttons ", vb.gr_hspot_btns.size(), " (want 4)")
	var hq: bool = (vb.gr_panels["hands"]["quad"] as MeshInstance3D).visible
	print("R1 the spots panel is hidden with nothing of the gun on the bench: ", not hq, " (want true)")
	# the jammer
	vb._gr_select("jammer")
	print("R2 the jammer on the bench: grip ", vb.tuner_key, " (want jammer), hand shape ", vb.gr_base, " (want tab), the grip can be changed: ", not vb.item_tune.is_empty(), " (want true), left hand's hold is there: ", vb.gr_hb.has("left") and (vb.gr_hb["left"] as Array).size() == 2, " (want true)")
	vb._tuner_nudge("pf", 1)
	var jt: Dictionary = vb._grip_tune_for("jammer", "right")
	vb._grips_save()
	vb.grips_loaded = false
	vb.grip_tunes = {}
	vb._grips_load()
	print("R3 a jammer grip is saved and read back: ", vb.grip_tunes.keys(), " (want [jammer] + the built-in burner phone~open and pill cap, 140) ", not (vb._grip_tune_for("jammer", "right") as Dictionary).is_empty(), " (want true)")
	# the second hand on the gun
	vb._gr_select("shotgun~hand1")
	var hq1: bool = (vb.gr_panels["hands"]["quad"] as MeshInstance3D).visible
	print("R4 the 2nd-hand entry: grip ", vb.tuner_key, " (want shotgun~hand1), panel shown ", hq1, " (want true), starts as the shotgun's own grip (counts as default): ", vb._tune_is_default(vb._tune_entry("shotgun~hand1"), "shotgun~hand1"), " (want true), not a grip yet: ", (vb._gun2_tune(1, "right") as Dictionary).is_empty(), " (want true)")
	print("R5 label: ", vb.gr_hspot_label.text)
	vb._gr_down("hspot:3")
	print("R6 spot 3 picked: grip ", vb.tuner_key, " (want shotgun~hand3), button ", (vb.gr_hspot_btns[2] as Button).text, " (want > 3 <), the item button is marked: ", (vb.gr_item_btns["shotgun~hand1"] as Button).text, " (want > Shotgun: 2nd hand <)")
	var t3: Dictionary = vb.item_tune
	t3["pos"] = (t3["pos"] as Vector3) + Vector3(0.0, 0.0, 0.08)
	t3["adj"][0] = 0.4
	vb._gr_changed()
	print("R7 changed: it is a grip now: ", not (vb._gun2_tune(3, "right") as Dictionary).is_empty(), " (want true), the other spots are not: ", (vb._gun2_tune(1, "right") as Dictionary).is_empty() and (vb._gun2_tune(2, "right") as Dictionary).is_empty(), " (want true)")
	vb._gr_hands_refresh()
	print("R7b the hand shape of that grip is made on a hand (has the tuned shape ", lh.poses.has("tuned"), "): ", vb._gun2_ready(lh, 3), " (want true), and for the right hand: ", vb._gun2_ready(rh, 3), " (want true), a spot without a grip: ", vb._gun2_ready(lh, 1), " (want false)")
	print("R8 label: ", vb.gr_hspot_label.text)
	print("R9 spot buttons: ", (vb.gr_hspot_btns[0] as Button).text, " | ", (vb.gr_hspot_btns[1] as Button).text, " | ", (vb.gr_hspot_btns[2] as Button).text, " | ", (vb.gr_hspot_btns[3] as Button).text)
	vb._grips_save()
	vb.grips_loaded = false
	vb.grip_tunes = {}
	vb._grips_load()
	print("R10 saved: ", vb.grip_tunes.keys(), " (want shotgun~hand3, jammer + the built-in burner phone~open and pill cap, 140), read back as a grip: ", not (vb._gun2_tune(3, "right") as Dictionary).is_empty(), " (want true)")
	vb._gr_select("shotgun~hand3")
	vb._gr_down("hclear")
	print("R11 'Clear this spot': not a grip any more ", (vb._gun2_tune(3, "right") as Dictionary).is_empty(), " (want true), still on spot ", vb.tuner_key, " (want shotgun~hand3)")
	vb._gr_down("hmain")
	var hq2: bool = (vb.gr_panels["hands"]["quad"] as MeshInstance3D).visible
	print("R12 'Edit the main grip': ", vb.tuner_key, " (want shotgun), the panel is hidden ", not hq2, " (want true)")
	# the main gun key keeps its aim line, the straighten button etc. (the gun's keys)
	vb._gr_select("shotgun~hand2")
	vb._gr_down("straight")
	print("R13 'Straighten' on a 2nd-hand grip works like on the gun: the barrel is off the controller by ", snappedf(vb._tune_barrel_off(vb.item_tune), 0.1), " degrees (want 0)")
	vb._gr_leave()
	print("R14 left the room: panel hidden ", not (vb.gr_panels["hands"]["quad"] as MeshInstance3D).visible, " (want true)")
	quit()
