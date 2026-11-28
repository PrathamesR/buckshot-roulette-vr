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
	var ws := 13.2
	# ---- the doctor revives you on the bathroom floor: no walking meanwhile
	var gs := GDScript.new()
	gs.source_code = "extends Node\nvar smokerdude_revival\n"
	gs.reload()
	var intro = gs.new(); scene.add_child(intro)
	var doc := Node3D.new(); doc.name = "smoker dude revival"; scene.add_child(doc); doc.visible = false
	intro.smokerdude_revival = doc
	inter.intro = intro
	vb.beacon = MeshInstance3D.new(); root.add_child(vb.beacon)
	vb.mode = "follow"; vb.stick_walk = true; vb.needs_recenter = false; vb.pause_open = false
	vb._update_walk(0.016)
	print("W1 bathroom, no doctor: walking allowed=", vb.walk_allowed, " (want true)")
	doc.visible = true
	vb._update_walk(0.016)
	print("W2 the doctor is reviving you: walking allowed=", vb.walk_allowed, " (want false)")
	doc.visible = false
	vb._update_walk(0.016)
	print("W3 the doctor is gone: walking allowed=", vb.walk_allowed, " (want true)")
	inter.intro = null
	vb._update_walk(0.016)
	print("W4 no intro manager at all: walking allowed=", vb.walk_allowed, " (want true)")
	quit()
