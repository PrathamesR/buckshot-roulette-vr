# Multiplayer: the items and the shotgun by hand, exactly as in single player
# (Part of the Buckshot Roulette VR mod. Chain position 39: this file extends 38_mp_hands.gd; see src/README.md.)
extends "38_mp_hands.gd"

# (iteration 51) The user: "almost none of the item interactions work - I want them exactly how they work in single player;
# the highlight only on the usable thing a hand is at; the gun has to point with my hand, exactly as in single player."
#
# Items. The multiplayer items are other models (one mesh each: no lid, no dial, no blade...). When a hand takes one, the
# game's item is hidden and the SINGLE-PLAYER item (res://instances/item_*.tscn, its scripts swapped for a stand-in) is put
# exactly where it lay; from then on the single-player code runs unchanged (_titem_take / _titem_carry / the _rit_* ticks):
# flick the pack open and take a cigarette, drink the beer, smash the magnifier and look through it at the breech, saw the
# barrel, turn the inverter's dial, strip the pills, flip the phone and put it to the ear, pull the adrenaline's cap and jab
# your other arm, hold the cuffs out over the table. Where single player would change the game's state (_titem_consume,
# _titem_use) the game's own multiplayer request is sent instead (MP_ItemInteraction.InteractWithItemRequest), so the host
# checks it and everybody else sees the usual animation. The answer tells us the shell in the chamber (the magnifier shows it
# through the glass, the beer throws it out of the gun). The game's first-person animation of the item is hidden (you have
# just done it by hand). Put back without using: the copy goes, the game's item is on its slot again.
#
# Shotgun. The multiplayer shotgun is the single-player model moved by MPG_OFF (same mesh: read from both scenes). A node at
# that offset is the single-player gun's frame, so _gun_clone / _gun_pose / the second hand (_gun_sup_update) / the recoil run
# unchanged: the gun is in your hand the way it is in single player and points where your hand points. Pull the trigger when
# it is aimed at a player (or at yourself, as in single player) -> the game's pickup request, then its Shoot for that player.
# Before that, open your hand over its place on the table and it is put back. After the shot it goes back onto the table.
#
# Single-player pieces the multiplayer scene does not have (the dealer's hand shapes for the inverter, the phone and the gun,
# the phone's screen pictures) are read from the single-player scene's file once, in the background (_mpk_*).

var mpi_scenes := {"beer": "res://instances/item_beer can.tscn", "cigarettes": "res://instances/item_cigarettes.tscn",
	"expired medicine": "res://instances/item_expired medicine.tscn", "magnifier": "res://instances/item_magnifying glass.tscn",
	"burner phone": "res://instances/item_burner phone.tscn", "adrenaline": "res://instances/item_adrenaline.tscn",
	"handsaw": "res://instances/item_handsaw.tscn", "inverter": "res://instances/item_inverter.tscn",
	"handcuffs": "res://instances/item_handcuffs.tscn"}
const MPI_SP_NAME := {"magnifier": "magnifying glass"}   # multiplayer item name -> single-player name (the rest are the same)
const MPG_EARLY_LIFT := false      # (58-65: the game's lift asked as soon as the gun was in your hand on your turn)
const MPB_HIDE_S := 7.0            # (iteration 67) the game's own ejected shell is hidden this long after the beer
const MPS_SAW_SND := "res://audio/player use handsaw1.ogg"   # (iteration 58) the single-player saw clip (its "player use handsaw" animation's)
# (58/68) the single-player clips the single-player item code asks its animations for, by the word it looks for
const MPS_SP_SND := {"handsaw": MPS_SAW_SND, "magnifier": "res://audio/player use magnifier1.ogg"}
# (iteration 106) The items whose use sound the game plays only after the host's answer plus its 0.6 s pick-up animation (the saw, the
# magnifier and the inverter are played by the single-player code as you use them, see above). Item name -> the game's item id; the
# clip is the item's own "sound_initial_interaction_fp" (what the game plays), played at the moment you use the item.
const MPS_EARLY_IDS := {"beer": 5, "cigarettes": 4, "burner phone": 6, "adrenaline": 8}
const MPS_MUTE_AFTER_S := 1.6                      # the game's own copies of the sounds are stopped until this long after the host's answer
const MPC_BASE_PATH := "res://multiplayer/scripts/global scripts/MP_CenterPiece.gd"
# (iteration 58) The gun holder in the middle of the table waits for you: while the gun is in your hand its turn to the next
# socket is kept back and made as soon as the gun is down again. The game's own script stays in charge: it is given a small
# subclass that only queues MoveToSocket / MoveToLoadingDock while vr_hold is set (and its values are carried over).
const MPC_SUB_SRC := """extends "%s"
var vr_hold := false
var vr_queue: Array = []
func MoveToSocket(socket_next: float, direction: String = ""):
	if vr_hold:
		vr_queue = ["socket", socket_next, direction]
		return
	super(socket_next, direction)
func MoveToLoadingDock():
	if vr_hold:
		vr_queue = ["dock"]
		return
	super()
func vr_release():
	vr_hold = false
	var q := vr_queue
	vr_queue = []
	if q.size() == 3:
		MoveToSocket(q[1], q[2])
	elif q.size() == 1:
		MoveToLoadingDock()
"""
# (iteration 67) The turn (and with the last shell the round) ends only after the gun is back on the table: when you are the
# host the game's check "does the turn end now" after your shot (CheckIfEndingTurn on your player's shotgun interaction) waits
# while vr_hold (the gun in your hand). As a guest the host decides; then you are only reminded to put it down.
const MPE_SG_PATH := "res://multiplayer/scripts/user scripts/MP_ShotgunInteraction.gd"
const MPE_SUB_SRC := """extends "%s"
var vr_hold := false
func CheckIfEndingTurn(packet_dictionary: Dictionary):
	var waited := 0.0
	while vr_hold and waited < 90.0 and is_inside_tree():
		await get_tree().process_frame
		waited += get_process_delta_time()
	super(packet_dictionary)
"""
# (iteration 71) After you use an item the game keeps your turn locked until its own first-person animation of that item
# has played (MP_ItemInteraction.InteractWithItem_FirstPerson: the pick-up glide, then the whole animation, then
# EndItemInteraction gives the turn back). You did the item by hand already, so the turn is given back as soon as the
# pick-up glide is over (MPII_EARLY_S); the game's own later EndItemInteraction for that use is then skipped (it would give
# the turn back a second time, possibly after you had already shot). Items with a second step (jammer, adrenaline) and
# uses that end the turn are left as they are. Only the host checks a turn, so this is exact when you are the host; as a guest the
# host's own copy still plays your item, so the next request (gun lift, item) waits for that and is asked again if the host dropped
# it (iteration 99: before, the dropped request left your gun and items switched off for good).
const MPII_PATH := "res://multiplayer/scripts/user scripts/MP_ItemInteraction.gd"
const MPII_EARLY_S := 0.7
const MPII_SUB_SRC := """extends "%s"
var vr_early := true
var vr_skip: Array = []
var vr_tail := false
func InteractWithItem_FirstPerson(packet: Dictionary):
	_vr_end_soon(packet)
	await super(packet)
func _vr_end_soon(packet: Dictionary) -> void:
	await get_tree().create_timer(%s, false).timeout
	if not vr_early or not is_inside_tree() or not properties.is_interacting_with_item:
		return
	if active_item_has_secondary_interaction or bool(packet.get("ending_turn_after_item_use", false)):
		return
	vr_skip.append(packet)
	vr_tail = true
	print("VRBoot: [mp] item used by hand: your turn goes on while the game's own animation of it finishes")
	super.EndItemInteraction(packet)
func EndItemInteraction(with_packet: Dictionary):
	for i in vr_skip.size():
		if is_same(vr_skip[i], with_packet):
			vr_skip.remove_at(i)
			vr_tail = not vr_skip.is_empty()
			return
	super(with_packet)
"""
const MPJ_PRESS_GAP_S := 0.35                     # (iteration 58) a jammer button cannot be pressed again by the same hand sooner than this
const MPJ_LEAVE_K := 2.2                          # ...and only after the fingertip was this many press distances away from the buttons
const MPJ_DEVICE_K := 1.0                         # the jammer's screen device size against the item in the hand (58: 1.15; 67: the same, it lies in the same hand)
const MPI_ANSWER_S := 8.0                          # no answer from the host this long after a use request: the item shows again
# (iteration 99) A request the host drops (as a guest: its own copy of your last item is still playing, so it is not your turn
# there yet) is asked again this often, until the host answers or MPI_ANSWER_S / MPG_LIFT_WAIT_S are over
const MPG_ASK_RETRY_S := 0.5          # (iteration 106: 1.5 -> 0.5; the log of a real match showed two or three dropped asks, 1.5 s apart, after every saw: the host is free at some moment between two asks, and the shot waited for the next one. A repeated ask is harmless: the host checks that you do not hold the gun yet and that it is your turn)
const MPG_LIFT_WAIT_S := 8.0
const MPG_WAIT_MAX_S := 20.0             # (iteration 111) the gun is held still and the heartbeat goes on at most this long
const MPG_HB_PERIOD_S := 1.0             # (iteration 111) one heartbeat: a strong beat, 0.22 s later a weaker one
const MPG_HB_GAP_S := 0.22
const MPI_STUB_SRC := """extends Node
var itemName := ""
var lerpEnabled := true
var interactionAllowed := false
var interactionInvalid := false
var isDealerItem := false
func SnapToMin() -> void:
	pass
"""
const MPG_OFF := Vector3(0.041908, -0.31874, -0.02432)   # the multiplayer gun mesh = the single-player one moved by this (model units)
const MPK_PATH := "res://scenes/main.tscn"

var mpi_stub: GDScript = null
var mpi_par: Node3D = null         # the game's item that is in your hand (hidden; the single-player copy is shown)
var mpi_br: Node = null            # its MP_InteractionBranch
var mpi_proxy: Node3D = null       # the single-player copy
var mpi_raw := ""                  # its multiplayer name
var mpi_committed := false         # the use request has been sent
var mpi_wait: Node3D = null        # after the request: the game's item until the host's answer has been played
var mpi_wait_name := ""
var mpi_wait_t := 0.0
var mpi_ask_t := 0.0               # (iteration 99) seconds since the use request was sent (sent again until the host answers)
var mpi_stealing := false          # (iteration 99) the use request was a stolen item's
var mpi_seen := false              # the host answered (the game is playing the use)
var mpi_fp_hidden: Array = []      # the game's first-person things hidden meanwhile
var mpi_center: Node3D = null      # the middle of the table (the cuffs are held out over it)
var mpb_hide_t := 0.0
var mpb_layers := {}               # the game's ejected-shell meshes -> their layers while hidden
var mps_mute_name := ""
var mps_mute_t := 0.0               # (iteration 58) the game's own saw sound is kept quiet this long after the cut
var mpc_node: Node = null          # (iteration 58) the game's MP_CenterPiece (the gun holder that turns to the next player)
var mpc_find_t := 0.0
var mpc_still_t := 0.0             # how long it has stood still (its script is swapped only then)
var mpc_base := MPC_BASE_PATH      # (a test points this at its own stand-in)
var mpj_ghost: Node3D = null        # (iteration 67) the jammer shown in the hand until the game's own appears
var mpe_node: Node = null          # (iteration 67) your shotgun interaction with the waiting check
var mpe_idle_t := 0.0
var mpe_base := MPE_SG_PATH         # (a test points this at its own stand-in)
var mpe_remind_t := 0.0
var mpii_node: Node = null         # (iteration 71) your item interaction with the early turn hand-back
var mpii_idle_t := 0.0
var mpii_base := MPII_PATH         # (a test points this at its own stand-in)
var mpj_press_t := {}               # (iteration 58) hand side -> when it last pressed a jammer button
var mpj_rel := Transform3D.IDENTITY  # the jammer's place in that hand (grip -> the jammer's mesh)
var mpj_items: Node3D = null       # the game's first-person "items" node (moved so that its jammer is in your hand)
var mpj_home := Transform3D.IDENTITY
var mpj_t := 0.0
var mpi_eject_wait := false        # (iteration 54) the beer's gun was racked before the host told us the shell
var mpg_table: Node3D = null       # (iteration 55) THE table gun you see: a copy under the anchor (see _mpg_table_tick)
var mpg_table_pairs: Array = []    # [the game's mesh, its copy]
var mpg_real := {}                 # the game's own table-gun meshes (all off the render layers in a match) -> their layers
var mpg_inner: Node3D = null       # the game's "globalparent_shotgun_main" (its visible flag = the game wants the gun on the table)

