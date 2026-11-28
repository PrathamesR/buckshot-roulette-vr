# Multiplayer by hand: items out of the briefcase, using items with the single-player gestures, the shotgun aimed by hand
# (Part of the Buckshot Roulette VR mod. Chain position 38: this file extends 37_mp.gd; see src/README.md.)
extends "37_mp.gd"

# (iteration 49) The user: "physical interactions instead of the laser pointer; reuse the single-player interactions".
#   briefcase: squeeze on it -> the game's grab request; the item it hands out comes into that hand (its own glide is stopped);
#              let go over a free slot -> the game's place request (it glides from your hand onto the slot); let go
#              elsewhere -> it floats back to where the game shows it, squeeze it to take it again.
#   jammer, indicator remote (the multiplayer-only items): squeeze one on your turn, pull the trigger -> the game's use request.
# (iteration 51) The single-player items and the shotgun are in 39_mp_items.gd: they are used exactly as in single player.
# The laser is off in a match (pause menu: "MP laser" to have it back).

const MPH_SLOT_M := 0.20                           # a free slot this close (real metres) to the held item takes it when you let go
const MPH_AIM_DEG := 25.0                          # the gun points within this angle of a player = that player

var mph_node: Node3D = null
var mph_copy: Node3D = null         # (iteration 107) an item out of the box is held as the single-player copy laid on the game's model (grips are made for that one)
var mph_copy_rel := Transform3D.IDENTITY   # ...the game's model in the copy's frame (the game's model follows the copy unseen, it is placed from where it is)
var mph_name := ""
const MPI_HOLD_K := {"inverter": 1.12, "jammer": 1.2}   # (iteration 57) in the hand a bit bigger than the multiplayer model (inverter: the single-player size); (58) the jammer half as big again, its buttons further apart

const MPJ_AUTO_ON := false                     # (iteration 93) off: the jammer is used like the other items (trigger, or its confirm button with the other hand); letting go puts it back. (67 had it switch on by itself after MPJ_ON_S, which left no way to put it down.)
const MPJ_ON_S := 0.25                         # (iteration 67) the jammer is switched on this long after it is taken
const MPH_PRESS_S := 0.12                        # (iteration 59) a pressed button stays down this long before the item is used
const MPH_PRESS_DEPTH := 0.03                     # ...this far (item units: about 2 mm)

var mph_press_t := -1.0
var mph_press_how := ""
var mph_thumb_was := true
var mph_btn: Node3D = null
var mph_btn_home := Vector3.ZERO
var mph_scale := Vector3.ONE
var mpj_rel_next := Transform3D.IDENTITY  # (iteration 58) the jammer's place in the hand at its in-hand size, for 39 _mpj_begin
var mph_home := Transform3D.IDENTITY   # (items: its place on the table, global)
var mph_t := 0.0
var mph_slot: Node = null          # the slot branch the item would go into
var mph_trig := {}                 # side -> trigger down last frame

# (iteration 91) The multiplayer remote is powered on by hand: three of its buttons, picked at random, glow one after the other and the OTHER hand has to
# press each glowing one with a fingertip (the others do nothing, a wrong press only buzzes). After the third the remote's light comes on and the item is
# used (the game's use request, as before). The trigger and the thumb no longer use it. A model with too few separate buttons keeps the old ways.
const MPR_STEPS := 3                               # the glowing buttons to press, in order
const MPR_MIN_BUTTONS := 4                         # fewer separate button meshes than this found: an unknown model, the old ways (trigger, thumb, fingertip)
const MPR_GRACE_S := 0.5                           # no press counts in the first moments after the remote is taken
const MPR_PRESS_S := 0.16                          # a pressed button stays down this long
const MPR_DEPTH := 0.03                            # ...and goes down this far (item units)
const MPR_ON_S := 0.55                             # the light is on this long before the remote is used

var mpr_inst: Node3D = null         # the remote the sequence belongs to
var mpr_btns: Array = []            # its button meshes
var mpr_led: MeshInstance3D = null  # its light, if the model has one
var mpr_seq: Array = []             # indexes into mpr_btns: the buttons to press, in order
var mpr_step := 0
var mpr_saved := {}                 # mesh -> its material_override before the glow
var mpr_home := {}                  # mesh -> its position before it was pressed
var mpr_down := {}                  # mesh -> seconds it stays down
var mpr_mat: StandardMaterial3D = null
var mpr_inside := -1                # the button the fingertip was in last frame
var mpr_on_t := -1.0                # >= 0: the light is on and the remote is used when this runs out
var mpr_clock := 0.0
var mpr_rng := RandomNumberGenerator.new()

