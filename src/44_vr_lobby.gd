# The VR-only lobby: a switch in the game's lobby screen, what a VR-only lobby does, and the "VR" mark in the lobby search
# (Part of the Buckshot Roulette VR mod. Chain position 44: this file extends 43_online.gd; see src/README.md.)
extends "43_online.gd"

# (iteration 101) The user: "have an option for VR only lobby above the public lobby button; identify what should happen when it is actually a VR only
# lobby and make those changes". The game's lobby screen (mp_lobby) shows the host a "FRIENDS ONLY" tick box (ticked = friends only, not ticked = public)
# and the player limit under the lobby id buttons. A "VR ONLY" tick box of the same look is put in the place of the friends-only one (which, and the player limit below it, move down one row for the host; iteration 111: before, the invite / copy id
# buttons moved up into the "customize match settings" line). What a VR-only lobby does:
#   1. It is marked in the Steam lobby data ("vr_only" = "1"); every mod shows "VR ONLY" next to the table's header and a gold "VR" next to the lobby in
#      the lobby search. The mark lives in the lobby, so a new host after a host change goes on with it, and a new lobby starts without it.
#   2. Only players who run the mod IN VR may stay. A player counts when the handshake of 43_online.gd (the lobby member data) is there; a player without
#      the mod, or with it on a flat screen (the mod idles there and says nothing), has VRL_GRACE_S seconds after joining (or after the switch went on) and is
#      then removed by the host's mod with the game's own kick (LobbyManager.KickPlayerInLobby: the game tells everyone and the player leaves with
#      the game's "kicked" message). The host sees a note in the game's console line under the lobby id.
#   3. While somebody without the mod is still there the host's START button is greyed out and cannot be pressed.
#   4. Joining cannot be stopped by a mod (the game decides who may join and a player without the mod has no mod to ask), so the removal is the way.
# The switch is the host's; a player who is not the host sees the mark only.

const VRL_KEY := "vr_only"
const VRL_GRACE_S := 15.0                          # a joining player has this long to say he runs the mod (Steam may lag a few seconds)
const VRL_RETRY_S := 8.0                           # a removal that did not work is asked again after this long
const VRL_TICK_S := 0.5
const VRL_ROW := "VRBootOnlyRow"
const VRL_TAG := "VRBootOnlyTag"
const VRL_BELOW := 70.0                            # (iteration 111) rows this close under the friends-only box (the player limit) move down with it
const VRL_BELOW_X := 80.0
const VRL_SHIFT := 21.0                            # the game's rows are 21 (lobby screen units) apart
const VRL_GOLD := Color(1.0, 0.85, 0.15)
const VRL_TEXT := "VR ONLY"

var vrl_t := 0.0
var vrl_row: Label = null
var vrl_mark: CanvasItem = null
var vrl_tag: Label = null
var vrl_on := false                                # the lobby says VR only
var vrl_hold := 0.0                                # after your own switch the value you set is trusted this long (Steam's answer can lag)
var vrl_hold_val := false
var vrl_seen := {}                                 # steam id -> t_alive when first seen without the mod
var vrl_kicked := {}                               # steam id -> t_alive of the last removal
var vrl_orig := {}                                 # a Control -> its position before the host's layout
var vrl_blocked := false
var vrl_removed := 0                               # how many removals were sent (the log and the tests)