var mpg_anchor: Node3D = null      # the single-player gun's frame on the multiplayer gun
var mpg_fore: Node3D = null        # its pump (a mesh of its own, held by the table's arm)
var mpg_dt := 0.0
var mpg_committed := false         # the game's pickup request has been sent
var mpg_ask_t := 0.0               # (iteration 99) seconds since the pickup request was sent (it is sent again while the game has not lifted the gun)
var mpg_trig_wait := false         # (iteration 99) the trigger was pressed while the host still played your item: the gun is asked for when it is done
var mpg_pending := -1              # the player to shoot once the game has lifted the gun
var mpg_shot := false
var mpg_after := 0.0
var mpg_bang_prev := false
var mpg_pre := false               # (iteration 106, 111) the trigger was pressed and the host has not answered yet: the gun is held still and the hand beats like a heart
var mpg_wait_t := 0.0              # (iteration 111) seconds since the press (the wait is given up after MPG_WAIT_MAX_S)
var mpg_hb_t := 0.0                # (iteration 111) the heartbeat's clock
var mpg_hand_frz := {}              # (iteration 112) side -> the drawn hand's world transform when the wait began (the hands hold still with the gun)
var mpg_freeze_xf := Transform3D.IDENTITY   # (iteration 111) where the gun was when the trigger was pressed
var mpg_t_press := 0               # (iteration 111) timing log: ticks (ms) at the press, at the game's Shoot call, at the bang
var mpg_t_shoot := 0
var mpg_target := -1
var mpg_lock_t := 0.0
var mpg_locked := false
var mpg_settle_t := 0.0
var mpg_settle_from := Transform3D.IDENTITY
var mpg_fp_hidden := false
var mpg_users: Array = []
var mpg_put_show := false          # (iteration 56) after a shot: the place on the table is framed until you put the gun there
var mpg_breech: Node3D = null      # (iteration 56) the shell's place in the gun in your hand (the single-player "shell parent")
var mpg_users_t := 0.0
var mpg_early := false             # (iteration 58) taken on your turn with nothing else going on: the game lifts it at once
var mpg_fast_t := 0.0              # (iteration 59) shot before the game's lift animation was over: watch this long for its leftovers
var mpg_seeked := false            # (iteration 58) the game's shoot animation was moved on to its bang

var mpk_state := 0                 # 0 not asked, 1 loading, 2 read, 3 not available
# (iteration 139) The game crashed (log 13:47, no error, no exit lines) within seconds of entering the multiplayer lobby, while this background read
# of the single-player scene was running (it normally ends in ~590 ms; that time "pieces read" never came). The game itself never loads in the
# background, and a background load of a scene that shares materials with the one the game is still setting up (with its CRT shader failing to
# compile, as every time) is a known weak spot of Godot 4.1. So the read waits until you have been in the multiplayer scenes MPK_DELAY_S seconds.
# A likely cause, not a proven one: watch for another crash right after entering the lobby.
const MPK_DELAY_S := 5.0
var mpk_wait := 0.0                # seconds in the multiplayer scenes (lobby, match) since leaving the others
var mpk_t0 := 0
var mpk := {}                      # name -> {mesh, xf, mo, surf}

# ---- the single-player pieces -----------------------------------------------------------------------------------------
func _mpk_tick() -> void:
	match mpk_state:
		0:
			if mpk_wait < MPK_DELAY_S:
				return                               # (iteration 139) not while the game is still setting up the lobby
			if not ResourceLoader.exists(MPK_PATH):
				mpk_state = 3
				return
			var err := ResourceLoader.load_threaded_request(MPK_PATH, "PackedScene")
			mpk_state = 1 if err == OK else 3
			mpk_t0 = Time.get_ticks_msec()
			print("VRBoot: [mp] reading the single-player hand shapes in the background", "" if err == OK else " - failed (" + str(err) + ")")
		1:
			var st := ResourceLoader.load_threaded_get_status(MPK_PATH)
			if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				return
			if st != ResourceLoader.THREAD_LOAD_LOADED:
				mpk_state = 3
				print("VRBoot: [mp] the single-player scene could not be read (", st, ") - plain fists for the gun, the inverter and the phone")
				return
			var ps := ResourceLoader.load_threaded_get(MPK_PATH) as PackedScene
			if ps != null:
				_mpk_extract(ps)
			mpk_state = 2
			print("VRBoot: [mp] single-player pieces read in ", Time.get_ticks_msec() - mpk_t0, " ms: ", mpk.keys())
		2:
			_mpk_install()

func _mpk_extract(ps: PackedScene) -> void:
	var st := ps.get_state()
	var gun_xf := {}                                   # (iteration 56) the single-player gun's parts: path -> transform
	for i in st.get_node_count():
		var nm := str(st.get_node_name(i))
		var path := str(st.get_node_path(i))
		if path.contains("shotgun main parent/shotgun parent new"):
			gun_xf[path] = Transform3D.IDENTITY            # (no "transform" stored = identity)
			for k in st.get_node_property_count(i):
				if str(st.get_node_property_name(i, k)) == "transform":
					gun_xf[path] = st.get_node_property_value(i, k)
		if nm == "shell examine" and not mpk.has("shell examine"):
			var mats := {}
			for k in st.get_node_property_count(i):
				var v = st.get_node_property_value(i, k)
				if v is Material:
					mats[str(st.get_node_property_name(i, k))] = v
			mpk["shell examine"] = mats
		var key := ""
		if nm == "dealer hand left_inverter" or nm == "dealer hand right_phone":
			key = nm
		elif nm == "dealer hand_shotgun right" and path.contains("shotgun parent new"):
			key = nm
		elif nm == "magnifying glass broken" and path.contains("player item interaction parent"):
			key = nm
		elif path.ends_with("burner phone parent/burner phone pivot/burner phone screen_main"):
			key = "screen_main"
		elif path.ends_with("burner phone parent/burner phone pivot/burner phone screen_main/phone screen_UI"):
			key = "phone screen_UI"
		elif path.ends_with("burner phone parent/burner phone pivot/burner phone screen_main/phone screen_UI2"):
			key = "phone screen_UI2"
		if key == "" or mpk.has(key):
			continue
		var d := {"xf": Transform3D.IDENTITY, "mesh": null, "mo": null, "surf": {}}
		for k in st.get_node_property_count(i):
			var pn := str(st.get_node_property_name(i, k))
			var v = st.get_node_property_value(i, k)
			if pn == "transform" and v is Transform3D:
				d["xf"] = v
			elif pn == "mesh" and v is Mesh:
				d["mesh"] = v
			elif pn == "material_override" and v is Material:
				d["mo"] = v
			elif pn.begins_with("surface_material_override/") and v is Material:
				(d["surf"] as Dictionary)[int(pn.get_slice("/", 1))] = v
		if d["mesh"] != null:
			mpk[key] = d
	# the shell in the breech, in the gun's frame: the chain of transforms from "shotgun parent new" down to "shell parent"
	var chain := ["shotgun parent new", "shotgun-forearm_003", "shotgun_bolt carrier_003", "shotgun_pos shell_003", "shell parent"]
	var sub := ""
	var xf := Transform3D.IDENTITY
	var ok := true
	for nm in chain:
		sub = nm if sub == "" else sub + "/" + nm
		var found := false
		for p in gun_xf:
			if str(p).ends_with("shotgun main parent/" + sub):
				xf = xf * (gun_xf[p] as Transform3D)
				found = true
				break
		if not found:
			ok = false
			break
	if ok:
		for i in st.get_node_count():
			if str(st.get_node_path(i)).ends_with("shotgun main parent/" + sub):
				var d := {"xf": xf, "mesh": null, "mo": null, "surf": {}}
				for k in st.get_node_property_count(i):
					var pn := str(st.get_node_property_name(i, k))
					var v = st.get_node_property_value(i, k)
					if pn == "mesh" and v is Mesh:
						d["mesh"] = v
					elif pn == "material_override" and v is Material:
						d["mo"] = v
					elif pn.begins_with("surface_material_override/") and v is Material:
						(d["surf"] as Dictionary)[int(pn.get_slice("/", 1))] = v
				if d["mesh"] != null:
					mpk["shell parent"] = d
				break

func _mpk_mesh(key: String, nm: String) -> MeshInstance3D:
	var d: Dictionary = mpk[key]
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.mesh = d["mesh"]
	mi.transform = d["xf"]
	if d["mo"] != null:
		mi.material_override = d["mo"]
	for si in (d["surf"] as Dictionary):
		if int(si) < mi.mesh.get_surface_count():
			mi.set_surface_override_material(int(si), d["surf"][si])
	return mi

# The pieces are put where the single-player code looks for them (hidden; it only copies their meshes).
func _mpk_install() -> void:
	if cur_scene == null or not _in_mp_match():
		return
	if cur_scene.get_node_or_null("VRBootSPKit") == null:
		var root := Node3D.new()
		root.name = "VRBootSPKit"
		root.visible = false
		cur_scene.add_child(root)
		for key in ["dealer hand left_inverter", "dealer hand right_phone", "magnifying glass broken"]:
			if mpk.has(key):
				root.add_child(_mpk_mesh(key, key))
		if mpk.has("screen_main") and mpk.has("phone screen_UI") and mpk.has("phone screen_UI2") \
				and cur_scene.get_node_or_null("player item interaction parent") == null:
			var top := Node3D.new()
			top.name = "player item interaction parent"
			top.visible = false
			cur_scene.add_child(top)
			var at: Node3D = top
			for nm in ["burner phone", "burner phone parent", "burner phone pivot"]:
				var n := Node3D.new()
				n.name = nm
				at.add_child(n)
				at = n
			var sm := _mpk_mesh("screen_main", "burner phone screen_main")
			at.add_child(sm)
			sm.add_child(_mpk_mesh("phone screen_UI", "phone screen_UI"))
			sm.add_child(_mpk_mesh("phone screen_UI2", "phone screen_UI2"))
	if mpg_anchor != null and is_instance_valid(mpg_anchor) and mpk.has("shell parent") and mpk.has("shell examine") \
			and mpg_anchor.get_node_or_null("shell parent") == null:
		# (iteration 56) the single-player shell in the breech (the magnifier shows it through the glass, the beer throws it
		# out from there) and the single-player "shell examine" the magnifier code reads it from
		var shm := _mpk_mesh("shell parent", "shell parent")
		shm.visible = false
		mpg_anchor.add_child(shm)
		var kit := cur_scene.get_node_or_null("VRBootSPKit")
		if kit != null and kit.get_node_or_null("shell examine") == null:
			var gs := GDScript.new()
			gs.source_code = "extends Node\nvar shellParent\nvar mesh\nvar shellSpawner\nvar mat\nvar mat_live\nvar mat_blank\nfunc RevertShell() -> void:\n\tpass\n"
			gs.reload()
			var ex := Node.new()
			ex.set_script(gs)
			ex.name = "shell examine"
			kit.add_child(ex)
			ex.set("shellParent", shm)
			ex.set("mesh", shm)
			var mats: Dictionary = mpk["shell examine"]
			for k in mats:
				ex.set(k, mats[k])
	if mpg_anchor != null and is_instance_valid(mpg_anchor) and mpk.has("dealer hand_shotgun right") \
			and mpg_anchor.get_node_or_null("dealer hand_shotgun right") == null:
		var gh := _mpk_mesh("dealer hand_shotgun right", "dealer hand_shotgun right")
		gh.visible = false
		mpg_anchor.add_child(gh)

# ---- the frame loop -----------------------------------------------------------------------------------------------------
func _mp_update(delta: float) -> void:
	if _in_mp_scene():
		mpk_wait += delta
		_mpk_tick()
	else:
		mpk_wait = 0.0
	super(delta)

func _mph_update(delta: float) -> void:
	mpg_dt = delta
	super(delta)
	if _in_mp_match() and _mp_ok():
		_mpj_tick(delta)
		_mpc_tick(delta)
		_mpe_tick(delta)
		_mpii_tick(delta)
	elif mpc_node != null:
		mpc_node = null

func _update_items(delta: float) -> void:
	if not _in_mp_match():
		if mpi_par != null or mpi_proxy != null:
			_titem_end(false, "left the match")
		mpi_wait = null
		super(delta)
		return
	if pause_open:
		return
	_fx_update(delta)
	_adr_stuck_tick(delta)
	grab_items_ok = false
	if rit != "":
		_rit_tick(delta)                               # (iteration 54) the beer's racking, as in single player
	_mpi_tick(delta)
	_mps_tick(delta)
	_mpb_tick(delta)

func _update_gun(delta: float) -> void:
	if _in_mp_match():
		return                                         # the multiplayer shotgun: _mph_gun (from _mph_update)
	if gun_src != null or mpg_anchor != null:
		if gun_state != 0:
			_mpg_release("left the match")
		gun_src = null
		mpg_anchor = null
		mpg_table = null
		mpg_table_pairs.clear()
		mpg_glob = null
		mpg_real.clear()
		gun_main = null
		gun_branch = null
		mag_size_k = 1.0
	super(delta)

