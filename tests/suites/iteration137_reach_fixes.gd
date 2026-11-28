extends SceneTree
# (iteration 137) wider two-hand reaches, the hand points only close to a button, the cigarette's size back in the pack, the adrenaline return
func _initialize():
	var vb = load("@MOD@").new()
	root.add_child(vb); vb.set_process(false); vb.set_physics_process(false)
	print("A1 inverter dial reach / cap reach / stab reach m: ", vb.INV_GRAB_M, " ", vb.ADR_CAP_GRAB_M, " ", vb.ADR_NEAR_M, " (want 0.12 0.12 0.14)")
	vb.origin = XROrigin3D.new(); root.add_child(vb.origin)
	vb.fx_root = Node3D.new(); root.add_child(vb.fx_root)
	var h = vb._make_hand("right", Color.RED)
	h.pose = "relaxed"
	print("A2 the hand starts pointing at m: ", vb._poke_point_m(h), " (want 0.08; the frame still from ", vb.POKE_NEAR_M, ")")
	h.pose = "point_soft"
	print("A3 and keeps pointing until m: ", snappedf(vb._poke_point_m(h), 0.001), " (want 0.12)")
	var pack := Node3D.new(); root.add_child(pack)
	var lid := Node3D.new(); lid.name = "cigarette box_lid"; pack.add_child(lid)
	var cg := Node3D.new(); cg.name = "cigarette box_cigarette"; cg.position = Vector3(0, 0, -0.756); pack.add_child(cg)
	print("C1 pack found: ", vb._cig_pack_ready(pack), " (want true)")
	cg.scale = Vector3(1.17, 1.17, 1.17)              # what holding it in the other hand left behind
	vb.cig_pk_state = 1; vb.cig_pk_anim = 1.0
	vb._cig_pack_anim(0.016)
	print("C2 put back into the open pack: its own size: ", cg.scale.is_equal_approx(Vector3.ONE), " (want true)")
	cg.scale = Vector3(1.17, 1.17, 1.17)
	vb._cig_pack_reset()
	print("C3 the pack put down: the cigarette inside at its own size: ", cg.scale.is_equal_approx(Vector3.ONE), " ", cg.position.is_equal_approx(Vector3(0, 0, -0.756)), " (want true true)")
	quit()
