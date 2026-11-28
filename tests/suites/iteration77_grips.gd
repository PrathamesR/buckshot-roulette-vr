extends SceneTree
# (iteration 77) the room's items are held at exactly the single-player size (a model about 12 times bigger than its table size used to be
# held 17 % too big, so the grips made in the room did not fit the game), the sizes saved by the old room are converted once, and the left
# hand can have a grip of its own (stored next to the right hand's; the room switches between them, copies them, and the game holds
# with the hand's own).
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
	# X: the size
	var nominal: Vector3 = vb.ITEM_GRIP["beer"][0]
	var big := nominal / 0.0852                      # a model like the game's: about 11.7 times its table size
	var rn := Node3D.new()
	var ind := Node3D.new(); ind.name = "ind"; rn.add_child(ind); ind.owner = rn
	var brn := Node3D.new(); brn.name = "br"; rn.add_child(brn); brn.owner = rn
	var mi := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(big.y, big.x, big.z); mi.mesh = bm; mi.name = "mesh"; brn.add_child(mi); mi.owner = rn
	var ps := PackedScene.new()
	print("X0 the game-like beer model is made: ", ps.pack(rn) == OK, " (want true), saved ", ResourceSaver.save(ps, "user://t_beer.tscn") == OK, " (want true)")
	vb.mpi_scenes["beer"] = "user://t_beer.tscn"
	var bait := Node3D.new(); bait.name = "VRBootBeacon"; vb.fx_root.add_child(bait)
	for ws in [1.0, 2.0]:
		vb.world_scale = ws
		vb.grip_room_open = false
		print("X1 world scale ", ws, " the room opens: ", vb._gr_open(), " (want true)")
		vb._gr_select("beer")
		var bb: AABB = vb._item_local_aabb(vb.gr_item)
		var dims: Vector3 = bb.size * vb.gr_k0 / ws
		var vol_ratio := (dims.x * dims.y * dims.z) / (nominal.x * nominal.y * nominal.z)
		var pick: Array = vb._item_grip_pick("beer", bb.size * vb.item_scale / ws)
		print("X2 world scale ", ws, " the item on the bench is exactly the single-player size (volume ratio): ", snappedf(vol_ratio, 0.001), " (want 1), the grip size fit is ", snappedf(float(pick[2]), 0.001), " (want 1), scale k ", snappedf(vb.gr_k0 / ws, 0.0001), " (want 0.0852)")
		vb._gr_leave()
	vb.world_scale = 1.0
	# the same model held in the game (single-player size): the same size as in the room
	var scene := Node3D.new(); root.add_child(scene)
	var par = load("user://t_beer.tscn").instantiate()
	scene.add_child(par)
	par.scale = Vector3.ONE * 0.0852
	vb.item_hand = rh
	vb.grip_size_match = true
	vb._item_hold_begin(par, "beer")
	var gb: AABB = vb._item_local_aabb(par)
	var gd: Vector3 = gb.size * vb.item_scale
	print("X3 the game holds the same model at: ", snappedf(gd.x * gd.y * gd.z / (nominal.x * nominal.y * nominal.z), 0.001), " (want 1) of the single-player volume")
	vb.item_hand = null
	par.queue_free()
	# M: the sizes saved by the old room are converted once
	var cfg := ConfigFile.new()
	cfg.set_value("beer", "scale", 0.85)
	cfg.set_value("beer", "pos", Vector3(0.01, 0.0, 0.0))
	cfg.save(vb.GRIPS_PATH)
	vb.grip_tunes.clear()
	vb.grips_loaded = false
	vb._grips_load()
	var s1: float = float(vb.grip_tunes["beer"]["scale"])
	var c2 := ConfigFile.new()
	c2.load(vb.GRIPS_PATH)
	print("M1 an old file's size 0.85 is converted: ", snappedf(s1, 0.001), " (want 0.998), the file is version ", c2.get_value("meta", "version", 0), " (want 2) with the converted size ", snappedf(float(c2.get_value("beer", "scale", 0.0)), 0.001), " (want 0.998)")
	vb.grip_tunes.clear()
	vb.grips_loaded = false
	vb._grips_load()
	print("M2 read again it is not converted twice: ", snappedf(float(vb.grip_tunes["beer"]["scale"]), 0.001), " (want 0.998)")
	var c3 := ConfigFile.new()
	c3.set_value("meta", "version", 2)
	c3.set_value("beer", "scale", 0.85)
	c3.save(vb.GRIPS_PATH)
	vb.grip_tunes.clear()
	vb.grips_loaded = false
	vb._grips_load()
	print("M3 a new file is not converted: ", snappedf(float(vb.grip_tunes["beer"]["scale"]), 0.001), " (want 0.85)")
	var c4 := ConfigFile.new()
	c4.set_value("beer", "scale", 1.7)
	c4.save(vb.GRIPS_PATH)
	vb.grip_tunes.clear()
	vb.grips_loaded = false
	vb._grips_load()
	print("M4 a converted size stays inside the limits: ", snappedf(float(vb.grip_tunes["beer"]["scale"]), 0.001), " (want 1.8)")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(vb.GRIPS_PATH))
	vb.grip_tunes.clear()
	vb.grips_loaded = false
	# L: the left hand's own grip
	var t: Dictionary = vb._tune_new()
	t["pos"] = Vector3(0.01, 0.0, 0.0)
	t["bones"] = {"Index_Proximal_R": Vector3(10.0, 0.0, 0.0)}
	var lt: Dictionary = vb._tune_new()
	lt["pos"] = Vector3(0.02, 0.01, 0.0)
	lt["rot"] = Vector3(0.0, 15.0, 0.0)
	lt["bones"] = {"Index_Proximal_R": Vector3(25.0, 4.0, -2.0)}
	t["left"] = lt
	vb._grips_load()
	vb.grip_tunes["beer"] = t
	var t2: Dictionary = vb._tune_new()
	t2["pos"] = Vector3(0.0, 0.01, 0.0)
	vb.grip_tunes["cigarettes"] = t2
	print("L1 the right hand's grip and the left hand's own: ", vb._grip_tune_for("beer")["pos"], " (want (0.01, 0, 0)), ", vb._grip_tune_for("beer", "left")["pos"], " (want (0.02, 0.01, 0)), no own grip for the left hand on the cigarettes: ", vb._grip_tune_for("cigarettes", "left") == vb._grip_tune_for("cigarettes"), " (want true)")
	print("L2 a grip with a left hand of its own is not default even with the right hand untouched: ", vb._tune_is_default(vb._tune_new()), " (want true), ", vb._tune_is_default({"adj": t["adj"], "pos": Vector3.ZERO, "rot": Vector3.ZERO, "scale": 1.0, "bones": {}, "left": lt}), " (want false)")
	vb._grips_save()
	vb.grip_tunes.clear()
	vb.grips_loaded = false
	vb._grips_load()
	var back: Dictionary = vb._grip_tune_for("beer", "left")
	print("L3 saved and read back: the left hand has its own ", vb.grip_tunes["beer"].has("left"), " (want true), pos ", back.get("pos", Vector3.ZERO), " (want (0.02, 0.01, 0)), turn ", back.get("rot", Vector3.ZERO), " (want (0, 15, 0)), joint ", (back.get("bones", {}) as Dictionary).get("Index_Proximal_R", Vector3.ZERO), " (want (25, 4, -2)), the right hand's joint ", (vb._grip_tune_for("beer")["bones"] as Dictionary).get("Index_Proximal_R", Vector3.ZERO), " (want (10, 0, 0)), nothing converted ", snappedf(float(vb._grip_tune_for("beer")["scale"]), 0.001), " (want 1)")
	# a left grip that equals the right is dropped, a different one stays
	vb.grip_tunes["cigarettes"]["left"] = vb._tune_copy(vb.grip_tunes["cigarettes"])
	vb._grips_prune()
	print("L4 a left grip the same as the right is dropped: ", not vb.grip_tunes["cigarettes"].has("left"), " (want true), a different one stays: ", vb.grip_tunes["beer"].has("left"), " (want true)")
	# in the game each hand holds with its own
	scene = Node3D.new(); root.add_child(scene)
	par = MeshInstance3D.new(); scene.add_child(par)
	var ind2 = load("@MOCKS@/mock_ind29.gd").new(); par.add_child(ind2)
	var vis := MeshInstance3D.new(); var bm2 := BoxMesh.new(); bm2.size = nominal; vis.mesh = bm2; par.add_child(vis)
	vb.world_scale = 1.0
	vb.grip_size_match = false
	vb.item_hand = lh
	vb._item_hold_begin(par, "beer")
	var left_own: bool = vb.item_tune == vb.grip_tunes["beer"]["left"]
	var xl: Transform3D = vb._item_hold_xf(lh)
	vb.item_hand = rh
	vb._item_hold_begin(par, "beer")
	var right_shared: bool = vb.item_tune == vb.grip_tunes["beer"]
	var xr: Transform3D = vb._item_hold_xf(rh)
	var lt_save = vb.grip_tunes["beer"]["left"]
	vb.grip_tunes["beer"].erase("left")
	vb.item_hand = lh
	vb._item_hold_begin(par, "beer")
	var xl2: Transform3D = vb._item_hold_xf(lh)
	vb.grip_tunes["beer"]["left"] = lt_save
	vb.item_hand = rh                                   # (78) the left hand's item is turned over now, so the right hand's hold is made again from its own start
	vb._item_hold_begin(par, "beer")
	print("L5 the left hand holds with its own grip ", left_own, " (want true), the right with the shared one ", right_shared, " (want true), the left hand's hold differs from what the shared grip would give by (mm): ", snappedf((xl.origin - xl2.origin).length() * 1000.0, 0.1) > 5.0, " (want true), the right hand's hold is the same as before ", xr == vb._item_hold_xf(rh), " (want true)")
	vb.item_hand = null
	vb.item_tune = {}
	# R: in the room
	vb.grip_room_open = false
	vb.world_scale = 1.0
	print("R1 the room opens: ", vb._gr_open(), " (want true), editing the ", vb.gr_side, " (want right), the toggle says ", vb.gr_side_btn.text)
	vb._gr_select("beer")
	var r_pos: Vector3 = vb.grip_tunes["beer"]["pos"]
	vb._gr_down("side")
	print("R2 the toggle switches to the left hand: ", vb.gr_side, " (want left), the room edits the left hand's own grip ", vb.item_tune == vb.grip_tunes["beer"]["left"], " (want true), its turn is the one saved: ", vb.item_tune["rot"], " (want (0, 15, 0)), the title says ", vb.tuner_title.text)
	vb._tuner_nudge("c2", 1)
	vb._tuner_nudge("c2", 1)
	var lc2: float = vb._tuner_get("c2")
	vb._gr_down("side")
	print("R3 back on the right hand: the middle finger's curl is not the left's: ", absf(vb._tuner_get("c2") - lc2) > 0.01, " (want true), the right grip's position unchanged ", vb.grip_tunes["beer"]["pos"] == r_pos, " (want true)")
	vb._gr_select("cigarettes")
	vb._gr_down("side")
	print("R4 an item without a left grip of its own: the first switch makes one that is a copy of the right hand's: ", vb.grip_tunes["cigarettes"].has("left"), " (want true), same values ", vb._tune_same(vb.grip_tunes["cigarettes"], vb.grip_tunes["cigarettes"]["left"]), " (want true), the left hand is shown ", vb.gr_side, " (want left)")
	vb._tuner_nudge("c1", 1)
	vb._gr_down("l2r")
	print("R5 Copy left grip to right: the right grip has the left's finger ", snappedf(vb._tuner_get("c1"), 0.001), " (want 0.04), the left hand's own grip is gone ", not vb.grip_tunes["cigarettes"].has("left"), " (want true), the room is back on the right: ", vb.gr_side, " (want right)")
	vb._gr_down("side")
	vb._tuner_nudge("c1", 1)
	vb._gr_down("lfollow")
	print("R6 Left = right grip: the left hand's own grip is erased ", not vb.grip_tunes["cigarettes"].has("left"), " (want true), the right grip keeps its values ", snappedf(vb._tuner_get("c1"), 0.001), " (want 0.04)")
	vb._gr_select("beer")
	vb.room_joint = ""
	vb._gr_down("jnext")
	var first: String = vb.room_joint
	vb._gr_down("jprev")
	var last: String = vb.room_joint
	vb._gr_down("jnext")
	print("R7 next joint from nothing gives the first joint ", first != "", " (want true), previous goes round to the last ", last != first and last != "", " (want true), next is back at the first ", vb.room_joint == first, " (want true)")
	# in the game's tuner (left hand holding the beer with its own grip)
	vb._gr_leave()
	vb.grip_tunes["beer"]["left"] = vb._tune_copy(vb.grip_tunes["beer"])
	vb.grip_tunes["beer"]["left"]["pos"] = Vector3(0.03, 0.0, 0.0)
	var s3 := Node3D.new(); root.add_child(s3)
	var par2 := MeshInstance3D.new(); s3.add_child(par2)
	var ind3 = load("@MOCKS@/mock_ind29.gd").new(); par2.add_child(ind3)
	var vis2 := MeshInstance3D.new(); var bm3 := BoxMesh.new(); bm3.size = nominal; vis2.mesh = bm3; par2.add_child(vis2)
	lh.grip.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 1.0, 0.0))
	vb.item_hand = lh
	vb._item_hold_begin(par2, "beer")
	vb.item_node = par2
	vb.item_br = null
	vb._grips_load()
	vb.tuner_key = vb._grip_key("beer")
	vb.item_tune = vb._tune_side(vb.tuner_key, "left")
	vb.tuner_side = "left" if vb._tune_entry(vb.tuner_key).has("left") else "right"
	vb._tuner_make()
	vb.grip_room_open = true                            # (79) the panel's edits run while the room is open
	vb._tuner_refresh()
	var opened: bool = vb.grip_room_open
	print("R8 the panel opens on the left hand's own grip: ", opened, " (want true), side ", vb.tuner_side, " (want left), its title says ", vb.tuner_title.text, ", changing a value changes the left grip only: ")
	vb._tuner_nudge("c1", 1)
	print("R9 the left grip changed ", snappedf(vb._tuner_get("c1"), 0.001), " (want 0.04), the right grip did not ", snappedf(float(vb.grip_tunes["beer"]["adj"][2]), 0.001), " (want 0)")
	vb.grip_room_open = false
	vb._grips_prune()
	vb._grips_save()
	print("R10 closing the tuner keeps the left's own grip (it differs from the right's): ", vb.grip_tunes["beer"].has("left"), " (want true)")
	quit()