# ---- hands: what a hand is at gets the frame, a squeeze takes it -------------------------------------------------------
func _mp_hands(_delta: float) -> void:
	var ws := world_scale
	var im = mp_props.get("interaction")
	if not (im is Node) or not is_instance_valid(im) or mp_props.get("major_permission_enabled") == false:
		return
	# (iteration 68) after the beer the gun is framed and can be taken to rack it, as in single player
	# (iteration 122) with the saw in one hand (also a stolen one: the game allows only the others' items then) the other hand may lift the gun to saw
	# it in the air, as in single player; the hold is only visual (the game is asked to lift the gun only at the trigger)
	var saw_hold := item_hand != null and item_name == "handsaw" and gun_state == 0
	var gun_ok := gun_state == 0 and mph_mode == "" and _mpg_nodes() and (_mp_allowed(gun_branch) or rit == "beer_rack" or saw_hold)
	var items_ok := (gun_state == 0 or _gun_held_free()) and item_hand == null and mph_mode == "" and rit == ""
	for h in [left_hand, right_hand]:
		var hh: Hand = h
		if not hh.was_active:
			continue
		var tip := _hand_tip(hh)
		# (iteration 58) the jammer's buttons: never the hand that holds the jammer, only the button nearest the fingertip,
		# one press per touch (the fingertip has to come clearly off the buttons again) and not again within MPJ_PRESS_GAP_S
		var nb: Node = null
		var nd := INF
		for b in mp_branches:
			var tb: Node = b
			if hh == mpj_hand or not MP_TOUCH_ALIASES.has(str(tb.get("interactionAlias"))) or not _mp_allowed(tb):
				continue
			var dt := _tip_distance(tb, tip)
			if dt < nd:
				nd = dt
				nb = tb
		var was := bool(mp_touch_in.get(hh.side, false))
		var on := nb != null and nd <= MP_FINGER_M * ws * (MPJ_LEAVE_K if was else 1.0)
		mp_touch_in[hh.side] = on
		if nb != null and nd <= MP_NEAR_M * ws:
			_pk_face(nb)
			if nd <= _poke_point_m(hh) * ws:
				hh.near_poke = true                  # (iteration 137) the pointing hand only close, as in 20_poke
		if on and not was and t_alive - float(mpj_press_t.get(hh.side, -10.0)) >= MPJ_PRESS_GAP_S:
			mpj_press_t[hh.side] = t_alive
			hh.grip.trigger_haptic_pulse("haptic", 0.0, 0.8, 0.08, 0.0)
			_mp_press(im, nb, hh)
		if hh.holding:
			mp_sq_down[hh.side] = true
			continue
		var sq: bool = hh.grip_sq
		var edge: bool = sq and not bool(mp_sq_down.get(hh.side, false))
		mp_sq_down[hh.side] = sq
		var reach := hh.grip.global_transform * (Vector3(0.0, 0.0, -0.05) * ws)
		var best: Node = null
		var best_d := INF
		var kind := ""
		var box := AABB()
		for b in mp_branches:
			var br: Node = b
			if not _mp_allowed(br):
				continue
			var al := str(br.get("interactionAlias"))
			if al == "item":
				if not items_ok:
					continue
				var par := br.get_parent() as Node3D
				if par == null or not par.is_visible_in_tree():
					continue
				var bx := _branch_world_box(br, true)  # (iteration 53) as single player: the game's click box
				if bx.size.x < 0.0:
					continue
				var d := _point_box_dist(reach, bx)
				if d < best_d:
					best_d = d
					best = br
					kind = "item"
					box = bx
			elif al == "item briefcase intake" or al == "item grid":
				if mph_mode != "":
					continue
				var d2 := _tip_distance(br, reach)
				if d2 < best_d:
					best_d = d2
					best = br
					kind = "click"
		if gun_ok and not (saw_hold and hh == item_hand):
			var gd := _gun_eff_dist(reach)
			if gd < best_d:
				best_d = gd
				best = gun_branch
				kind = "gun"
		if best == null:
			continue
		var r := (GUN_GRAB_M if kind == "gun" else MP_GRAB_M) * ws
		if best_d <= r * 2.0:
			match kind:
				"item":
					_mpi_frame(best, box)              # frame it: it can be taken (the single-player frame)
				"gun":
					_pk_flat(gun_rest_box if gun_rest_ok else _node_world_aabb(gun_src, true))
				_:
					_pk_face(best)
		if not edge:
			continue
		if best_d <= r:
			hh.grip.trigger_haptic_pulse("haptic", 0.0, 0.6, 0.08, 0.0)
			match kind:
				"item":
					_mpi_take(hh, best)
				"gun":
					_mpg_take(hh, false)
				_:
					_mp_press(im, best, hh)
		elif mp_miss_log > 0:
			mp_miss_log -= 1
			print("VRBoot: [mp] ", hh.side, " squeeze: nothing in reach - nearest '", str(best.get("interactionAlias")), "' ",
				snappedf(best_d / ws * 100.0, 0.1), " cm away")

# The single-player item frame: flat on the table round the click box; the saw and the magnifier get their own outline.
func _mpi_frame(br: Node, bx: AABB) -> void:
	var fb := _titem_frame(br, bx)
	var quad := _titem_quad(br, fb)
	if quad.is_empty():
		_pk_flat(fb)
	else:
		poke_boxes.append({"quad": quad})

# (iteration 53) The laser's frame: only on what can be taken (items, the gun), drawn as a hand's would be; never on
# players or anything else the laser happens to point at.
func _mp_hover_frame() -> void:
	var im = mp_props.get("interaction")
	if not (im is Node) or not is_instance_valid(im) or not world_hit:
		return
	var br = im.get("activeInteractionBranch")
	if not (br is Node) or not is_instance_valid(br) or not _mp_allowed(br):
		return
	match str(br.get("interactionAlias")):
		"item":
			var bx := _branch_world_box(br, true)
			if bx.size.x >= 0.0 and item_hand == null and mph_mode == "":
				_mpi_frame(br, bx)
		"shotgun":
			if gun_state == 0 and gun_rest_ok:
				_pk_flat(gun_rest_box)

# The game's first-person item animations (and its first-person gun) are never drawn in VR: the items are used by hand.
# Their animations key "visible", so the meshes are taken off every render layer instead (once per match; the jammer's
# device is kept: its buttons are pressed by fingertip).
func _mpi_fp_off() -> void:
	var root = mp_props.get("instance_root") if _mp_ok() else null
	if not (root is Node) or (root as Node).has_meta("vrboot_fp_off"):
		return
	var fp := (root as Node).find_child("user first person view", true, false)
	var items := fp.get_node_or_null("items") if fp != null else null
	var tops: Array = []
	if items != null:
		for c in items.get_children():
			if not str(c.name).begins_with("jammer"):
				tops.append(c)
	if fp != null:
		for c in fp.get_children():                    # (iteration 55) the lights the game turns on for each item's animation
			if c != items and not str(c.name).contains("jammer"):
				tops.append(c)
	for g in _mph_gun_nodes():
		if g != null:
			tops.append(g)
	if tops.is_empty():
		return
	(root as Node).set_meta("vrboot_fp_off", true)
	var n := 0
	for t in tops:
		var list: Array = (t as Node).find_children("*", "VisualInstance3D", true, false)
		if t is VisualInstance3D:
			list.append(t)
		for v in list:
			(v as VisualInstance3D).layers = 0
			n += 1
	print("VRBoot: [mp] the game's first-person item and gun animations are not drawn (", n, " meshes)")

# ---- items ------------------------------------------------------------------------------------------------------------
func _mpi_take(hh: Hand, br: Node) -> bool:
	if item_hand != null or hh.holding or mph_mode != "":
		return true
	var par := br.get_parent() as Node3D
	var raw := str(br.get("itemName"))
	if par == null:
		return false
	if not mpi_scenes.has(raw):
		return _mph_item_take(hh, br)                  # the multiplayer-only items (38)
	var px := _mpi_proxy_make(par, raw)
	if px == null:
		return _mph_item_take(hh, br)
	mpi_par = par
	mpi_br = br
	mpi_raw = raw
	mpi_proxy = px
	mpi_committed = false
	par.visible = false
	_titem_take(hh, px.get_child(1))
	if MPI_HOLD_K.has(raw):
		item_scale *= float(MPI_HOLD_K[raw])
	print("VRBoot: [mp] '", raw, "' is the single-player item in your hand now",
		" (stealing)" if mp_props.get("is_stealing_item") == true else "")
	return true

# (iteration 107) Which items of the multiplayer item box are held as the single-player copy (see _mph_take in 38).
const MPH_COPY_ITEMS := ["cigarettes", "magnifier"]

func _mph_copy_make(inst: Node3D, raw: String) -> Node3D:
	if not MPH_COPY_ITEMS.has(raw) or not mpi_scenes.has(raw):
		return null
	return _mpi_proxy_make(inst, raw)

# The single-player item, laid exactly over the game's multiplayer item.
func _mpi_proxy_make(mp_par: Node3D, raw: String) -> Node3D:
	var path: String = mpi_scenes[raw]
	if not ResourceLoader.exists(path):
		_mp_log("noscene_" + raw, "no single-player model for '" + raw + "' (" + path + ")")
		return null
	var ps := load(path) as PackedScene
	var inst := ps.instantiate() as Node3D if ps != null else null
	if inst == null or inst.get_child_count() < 2:
		if inst != null:
			inst.free()
		return null
	if mpi_stub == null:
		mpi_stub = GDScript.new()
		mpi_stub.source_code = MPI_STUB_SRC
		mpi_stub.reload()
	var sp_name: String = MPI_SP_NAME.get(raw, raw)
	var ind: Node = inst.get_child(0)
	ind.set_script(mpi_stub)                           # (the single-player scripts look for the single-player scene)
	ind.set("itemName", sp_name)
	var br: Node = inst.get_child(1)
	br.set("itemName", sp_name)
	br.set("interactionAlias", "item")
	br.set("interactionAllowed", true)
	for co in inst.find_children("*", "CollisionObject3D", true, false):
		(co as CollisionObject3D).collision_layer = 0
		(co as CollisionObject3D).collision_mask = 0
	inst.name = "VRBootMPItem"
	var up := mp_par.get_parent() as Node3D
	if up == null:
		up = cur_scene as Node3D
	up.add_child(inst)
	var mm: Node3D = mp_par
	for c in mp_par.get_children():
		if c is MeshInstance3D and (c as MeshInstance3D).mesh != null:
			mm = c
			break
	var mb := _item_local_aabb(mm)
	var sb := _item_local_aabb(inst)
	if mb.size.x <= 0.0 or sb.size.x <= 0.0:
		inst.global_transform = mm.global_transform
		return inst
	# (iteration 54) the multiplayer models are other meshes, often turned (the magnifier lies along x, not y): the turn by
	# quarter turns that makes the two boxes alike, then one scale
	var rb := _mpi_axis_match(sb.size, mb.size)
	var k: float = rb[1]
	var bk: Basis = (rb[0] as Basis) * Basis.from_scale(Vector3.ONE * k)
	var o := mb.get_center() - bk * sb.get_center()
	inst.global_transform = mm.global_transform * Transform3D(bk, o)
	if sp_name == "magnifying glass":
		mag_size_k = k                               # (iteration 67) the shell in the glass as much smaller as the glass is
	var fit := mb.size / (bk * sb.size).abs()
	print("VRBoot: [mp] single-player '", sp_name, "' laid on the game's: x", snappedf(k, 0.001), " (fit per axis ", fit.snapped(Vector3.ONE * 0.01), ")")
	return inst

# Of the 24 quarter-turn rotations the one under which the single-player box's sides best match the multiplayer box's
# (least spread of the side ratios); returns [rotation, scale]. Ties keep the earlier one (no turn first).
func _mpi_axis_match(sp: Vector3, mp: Vector3) -> Array:
	var best := Basis.IDENTITY
	var best_e := INF
	var best_k := 1.0
	var perms := [[0, 1, 2], [0, 2, 1], [1, 0, 2], [1, 2, 0], [2, 0, 1], [2, 1, 0]]
	for p in perms:
		for sg in 8:
			var cols: Array = []
			for i in 3:
				var v := Vector3.ZERO
				v[int(p[i])] = -1.0 if (sg >> i) & 1 else 1.0
				cols.append(v)
			var r := Basis(cols[0], cols[1], cols[2])
			if r.determinant() < 0.5:
				continue
			var rs := (r * sp).abs()
			var lr: Array = []
			var mean := 0.0
			for i in 3:
				var q := log(maxf(mp[i], 0.0001) / maxf(rs[i], 0.0001))
				lr.append(q)
				mean += q / 3.0
			var e := 0.0
			for q in lr:
				e += (float(q) - mean) * (float(q) - mean)
			if e < best_e - 0.0001:
				best_e = e
				best = r
				best_k = exp(mean)
	return [best, best_k]

func _mpi_tick(delta: float) -> void:
	_mpi_fp_off()
	_mpi_watch(delta)
	if mpi_proxy == null and mpi_par == null:
		return
	if item_hand == null:
		_titem_end(false, "lost it")
		return
	if not _mp_ok():
		_titem_end(false, "left the match")
		return
	if not mpi_committed and (mpi_br == null or not is_instance_valid(mpi_br) or not _mp_allowed(mpi_br)):
		_titem_end(true, "the game does not allow it now")
		return
	if mpi_par != null and is_instance_valid(mpi_par):
		mpi_par.visible = false
	_titem_carry(null, delta)

