# The wave: a raised hand swinging from side to side opens into a full, spread hand (and is shown so to the other players)
# (Part of the Buckshot Roulette VR mod. Chain position 46: this file extends 45_pose_share.gd; see src/README.md.)
extends "45_pose_share.gd"

# (iteration 102) The user: "I want a wave gesture, right now his hand is in a resting position and never turns into a full wave" (like the middle finger,
# a gesture without finger tracking). A controller senses the middle finger (the grip button: let go = out), the index finger (the trigger) and the
# thumb (the buttons), but not the ring and little finger, so a fully open hand cannot be sensed and the wave is recognised from what the hand does. No
# finger may be on a button (no grip, the trigger not pulled, no item, not pointing at anything). While it is waving the hand is the "wave" shape: the library's "Sign 5" (all five fingers out) with the fingers spread further and the thumb
# out, made from the hand rig like the grip tuner's shapes (the baked shapes have no spread open hand). Pose sharing sends it as the last shape name
# ("wave" is appended to the shared shape list in 45_pose_share.gd, so no older index moves) and the other mods build the same shape. Without the hand
# rig (assets/hands/rig.json missing) the plain open hand is shown instead.
#
# (iteration 103) The user: "the hand pose shouldn't completely depend on the hand height, I suggested height to be used as a trigger to start the pose".
# Other games do not use height alone either: VRChat's open hand is only "no button touched", the usual wave detector counts the hand turning back and forth
# (position, or rotation as in BodyLanguageVR), and a Leap Motion example starts the wave with the palm above the eyes. So the wave STARTS in either way:
#   - the raised hello: the hand up (no lower than WAVE_BELOW_HEAD_M under the eyes, in front of you), fingers up, the palm not turned to your face, held
#     for WAVE_HOLD_S (the height is only the start, like the middle finger);
#   - swinging at any height: WAVE_SWINGS turns of direction within WAVE_WINDOW_S, of the hand's sideways position (WAVE_SWING_M), of the way its fingers
#     point (WAVE_TILT) or of its palm (WAVE_ROLL, the wrist turning). A low hand (the table) needs WAVE_SWINGS_LOW swings that are WAVE_LOW_FACTOR bigger,
#     so that moving the hand about between the shells is no wave.
# Once started the height does not matter any more: it goes on while the swings go on (the next one within WAVE_KEEP_S) or while the raised posture is
# kept (a little more forgiving than for the start), and any finger on a button ends it at once.
#
# (iteration 104) The user: "pressing the trigger halfway affects the thumb, similarly I can't do a victory pose now ... the wave hand is too spread out,
# make it a natural wave". Causes: the raised hello of 103 made the spread hand (thumb out) whatever the fingers did (a finger half on the trigger, the
# thumb down on a button, a victory sign), so now the wave is an OPEN hand: every finger the controller senses must be open (grip up, the index finger not on
# the trigger at all, the thumb off its buttons and the stick when the controller has touch sensors: VRChat's "open hand" is the same). With the thumb DOWN
# the same raised posture is the victory sign (index and middle finger out, the rest folded: the library's "Peace"; VRChat's "victory": middle finger up,
# index off the trigger, thumb down). The wave shape is a natural wave now (fingers out and only a little apart, the thumb a little out), no longer the
# library's spread "Sign 5" with extra spread. The raised hello is held WAVE_HOLD_S 0.8 s (was 0.5).

# (iteration 105) The user: "touching the thumb buttons (not pressing them) makes the wave gesture turn to a victory pose". A resting thumb is how a controller is
# held, so touching no longer matters to the wave or the victory sign: the wave is any raised open hand (grip up, index off the trigger), the victory sign is
# the same posture with a thumb button PRESSED (A / B, X / Y) held 0.25 s.