func _mph_trig_edge(hh: Hand) -> bool:
	var down: bool = hh.grip.get_float("trigger") > 0.6
	var was: bool = bool(mph_trig.get(hh.side, false))
	mph_trig[hh.side] = down
	return down and not was

# ---- the game's own message text (iteration 93) -------------------------------------------------------------------------
# The burner phone's message ("FIFTH SHELL ... LIVE") is written by the game on its 2D screen layer (MP_Dialogue's label), which the headset never draws
# (the floating panel is off in a match). So the label is watched here and its text is put in front of your eyes while the game shows it and for MPD_HOLD_S
# after. If the game's label never showed up when the host answered the phone, the same text is made here from the game's own words (GetBurnerPhoneString).
const MPD_HOLD_S := 5.0
const MPD_FALLBACK_S := 1.2
var mpd_text := ""
var mpd_t := 0.0
var mpd_seen := false
var mpd_wait := -1.0

func _mpd_label() -> Label:
	if not _mp_ok():
		return null
	var d = mp_props.get("dialogue")
	if d == null or not is_instance_valid(d):
		return null
	var l = d.get("dialogueUI")
	if l is Label and is_instance_valid(l):
		return l as Label
	return null

# The host has answered the use of the phone: from here the message is due.
func _mpd_phone_answered() -> void:
	mpd_wait = MPD_FALLBACK_S
	mpd_seen = false

func _mpd_phone_text() -> String:
	var bp = mp_props.get("burner_phone") if _mp_ok() else null
	var gs = _mp_game_state()
	if bp == null or not is_instance_valid(bp) or gs == null or not bp.has_method("GetBurnerPhoneString"):
		return ""
	return str(bp.call("GetBurnerPhoneString", int(gs.get("MAIN_phone_verbal_index")), str(gs.get("MAIN_phone_verbal_shell"))))

func _mpd_tick(delta: float) -> void:
	var lab := _mpd_label()
	if lab != null and lab.visible and lab.text.strip_edges() != "":
		if lab.text != mpd_text or mpd_t <= 0.0:
			print("VRBoot: [mp] the game's message is shown in front of you: ", lab.text.replace("\n", " / "))
		mpd_text = lab.text
		mpd_t = MPD_HOLD_S
		mpd_seen = true
	elif mpd_wait >= 0.0:
		mpd_wait -= delta
		if mpd_wait < 0.0 and not mpd_seen:
			var tx := _mpd_phone_text()
			if tx != "":
				mpd_text = tx
				mpd_t = MPD_HOLD_S + 1.5
				print("VRBoot: [mp] the game's phone label did not show: the message is made from its words: ", tx.replace("\n", " / "))
	if mpd_wait < 0.0 or mpd_seen:
		mpd_wait = -1.0
	if lab == null or not lab.visible:
		mpd_t = maxf(mpd_t - delta, 0.0)
	if mpd_t > 0.0 and mpd_text != "":
		_hint_front(mpd_text.to_upper(), 1.1)

func _mph_update(delta: float) -> void:
	if not _in_mp_match() or not _mp_ok():
		_mph_end(false, "left the match")
		_mph_gun({})
		mpd_t = 0.0
		mpd_wait = -1.0
		return
	_mpd_tick(delta)
	var edges := {}
	for h in [left_hand, right_hand]:
		var hh: Hand = h
		edges[hh.side] = hh.was_active and _mph_trig_edge(hh)
	_mph_case_watch()
	match mph_mode:
		"case":
			_mph_case_tick(delta)
		"item":
			_mph_item_tick(delta, bool(edges.get(mph_hand.side, false)) if mph_hand != null else false)
	_mph_gun(edges)