# Used up by hand: the game's request instead of the single-player bookkeeping.
func _titem_consume(par: Node3D, iname: String, toss := true) -> bool:
	if not _in_mp_match():
		return super(par, iname, toss)
	if par == null or not is_instance_valid(par) or par != mpi_proxy:
		return false
	if not _mpi_commit():
		return false
	if toss:
		_fx_toss(par)
	par.queue_free()
	mpi_proxy = null
	return true

func _mpi_used(hh: Hand, par: Node3D, iname: String, toss: bool, why: String) -> int:
	if not _titem_consume(par, iname, toss):
		return 2
	hh.grip.trigger_haptic_pulse("haptic", 0.0, 0.5, 0.12, 0.0)
	_titem_end(false, why)
	return 1

func _mpi_commit() -> bool:
	if mpi_committed:
		return true
	if not _mp_ok() or mpi_par == null or not is_instance_valid(mpi_par):
		return false
	var ii = mp_props.get("item_interaction")
	if not (ii is Node) or not is_instance_valid(ii):
		return false
	var stealing: bool = mp_props.get("is_stealing_item") == true
	ii.call("InteractWithItemRequest", mpi_par, stealing)
	mpi_committed = true
	mpi_wait = mpi_par
	mpi_wait_name = mpi_raw
	mpi_wait_t = 0.0
	mpi_ask_t = 0.0
	mpi_stealing = stealing
	mpi_seen = false
	mpi_shell = ""
	print("VRBoot: [mp] used '", mpi_raw, "' by hand - the game's use request", " (stolen)" if stealing else "")
	if mpi_raw == "beer":
		mpb_hide_t = MPB_HIDE_S                        # (iteration 67) the rack in your hands throws the shell out: not the game's too
	if mpi_raw in ["handsaw", "inverter", "magnifier"] or MPS_EARLY_IDS.has(mpi_raw):
		mps_mute_t = 4.0                               # (58: saw, 59: inverter) you heard it as you did it: not again when the answer comes
		mps_mute_name = mpi_raw
	_mpi_use_sound(mpi_raw)                            # (iteration 106) the use sound now, not after the host's answer
	return true

# (iteration 106) The sound of using an item, at the moment you use it. The game plays it when the host's answer has come and its
# 0.6 s pick-up animation is over: a second or more late (seconds when the host is still busy with your last item).
func _mpi_use_sound(iname: String) -> void:
	if not MPS_EARLY_IDS.has(iname):
		return
	var gs = _mp_game_state()
	var arr = gs.get("MAIN_item_resource_array") if gs != null else null
	if not (arr is Array):
		return
	for res in arr:
		if res == null or not (res is Object) or res.get("id") == null or int(res.get("id")) != int(MPS_EARLY_IDS[iname]):
			continue
		var st = res.get("sound_initial_interaction_fp")
		if st is AudioStream:
			_fx_play(st)
			print("VRBoot: [mp] the ", iname, " sound plays now (the game's own would come after the host's answer)")
		return

# Let go in the place where it is used (the cuffs over the table, the old "to your face" / "on the gun" ways).
func _titem_use(br: Node) -> void:
	if not _in_mp_match():
		super(br)
		return
	var hh := item_hand
	var par := item_node
	if not _mpi_commit():
		_titem_end(true, "the game did not take it")
		return
	if hh != null:
		hh.grip.trigger_haptic_pulse("haptic", 0.0, 0.6, 0.1, 0.0)
	if par != null and is_instance_valid(par) and par == mpi_proxy:
		par.queue_free()
		mpi_proxy = null
	_titem_end(false, "used")

func _titem_end(restore: bool, why: String) -> void:
	super(restore, why)
	if mpi_par == null and mpi_proxy == null:
		return
	if mpi_proxy != null and is_instance_valid(mpi_proxy) and not mpi_proxy.is_queued_for_deletion():
		mpi_proxy.queue_free()
	mpi_proxy = null
	if not mpi_committed and mpi_par != null and is_instance_valid(mpi_par):
		mpi_par.visible = true                         # put back: the game's own item is on its slot again
	mpi_par = null
	mpi_br = null
	mpi_raw = ""
	mpi_committed = false

# (iteration 57) A multiplayer-only item was used (38): the game's item stays hidden while the game plays its use.
func _mpi_wait_on(inst: Node3D, nm: String, stealing := false) -> void:
	mpi_wait = inst
	mpi_wait_name = nm
	mpi_wait_t = 0.0
	mpi_ask_t = 0.0
	mpi_stealing = stealing
	mpi_seen = false
	inst.visible = false

# (iteration 57) The jammer: after you use it the game shows its jammer device (screen with the player's name, buttons
# left / forward / right / confirm) in front of its camera; here it stays in the hand that held the jammer, where the item
# was, and the other hand's fingertip presses its buttons (37/39 touch the game's "jammer button" branches, which move
# with it). The game's first-person "items" node is moved each frame so that its jammer lies there.
func _mpj_begin(hh: Hand, inst: Node3D) -> void:
	var m := inst.get_node_or_null("mesh_jammer") as Node3D
	if m == null:
		return
	mpj_hand = hh
	mpj_fist = item_fist                          # (iteration 93) the hand keeps the shape the jammer was taken with (a grip made in the room, or "tab")
	if mpj_rel_next != Transform3D.IDENTITY:
		mpj_rel = mpj_rel_next                    # taken while the jammer was still at its in-hand size (38 _mph_use)
	else:
		mpj_rel = hh.grip.global_transform.affine_inverse() * m.global_transform
	mpj_rel_next = Transform3D.IDENTITY
	mpj_rel = mpj_rel * Transform3D(Basis.from_scale(Vector3.ONE * MPJ_DEVICE_K), Vector3.ZERO)
	mpj_t = 0.0
	hh.holding = true
	# (iteration 67) until the game's own jammer (its screen) shows, a copy of the jammer stays where it was in the hand
	_mpj_ghost_free()
	var g := m.duplicate(0) as Node3D
	if g != null:
		g.name = "VRBootJammerGhost"
		fx_root.add_child(g)
		g.global_transform = hh.grip.global_transform * mpj_rel
		mpj_ghost = g
	print("VRBoot: [mp] the jammer stays in your ", hh.side, " hand - press its buttons with the other hand")

func _mpj_tick(delta: float) -> void:
	if mpj_hand == null:
		return
	mpj_t += delta
	var root = mp_props.get("instance_root")
	var fp := (root as Node).find_child("user first person view", true, false) if root is Node else null
	var items := fp.get_node_or_null("items") as Node3D if fp != null else null
	var fj := items.get_node_or_null("jammer interactable parent/mesh_jammer") as Node3D if items != null else null
	var viewing: bool = mp_props.get("is_viewing_jammer") == true
	if items == null or fj == null or not mpj_hand.was_active or (mpj_t > 3.0 and not viewing) or mpj_t > 60.0:
		_mpj_end("done")
		return
	if mpj_items != items:
		mpj_items = items
		mpj_home = items.transform
	var target := mpj_hand.grip.global_transform * mpj_rel
	var rel := items.global_transform.affine_inverse() * fj.global_transform
	items.global_transform = target * rel.affine_inverse()
	if mph_dealer_hand == mpj_hand and inv_dealer:
		_dealer_follow(mpj_hand)                     # (iteration 67) the same hand shape as when it was taken
	if mpj_ghost != null and is_instance_valid(mpj_ghost):
		mpj_ghost.global_transform = target
		if (fj.is_visible_in_tree() and viewing and mpj_t > 0.3) or mpj_t > 4.0:
			_mpj_ghost_free()

func _mpj_ghost_free() -> void:
	if mpj_ghost != null and is_instance_valid(mpj_ghost):
		mpj_ghost.queue_free()
	mpj_ghost = null

func _mpj_end(why: String) -> void:
	_mpj_ghost_free()
	if mph_dealer_hand != null and mph_dealer_hand == mpj_hand:
		_mph_dealer_off()
	if mpj_items != null and is_instance_valid(mpj_items):
		mpj_items.transform = mpj_home
	mpj_items = null
	if mpj_hand != null:
		mpj_hand.holding = false
	if tab_hand == mpj_hand:
		tab_hand = null
	mpj_hand = null
	mpj_fist = ""
	print("VRBoot: [mp] the jammer leaves your hand (", why, ")")

# The cuffs are held out over the middle of the table (there is no dealer).
func _dealer_from_head() -> Array:
	if not _in_mp_match():
		return super()
	var out := [Vector3.ZERO, 0.0]
	if xr_cam == null or not is_instance_valid(xr_cam):
		return out
	if mpi_center == null or not is_instance_valid(mpi_center):
		mpi_center = cur_scene.find_child("main centerpiece pivot parent", true, false) as Node3D
	if mpi_center == null:
		return out
	var hv := mpi_center.global_position - xr_cam.global_position
	hv.y = 0.0
	var l := hv.length()
	if l < 0.001:
		return out
	return [hv / l, l]

# After the request: the game's item stays hidden while the game plays its use; the host's answer has the shell.
func _mpi_watch(delta: float) -> void:
	if mpi_wait == null:
		return
	mpi_wait_t += delta
	if is_instance_valid(mpi_wait) and not mpi_wait.is_queued_for_deletion():
		mpi_wait.visible = false
	var ii = mp_props.get("item_interaction") if _mp_ok() else null
	var tail: bool = ii is Node and is_instance_valid(ii) and (ii as Node).get("vr_tail") == true
	var busy: bool = _mp_ok() and (mp_props.get("is_interacting_with_item") == true or (tail and mpi_seen))
	if busy and not mpi_seen:
		mpi_seen = true
		var gs = _mp_game_state()
		var sh := str(gs.get("MAIN_shell_to_eject")) if gs != null else ""
		mpi_shell = sh if (sh == "live" or sh == "blank") else ""
		print("VRBoot: [mp] the host took the ", mpi_wait_name, " (shell in the chamber: ", mpi_shell if mpi_shell != "" else "-", ")")
		if mps_mute_t > 0.0:
			mps_mute_t = maxf(mps_mute_t, MPS_MUTE_AFTER_S)     # (iteration 106) its sounds start now (the pick-up one, 0.6 s later the item's)
		if mpi_wait_name == "burner phone":
			_mpd_phone_answered()                      # (iteration 93) its message is due: shown in front of you (see 38 _mpd_tick)
		if mpi_eject_wait and mpi_shell != "":
			mpi_eject_wait = false
			_mpi_beer_eject(mpi_shell)
	if busy:
		_mpi_hide_fp(true)
		return
	if not mpi_seen and mpi_wait_t <= MPI_ANSWER_S:
		# (iteration 99) the host drops a request while its own copy of your last item is still playing (it is not your turn
		# there yet): the request is sent again until it answers
		mpi_ask_t += delta
		if mpi_ask_t >= MPG_ASK_RETRY_S and _mp_ok() and is_instance_valid(mpi_wait) and mp_props.get("has_turn") != false:
			mpi_ask_t = 0.0
			if ii is Node and is_instance_valid(ii):
				ii.call("InteractWithItemRequest", mpi_wait, mpi_stealing)
				print("VRBoot: [mp] no answer from the host for the ", mpi_wait_name, " yet - asked again")
	if mpi_seen or mpi_wait_t > MPI_ANSWER_S:
		if not mpi_seen:
			print("VRBoot: [mp] no answer from the host for the ", mpi_wait_name, " - it is shown again")
			if is_instance_valid(mpi_wait) and not mpi_wait.is_queued_for_deletion():
				mpi_wait.visible = true
			_mp_turn_back("no answer to the use of the " + mpi_wait_name)
		_mpi_hide_fp(false)
		mpi_wait = null

# (iteration 99) You are the one who checks the turns (the host, or the practice table, where the game's own pipe answers at once).
func _mp_i_am_host() -> bool:
	if mp_prac_on:
		return true
	var g := _mp_globals()
	return g[1] != null and g[1].get("STEAM_ID") == g[1].get("HOST_ID")

# (iteration 99) The host is still playing your item: as a guest your turn is given back here early (MPII_SUB_SRC), but the
# host's own copy of the game gives it back only when its animation of the item is over, and a request that comes before
# is dropped there without an answer.
func _mp_host_playing() -> bool:
	return mpi_wait != null and _mp_ok() and not _mp_i_am_host()

# (iteration 99) The game switches your gun and items off when it sends a request (PickupShotgun and InteractWithItemRequest
# call SetMainPermission(false)) and switches them on again only with the host's answer. A request the host drops gets no
# answer, so nothing could be taken or fired any more. When it is still your turn, they are switched on again.
func _mp_turn_back(why: String) -> void:
	if not _mp_ok():
		return
	if mp_props.get("has_turn") == false or mp_props.get("is_holding_shotgun") == true or mp_props.get("is_interacting_with_item") == true:
		return
	var gs = _mp_game_state()
	var cur = gs.get("MAIN_active_current_turn_socket") if gs != null else null
	if cur != null and int(cur) != int(mp_props.get("socket_number")):
		return
	var perms = mp_props.get("permissions")
	if not (perms is Node) or not is_instance_valid(perms):
		return
	perms.call("SetMainPermission", true)
	if mp_props.has_method("SetTurnControllerPrompts"):
		mp_props.call("SetTurnControllerPrompts", true)
	print("VRBoot: [mp] ", why, ": your gun and items are switched on again")

