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
	# ---- K: the name machine's ENTER key has a big box next to the E key: the key whose middle is nearer wins
	var row := Node3D.new(); scene.add_child(row)
	var e_par := Node3D.new(); row.add_child(e_par)
	var ke = mk_box_branch(e_par, "signature machine button", Vector3(2, 2, 2))
	var n_par := Node3D.new(); row.add_child(n_par); n_par.position = Vector3(3.5, 0, 0)
	var kn = mk_box_branch(n_par, "signature machine button", Vector3(6, 2, 6))
	var tip := Vector3(0.6, 0, 0)                      # on the E key, inside ENTER's big box too
	var re: float = vb._poke_rank(ke, tip, vb._tip_distance(ke, tip), ws)
	var rn: float = vb._poke_rank(kn, tip, vb._tip_distance(kn, tip), ws)
	print("K1 finger on E (also inside ENTER's box): E wins=", re < rn, " (want true; before, both were 0 and the first in the list won)")
	tip = Vector3(4.0, 0, 0)
	re = vb._poke_rank(ke, tip, vb._tip_distance(ke, tip), ws)
	rn = vb._poke_rank(kn, tip, vb._tip_distance(kn, tip), ws)
	print("K2 finger on ENTER: ENTER wins=", rn < re, " (want true)")
	# ---- P: the double-or-nothing buttons are pressed by a fingertip
	var dpar := Node3D.new(); scene.add_child(dpar)
	var dy = mk_box_branch(dpar, "double yes", Vector3(1, 1, 1))
	vb.nm_locked = true
	print("P1 double yes is a fingertip button: ", vb._is_finger(dy), " (want true) and not switched off with the name machine: ", not vb._nm_dead(dy), " (want true)")
	# ---- I: the inverter's dial turns with the hand, also when it is held mirrored
	for sx in [1.0, -1.0]:
		var ipar := Node3D.new(); scene.add_child(ipar)
		ipar.transform = Transform3D(Basis.from_scale(Vector3(sx, 1, 1)) * Basis(Vector3.RIGHT, 0.3), Vector3(0, 1, -3))
		var dial := MeshInstance3D.new(); dial.name = "inverter dial"; dial.mesh = BoxMesh.new(); ipar.add_child(dial)
		vb.inv_dial = null
		vb._inv_ready(ipar)
		var axis: Vector3 = (ipar.global_transform.basis * Vector3.UP).normalized()
		var x0: Vector3 = dial.global_transform.basis.x.normalized()
		vb.inv_angle = 0.5
		vb._inv_apply()
		var x1: Vector3 = dial.global_transform.basis.x.normalized()
		var p0: Vector3 = (x0 - axis * x0.dot(axis)).normalized()
		var p1: Vector3 = (x1 - axis * x1.dot(axis)).normalized()
		print("I1 parent ", "mirrored" if sx < 0.0 else "normal  ", ": the hand turned +0.5 rad, the dial turned ", snappedf(p0.signed_angle_to(p1, axis), 0.01), " rad (want 0.5)")
	# ---- H: hand shapes
	print("H1 cigarette hand shape: ", vb.POSES.has("cig"), " (want true)")
	print("H2 adrenaline: pulse ", vb.ADR_HIT_S, " s, stealing opens ", vb.ADR_STEAL_S, " s after the jab (want 0.5 / 0.5), glide ", vb.ADR_GLIDE_S, " s")
	print("H3 ready line: iteration number set: ", vb.VR_ITERATION >= 43, " (want true)")
	quit()