# ---- the briefcase ----------------------------------------------------------------------------------------------------
# The game handed out an item (after a squeeze or a laser click on the briefcase): it comes into the hand that squeezed.
func _mph_case_watch() -> void:
	# (iteration 122) the waits for the host: the item out of the briefcase, the item onto a slot
	var placing: bool = mp_props.get("is_holding_item_to_place") == true
	if mp_case_ask_t >= 0.0:
		if placing or mph_mode != "" or t_alive - mp_case_ask_t > 15.0:
			mp_case_ask_t = -1.0
		else:
			_net_wait("the item from the box")
	if mp_grid_ask_t >= 0.0:
		if not placing or t_alive - mp_grid_ask_t > 15.0:
			mp_grid_ask_t = -1.0
		else:
			_net_wait("the item onto the table")
	if mph_mode != "" or not placing:
		return
	var imgr = mp_props.get("item_manager")
	var inst = imgr.get("active_instance") if imgr != null else null
	if not (inst is Node3D) or not is_instance_valid(inst):
		return
	var hh: Hand = null
	for h in [right_hand, left_hand]:
		var c: Hand = h
		if c.was_active and c.grip_sq and not c.holding and (_tip_distance_node(inst, c) <= MP_GRAB_M * world_scale * 2.5 or c == mp_case_hand):
			hh = c
			break
	if hh == null:
		return
	var sl = inst.get_child(2) if inst.get_child_count() > 2 else null
	if sl != null:
		sl.call("StopLerp")
	_mph_take(hh, inst, "case")

func _tip_distance_node(n: Node3D, hh: Hand) -> float:
	var reach := hh.grip.global_transform * (Vector3(0.0, 0.0, -0.05) * world_scale)
	var bb := _item_local_aabb(n)
	if bb.size.x < 0.0:
		return reach.distance_to(n.global_position)
	return _point_box_dist(n.global_transform.affine_inverse() * reach, bb) * n.global_transform.basis.get_scale().x

func _mph_take(hh: Hand, inst: Node3D, how: String) -> void:
	mph_mode = how
	mph_hand = hh
	mph_node = inst
	mph_scale = inst.scale
	mph_home = inst.global_transform
	mph_t = 0.0
	mph_slot = null
	var br: Node = inst.get_child(1) if inst.get_child_count() > 1 else null
	var raw := str(br.get("itemName")) if br != null else ""
	mph_name = raw
	var ind: Node = inst.get_child(0) if inst.get_child_count() > 0 else null
	if ind != null:
		ind.set("lerpEnabled", false)
	item_home = inst.transform
	item_hand = hh                                     # (only for the hold set-up below; the single-player carry stays off)
	# (iteration 107) the cigarette pack and the magnifier of the box lie turned against the single-player ones (the magnifier along x, not y), so the
	# grips made for the single-player ones sat wrong: they are held as the single-player copy, laid on the game's model, as your items on the table are
	mph_copy = null
	var hold: Node3D = inst
	var hold_name := raw
	if how == "case":
		var cp := _mph_copy_make(inst, raw)
		if cp != null and cp.get_child_count() > 1:
			mph_copy = cp
			mph_copy_rel = inst.global_transform.affine_inverse() * cp.global_transform
			hold = cp
			hold_name = str(cp.get_child(1).get("itemName"))
			inst.visible = false
	_item_hold_begin(hold, hold_name)
	mph_dealer_hand = hh if inv_dealer else null       # (iteration 59) the remote: the dealer's phone hand
	mph_press_t = -1.0
	mph_thumb_was = true
	if MPI_HOLD_K.has(raw):
		item_scale *= float(MPI_HOLD_K[raw])           # (iteration 58: the jammer) bigger in the hand than the table model
	item_hand = null
	item_t = 0.0
	hh.holding = true
	hh.grip.trigger_haptic_pulse("haptic", 0.0, 0.6, 0.08, 0.0)
	print("VRBoot: [mp] ", hh.side, " hand holds '", raw, "' (", how, ")")

