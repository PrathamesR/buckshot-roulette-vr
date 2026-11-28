extends SceneTree
# (iteration 106) The victory sign that stays once it has started (46_wave.gd: a latch, a short hold, a new press of a thumb button ends it), the hands-up pose
# (both hands up and open, shared as "handsup"), the multiplayer saw needing half the sawing, the multiplayer trigger kicking at once (the game's bang comes later
# and is not kicked a second time: see also G5 / G7 of iteration51_mp_items), the item sounds played as the item is used (not after the host's answer), the game's
# late copies of them stopped, and the single-player beer and cigarette clips (found by the word of their file name).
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
	vb.xr_cam.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 1.5, 0.0))
	var rh = vb.right_hand
	var lh = vb.left_hand
	var palm_out := Basis(Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(0, -1, 0))          # right hand: fingers up, palm away from the face
	var palm_out_l := Basis(Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, -1, 0))
	var reset := func():
		vb.victory_s.clear(); vb.wave_s.clear(); vb.handsup_s.clear(); vb.flip_latch.clear()
		for h in [rh, lh]:
			h.grip_sq = false; h.grip_only = false; h.thumb_press = false; h.thumb_on = false; h.near_poke = false; h.holding = false; h.trig_sq = false
			h.touch_ok = true
	reset.call()
	# V1 the victory sign: the raised posture and a thumb button pressed for 0.12 s; then it STAYS when the thumb lets go of the button (a thumb cannot be held down)
	var step := func(hand, bas: Basis, y: float, press: bool) -> bool:
		vb.t_alive += 0.1
		hand.thumb_press = press
		hand.thumb_on = press
		hand.grip.global_transform = Transform3D(bas, Vector3(0.0 if hand == rh else -0.0, y, -0.45))
		return vb._victory_gesture(hand, false, false)
	var on_at := 0
	for i in 6:
		if step.call(rh, palm_out, 1.4, true) and on_at == 0:
			on_at = i + 1
	var kept := 0
	for i in 10:
		kept += 1 if step.call(rh, palm_out, 1.4, false) else 0                          # the thumb let go: a whole second
	print("V1 victory sign: on from frame ", on_at, " (want 3); stays after the thumb let go of the button: ", kept, " of 10 frames (want 10)")
	# V2 (iteration 109) the sign needs no raised or turned hand: lowering the hand, 0.4 s long, does not end it; a squeezed grip does
	var flick: bool = step.call(rh, palm_out, 0.9, false)                                    # one frame with the hand low
	var back: bool = step.call(rh, palm_out, 1.4, false)
	step.call(rh, palm_out, 0.9, false); step.call(rh, palm_out, 0.9, false); step.call(rh, palm_out, 0.9, false)
	var low_on: bool = step.call(rh, palm_out, 0.9, false)
	rh.grip_only = true
	var gone: bool = not step.call(rh, palm_out, 0.9, false)
	rh.grip_only = false
	print("V2 hand lowered: still on=", flick, " back up=", back, " (want true, true); low for 0.4 s: still on=", low_on, " (want true); grip squeezed: ended=", gone, " (want true)")
	# V2b (iteration 109) a low hand, palm to the face, pressed thumb button 0.12 s: the sign starts without any raised posture
	reset.call()
	var low_at := 0
	for i in 6:
		if step.call(rh, Basis.IDENTITY, 0.8, true) and low_at == 0:
			low_at = i + 1
	print("V2b victory sign with a low, unturned hand: on from frame ", low_at, " (want 3)")
	# V3 a new press of a thumb button ends it (after the press was let go), and the same press does not start it again
	reset.call()
	for i in 5:
		step.call(rh, palm_out, 1.4, true)
	for i in 5:
		step.call(rh, palm_out, 1.4, false)
	var still: bool = step.call(rh, palm_out, 1.4, false)
	var off1: bool = not step.call(rh, palm_out, 1.4, true)                              # pressed again
	var off2: bool = not step.call(rh, palm_out, 1.4, true)                              # ...held down: not on again
	var off3: bool = not step.call(rh, palm_out, 1.4, false)
	var again := 0
	for i in 5:
		again += 1 if step.call(rh, palm_out, 1.4, true) else 0                           # a fresh press starts it again
	print("V3 on after the thumb let go=", still, "; the next press ends it=", off1, " and stays off while held=", off2, " after the let-go=", off3, " (want true x4); pressed again it comes back: ", again > 0, " (want true)")
	# V4 a finger on the trigger or the grip ends it at once
	reset.call()
	for i in 5:
		step.call(rh, palm_out, 1.4, true)
	rh.grip_only = true
	var v_grip: bool = vb._victory_gesture(rh, false, false)
	rh.grip_only = false
	vb.t_alive += 0.1
	var v_trig: bool = vb._victory_gesture(rh, true, false)
	print("V4 the grip squeezed: ended=", not v_grip, " a finger on the trigger: ended=", not v_trig, " (want true x2)")
	# V5 the pose is chosen as the victory shape while it is on (the wave does not take over)
	reset.call()
	for i in 6:
		step.call(rh, palm_out, 1.4, true)
	rh.thumb_press = false
	vb.t_alive += 0.1
	rh.grip.global_transform = Transform3D(palm_out, Vector3(0.0, 1.4, -0.45))
	var shape: String = vb._choose_pose(rh)
	print("V5 the shape while the sign stays (thumb let go): ", shape, " (want victory)")
	# H1 hands up: both hands up, open, held 0.35 s
	reset.call()
	var up := func(h, bas: Basis, x: float, y: float) -> void:
		h.grip.global_transform = Transform3D(bas, Vector3(x, y, -0.3))
	var hs_on := 0
	for i in 8:
		vb.t_alive += 0.1
		up.call(rh, palm_out, 0.3, 1.6); up.call(lh, palm_out_l, -0.3, 1.6)
		var a: bool = vb._handsup_gesture(rh)
		var b: bool = vb._handsup_gesture(lh)
		if a and b and hs_on == 0:
			hs_on = i + 1
	var shapes: String = vb._choose_pose(rh) + "/" + vb._choose_pose(lh)
	print("H1 both hands up and open: on from frame ", hs_on, " (want 3: held 0.15 s); both hands show ", shapes, " (want handsup/handsup)")
	# H2 not with one hand low, a hand closed, the trigger touched, a button pressed, or an item in the hand
	var blocked := []
	for variant in ["low", "grip", "trig", "press", "hold"]:
		reset.call()
		var n_on := 0
		for i in 8:
			vb.t_alive += 0.1
			up.call(rh, palm_out, 0.3, 1.6 if variant != "low" else 0.9); up.call(lh, palm_out_l, -0.3, 1.6)
			rh.grip_only = variant == "grip"
			rh.thumb_press = variant == "press"
			rh.holding = variant == "hold"
			vb.trig_touch_test = 1 if variant == "trig" else 0
			n_on += 1 if vb._handsup_gesture(rh) else 0
		vb.trig_touch_test = -1
		blocked.append(n_on == 0)
	print("H2 not with a hand low / closed / the trigger touched / a button pressed / holding something: ", blocked, " (want true x5)")
	# H3 it stays through a blink (0.1 s) and ends when a hand is down for 0.3 s; the middle finger and the wave are not chosen meanwhile
	reset.call()
	for i in 6:
		vb.t_alive += 0.1
		up.call(rh, palm_out, 0.3, 1.6); up.call(lh, palm_out_l, -0.3, 1.6)
		vb._handsup_gesture(rh)
	vb.t_alive += 0.1
	up.call(lh, palm_out_l, -0.3, 0.9)
	vb.handsup_key = -1.0
	var blink: bool = vb._handsup_gesture(rh)
	for i in 3:
		vb.t_alive += 0.1
		vb.handsup_key = -1.0
		vb._handsup_gesture(rh)
	var ended: bool = not vb._handsup_gesture(rh)
	print("H3 one frame with a hand down: still up=", blink, " (want true); down 0.3 s: ended=", ended, " (want true)")
	# H4 the shape exists on both hands and is shared as the last one in the list
	var hsh = rh.poses.get("handsup"); var hsl = lh.poses.get("handsup")
	var hm = hsh.mesh if hsh != null else null
	var names: Array = vb._share_pose_names()
	print("H4 the hands-up shape on both hands=", hsh != null and hsl != null, " with a surface=", hm != null and hm.get_surface_count() == 1, " shared as the last name '", names[names.size() - 1], "' (want true, true, handsup); the older ones keep their numbers: wave=", names.find("wave"), " victory=", names.find("victory"), " fingers=", names.find("fingers"), " (want ", names.size() - 4, ", ", names.size() - 3, ", ", names.size() - 2, ")")
	# S1 the saw in a match needs half the sawing
	var sp_need: float = vb._saw_need()
	var scene := Node3D.new(); scene.name = "mp_main"
	vb.cur_scene = scene
	var mp_need: float = vb._saw_need()
	vb.cur_scene = null
	print("S1 the saw: single player ", snappedf(sp_need, 0.001), " m, in a match ", snappedf(mp_need, 0.001), " m (want 0.8, 0.4)")
	# A1 the asks that the host drops are repeated every half second
	print("A1 a dropped ask is repeated every ", vb.MPG_ASK_RETRY_S, " s (want 0.5)")
	# M1 the item sound at the moment of use: the item's own "sound_initial_interaction_fp", looked up by the game's item id
	var res_src := GDScript.new()
	res_src.source_code = "extends Resource\nvar id := 0\nvar sound_initial_interaction_fp: AudioStream\n"
	res_src.reload()
	var gs_src := GDScript.new()
	gs_src.source_code = "extends Node\nvar MAIN_item_resource_array := []\n"
	gs_src.reload()
	var ib_src := GDScript.new()
	ib_src.source_code = "extends Node\nvar game_state\n"
	ib_src.reload()
	var mp_src := GDScript.new()
	mp_src.source_code = "extends Node\nvar intermediary\nvar item_manager\n"
	mp_src.reload()
	var wav := func(n: int) -> AudioStreamWAV:
		var w := AudioStreamWAV.new()
		w.format = AudioStreamWAV.FORMAT_8_BITS
		w.mix_rate = 22050
		var d := PackedByteArray(); d.resize(n * 100)
		w.data = d
		return w
	var gs = gs_src.new()
	var streams := {}
	for pair in [["beer", 5], ["cigarettes", 4], ["burner phone", 6], ["adrenaline", 8], ["handsaw", 1], ["magnifier", 2], ["inverter", 9]]:
		var r = res_src.new()
		r.id = pair[1]
		r.sound_initial_interaction_fp = wav.call(10 + pair[1])
		streams[pair[0]] = r.sound_initial_interaction_fp
		gs.MAIN_item_resource_array.append(r)
	var ib = ib_src.new(); ib.game_state = gs
	var imgr := Node.new()
	var props = mp_src.new(); props.intermediary = ib; props.item_manager = imgr
	vb.mp_props = props
	root.add_child(props); root.add_child(imgr); root.add_child(gs)
	var played := {}
	for nm in ["beer", "cigarettes", "burner phone", "adrenaline", "handsaw", "magnifier", "inverter", "expired medicine"]:
		var before: int = vb.fx_root.get_child_count()
		vb._mpi_use_sound(nm)
		var hit := false
		for i in range(before, vb.fx_root.get_child_count()):
			var c = vb.fx_root.get_child(i)
			hit = hit or (c is AudioStreamPlayer and c.stream == streams.get(nm))
		played[nm] = hit
	print("M1 played as it is used: beer=", played["beer"], " cigarettes=", played["cigarettes"], " phone=", played["burner phone"], " adrenaline=", played["adrenaline"], " (want true x4); not again for what the single-player code plays itself: saw=", not played["handsaw"], " magnifier=", not played["magnifier"], " inverter=", not played["inverter"], " nor for the medicine (it has no clip)=", not played["expired medicine"], " (want true x4)")
	# M2 the game's late copies (the pick-up sound and the item's own) are stopped while the window is open; the window stays open while the host has not answered
	var s1 := AudioStreamPlayer.new(); s1.stream = wav.call(30)
	var s2 := AudioStreamPlayer.new(); s2.stream = wav.call(30)
	imgr.set_script(null)
	var im_src := GDScript.new()
	im_src.source_code = "extends Node\nvar speaker_fp_initial_interaction\nvar speaker_fp_grab_item_on_table\n"
	im_src.reload()
	var imgr2 = im_src.new()
	root.add_child(imgr2); imgr2.add_child(s1); imgr2.add_child(s2)
	imgr2.speaker_fp_initial_interaction = s1; imgr2.speaker_fp_grab_item_on_table = s2
	props.item_manager = imgr2
	vb.mps_mute_t = 4.0; vb.mps_mute_name = "beer"
	var wait_node := Node3D.new(); root.add_child(wait_node)
	vb.mpi_wait = wait_node; vb.mpi_seen = false; vb.mpi_wait_t = 3.0
	s2.play()
	for i in 60:
		vb._mps_tick(0.1)                                                           # 6 s with no answer from the host: the window is still open
	var open_after: bool = vb.mps_mute_t > 0.0
	var grab_stopped: bool = not s2.playing
	s1.play()
	vb._mps_tick(0.1)
	var item_stopped: bool = not s1.playing
	vb.mpi_wait = null
	vb._mps_tick(0.5); vb._mps_tick(2.0)
	print("M2 no answer for 6 s: the window is still open=", open_after, " the pick-up sound stopped=", grab_stopped, " the item's sound stopped=", item_stopped, " (want true x3); the window closes after the answer: ", vb.mps_mute_t <= 0.0, " (want true)")
	# B1 single player: the clips are found by the word of their file name (the beer animation's clip is "player use.ogg", it has no "beer" in it)
	var an_src := GDScript.new()
	an_src.source_code = "extends Node\nvar animator_playerHands\n"
	an_src.reload()
	var inter_src := GDScript.new()
	inter_src.source_code = "extends Node\nvar itemInteraction\n"
	inter_src.reload()
	var ap := AnimationPlayer.new()
	var lib := AnimationLibrary.new()
	var mk := func(paths: Array) -> Animation:
		var a := Animation.new()
		var t := a.add_track(Animation.TYPE_AUDIO)
		a.track_set_path(t, NodePath("speaker"))
		var tt := 0.0
		var made := []
		for pth in paths:
			var w: AudioStreamWAV = wav.call(5)
			w.resource_path = pth
			a.audio_track_insert_key(t, tt, w)
			tt += 1.0
		return a
	lib.add_animation("player use beer", mk.call(["res://audio/gun foley3.ogg", "res://audio/player use.ogg", "res://audio/rack shotgun_back.ogg"]))
	lib.add_animation("player use cigarettes", mk.call(["res://audio/player use cigarettes1.ogg"]))
	ap.add_animation_library("", lib)
	var ii = an_src.new(); ii.animator_playerHands = ap
	var inter = inter_src.new(); inter.itemInteraction = ii
	root.add_child(ap); root.add_child(ii); root.add_child(inter)
	vb.interaction = inter
	var old_word = vb._anim_stream("player use beer", "beer")
	var new_word = vb._anim_stream("player use beer", "player use")
	var cig = vb._anim_stream("player use cigarettes", "cigarettes")
	var rack = vb._anim_stream("player use beer", "back")
	print("B1 the beer clip: found by 'beer'=", old_word != null, " (want false: that was the silent beer), by 'player use'=", new_word != null and new_word.resource_path.ends_with("player use.ogg"), " the cigarette clip=", cig != null and cig.resource_path.ends_with("cigarettes1.ogg"), " the rack clip still found=", rack != null and rack.resource_path.ends_with("rack shotgun_back.ogg"), " (want true x3)")
	quit()
