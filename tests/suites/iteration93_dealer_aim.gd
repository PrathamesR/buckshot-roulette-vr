extends SceneTree
# (iteration 93) The dealer's gun, drawn by the game, is turned about his grip so that it points at the headset.
var vb
func same(a: Transform3D, b: Transform3D) -> bool:
	return a.origin.distance_to(b.origin) < 0.001 and a.basis.y.normalized().dot(b.basis.y.normalized()) > 0.99999 and a.basis.x.normalized().dot(b.basis.x.normalized()) > 0.99999
func off_deg(head: Vector3) -> float:
	var gm: Node3D = vb.gun_main
	var piv: Vector3 = gm.global_transform * vb.GUN_MODEL_GRIP
	return rad_to_deg(gm.global_transform.basis.y.normalized().angle_to((head - piv).normalized()))
# a point 3 units from the grip, this many degrees off the barrel of the pose "raw", turned about the given axis
func near(raw: Transform3D, deg: float, axis: Vector3) -> Vector3:
	var a: Vector3 = raw.basis.y.normalized()
	var ax := a.cross(axis).normalized() if absf(a.dot(axis.normalized())) < 0.99 else raw.basis.x.normalized()
	return (raw * vb.GUN_MODEL_GRIP) + a.rotated(ax, deg_to_rad(deg)) * 3.0
