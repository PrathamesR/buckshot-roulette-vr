extends SceneTree
# (iteration 125) multiplayer aim: the other players' heads are taken at their seats (not their game cameras, which the game moves toward the shooter);
# aiming at yourself picks you even with another player's camera next to your head; aiming at a player picks him.
var vb
func mk(src: String) -> Object:
	var gs := GDScript.new()
	gs.source_code = src
	gs.reload()
	return gs.new()
func user(mp: Node, sock: int, root_xf: Transform3D, cam_at: Vector3):
	var root := Node3D.new(); mp.add_child(root); root.global_transform = root_xf
	var cm = mk("extends Node\nvar cam\n")
	var c := Camera3D.new(); root.add_child(c); c.global_position = cam_at
	cm.cam = c; root.add_child(cm)
	var p = mk("extends Node\nvar socket_number := 0\nvar health_current := 4\nvar instance_root\nvar cam\n")
	p.name = "user_properties"; p.socket_number = sock; p.instance_root = root; p.cam = cm
	root.add_child(p)
	return p
func _initialize():
	vb = load("@MOD@").new()
	root.add_child(vb); vb.set_process(false); vb.set_physics_process(false)
	vb.fx_root = Node3D.new(); root.add_child(vb.fx_root)
	vb.origin = XROrigin3D.new(); vb.xr_cam = XRCamera3D.new(); vb.origin.add_child(vb.xr_cam); root.add_child(vb.origin)
	vb.right_hand = vb._make_hand("right", Color.RED)
	var rh = vb.right_hand
	vb.world_scale = 1.0
	var mp := Node3D.new(); mp.name = "mp_main"; root.add_child(mp); vb.cur_scene = mp
	# you at seat 2 (z = +1, looking at -z), socket 0 across the table (z = -1, turned 180 deg)
	var me = user(mp, 2, Transform3D(Basis.IDENTITY, Vector3(0, 0, 1)), Vector3(0, 1.2, 1))
	var across := Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, -1))
	var s0 = user(mp, 0, across, Vector3(0, 1.2, 0.95))     # his game camera glided over to look at you: right at your head
	vb.mp_props = me
	vb.t_alive = 10.0
	vb.xr_cam.global_position = Vector3(0, 1.2, 1.0)
	# aiming at yourself: the hand held out in front, the barrel back at your face
	rh.grip.global_position = Vector3(0.1, 1.1, 0.3)
	vb.gun_dir_cache = (Vector3(0, 1.2, 1.0) - Vector3(0.1, 1.1, 0.3)).normalized()
	vb.mpg_target = -9
	var got := -1
	for i in 30:
		got = vb._mpg_aim(rh, 0.02)
	print("A1 barrel at your face, socket 0's camera next to your head: you: ", got == 2 and vb.mpg_locked, " (want true) [", vb.mpg_aim_why, "]")
	# aiming at socket 0 across the table
	rh.grip.global_position = Vector3(0.1, 1.1, 0.6)
	vb.gun_dir_cache = (Vector3(0, 1.2, -1.0) - Vector3(0.1, 1.1, 0.6)).normalized()
	for i in 30:
		got = vb._mpg_aim(rh, 0.02)
	print("A2 barrel across the table at his seat: socket 0: ", got == 0, " (want true)")
	# your aim drifts a little off your head (30 deg, more than 24) after you were the target: still you
	rh.grip.global_position = Vector3(0.1, 1.1, 0.3)
	vb.gun_dir_cache = (Vector3(0, 1.2, 1.0) - Vector3(0.1, 1.1, 0.3)).normalized()
	for i in 30:
		got = vb._mpg_aim(rh, 0.02)
	var d: Vector3 = vb.gun_dir_cache
	vb.gun_dir_cache = Basis(Vector3.UP, deg_to_rad(30.0)) * d
	for i in 5:
		got = vb._mpg_aim(rh, 0.02)
	print("A3 you were the target, the barrel drifts 30 deg: still you: ", got == 2, " (want true)")
	vb.gun_dir_cache = Basis(Vector3.UP, deg_to_rad(70.0)) * d
	got = vb._mpg_aim(rh, 0.02)
	print("A4 70 deg off: no longer you: ", got != 2, " (want true)")
	quit()
