# The VR mark in online play: a Steam name tag, the friends-list status, and the mod's own handshake
# (Part of the Buckshot Roulette VR mod. Chain position 43: this file extends 42_pills.gd; see src/README.md.)
extends "42_pills.gd"

# (iteration 100) How other players can tell that you play in VR.
# The game shows every player's name straight from Steam (Steam.getFriendPersonaName, looked up by each player's own game), and it carries no
# other player information in its packets, so a player WITHOUT the mod can only ever see what is in your Steam name. Three things are done here:
#   1. The name tag (pause menu, GAME, off by default): " [VR]" is added to your Steam name while you are in a lobby or a match and taken off
#      again when you leave (the original name is kept in user://vr_mod/vr_name_backup.cfg, so a crash cannot leave it on: the next start puts it back).
#      Anyone can type "[VR]" into a name, so this tag proves nothing; it is for players without the mod. Steam keeps the names you have had
#      in your profile's name history; that is why it is a switch.
#   2. The friends-list status "in VR" (Steam rich presence, always on; Steam clears it by itself when the game closes). Friends only.
#   3. The handshake, for players WITH the mod: your lobby member data (Steam.setLobbyMemberData, which the game never reads) says you run the
#      mod, and a mod reads the same data of the others and draws a small gold "VR" badge next to their names in the lobby list and in the
#      match's player list. The badge is a label of its own next to the name, not part of the name, so a typed "[VR]" never gets one.
# The Steam singleton exists only in the game's own engine build, so it is reached by Engine.get_singleton and every call is checked first.

const ONLINE_TAG := " [VR]"
const ONLINE_KEY := "vrmod"
const ONLINE_PROTO := "VRMOD1:"
const ONLINE_STATUS := "in VR"
const ONLINE_BACKUP := "user://vr_mod/vr_name_backup.cfg"
const ONLINE_NAME_MAX := 32                        # Steam's limit for a display name (characters we ever send)
const ONLINE_TICK_S := 1.0
const ONLINE_RESET_S := 10.0                       # the handshake is said again this often (a member that joined late reads it at once)
const ONLINE_COOL_S := 5.0                         # after a name change: no new one before Steam has had time to show it
const ONLINE_TRIES := 3                            # name changes tried in one go (never a loop)
const ONLINE_BADGE := "VRBootBadge"
const ONLINE_HOST_KEY := "vr_host"                 # (iteration 111) lobby data: the steam id of the host when he plays with the mod in VR (the lobby search shows a mark for it)
const ONLINE_UI_S := 3.0                           # the lobby's name labels are looked for again this often

var online_steam: Object = null                    # a stand-in for the Steam singleton (the tests); null = the real one
var online_t := 0.0
var online_presence := false                       # the status has been tried
var online_lobby := 0                              # the lobby the handshake was said for
var online_hand_t := 0.0
var online_cool := 0.0
var online_tries := 0
var online_backup := {}                            # {"orig": the name you have, "tagged": the name we gave you}; empty = no tag of ours is on
var online_backup_loaded := false
var online_vr := {}                                # steam id -> true: the lobby members who say they run the mod (you too)
var online_vr_log := ""
var online_uis: Array = []                         # [lobby list node or segment node]
var online_uis_t := 0.0
var online_badged := false                         # (iteration 104) a badge was made: there is something to take down when you leave the lobby

func _online_steam() -> Object:
	if online_steam != null and is_instance_valid(online_steam):
		return online_steam
	if Engine.has_singleton("Steam"):
		return Engine.get_singleton("Steam")
	return null

func _online_lobby_id() -> int:
	var g := _mp_globals()
	if g[1] == null:
		return 0
	var l = g[1].get("LOBBY_ID")
	return int(l) if l != null else 0

func _online_has(st: Object, fn: String) -> bool:
	return st != null and st.has_method(fn)

# Every ONLINE_TICK_S: the status, the handshake, the name, the badges.
func _online_tick(delta: float) -> void:
	online_t -= delta
	if online_t > 0.0:
		return
	online_t = ONLINE_TICK_S
	var st := _online_steam()
	if st == null:
		return
	online_cool = maxf(online_cool - ONLINE_TICK_S, 0.0)
	_online_status(st)
	var lid := _online_lobby_id()
	_online_handshake(st, lid)
	_online_name(st, lid)
	_online_marks(st, lid)

func _online_status(st: Object) -> void:
	if online_presence or not _online_has(st, "setRichPresence"):
		return
	online_presence = true
	var ok = st.call("setRichPresence", "status", ONLINE_STATUS)
	print("VRBoot: [online] friends-list status '", ONLINE_STATUS, "': ", "set" if ok == true else "not accepted (" + str(ok) + ")")