func _mp_game_state():
	var im = mp_props.get("intermediary") if _mp_ok() else null
	return im.get("game_state") if im != null and is_instance_valid(im) else null

# The game's first-person animation of the item (and its first-person shotgun): you have just done it by hand.
func _mpi_hide_fp(on: bool) -> void:
	if not on:
		if not mpi_fp_hidden.is_empty() and gun_state == 0:
			for n in _mph_gun_nodes():
				if n is Node3D and is_instance_valid(n):
					(n as Node3D).visible = true
		mpi_fp_hidden.clear()
		return
	var root = mp_props.get("instance_root")
	if not (root is Node):
		return
	var fp := (root as Node).find_child("user first person view", true, false)
	var items := fp.get_node_or_null("items") if fp != null else null
	if items != null:
		for c in items.get_children():
			if c is Node3D and not str(c.name).begins_with("jammer"):
				(c as Node3D).visible = false
	for n in _mph_gun_nodes():
		if n is Node3D and is_instance_valid(n):
			(n as Node3D).visible = false
	if mpi_fp_hidden.is_empty():
		mpi_fp_hidden.append(true)

# The beer: the shell the host took out flies out of the gun's breech (the game's own shell model and colours).
func _mpi_beer_eject(state: String) -> void:
	if gun_main == null or not is_instance_valid(gun_main):
		return
	var root = mp_props.get("instance_root")
	if not (root is Node):
		return
	var sb: Node = null
	for n in (root as Node).find_children("*", "Node", true, false):
		if n.get("mat_live_default") != null and n.get("shell") is MeshInstance3D:
			sb = n
			break
	if sb == null:
		return
	var sh: MeshInstance3D = sb.get("shell")
	if sh.mesh == null:
		return
	var c := MeshInstance3D.new()
	c.mesh = sh.mesh
	for i in sh.mesh.get_surface_count():
		var m := sh.get_active_material(i)
		if m != null:
			c.set_surface_override_material(i, m)
	var mat = sb.get("mat_live_default") if state == "live" else sb.get("mat_blank_default")
	if mat is Material and sh.mesh.get_surface_count() > 1:
		c.set_surface_override_material(1, mat)
	fx_root.add_child(c)
	var gx := _gun_xf()
	c.global_transform = Transform3D(Basis.from_euler(Vector3(-1.5708, -0.741067, 0.0)), _mag_breech())
	var right := (gx.basis * Vector3(1.0, 0.0, 0.0)).normalized()
	_fx_shell_throw(c, right, 1.5, gun_main.global_position.y - 0.04)          # (iteration 91) always lands on the table
	print("VRBoot: [mp] the beer threw the shell out (", state, ")")

# The beer's gun was racked by hand: the shell flies out (as soon as the host has said which one it was).
func _beer_eject() -> void:
	if not _in_mp_match():
		super()
		return
	if mpi_shell != "":
		_mpi_beer_eject(mpi_shell)
	else:
		mpi_eject_wait = true

# The shell's place in the gun in your hand (the single-player code asks for the game's part's stand-in).
func _gun_stand_in(o: Node3D) -> Node3D:
	if _in_mp_match() and gun_state == 1 and mpg_breech != null and is_instance_valid(mpg_breech) \
			and mpg_anchor != null and is_instance_valid(mpg_anchor) and o == mpg_anchor.get_node_or_null("shell parent"):
		return mpg_breech
	return super(o)

# The cut piece of the barrel (the multiplayer gun's own mesh).
func _saw_segment() -> Node:
	if not _in_mp_match():
		return super()
	if gun_src == null or not is_instance_valid(gun_src):
		return null
	var s := gun_src.find_child("shotgun mesh_cut segment", true, false)
	if s is Node3D:
		if gun_state == 0:
			# (iteration 55) on the table: the piece of the gun you see (the copy; it knows the game's piece as "vrboot_src")
			for e in mpg_table_pairs:
				if e[0] == s and (e[1] as Node3D).is_visible_in_tree():
					return e[1]
			return null
		if _gun_held_free() and _gun_part_vis(s):
			return s
	return null

# ---- the shotgun ------------------------------------------------------------------------------------------------------
func _mpg_nodes() -> bool:
	if mpg_anchor != null and is_instance_valid(mpg_anchor) and gun_src != null and is_instance_valid(gun_src) \
			and gun_branch != null and is_instance_valid(gun_branch):
		gun_main = mpg_anchor
		return true
	mpg_anchor = null
	if cur_scene == null:
		return false
	var cp := cur_scene.find_child("main centerpiece pivot parent", true, false)
	var sec := cp.get_node_or_null("shotgun main parent/shotgun secondary parent") if cp != null else null
	var vis := sec.get_node_or_null("shotgun visible model parent") as Node3D if sec != null else null
	var mb := vis.get_node_or_null("shotgun mesh_base") as Node3D if vis != null else null
	var br := sec.get_node_or_null("shotgun base collider/mp_interaction branch (shotgun)") if sec != null else null
	mpg_fore = sec.get_node_or_null("rotator arm parent_fore stock/shotgun forestock") as Node3D if sec != null else null
	if mb == null or br == null:
		_mp_log("nogun", "the table's shotgun was not found")
		return false
	var a := Node3D.new()
	a.name = "VRBootGunAnchor"
	vis.add_child(a)
	a.transform = mb.transform * Transform3D(Basis.IDENTITY, MPG_OFF)
	mpg_anchor = a
	gun_src = mb
	gun_main = a
	gun_branch = br
	print("VRBoot: [mp] the table's shotgun is the single-player gun (", snappedf(a.global_transform.basis.x.length(), 0.001), " world units per model unit)")
	return true

func _mph_gun(edges: Dictionary) -> void:
	if not _in_mp_match() or not _mp_ok():
		if gun_state != 0:
			_mpg_release("left the match")
		return
	if not _mpg_nodes():
		if gun_state != 0:
			_mpg_release("no shotgun")
		return
	var held_game: bool = mp_props.get("is_holding_shotgun") == true
	_mpg_fast_tidy(mp_props.get("shotgun"), mpg_dt)
	_mpg_table_tick(held_game)
	match gun_state:
		0:
			var rb := _branch_world_box(gun_branch, false)
			gun_rest_ok = rb.size.x >= 0.0 and mpg_table != null and mpg_table.is_visible_in_tree()
			if gun_rest_ok:
				gun_rest_box = rb
				gun_rest_xf = gun_main.global_transform
			if held_game:
				# the game has lifted it (a laser click): it comes into the hand as well
				var hh0: Hand = mph_gun_hand if (mph_gun_hand != null and mph_gun_hand.was_active) else right_hand
				if not hh0.holding:
					_mpg_take(hh0, true)
		1:
			_mpg_held(edges, mpg_dt, held_game)
		5:
			_mpg_settle(mpg_dt)
		_:
			_mpg_release("unknown state")

# (iteration 55) The table gun. Iterations 51-54 used the game's own centerpiece gun and fought its visibility: the game
# hides it for every pickup, for your first-person item animations (beer, magnifier, saw) and for the others' third-person
# ones, its animations key it, it fades it in after a self-shot - so the gun vanished, or showed twice next to a stand-in.
# Now the game's table-gun meshes are never drawn in a match (render layers 0, set once) and ONE copy of them under the
# anchor is the table gun you see. Its parts follow the game's parts every frame (place, the cut-off piece, the fade); its
# pump copy is named as the single-player pump ("shotgun-forearm_003"), so the single-player racking finds it. It is shown
# when: the gun is not in your hand, and nobody holds it (any player's is_holding_shotgun), and the game wants it on the
# table - or you are using an item yourself (the game hides it then only for its own first-person animation), or nobody is
# using an item at all (a hidden flag left over).
func _mpg_table_tick(held_game: bool) -> void:
	if mpg_table == null or not is_instance_valid(mpg_table):
		_mpg_table_make()
	if mpg_table == null:
		return
	var show := gun_state == 0 and not held_game and _mpg_table_wanted()
	mpg_table.visible = show
	if not show:
		return
	var inv := mpg_anchor.global_transform.affine_inverse()
	for e in mpg_table_pairs:
		var o = e[0]
		var c = e[1]
		if not is_instance_valid(o) or not is_instance_valid(c):
			continue
		if not rit_pump_rest.has(c) and (c as Node3D).get_parent() == mpg_table:
			(c as Node3D).transform = inv * (o as Node3D).global_transform
		(c as Node3D).visible = _gun_part_vis(o)
		(c as GeometryInstance3D).transparency = (o as GeometryInstance3D).transparency

func _mpg_table_wanted() -> bool:
	var any_busy := false
	for n in _mp_users():
		if n.get("is_holding_shotgun") == true:
			return false
		if n != mp_props and n.get("is_interacting_with_item") == true:
			any_busy = true
	# (iteration 123) the game's own switch for the table gun: MP_ItemInteraction calls SetShotgunVisible_Global(false) while a player uses the saw, the
	# beer (or, first person, the magnifier) and shows that player's own gun (the "local" one) in their hands. The switch is the intermediary's
	# globalparent_shotgun_main; before, the first mesh INSIDE it was read (mpg_inner), whose own flag never changes: the copy stayed on the table
	# next to the gun in the other player's hands (the user: "it creates a copy of the gun for me").
	# (iteration 123) another VR player has the gun in hand (his mod shows it there at once; his game lifts it only at the trigger): not twice
	if _share_gun_out():
		return false
	var glob := _mpg_global_gun()
	var game_wants := glob == null or glob.visible
	if any_busy and not game_wants:
		return false                                   # another player has the gun for their item: also while your own hand holds something
	if mpi_wait != null or rit != "" or mpi_committed or item_hand != null:
		return true                                    # your own use of an item (the game hides its table gun for your first-person animation)
	return game_wants or not any_busy

func _mpg_global_gun() -> Node3D:
	if mpg_glob != null and is_instance_valid(mpg_glob):
		return mpg_glob
	var im = mp_props.get("intermediary") if mp_props != null else null
	var g = im.get("globalparent_shotgun_main") if im is Node and is_instance_valid(im) else null
	if g is Node3D and is_instance_valid(g):
		mpg_glob = g
		print("VRBoot: [mp] the game's table-gun switch: ", (g as Node).get_path())
	elif mpg_inner != null and is_instance_valid(mpg_inner):
		return mpg_inner
	return mpg_glob

var mpg_glob: Node3D = null         # (iteration 123) the game's globalparent_shotgun_main (its visible flag = the gun is on the table)

func _mp_users() -> Array:
	if t_alive >= mpg_users_t or mpg_users.is_empty():
		mpg_users_t = t_alive + 1.0
		mpg_users = cur_scene.find_children("user_properties", "", true, false) if cur_scene != null else []
	var out: Array = []
	for n in mpg_users:
		if is_instance_valid(n):
			out.append(n)
	return out

func _mpg_table_make() -> void:
	if mpg_anchor == null or not is_instance_valid(mpg_anchor) or gun_src == null or not is_instance_valid(gun_src):
		return
	mpg_table = Node3D.new()
	mpg_table.name = "VRBootTableGun"
	mpg_anchor.add_child(mpg_table)
	mpg_table_pairs.clear()
	mpg_inner = null
	for c in gun_src.get_children():
		if c is MeshInstance3D:
			mpg_inner = c
			break
	var inv := mpg_anchor.global_transform.affine_inverse()
	var meshes: Array = []
	_collect_meshes(gun_src, meshes)
	for o in meshes:
		var c := _mpg_mesh_copy(o)
		if c == null:
			continue
		mpg_table.add_child(c)
		c.transform = inv * (o as Node3D).global_transform
		c.set_meta("vrboot_src", o)
		mpg_table_pairs.append([o, c])
	if mpg_fore != null and is_instance_valid(mpg_fore):
		var fc := _mpg_mesh_copy(mpg_fore)
		if fc != null:
			fc.name = "shotgun-forearm_003"
			mpg_table.add_child(fc)
			fc.transform = inv * mpg_fore.global_transform
			mpg_table_pairs.append([mpg_fore, fc])
			var sub: Array = []
			_collect_meshes(mpg_fore, sub)
			for o in sub:
				var c2 := _mpg_mesh_copy(o)
				if c2 != null:
					fc.add_child(c2)
					c2.transform = mpg_fore.global_transform.affine_inverse() * (o as Node3D).global_transform
					mpg_table_pairs.append([o, c2])
	# the game's own: never drawn in a match (its visibility is the game's business; what you see is the copy)
	mpg_real.clear()
	var real: Array = gun_src.find_children("*", "VisualInstance3D", true, false)
	if mpg_fore != null and is_instance_valid(mpg_fore):
		real.append(mpg_fore)
		real.append_array(mpg_fore.find_children("*", "VisualInstance3D", true, false))
	for v in real:
		mpg_real[v] = (v as VisualInstance3D).layers
		(v as VisualInstance3D).layers = 0
	print("VRBoot: [mp] the table gun is drawn by the mod (", mpg_table_pairs.size(), " parts); the game's own is not drawn")