# (iteration 106) The user: "getting into the victory pose is difficult, can you check why? also I want a hands up pose to be possible". The log of the 105
# match shows the victory sign did start, but only for a moment (pairs of "victory sign" / "victory sign ended" within one second). Causes: (1) it needed the thumb
# button kept pressed for as long as the sign lasted (let go = ended at once), (2) it started only inside the strict start limits of the raised hello (hand
# 0.15 m ahead, fingers 63 degrees from up, palm clearly away: a hand that was waving and loosened up lost it), (3) 0.25 s of holding. Now: the posture limits
# are the wider ones of a started wave, the hold is 0.12 s, and once shown the victory sign STAYS (the thumb may let go of the button) until the hand is lowered
# or turned away for VICTORY_LOSE_S, a finger goes on the trigger or the grip, or a new press of a thumb button ends it (like the middle finger's latch).
# The hands-up pose: BOTH hands up (no lower than HANDSUP_ABOVE_M under the eyes, fingers up at least a little), open (no grip, no trigger touch, no button
# pressed, nothing held), held HANDSUP_HOLD_S: both hands show the spread open hand ("Sign 5"), shared with the other players as the shape "handsup".

const WAVE_SWING_M := 0.05                          # one swing of the hand: it moves this far sideways (real metres) before it turns back
const WAVE_TILT := 0.20                             # ... or its fingers' direction turns this much sideways (a number of the head's right axis: 0.3 is about 17 degrees)
const WAVE_ROLL := 0.35                             # ... or its palm's direction turns this much (the wrist turning: about 30 degrees)
const WAVE_SWINGS := 2                              # this many swings ...
const WAVE_SWINGS_LOW := 3                          # (a low hand: more swings ...)
const WAVE_LOW_FACTOR := 1.5                        # (... that are this much bigger)
const WAVE_WINDOW_S := 1.8                          # ... within this time start the wave
const WAVE_KEEP_S := 0.8                            # it goes on while the next swing comes within this time
const WAVE_BELOW_HEAD_M := 0.55                     # "raised": the hand no lower than this under your eyes (real metres); lower is a low hand
const WAVE_AHEAD_M := 0.05                          # at least this far in front of the head to start
const WAVE_REACH_M := 0.95                          # and no further from the head than this to start
const WAVE_KEEP_REACH_M := 1.3                      # a wave that has started stops only beyond this
const WAVE_HOLD_S := 0.3                            # the raised hello: the posture held this long starts the wave (and the victory sign)
const WAVE_UP_DOT := 0.30                           # ... fingers at least this much up (cos of about 63 degrees from straight up)
const WAVE_PALM_DOT := 0.30                         # ... the palm not turned to your face (the middle finger is the opposite: palm to the face, 0.35)
const WAVE_KEEP_BELOW_HEAD_M := 0.75                # a started wave keeps the posture with these wider limits (no flicker at the edge)
const WAVE_KEEP_UP_DOT := 0.05
const WAVE_KEEP_PALM_DOT := 0.55
const WAVE_GAP_S := 0.3                             # no look at the hand for this long: the swings counted so far are dropped
# (iteration 104) a natural wave: the library's "Straight" (fingers out, pressed together) half way to "Sign 5" (spread): measured on the rig, the gaps between
# the fingertips (thumb-index, index-middle, middle-ring, ring-little) are 88 / 38 / 33 / 39 mm against 91 / 48 / 38 / 42 of the plain open hand and
# 105 / 73 / 62 / 45 of the spread shape of 102 / 103; the thumb base a little out (-6: the thumb-index gap 78 -> 88)
const WAVE_BASE := ["Straight", "Sign 5", 0.5]
const WAVE_JOINTS := {"Thumb_Metacarpal_R": Vector3(0.0, -6.0, 0.0)}
const VICTORY_HOLD_S := 0.12                        # (iteration 105) the victory sign: the raised posture with a thumb button pressed (deliberate, so a short hold)
const VICTORY_BASE := ["Peace"]                     # (iteration 104) the library's V sign (index and middle finger out and apart, ring and little finger and thumb folded)
const VICTORY_LOSE_S := 0.25                        # (iteration 106) the victory sign stays this long after the posture is lost (no flicker)
const VICTORY_TOGGLE_S := 0.4                       # ... a new press of a thumb button ends it only this long after it was shown
const HANDSUP_HOLD_S := 0.15                        # (iteration 106) both hands up and open for this long
const HANDSUP_ABOVE_M := -0.35                      # ... each hand no lower than this under the eyes (real metres) to start
const HANDSUP_KEEP_ABOVE_M := -0.55                 # ... and a pose that has started goes on down to this
const HANDSUP_UP_DOT := -0.15                        # ... fingers at least this much up (cos of about 81 degrees: palms forward or up both count)
const HANDSUP_KEEP_UP_DOT := -0.35
const HANDSUP_REACH_M := 1.2                        # ... and no further from the head than this
const HANDSUP_LOSE_S := 0.25                        # ... it stays this long after a hand goes out of the posture
const HANDSUP_BASE := ["Sign 5"]                    # the library's spread open hand (all five fingers out and apart)