# Your lobby member data says you run the mod (said again every ONLINE_RESET_S).
func _online_handshake(st: Object, lid: int) -> void:
	if lid <= 0:
		online_lobby = 0
		online_vr.clear()
		return
	online_hand_t -= ONLINE_TICK_S
	if lid == online_lobby and online_hand_t > 0.0:
		return
	if not _online_has(st, "setLobbyMemberData"):
		return
	if lid != online_lobby:
		print("VRBoot: [online] telling the lobby you play with the VR mod")
	online_lobby = lid
	online_hand_t = ONLINE_RESET_S
	st.call("setLobbyMemberData", lid, ONLINE_KEY, ONLINE_PROTO + "vr")
	# (iteration 111) the host also says it in the lobby's own data, which the lobby search can read without being in the lobby (member data it cannot)
	var g := _mp_globals()
	if g[1] != null and _online_has(st, "setLobbyData") and _online_has(st, "getLobbyData"):
		var me := int(g[1].get("STEAM_ID")) if g[1].get("STEAM_ID") != null else 0
		var host := int(g[1].get("HOST_ID")) if g[1].get("HOST_ID") != null else 0
		if me != 0 and me == host and str(st.call("getLobbyData", lid, ONLINE_HOST_KEY)) != str(me):
			st.call("setLobbyData", lid, ONLINE_HOST_KEY, str(me))
			print("VRBoot: [online] the lobby now says its host plays in VR")

# ---- the name ----------------------------------------------------------------------------------------------------------------------------
func _online_tag_name(base: String) -> String:
	var b := base
	var room := ONLINE_NAME_MAX - ONLINE_TAG.length()
	if b.length() > room:
		b = b.substr(0, room).strip_edges(false, true)
	return b + ONLINE_TAG

func _online_backup_read() -> Dictionary:
	if not online_backup_loaded:
		online_backup_loaded = true
		online_backup = {}
		var cfg := ConfigFile.new()
		if cfg.load(ONLINE_BACKUP) == OK:
			var o := str(cfg.get_value("name", "orig", ""))
			var t := str(cfg.get_value("name", "tagged", ""))
			if o != "" and t != "":
				online_backup = {"orig": o, "tagged": t}
	return online_backup

func _online_backup_write(orig: String, tagged: String) -> void:
	online_backup = {"orig": orig, "tagged": tagged}
	online_backup_loaded = true
	var cfg := ConfigFile.new()
	cfg.set_value("name", "orig", orig)
	cfg.set_value("name", "tagged", tagged)
	DirAccess.make_dir_recursive_absolute(ONLINE_BACKUP.get_base_dir())
	cfg.save(ONLINE_BACKUP)

func _online_backup_clear() -> void:
	online_backup = {}
	online_backup_loaded = true
	var cfg := ConfigFile.new()
	cfg.save(ONLINE_BACKUP)                          # an empty file (a file cannot be deleted on every setup)

# The tag is on while you are in a lobby and the switch is on; otherwise a tag of ours is taken off again (also one left by a crash).
# A name that merely ends in " [VR]" and was not made by us is never touched.
func _online_name(st: Object, lid: int) -> void:
	if not _online_has(st, "getPersonaName") or not _online_has(st, "setPersonaName"):
		return
	var cur := str(st.call("getPersonaName"))
	if cur == "":
		return                                       # Steam is not ready yet
	var bk := _online_backup_read()
	var want := vr_name_tag and lid > 0
	if want:
		if cur.ends_with(ONLINE_TAG):
			online_tries = 0
			return
		if online_cool > 0.0 or online_tries >= ONLINE_TRIES:
			return
		var tagged := _online_tag_name(cur)
		_online_backup_write(cur, tagged)
		online_tries += 1
		online_cool = ONLINE_COOL_S
		st.call("setPersonaName", tagged)
		print("VRBoot: [online] Steam name '", cur, "' -> '", tagged, "' while you are in the lobby")
	else:
		online_tries = 0 if bk.is_empty() else online_tries
		if bk.is_empty():
			return
		if cur != str(bk.get("tagged", "")):
			_online_backup_clear()                   # already back (or you changed it yourself): nothing of ours is left
			return
		if online_cool > 0.0 or online_tries >= ONLINE_TRIES:
			return
		online_tries += 1
		online_cool = ONLINE_COOL_S
		st.call("setPersonaName", str(bk.get("orig", "")))
		print("VRBoot: [online] Steam name '", cur, "' -> '", str(bk.get("orig", "")), "' (the tag is off)")

# The name is put back now (the pause menu's quit, the window's close): no waiting, no counting.
func _online_restore_now() -> void:
	var st := _online_steam()
	if st == null or not _online_has(st, "getPersonaName") or not _online_has(st, "setPersonaName"):
		return
	var bk := _online_backup_read()
	if bk.is_empty():
		return
	if str(st.call("getPersonaName")) == str(bk.get("tagged", "")):
		st.call("setPersonaName", str(bk.get("orig", "")))
		print("VRBoot: [online] Steam name put back to '", str(bk.get("orig", "")), "'")
	_online_backup_clear()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_online_restore_now()

