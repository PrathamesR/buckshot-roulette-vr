extends SceneTree
# (iteration 85) The saw cuts with its teeth: the game's blade mesh has the saw-tooth edge on its +z side, so the blade has to come down on the
# barrel with its +z edge, and a blade with the smooth edge down does not catch.
var vb

func _case(down_is_teeth: bool) -> float:
	var scene: Node3D = vb.cur_scene
	for c in scene.get_children():
		scene.remove_child(c)
		c.free()
	vb.saw_eng = 0.0
	vb.saw_n = Vector3.ZERO
	vb.saw_lag_ok = false
	vb.saw_blade = null
	var gun := Node3D.new(); gun.name = "gun"; scene.add_child(gun)
	var seg := MeshInstance3D.new(); seg.name = "shotgun cut segment"
	var sm := BoxMesh.new(); sm.size = Vector3(0.03, 0.2, 0.03); seg.mesh = sm
	gun.add_child(seg); seg.position = Vector3(0.0, -0.1, 0.0)
	vb.gun_main = gun
	var par := Node3D.new(); par.name = "handsaw"; scene.add_child(par)
	var blade := MeshInstance3D.new(); blade.name = "handsaw blade"
	var bm := BoxMesh.new(); bm.size = Vector3(0.5, 0.01, 0.1); blade.mesh = bm
	par.add_child(blade)
	# the blade lies along x next to the barrel (the barrel stands along y), its +z edge (the teeth) toward the barrel or away from it
	var bz := Basis(Vector3.UP, PI) if down_is_teeth else Basis.IDENTITY
	blade.global_transform = Transform3D(bz, Vector3(0.0, 0.0, 0.075))
	var rh = vb.right_hand
	vb._saw_blade_ready(par)
	var worst := 0.0
	for i in 12:
		vb._saw_stick(rh, par, seg, 0.02, true)
		worst = maxf(worst, vb.saw_eng)
	return worst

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
	vb.world_scale = 1.0
	vb.xr_cam.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 1.5, 0.0))
	var lh = vb.left_hand
	var rh = vb.right_hand
	lh.was_active = true
	rh.was_active = true
	rh.grip.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.3, 1.2, -0.3))
	lh.grip.global_transform = Transform3D(Basis.IDENTITY, Vector3(-0.3, 1.2, -0.3))
	vb.grip_size_match = true
	var scene := Node3D.new(); scene.name = "main"; root.add_child(scene)
	vb.cur_scene = scene
	var bait := Node3D.new(); bait.name = "VRBootBeacon"; vb.fx_root.add_child(bait)
	vb.blackout = MeshInstance3D.new(); vb.fx_root.add_child(vb.blackout)
	vb.vignette = MeshInstance3D.new(); vb.fx_root.add_child(vb.vignette)
	var teeth_in := _case(true)
	var smooth_in := _case(false)
	print("W1 the blade with its teeth toward the barrel catches: ", teeth_in > 0.9, " (want true)")
	print("W2 the blade with its smooth edge toward the barrel does not: ", smooth_in < 0.01, " (want true)")
	quit()