func _mpg_mesh_copy(o: Node) -> MeshInstance3D:
	var mi := o as MeshInstance3D
	if mi == null or mi.mesh == null:
		return null
	var c := MeshInstance3D.new()
	c.mesh = mi.mesh
	c.layers = int(mpg_real.get(mi, mi.layers)) if mi.layers == 0 else mi.layers
	if c.layers == 0:
		c.layers = 1
	c.material_override = mi.material_override
	for i in mi.mesh.get_surface_count():
		var m := mi.get_surface_override_material(i)
		if m != null:
			c.set_surface_override_material(i, m)
	return c

# More meshes into the copy in your hand (as _gun_clone does).
func _mpg_clone_add(n: Node3D) -> void:
	var meshes: Array = []
	if n is MeshInstance3D:
		meshes.append(n)
	_collect_meshes(n, meshes)
	for o in meshes:
		var mi: MeshInstance3D = o
		if mi.mesh == null:
			continue
		var c := MeshInstance3D.new()
		c.mesh = mi.mesh
		c.layers = int(mpg_real.get(mi, mi.layers)) if mi.layers == 0 else mi.layers
		if c.layers == 0:
			c.layers = 1
		for i in mi.mesh.get_surface_count():
			var m := mi.get_active_material(i)
			if m is StandardMaterial3D and (m as StandardMaterial3D).transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
				c.set_surface_override_material(i, _gun_lit_material(m as StandardMaterial3D))
			elif m != null:
				c.set_surface_override_material(i, m)
		gun_prop.add_child(c)
		gun_pairs.append([mi, c])

# The copy shows every part, whatever the game shows or hides of its own gun meanwhile (it hides it while it lifts its
# first-person gun); only the cut-off piece follows the game (sawn off, grown back).
func _gun_part_vis(o: Node) -> bool:
	if not _in_mp_match():
		return super(o)
	var p: Node = o.get_parent()
	if p != null and str(p.name) == "shotgun cut segment parent":
		return (p as Node3D).visible and (o as Node3D).visible
	return true

func _mpg_take(hh: Hand, committed: bool) -> void:
	if not _mpg_nodes():
		return
	gun_hand = hh
	mph_gun_hand = hh
	gun_state = 1
	gun_game = committed
	mpg_committed = committed
	mpg_ask_t = 0.0
	mpg_trig_wait = false
	mpg_pending = -1
	mpg_pre = false
	mpg_t_press = 0
	mpg_t_shoot = 0
	mpg_shot = false
	mpg_after = 0.0
	mpg_bang_prev = false
	mpg_target = -1
	mpg_seeked = false
	# (iteration 66) off: asking the game to lift the gun is the game's "I shoot now" (it locks your items and the gun stays
	# in your hand), so it is asked only at the trigger again; the shot still comes right away (shot as soon as the game
	# holds the gun, 59). With the gun in one hand you can take items with the other and put the gun back when you like.
	mpg_early = MPG_EARLY_LIFT and not committed and rit == ""
	mpg_lock_t = 0.0
	mpg_locked = false
	gun_fire_t = 0.0
	gun_sup_w = 0.0
	gun_sup_ok = false
	_gun_sup_drop()
	var other := "left" if hh == right_hand else "right"
	gun_sup_down[other] = true                         # a squeeze that is already on is not a new grab
	gun_sup_armed[other] = false
	gun_t = 0.0
	gun_aim = ""
	gun_recoil = 0.0
	gun_kick_t = -1.0
	gun_gy = GUN_MODEL_GRIP.y
	gun_put_t = -1.0
	gun_need_rack = false
	hh.holding = true
	gun_prop = _gun_clone()
	if gun_prop == null:
		gun_pairs.clear()
		gun_prop = _gun_make()
	else:
		for e in gun_pairs:                            # (the game's meshes are off the render layers: the copy is drawn)
			var c0 := e[1] as VisualInstance3D
			if c0 != null:
				c0.layers = maxi(int(mpg_real.get(e[0], 1)), 1)
		if mpg_fore != null and is_instance_valid(mpg_fore):
			# (iteration 56) the pump in your hand copies the table copy's pump: that one lies in the single-player gun's frame
			# (its y = along the barrel), so the single-player racking (_pump_step) moves it with either gun
			var fc := mpg_table.get_node_or_null("shotgun-forearm_003") as Node3D if (mpg_table != null and is_instance_valid(mpg_table)) else null
			_mpg_clone_add(fc if fc != null else mpg_fore)
		var ksh := mpg_anchor.get_node_or_null("shell parent") as Node3D
		if ksh != null:
			mpg_breech = Node3D.new()
			mpg_breech.name = "VRBootBreech"
			gun_prop.add_child(mpg_breech)
			mpg_breech.transform = mpg_anchor.global_transform.affine_inverse() * ksh.global_transform
	fx_root.add_child(gun_prop)
	if mpg_table != null and is_instance_valid(mpg_table):
		mpg_table.visible = false                      # (it is in your hand now)
	_gun_pose(hh, 0.0)
	hh.grip.trigger_haptic_pulse("haptic", 0.0, 0.7, 0.12, 0.0)
	print("VRBoot: [mp] took the shotgun with the ", hh.side, " hand", " (the game lifted it)" if committed else "")

func _mpg_held(edges: Dictionary, dt: float, held_game: bool) -> void:
	var hand := gun_hand
	if hand == null or not hand.was_active or gun_prop == null or not is_instance_valid(gun_prop):
		_mpg_release("lost the hand")
		return
	gun_t += dt
	_gun_pose(hand, dt)
	_gun_sup_update(hand, not mpg_shot, dt)
	_mpg_wait_tick(hand, dt)
	if held_game or mpg_committed:
		for n in _mph_gun_nodes():
			if n is Node3D and is_instance_valid(n):
				(n as Node3D).visible = false          # the game's own first-person gun: yours is in your hand
		mpg_fp_hidden = true
	var sg = mp_props.get("shotgun")
	var bang := false
	var live := false
	if sg != null and is_instance_valid(sg):
		for k in ["speaker_live", "speaker_blank"]:
			var sp = sg.get(k)
			if sp is Node and bool(sp.get("playing")):
				bang = true
				live = live or k == "speaker_live"
	if bang and not mpg_bang_prev and mpg_shot:
		# (iteration 111) the answer is here: the gun is let go (it was held still since the trigger) and kicks now
		var waited := float(Time.get_ticks_msec() - mpg_t_press) if mpg_t_press > 0 else -1.0
		var since_shoot := float(Time.get_ticks_msec() - mpg_t_shoot) if mpg_t_shoot > 0 else -1.0
		if mpg_pre:
			mpg_pre = false
			mpg_wait_t = 0.0
		gun_recoil = 1.0 if live else 0.0          # (121) a blank has no recoil
		hand.grip.trigger_haptic_pulse("haptic", 0.0, (1.0 if gun_sup_hand == null else 0.7) if live else 0.25, 0.2 if live else 0.05, 0.0)   # (121) a blank: only a click
		if gun_sup_hand != null:
			gun_sup_hand.grip.trigger_haptic_pulse("haptic", 0.0, 0.8 if live else 0.2, 0.2 if live else 0.05, 0.0)
		print("VRBoot: [mp] shot timing: trigger to bang ", waited, " ms (the game's Shoot call to bang ", since_shoot, " ms)")
		mpg_t_press = 0
		mpg_t_shoot = 0
		print("VRBoot: [mp] shotgun fired (", "live" if live else "blank", ")")
	mpg_bang_prev = bang
	# where it goes back: the centerpiece turns to whoever's turn it is, so this is taken every frame
	var rb := _branch_world_box(gun_branch, false)
	gun_rest_ok = rb.size.x >= 0.0
	if gun_rest_ok:
		gun_rest_box = rb
		gun_rest_xf = gun_main.global_transform
	if mpg_shot:
		mpg_after += dt
		_mpg_skip_to_bang(sg)
		if not held_game and mpg_after > 0.5:
			# (iteration 56) as in single player: after the shot the gun stays in your hand until you put it back on the table
			mpg_shot = false
			mpg_pre = false
			mpg_committed = false
			gun_game = false
			mpg_pending = -1
			mpg_put_show = true
			print("VRBoot: [mp] shot done - put the shotgun back on the table (its place is framed)")
		return
	var tgt := _mpg_aim(hand, dt)
	var ws := world_scale
	var my_turn: bool = _mp_allowed(gun_branch) and mp_props.get("major_permission_enabled") != false
	if not mpg_committed:
		for n in _mp_users():
			if n != mp_props and n.get("is_holding_shotgun") == true:
				_mpg_release("another player has taken it")   # (the game gave it to them: theirs is the one in their hands)
				return
		if not hand.grip_sq and gun_rest_ok and gun_sup_hand == null:
			var d := hand.grip.global_position.distance_to(gun_rest_xf * GUN_MODEL_GRIP)
			if mpg_put_show or d <= GUN_PUT_NEAR_M * 2.5 * ws:
				_pk_flat(gun_rest_box)
			if d <= GUN_PUT_NEAR_M * ws:
				_mpg_release("put back")
				return
		elif mpg_put_show and gun_rest_ok:
			_pk_flat(gun_rest_box)
	elif not held_game and gun_t > MPG_LIFT_WAIT_S:
		_mpg_release("the game did not lift it")
		_mp_turn_back("the host did not answer the request for the gun")        # (iteration 99)
		return
	elif not held_game:
		_net_wait("the gun")                           # (122)
		# (iteration 99) the host drops the request while its own copy of your last item is still playing: asked again
		mpg_ask_t += dt
		if mpg_ask_t >= MPG_ASK_RETRY_S and not _mp_host_playing() and mp_props.get("has_turn") != false:
			mpg_ask_t = 0.0
			var sg1 = mp_props.get("shotgun")
			if sg1 is Node and is_instance_valid(sg1):
				sg1.call("PickupShotgun")
				print("VRBoot: [mp] no answer from the host for the gun yet - asked again")
	# (iteration 58) the trigger fires at once: the game's pickup (its lift and "choose whom to shoot", 1.55 s) is asked for
	# as soon as you have the gun in your hand on your turn, so it is done while you aim (as in the game, where taking the
	# gun is the choice to shoot). Not when the gun was taken to rack it for the beer: then the trigger asks, as before.
	# (iteration 59) asked as soon as nothing else is going on any more (the gun taken while the saw was still in the other
	# hand waited for the trigger before, and the trigger then waited 1.55 s for the game's lift)
	var free_now := rit == "" and item_hand == null and mph_mode == "" and mpi_par == null and mpi_wait == null
	if mpg_early and my_turn and free_now and not mpg_committed and not mpg_shot and gun_t >= 0.15:
		var im0 = mp_props.get("interaction")
		if im0 is Node and is_instance_valid(im0):
			im0.set("activeInteractionBranch", gun_branch)
			im0.call("MainInteractionEvent")
			mpg_early = false
			mpg_committed = true
			gun_game = true
			gun_t = 0.0
			mpg_ask_t = 0.0
			print("VRBoot: [mp] shotgun in your hand on your turn - the game lifts it now (the trigger then fires at once)")
	# (iteration 99) as a guest the gun is asked for only when the host has played your last item to its end (a request
	# before is dropped there); a trigger pressed meanwhile is kept and goes off then
	var host_busy := _mp_host_playing()
	var press := bool(edges.get(hand.side, false))
	if mpg_trig_wait:
		if mpg_committed or not mpg_locked or not my_turn:
			mpg_trig_wait = false
			mpg_pre = false
		elif not host_busy:
			mpg_trig_wait = false
			press = true
			print("VRBoot: [mp] the host has played your item: the trigger goes off now")
	if press and mpg_pending < 0 and not mpg_committed and not my_turn:
		hand.grip.trigger_haptic_pulse("haptic", 0.0, 0.2, 0.04, 0.0)
		print("VRBoot: [mp] shotgun trigger - not your turn")
	elif press and mpg_pending < 0:
		if not mpg_locked:
			hand.grip.trigger_haptic_pulse("haptic", 0.0, 0.2, 0.04, 0.0)
			print("VRBoot: [mp] shotgun trigger - not aimed at anybody yet")
		elif host_busy and not mpg_committed:
			mpg_trig_wait = true
			_mpg_prefire(hand, "the host is still playing your item")    # (iteration 106) the kick is felt now, the game's shot follows
			print("VRBoot: [mp] shotgun trigger - the host is still playing your item: the trigger goes off when it is done")
		else:
			if not mpg_committed:
				var im = mp_props.get("interaction")
				if im is Node and is_instance_valid(im):
					im.set("activeInteractionBranch", gun_branch)
					im.call("MainInteractionEvent")    # the game's own pickup request
				mpg_committed = true
				gun_game = true
				gun_t = 0.0
				mpg_ask_t = 0.0
			mpg_early = false
			mpg_pending = tgt
			if mpg_t_press == 0:
				mpg_t_press = Time.get_ticks_msec()
				_mpg_probe_shell()
			_mpg_prefire(hand, "the game has not lifted the gun yet" if not held_game else "waiting for the host's bang")    # (iteration 111) every shot waits for the host's answer
			print("VRBoot: [mp] shotgun trigger at socket ", tgt, " (you are ", mp_props.get("socket_number"), "; ", mpg_aim_why, ")")
	if mpg_pending >= 0 and held_game:
		var lm = mp_props.get("look_manager")
		# (iteration 59) the game has lifted the gun (is_holding_shotgun): shoot now, without waiting the 1.55 s of its lift
		# animation for "choose whom to shoot" (look_manager.checking); what that animation switches on afterwards (target
		# choice, cursor, prompts) is switched off again by _mpg_fast_tidy
		if lm != null and sg != null:
			mpg_fast_t = 0.0 if lm.get("checking") == true else 4.0
			sg.call("Shoot", null, mpg_pending)
			mpg_t_shoot = Time.get_ticks_msec()
			if mpg_t_press > 0:
				print("VRBoot: [mp] shot timing: trigger to the game's Shoot call ", Time.get_ticks_msec() - mpg_t_press, " ms")
			hand.grip.trigger_haptic_pulse("haptic", 0.0, 0.5, 0.06, 0.0)
			mpg_shot = true
			mpg_after = 0.0
			mpg_pending = -1
			print("VRBoot: [mp] the game shoots")