# ---- the badges ------------------------------------------------------------------------------------------------------------------------
# Who says they run the mod, and the gold "VR" next to their names in the lobby list and in the match's player list.
func _online_marks(st: Object, lid: int) -> void:
	if lid <= 0 or not _online_has(st, "getLobbyMemberData"):
		online_vr.clear()
		online_vr_log = ""
		_online_badges_clear()                       # (iteration 104) you left the lobby: the names are gone, so are the badges (they stayed before)
		return
	var g := _mp_globals()
	var members = g[1].get("LOBBY_MEMBERS") if g[1] != null else null
	var me := int(g[1].get("STEAM_ID")) if g[1] != null and g[1].get("STEAM_ID") != null else 0
	var vr := {}
	var names := []
	var order := []                                  # the members in the lobby's order
	if members is Array:
		for m in (members as Array):
			if not (m is Dictionary):
				order.append(0)
				continue
			var sid := int((m as Dictionary).get("steam_id", 0))
			order.append(sid)
			var v := str(st.call("getLobbyMemberData", lid, sid, ONLINE_KEY))
			if sid == me or v.begins_with(ONLINE_PROTO):
				vr[sid] = true
				names.append(str((m as Dictionary).get("steam_name", "?")))
	online_vr = vr
	var lg := ", ".join(names)
	if lg != online_vr_log:
		online_vr_log = lg
		print("VRBoot: [online] players with the VR mod in the lobby: ", lg if lg != "" else "-")
	if cur_scene == null or not (cur_scene.name == "mp_lobby" or cur_scene.name == "mp_main"):
		return
	_online_uis_refresh()
	for n in online_uis:
		if not is_instance_valid(n):
			continue
		var al = (n as Node).get("array_members")
		if al is Array:
			for i in (al as Array).size():
				var l = (al as Array)[i]
				if l is Label and is_instance_valid(l):
					_online_badge(l as Label, i < order.size() and vr.has(int(order[i])) and int(order[i]) != 0)
		else:
			var l2 = (n as Node).get("ui_user_name")
			if l2 is Label and is_instance_valid(l2):
				var uid := int((n as Node).get("user_id"))
				_online_badge(l2 as Label, uid != 0 and vr.has(uid) and ((n as Node).get("ui_user_name") as Label).is_visible_in_tree())

# (iteration 104) The gold "VR" of the member names comes down when you are in no lobby any more (the name labels stay in the lobby screen, emptied,
# and the badges that hang on them stayed with them). Only the name labels' badges: the lobby search's own (44) are not touched.
func _online_badges_clear() -> void:
	if not online_badged:
		return
	if cur_scene != null and is_instance_valid(cur_scene):
		_online_uis_refresh()
	for n in online_uis:
		if not is_instance_valid(n):
			continue
		var al = (n as Node).get("array_members")
		if al is Array:
			for l in (al as Array):
				if l is Label and is_instance_valid(l):
					_online_badge(l as Label, false)
		else:
			var l2 = (n as Node).get("ui_user_name")
			if l2 is Label and is_instance_valid(l2):
				_online_badge(l2 as Label, false)
	online_badged = false

func _online_uis_refresh() -> void:
	online_uis_t -= ONLINE_TICK_S
	if online_uis_t > 0.0 and not online_uis.is_empty():
		return
	online_uis_t = ONLINE_UI_S
	online_uis.clear()
	for n in cur_scene.find_children("*", "Node", true, false):
		if (n.get("array_members") is Array) or ((n.get("ui_user_name") is Label) and n.get("user_id") != null):
			online_uis.append(n)

# A label of its own at the end of the name's text (a child of the name label, so it shares its scale).
func _online_badge(l: Label, on: bool, text: String = "VR") -> void:
	var b := l.get_node_or_null(ONLINE_BADGE) as Label
	if not on or l.text == "":
		if b != null:
			b.queue_free()
		return
	if b == null or b.is_queued_for_deletion():
		b = Label.new()
		b.name = ONLINE_BADGE
		online_badged = true
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.add_child(b)
	b.text = text
	var f: Font = l.get_theme_font("font")
	var fs: int = l.get_theme_font_size("font_size")
	b.add_theme_font_override("font", f)
	b.add_theme_font_size_override("font_size", fs)
	b.add_theme_color_override("font_color", Color(1.0, 0.85, 0.15))
	b.add_theme_color_override("font_outline_color", Color(1.0, 0.85, 0.15))
	b.add_theme_constant_override("outline_size", 2)
	var w := f.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x if f != null else 0.0
	b.position = Vector2(minf(w + 14.0, maxf(l.size.x - 60.0, 0.0)), 0.0)