# Every VRL_TICK_S, in the lobby screen only.
func _vrl_tick(delta: float) -> void:
	vrl_t -= delta
	if vrl_t > 0.0:
		return
	vrl_t = VRL_TICK_S
	if vrl_hold > 0.0:
		vrl_hold = maxf(vrl_hold - VRL_TICK_S, 0.0)
	if cur_scene == null or cur_scene.name != "mp_lobby":
		_vrl_reset()
		return
	var lui := cur_scene.get_node_or_null("standalone managers/lobby ui")
	var lm := cur_scene.get_node_or_null("standalone managers/lobby manager")
	var st := _online_steam()
	var lid := _online_lobby_id()
	var g := _mp_globals()
	if lui == null or st == null or g[1] == null or lid <= 0 or not _online_has(st, "getLobbyData"):
		_vrl_row_remove(lui)
		_vrl_tag_set(lui, false)
		_vrl_start_gate(lui, false)
		vrl_on = false
		if lui != null and st != null and _online_has(st, "getLobbyData"):
			_vrl_list_badges(st, lui)                # (iteration 104) the lobby search marks the VR ONLY lobbies also before you are in one
		return
	var me := int(g[1].get("STEAM_ID")) if g[1].get("STEAM_ID") != null else 0
	var host := int(g[1].get("HOST_ID")) if g[1].get("HOST_ID") != null else 0
	var is_host := me != 0 and me == host
	var only := _vrl_read(st, lid)
	if only != vrl_on:
		vrl_on = only
		vrl_seen.clear()
		vrl_kicked.clear()
		print("VRBoot: [lobby] VR only lobby: ", "ON" if only else "off")
	if is_host and _vrl_row_ensure(lui):
		var fo = lui.get("ui_friends_only_toggle")
		vrl_row.visible = (fo as CanvasItem).visible if fo is CanvasItem else true      # (follows the game's own tick box: hidden when it is)
		if vrl_mark != null and is_instance_valid(vrl_mark):
			vrl_mark.visible = only
		_vrl_layout(lui, true)
	else:
		_vrl_row_remove(lui)
	_vrl_tag_set(lui, only)
	var waiting := false
	if is_host and only:
		waiting = _vrl_enforce(st, lid, lm, g[1], me)
	_vrl_start_gate(lui, waiting)
	_vrl_list_badges(st, lui)

func _vrl_read(st: Object, lid: int) -> bool:
	if vrl_hold > 0.0:
		return vrl_hold_val
	return str(st.call("getLobbyData", lid, VRL_KEY)) == "1"

func _vrl_reset() -> void:
	# (iteration 104) what was put into the lobby screen goes with it (the references were only dropped before: the tag and the row could stay behind
	# when the screen stayed), and the invite / copy id buttons are back where the game has them
	for n in [vrl_row, vrl_tag]:
		if n != null and is_instance_valid(n):
			(n as Node).queue_free()
	for n in vrl_orig:
		if is_instance_valid(n):
			(n as Control).position = vrl_orig[n]
	vrl_row = null
	vrl_mark = null
	vrl_tag = null
	vrl_orig.clear()
	vrl_seen.clear()
	vrl_kicked.clear()
	vrl_blocked = false
	vrl_on = false

# ---- the switch ------------------------------------------------------------------------------------------------------------------------
# A copy of the game's friends-only tick box (same font, colour, size, tick frame), put one row above it. The copy has no game script: its button
# calls us; hover and the click sound are done here the way the game's button class does them.
func _vrl_row_ensure(lui: Node) -> bool:
	if vrl_row != null and is_instance_valid(vrl_row) and vrl_row.is_inside_tree():
		return true
	var src = lui.get("ui_friends_only_toggle")
	if not (src is Label) or not is_instance_valid(src) or (src as Node).get_parent() == null:
		return false
	var row := (src as Label).duplicate(0) as Label        # 0: no scripts, no signals, no groups
	row.name = VRL_ROW
	row.text = VRL_TEXT
	row.visible = true
	row.modulate.a = 1.0
	_vrl_note(lui)
	row.position = (vrl_orig[src] as Vector2) if vrl_orig.has(src) else (src as Label).position     # (iteration 111) the VR row takes the friends-only box's own place, which then moves down
	var btn: Button = null
	vrl_mark = null
	for c in row.get_children():
		if c is Button and btn == null:
			btn = c as Button
			for cc in btn.get_children():
				cc.queue_free()                              # the copy of the game's button class (no script: a plain node)
		elif c is NinePatchRect:
			vrl_mark = (c.get_child(0) as CanvasItem) if c.get_child_count() > 0 and c.get_child(0) is CanvasItem else null
		else:
			c.queue_free()
	(src as Node).get_parent().add_child(row)
	vrl_row = row
	if btn != null:
		btn.pressed.connect(_vrl_pressed)
		btn.mouse_entered.connect(_vrl_hover.bind(lui, true))
		btn.mouse_exited.connect(_vrl_hover.bind(lui, false))
	print("VRBoot: [lobby] the VR ONLY switch is in the lobby screen (above FRIENDS ONLY)")
	return true

func _vrl_row_remove(lui: Node) -> void:
	if vrl_row != null and is_instance_valid(vrl_row):
		vrl_row.queue_free()
	vrl_row = null
	vrl_mark = null
	if lui != null:
		_vrl_layout(lui, false)

