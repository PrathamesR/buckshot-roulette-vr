extends SceneTree
# (iteration 107) The trigger never plays the game's take animation for any item (not only the branches called "item"), the shot's kick does not swing
# the gun away from a second hand that holds it, a sawn-off barrel has no grips on the part that is gone, and the cigarette pack and the magnifier of the
# multiplayer item box are held as the single-player copy laid on the game's (turned) model.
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
	vb.world_scale = 1.0
	vb.xr_cam.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 1.5, 0.0))
	var rh = vb.right_hand
	var lh = vb.left_hand
	rh.was_active = true
	lh.was_active = true
	var scene := Node3D.new(); scene.name = "main"; root.add_child(scene)
	vb.cur_scene = scene
	vb.t_alive = 10.0

	# ---- A: the laser click is not sent for an item whatever its branch is called (the pack and the can still played the game's animation)
	var inter = mk("extends Node\nvar activeInteractionBranch\nvar itemInteraction\nvar items_dynamicInteractionArray := []\n")
	scene.add_child(inter)
	vb.interaction = inter
	var branch = func(alias: String, iname: String) -> Node:
		var b = load("@MOCKS@/mock_branch2.gd").new(); b.interactionAlias = alias; b.itemName = iname; scene.add_child(b); return b
	var pack = branch.call("cigarettes", "cigarettes")
	var can = branch.call("item beer", "beer")
	var plain = branch.call("shotgun", "")
	vb.trigger_anim = false
	inter.activeInteractionBranch = pack
	var a_pack: bool = vb._laser_click_blocked(rh)
	inter.activeInteractionBranch = can
	var a_can: bool = vb._laser_click_blocked(rh)
	inter.activeInteractionBranch = plain
	var a_gun: bool = vb._laser_click_blocked(rh)
	inter.activeInteractionBranch = null
	var a_none: bool = vb._laser_click_blocked(rh)
	vb.trigger_anim = true
	inter.activeInteractionBranch = pack
	var a_on: bool = vb._laser_click_blocked(rh)
	print("A1 setting off: the click on the pack is not sent ", a_pack, " (want true), on the can ", a_can, " (want true), on the shotgun ", a_gun, " (want false), on nothing with no item at the hand ", a_none, " (want false); setting on: on the pack ", a_on, " (want false)")
	vb.trigger_anim = false

	# ---- B: the kick of the shot (14 degrees about the gun hand) is left out while a second hand holds the gun
	vb.gun_prop = Node3D.new(); vb.fx_root.add_child(vb.gun_prop)
	vb.gun_pairs = []
	vb.gun_state = 1
	vb.gun_hand = rh
	rh.holding = true
	rh.grip.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.3, 1.0, -0.3))
	lh.grip.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.3, 1.0, -0.8))
	vb.gun_sup_hand = null
	vb.gun_recoil = 1.0
	vb._gun_pose(rh, 0.0)
	vb._gun_pose(rh, vb.GUN_KICK_1H[3])                  # (121) at the peak of the kick
	var tilt_free: float = rad_to_deg((-vb.gun_prop.global_transform.basis.z.normalized()).angle_to(Vector3(0.0, 0.0, -1.0)))
	vb.gun_kick_t = -1.0
	vb.gun_sup_hand = lh
	vb.gun_recoil = 1.0
	vb._gun_pose(rh, 0.0)
	vb._gun_pose(rh, vb.GUN_KICK_2H[3])
	var tilt_sup: float = rad_to_deg((-vb.gun_prop.global_transform.basis.z.normalized()).angle_to(Vector3(0.0, 0.0, -1.0)))
	vb.gun_kick_t = -1.0
	print("B1 (121) one hand on the gun: the kick tilts it ", snappedf(tilt_free, 1.0), " degrees (want about 16); a second hand on it: ", snappedf(tilt_sup, 1.0), " degrees (want about 5)")
	vb.gun_sup_hand = null
	vb.gun_recoil = 0.0
	vb.gun_state = 0
	rh.holding = false

	# ---- C: a sawn-off barrel: where it ends, and no second-hand grip on the part that is gone
	var gm := Node3D.new(); gm.name = "shotgun main parent"; scene.add_child(gm)
	vb.gun_main = gm
	var segp := Node3D.new(); segp.name = "shotgun cut segment parent"; gm.add_child(segp)
	var seg := MeshInstance3D.new(); seg.name = "shotgun cut segment"; var sm := BoxMesh.new(); sm.size = Vector3(1.0, 2.0, 1.0); seg.mesh = sm; segp.add_child(seg)
	seg.position = Vector3(0.0, 4.0, 0.0)                                   # the piece runs from y 3 to y 5
	var rm = mk("extends Node\nvar barrelSawedOff := false\n")
	var ii = mk("extends Node\nvar roundManager\n"); ii.roundManager = rm
	inter.itemInteraction = ii
	var cut0: float = vb._gun_cut_y()
	rm.barrelSawedOff = true
	var cut1: float = vb._gun_cut_y()
	rm.barrelSawedOff = false
	segp.visible = false                                                     # (multiplayer: the game hides the piece's parent)
	var cut2: float = vb._gun_cut_y()
	segp.visible = true
	print("C1 whole barrel: no cut ", cut0 == INF, " (want true); sawn off (single player): the cut is at y ", snappedf(cut1, 0.01), " (want 3); (multiplayer, the piece's parent hidden) ", snappedf(cut2, 0.01), " (want 3)")
	vb.gun_prop = Node3D.new(); vb.fx_root.add_child(vb.gun_prop)
	vb.gun_k = 0.065
	vb.grips_loaded = true
	vb.grip_tunes = {}
	var t1: Dictionary = vb._tune_entry("shotgun~hand1")
	t1["pos"] = (t1["pos"] as Vector3) + Vector3(0.0, 0.0, 0.05)
	var t2: Dictionary = vb._tune_entry("shotgun~hand2")
	t2["pos"] = (t2["pos"] as Vector3) + Vector3(0.0, 0.0, -0.2)
	var whole: Array = vb._gun2_grips("left")
	var ys: Array = []
	for g in whole:
		ys.append(((g as Dictionary)["reach"] as Vector3).y)
	print("C2 the barrel whole: ", whole.size(), " grips (want 2)")
	var lo: float = minf(ys[0], ys[1])
	var hi: float = maxf(ys[0], ys[1])
	# the cut between the two: the grip on the part that is gone is not offered
	seg.position = Vector3(0.0, (lo + hi) * 0.5 + 1.0, 0.0)
	rm.barrelSawedOff = true
	var sawn: Array = vb._gun2_grips("left")
	var kept_ok := sawn.size() == 1 and absf(((sawn[0] as Dictionary)["reach"] as Vector3).y - lo) < 0.0001
	print("C3 sawn off between the two grips: ", sawn.size(), " grip left (want 1), it is the one nearer the stock ", kept_ok, " (want true)")
	rm.barrelSawedOff = false
	print("C4 the barrel whole again: ", (vb._gun2_grips("left") as Array).size(), " grips (want 2)")

	# ---- D: the pack and the magnifier of the multiplayer item box are held as the single-player copy; the beer is not
	var D = GDScript.new()
	D.source_code = "extends \"@MOD@\"\nfunc _mph_copy_make(inst: Node3D, raw: String) -> Node3D:\n\tif raw != \"magnifier\":\n\t\treturn null\n\tvar p := Node3D.new(); p.name = \"copy\"\n\tinst.get_parent().add_child(p)\n\tp.global_transform = inst.global_transform * Transform3D(Basis(Vector3(0, 0, 1), PI * 0.5), Vector3.ZERO)\n\tp.add_child(Node.new())\n\tvar b = load(\"@MOCKS@/mock_branch2.gd\").new(); b.interactionAlias = \"item\"; b.itemName = \"magnifying glass\"; p.add_child(b)\n\tvar m := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(0.3, 3.9, 1.7); m.mesh = bm; p.add_child(m)\n\treturn p\n"
	D.reload()
	var vd = D.new()
	root.add_child(vd); vd.set_process(false); vd.set_physics_process(false)
	vd.fx_root = Node3D.new(); root.add_child(vd.fx_root)
	vd._make_gun_label(); vd._make_hint_label(); vd._make_ring()
	vd.origin = XROrigin3D.new(); vd.xr_cam = XRCamera3D.new(); vd.origin.add_child(vd.xr_cam); root.add_child(vd.origin)
	vd.left_hand = vd._make_hand("left", Color.BLUE)
	vd.right_hand = vd._make_hand("right", Color.RED)
	vd._load_hand_resources()
	vd._rebuild_hand_visuals()
	vd.world_scale = 1.0
	vd.t_alive = 10.0
	vd.xr_cam.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 1.5, 0.0))
	var mscene := Node3D.new(); mscene.name = "mp_main"; root.add_child(mscene)
	vd.cur_scene = mscene
	var props = mk("extends Node\nvar socket_number := 2\nvar is_active := true\nvar is_holding_item_to_place := true\nvar item_manager\nvar is_stealing_item := false\n")
	mscene.add_child(props)
	vd.mp_props = props
	var mk_item = func(iname: String, box: Vector3) -> Node3D:
		var p := Node3D.new(); p.name = "item parent_" + iname; mscene.add_child(p)
		p.add_child(mk("extends Node\nvar lerpEnabled := true\n"))
		var br = mk("extends Node\nvar interactionAlias := \"item\"\nvar itemName := \"" + iname + "\"\nvar interactionAllowed := true\nvar interactionInvalid := false\nvar grid_index := 0\n")
		p.add_child(br)
		p.add_child(mk("extends Node\nfunc StopLerp():\n\tpass\n"))
		var body := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = box; body.mesh = bm; p.add_child(body)
		return p
	var hr = vd.right_hand
	hr.was_active = true
	hr.grip.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 1.0, -0.4))
	var mag: Node3D = mk_item.call("magnifier", Vector3(3.1, 0.25, 1.4))
	mag.global_position = Vector3(0.0, 1.0, -0.4)
	vd._mph_take(hr, mag, "case")
	var cp = vd.mph_copy
	var d1: bool = cp != null and not mag.visible and vd.item_name == "magnifying glass"
	hr.grip_sq = true
	vd._mph_case_tick(0.1)
	var rides: bool = cp != null and mag.global_transform.is_equal_approx(cp.global_transform * vd.mph_copy_rel.affine_inverse())
	print("D1 the magnifier from the box: held as the single-player copy ", d1, " (want true) (it is held by the name of the single-player one: ", vd.item_name, "), the game's model rides along unseen ", rides, " (want true)")
	vd._mph_end(true, "test")
	print("D2 let go: the copy is gone ", vd.mph_copy == null and (cp == null or cp.is_queued_for_deletion()), " (want true), the game's model is shown again ", mag.visible, " (want true)")
	var beer: Node3D = mk_item.call("beer", Vector3(1.0, 1.0, 1.0))
	beer.global_position = Vector3(0.0, 1.0, -0.4)
	vd._mph_take(hr, beer, "case")
	print("D3 the beer from the box: no copy ", vd.mph_copy == null, " (want true), shown ", beer.visible, " (want true), held as ", vd.item_name, " (want beer)")
	vd._mph_end(false, "test")
	quit()