var wave_s := {}                                    # hand side -> {"t", "on", "why", "since" (the raised posture began), "last" (the last swing), "sig": {"x"|"tilt"|"roll": {"ext", "dir", "swings": [t_alive of each turn]}}}
var wave_meshes := {}                               # left (bool) -> the shape's ArrayMesh
var victory_meshes := {}                            # (iteration 104) the same for the victory sign
var victory_s := {}                                 # hand side -> {"t", "since" (the posture began), "on"}
var handsup_meshes := {}                            # (iteration 106) the hands-up shape (left bool -> ArrayMesh)
var handsup_s := {}                                 # {"since", "on", "lost"} of the pose (both hands together)
var handsup_key := -1.0                             # the t_alive the pose was last looked at (both hands are asked every frame: once)
var wave_logged := {}

# The shape (grip frame, real metres, like the baked ones); null without the hand rig.
func _wave_mesh(left: bool) -> ArrayMesh:
	if wave_meshes.has(left):
		return wave_meshes[left]
	if not _rig_load():
		return null
	var q := _rig_pose_q(WAVE_BASE, [], WAVE_JOINTS)
	var arr := _rig_arrays(q, left)
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	wave_meshes[left] = m
	return m

# (iteration 104) The victory sign's shape (grip frame, real metres); null without the hand rig.
func _victory_mesh(left: bool) -> ArrayMesh:
	if victory_meshes.has(left):
		return victory_meshes[left]
	if not _rig_load():
		return null
	var q := _rig_pose_q(VICTORY_BASE, [], {})
	var arr := _rig_arrays(q, left)
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	victory_meshes[left] = m
	return m

# (iteration 106) The hands-up shape (grip frame, real metres); null without the hand rig.
func _handsup_mesh(left: bool) -> ArrayMesh:
	if handsup_meshes.has(left):
		return handsup_meshes[left]
	if not _rig_load():
		return null
	var q := _rig_pose_q(HANDSUP_BASE, [], {})
	var arr := _rig_arrays(q, left)
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	handsup_meshes[left] = m
	return m

# Added to each hand's shapes (hh.poses["wave"], hh.poses["victory"]) when the hand visuals are built.
func _wave_pose_add(hh: Hand, skin: ShaderMaterial) -> void:
	var m := _wave_mesh(hh.side == "left")
	if m == null:
		return
	var mi := _make_hand_mi(m, hh.side == "left", skin)
	mi.visible = false
	hh.visual.add_child(mi)
	hh.poses["wave"] = mi
	var vm := _victory_mesh(hh.side == "left")
	if vm != null:
		var vi := _make_hand_mi(vm, hh.side == "left", skin)
		vi.visible = false
		hh.visual.add_child(vi)
		hh.poses["victory"] = vi
	var hm := _handsup_mesh(hh.side == "left")
	if hm != null:
		var hi := _make_hand_mi(hm, hh.side == "left", skin)
		hi.visible = false
		hh.visual.add_child(hi)
		hh.poses["handsup"] = hi

func _wave_reset(side: String) -> void:
	wave_s.erase(side)

# One sideways signal v (the hand's sideways position in metres, or how far its fingers / palm point sideways): counts the turns of direction of at least thr
# and keeps the time of each turn in sg["swings"] (the last WAVE_WINDOW_S). True when a turn was counted now.
func _wave_track(sg: Dictionary, v: float, thr: float) -> bool:
	if sg.is_empty():
		sg["ext"] = v
		sg["dir"] = 0
		sg["swings"] = []
		sg["lo"] = v
		sg["hi"] = v
	var dir := int(sg["dir"])
	var ext := float(sg["ext"])
	var turned := false
	if dir == 0:
		# no direction yet: the signal has to travel thr (wherever it started: a wave around the first sample counts too)
		var lo := minf(float(sg["lo"]), v)
		var hi := maxf(float(sg["hi"]), v)
		sg["lo"] = lo
		sg["hi"] = hi
		if hi - lo > thr:
			dir = 1 if v >= (lo + hi) * 0.5 else -1
			ext = hi if dir == 1 else lo
	elif dir == 1:
		if v > ext:
			ext = v
		elif ext - v > thr:
			dir = -1
			ext = v
			turned = true
	else:
		if v < ext:
			ext = v
		elif v - ext > thr:
			dir = 1
			ext = v
			turned = true
	sg["dir"] = dir
	sg["ext"] = ext
	var sw: Array = sg["swings"]
	if turned:
		sw.append(t_alive)
	while not sw.is_empty() and t_alive - float(sw[0]) > WAVE_WINDOW_S:
		sw.pop_front()
	return turned