# (iteration 111) The wait after the trigger. As a guest the shot is the host's to answer: it comes back only after the host has played your last item
# and lifted the gun, and the game's bang comes after that (seconds). The user: "after the player fires, freeze the gun and vibrate the controller in a
# heartbeat manner to tell that the player is waiting". So at the press the hand gets one click, the gun stays where it was (it is held still, the hand
# may move), and the controller (the second hand's too, softer) beats lub-dub once a second until the game's bang; then the gun is let go and kicks
# for real. (Iteration 106 kicked at once; the kick now waits for the bang, so the hand and the ear agree.) Nothing here depends on the shell.
func _mpg_prefire(hand: Hand, why: String) -> void:
	if mpg_pre or hand == null:
		return
	mpg_pre = true
	mpg_wait_t = 0.0
	mpg_hb_t = 0.0
	mpg_hand_frz = {}
	if mpg_t_press == 0:
		mpg_t_press = Time.get_ticks_msec()
		_mpg_probe_shell()
	if gun_prop != null and is_instance_valid(gun_prop):
		mpg_freeze_xf = gun_prop.global_transform
	hand.grip.trigger_haptic_pulse("haptic", 0.0, 0.6, 0.05, 0.0)
	print("VRBoot: [mp] trigger pressed, waiting for the host (", why, "): the gun is held still, the controller beats")

func _mpg_wait_tick(hand: Hand, dt: float) -> void:
	if not mpg_pre:
		return
	mpg_wait_t += dt
	if mpg_wait_t > MPG_WAIT_MAX_S:
		mpg_pre = false
		print("VRBoot: [mp] no bang after ", MPG_WAIT_MAX_S, " s - the gun is let go")
		return
	if gun_prop != null and is_instance_valid(gun_prop):
		gun_prop.global_transform = mpg_freeze_xf
	# (112) "the gun now freezes but hands dont": the drawn hands followed the controllers while the gun stood still. The hand that holds the gun and the one
	# that supports it keep their place of the first frame of the wait (the gun code writes them anew each frame, so this runs after it).
	for hh in [hand, gun_sup_hand]:
		if hh == null or not is_instance_valid((hh as Hand).visual):
			continue
		var key: String = (hh as Hand).side
		if not mpg_hand_frz.has(key):
			mpg_hand_frz[key] = (hh as Hand).visual.global_transform
		(hh as Hand).visual.global_transform = mpg_hand_frz[key]
	mpg_hb_t += dt
	var hb := fmod(mpg_hb_t, MPG_HB_PERIOD_S)
	var prev := fmod(maxf(mpg_hb_t - dt, 0.0), MPG_HB_PERIOD_S)
	if mpg_hb_t - dt <= 0.0 or hb < prev:                                  # a new beat starts
		_mpg_beat(hand, 0.55, 0.09)
	elif prev < MPG_HB_GAP_S and hb >= MPG_HB_GAP_S:                       # the second, weaker one
		_mpg_beat(hand, 0.32, 0.07)

func _mpg_beat(hand: Hand, amp: float, dur: float) -> void:
	hand.grip.trigger_haptic_pulse("haptic", 0.0, amp, dur, 0.0)
	if gun_sup_hand != null:
		gun_sup_hand.grip.trigger_haptic_pulse("haptic", 0.0, amp * 0.6, dur, 0.0)

# (iteration 111) What the game's state says about shells when you fire (names that tell: shell / sequence / chamber / live / blank). To find out what the
# guest knows and what only the host has: the next step (an answer sent ahead of the game's own) needs the host's variable.
func _mpg_probe_shell() -> void:
	var out := []
	var gs = _mp_game_state()
	var srcs := [["game state", gs], ["your properties", mp_props if _mp_ok() else null], ["shotgun", mp_props.get("shotgun") if _mp_ok() else null]]
	for e in srcs:
		var o = e[1]
		if o == null or not is_instance_valid(o):
			continue
		for pr in (o as Object).get_property_list():
			var nm := str(pr.get("name", ""))
			var low := nm.to_lower()
			if low.contains("shell") or low.contains("sequence") or low.contains("chamber") or low.contains("live") or low.contains("blank"):
				var v := str((o as Object).get(nm))
				out.append(str(e[0]) + "." + nm + "=" + (v.substr(0, 60) if v.length() > 60 else v))
	print("VRBoot: [mp] shell variables at the trigger: ", out if not out.is_empty() else "none found")

# Whom the barrel points at: you (as in single player: the barrel through your head or at your mouth) or the player whose
# head is nearest to the line of the barrel. Steady for GUN_AIM_S = aimed.
# (iteration 125) Where a player's head is, for aiming: at his seat, where yours is at your seat (every seat is the same scene turned about the table).
# Not his game camera: the game moves it (looking at another player glides it toward that player; everyone looks at the shooter), so it could sit
# near YOUR head while you aimed at yourself, and the gun took him.
func _mpg_seat_head(n: Node, my_head: Vector3) -> Variant:
	var mine := mp_props.get("instance_root") as Node3D
	var his := n.get("instance_root") as Node3D
	if mine != null and his != null and is_instance_valid(mine) and is_instance_valid(his) and mine.is_inside_tree() and his.is_inside_tree():
		return his.global_transform * (mine.global_transform.affine_inverse() * my_head)
	var cm = n.get("cam")
	var c = cm.get("cam") if cm != null else null
	if c is Node3D:
		return (c as Node3D).global_position
	return null

const MPG_SELF_KEEP := 1.6          # (iteration 125) once you are the target, the barrel may be this many times GUN_SELF_DEG off your head
var mpg_aim_why := ""               # the angles of the last aim check (logged)

func _mpg_aim(hand: Hand, dt: float) -> int:
	var ws := world_scale
	var dir := gun_dir_cache.normalized()
	var head := xr_cam.global_position
	var from := hand.grip.global_position
	var to_head := head - from
	var me := int(mp_props.get("socket_number"))
	var cand := -1
	# (iteration 125) The user: "I could not shoot myself in multiplayer in the last round". The log (18:39): "aimed at yourself" and "aimed at socket 0"
	# took turns and the trigger fired at socket 0. Before, "you" was tested first and, whenever it missed for a moment (the barrel just outside 24 deg,
	# the hand outside 0.12 - 1.1 m), the nearest OTHER head within 25 deg won at once. Now every head competes by its angle to the barrel: yours with
	# GUN_SELF_DEG (wider, x MPG_SELF_KEEP, while you are already the target), the others with MPH_AIM_DEG; the smallest angle wins. The mouth check of
	# single player still counts as you.
	var a_me := dir.angle_to(to_head) if to_head.length() > 0.08 * ws and to_head.length() < 1.4 * ws else PI
	var self_lim := deg_to_rad(GUN_SELF_DEG) * (MPG_SELF_KEEP if mpg_target == me else 1.0)
	var self_ok := a_me < self_lim or _gun_face_aim(from, dir, true, 1.5 if mpg_target == me else 1.0)
	if self_ok:
		cand = me
	if t_alive >= mpg_users_t:
		mpg_users_t = t_alive + 1.0
		mpg_users = cur_scene.find_children("user_properties", "", true, false)
	var best := deg_to_rad(MPH_AIM_DEG)
	var other := -1
	mpg_aim_why = "you %.0f deg" % rad_to_deg(a_me)
	for n in mpg_users:
		if not is_instance_valid(n) or n == mp_props or n.get("socket_number") == null:
			continue
		if int(n.get("health_current") if n.get("health_current") != null else 0) <= 0:
			continue
		var hp = _mpg_seat_head(n, head)
		if hp == null:
			continue
		var a := dir.angle_to((hp as Vector3) - from)
		mpg_aim_why += ", socket %d %.0f deg" % [int(n.get("socket_number")), rad_to_deg(a)]
		if a < best:
			best = a
			other = int(n.get("socket_number"))
	if other >= 0 and (not self_ok or best < a_me * 0.5):
		cand = other                                   # another head is on the barrel line, clearly closer to it than yours
	if cand != mpg_target:
		mpg_target = cand
		mpg_lock_t = 0.0
	else:
		mpg_lock_t += dt
	var locked := cand >= 0 and mpg_lock_t >= GUN_AIM_S
	if locked != mpg_locked:
		mpg_locked = locked
		if locked:
			hand.grip.trigger_haptic_pulse("haptic", 0.0, 0.35, 0.05, 0.0)
			print("VRBoot: [mp] shotgun aimed at ", "yourself" if cand == me else "socket " + str(cand), " - the trigger fires (", mpg_aim_why, ")")
	return cand

func _mpg_settle_start() -> void:
	_gun_sup_drop()
	if gun_hand != null:
		gun_hand.holding = false
	gun_hand = null
	mpg_settle_t = 0.0
	mpg_settle_from = gun_prop.global_transform
	gun_state = 5

func _mpg_settle(dt: float) -> void:
	mpg_settle_t += dt
	if gun_prop == null or not is_instance_valid(gun_prop):
		_mpg_release("back on the table")
		return
	var w := clampf(mpg_settle_t / GUN_PUT_SNAP_S, 0.0, 1.0)
	w = w * w * (3.0 - 2.0 * w)
	gun_prop.global_transform = mpg_settle_from.interpolate_with(gun_main.global_transform, w)
	if mpg_settle_t >= GUN_PUT_SNAP_S:
		_mpg_release("back on the table")

func _mpg_release(why: String) -> void:
	_gun_sup_drop()
	gun_pairs.clear()
	if gun_prop != null and is_instance_valid(gun_prop):
		gun_prop.queue_free()
	gun_prop = null
	gun_flash = null
	if mpg_fp_hidden:
		mpg_fp_hidden = false
		for n in _mph_gun_nodes():
			if n is Node3D and is_instance_valid(n):
				(n as Node3D).visible = true
	if gun_hand != null:
		gun_hand.holding = false
	gun_hand = null
	gun_state = 0
	gun_game = false
	gun_recoil = 0.0
	gun_kick_t = -1.0
	mpg_committed = false
	mpg_trig_wait = false
	mpg_pending = -1
	mpg_pre = false
	mpg_t_press = 0
	mpg_t_shoot = 0
	mpg_shot = false
	mpg_locked = false
	mpg_target = -1
	mpg_put_show = false
	if mpg_breech != null and is_instance_valid(mpg_breech):
		mpg_breech.queue_free()
	mpg_breech = null
	if mpg_table != null and is_instance_valid(mpg_table) and _mp_ok():
		_mpg_table_tick(mp_props.get("is_holding_shotgun") == true)   # (the same frame: no blink between the two copies)
	print("VRBoot: [mp] shotgun back on the table (", why, ")")


# ---- (iteration 58) the gun holder waits until the gun is down ------------------------------------------------------------
func _mpc_tick(delta: float) -> void:
	if mpc_node != null and not is_instance_valid(mpc_node):
		mpc_node = null
	if mpc_node == null:
		mpc_find_t -= delta
		if mpc_find_t > 0.0 or cur_scene == null:
			return
		mpc_find_t = 1.0
		mpc_node = _mpc_find(cur_scene)
		mpc_still_t = 0.0
		if mpc_node == null:
			return
	var n := mpc_node
	if n.get("vr_hold") == null:
		# swapped only when it has stood still a while (none of its own timers is running then)
		mpc_still_t = mpc_still_t + delta if n.get("moving") == false else 0.0
		if mpc_still_t >= 1.5:
			_mpc_swap(n)
		return
	var want := gun_state != 0
	if want and n.get("vr_hold") != true:
		n.set("vr_hold", true)
		print("VRBoot: [mp] the gun holder waits while the gun is in your hand")
	elif not want and n.get("vr_hold") == true:
		var q = n.get("vr_queue")
		n.call("vr_release")
		print("VRBoot: [mp] the gun is down: the gun holder ", "turns now" if q is Array and not (q as Array).is_empty() else "had nothing to do")