# Let go of what the hand holds. restore: back where it was (its slot / the game's spot by the briefcase).
func _mph_end(restore: bool, why: String) -> void:
	if mph_mode == "":
		return
	var inst := mph_node
	if mph_copy != null:
		if is_instance_valid(mph_copy):
			mph_copy.queue_free()
		mph_copy = null
		if inst != null and is_instance_valid(inst):
			inst.visible = true
	if inst != null and is_instance_valid(inst) and not inst.is_queued_for_deletion():
		inst.scale = mph_scale
		if restore:
			if mph_mode == "item":
				inst.global_transform = mph_home
			else:
				var imgr = mp_props.get("item_manager") if _mp_ok() else null
				var res = imgr.get("active_res") if imgr != null else null
				var sl = inst.get_child(2) if inst.get_child_count() > 2 else null
				if res != null and sl != null:
					inst.scale = mph_scale
					sl.call("StartLerp", inst.transform.origin, res.get("pos_out_briefcase_local"), inst.rotation_degrees, res.get("rot_out_briefcase_local"))
			var ind: Node = inst.get_child(0) if inst.get_child_count() > 0 else null
			if ind != null:
				ind.set("lerpEnabled", true)
	if mph_hand != null:
		mph_hand.holding = false
	_mph_dealer_off()
	_mph_button_down(false)
	_mpr_reset()
	print("VRBoot: [mp] hand lets go of '", mph_name, "' (", why, ")")
	mph_mode = ""
	mph_hand = null
	mph_node = null
	mph_slot = null

func _mph_case_tick(delta: float) -> void:
	var hh := mph_hand
	var inst := mph_node
	if inst == null or not is_instance_valid(inst) or hh == null or not hh.was_active:
		_mph_end(false, "lost it")
		return
	if not (mp_props.get("is_holding_item_to_place") == true):
		_mph_end(false, "the game placed it")         # (a laser click on a slot, or the game's timeout)
		return
	mph_t += delta
	item_t = mph_t
	var held: Node3D = inst
	if mph_copy != null and is_instance_valid(mph_copy):
		held = mph_copy
		inst.visible = false
	_item_hold_apply(hh, held)
	if held != inst:
		inst.global_transform = held.global_transform * mph_copy_rel.affine_inverse()       # (the game's model rides along, unseen)
	# the nearest free slot (the game's grid branches that it allows now)
	var best: Node = null
	var best_d := MPH_SLOT_M * world_scale
	for b in mp_branches:
		var br: Node = b
		if str(br.get("interactionAlias")) != "item grid" or not _mp_allowed(br):
			continue
		var d := _tip_distance(br, inst.global_position)
		if d < best_d:
			best_d = d
			best = br
	if best != mph_slot:
		mph_slot = best
		if best != null:
			hh.grip.trigger_haptic_pulse("haptic", 0.0, 0.25, 0.04, 0.0)
	if best != null:
		_pk_face(best)
	if mph_t >= 0.3 and not hh.grip_sq:
		if mph_slot != null:
			var idx := int(mph_slot.get("grid_index"))
			inst.scale = mph_scale
			if mph_copy != null:
				if is_instance_valid(mph_copy):
					mph_copy.queue_free()
				mph_copy = null
				inst.visible = true
			var imgr = mp_props.get("item_manager")
			hh.holding = false
			_mph_dealer_off()                          # (iteration 61) the remote's dealer hand shape ends here too
			mph_mode = ""
			mph_hand = null
			mph_node = null
			print("VRBoot: [mp] item put on slot ", idx)
			imgr.call("PlaceItemRequest", idx)
		else:
			_mph_end(true, "not over a free slot")

# ---- your items --------------------------------------------------------------------------------------------------------
# Called from _mp_hands (37) for a squeeze on an "item" branch the game allows now.
func _mph_item_take(hh: Hand, br: Node) -> bool:
	if mph_mode != "" or hh.holding:
		return true
	var inst := br.get_parent() as Node3D
	if inst == null:
		return false
	_mph_take(hh, inst, "item")
	return true

