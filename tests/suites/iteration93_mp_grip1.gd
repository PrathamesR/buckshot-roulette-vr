extends SceneTree
# (iteration 93) Multiplayer: the grip in the middle of the barrel (spot 1) lies at the pump. In single player a squeeze at the pump is left to the pump (the
# rack); the multiplayer gun has no hand-worked pump, so there the hand takes the grip.
var vb
func _initialize():
	vb = load("@MOD@").new()
	root.add_child(vb); vb.set_process(false); vb.set_physics_process(false)
	vb.fx_root = Node3D.new(); root.add_child(vb.fx_root)
	vb.origin = XROrigin3D.new(); vb.xr_cam = XRCamera3D.new(); vb.origin.add_child(vb.xr_cam); root.add_child(vb.origin)
	vb.left_hand = vb._make_hand("left", Color.BLUE)
	vb.right_hand = vb._make_hand("right", Color.RED)
	var scene := Node3D.new(); scene.name = "main"; root.add_child(scene); vb.cur_scene = scene
	vb.world_scale = 13.2
	var gm := Node3D.new(); gm.name = "shotgun main parent"; scene.add_child(gm)
	var pump := MeshInstance3D.new(); pump.name = "shotgun-forearm_003"; var pm := BoxMesh.new(); pm.size = Vector3(0.6, 2.0, 0.6); pump.mesh = pm; gm.add_child(pump)
	vb.gun_main = gm
	var prop := Node3D.new(); root.add_child(prop)
	var clone := MeshInstance3D.new(); clone.mesh = pm; prop.add_child(clone); clone.position = Vector3(0, 0, -3.0)
	vb.gun_pairs = [[pump, clone]]
	vb.gun_prop = prop
	var lh = vb.left_hand
	lh.grip.global_transform = Transform3D(Basis.IDENTITY, Vector3(0, 0, -3.0 + 0.05 * 13.2))      # the reach point (5 cm ahead of the grip, along -z... ) lies on the pump
	var sp: bool = vb._gun_sup_near_pump(lh)
	print("G1 single player, a hand at the pump: left to the pump ", sp, " (want true)")
	scene.name = "mp_main"
	print("G2 in a multiplayer match: the hand may take the grip there: near-pump ", vb._gun_sup_near_pump(lh), " (want false)")
	quit()
