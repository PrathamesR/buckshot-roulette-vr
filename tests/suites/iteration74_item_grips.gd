extends SceneTree
# (iteration 74) the dirty skin and its tone button, the fist (Grip) shape, and the grip fitted to each item: which hand shape and
# shift an item gets by its size (ITEM_GRIP, _item_grip_pick), and that the hand takes that shape while it holds the item.
var vb
func _initialize():
	vb = load("@MOD@").new()
	root.add_child(vb); vb.set_process(false); vb.set_physics_process(false)
	vb.fx_root = Node3D.new(); root.add_child(vb.fx_root)
	vb.origin = XROrigin3D.new(); root.add_child(vb.origin)
	vb.left_hand = vb._make_hand("left", Color.BLUE)
	vb.right_hand = vb._make_hand("right", Color.RED)
	vb._load_hand_resources()
	vb._rebuild_hand_visuals()
	# G1: the hand look button goes dark -> normal -> light -> flat -> dark
	vb.hand_lit = true
	vb.hand_tone = 0
	var seq := []
	for i in 4:
		vb._hand_look_next()
		seq.append(("flat" if not vb.hand_lit else str(vb.hand_tone)))
	print("G1 hand look cycle from dark: ", seq, " (want [1, 2, flat, 0])")
	# G2: the tone reaches the lit skin material
	vb.hand_lit = true
	vb.hand_tone = 2
	var mat = vb._make_hand_material()
	print("G2 lit skin gain for the light tone: ", snappedf(float(mat.get_shader_parameter("lit_gain")), 0.01), " (want ", snappedf(float(vb.HAND_TONES[2]), 0.01), ") shader has dirt: ", mat.shader.code.contains("hand_dirty"), " (want true)")
	# G3: every item grip names a hand shape that exists
	var all_ok := true
	var names := []
	for k in vb.ITEM_GRIP:
		var g: Array = vb.ITEM_GRIP[k]
		var sh := str(g[1])
		if not (sh == "fist" or vb.pose_meshes.has("R_" + sh)):
			all_ok = false
			names.append(str(k) + ":" + sh)
	print("G3 item grips (", vb.ITEM_GRIP.size(), ") use hand shapes that exist: ", all_ok, " (want true) ", names)
	# G4: (75) one grip per item whatever its size: the shape and shift are the same, the size factor takes it to the single-player size
	var picks := []
	for k in vb.ITEM_GRIP:
		var g: Array = vb.ITEM_GRIP[k]
		var ref: Vector3 = g[0]
		var big: Array = vb._item_grip_pick(k, ref)
		var small: Array = vb._item_grip_pick(k, ref * 0.8)
		picks.append(str(k) + " " + str(big[0] == g[1] and big[1] == g[2] and big[2] == 1.0) + " " + str(small[0] == g[1] and small[1] == g[2]) + " " + str(snappedf(float(small[2]), 0.01)))
	print("G4 one grip at any size (factor 1 at the single-player size, 1.25 at 0.8 of it): ", picks, " (want true true 1.25 each)")
	print("G5 an item with no fitted grip gets none: ", vb._item_grip_pick("indicator remote", Vector3(0.05, 0.05, 0.05)).is_empty(), " (want true)")
	# G6: the hand holding the item takes the item's shape; the other hand the plain fist
	var rh = vb.right_hand
	var lh = vb.left_hand
	var first: String = str(vb.ITEM_GRIP.keys()[0])
	var pick: Array = vb._item_grip_pick(first, vb.ITEM_GRIP[first][0])
	vb.item_hand = rh
	vb.item_fist = str(pick[0])
	rh.holding = true
	lh.holding = true
	print("G6 the item hand's shape: ", vb._choose_pose(rh) == str(pick[0]), " (want true), the other hand: ", vb._choose_pose(lh), " (want fist)")
	rh.holding = false
	lh.holding = false
	vb.item_hand = null
	quit()
