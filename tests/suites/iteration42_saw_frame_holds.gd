extends SceneTree
const M = preload("@MOCKS@/mocks22.gd")
var vb
var inter
func mk_box_branch(parent: Node, alias: String, size: Vector3) -> Node:
	var b = load("@MOCKS@/mock_branch2.gd").new()
	b.interactionAlias = alias
	parent.add_child(b)
	var bd := StaticBody3D.new(); var cs := CollisionShape3D.new(); var bx := BoxShape3D.new()
	bx.size = size; cs.shape = bx; bd.add_child(cs); parent.add_child(bd)
	return b
func mk_item(spawn: Node3D, nm: String, pos: Vector3, msize: Vector3, moff: Vector3):
	var par := MeshInstance3D.new(); spawn.add_child(par); par.position = pos
	var ind = load("@MOCKS@/mock_ind29.gd").new(); par.add_child(ind)
	var b = mk_box_branch(par, "item", Vector3(1.0, 1.0, 1.0))
	b.itemName = nm
	var vis := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = msize; vis.mesh = bm; vis.position = moff; par.add_child(vis)
	return [par, b]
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
	var scene := Node3D.new(); scene.name = "main"; root.add_child(scene)
	vb.cur_scene = scene
	inter = load("@MOCKS@/mock_inter23.gd").new(); scene.add_child(inter); vb.interaction = inter
	vb.regime_big = true; vb.world_scale = 13.2; vb.mode = "table"; vb.walk_to_table = false
	vb.grip_size_match = false      # (75) the mock items are not the game's real sizes: no size match to the single-player box
	var ws := 13.2
	# ---- Q: the frame of a long thin thing lies the way the thing lies (not a big world-aligned square)
	var spawn := Node3D.new(); scene.add_child(spawn)
	var saw = mk_item(spawn, "handsaw", Vector3(5.0, 0.0, -4), Vector3(5.2, 0.4, 1.1), Vector3(0.5, 0, 0))
	(saw[0] as Node3D).rotation = Vector3(0, deg_to_rad(40.0), 0)
	var q: Dictionary = vb._titem_quad(saw[1], AABB(Vector3(3, -1, -6), Vector3(4, 1.2, 4)))
	var ang: float = rad_to_deg(acos(clampf(absf((q["r"] as Vector3).dot((saw[0] as Node3D).global_transform.basis.x.normalized())), 0.0, 1.0)))
	print("Q1 saw at 40 deg: frame half sizes ", snappedf(q["hw"], 0.01), " x ", snappedf(q["hh"], 0.01), " (want 2.6 x 0.55: the saw's own outline) long side along the saw: off by ", snappedf(ang, 0.1), " deg (want 0)")
	var mid: Vector3 = (saw[0] as Node3D).global_transform * Vector3(0.5, 0, 0)
	print("Q2 frame middle on the saw's middle: ", Vector2(q["c"].x - mid.x, q["c"].z - mid.z).length() < 0.001, " (want true)")
	vb.br_verts.clear()
	vb._add_bracket_quad(q, Vector3(0, 2, 0), Color.WHITE)
	var far := 0.0
	for v in vb.br_verts:
		far = maxf(far, absf((v - q["c"]).dot(q["r"])))
	print("Q3 drawn frame: verts=", vb.br_verts.size(), " reaches ", snappedf(far - float(q["hw"]), 0.01), " past the saw's end (want under 0.15; the old frame added 0.3 and was not turned)")
	var beer = mk_item(spawn, "beer", Vector3(2.5, 0.0, -4), Vector3(1.45, 2.65, 1.49), Vector3(0, 1.3, 0))
	print("Q4 other items keep the plain frame: ", vb._titem_quad(beer[1], AABB(Vector3(2, 0, -5), Vector3(1, 1, 1))).is_empty(), " (want true)")
	# ---- H: how the saw and the medicine sit in the fist
	var rh = vb.right_hand
	rh.grip.global_transform = Transform3D(Basis.IDENTITY, Vector3(0, 1, 0))
	vb.item_hand = rh
	(saw[0] as Node3D).rotation = Vector3.ZERO
	vb._item_hold_begin(saw[0], "handsaw")
	var hx: Transform3D = vb._item_hold_xf(rh)
	var fwd: Vector3 = (hx.basis * Vector3(-1, 0, 0)).normalized()
	var back: Vector3 = (hx.basis * Vector3(0, 0, 1)).normalized()
	print("H1 saw: the handle's blade end points ", fwd.snapped(Vector3.ONE * 0.01), " (want (0, 0.57, -0.82): forward and up, through the fist at a slant) its back ", back.snapped(Vector3.ONE * 0.01), " (want (0, 0.82, 0.57): up, teeth down)")
	var med = mk_item(spawn, "expired medicine", Vector3(-2.5, 0.0, -4), Vector3(2.84, 0.43, 1.93), Vector3(0, 0, 0))
	vb._item_hold_begin(med[0], "expired medicine")
	hx = vb._item_hold_xf(rh)
	var endp: Vector3 = (hx * Vector3(1.42, 0, 0) - rh.grip.global_position) / ws
	var frontp: Vector3 = (hx * Vector3(-1.42, 0, 0) - rh.grip.global_position) / ws
	print("H2 medicine: its back end is ", snappedf((endp.z - vb.ITEM_FIST_HOLE.z) * 100.0, 0.1), " cm behind the fist's middle (iteration 74: the fitted grip lays the box flat in the hand, its back end at the base of the palm: want 8 to 11), its front end ", snappedf(-frontp.z * 100.0, 0.1), " cm ahead of the grip; sideways shift ", snappedf((endp.x - vb.ITEM_FIST_HOLE.x) * 1000.0, 0.1), " mm (want -5)")
	vb.item_hand = vb.left_hand
	vb.left_hand.grip.global_transform = Transform3D(Basis.IDENTITY, Vector3(0, 1, 0))
	vb._item_hold_begin(med[0], "expired medicine")
	hx = vb._item_hold_xf(vb.left_hand)
	print("H3 left hand: sideways shift ", snappedf((((hx * Vector3(1.42, 0, 0) - vb.left_hand.grip.global_position) / ws).x + vb.ITEM_FIST_HOLE.x) * 1000.0, 0.1), " mm (want 5: the mirror image of the right hand's -5, from the fist's middle)")
	print("H4 inverter in the hand: ", vb.INV_HOLD_K, " of its table size (want 0.9)")
	quit()