# (iteration 111) The user: the "customize match settings" header was overlaid by the invite button since the VR ONLY row came (the invite / copy id buttons
# were moved up a row to make room, into the header). Now nothing above moves: the VR ONLY row takes the place of the friends-only box, and the friends-only
# box and the rows right below it (the player limit) move down one row. The game's positions are noted once (vrl_orig) before anything is moved.
func _vrl_note(lui: Node) -> void:
	var fo = lui.get("ui_friends_only_toggle")
	if not (fo is Control) or not is_instance_valid(fo) or vrl_orig.has(fo):
		return
	vrl_orig[fo] = (fo as Control).position
	var par := (fo as Node).get_parent()
	if par == null:
		return
	for sib in par.get_children():
		if sib == fo or not (sib is Control) or not is_instance_valid(sib) or str(sib.name) in [VRL_ROW, VRL_TAG]:
			continue
		var d: Vector2 = (sib as Control).position - (fo as Control).position
		if d.y > 2.0 and d.y < VRL_BELOW and absf(d.x) < VRL_BELOW_X:
			vrl_orig[sib] = (sib as Control).position

func _vrl_layout(lui: Node, host: bool) -> void:
	_vrl_note(lui)
	for n in vrl_orig.keys():
		if not is_instance_valid(n):
			continue
		(n as Control).position = (vrl_orig[n] as Vector2) + (Vector2(0.0, VRL_SHIFT) if host else Vector2.ZERO)

func _vrl_hover(lui: Node, on: bool) -> void:
	if vrl_row == null or not is_instance_valid(vrl_row):
		return
	vrl_row.modulate.a = 0.5 if on else 1.0
	if on and lui != null:
		var sp = lui.get("speaker_button_hover")
		if sp != null and is_instance_valid(sp) and sp.has_method("play"):
			sp.call("play")

# The host pressed the switch: set the lobby's mark (the lobby's own data, everybody's mod reads it).
func _vrl_pressed() -> void:
	var st := _online_steam()
	var lid := _online_lobby_id()
	var g := _mp_globals()
	if st == null or lid <= 0 or g[1] == null or not _online_has(st, "setLobbyData"):
		return
	var me := int(g[1].get("STEAM_ID")) if g[1].get("STEAM_ID") != null else 0
	if me == 0 or me != int(g[1].get("HOST_ID")):
		return                                                # only the host's switch
	var want := not _vrl_read(st, lid)
	vrl_hold = 3.0
	vrl_hold_val = want
	st.call("setLobbyData", lid, VRL_KEY, "1" if want else "0")
	var lui := cur_scene.get_node_or_null("standalone managers/lobby ui") if cur_scene != null else null
	var lm := cur_scene.get_node_or_null("standalone managers/lobby manager") if cur_scene != null else null
	if lui != null:
		var sp = lui.get("speaker_button_press")
		if sp != null and is_instance_valid(sp) and sp.has_method("play"):
			sp.call("play")
	if vrl_row != null and is_instance_valid(vrl_row):
		vrl_row.modulate.a = 1.0
	_vrl_say(lm, "VR ONLY LOBBY: ON. PLAYERS WITHOUT THE VR MOD ARE REMOVED." if want else "VR ONLY LOBBY: OFF.")
	print("VRBoot: [lobby] the host switched VR only ", "on" if want else "off")

func _vrl_say(lm: Node, text: String) -> void:
	if lm != null and is_instance_valid(lm) and lm.has_method("Console_Copypaste"):
		lm.call("Console_Copypaste", text)

# ---- what a VR-only lobby does ---------------------------------------------------------------------------------------------------------
# The host's side: whoever has not said he runs the mod is removed after VRL_GRACE_S. Returns true while somebody is still waiting (START is greyed out).
func _vrl_enforce(st: Object, lid: int, lm: Node, gs: Object, me: int) -> bool:
	var members = gs.get("LOBBY_MEMBERS")
	var waiting := false
	var present := {}
	if members is Array and _online_has(st, "getLobbyMemberData"):
		for m in (members as Array):
			if not (m is Dictionary):
				continue
			var sid := int((m as Dictionary).get("steam_id", 0))
			if sid == 0 or sid == me:
				continue
			present[sid] = true
			if str(st.call("getLobbyMemberData", lid, sid, ONLINE_KEY)).begins_with(ONLINE_PROTO):
				vrl_seen.erase(sid)
				continue
			waiting = true
			if not vrl_seen.has(sid):
				vrl_seen[sid] = t_alive
			var waited := t_alive - float(vrl_seen[sid])
			if waited < VRL_GRACE_S or t_alive - float(vrl_kicked.get(sid, -1000.0)) < VRL_RETRY_S:
				continue
			vrl_kicked[sid] = t_alive
			vrl_removed += 1
			var nm := str((m as Dictionary).get("steam_name", "?"))
			if lm != null and is_instance_valid(lm) and lm.has_method("KickPlayerInLobby"):
				lm.call("KickPlayerInLobby", sid)
			_vrl_say(lm, nm.to_upper() + " HAS NO VR MOD: REMOVED")
			print("VRBoot: [lobby] VR only: '", nm, "' did not say he runs the VR mod in ", snappedf(waited, 0.1), " s: removed from the lobby")
	for k in vrl_seen.keys():
		if not present.has(k):
			vrl_seen.erase(k)
	for k in vrl_kicked.keys():
		if not present.has(k):
			vrl_kicked.erase(k)
	return waiting