func _mpc_find(root: Node) -> Node:
	for c in root.find_children("*", "Node", true, false):
		var sc = (c as Node).get_script()
		if sc is Script and (sc as Script).resource_path == mpc_base:
			return c
	return null

func _mpc_swap(n: Node) -> void:
	if not _mp_swap_script(n, MPC_SUB_SRC % mpc_base):
		print("VRBoot: [mp] gun holder: could not make its waiting script")
		mpc_node = null
		mpc_find_t = 1e9
		return
	print("VRBoot: [mp] gun holder found (", n.name, "): it now waits while the gun is in your hand")

# (58/67) Gives a game node a small subclass of its own script (the values of its script variables carried over).
func _mp_swap_script(n: Node, src: String) -> bool:
	var vals := {}
	for p in n.get_property_list():
		if int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE:
			vals[p["name"]] = n.get(p["name"])
	var g := GDScript.new()
	g.source_code = src
	if g.reload() != OK:
		return false
	var proc := n.is_processing()
	n.set_script(g)
	for k in vals:
		n.set(k, vals[k])
	n.set_process(proc)
	return true

# (iteration 58) The game's first-person shoot animation ("user shoot left" ...) lifts the gun to the face for about a second
# before its ShootingOutcome key (the bang, the flash, the shell). Your gun is already aimed in your hand, so the animation is
# moved on to just before that key when the host's answer starts it: the bang comes right after the trigger.
func _mpg_skip_to_bang(sg) -> void:
	if mpg_seeked or sg == null or not is_instance_valid(sg):
		return
	var ap = sg.get("animator_shotgun")
	if not (ap is AnimationPlayer) or not (ap as AnimationPlayer).is_playing():
		return
	var a := ap as AnimationPlayer
	var nm := str(a.current_animation)
	if not nm in ["user shoot forward", "user shoot left", "user shoot right", "user shoot self"]:
		return
	mpg_seeked = true
	var anim := a.get_animation(nm)
	var tk := _anim_method_time(anim, "ShootingOutcome")
	if tk > 0.1 and a.current_animation_position < tk - 0.08:
		a.seek(tk - 0.04, true)
		print("VRBoot: [mp] the game's '", nm, "' moved on to its bang (", snappedf(tk, 0.01), " s)")

func _anim_method_time(anim: Animation, method: String) -> float:
	if anim == null:
		return -1.0
	for ti in anim.get_track_count():
		if anim.track_get_type(ti) != Animation.TYPE_METHOD:
			continue
		for k in anim.track_get_key_count(ti):
			if str(anim.method_track_get_name(ti, k)) == method:
				return anim.track_get_key_time(ti, k)
	return -1.0

# (iteration 58) The saw's sounds in multiplayer: the single-player code plays its clip as you saw (the sawing while the blade
# moves, the cut-through when it is done); there the clip comes from the single-player animation, which a match does not
# have, so it is loaded by its path. The game's own saw sound (played when the host answers the use request, after the cut)
# is stopped for a few seconds after the cut so that it is not heard late a second time.
func _anim_stream(anim_name: String, word: String) -> AudioStream:
	var s := super(anim_name, word)
	if s != null or not _in_mp_match() or not MPS_SP_SND.has(word):
		return s
	var path: String = MPS_SP_SND[word]
	if ResourceLoader.exists(path):
		return load(path) as AudioStream
	return null

func _mps_tick(delta: float) -> void:
	if mps_mute_t <= 0.0:
		return
	if mpi_wait != null and not mpi_seen and mpi_wait_t <= MPI_ANSWER_S:
		mps_mute_t = maxf(mps_mute_t, MPS_MUTE_AFTER_S)         # (iteration 106) no answer from the host yet: its sounds are still to come
	mps_mute_t -= delta
	var imgr = mp_props.get("item_manager") if _mp_ok() else null
	if imgr == null or not is_instance_valid(imgr):
		return
	# (iteration 106) both of the game's late sounds: the pick-up one (the item is in your hand already) and the item's own
	for k in ["speaker_fp_initial_interaction", "speaker_fp_grab_item_on_table"]:
		var sp = imgr.get(k)
		if (sp is AudioStreamPlayer2D or sp is AudioStreamPlayer or sp is AudioStreamPlayer3D) and bool(sp.get("playing")):
			sp.call("stop")
			print("VRBoot: [mp] the game's ", mps_mute_name, " sound (", k, ") stopped (heard already as you used it)")
			if k == "speaker_fp_initial_interaction":
				mps_mute_t = minf(mps_mute_t, 0.3)

# (iteration 59) After a shot made before the game's pickup animation had finished, that animation still ends by switching on
# the "choose whom to shoot" state (look_manager.checking, the players' hover pans, the cursor, the target prompts, the "you"
# label). The game's own Shoot switches these off; the same is done here when they come on after the shot.
func _mpg_fast_tidy(sg, dt: float) -> void:
	if mpg_fast_t <= 0.0:
		return
	mpg_fast_t -= dt
	var lm = mp_props.get("look_manager")
	if lm == null or lm.get("checking") != true or sg == null or not is_instance_valid(sg):
		return
	lm.set("checking", false)
	var imd = sg.get("intermediary")
	var ih = imd.get("instance_handler") if imd != null else null
	var arr = ih.get("instance_property_array") if ih != null else null
	if arr is Array:
		for pr in arr:
			var hp = pr.get("hover_pan") if pr != null else null
			if hp != null and hp.has_method("Disable"):
				hp.call("Disable")
	var cur = sg.get("cursor")
	if cur != null and cur.has_method("SetCursor"):
		cur.call("SetCursor", false, false)
	if sg.has_method("SetTargetControllerPrompts"):
		sg.call("SetTargetControllerPrompts", false)
	var uy = sg.get("ui_you")
	if uy is Node and (uy as Node).get_child_count() > 0 and (uy as Node).get_child(0) is AnimationPlayer:
		((uy as Node).get_child(0) as AnimationPlayer).play("hide")
	mpg_fast_t = 0.0
	print("VRBoot: [mp] the game's lift animation ended after the shot - its target choice switched off again")

# (iteration 67) The beer: the single-player rack (your hands) throws the shell out of the gun; the game's own beer animation
# throws its shell out as well ("single shell parent_shell ejection" of your player), so two shells flew. The game's is kept
# off the render layers for a few seconds after the beer.
func _mpb_tick(delta: float) -> void:
	if mpb_hide_t <= 0.0:
		return
	mpb_hide_t -= delta
	var root = mp_props.get("instance_root") if _mp_ok() else null
	var ej := (root as Node).get_node_or_null("single shell parent_shell ejection") if root is Node else null
	if mpb_hide_t > 0.0 and ej != null:
		for c in ej.find_children("*", "MeshInstance3D", true, false):
			var mi := c as MeshInstance3D
			if not mpb_layers.has(mi):
				mpb_layers[mi] = mi.layers
			mi.layers = 0
		return
	for mi in mpb_layers:
		if is_instance_valid(mi):
			(mi as MeshInstance3D).layers = int(mpb_layers[mi])
	mpb_layers.clear()
	mpb_hide_t = 0.0

# (iteration 71) see MPII_SUB_SRC: swapped while the item interaction is idle
func _mpii_tick(delta: float) -> void:
	var ii = mp_props.get("item_interaction")
	if not (ii is Node) or not is_instance_valid(ii):
		return
	var n := ii as Node
	if n.get("vr_early") != null or mpii_node == n:
		return
	var sc = n.get_script()
	if not (sc is Script) or (sc as Script).resource_path != mpii_base:
		return
	var ap = n.get("animator_items_firstperson")
	var busy: bool = mp_props.get("is_interacting_with_item") == true or (ap is AnimationPlayer and (ap as AnimationPlayer).is_playing())
	mpii_idle_t = 0.0 if busy else mpii_idle_t + delta
	if mpii_idle_t >= 1.0:
		mpii_node = n
		if _mp_swap_script(n, MPII_SUB_SRC % [mpii_base, str(MPII_EARLY_S)]):
			print("VRBoot: [mp] your items: the turn goes on as soon as you have used one (not after the game's animation)")
		else:
			print("VRBoot: [mp] your items: could not make the early turn hand-back")

func _mpe_tick(delta: float) -> void:
	var sg = mp_props.get("shotgun")
	if not (sg is Node) or not is_instance_valid(sg):
		return
	var n := sg as Node
	if n.get("vr_hold") == null:
		if mpe_node == n:
			return                                   # (the swap failed once: not again)
		var sc = n.get_script()
		if not (sc is Script) or (sc as Script).resource_path != mpe_base:
			return
		# swapped only while nothing of it runs: no gun in any hand, its animation still, for a while
		var ap = n.get("animator_shotgun")
		var busy: bool = gun_state != 0 or mp_props.get("is_holding_shotgun") == true \
			or (ap is AnimationPlayer and (ap as AnimationPlayer).is_playing())
		mpe_idle_t = 0.0 if busy else mpe_idle_t + delta
		if mpe_idle_t >= 2.0:
			mpe_node = n
			if _mp_swap_script(n, MPE_SUB_SRC % mpe_base):
				print("VRBoot: [mp] your shotgun: the turn now ends only after the gun is back on the table")
			else:
				print("VRBoot: [mp] your shotgun: could not make its waiting check")
		return
	var want := gun_state != 0
	if n.get("vr_hold") != want:
		n.set("vr_hold", want)
	# a reminder (the frame on its place is shown already) while the game waits for the gun after the shot
	if want and mpg_shot and mpg_after > 3.0:
		mpe_remind_t -= delta
		if mpe_remind_t <= 0.0:
			mpe_remind_t = 2.0
			var gh: Hand = right_hand if right_hand.holding else left_hand
			gh.grip.trigger_haptic_pulse("haptic", 0.0, 0.35, 0.12, 0.0)
			print("VRBoot: [mp] the game waits - put the shotgun back on the table to end the turn")
	else:
		mpe_remind_t = 0.0

# ---- (iteration 122) the network-lag notice ----------------------------------------------------------------------------------
# The user: "add a hovering icon/text to tell the user that there are network errors as they happen, also when taking items out of the box, in any place
# where network lag happens; fade it in 2 s after the lag starts". The waits: an item's use (mpi_wait until the host's answer is played), the gun's
# lift after a request, the trigger waiting for the host's shot (mpg_pre), the item out of the briefcase, the item onto a slot (38).
const NET_LAG_FADE_S := 0.4
var net_lag_label: Label3D = null
var net_lag_a := 0.0
var net_lag_on := false

func _net_lag_tick(delta: float) -> void:
	if not _in_mp_match():
		net_waits.clear()
		mp_case_ask_t = -1.0
		mp_grid_ask_t = -1.0
	else:
		if mpi_wait != null and is_instance_valid(mpi_wait) and not mpi_seen and mpi_wait_t <= MPI_ANSWER_S:
			_net_wait("the " + mpi_wait_name)
		if mpg_pre:
			_net_wait("the shot")
	var what := ""
	var age := 0.0
	for k in net_waits.keys():
		var e: Array = net_waits[k]
		if t_alive - float(e[1]) > NET_LAG_GAP_S:
			net_waits.erase(k)
			continue
		var a := t_alive - float(e[0])
		if a > age:
			age = a
			what = str(k)
	var want := age >= NET_LAG_SHOW_S
	if want != net_lag_on:
		net_lag_on = want
		print("VRBoot: [mp] network lag notice ", "shown: waiting for the host for " + what + " (" + str(snappedf(age, 0.1)) + " s)" if want else "gone")
	net_lag_a = move_toward(net_lag_a, 1.0 if want else 0.0, delta / NET_LAG_FADE_S)
	if net_lag_a <= 0.0:
		if net_lag_label != null and is_instance_valid(net_lag_label):
			net_lag_label.visible = false
		return
	if net_lag_label == null or not is_instance_valid(net_lag_label):
		net_lag_label = Label3D.new()
		net_lag_label.name = "VRBootNetLag"
		net_lag_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		net_lag_label.no_depth_test = true
		net_lag_label.shaded = false
		net_lag_label.font = _game_font()
		net_lag_label.font_size = 48
		net_lag_label.outline_size = 12
		net_lag_label.pixel_size = 0.0005
		net_lag_label.render_priority = 106
		net_lag_label.outline_render_priority = 105
		fx_root.add_child(net_lag_label)
	if want:
		net_lag_label.text = "( ! )  NETWORK LAG\nwaiting for the host: %s  %d s" % [what, int(age)]
	net_lag_label.visible = true
	net_lag_label.modulate = Color(1.0, 0.78, 0.25, net_lag_a)
	net_lag_label.outline_modulate = Color(0, 0, 0, net_lag_a)
	if xr_cam != null and is_instance_valid(xr_cam):
		var ws := world_scale
		var cam := xr_cam.global_transform
		var fwd := -cam.basis.z
		net_lag_label.global_position = cam.origin + fwd * (0.7 * ws) + cam.basis.y * (-0.22 * ws)    # ahead, a little under the middle of the view
		net_lag_label.scale = Vector3.ONE * ws