func _mph_item_tick(delta: float, trig_edge: bool) -> void:
	var hh := mph_hand
	var inst := mph_node
	if inst == null or not is_instance_valid(inst) or hh == null or not hh.was_active:
		_mph_end(false, "lost it")
		return
	var br: Node = inst.get_child(1) if inst.get_child_count() > 1 else null
	if br == null or not _mp_allowed(br):
		_mph_end(true, "the game does not allow it now")
		return
	mph_t += delta
	item_t = mph_t
	_item_hold_apply(hh, inst)
	if not hh.grip_sq and mph_t >= 0.2:
		_mph_end(true, "put back")
		return
	# (iteration 91) the remote: the glowing buttons, pressed with the other hand
	if inst.get_node_or_null("mesh_indicator remote") != null:
		if mpr_inst != inst:
			_mpr_begin(inst)
		if mpr_btns.size() >= MPR_MIN_BUTTONS:
			_mpr_tick(hh, inst, delta)
			return
	# (iteration 59) a pressed button goes down, clicks, and the item is used a moment later (so you see and feel the press)
	if mph_press_t >= 0.0:
		mph_press_t -= delta
		if mph_press_t < 0.0:
			_mph_use(hh, inst, mph_press_how)
		return
	if trig_edge:
		_mph_use(hh, inst, "trigger")
		return
	# (iteration 67) the jammer switches on as soon as it is in your hand (from the table; from the briefcase it is put down)
	if MPJ_AUTO_ON and mph_name == "jammer" and mph_mode == "item" and mph_t >= MPJ_ON_S:
		_mph_use(hh, inst, "switched on when taken")
		return
	# (iteration 59) the remote like a TV remote: the holding hand's thumb presses its button (A / X or B / Y)
	var thumb := hh.ax_down or hh.by_down
	var th_edge := thumb and not mph_thumb_was and mph_t >= 0.25
	mph_thumb_was = thumb
	if th_edge and inst.get_node_or_null("mesh_indicator remote/indicator remote button parent") != null:
		_mph_press(hh, hh, inst, "button pressed with the thumb")
		return
	# (iteration 57) press its buttons with the other hand's fingertip (remote: any of its buttons; jammer: its confirm button)
	var other: Hand = right_hand if hh == left_hand else left_hand
	var pb := _mph_press_box(inst)
	if pb.size.x >= 0.0 and other != null and other.was_active and not other.holding:
		var ws := world_scale
		var d := _point_box_dist(_hand_tip(other), pb)
		if d <= MP_NEAR_M * ws:
			other.near_poke = true
			poke_boxes.append(pb)
		if d <= MP_FINGER_M * ws:
			_mph_press(hh, other, inst, "button pressed with the other hand")

func _mph_press(hh: Hand, presser: Hand, inst: Node3D, how: String) -> void:
	presser.grip.trigger_haptic_pulse("haptic", 0.0, 0.8, 0.06, 0.0)
	if presser != hh:
		hh.grip.trigger_haptic_pulse("haptic", 0.0, 0.3, 0.04, 0.0)
	mph_press_how = how
	mph_press_t = MPH_PRESS_S
	_mph_button_down(true)

# The pressed button(s) sink into the item while pressed.
func _mph_button_down(on: bool) -> void:
	if on:
		var inst := mph_node
		if inst == null or not is_instance_valid(inst):
			return
		var n := inst.get_node_or_null("mesh_indicator remote/indicator remote button parent") as Node3D
		if n == null:
			n = inst.get_node_or_null("mesh_jammer/jammer button_confirm") as Node3D
		if n == null:
			return
		mph_btn = n
		mph_btn_home = n.position
		n.position = mph_btn_home + Vector3(0.0, -MPH_PRESS_DEPTH, 0.0)
	elif mph_btn != null:
		if is_instance_valid(mph_btn):
			mph_btn.position = mph_btn_home
		mph_btn = null

func _mph_dealer_off() -> void:
	if mph_dealer_hand != null:
		mph_dealer_hand = null
		inv_dealer = false
		dealer_key = ""
		dealer_sp = {}

# The buttons of a multiplayer-only item (world box), or an empty box.
func _mph_press_box(inst: Node3D) -> AABB:
	var n: Node = inst.get_node_or_null("mesh_indicator remote/indicator remote button parent")
	if n == null:
		n = inst.get_node_or_null("mesh_jammer/jammer button_confirm")
	if n is Node3D:
		return _node_world_aabb(n as Node3D, false).grow(0.004 * world_scale)
	var out := AABB()
	out.size = Vector3(-1.0, -1.0, -1.0)
	return out

