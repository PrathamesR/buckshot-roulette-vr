extends SceneTree
# (iterations 93, 94, rebuilt in 108) The hand room: two glowing hands float in front of you, you put each controller into its hand (like a glove) and hold still;
# where the hand is, seen from the controller, becomes the hand's correction (sideways, up, forward). The room is a world of its own for the headset.
var vb
func _initialize():
	vb = load("@MOD@").new()
	vb.hand_cfg_glove = true          # (134) these tests are about the glove matching
	root.add_child(vb); vb.set_process(false); vb.set_physics_process(false)
	vb.fx_root = Node3D.new(); root.add_child(vb.fx_root)
	vb._make_gun_label(); vb._make_hint_label(); vb._make_ring()
	vb.origin = XROrigin3D.new(); vb.xr_cam = XRCamera3D.new(); vb.origin.add_child(vb.xr_cam); root.add_child(vb.origin)
	vb.left_hand = vb._make_hand("left", Color.BLUE)
	vb.right_hand = vb._make_hand("right", Color.RED)
	vb._make_dot()
	vb._make_pause()
	vb._load_hand_resources()
	vb._rebuild_hand_visuals()
	var ws := 2.0
	vb.world_scale = ws
	vb.seat = vb._def_seat()
	vb.xr_cam.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 1.5, 0.0))
	var lh = vb.left_hand
	var rh = vb.right_hand
	lh.was_active = true; rh.was_active = true
	var scene := Node3D.new(); scene.name = "main"; root.add_child(scene); vb.cur_scene = scene
	var vp := SubViewport.new(); root.add_child(vp); vb.xr_vp = vp
	DirAccess.remove_absolute(vb.SETTINGS_PATH)
	var marker := Node3D.new(); vb.fx_root.add_child(marker)             # some effect that is on screen
	# the controllers: the hand's grip point is at 'want' mm (right-hand frame: sideways, up, forward) from the controller
	var put = func(mm: Vector3, jitter := Vector3.ZERO):
		for h in [lh, rh]:
			var sgn := -1.0 if h.side == "left" else 1.0
			var off: Vector3 = mm - Vector3(0.0, 0.0, vb.HAND_BASE_BACK_MM) + jitter
			var v := Vector3(off.x * sgn, off.y, -off.z) * 0.001           # goal seen from the controller (real metres)
			h.grip.global_transform = Transform3D(Basis.IDENTITY, vb._hand_goal(h.side).origin - v * ws)
	var run = func(n: int):
		for i in n:
			vb._hand_cfg_tick(0.016)
	var gl: Transform3D = vb._hand_goal("left")
	var gr: Transform3D = vb._hand_goal("right")
	var rel: Vector3 = (gr.origin - Vector3(0.0, 1.5, 0.0)) / ws
	print("R1 the glowing hands: right one ", rel.snapped(Vector3.ONE * 0.001), " m from the eyes (want (0.19, -0.32, -0.42)), left one mirrored ", is_equal_approx(gl.origin.x, -gr.origin.x) and is_equal_approx(gl.origin.y, gr.origin.y) and is_equal_approx(gl.origin.z, gr.origin.z), " (want true), upright ", is_equal_approx(gr.basis.y.y, 1.0), " (want true)")
	vb.xr_cam.global_transform = Transform3D(Basis(Vector3.UP, deg_to_rad(90.0)) * Basis(Vector3.RIGHT, deg_to_rad(-40.0)), Vector3(0.0, 1.5, 0.0))
	var gt: Transform3D = vb._hand_goal("right")
	print("R2 the head turned 90 degrees and tilted down: the hands stay level, ahead of the face: forward ", (gt.origin - Vector3(0.0, 1.5, 0.0)).normalized().snapped(Vector3.ONE * 0.01), " horizontal part towards -x (want x < 0): ", (gt.origin.x < 0.0), ", still upright ", is_equal_approx(gt.basis.y.y, 1.0), " (want true)")
	vb.xr_cam.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 1.5, 0.0))
	# the match
	put.call(Vector3(10.0, -20.0, 30.0))
	var ml: Dictionary = vb._hand_match(lh)
	var mr: Dictionary = vb._hand_match(rh)
	print("R3 the numbers come out as put in: right ", (mr["mm"] as Vector3).snapped(Vector3.ONE * 0.1), " left ", (ml["mm"] as Vector3).snapped(Vector3.ONE * 0.1), " (want (10, -20, 30) for both), at their hands ", ml["ok"], " ", mr["ok"], " (want true true)")
	# a tilted controller: the hand is still found in the controller's own frame
	rh.grip.global_transform = Transform3D(Basis(Vector3.UP, deg_to_rad(20.0)), vb._hand_goal("right").origin) * Transform3D(Basis.IDENTITY, Vector3(0.012, -0.03, 0.02) * ws * -1.0)
	var mt: Dictionary = vb._hand_match(rh)
	var vexp: Vector3 = (rh.grip.global_transform.basis.orthonormalized().inverse() * (vb._hand_goal("right").origin - rh.grip.global_position)) / ws
	print("R4 a controller turned 20 degrees: the move is measured in its own frame: ", (mt["mm"] as Vector3).snapped(Vector3.ONE * 0.1), " (want ", (Vector3(vexp.x, vexp.y, -vexp.z) * 1000.0 + Vector3(0.0, 0.0, 20.0)).snapped(Vector3.ONE * 0.1), ")")
	put.call(Vector3(10.0, -20.0, 30.0))
	rh.grip.global_position += Vector3(0.5, 0.0, 0.0) * ws
	print("R5 one controller 50 cm from its hand: at the hand ", vb._hand_match(rh)["ok"], " (want false); the other ", vb._hand_match(lh)["ok"], " (want true)")
	rh.was_active = false
	print("R6 a controller not tracked: at the hand ", vb._hand_match(rh)["ok"], " (want false)")
	rh.was_active = true
	# the hand's own correction is taken out again: the raw pose is measured, so a second set-up does not pile on the first
	put.call(Vector3(10.0, -20.0, 30.0))
	var raw: Transform3D = rh.grip.transform
	vb.hand_off = Vector3(5.0, 5.0, 5.0)
	vb.hand_off_raw["right"] = raw
	var moved := Transform3D(raw.basis, raw.origin + Vector3(0.01, 0.02, 0.03))
	rh.grip.transform = moved
	vb.hand_off_out["right"] = moved
	var mm_back: Vector3 = vb._hand_match(rh)["mm"]
	vb.hand_off_raw.clear(); vb.hand_off_out.clear()
	print("R7 the hand correction already applied is undone before measuring: ", mm_back.snapped(Vector3.ONE * 0.1), " (want (10, -20, 30))")
	# the room
	vb.hand_off = Vector3(3.0, 4.0, 9.0)
	var w1 := World3D.new()
	vp.world_3d = w1
	vb._pause_open()
	vb._hand_cfg_start()
	print("R8 started: step ", vb.hand_cfg_step, " (want -1), the headset has a world of its own ", vp.world_3d != w1 and vp.world_3d == vb.hand_cfg_world, " (want true), the effect on screen is hidden ", not marker.visible, " (want true), two marks ", vb.hand_cfg_balls.size(), " (want 2), two glowing hands ", vb.hand_cfg_ghosts.size(), " (want 2), ghosts carry a hand mesh ", vb.hand_cfg_ghosts[0].get_child_count() > 0, " (want true)")
	put.call(Vector3(10.0, -20.0, 30.0), Vector3(0.0, 0.0, 0.0))
	rh.grip.global_position += Vector3(0.5, 0.0, 0.0) * ws
	run.call(200)
	print("R9 one controller out of its hand for 3 s: still step ", vb.hand_cfg_step, " (want -1), the left mark is lit ", ((vb.hand_cfg_balls[0].material_override as StandardMaterial3D).albedo_color == vb.UI_LIME), " (want true), the right mark is grey ", ((vb.hand_cfg_balls[1].material_override as StandardMaterial3D).albedo_color == Color(0.45, 0.45, 0.45)), " (want true), the note asks for both controllers ", vb.hint_label.text.contains("INTO ITS BLUE HAND"), " (want true), the offset as before ", vb.hand_off, " (want (3, 4, 9))")
	put.call(Vector3(10.0, -20.0, 30.0))
	run.call(40)
	print("R10 both in their hands for 0.6 s: still step ", vb.hand_cfg_step, " (want -1), the note says hold still ", vb.hint_label.text.contains("HOLD STILL"), " (want true)")
	# moving about while in the hands does not count
	for i in 300:
		put.call(Vector3(10.0, -20.0, 30.0), Vector3(0.0, 0.0, 60.0 if (i / 10) % 2 == 0 else -60.0))
		vb._hand_cfg_tick(0.016)
	print("R11 swinging the controllers back and forth for 5 s: still step ", vb.hand_cfg_step, " (want -1)")
	put.call(Vector3(10.0, -20.0, 30.0))
	run.call(100)
	print("R12 kept still for 1.6 s: step ", vb.hand_cfg_step, " (want 2, the result), the hand correction ", vb.hand_off.snapped(Vector3.ONE * 0.1), " (want (10, -20, 30)), the note ", vb.hint_label.text.replace("\n", " / "))
	run.call(60)
	print("R13 the result has been up for 1 s: still in the room: on ", vb.hand_cfg_on, " (want true)")
	run.call(80)
	var cfg := ConfigFile.new()
	var ok := cfg.load(vb.SETTINGS_PATH) == OK
	print("R14 the result has been up for 2 s: the room closed and saved: on ", vb.hand_cfg_on, " (want false), the file keeps all three numbers ", ok and is_equal_approx(float(cfg.get_value("vr", "hand_match_x", 99.0)), 10.0) and is_equal_approx(float(cfg.get_value("vr", "hand_match_y", 99.0)), -20.0) and is_equal_approx(float(cfg.get_value("vr", "hand_off_z", 99.0)), 30.0), " (want true), the menu is back ", vb.pause_quad.visible, " (want true)")
	print("R15 the world and the screen are back: ", vp.world_3d == w1, " (want true), effect shown again ", marker.visible, " (want true), room gone ", vb.hand_cfg_room == null, " (want true)")
	# A / X takes it at once
	vb.hand_off = Vector3.ZERO
	vb._hand_cfg_start()
	put.call(Vector3(-15.0, 25.0, -10.0))
	vb.hand_cfg_fake = {"left": {"ax": true}}
	vb._hand_cfg_tick(0.016)
	print("R16 A / X with both controllers in their hands takes it at once: step ", vb.hand_cfg_step, " (want 2), ", vb.hand_off.snapped(Vector3.ONE * 0.1), " (want (-15, 25, -10))")
	vb.hand_cfg_fake = {}
	vb._hand_cfg_end(true)
	# A / X with one controller away does nothing
	vb._hand_cfg_start()
	put.call(Vector3(-15.0, 25.0, -10.0))
	lh.grip.global_position += Vector3(0.0, 1.0, 0.0) * ws
	vb.hand_cfg_fake = {"right": {"ax": true}}
	vb._hand_cfg_tick(0.016)
	print("R17 A / X with one controller away: step ", vb.hand_cfg_step, " (want -1)")
	vb.hand_cfg_fake = {}
	# the two hands are averaged, and the result is clamped
	var l_only := Vector3(30.0, 0.0, 0.0)
	var r_only := Vector3(10.0, 20.0, 0.0)
	vb._hand_cfg_take(l_only, r_only)
	print("R18 left says (30, 0, 0), right says (10, 20, 0): the mean ", vb.hand_off, " (want (20, 10, 0))")
	vb._hand_cfg_take(Vector3(900.0, -900.0, 900.0), Vector3(900.0, -900.0, 900.0))
	print("R19 a wild result is clamped to +-200 mm: ", vb.hand_off, " (want (200, -200, 200))")
	vb._hand_cfg_end(false)
	# cancelled with B / Y: nothing changes
	vb.hand_off = Vector3(0.0, 0.0, 9.0)
	vb._hand_cfg_start()
	put.call(Vector3(10.0, -20.0, 30.0))
	run.call(60)
	vb.hand_cfg_fake = {"right": {"by": true}}
	vb._hand_cfg_tick(0.016)
	print("R20 B / Y in the hold: left without a change: on ", vb.hand_cfg_on, " (want false), offset ", vb.hand_off, " (want (0, 0, 9)), the viewport's own world back ", vp.world_3d == w1, " (want true)")
	vb.hand_cfg_fake = {}
	# the menu closed after the hold finished: kept; in the middle of the hold: as before
	vb._hand_cfg_start()
	put.call(Vector3(10.0, -20.0, 30.0))
	run.call(120)
	var step_then: int = vb.hand_cfg_step
	vb._pause_close()
	print("R21 the menu closed while the result is up (step ", step_then, ", want 2): on ", vb.hand_cfg_on, " (want false), the result is kept ", vb.hand_off.snapped(Vector3.ONE * 0.1), " (want (10, -20, 30)), the world back ", vp.world_3d == w1, " (want true)")
	vb._pause_open()
	vb.hand_off = Vector3(0.0, 0.0, 9.0)
	vb._hand_cfg_start()
	put.call(Vector3(10.0, -20.0, 30.0))
	run.call(40)
	vb._pause_close()
	print("R22 the menu closed in the middle of the hold: on ", vb.hand_cfg_on, " (want false), the offset as before ", vb.hand_off.z, " (want 9), effect shown ", marker.visible, " (want true)")
	quit()
