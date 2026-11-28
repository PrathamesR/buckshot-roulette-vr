extends SceneTree
# (iteration 90) Every change of the world size (the two-grip gesture, the pause menu's steps and sliders, the reset) ends with a re-seat: the head is
# put exactly on the seat for the new size, outside the pause menu you also face the table, inside it only your place is put right.
var vb
func _facing() -> float:
	return vb._heading_of_vec(-vb.xr_cam.global_transform.basis.z, 99.0)
func _initialize():
	vb = load("@MOD@").new()
	root.add_child(vb); vb.set_process(false); vb.set_physics_process(false)
	vb.fx_root = Node3D.new(); root.add_child(vb.fx_root)
	vb.origin = XROrigin3D.new(); vb.xr_cam = XRCamera3D.new(); vb.origin.add_child(vb.xr_cam); root.add_child(vb.origin)
	vb.dot = MeshInstance3D.new(); vb.blackout = MeshInstance3D.new(); vb.vignette = MeshInstance3D.new()
	root.add_child(vb.dot); root.add_child(vb.blackout); root.add_child(vb.vignette)
	vb.left_hand = vb._make_hand("left", Color.BLUE)
	vb.right_hand = vb._make_hand("right", Color.RED)
	var scene := Node3D.new(); scene.name = "main"; root.add_child(scene)
	vb.cur_scene = scene
	vb.regime_big = true
	vb.world_scale = 13.2
	vb.mode = "table"
	vb.walk_to_table = false
	vb.anchor_pos = Vector3(2.0, 0.0, -3.0)
	vb.anchor_yaw = 0.7
	vb.seat = Vector3(0.0, 1.2, 0.3)
	vb.needs_recenter = false
	vb.t_alive = 10.0
	# you sit off the seat and look 30 degrees to the side
	vb.xr_cam.position = Vector3(0.3, 1.6, -0.2)
	vb.xr_cam.rotation = Vector3(0.0, deg_to_rad(30.0), 0.0)
	var seat_pos: Vector3 = vb.anchor_pos + Basis(Vector3.UP, vb.anchor_yaw) * vb.seat
	# the pause menu's step
	vb._size_nudge(-vb.SIZE_STEP, 0.0)
	print("Z1 a step of the size asks for a re-seat: ", vb.needs_recenter, " (want true), it will turn you to face the table: ", not vb.recenter_keep_yaw, " (want true)")
	vb._reseat_update()
	print("Z2 not before the size has settled: still pending ", vb.needs_recenter, " (want true)")
	vb.t_alive += 0.2
	vb._reseat_update()
	var d: float = vb.xr_cam.global_position.distance_to(seat_pos)
	print("Z3 settled: re-seated ", not vb.needs_recenter, " (want true), the head is on the seat (", snappedf(d, 0.001), " off), facing the table: ", absf(wrapf(_facing() - vb.anchor_yaw, -PI, PI)) < 0.01, " (want true)")
	# in the pause menu: your place only, the way you face stays
	vb.xr_cam.rotation = Vector3(0.0, deg_to_rad(-20.0), 0.0)
	vb.xr_cam.position = Vector3(-0.2, 1.5, 0.1)
	var yaw0: float = vb.origin.rotation.y
	vb.pause_open = true
	vb._size_recenter()
	vb.pause_open = false
	print("Z4 from the pause menu: pending ", vb.needs_recenter, " (want true), keeps your facing ", vb.recenter_keep_yaw, " (want true)")
	vb.t_alive += 0.2
	vb._reseat_update()
	print("Z5 the head is on the seat (", snappedf(vb.xr_cam.global_position.distance_to(seat_pos), 0.001), " off), the rig did not turn: ", absf(vb.origin.rotation.y - yaw0) < 0.0001, " (want true)")
	# a plain re-seat that is already pending is not made weaker by a size change from the menu
	vb._request_recenter()
	vb.pause_open = true
	vb._size_recenter()
	vb.pause_open = false
	print("Z6 a pending full re-seat stays full: ", not vb.recenter_keep_yaw, " (want true)")
	vb.t_alive += 0.2
	vb._reseat_update()
	print("Z7 after it the flag is clear: ", not vb.recenter_keep_yaw, " (want true), nothing pending ", not vb.needs_recenter, " (want true)")
	# looking straight down gives no facing to take: the rig does not spin
	vb.xr_cam.rotation = Vector3(deg_to_rad(-89.5), deg_to_rad(80.0), 0.0)
	vb.xr_cam.position = Vector3(0.1, 1.5, 0.1)
	var yaw1: float = vb.origin.rotation.y
	vb._place_origin(false)
	print("Z8 looking straight down: the rig keeps its turn ", absf(vb.origin.rotation.y - yaw1) < 0.0001, " (want true)")
	# the two-grip gesture ends
	vb.xr_cam.rotation = Vector3(0.0, deg_to_rad(15.0), 0.0)
	vb.size_active = true
	vb.size_s0 = vb.world_scale
	vb.size_y0 = vb.seat.y
	vb.size_s = vb.world_scale
	vb.size_y = vb.seat.y
	vb._size_apply(vb.world_scale * 0.8, vb.seat.y)
	vb._size_end()
	print("Z9 the gesture's end asks for a re-seat: ", vb.needs_recenter, " (want true), facing the table afterwards: ", not vb.recenter_keep_yaw, " (want true), the gesture is over: ", not vb.size_active, " (want true)")
	vb.t_alive += 0.2
	vb._reseat_update()
	print("Z10 re-seated, facing the table: ", absf(wrapf(_facing() - vb.anchor_yaw, -PI, PI)) < 0.01, " (want true)")
	# the reset
	vb._size_reset()
	print("Z11 the reset asks for a re-seat: ", vb.needs_recenter, " (want true)")
	# the door kick: a re-seat keeps you where you stand (the old rule still holds)
	vb.t_alive += 0.2
	vb._reseat_update()
	vb.kick_on = true
	vb.mode = "lobby"
	vb.walk_off = Vector3.ZERO
	vb.xr_cam.global_position = Vector3(8.0, 1.5, 4.0)
	vb._request_recenter()
	vb.t_alive += 0.2
	vb._reseat_update()
	print("Z12 during the door kick the re-seat keeps you where you stand: ", vb.xr_cam.global_position.distance_to(Vector3(8.0, 1.5, 4.0)) < 0.05, " (want true)")
	quit()