func _mph_use(hh: Hand, inst: Node3D, how: String) -> void:
	_mph_button_down(false)
	_mpr_reset()
	if mph_name != "jammer":
		_mph_dealer_off()                          # (iteration 67: the jammer stays in the same hand shape while in use)
	var mj := inst.get_node_or_null("mesh_jammer") as Node3D
	mpj_rel_next = hh.grip.global_transform.affine_inverse() * mj.global_transform if mj != null else Transform3D.IDENTITY
	inst.scale = mph_scale
	var ii = mp_props.get("item_interaction")
	var stealing: bool = mp_props.get("is_stealing_item") == true
	hh.holding = false
	hh.grip.trigger_haptic_pulse("haptic", 0.0, 0.7, 0.1, 0.0)
	print("VRBoot: [mp] used '", mph_name, "' by hand (", how, ")", " - stolen" if stealing else "")
	var used := mph_name
	mph_mode = ""
	mph_hand = null
	mph_node = null
	if ii != null:
		ii.call("InteractWithItemRequest", inst, stealing)
		_mpi_wait_on(inst, used, stealing)             # (iteration 57) the game's item stays hidden while the game uses it
		if used == "jammer":
			_mpj_begin(hh, inst)                       # the jammer's screen and buttons stay in your hand

# ---- the remote's buttons (iteration 91) ------------------------------------------------------------------------------------------
func _mpr_is_led(n: Node) -> bool:
	var parts := n.name.to_lower().replace("_", " ").replace("-", " ").split(" ", false)
	return "led" in parts

# Looks at the remote's model and picks the buttons to press. Leaves mpr_btns short when the model is not what is expected.
func _mpr_begin(inst: Node3D) -> void:
	_mpr_reset()
	mpr_inst = inst
	var all: Array = []
	var body := inst.get_node_or_null("mesh_indicator remote")
	if body != null:
		_collect_meshes(body, all)
	var bp := inst.get_node_or_null("mesh_indicator remote/indicator remote button parent")
	var inbp: Array = []
	if bp != null:
		_collect_meshes(bp, inbp)
	for m in all:
		if _mpr_is_led(m):
			mpr_led = m
			break
	for m in inbp:
		if m != mpr_led:
			mpr_btns.append(m)
	if mpr_btns.size() < MPR_MIN_BUTTONS:
		print("VRBoot: [mp] the remote has ", mpr_btns.size(), " separate buttons: pressed the old way")
		mpr_btns.clear()
		mpr_led = null
		return
	mpr_rng.randomize()
	var pool: Array = []
	for i in mpr_btns.size():
		pool.append(i)
	mpr_seq.clear()
	for k in mini(MPR_STEPS, pool.size()):
		var j := mpr_rng.randi_range(0, pool.size() - 1)
		mpr_seq.append(pool[j])
		pool.remove_at(j)
	mpr_step = 0
	mpr_inside = -1
	mpr_on_t = -1.0
	mpr_clock = 0.0
	if mpr_mat == null:
		mpr_mat = StandardMaterial3D.new()
		mpr_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	print("VRBoot: [mp] the remote: ", mpr_btns.size(), " buttons, to press in order: ", mpr_seq, " light ", "found" if mpr_led != null else "none")

func _mpr_glow(i: int, on: bool) -> void:
	if i < 0 or i >= mpr_btns.size():
		return
	var m: MeshInstance3D = mpr_btns[i]
	if m == null or not is_instance_valid(m):
		return
	if on:
		if not mpr_saved.has(m):
			mpr_saved[m] = m.material_override
		m.material_override = mpr_mat
	elif mpr_saved.has(m):
		m.material_override = mpr_saved[m]
		mpr_saved.erase(m)

func _mpr_sink(i: int, on: bool) -> void:
	var m: MeshInstance3D = mpr_btns[i]
	if m == null or not is_instance_valid(m):
		return
	if on:
		if not mpr_home.has(m):
			mpr_home[m] = m.position
		m.position = (mpr_home[m] as Vector3) + Vector3(0.0, -MPR_DEPTH, 0.0)
		mpr_down[m] = MPR_PRESS_S
	elif mpr_home.has(m):
		m.position = mpr_home[m]
		mpr_home.erase(m)
		mpr_down.erase(m)

