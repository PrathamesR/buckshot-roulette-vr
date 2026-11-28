extends SceneTree
# (iteration 102) Two hand-gesture changes. The middle finger (03_hands.gd _flip_gesture): once shown, any other finger ends it, also with the trigger still
# held (pulled harder), and it does not come back until the posture is left. The wave (46_wave.gd): the full, spread hand; the shape is built from the hand
# rig with the fingers further apart than the plain open hand; the flip wins over it; it is shared with the other players.
# (iteration 103) The wave starts by a raised hello held for a moment (height only starts it) or by swinging at any height (arm, fingers' direction or wrist;
# a low hand needs more and bigger swings); once started the height does not matter; nothing else does (a pulled trigger, the grip, an item, pointing, too few
# or too small swings, the palm to the face = the middle finger's posture); the middle finger still works and wins (W9 - W14).
var vb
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
	var ws: float = vb.world_scale
	var head := Transform3D(Basis.IDENTITY, Vector3(0.0, 1.5, 0.0))
	vb.xr_cam.global_transform = head
	var rh = vb.right_hand
	var lh = vb.left_hand
	# ---- the middle finger ----
	var headp: Vector3 = vb.xr_cam.global_position
	var to_face: Vector3 = (headp - (headp + Vector3(0, -0.05, -0.35) * ws)).normalized()
	var gx := Basis(-to_face, Vector3(0, 0, 1).cross(-to_face).normalized(), Vector3(0, -1, 0))
	gx = Basis(gx.x, gx.z.cross(gx.x), gx.z)
	var up_xf := Transform3D(gx, headp + Vector3(0, -0.05, -0.35) * ws)
	rh.grip.global_transform = up_xf
	rh.grip_sq = false; rh.grip_only = false; rh.thumb_on = true; rh.ax_down = false; rh.by_down = false; rh.near_poke = false; rh.holding = false
	# G1 shown with the trigger resting (0.2), kept while it stays about there
	var a1: bool = vb._flip_gesture(rh, true, 0.1, 0.2)
	var a2: bool = vb._flip_gesture(rh, true, 0.2, 0.2)
	var a3: bool = vb._flip_gesture(rh, true, 0.1, 0.35)
	print("G1 middle finger shown with the trigger resting: not at once=", not a1, " after a moment=", a2, " kept while the trigger moves a little=", a3, " (want true x3)")
	# G2 the trigger pulled harder (0.2 -> 0.85) ends it, without letting go first
	var a4: bool = vb._flip_gesture(rh, true, 0.1, 0.85)
	print("G2 trigger pulled harder with the finger still on it: ended=", not a4, " latch cleared=", not bool(vb.flip_latch.get("right", false)), " (want true, true)")
	# G3 and it does not come back by itself while the posture and the fingers stay: no matter how long
	var a5 := false
	for i in 8:
		a5 = a5 or vb._flip_gesture(rh, true, 0.2, 0.85)
	print("G3 hand still up, trigger still pulled, 1.6 s: not shown again=", not a5, " (want true)")
	# G4 the posture is left (trigger and thumb off) and taken again: it comes back
	rh.thumb_on = false
	var b1: bool = vb._flip_gesture(rh, false, 0.2, 0.0)
	rh.thumb_on = true
	var b2: bool = vb._flip_gesture(rh, true, 0.1, 0.2)
	var b3: bool = vb._flip_gesture(rh, true, 0.3, 0.2)
	print("G4 left the posture, took it again: off in between=", not b1, " not at once=", not b2, " shown after the hold time=", b3, " (want true x3)")
	# G5 the index finger pointing at something (near_poke) ends it too
	rh.near_poke = true
	var c1: bool = vb._flip_gesture(rh, true, 0.1, 0.2)
	rh.near_poke = false
	print("G5 pointing at something while the middle finger is up: ended=", not c1, " (want true)")
	# G6 the old ways still work: the trigger let go and pulled again, a button
	rh.thumb_on = false
	vb._flip_gesture(rh, false, 0.2, 0.0)
	rh.thumb_on = true
	vb._flip_gesture(rh, true, 0.1, 0.2)
	var d0: bool = vb._flip_gesture(rh, true, 0.3, 0.2)
	var d1: bool = vb._flip_gesture(rh, false, 0.05, 0.0)      # (122) a short flicker keeps it; a real let-go ends it (iteration122 suite)
	var d2: bool = vb._flip_gesture(rh, true, 0.1, 0.9)
	rh.thumb_on = false
	vb._flip_gesture(rh, false, 0.2, 0.0)
	rh.thumb_on = true
	vb._flip_gesture(rh, true, 0.1, 0.2)
	var e0: bool = vb._flip_gesture(rh, true, 0.3, 0.2)
	rh.ax_down = true
	var e1: bool = vb._flip_gesture(rh, true, 0.1, 0.2)
	rh.ax_down = false
	print("G6 shown=", d0, " kept through a 0.05 s flicker of the trigger=", d1, " (62) let go and pulled again ends it=", not d2, " shown again=", e0, " a button ends it=", not e1, " (want true x5)")
	vb.flip_latch.clear(); vb.flip_block.clear(); vb.flip_t.clear(); vb.flip_logged.clear()
	# ---- the wave: the shape ----
	var sh = rh.poses.get("wave")
	var shl = lh.poses.get("wave")
	var q_open = vb._rig_pose_q(["Default pose"], [])
	var q_wave = vb._rig_pose_q(vb.WAVE_BASE, [], vb.WAVE_JOINTS)
	var tips := ["Thumb_Distal_R", "Index_Distal_R", "Middle_Distal_R", "Ring_Distal_R", "Little_Distal_R"]
	var gaps := func(q) -> Array:
		var g = vb._rig_fk(q)
		var p := []
		for t in tips:
			p.append(vb._rig_to_grip(vb._rig_handle_rig(g, t)))
		var out := []
		for i in 4:
			out.append((p[i] as Vector3).distance_to(p[i + 1]) * 1000.0)
		return out
	var go: Array = gaps.call(q_open)
	var gw: Array = gaps.call(q_wave)
	# (iteration 104) a natural wave: the fingers are not pressed together (wider than "Straight") and not spread (the plain open hand's gaps within 25 %, no more
	# than 1.1 times the library's spread "Sign 5")
	var gs: Array = gaps.call(vb._rig_pose_q(["Straight"], []))
	var g5: Array = gaps.call(vb._rig_pose_q(["Sign 5"], []))
	var wider := true
	for i in 4:
		wider = wider and gw[i] > gs[i] and gw[i] < g5[i] * 1.1 and gw[i] > go[i] * 0.75 and gw[i] < go[i] * 1.25
	var m = sh.mesh if sh != null else null
	var bb: AABB = m.get_aabb() if m != null else AABB()
	var bbl: AABB = shl.mesh.get_aabb() if shl != null else AABB()
	print("W1 the wave shape exists on both hands=", sh != null and shl != null, " has a surface=", m != null and m.get_surface_count() == 1, " natural: fingertip gaps between pressed together and spread (near the open hand's)=", wider, " (thumb/index/middle/ring/little gaps mm: ", gw.map(func(x): return snappedf(x, 1.0)), " against ", go.map(func(x): return snappedf(x, 1.0)), ") left hand mirrored=", bbl.position.x + bbl.size.x * 0.5 < 0.0 and bb.position.x + bb.size.x * 0.5 > 0.0, " (want true x4)")
	# ---- the wave: the movement ----
	var step := func(side_hand, x: float, y: float, dt: float, trig := false) -> bool:
		vb.t_alive += dt
		side_hand.grip.global_transform = Transform3D(Basis.IDENTITY, Vector3(x, y, -0.45))
		return vb._wave_gesture(side_hand, trig)
	var reset := func():
		vb.wave_s.clear()
		rh.holding = false; rh.grip_only = false; rh.trig_sq = false; rh.near_poke = false
		vb.ui_active = false
	var wave_seq := func(hand, y: float, amp: float, n: int, trig := false, dt := 0.1) -> int:
		# the frame (1 based) where it turned on, 0 never; x goes 0, +amp, -amp, +amp ...
		var on_at := 0
		for i in n:
			var x := 0.0 if i == 0 else (amp if i % 2 == 1 else -amp)
			if step.call(hand, x, y, dt, trig) and on_at == 0:
				on_at = i + 1
		return on_at
	reset.call()
	var w_at: int = wave_seq.call(rh, 1.35, 0.1, 8)
	var want_on: String = vb._choose_pose(rh)
	print("W2 hand up in front, swinging 10 cm each way: waving from frame ", w_at, " (want 4: the second swing, iteration 109) shape chosen=", want_on, " (want wave)")
	# W3 it ends when the swinging stops
	var still := false
	for i in 5:
		still = step.call(rh, 0.1, 1.35, 0.2) or still
	var after: String = vb._choose_pose(rh)
	print("W3 the swinging stops (1 s): wave ended=", not step.call(rh, 0.1, 1.35, 0.2), " shape now=", after, " (want true, not wave)")
	# W4 what is not a wave
	reset.call()
	var low: int = wave_seq.call(rh, 1.0, 0.1, 3)                  # (iteration 109) a low hand needs 3 big swings: 3 frames give only 1
	reset.call()
	var small: int = wave_seq.call(rh, 1.35, 0.02, 12)
	reset.call()
	var two: int = wave_seq.call(rh, 1.35, 0.1, 2)
	reset.call()
	var pulled: int = wave_seq.call(rh, 1.35, 0.1, 10, true)
	reset.call()
	rh.grip_only = true
	var gripd: int = wave_seq.call(rh, 1.35, 0.1, 10)
	reset.call()
	rh.holding = true
	var holds: int = wave_seq.call(rh, 1.35, 0.1, 10)
	reset.call()
	rh.near_poke = true
	var points: int = wave_seq.call(rh, 1.35, 0.1, 10)
	reset.call()
	vb.ui_active = true
	var laser: int = wave_seq.call(rh, 1.35, 0.1, 10)
	reset.call()
	var behind: int = 0
	for i in 10:
		vb.t_alive += 0.1
		rh.grip.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0 if i % 2 == 0 else 0.1, 1.35, 0.1))
		behind += 1 if vb._wave_gesture(rh, false) else 0
	reset.call()
	print("W4 not a wave: low hand, too few swings=", low == 0, " tiny swings=", small == 0, " only two swings=", two == 0, " trigger pulled=", pulled == 0, " grip squeezed=", gripd == 0, " holding something=", holds == 0, " pointing=", points == 0, " laser on a menu=", laser == 0, " hand beside / behind the head=", behind == 0, " (want true x9)")
	# W5 a slow hand movement (one swing every 1.2 s) is no wave; a pause in the looking resets the count
	var slow := 0
	for i in 8:
		slow += 1 if step.call(rh, 0.1 if i % 2 == 0 else -0.1, 1.35, 1.2) else 0
	reset.call()
	var gap := false
	for i in 3:
		step.call(rh, 0.0 if i % 2 == 0 else 0.1, 1.35, 0.1)
	vb.t_alive += 1.0                                              # (the hand was not looked at for a while)
	for i in 2:
		gap = step.call(rh, -0.1 if i % 2 == 0 else 0.1, 1.35, 0.1) or gap
	print("W5 a slow movement=", slow == 0, " counted swings are dropped after a pause=", not gap, " (want true, true)")
	# W6 the left hand waves too; the middle finger wins when both could apply
	reset.call()
	var lw: int = wave_seq.call(lh, 1.35, 0.1, 8)
	var lp: String = vb._choose_pose(lh)
	reset.call()
	vb.flip_latch["left"] = true
	var fw: int = wave_seq.call(lh, 1.35, 0.1, 8)
	vb.flip_latch.erase("left")
	print("W6 left hand waves from frame ", lw, " shape ", lp, " (want 4, wave); with the middle finger kept it never waves=", fw == 0, " (want true)")
	reset.call()
	# W7 without the hand rig the plain open hand is shown (no "wave" shape on the hand)
	var keep = rh.poses["wave"]
	rh.poses.erase("wave")
	wave_seq.call(rh, 1.35, 0.1, 8)
	var nw: String = vb._choose_pose(rh)
	rh.poses["wave"] = keep
	print("W7 no wave shape available: ", nw, " (want open)")
	reset.call()
	# W8 shared with the other players: wave and victory come before the fingers of 105 and the hands-up of 106 (the list only ever grows at its end), and the other mod builds the same hand
	rh.pose = "wave"
	var names: Array = vb._share_pose_names()
	var idx: int = vb._share_hand_pose_index(rh)
	var skin = vb._make_hand_material()
	var hn: Dictionary = vb._share_hand_make(false, skin)
	var has_wave: bool = (hn["meshes"] as Dictionary).has(names.size() - 4) and (hn["meshes"] as Dictionary).has(names.size() - 3)
	print("W8 shared as '", names[idx], "' (want wave, fourth to last: ", idx == names.size() - 4, "; the third to last is '", names[names.size() - 3], "', want victory; the last two, '", names[names.size() - 2], "' and '", names[names.size() - 1], "', are the fingers of 105 and the hands-up of 106) the other player's hand has both=", has_wave, " older shapes keep their numbers: open=", names.find("open"), " flip=", names.find("flip"), " g_beer=", names.find("g_beer"), " (want 0, 7, 12)")
	(hn["node"] as Node).queue_free()
	reset.call()
	# ---- (iteration 103) the raised hello, swinging at any height, the wrist, once started, the middle finger ----
	var palm_out := Basis(Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(0, -1, 0))          # right hand: fingers up, palm away from the face
	var palm_out_l := Basis(Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, -1, 0))        # left hand: the same
	var hold := func(hand, bas: Basis, y: float, n: int, dt := 0.1) -> int:
		var on_at := 0
		for i in n:
			vb.t_alive += dt
			hand.grip.global_transform = Transform3D(bas, Vector3(0.0, y, -0.45))
			if vb._wave_gesture(hand, false) and on_at == 0:
				on_at = i + 1
		return on_at
	# W9 the raised hello: held 0.5 s it is a wave without any swing; each hand
	var r9: int = hold.call(rh, palm_out, 1.4, 14)
	var p9: String = vb._choose_pose(rh)
	reset.call()
	var l9: int = hold.call(lh, palm_out_l, 1.4, 14)
	reset.call()
	var t9: int = hold.call(rh, palm_out, 1.4, 6)
	reset.call()
	var face9: int = hold.call(rh, gx, 1.4, 12)                    # the middle finger's posture (palm to the face)
	reset.call()
	var flat9: int = hold.call(rh, Basis.IDENTITY, 1.4, 12)       # fingers forward, not up
	reset.call()
	var low9: int = hold.call(rh, palm_out, 1.0, 12)              # up posture but at the table
	reset.call()
	print("W9 raised hello held: right from frame ", r9, " (want 9: 0.8 s) shape ", p9, " (want wave), left from frame ", l9, " (want 9); not at once (6 frames)=", t9 == 0, " palm to the face=", face9 == 0, " fingers not up=", flat9 == 0, " at the table=", low9 == 0, " (want true x4)")
	# W10 height only starts it: it goes on a bit lower (the wider limits) and ends when the hand is clearly down
	hold.call(rh, palm_out, 1.4, 11)
	var lower: int = 0
	for i in 5:
		vb.t_alive += 0.1
		rh.grip.global_transform = Transform3D(palm_out, Vector3(0.0, 1.1, -0.45))
		lower += 1 if vb._wave_gesture(rh, false) else 0
	var down: int = 0
	for i in 5:
		vb.t_alive += 0.1
		rh.grip.global_transform = Transform3D(palm_out, Vector3(0.0, 0.8, -0.45))
		down += 1 if vb._wave_gesture(rh, false) else 0
	reset.call()
	print("W10 a bit lower (10 cm under the start limit): still waving ", lower, " of 5 (want 5); the hand clearly down: waving ", down, " of 5 (want 0)")
	# W11 swinging at any height: the low hand needs 5 swings of 10.5 cm, a raised one 3 of 7 cm
	var tbl: int = wave_seq.call(rh, 1.0, 0.1, 10)
	reset.call()
	var tbl_small: int = wave_seq.call(rh, 1.0, 0.04, 14)           # 8 cm travel: enough for the raised hand, not for the low one
	reset.call()
	var up_small: int = wave_seq.call(rh, 1.35, 0.04, 10)
	reset.call()
	print("W11 swinging at the table: waving from frame ", tbl, " (want 8: the fifth turn); small swings at the table=", tbl_small == 0, " the same small swings raised: from frame ", up_small, " (want true, 6)")
	# W12 once started the height does not matter: swing up, carry on at the hip; stops about 0.8 s after the last swing
	var on_all := true
	var started := 0
	for i in 20:
		var x := 0.0 if i == 0 else (0.1 if i % 2 == 1 else -0.1)
		var y := 1.35 if i < 8 else 0.7
		var o: bool = step.call(rh, x, y, 0.1)
		if o and started == 0:
			started = i + 1
		if started > 0 and not o:
			on_all = false
	var ended_at := 0
	for i in 12:
		if not step.call(rh, -0.1, 0.7, 0.1) and ended_at == 0:
			ended_at = i + 1
	reset.call()
	print("W12 started raised (frame ", started, ", want 5) and carried on at the hip: waving all the time=", on_all, " (want true); stopped swinging: ended after ", ended_at, " frames (want 9: 0.8 s)")
	# W13 the wrist: the hand stays where it is, only the way its fingers or palm point swings
	var wrist := func(hand, mode: String, amp: float, n: int) -> int:
		var on_at := 0
		for i in n:
			var s := 0.0 if i == 0 else (1.0 if i % 2 == 1 else 0.0)
			var bas := Basis.IDENTITY
			if mode == "turn":
				bas = Basis(Vector3.UP, (0.0 if i == 0 else (amp if i % 2 == 1 else -amp)))
			else:
				bas = Basis(Vector3(0, 0, 1), s * amp)
			vb.t_alive += 0.1
			hand.grip.global_transform = Transform3D(bas, Vector3(0.0, 1.35, -0.45))
			if vb._wave_gesture(hand, false) and on_at == 0:
				on_at = i + 1
		return on_at
	var turn: int = wrist.call(rh, "turn", deg_to_rad(30.0), 8)
	reset.call()
	var roll: int = wrist.call(rh, "roll", deg_to_rad(70.0), 8)
	reset.call()
	var turn_small: int = wrist.call(rh, "turn", deg_to_rad(5.0), 14)
	reset.call()
	var roll_small: int = wrist.call(rh, "roll", deg_to_rad(15.0), 14)
	reset.call()
	print("W13 hand still, fingers turning 30 degrees each way: from frame ", turn, " (want 5); palm turning 70 degrees: from frame ", roll, " (want 5); 5 degree jitter=", turn_small == 0, " 15 degree palm jitter=", roll_small == 0, " (want true x2)")
	# W14 the middle finger still works and wins: from a started wave into its posture (palm to the face), then no wave while it is shown
	vb.flip_latch.clear(); vb.flip_block.clear(); vb.flip_t.clear(); vb.flip_logged.clear()
	rh.thumb_on = true
	hold.call(rh, palm_out, 1.4, 11)
	var waving_before: bool = bool((vb.wave_s.get("right", {}) as Dictionary).get("on", false))
	var f_at := 0
	var wave_in := 0
	for i in 6:
		vb.t_alive += 0.1
		rh.grip.global_transform = up_xf
		var fl: bool = vb._flip_gesture(rh, true, 0.1, 0.2)
		wave_in += 1 if vb._wave_gesture(rh, false) else 0
		if fl and f_at == 0:
			f_at = i + 1
	var shape14: String = vb._choose_pose(rh)
	var swing14: int = 0
	for i in 10:
		var xx := 0.0 if i % 2 == 0 else 0.1
		vb.t_alive += 0.1
		rh.grip.global_transform = Transform3D(up_xf.basis, up_xf.origin + Vector3(xx, 0, 0))
		swing14 += 1 if vb._wave_gesture(rh, false) else 0
	print("W14 waving before=", waving_before, " (want true); then the middle finger posture: the middle finger shown from frame ", f_at, " (want 3: its hold time of 0.25 s) shape ", shape14, " (want flip); the wave off while in that posture=", wave_in == 0, " and while swinging in it=", swing14 == 0, " (want true x2)")
	vb.flip_latch.clear(); vb.flip_block.clear(); vb.flip_t.clear(); vb.flip_logged.clear()
	reset.call()
	# ---- (iteration 104) an open hand only; the thumb follows its own sensors; the victory sign ----
	# W15 the wave only with every sensed finger open: a finger on the trigger (half pressed), the thumb down on a button / the stick (sensed), the raised hello and swinging
	vb.flip_latch.clear(); vb.flip_block.clear(); vb.flip_t.clear(); vb.flip_logged.clear()
	var hold_t := func(hand, bas: Basis, y: float, n: int, touch: bool) -> int:
		var on_at := 0
		for i in n:
			vb.t_alive += 0.1
			hand.grip.global_transform = Transform3D(bas, Vector3(0.0, y, -0.45))
			if vb._wave_gesture(hand, false, touch) and on_at == 0:
				on_at = i + 1
		return on_at
	reset.call()
	var open_ok: int = hold_t.call(rh, palm_out, 1.4, 14, false)
	reset.call()
	var half: int = hold_t.call(rh, palm_out, 1.4, 14, true)                   # the index finger on the trigger
	reset.call()
	rh.touch_ok = true; rh.thumb_on = true; rh.thumb_press = false
	var thumb_down: int = hold_t.call(rh, palm_out, 1.4, 14, false)                 # (105) a thumb resting on a sensed button: still a wave
	reset.call()
	rh.thumb_press = true
	var thumb_pressed: int = hold_t.call(rh, palm_out, 1.4, 14, false)              # a button pressed down: not a wave (the victory sign)
	rh.thumb_press = false
	reset.call()
	rh.touch_ok = false
	var no_sensor: int = hold_t.call(rh, palm_out, 1.4, 14, false)             # a thumb on a click only: nothing is sensed (thumb_on stays true here)
	reset.call()
	rh.touch_ok = true; rh.thumb_on = false
	var thumb_up: int = hold_t.call(rh, palm_out, 1.4, 14, false)
	reset.call()
	# the swings: not with a finger on the trigger or a thumb button pressed (a resting thumb does not matter)
	var sw_half := 0
	for i in 10:
		var x := 0.0 if i == 0 else (0.1 if i % 2 == 1 else -0.1)
		vb.t_alive += 0.1
		rh.grip.global_transform = Transform3D(Basis.IDENTITY, Vector3(x, 1.35, -0.45))
		sw_half += 1 if vb._wave_gesture(rh, false, true) else 0
	reset.call()
	rh.thumb_on = true
	var sw_rest: int = wave_seq.call(rh, 1.35, 0.1, 10)
	reset.call()
	rh.thumb_press = true
	var sw_thumb: int = wave_seq.call(rh, 1.35, 0.1, 10)
	rh.thumb_press = false
	rh.thumb_on = false
	reset.call()
	# a started wave ends at once when a finger goes on the trigger
	hold_t.call(rh, palm_out, 1.4, 14, false)
	var ends_touch: bool = not vb._wave_gesture(rh, false, true)
	reset.call()
	print("W15 raised hello with every finger open: wave from frame ", open_ok, " (want 9); index finger on the trigger=", half == 0, " thumb button pressed=", thumb_pressed == 0, " (want true x2); thumb RESTING on a sensed button: wave from frame ", thumb_down, " (want 9: touching does not matter); thumb on a click but no thumb sensor: from frame ", no_sensor, " (want 9); thumb up: from frame ", thumb_up, " (want 9); swinging with a finger on the trigger=", sw_half == 0, " a button pressed=", sw_thumb == 0, " (want true x2) swinging with the thumb resting: ", sw_rest, " (want 1 or more); a started wave ends at once with a finger on the trigger=", ends_touch, " (want true)")
	# W16 the victory sign: the same raised posture with a thumb button PRESSED (105: touching is not enough); not with a resting thumb, a finger on the trigger, the grip, low
	rh.touch_ok = true; rh.thumb_on = true; rh.thumb_press = true
	var vic := func(hand, bas: Basis, y: float, n: int, touch: bool) -> int:
		var on_at := 0
		for i in n:
			vb.t_alive += 0.1
			hand.grip.global_transform = Transform3D(bas, Vector3(0.0, y, -0.45))
			if vb._victory_gesture(hand, false, touch) and on_at == 0:
				on_at = i + 1
		return on_at
	vb.victory_s.clear()
	var v_ok: int = vic.call(rh, palm_out, 1.4, 14, false)
	var v_shape: String = vb._choose_pose(rh)
	vb.victory_s.clear()
	var v_touch: int = vic.call(rh, palm_out, 1.4, 14, true)
	vb.victory_s.clear()
	rh.thumb_press = false                                                           # the thumb only rests (touch sensed): the wave, not the victory sign
	var v_thumb_up: int = vic.call(rh, palm_out, 1.4, 14, false)
	vb.victory_s.clear()
	rh.thumb_press = true
	rh.touch_ok = false                                                              # no thumb sensor: pressing needs none
	var v_nosens: int = vic.call(rh, palm_out, 1.4, 14, false)
	vb.victory_s.clear()
	rh.touch_ok = true
	rh.grip_only = true
	var v_grip: int = vic.call(rh, palm_out, 1.4, 14, false)
	rh.grip_only = false
	vb.victory_s.clear()
	var v_low: int = vic.call(rh, palm_out, 1.0, 14, false)
	vb.victory_s.clear()
	var v_left_pose: int = 0
	lh.touch_ok = true; lh.thumb_on = true; lh.thumb_press = true
	v_left_pose = vic.call(lh, palm_out_l, 1.4, 14, false)
	lh.touch_ok = false; lh.thumb_on = false; lh.thumb_press = false
	vb.victory_s.clear()
	# it goes on a bit lower and ends when the hand is clearly down
	vic.call(rh, palm_out, 1.4, 11, false)
	var v_lower := 0
	for i in 4:
		vb.t_alive += 0.1
		rh.grip.global_transform = Transform3D(palm_out, Vector3(0.0, 1.1, -0.45))
		v_lower += 1 if vb._victory_gesture(rh, false, false) else 0
	vb.t_alive += 0.1
	rh.grip.global_transform = Transform3D(palm_out, Vector3(0.0, 0.8, -0.45))
	var v_down1: bool = vb._victory_gesture(rh, false, false)                       # (106) one frame down: the latch holds (no flicker)
	vb.t_alive += 0.1
	var v_down2: bool = vb._victory_gesture(rh, false, false)
	vb.t_alive += 0.1
	var v_down: bool = not vb._victory_gesture(rh, false, false)                    # clearly down for VICTORY_LOSE_S: over
	vb.victory_s.clear()
	var vsh = rh.poses.get("victory")
	var vsl = lh.poses.get("victory")
	var vm = vsh.mesh if vsh != null else null
	var vbb: AABB = vm.get_aabb() if vm != null else AABB()
	print("W16 victory sign (raised, thumb button pressed): from frame ", v_ok, " (want 3: 0.12 s) shape ", v_shape, " (want victory), left hand from frame ", v_left_pose, " (want 3); finger on the trigger=", v_touch == 0, " thumb only resting=", v_thumb_up == 0, " grip squeezed=", v_grip == 0, " at the table=", v_low == 0, " (want true x4); no thumb sensor (pressing needs none): from frame ", v_nosens, " (want 3); goes on a bit lower ", v_lower, " of 4 (want 4), holds through 2 frames of the hand down (latch)=", v_down1 and v_down2, " and ends when it stays down=", v_down, " (want true, true); the shape exists on both hands=", vsh != null and vsl != null, " with a surface=", vm != null and vm.get_surface_count() == 1, " (want true x2)")
	rh.thumb_press = false
	# W17 the thumb does not follow the trigger: grip squeezed, thumb off its buttons (sensed): the finger gun whether the index finger rests on the trigger or not; with the thumb down: point
	rh.grip_only = true; rh.touch_ok = true; rh.thumb_on = false; rh.near_poke = false
	vb.trig_touch_test = 0
	var s_off: String = vb._choose_pose(rh)
	vb.trig_touch_test = 1
	var s_on: String = vb._choose_pose(rh)
	rh.thumb_on = true
	var s_down: String = vb._choose_pose(rh)
	vb.trig_touch_test = 0
	var s_down0: String = vb._choose_pose(rh)
	rh.touch_ok = false
	rh.thumb_on = false
	var s_nos: String = vb._choose_pose(rh)
	vb.trig_touch_test = -1
	rh.grip_only = false; rh.touch_ok = false; rh.thumb_on = false
	# without the grip the index finger on the trigger changes the shape (resting) but those shapes have the same thumb
	vb.trig_touch_test = 0
	var r0: String = vb._choose_pose(rh)
	vb.trig_touch_test = 1
	var r1: String = vb._choose_pose(rh)
	vb.trig_touch_test = -1
	print("W17 grip squeezed, thumb off (sensed): index off the trigger=", s_off, " on it=", s_on, " (want finger_gun x2); thumb down: ", s_down, " / ", s_down0, " (want point x2); no thumb sensor: ", s_nos, " (want point); no grip: ", r0, " -> ", r1, " (want relaxed -> trigger_rest)")
	reset.call()
	quit()
