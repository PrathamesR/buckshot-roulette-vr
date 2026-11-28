extends SceneTree
# (iteration 86) A grip for a state of an item (the hand saw with its blade open): the saved grips keep it next to the plain one, the game
# takes it when the state starts and blends to it from the plain grip, and a state without its own grip keeps the plain one.
var vb

func _tune(px: float) -> Dictionary:
	var t: Dictionary = vb._tune_new()
	t["pos"] = Vector3(px, 0.0, 0.0)
	return t

func _initialize():
	vb = load("@MOD@").new()
	root.add_child(vb); vb.set_process(false); vb.set_physics_process(false)
	vb.fx_root = Node3D.new(); root.add_child(vb.fx_root)
	vb.origin = XROrigin3D.new(); root.add_child(vb.origin)
	vb.left_hand = vb._make_hand("left", Color.BLUE)
	vb.right_hand = vb._make_hand("right", Color.RED)
	vb._load_hand_resources()
	vb._rebuild_hand_visuals()
	vb.world_scale = 1.0
	var rh = vb.right_hand
	rh.was_active = true
	rh.grip.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 1.2, -0.3))
	# V1: which items have a state, and when
	vb.saw_open = false
	var a: String = vb._item_variant("handsaw")
	vb.saw_open = true
	var b: String = vb._item_variant("handsaw")
	var c: String = vb._item_variant("beer")
	print("V1 saw state: closed '", a, "' (want ''), open '", b, "' (want open), another item '", c, "' (want '')")
	# V2: the saved grips: the state's own grip, else the plain one
	vb.grips_loaded = true
	vb.grip_tunes = {"handsaw": _tune(0.01), "handsaw~open": _tune(0.03)}
	var t0: Dictionary = vb._grip_tune_for("handsaw", "right", "")
	var t1: Dictionary = vb._grip_tune_for("handsaw", "right", "open")
	var t2: Dictionary = vb._grip_tune_for("beer", "right", "open")
	vb.grip_tunes = {"handsaw": _tune(0.01)}
	var t3: Dictionary = vb._grip_tune_for("handsaw", "right", "open")
	print("V2 grips: plain ", snappedf((t0["pos"] as Vector3).x, 0.001), " (want 0.01), open ", snappedf((t1["pos"] as Vector3).x, 0.001), " (want 0.03), an item with none ", t2.is_empty(), " (want true), open without its own ", snappedf((t3["pos"] as Vector3).x, 0.001), " (want 0.01)")
	# V3: a state's grip that is the same as the plain one is not a grip of its own (it is not saved), a different one is
	vb.grip_tunes = {"handsaw": _tune(0.01)}
	var same: Dictionary = vb._tune_entry("handsaw~open")
	var d1: bool = vb._tune_is_default(same, "handsaw~open")
	same["pos"] = Vector3(0.03, 0.0, 0.0)
	var d2: bool = vb._tune_is_default(same, "handsaw~open")
	print("V3 a new state grip starts as the plain one: pos ", snappedf(((vb._tune_base("handsaw~open"))["pos"] as Vector3).x, 0.001), " (want 0.01), is default ", d1, " (want true); after a change ", d2, " (want false)")
	# V4: saved and read back, the state's grip stays next to the plain one
	vb.grips_loaded = true
	vb._grips_save()
	vb.grips_loaded = false
	vb.grip_tunes = {}
	vb._grips_load()
	var back_open: Dictionary = vb._grip_tune_for("handsaw", "right", "open")
	var back_plain: Dictionary = vb._grip_tune_for("handsaw", "right", "")
	print("V4 after saving and loading (140: + the built-in burner phone~open and pill cap): plain ", snappedf((back_plain["pos"] as Vector3).x, 0.001), " (want 0.01), open ", snappedf((back_open["pos"] as Vector3).x, 0.001), " (want 0.03), sections ", vb.grip_tunes.keys())
	# V5: held: the state changes the grip, blended in from the plain one without a jump
	var par := Node3D.new(); par.name = "handsaw"; root.add_child(par)
	var mi := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(0.28, 0.03, 0.076); mi.mesh = bm; par.add_child(mi)
	vb.saw_open = false
	vb.item_hand = rh
	rh.holding = true
	vb._item_hold_begin(par, "handsaw")
	vb.item_t = 10.0
	vb.t_alive = 0.0
	vb._item_hold_apply(rh, par)
	var p0: Vector3 = par.global_position
	vb.saw_open = true
	vb.t_alive = 1.0
	vb._item_hold_apply(rh, par)
	var p1: Vector3 = par.global_position
	vb.t_alive = 1.1
	vb._item_hold_apply(rh, par)
	var pm: Vector3 = par.global_position
	vb.t_alive = 2.0
	vb._item_hold_apply(rh, par)
	var p2: Vector3 = par.global_position
	print("V5 the saw opens in the hand: no jump at the start ", snappedf((p1 - p0).length() * 1000.0, 0.01), " mm (want 0), halfway ", snappedf((pm - p0).length() * 1000.0, 0.1), " mm (want between 0 and 20), at the end ", snappedf((p2 - p0).length() * 1000.0, 0.1), " mm (want 20 = 0.03 - 0.01), state '", vb.item_var, "' (want open)")
	# V6: closed again (the saw let go and taken again): the plain grip comes back
	vb.saw_open = false
	vb.t_alive = 3.0
	vb._item_hold_apply(rh, par)
	vb.t_alive = 4.0
	vb._item_hold_apply(rh, par)
	var p3: Vector3 = par.global_position
	print("V6 back to the plain grip: ", snappedf((p3 - p0).length() * 1000.0, 0.01), " mm from the start (want 0), state '", vb.item_var, "' (want '')")
	rh.holding = false
	vb.item_hand = null
	quit()
