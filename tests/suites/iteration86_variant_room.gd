extends SceneTree
# (iteration 86) The grip room has the hand saw with its blade open as its own entry: the item is worked out closed (as in the game), then
# shown open, its grip is "handsaw~open" and starts as a copy of the plain grip; held in a hand it stays open.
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
	vb.world_scale = 1.0
	vb.xr_cam.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 1.5, 0.0))
	var lh = vb.left_hand
	var rh = vb.right_hand
	lh.was_active = true
	rh.was_active = true
	# a saw-like scene: the indicator, the interaction branch, the body and "handsaw blade" (a long bar that swings out)
	var rn := Node3D.new()
	var ind := Node3D.new(); ind.name = "ind"; rn.add_child(ind); ind.owner = rn
	var brn := Node3D.new(); brn.name = "br"; rn.add_child(brn); brn.owner = rn
	var body := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(0.5, 0.05, 0.1); body.mesh = bm; body.name = "body"; rn.add_child(body); body.owner = rn
	var blade := MeshInstance3D.new(); var blm := BoxMesh.new(); blm.size = Vector3(0.6, 0.01, 0.1); blade.mesh = blm; blade.name = "handsaw blade"
	rn.add_child(blade); blade.owner = rn; blade.position = Vector3(0.3, 0.0, 0.0)
	var ps := PackedScene.new()
	print("Q0 the saw-like model is made: ", ps.pack(rn) == OK, " (want true), saved ", ResourceSaver.save(ps, "user://t_saw.tscn") == OK, " (want true)")
	vb.mpi_scenes["handsaw"] = "user://t_saw.tscn"
	var bait := Node3D.new(); bait.name = "VRBootBeacon"; vb.fx_root.add_child(bait)
	print("Q1 the room opens: ", vb._gr_open(), " (want true), the state is an entry: ", vb.gr_item_btns.has("handsaw~open"), " (want true)")
	vb._gr_select("handsaw")
	var loc_plain: AABB = vb.item_loc
	var rot_plain: float = (vb.gr_item.get_node("handsaw blade") as Node3D).rotation.y
	vb._gr_select("handsaw~open")
	var loc_open: AABB = vb.item_loc
	var rot_open: float = (vb.gr_item.get_node("handsaw blade") as Node3D).rotation.y
	print("Q2 the state on the bench: the blade is ", snappedf(rot_open, 0.001), " (want ", snappedf(vb.SAW_BLADE_OPEN, 0.001), "), the plain one ", snappedf(rot_plain, 0.001), " (want 0), the item name ", vb.item_name, " (want handsaw), the grip is ", vb.tuner_key, " (want handsaw~open)")
	print("Q3 the hold is worked out on the closed saw: same box as the plain entry ", loc_open.is_equal_approx(loc_plain), " (want true)")
	# a change goes to the state's own grip, not to the plain one
	var te: Dictionary = vb._tune_entry("handsaw~open")
	te["pos"] = Vector3(0.02, 0.0, 0.0)
	vb._grips_save()
	vb.grips_loaded = false
	vb.grip_tunes = {}
	vb._grips_load()
	print("Q4 grips (140: + the built-in burner phone~open and pill cap): ", vb.grip_tunes.keys(), " plain pos ", (vb._grip_tune_for("handsaw", "right", "") as Dictionary).get("pos", "none"), " (want none: the plain grip is untouched), open pos ", (vb._grip_tune_for("handsaw", "right", "open") as Dictionary).get("pos", "none"))
	# held in a hand in the room: still open, the grip is the state's
	vb._gr_select("handsaw~open")
	vb._gr_hold(rh)
	var blade_in_hand: float = (vb.gr_item.get_node("handsaw blade") as Node3D).rotation.y
	print("Q5 held in the room: the blade stays open ", is_equal_approx(blade_in_hand, vb.SAW_BLADE_OPEN), " (want true), editing ", vb.tuner_key, " (want handsaw~open), the hold box is the closed one ", vb.item_loc.is_equal_approx(loc_plain), " (want true)")
	vb._gr_to_bench()
	vb._gr_leave()
	quit()