# Every frame the pose is chosen (_choose_pose): true while this hand is waving (how it starts and goes on: the header of this file; touch: the index finger is on the trigger).
func _wave_gesture(hh: Hand, trig: bool, touch := false) -> bool:
	var side := hh.side
	# (iteration 104) an open hand: the grip up, the index finger not on the trigger at all (touch: it is on it or pulled a little). (105) A thumb that only
	# RESTS on a button or the stick does not matter (a thumb rests there anyway); a button pressed down (hh.thumb_press) is the victory sign instead
	var allowed := not hh.holding and not hh.grip_only and not trig and not hh.trig_sq and not touch and not hh.thumb_press \
		and not hh.near_poke and not ui_active \
		and not help_hover and not pause_open and not grip_room_open and not hand_cfg_on and xr_cam != null and is_instance_valid(xr_cam) \
		and not bool(flip_latch.get(side, false)) and not bool((victory_s.get(side, {}) as Dictionary).get("on", false))   # (106) not under a victory sign that stays
	if not allowed:
		_wave_reset(side)
		return false
	var cam := xr_cam.global_transform
	var gx := hh.grip.global_transform
	var ws := maxf(world_scale, 0.0001)
	var rel := gx.origin - cam.origin
	var fwd := -cam.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length() > 0.001 else Vector3.FORWARD
	var right := Vector3.UP.cross(-fwd).normalized()                  # the head's right, flat
	var ahead := rel.dot(fwd) / ws
	var up := rel.y / ws
	var st: Dictionary = wave_s.get(side, {})
	if st.is_empty() or t_alive - float(st["t"]) > WAVE_GAP_S:
		st = {"t": t_alive, "on": false, "why": "", "since": -1.0, "last": -100.0, "sig": {"x": {}, "tilt": {}, "roll": {}}}
	st["t"] = t_alive
	var on := bool(st["on"])
	if rel.length() / ws > (WAVE_KEEP_REACH_M if on else WAVE_REACH_M) or (not on and ahead < WAVE_AHEAD_M):
		_wave_reset(side)
		return false
	var fingers := (-gx.basis.z).normalized()
	var palm := (gx.basis.x if side == "left" else -gx.basis.x).normalized()
	var face := (-rel).normalized() if rel.length() > 0.001 else Vector3.BACK
	# the raised hello (a started wave keeps it with wider limits)
	var posture: bool = up > -(WAVE_KEEP_BELOW_HEAD_M if on else WAVE_BELOW_HEAD_M) \
		and fingers.dot(Vector3.UP) > (WAVE_KEEP_UP_DOT if on else WAVE_UP_DOT) \
		and palm.dot(face) < (WAVE_KEEP_PALM_DOT if on else WAVE_PALM_DOT)
	# the swings: the hand's sideways position, the way its fingers point, its palm (a low hand needs bigger ones)
	var low := up < -WAVE_BELOW_HEAD_M
	var fac := WAVE_LOW_FACTOR if low else 1.0
	var sig: Dictionary = st["sig"]
	var vals := {"x": rel.dot(right) / ws, "tilt": fingers.dot(right), "roll": palm.dot(right)}
	var thr := {"x": WAVE_SWING_M, "tilt": WAVE_TILT, "roll": WAVE_ROLL}
	var most := 0
	var via := ""
	for k in vals:
		if _wave_track(sig[k], float(vals[k]), float(thr[k]) * fac):
			st["last"] = t_alive
		var n := (sig[k]["swings"] as Array).size()
		if n > most:
			most = n
			via = "swinging" if k == "x" else ("wrist" if k == "roll" else "hand turning")
	var why := ""
	if on:
		# going on: any swing within WAVE_KEEP_S or the posture; the height itself does not matter
		if t_alive - float(st["last"]) > WAVE_KEEP_S and not posture:
			on = false
			for k in sig:
				(sig[k]["swings"] as Array).clear()
			st["since"] = -1.0
	else:
		if posture:
			if float(st["since"]) < 0.0:
				st["since"] = t_alive
			if t_alive - float(st["since"]) >= WAVE_HOLD_S - 0.001:
				on = true
				why = "raised hand"
		else:
			st["since"] = -1.0
		if not on and most >= (WAVE_SWINGS_LOW if low else WAVE_SWINGS):
			on = true
			why = via
	if on != bool(st["on"]):
		print("VRBoot: ", side, " hand: ", ("waving (" + why + ")") if on else "wave ended")
	st["on"] = on
	wave_s[side] = st
	return on

