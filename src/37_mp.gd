# Multiplayer (the game's online mode): your seat, the laser and your hands drive the game's own requests
# (Part of the Buckshot Roulette VR mod. Chain position 37: this file extends 36_cuffs.gd; see src/README.md.)
extends "36_cuffs.gd"

# (iteration 44) See MULTIPLAYER.md. In the multiplayer scenes the single-player code stays out (its hooks look for
# single-player nodes). The lobby ("mp_lobby") is handled like the main menu: the game's screen on the floating panel and the
# laser. In a match ("mp_main") you sit at your own seat (the "home" camera socket of your user instance) and:
#   - the laser on a 3D thing + trigger = the game's own left click (MP_InteractionManager.MainInteractionEvent);
#   - a squeeze with your hand on the shotgun, the briefcase intake, a grid slot or an item = the same click on that thing;
#   - a fingertip on a jammer button presses it;
#   - while you choose whom to shoot, the laser's direction (left / forward / right of your seat) is what the game reads
#     from the mouse to turn your character's head.
# The mod never builds or sends a packet: every action goes through the game's own functions, so the host checks it as
# usual and players without the mod see the normal animations.

const MP_GRAB_M := 0.12                            # a hand this close (real metres, controller reach point) to a thing's box can take it (47: 0.07)
const MP_FINGER_M := 0.012                         # a fingertip this close to a jammer button presses it
const MP_NEAR_M := 0.15                            # ...and this close frames it
const MP_LOOK_DEG := 25.0                          # the laser this far left / right of straight ahead = looking left / right
const MP_LOOK_X := {"left": 175.0, "forward": 480.0, "right": 785.0}   # mouse x the game turns into that direction (960 wide)
const MP_HAND_ALIASES := ["shotgun", "item briefcase intake", "item grid", "item"]
const MP_TOUCH_ALIASES := ["jammer button"]

var mp_case_hand: Hand = null      # (iteration 49) the hand that squeezed the briefcase (the item comes into it)

var mph_gun_hand: Hand = null      # (iteration 49) the hand that took the shotgun (it aims)

var mp_props: Node = null          # your own MP_UserInstanceProperties ("user_properties" of the active user instance)

var mp_find_t := 0.0               # next search for your user instance
var mp_branches: Array = []        # the game's click targets in the match (refreshed every second)
var mp_branch_t := 0.0
var mp_sq_down := {}               # hand side -> squeezed last frame
var mp_touch_in := {}              # "side|id" -> the fingertip was on that button last frame
var mp_look_dir := ""
var mp_logged := {}

var mp_miss_log := 25              # (iteration 47) squeezes that missed: logged with the nearest thing

var mp_bot_t := 0.0

var mp_bot_next := {}              # (iteration 47) practice table: socket -> when that placeholder player acts next

# ---- (iteration 45) the practice table: a multiplayer match on your own computer against three placeholder players, using
# the game's own developer switch (GlobalVariables.mp_debugging: the match starts at once, every message is handled locally,
# nothing is sent to Steam). The game makes "you" the instance whose id is 1234, so your Steam id is set to that while you
# are at the practice table and put back as soon as you leave the match. The placeholder players do nothing on their turns:
# the game's turn timer passes their turns (so it is slow, but every part of a match can be tried).
const MP_PRACTICE_ID := 1234

var mp_prac_on := false
var mp_prac_saved_id = 0

var mp_prac_seen := false          # the practice match has been entered (until then the menu is still the scene)

var mp_prac_t := 0.0

func _mp_globals() -> Array:
	return [get_node_or_null("/root/GlobalVariables"), get_node_or_null("/root/GlobalSteam")]

func _mp_practice_allowed() -> bool:
	var g := _mp_globals()
	if g[0] == null or g[1] == null or g[0].get("mp_debugging") == null:
		return false
	var lid = g[1].get("LOBBY_ID")
	return cur_scene != null and (cur_scene.name == "menu" or cur_scene.name == "mp_lobby") and (lid == null or int(lid) == 0)