# START cannot be pressed while somebody without the mod is in the lobby (the game's own button: its flat Button is disabled and the label greyed).
func _vrl_start_gate(lui: Node, blocked: bool) -> void:
	if lui == null:
		return
	var sg = lui.get("ui_button_start_game")
	if not (sg is Control) or not is_instance_valid(sg):
		return
	if blocked == vrl_blocked and not blocked:
		return
	for c in (sg as Node).get_children():
		if c is Button:
			(c as Button).disabled = blocked
	(sg as CanvasItem).self_modulate = Color(0.45, 0.45, 0.45, 1.0) if blocked else Color.WHITE
	if blocked != vrl_blocked:
		print("VRBoot: [lobby] START is ", "held back until every player runs the VR mod" if blocked else "free again")
	vrl_blocked = blocked

# "VR ONLY" in gold next to the table's header, for everybody with the mod.
func _vrl_tag_set(lui: Node, on: bool) -> void:
	if not on or lui == null:
		if vrl_tag != null and is_instance_valid(vrl_tag):
			vrl_tag.queue_free()
		vrl_tag = null
		return
	var par = lui.get("ui_parent_lobby_home")
	if not (par is Node):
		return
	var src = (par as Node).get_node_or_null("high rollers")
	if not (src is Label):
		return
	if vrl_tag == null or not is_instance_valid(vrl_tag) or vrl_tag.is_queued_for_deletion():
		var t := (src as Label).duplicate(0) as Label
		for c in t.get_children():
			c.queue_free()
		t.name = VRL_TAG
		t.text = VRL_TEXT
		t.add_theme_color_override("font_color", VRL_GOLD)
		t.add_theme_color_override("font_outline_color", VRL_GOLD)
		(par as Node).add_child(t)
		vrl_tag = t
	vrl_tag.visible = true
	vrl_tag.position = Vector2((src as Label).position.x + (src as Label).get_minimum_size().x * (src as Label).scale.x + 12.0, (src as Label).position.y)

# A gold "VR" at the lobby search's entries whose lobby is VR only (every entry the game lists has its lobby id in its button's sub_alias).
func _vrl_list_badges(st: Object, lui: Node) -> void:
	var mm = lui.get("matchmaking")
	if mm == null or not is_instance_valid(mm):
		return
	var rp = mm.get("result_parent")
	if not (rp is Node):
		return
	for res in (rp as Node).get_children():
		if res.get_child_count() == 0:
			continue
		var r = res.get_child(0)
		var bc = r.get("button_class")
		var lc = r.get("label_count")
		if bc == null or not (lc is Label) or not is_instance_valid(lc):
			continue
		var id := int(str(bc.get("sub_alias")))
		var only := id != 0 and str(st.call("getLobbyData", id, VRL_KEY)) == "1"
		var vh := id != 0 and _vrl_host_vr(st, id)
		_online_badge(lc as Label, only or vh, "VR ONLY" if only else "VR")      # (iteration 111) "VR": the host plays in VR; "VR ONLY": the lobby takes VR players only

# (iteration 111) The host of a listed lobby plays in VR with the mod: his mod wrote his steam id into the lobby ("vr_host"). A host change leaves the old id
# there, so it counts only while it is the lobby's owner (when Steam says who that is).
func _vrl_host_vr(st: Object, id: int) -> bool:
	var v := str(st.call("getLobbyData", id, ONLINE_HOST_KEY))
	if v == "" or v == "0":
		return false
	if _online_has(st, "getLobbyOwner"):
		var o := int(st.call("getLobbyOwner", id))
		if o != 0:
			return str(o) == v
	return true