func _mpr_tick(hh: Hand, inst: Node3D, delta: float) -> void:
	var ws := world_scale
	mpr_clock += delta
	# the buttons that were pressed come back up
	for m in mpr_down.keys():
		mpr_down[m] = float(mpr_down[m]) - delta
		if float(mpr_down[m]) <= 0.0:
			var i := mpr_btns.find(m)
			if i >= 0:
				_mpr_sink(i, false)
			else:
				mpr_down.erase(m)
	var other: Hand = right_hand if hh == left_hand else left_hand
	# the light is on: a moment, then the remote is used
	if mpr_on_t >= 0.0:
		mpr_on_t -= delta
		if mpr_on_t < 0.0:
			_tut_done("mp_remote")                      # (iteration 93) it has been switched on with its buttons once
			_mph_use(hh, inst, "powered on with its buttons")
		return
	var target: int = int(mpr_seq[mpr_step])
	# the glow: the next button pulses between lime and white
	mpr_mat.albedo_color = UI_LIME.lerp(Color(1, 1, 1), 0.5 + 0.5 * sin(mpr_clock * 7.0))
	_mpr_glow(target, true)
	var at: Vector3 = inst.global_position + Vector3.UP * (0.16 * ws)
	_hint_tut("mp_remote", "PRESS THE GLOWING BUTTON\n" + str(mpr_step + 1) + " OF " + str(mpr_seq.size()), at, 0.8)    # (iteration 93) a tutorial word: only while the tutorial messages are on
	if other == null or not other.was_active or other.holding:
		mpr_inside = -1
		return
	var tip := _hand_tip(other)
	var best := -1
	var best_d := MP_FINGER_M * ws
	for i in mpr_btns.size():
		var m: MeshInstance3D = mpr_btns[i]
		if m == null or not is_instance_valid(m):
			continue
		var d := _point_box_dist(tip, _node_world_aabb(m, false))
		if d <= best_d:
			best_d = d
			best = i
	var tbox := _node_world_aabb(mpr_btns[target], false).grow(0.004 * ws)
	if tbox.size.x >= 0.0 and _point_box_dist(tip, tbox) <= MP_NEAR_M * ws:
		other.near_poke = true
		poke_boxes.append(tbox)
	var fresh := best != mpr_inside
	mpr_inside = best
	if best < 0 or not fresh or mph_t < MPR_GRACE_S:
		return
	_mpr_sink(best, true)
	if best == target:
		_mpr_glow(target, false)
		mpr_step += 1
		other.grip.trigger_haptic_pulse("haptic", 0.0, 0.8, 0.06, 0.0)
		hh.grip.trigger_haptic_pulse("haptic", 0.0, 0.3, 0.04, 0.0)
		print("VRBoot: [mp] remote: button ", best, " pressed (", mpr_step, " of ", mpr_seq.size(), ")")
		if mpr_step < mpr_seq.size():
			_mpr_glow(int(mpr_seq[mpr_step]), true)            # the next one glows at once
		if mpr_step >= mpr_seq.size():
			mpr_on_t = MPR_ON_S
			if mpr_led != null:
				if not mpr_saved.has(mpr_led):
					mpr_saved[mpr_led] = mpr_led.material_override
				var lm := StandardMaterial3D.new()
				lm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				lm.albedo_color = UI_LIME
				mpr_led.material_override = lm
			hh.grip.trigger_haptic_pulse("haptic", 0.0, 0.7, 0.1, 0.0)
			print("VRBoot: [mp] remote: powered on")
	else:
		other.grip.trigger_haptic_pulse("haptic", 0.0, 0.25, 0.05, 0.0)       # a wrong one: only a buzz

# Everything the sequence changed on the remote is put back (it is the game's own node).
func _mpr_reset() -> void:
	for m in mpr_saved.keys():
		if m != null and is_instance_valid(m):
			(m as MeshInstance3D).material_override = mpr_saved[m]
	for m in mpr_home.keys():
		if m != null and is_instance_valid(m):
			(m as MeshInstance3D).position = mpr_home[m]
	mpr_saved.clear()
	mpr_home.clear()
	mpr_down.clear()
	mpr_btns.clear()
	mpr_seq.clear()
	mpr_led = null
	mpr_inst = null
	mpr_step = 0
	mpr_inside = -1
	mpr_on_t = -1.0

# (The shotgun is in 39_mp_items.gd: _mph_gun, the single-player gun in your hand.)
# The game's own first-person shotgun (and its hand): kept hidden while the gun is in your hand or an item is used.
func _mph_gun_nodes() -> Array:
	var root = mp_props.get("instance_root") if _mp_ok() else null
	if not (root is Node3D):
		return []
	var vis := (root as Node3D).get_node_or_null("shotgun main parent/shotgun secondary parent/shotgun visible model parent") as Node3D
	var hand := (root as Node3D).get_node_or_null("shotgun main parent/shotgun secondary parent/main parent hand_shotgun holding R2DELETE") as Node3D
	return [vis, hand]