# (iteration 109: NO raised hand needed any more - see `posture` below.) (iteration 104, 105, 106) The raised hello (hand up, fingers up, palm not to the face) with the thumb PRESSED down on a button (A / B, X / Y): the victory sign.
# It starts when the posture (the wider limits of a started wave) and the press have lasted VICTORY_HOLD_S, then STAYS: the thumb may let go of the button
# (a controller cannot hold a thumb down for long); it ends when the posture is lost for VICTORY_LOSE_S, when a finger goes on the trigger or the grip (or an
# item is taken, the pointer is used ...), or with a new press of a thumb button (after VICTORY_TOGGLE_S; the press has to be let go before it can start
# again). Every other sensed finger as for a V: grip up, index off the trigger. (104 took a thumb that only touched a button; 105 needed the button kept
# pressed for as long as the sign lasted and the strict start limits: the log of the 105 match shows it flickering on and off.)
func _victory_gesture(hh: Hand, trig: bool, touch := false) -> bool:
	var side := hh.side
	var st: Dictionary = victory_s.get(side, {})
	var was_on := bool(st.get("on", false))
	var allowed := not hh.holding and not hh.grip_only and not trig and not hh.trig_sq and not touch \
		and not hh.near_poke and not ui_active and not help_hover and not pause_open and not grip_room_open and not hand_cfg_on \
		and xr_cam != null and is_instance_valid(xr_cam) and not bool(flip_latch.get(side, false))
	if not allowed:
		if was_on:
			print("VRBoot: ", side, " hand: victory sign ended")
		victory_s.erase(side)
		return false
	var press := hh.thumb_press
	if st.is_empty() or t_alive - float(st["t"]) > WAVE_GAP_S:
		st = {"t": t_alive, "since": -1.0, "on": false, "lost": -1.0, "rel": false, "t_on": 0.0, "prev": press, "block": false}
	st["t"] = t_alive
	var on := bool(st["on"])
	var posture := true                                # (iteration 109) the victory sign needs no raised or turned hand any more: the thumb button, the open grip and the free index finger are the sign
	if bool(st["block"]):
		if not press:
			st["block"] = false
		st["prev"] = press
		victory_s[side] = st
		return false
	if on:
		if not press:
			st["rel"] = true
		elif bool(st["rel"]) and not bool(st["prev"]) and t_alive - float(st["t_on"]) >= VICTORY_TOGGLE_S:
			on = false                                 # a new press of a thumb button
			st["block"] = true
			st["since"] = -1.0
			print("VRBoot: ", side, " hand: victory sign ended (thumb button pressed again)")
		if on:
			if posture:
				st["lost"] = -1.0
			elif float(st["lost"]) < 0.0:
				st["lost"] = t_alive
			elif t_alive - float(st["lost"]) >= VICTORY_LOSE_S - 0.001:
				on = false
				st["since"] = -1.0
	elif press and posture:
		if float(st["since"]) < 0.0:
			st["since"] = t_alive
		if t_alive - float(st["since"]) >= VICTORY_HOLD_S - 0.001:
			on = true
			st["t_on"] = t_alive
			st["rel"] = false
			st["lost"] = -1.0
	else:
		st["since"] = -1.0
	if on != bool(st["on"]) and not bool(st["block"]):
		print("VRBoot: ", side, " hand: ", "victory sign" if on else "victory sign ended")
	st["on"] = on
	st["prev"] = press
	victory_s[side] = st
	return on