func _initialize():
	vb = load("@MOD@").new()
	root.add_child(vb); vb.set_process(false); vb.set_physics_process(false)
	vb.origin = XROrigin3D.new(); vb.xr_cam = XRCamera3D.new(); vb.origin.add_child(vb.xr_cam); root.add_child(vb.origin)
	var scene := Node3D.new(); scene.name = "main"; root.add_child(scene)
	var par := Node3D.new(); par.scale = Vector3.ONE * 0.1; par.position = Vector3(-2.0, 0.5, -6.0); scene.add_child(par)
	var gm := Node3D.new(); gm.name = "shotgun main parent"; par.add_child(gm)
	var body := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(0.45, 13.0, 1.2); body.mesh = bm; gm.add_child(body)
	var col := StaticBody3D.new(); col.collision_layer = 0; body.add_child(col)
	var ap := AnimationPlayer.new(); par.add_child(ap); ap.root_node = NodePath("../shotgun main parent")
	ap.playback_process_mode = AnimationPlayer.ANIMATION_PROCESS_MANUAL
	var lib := AnimationLibrary.new()
	var grab := Animation.new(); grab.length = 0.45
	var t0 := grab.add_track(Animation.TYPE_VALUE); grab.track_set_path(t0, NodePath(".:position"))
	grab.track_insert_key(t0, 0.0, Vector3(-1.73803, -0.340836, -0.0412765)); grab.track_insert_key(t0, 0.15, Vector3(3.41823, 2.73571, -0.110181)); grab.track_insert_key(t0, 0.4, Vector3(12.012, 1.24958, -0.225022))
	var t1 := grab.add_track(Animation.TYPE_VALUE); grab.track_set_path(t1, NodePath(".:rotation"))
	grab.track_insert_key(t1, 0.0, Vector3(5.7e-06, 2.78935, 1.57029)); grab.track_insert_key(t1, 0.4, Vector3(-1.21649, 1.16937, 1.02276))
	lib.add_animation("grab shotgun_pointing enemy", grab)
	var shoot := Animation.new(); shoot.length = 0.6985
	var s0 := shoot.add_track(Animation.TYPE_VALUE); shoot.track_set_path(s0, NodePath(".:position"))
	shoot.track_insert_key(s0, 0.0, Vector3(12.012, 1.24958, -0.225022)); shoot.track_insert_key(s0, 0.6, Vector3(12.012, 2.24872, -1.78787))
	var s1 := shoot.add_track(Animation.TYPE_VALUE); shoot.track_set_path(s1, NodePath(".:rotation"))
	shoot.track_insert_key(s1, 0.0, Vector3(-1.21619, 1.16994, 1.02356)); shoot.track_insert_key(s1, 0.6, Vector3(-1.17286, 0.575959, 1.02276))
	lib.add_animation("enemy shoot player", shoot)
	var put := Animation.new(); put.length = 0.5
	var p0 := put.add_track(Animation.TYPE_VALUE); put.track_set_path(p0, NodePath(".:position"))
	put.track_insert_key(p0, 0.0, Vector3(12.012, 1.24958, -0.225022)); put.track_insert_key(p0, 0.5, Vector3(-1.7, -0.3, 0.0))
	lib.add_animation("enemy put down shotgun", put)
	var selfa := Animation.new(); selfa.length = 0.5
	var q0 := selfa.add_track(Animation.TYPE_VALUE); selfa.track_set_path(q0, NodePath(".:position"))
	selfa.track_insert_key(q0, 0.0, Vector3(12.012, 1.24958, -0.225022)); selfa.track_insert_key(q0, 0.5, Vector3(12.0, 1.3, -0.2))
	lib.add_animation("enemy shoot self", selfa)
	ap.add_animation_library("", lib)
	var sg = load("@MOCKS@/mock_sg2.gd").new(); scene.add_child(sg); sg.animator_shotgun = ap
	vb.gun_ctl = sg; vb.gun_main = gm; vb.gun_col = col; vb.gun_state = 0
	vb.xr_cam.global_position = Vector3(0.0, 2.0, 0.0)
	# the dealer grabs the gun: at the start of the animation nothing is turned yet
	ap.play("grab shotgun_pointing enemy"); ap.advance(0.1)
	var raw1: Transform3D = gm.global_transform
	vb._dealer_aim_apply(0.016)
	print("D1 early in the grab nothing is turned: ", same(gm.global_transform, raw1), " (want true), turn on=", vb.dealer_aim_on, " (want false)")
	# the grab has finished: the gun is in the dealer's hand pointing "at the player"; the head is somewhere else
	ap.advance(0.5)
	var raw2: Transform3D = gm.global_transform
	var piv0: Vector3 = raw2 * vb.GUN_MODEL_GRIP
	var head0 := near(raw2, 20.0, Vector3.UP)
	vb.xr_cam.global_position = head0
	var raw_off := off_deg(head0)
	vb._dealer_aim_apply(0.016)
	print("D2 after the grab the barrel points at the head (within 0.5 deg): ", off_deg(head0) < 0.5, " (want true); it had been off by more than 2 deg: ", raw_off > 2.0, " (want true)")
	print("D3 the dealer's grip stays where the game put it: ", (gm.global_transform * vb.GUN_MODEL_GRIP).distance_to(piv0) < 0.001, " (want true)")
	var out1: Transform3D = gm.global_transform
	for i in 12:
		vb._dealer_aim_apply(0.016)
	print("D4 many frames without a new animation step: the turn does not build up: ", same(gm.global_transform, out1), " (want true)")
	# the player moves
	var head1 := near(raw2, -35.0, Vector3.UP + Vector3.RIGHT)
	vb.xr_cam.global_position = head1
	vb._dealer_aim_apply(0.016)
	print("D5 the head moved: the barrel follows it: ", off_deg(head1) < 0.5, " (want true)")
	# the shot
	ap.play("enemy shoot player"); ap.advance(0.7)
	var raw3: Transform3D = gm.global_transform
	head1 = near(raw3, 25.0, Vector3.RIGHT)
	vb.xr_cam.global_position = head1
	vb._dealer_aim_apply(0.016)
	print("D6 shooting: the barrel points at the head: ", off_deg(head1) < 0.5, " (want true), weight ", snappedf(vb.dealer_aim_w, 0.01), " (want 1)")
	# a head right behind the dealer: the turn is limited
	vb.xr_cam.global_position = (raw3 * vb.GUN_MODEL_GRIP) - raw3.basis.y.normalized() * 3.0
	vb._dealer_aim_apply(0.016)
	print("D7 a head behind the gun: the turn is at most 80 deg: ", vb.dealer_aim_deg <= 80.01, " (want true), and it is 80: ", absf(vb.dealer_aim_deg - 80.0) < 0.01, " (want true)")
	vb.xr_cam.global_position = head1
	# he puts it down: the turn fades out and the game's own pose is left
	ap.play("enemy put down shotgun"); ap.advance(0.5)
	var raw4: Transform3D = gm.global_transform
	vb._dealer_aim_apply(0.05)
	var mid_w: float = vb.dealer_aim_w
	for i in 30:
		vb._dealer_aim_apply(0.05)
	print("D8 put down: the turn fades (", mid_w > 0.0 and mid_w < 1.0, " want true) and goes: ", vb.dealer_aim_w == 0.0, " (want true), the game's own pose again: ", same(gm.global_transform, raw4) or same(gm.global_transform, vb.dealer_aim_base), " (want true), turn on=", vb.dealer_aim_on, " (want false)")
	# the dealer shoots himself: no turn
	ap.play("enemy shoot self"); ap.advance(0.5)
	var raw5: Transform3D = gm.global_transform
	vb._dealer_aim_apply(0.05)
	print("D9 shooting himself: not turned: ", same(gm.global_transform, raw5), " (want true)")
	# the gun back on the table / in your hand: the game's pose exactly
	ap.play("grab shotgun_pointing enemy"); ap.advance(0.5)
	var raw6: Transform3D = gm.global_transform
	vb._dealer_aim_apply(0.016)
	var turned: bool = not same(gm.global_transform, raw6)
	col.collision_layer = 1
	vb._dealer_aim_apply(0.016)
	print("D10 turned while he holds it: ", turned, " (want true); on the table (collider back): the game's pose exactly: ", same(gm.global_transform, raw6), " (want true), weight ", vb.dealer_aim_w, " (want 0)")
	col.collision_layer = 0
	vb._dealer_aim_apply(0.016)
	vb.gun_state = 1
	vb._dealer_aim_apply(0.016)
	print("D11 in your hand (state 1): the game's pose exactly: ", same(gm.global_transform, raw6), " (want true), turn on=", vb.dealer_aim_on, " (want false)")
	vb.gun_state = 0
	# the helper that runs after the game's animation players
	vb._dealer_aim_ensure(); vb._dealer_aim_ensure()
	var cnt := 0
	for c in vb.get_children():
		if c.name.begins_with("VRBootDealerAim"):
			cnt += 1
	print("D12 one late helper node: ", cnt == 1, " (want true), runs after the animation players (priority > 0): ", vb.dealer_aim_node.process_priority > 0, " (want true), calls the turn: ", vb.dealer_aim_node.get("cb").is_valid(), " (want true)")
	quit()