func _mp_practice_label() -> String:
	if mp_prac_on:
		return "Leave practice table"
	if _mp_practice_allowed():
		return "MP practice table"
	return "MP practice: from the menu"

func _mp_practice_toggle() -> bool:
	if mp_prac_on:
		print("VRBoot: [mp] leaving the practice table")
		_log_flush("leaving the practice table")
		get_tree().change_scene_to_file("res://scenes/menu.tscn")
		return true
	if not _mp_practice_allowed():
		print("VRBoot: [mp] the practice table opens from the main menu or the multiplayer menu, outside a lobby")
		return false
	var g := _mp_globals()
	var gv: Node = g[0]
	var gs: Node = g[1]
	mp_prac_saved_id = gs.get("STEAM_ID")
	mp_prac_on = true
	mp_prac_seen = false
	mp_prac_t = t_alive
	gv.set("mp_debugging", true)
	gs.set("STEAM_ID", MP_PRACTICE_ID)
	var mc = gv.get("active_match_customization_dictionary")
	var dbg = gv.get("debug_match_customization")
	if (mc == null or (mc is Dictionary and (mc as Dictionary).is_empty())) and dbg is Dictionary:
		gv.set("active_match_customization_dictionary", dbg)
	print("VRBoot: [mp] practice table: starting a local match (your Steam id is put back when you leave)")
	get_tree().change_scene_to_file("res://multiplayer/scenes/mp_main.tscn")
	return true

# Called every frame: the practice settings never outlive the practice match.
func _mp_practice_guard() -> void:
	if not mp_prac_on or cur_scene == null:
		return
	if cur_scene.name == "mp_main":
		mp_prac_seen = true
		return
	if not mp_prac_seen and t_alive - mp_prac_t < 20.0:
		return                                     # (still loading the match)
	var g := _mp_globals()
	if g[0] != null:
		g[0].set("mp_debugging", false)
	if g[1] != null:
		g[1].set("STEAM_ID", mp_prac_saved_id)
		g[1].set("HOST_ID", 0)
	mp_prac_on = false
	print("VRBoot: [mp] practice table closed - your Steam id is back")
	_log_flush("practice table closed")

# (iteration 47) The practice table's placeholder players never act (the game has no computer players: its test setup was
# driven from a keyboard), so the match stopped at the item handout. In practice mode only, the mod plays them very simply:
# they take their items out of the briefcase and put them down, and on their turn they pick up the gun and shoot someone
# (a third of the time themselves). Their requests are handed to the game on this computer only (the game's own local
# pipe for its test mode); there is no network in practice mode. Never used in a real match.
func _mp_bots() -> void:
	if not mp_prac_on or not _in_mp_match() or not _mp_ok() or t_alive < mp_bot_t:
		return
	mp_bot_t = t_alive + 0.3
	var im = mp_props.get("intermediary")
	if im == null or not is_instance_valid(im):
		return
	var packets = im.get("packets")
	var gs = im.get("game_state")
	if packets == null or gs == null:
		return
	var all: Array = []
	for n in cur_scene.find_children("user_properties", "", true, false):
		if n.get("socket_number") != null:
			all.append(n)
	var anyone_grabbing := false
	for p in all:
		if (p.get("is_grabbing_items") == true):
			anyone_grabbing = true
	for p in all:
		if (p.get("is_active") == true):
			continue
		var s := int(p.get("socket_number"))
		if t_alive < float(mp_bot_next.get(s, 0.0)):
			continue
		var pk := {}
		if (p.get("is_grabbing_items") == true):
			if not (p.get("is_holding_item_to_place") == true):
				pk = {"packet category": "MP_PacketVerification", "packet alias": "grab item request", "sent_from": "client",
					"packet_id": 17, "sent_from_socket": s}
			else:
				var inv = p.get("user_inventory")
				var free := -1
				if inv is Array:
					for i in (inv as Array).size():
						if (inv[i] as Dictionary).is_empty():
							free = i
							break
				if free >= 0:
					pk = {"packet category": "MP_PacketVerification", "packet alias": "place item request", "sent_from": "client",
						"packet_id": 19, "sent_from_socket": s, "local_grid_index": free}
		elif not anyone_grabbing and int(gs.get("MAIN_active_current_turn_socket")) == s and int(p.get("health_current") if p.get("health_current") != null else 0) > 0:
			if not (p.get("is_holding_shotgun") == true):
				pk = {"packet category": "MP_PacketVerification", "packet alias": "pickup shotgun request", "sent_from": "client",
					"packet_id": 10, "sent_from_socket": s}
			else:                                  # (iteration 48: not "is_shooting": the game sets that on EVERY player at each shot and never clears it)
				var targets: Array = []
				for q in all:
					if int(q.get("socket_number")) != s and int(q.get("health_current") if q.get("health_current") != null else 0) > 0:
						targets.append(int(q.get("socket_number")))
				var tgt := s if (targets.is_empty() or randf() < 0.33) else int(targets[randi() % targets.size()])
				pk = {"packet category": "MP_PacketVerification", "packet alias": "shoot user request", "sent_from": "client",
					"packet_id": 12, "sent_from_socket": s, "socket_to_shoot": tgt}
		if pk.is_empty():
			continue
		mp_bot_next[s] = t_alive + {10: 2.5, 12: 6.0}.get(int(pk["packet_id"]), 1.2)
		_mp_log("bots", "practice table: the placeholder players are played by the mod (first: " + str(pk["packet alias"]) + ", socket " + str(s) + ")")
		packets.call("PipeData", pk)