# (iteration 106) The hands-up pose: both hands up and open. One hand: no grip, nothing held, the trigger not touched, no button pressed, no finger pointing
# at something; its height no lower than HANDSUP_ABOVE_M under the eyes (a pose that has started: HANDSUP_KEEP_ABOVE_M), not further than HANDSUP_REACH_M,
# the fingers at least a little up.
func _handsup_hand_ok(h: Hand, on: bool) -> bool:
	if h == null or h.grip == null or xr_cam == null or not is_instance_valid(xr_cam):
		return false
	if h.holding or h.grip_only or h.trig_sq or h.trigger_down or h.thumb_press or h.near_poke or _trig_touch(h):
		return false
	if h.grip.get_float("trigger") > 0.6:
		return false
	var gx := h.grip.global_transform
	var ws := maxf(world_scale, 0.0001)
	var rel := gx.origin - xr_cam.global_transform.origin
	if rel.length() / ws > HANDSUP_REACH_M:
		return false
	if rel.y / ws < (HANDSUP_KEEP_ABOVE_M if on else HANDSUP_ABOVE_M):
		return false
	return (-gx.basis.z).normalized().dot(Vector3.UP) > (HANDSUP_KEEP_UP_DOT if on else HANDSUP_UP_DOT)

func _handsup_update() -> void:
	var on := bool(handsup_s.get("on", false))
	var allowed := left_hand != null and right_hand != null and not ui_active and not help_hover and not pause_open and not grip_room_open and not hand_cfg_on
	var ok := allowed and _handsup_hand_ok(left_hand, on) and _handsup_hand_ok(right_hand, on)
	if handsup_s.is_empty():
		handsup_s = {"since": -1.0, "on": false, "lost": -1.0}
	if on:
		if ok:
			handsup_s["lost"] = -1.0
		elif not allowed:
			on = false
		elif float(handsup_s["lost"]) < 0.0:
			handsup_s["lost"] = t_alive
		elif t_alive - float(handsup_s["lost"]) >= HANDSUP_LOSE_S - 0.001:
			on = false
	elif ok:
		if float(handsup_s["since"]) < 0.0:
			handsup_s["since"] = t_alive
		if t_alive - float(handsup_s["since"]) >= HANDSUP_HOLD_S - 0.001:
			on = true
			handsup_s["lost"] = -1.0
	else:
		handsup_s["since"] = -1.0
	if on != bool(handsup_s["on"]):
		print("VRBoot: hands up" if on else "VRBoot: hands up ended")
		if not on:
			handsup_s["since"] = -1.0
	handsup_s["on"] = on

# Every frame the pose is chosen, for each hand (the pose itself is looked at once per frame, for both).
func _handsup_gesture(hh: Hand) -> bool:
	if hh != left_hand and hh != right_hand:
		return false
	if handsup_key != t_alive:
		handsup_key = t_alive
		_handsup_update()
	return bool(handsup_s.get("on", false))

# The raised posture of the hello: in front of the head within reach, not lower than WAVE_BELOW_HEAD_M under the eyes, fingers up, palm not to the face (a
# hello that has started: the wider WAVE_KEEP_* limits).
func _hello_posture(hh: Hand, on: bool) -> bool:
	var cam := xr_cam.global_transform
	var gx := hh.grip.global_transform
	var ws := maxf(world_scale, 0.0001)
	var rel := gx.origin - cam.origin
	var fwd := -cam.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length() > 0.001 else Vector3.FORWARD
	if rel.length() / ws > (WAVE_KEEP_REACH_M if on else WAVE_REACH_M) or (not on and rel.dot(fwd) / ws < WAVE_AHEAD_M):
		return false
	var fingers := (-gx.basis.z).normalized()
	var palm := (gx.basis.x if hh.side == "left" else -gx.basis.x).normalized()
	var face := (-rel).normalized() if rel.length() > 0.001 else Vector3.BACK
	return rel.y / ws > -(WAVE_KEEP_BELOW_HEAD_M if on else WAVE_BELOW_HEAD_M) \
		and fingers.dot(Vector3.UP) > (WAVE_KEEP_UP_DOT if on else WAVE_UP_DOT) \
		and palm.dot(face) < (WAVE_KEEP_PALM_DOT if on else WAVE_PALM_DOT)