func _in_mp_scene() -> bool:
	return cur_scene != null and (cur_scene.name == "mp_main" or cur_scene.name == "mp_lobby")

func _in_mp_match() -> bool:
	return cur_scene != null and cur_scene.name == "mp_main"

# (iteration 85) The game's own screen of a match (Continue / Disconnect, the players with Kick): the game opens it with its "exit game"
# input (Esc / Start). It is shown on the floating panel and used with the laser. `viewing_ui` is the game's own flag for it.
var mp_menu_n: Node = null        # (iteration 113) the node that holds the game's `viewing_ui` flag, found by looking (not by a fixed path)
var mp_menu_scan_t := 0.0         # when the scene was last searched for it
var mp_menu_txt_t := 0.0          # when the visible-text fallback was last asked

# (iteration 113) The fixed path "global managers/in game lobby ui" does not exist in this build (the log said "not found" on every try), so the
# flag was never read, the menu always looked closed and the panel stayed hidden. The node is now looked for: first the old path, then any node of the
# match whose script has a `viewing_ui` variable (searched once a second while none is known, and the answer is kept while the node lives).
func _mp_menu_node() -> Node:
	if not _in_mp_match():
		mp_menu_n = null
		return null
	if mp_menu_n != null and is_instance_valid(mp_menu_n) and mp_menu_n.is_inside_tree():
		return mp_menu_n
	mp_menu_n = cur_scene.get_node_or_null("global managers/in game lobby ui")
	if mp_menu_n == null and t_alive >= mp_menu_scan_t:
		mp_menu_scan_t = t_alive + 1.0
		mp_menu_n = _mp_menu_scan(cur_scene, 0)
		if mp_menu_n != null:
			_mp_log("menufound", "game menu node found: " + str(mp_menu_n.get_path()) + " (viewing_ui = " + str(mp_menu_n.get("viewing_ui")) + ")")
	return mp_menu_n

func _mp_menu_scan(n: Node, depth: int) -> Node:
	if depth > 8:
		return null
	if n.get_script() != null:
		for d in n.get_property_list():
			if str(d.get("name", "")) == "viewing_ui":
				return n
	for c in n.get_children():
		var r := _mp_menu_scan(c, depth + 1)
		if r != null:
			return r
	return null

# The visible words of the game's screen: a Disconnect (or Kick) button that is on screen means the screen is up, whatever its flag is called.
func _mp_menu_text_up() -> bool:
	if not _in_mp_match():
		return false
	return _mp_menu_text_scan(cur_scene, 0)

func _mp_menu_text_scan(n: Node, depth: int) -> bool:
	if depth > 10:
		return false
	if n is Control and (n as Control).is_visible_in_tree():
		var tx := ""
		if n is Button:
			tx = (n as Button).text
		elif n is Label:
			tx = (n as Label).text
		tx = tx.to_lower()
		if tx.find("disconnect") >= 0 or tx.find("kick") >= 0:
			return true
	for c in n.get_children():
		if _mp_menu_text_scan(c, depth + 1):
			return true
	return false

func _mp_menu_open() -> bool:
	var n := _mp_menu_node()
	if n != null:
		return bool(n.get("viewing_ui"))
	if t_alive >= mp_menu_txt_t:                  # no flag known: the visible words, asked at most 4 times a second
		mp_menu_txt_t = t_alive + 0.25
		mp_menu_txt_v = _mp_menu_text_up()
	return mp_menu_txt_v

var mp_menu_txt_v := false

# (iteration 112) The press was released in the same frame it was made, and the game asks Input.is_action_just_pressed in its own _process, which a press
# that is already gone cannot answer: the log of the 19.07 run has six "asked for ... closed" lines and never an open one. The press is now held for
# MP_MENU_HOLD_S and released by _mp_menu_tick; half a second later the log says whether the game's `viewing_ui` flag came up, and if it did not the press
# is repeated once, held three times as long. The game's menu node is listed once (its script variables) so that the next log can name the right flag.
const MP_MENU_HOLD_S := 0.12
var mp_menu_rel_t := 0.0          # when the held "exit game" press is let go (0 = none held)
var mp_menu_chk_t := 0.0          # when to look whether the menu came up (0 = no check pending)
var mp_menu_want := false         # the press was meant to open the menu (false: to close it)
var mp_menu_retry := true
var mp_menu_hold := MP_MENU_HOLD_S

func _mp_menu_toggle() -> void:
	mp_menu_want = not _mp_menu_open()
	mp_menu_retry = true
	mp_menu_hold = MP_MENU_HOLD_S
	_mp_menu_press()

func _mp_menu_press() -> void:
	_press_action("exit game", true)
	mp_menu_rel_t = t_alive + mp_menu_hold
	mp_menu_chk_t = t_alive + mp_menu_hold + 0.5
	if mp_menu_want:
		mp_menu_live_t = t_alive + 4.0
	print("VRBoot: [mp] game menu asked for (exit game, held ", snappedf(mp_menu_hold, 0.01), " s); it is ", "open" if _mp_menu_open() else "closed", " now")

func _mp_menu_tick() -> void:
	if mp_menu_rel_t > 0.0 and t_alive >= mp_menu_rel_t:
		mp_menu_rel_t = 0.0
		_press_action("exit game", false)
	if mp_menu_key_rel_t > 0.0 and t_alive >= mp_menu_key_rel_t:
		mp_menu_key_rel_t = 0.0
		_mp_menu_key(false)
	if mp_menu_chk_t > 0.0 and t_alive >= mp_menu_chk_t:
		mp_menu_chk_t = 0.0
		var up := _mp_menu_open()
		print("VRBoot: [mp] game menu check: it is ", "open" if up else "closed", " (wanted ", "open" if mp_menu_want else "closed", ")")
		if up != mp_menu_want and mp_menu_retry:
			mp_menu_retry = false
			mp_menu_hold = MP_MENU_HOLD_S * 3.0
			var n := _mp_menu_node()
			if n != null:
				var names: Array = []
				for d in n.get_property_list():
					if int(d.get("usage", 0)) & PROPERTY_USAGE_SCRIPT_VARIABLE:
						names.append(str(d["name"]) + "=" + str(n.get(str(d["name"]))).left(24))
				_mp_log("menuvars", "game menu node " + str(n.get_path()) + " variables: " + ", ".join(names))
			else:
				_mp_log("menunode", "game menu: no node with a viewing_ui variable in the match (the visible-text check is used instead)")
			var evs: Array = []
			if InputMap.has_action("exit game"):
				for e in InputMap.action_get_events("exit game"):
					evs.append(e.as_text())
			_mp_log("menuinput", "InputMap 'exit game': " + (str(evs) if InputMap.has_action("exit game") else "the action does not exist"))
			_mp_menu_press()
			_mp_menu_key(true)                    # a real Escape key too (the game may read the key and not the action)
			mp_menu_key_rel_t = t_alive + mp_menu_hold

var mp_menu_key_rel_t := 0.0
var mp_menu_live_t := 0.0         # the panel is live until then (a short window after the press, in case the flag cannot be read)

func _mp_menu_key(pressed: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = KEY_ESCAPE
	ev.physical_keycode = KEY_ESCAPE
	ev.pressed = pressed
	Input.parse_input_event(ev)

# In a match the floating panel hangs in front of your face at eye level, so the laser always landed on it and stayed on whatever
# the MP laser button said. It is only touched in a match when the game's own screen is up or the MP laser is on.
func _mp_panel_live() -> bool:
	return not _in_mp_match() or mp_laser or _mp_menu_open() or _mp_other_cam() or t_alive < mp_menu_live_t

func _mp_log(key: String, text: String) -> void:
	if not mp_logged.has(key):
		mp_logged[key] = true
		print("VRBoot: [mp] ", text)

# (iteration 110) The game shows the intro before a match and the end of it through its own "global camera" (far away from the table), not through your
# user camera. The seat held you at the table the whole time (and, before your seat existed, held you at that camera): the intro was never seen and the
# end screen was behind your back. While the game's current camera is not yours you follow it as in single player (position only, see _update_anchor),
# and the panel with the game's own screen is live.
var mp_cam_other := false
var mp_cam_log_t := 0.0

func _mp_other_cam() -> bool:
	if not _in_mp_match() or game_cam == null or not is_instance_valid(game_cam):
		return false
	if not _mp_ok():
		return true
	var cm = mp_props.get("cam")
	var cam = cm.get("cam") if (cm is Node and is_instance_valid(cm)) else null
	if not (cam is Node) or not is_instance_valid(cam):
		return false
	if game_cam == cam or (cam as Node).is_ancestor_of(game_cam):
		return false
	var inst := mp_props.get_parent()                  # ".../<your user instance>/user managers/user_properties": every camera of your instance is yours
	inst = inst.get_parent() if inst != null else null
	return not (inst != null and inst != cur_scene and inst.is_ancestor_of(game_cam))

func _mp_ok() -> bool:
	return mp_props != null and is_instance_valid(mp_props) and not mp_props.is_queued_for_deletion()

# Your own user instance: the one whose properties say is_active (the game makes exactly one active on each computer).
func _mp_find_props() -> void:
	if not _in_mp_match():
		mp_props = null
		return
	if _mp_ok() and bool(mp_props.get("is_active")):
		return
	if t_alive < mp_find_t:
		return
	mp_find_t = t_alive + 0.5
	mp_props = null
	for n in cur_scene.find_children("user_properties", "", true, false):
		if n.get("socket_number") != null and n.get("is_active") == true:
			mp_props = n
			break
	if mp_props == null:
		return
	var mr = mp_props.get("mouse_raycast")
	if mr is Node and is_instance_valid(mr):
		mouse_ray = mr
		(mr as Node).set_process(false)      # we feed its result from the laser (as in single player)
	shape_cache.clear()
	mp_branch_t = 0.0
	print("VRBoot: [mp] your seat: socket ", mp_props.get("socket_number"), " (", mp_props.get_path(), ")")

# Where your eyes go: the camera of your user instance as it is at its "home" socket (it also pans in place to look
# left / forward / right; those sockets have the same position, and the others - shells, health counter - are where the
# flat game shows you things: in VR you look at them yourself).
const MP_GLIDE_TAU := 0.35        # (iteration 68) the push to the steal place: time constant (s) ...
const MP_GLIDE_MAX := 1.6         # ... and top speed (real m/s)
var mp_sock := "home"             # the game camera place the seat is at
var mp_glide := false
# (iteration 87) "The adrenaline doesn't reach the centre of the table in multiplayer": the game's own "steal item view" camera hangs about 0.65 m
# (real) short of the middle (a 0.7 m lean in the log). While you steal the seat goes further: the middle of the others' items ends up
# MP_STEAL_REACH_M (real metres) in front of your head, at most MP_STEAL_MORE_M further than the game's own view.
const MP_STEAL_REACH_M := 0.42
const MP_STEAL_MORE_M := 0.9
var mp_steal_have := false        # the push for this steal is worked out (it is kept: the seat does not jump when an item is taken)
var mp_steal_p := Vector3.ZERO
var mp_steal_n := 0               # how many items of the others it was worked out from

func _mp_anchor(delta: float = 0.0) -> bool:
	if not _in_mp_match():
		return false
	if not _mp_ok():
		return false
	var cm = mp_props.get("cam")
	if not (cm is Node) or not is_instance_valid(cm):
		return false
	var obj = cm.get("obj")
	var cam = cm.get("cam")
	var sockets = cm.get("socketArray")
	if not (obj is Node3D) or not (cam is Node3D) or not (sockets is Array):
		return false
	var other := _mp_other_cam()
	if other != mp_cam_other:
		mp_cam_other = other
		mp_cam_log_t = 0.0
		print("VRBoot: [mp] the game's own camera (", game_cam.get_path() if game_cam != null else "?", ") is ", "on: you follow it (intro / end of the match)" if other else "off: you are at your seat again")
	if other:
		if game_cam != null and t_alive >= mp_cam_log_t:
			mp_cam_log_t = t_alive + 2.0
			print("VRBoot: [mp] game camera now at ", game_cam.global_position.snapped(Vector3.ONE * 0.1), " facing ", (-game_cam.global_transform.basis.z).snapped(Vector3.ONE * 0.01))
		return false
	var home = null
	# (iteration 67) while stealing (after the adrenaline) the game's camera goes to the middle of the table to reach the
	# others' items: so does your seat; back to your own place when the steal is over
	var want_sock := "steal item view" if mp_props.get("is_stealing_item") == true else "home"
	for s in sockets:
		if s != null and str(s.get("socketName")) == want_sock:
			home = s
			break
	if home == null:
		for s in sockets:
			if s != null and str(s.get("socketName")) == "home":
				home = s
				break
	if home == null:
		return false
	var par := (obj as Node3D).get_parent() as Node3D
	var pxf := par.global_transform if par != null else Transform3D.IDENTITY
	var rot: Vector3 = home.get("rot")
	var home_obj := pxf * Transform3D(Basis.from_euler(Vector3(deg_to_rad(rot.x), deg_to_rad(rot.y), deg_to_rad(rot.z))), home.get("pos"))
	var rel := (obj as Node3D).global_transform.affine_inverse() * (cam as Node3D).global_transform
	var eye := home_obj * rel
	_set_regime(true)
	var p := eye.origin
	var yaw := _heading_of_vec(-eye.basis.z, anchor_yaw)
	if want_sock == "home":
		mp_steal_have = false
	else:
		if not mp_steal_have:
			var ps := _mp_steal_eye(p, -eye.basis.z)
			if mp_steal_n > 0:
				mp_steal_have = true
				mp_steal_p = ps
				if mode == "mp" and mp_sock == want_sock:
					mp_glide = true                    # worked out after the game's own view was reached: a smooth push on, not a jump
				print("VRBoot: [mp] stealing: the others' items (", mp_steal_n, ") are ", snappedf(((ps - p).length()) / maxf(world_scale, 0.0001), 0.01), " m further on than the game's view: you are pushed there")
		if mp_steal_have:
			p = mp_steal_p
	# (iteration 68) to the steal place and back you are pushed there smoothly (the rig is carried along), not put there
	if mode == "mp" and want_sock != mp_sock:
		mp_sock = want_sock
		mp_glide = true
		print("VRBoot: [mp] pushed to the ", "middle of the table (stealing)" if want_sock != "home" else "seat again")
	if mp_glide and mode == "mp":
		var dt := delta if delta > 0.0 else get_process_delta_time()      # (87) the frame time comes in (a test has no process time)
		var k := 1.0 - exp(-dt / MP_GLIDE_TAU)
		var d := (p - anchor_pos) * k
		var mx := MP_GLIDE_MAX * world_scale * dt
		if d.length() > mx:
			d = d.normalized() * mx
		anchor_pos += d
		origin.global_position += d
		if p.distance_to(anchor_pos) < 0.005 * world_scale:
			mp_glide = false
		return true
	if mode != "mp" or p.distance_to(anchor_pos) > 0.05 * world_scale or absf(wrapf(yaw - anchor_yaw, -PI, PI)) > 0.03:
		mode = "mp"
		mp_sock = want_sock
		mp_glide = false
		anchor_pos = p
		anchor_yaw = yaw
		walk_off = Vector3.ZERO
		walk_to_table = false
		hold_for_dealer = false
		_request_recenter()
		print("VRBoot: [mp] seat at ", p.snapped(Vector3.ONE * 0.01), " yaw ", snappedf(rad_to_deg(yaw), 0.1), " deg (socket ", mp_props.get("socket_number"), ")")
	return true

# (iteration 87) The eye place for stealing: from the game's own steal view p on, along where you look (level), until the middle of the others'
# items is MP_STEAL_REACH_M in front of the head. mp_steal_n = the number of items it used (0: none seen, p is returned).
func _mp_steal_eye(p: Vector3, look: Vector3) -> Vector3:
	mp_steal_n = 0
	var mine := int(mp_props.get("socket_number"))
	var c := Vector3.ZERO
	var n := 0
	for b in mp_branches:
		var br: Node = b
		if not is_instance_valid(br) or str(br.get("interactionAlias")) != "item":
			continue
		var sn = br.get("socket_number")
		if sn == null or int(sn) == mine:
			continue
		var par := br.get_parent() as Node3D
		if par == null or not par.is_inside_tree() or not par.is_visible_in_tree():
			continue
		c += par.global_position
		n += 1
	if n == 0:
		return p
	mp_steal_n = n
	c /= float(n)
	var fwd := Vector3(look.x, 0.0, look.z)
	if fwd.length() < 0.1:
		return p
	fwd = fwd.normalized()
	var more := (c - p).dot(fwd) - MP_STEAL_REACH_M * world_scale
	if more <= 0.0:
		return p
	return p + fwd * minf(more, MP_STEAL_MORE_M * world_scale)

# The laser + trigger on a 3D thing in a match: the game's own click (only when the game has a target under the laser).
func _mp_world_click(pressed: bool) -> bool:
	if not _in_mp_match():
		return false
	if not mp_laser:
		return true                                    # (iteration 49) laser off in a match: the hands do it
	if item_hand != null or mph_mode != "" or gun_state != 0 or rit != "":
		return true                                    # (iteration 54) a hand that holds something: the trigger is that thing's (it lifted the gun while sawing)
	if pressed and _mp_ok():
		var im = mp_props.get("interaction")
		if im is Node and is_instance_valid(im) and im.get("activeInteractionBranch") != null:
			im.call("MainInteractionEvent")
			_mp_log("click", "laser click on '" + str((im.get("activeInteractionBranch") as Node).get("interactionAlias")) + "' (first; later clicks not logged)")
	return true

# The game is not asking for a 3D pick right now (its own mouse ray is switched off): the laser feeds nothing.
func _mp_feed_ok() -> bool:
	if not _in_mp_match():
		return true
	if mouse_ray == null or not is_instance_valid(mouse_ray):
		return false
	return mouse_ray.get("getting_selection") != false

# (iteration 122) Network lag. Every place that waits for the host calls _net_wait(what) on each frame of the wait; a wait that has lasted
# NET_LAG_SHOW_S makes a notice fade in in front of you (what is waited for, and how long); it fades out when the answer is there (39 _net_lag_tick).
const NET_LAG_SHOW_S := 2.0
const NET_LAG_GAP_S := 0.3          # a wait not marked for this long is over
var net_waits := {}                 # what -> [since (t_alive), last marked (t_alive)]
var mp_case_ask_t := -1.0           # the briefcase was squeezed then (the item comes when the host answers)
var mp_grid_ask_t := -1.0           # an item was put on a slot of the table then (it lands when the host answers)

func _net_wait(what: String) -> void:
	var e: Array = net_waits.get(what, [])
	if e.is_empty() or t_alive - float(e[1]) > NET_LAG_GAP_S:
		net_waits[what] = [t_alive, t_alive]
	else:
		e[1] = t_alive

func _mp_update(delta: float) -> void:
	_net_lag_tick(delta)
	_mp_practice_guard()
	if not _in_mp_scene():
		return
	if cur_scene.name == "mp_lobby":
		_mp_log("lobby", "lobby: the game's screen is on the panel; point and pull the trigger")
		return
	_mp_menu_tick()
	_mp_find_props()
	if not _mp_ok():
		return
	_mp_look()
	if t_alive >= mp_branch_t:
		mp_branch_t = t_alive + 1.0
		_mp_scan_branches()
	_mp_hands(delta)
	_mph_update(delta)
	if mp_laser:
		_mp_hover_frame()
	_mp_bots()

func _mp_scan_branches() -> void:
	mp_branches.clear()
	var stack: Array = [cur_scene]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		var a = n.get("interactionAlias")
		if a != null and (MP_HAND_ALIASES.has(str(a)) or MP_TOUCH_ALIASES.has(str(a))):
			mp_branches.append(n)

func _mp_allowed(br: Node) -> bool:
	return br != null and is_instance_valid(br) and br.is_inside_tree() and bool(br.get("interactionAllowed")) \
		and not bool(br.get("interactionInvalid"))

# (Squeezes and fingertips: _mp_hands, in 39_mp_items.gd.)

func _mp_allowed_count() -> int:
	var n := 0
	for b in mp_branches:
		if _mp_allowed(b):
			n += 1
	return n

func _mp_press(im: Node, br: Node, hh: Hand) -> void:
	var al := str(br.get("interactionAlias"))
	if al == "item" and _mph_item_take(hh, br):
		return                                         # (iteration 49) an item goes into the hand; it is used by a gesture
	if al == "item briefcase intake":
		mp_case_hand = hh
		mp_case_ask_t = t_alive                       # (122) waiting for the host's item
	elif al == "item grid":
		mp_grid_ask_t = t_alive
	elif al == "shotgun":
		mph_gun_hand = hh
	im.set("activeInteractionBranch", br)
	im.call("MainInteractionEvent")
	print("VRBoot: [mp] ", hh.side, " hand: '", br.get("interactionAlias"), "'",
		(" " + str(br.get("interactionAlias_sub"))) if str(br.get("interactionAlias_sub")) != "" else "",
		(" item " + str(br.get("itemName"))) if str(br.get("itemName")) != "" else "")

# The laser's target gets the green frame (the game's own hover cursor is not visible in the headset).
# (_mp_hover_frame: 39_mp_items.gd)

# While you pick whom to shoot the game turns your character's head by the mouse's x (MP_UserLook.CheckDirection) and
# tells the others. In VR the laser's direction does it: left / forward / right of your seat.
func _mp_look() -> void:
	var lm = mp_props.get("look_manager")
	var mr = mp_props.get("mouse_raycast")
	if not (lm is Node) or not (mr is Node) or not is_instance_valid(lm) or lm.get("checking") != true:
		mp_look_dir = ""
		return
	var h := active_hand
	if h == null or not h.was_active:
		return
	var dv: Vector3 = h.ray_d
	if gun_state == 1 and gun_prop != null and is_instance_valid(gun_prop) and gun_dir_cache.length() > 0.5:
		dv = gun_dir_cache                             # (iteration 51) the barrel of the gun in your hand
	var rel := rad_to_deg(wrapf(_heading_of_vec(dv, anchor_yaw) - anchor_yaw, -PI, PI))
	var dir := "forward"
	if rel > MP_LOOK_DEG:
		dir = "left"
	elif rel < -MP_LOOK_DEG:
		dir = "right"
	mr.set("eventpos", Vector2(float(MP_LOOK_X[dir]), 270.0))
	if dir != mp_look_dir:
		mp_look_dir = dir
		_mp_log("look_" + dir, "aiming " + dir + " (the game turns your character's head)")
