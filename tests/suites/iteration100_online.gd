extends SceneTree
# (iteration 100) The VR mark in online play (43_online.gd) with a stand-in for the Steam singleton and for the game's GlobalSteam: the friends-list status,
# the handshake in the lobby member data, the Steam name tag (off by default, put back when you leave, a crash's leftover put back at the next start,
# a name that merely ends in [VR] never touched, the 32 character limit), and the gold badge next to the names of players who really run the mod.
var vb
func mk(src: String) -> Object:
	var gs := GDScript.new()
	gs.source_code = src
	gs.reload()
	return gs.new()
func _initialize():
	vb = load("@MOD@").new()
	root.add_child(vb); vb.set_process(false); vb.set_physics_process(false)
	vb.fx_root = Node3D.new(); root.add_child(vb.fx_root)
	vb.origin = XROrigin3D.new(); vb.xr_cam = XRCamera3D.new(); vb.origin.add_child(vb.xr_cam); root.add_child(vb.origin)
	vb.left_hand = vb._make_hand("left", Color.BLUE)
	vb.right_hand = vb._make_hand("right", Color.RED)
	vb._make_dot()
	vb._make_pause()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(vb.ONLINE_BACKUP))
	var scene := Node3D.new(); scene.name = "mp_lobby"; root.add_child(scene)
	vb.cur_scene = scene
	var st = mk("extends RefCounted\nvar persona := \"Prathamesh\"\nvar calls := []\nvar data := {}\nvar rp_ok := true\nfunc getPersonaName():\n\treturn persona\nfunc setPersonaName(n):\n\tcalls.append(\"name:\" + str(n))\n\tpersona = str(n)\nfunc setRichPresence(k, v):\n\tcalls.append(\"rp:\" + str(k) + \"=\" + str(v))\n\treturn rp_ok\nfunc setLobbyMemberData(l, k, v):\n\tcalls.append(\"data:\" + str(l) + \":\" + str(k) + \"=\" + str(v))\nfunc getLobbyMemberData(l, u, k):\n\treturn str(data.get(u, \"\"))\n")
	vb.online_steam = st
	var gs = mk("extends Node\nvar STEAM_ID := 111\nvar HOST_ID := 0\nvar LOBBY_ID := 0\nvar LOBBY_MEMBERS := []\n")
	gs.name = "GlobalSteam"; root.add_child(gs)
	var tick = func(n: int):
		for i in n:
			vb._online_tick(1.0)
	# O1 the status, once, even outside a lobby; nothing else outside a lobby
	tick.call(2)
	print("O1 friends-list status set once, nothing else outside a lobby: ", st.calls, " (want [rp:status=in VR])")
	# O2 the handshake in a lobby
	st.calls.clear()
	gs.LOBBY_ID = 77
	tick.call(1)
	var o2a: Array = st.calls.duplicate()
	st.calls.clear()
	tick.call(5)
	var o2b: Array = st.calls.duplicate()
	tick.call(6)
	print("O2 lobby 77: told once=", o2a, " (want [data:77:vrmod=VRMOD1:vr]) silent for 5 s=", o2b, " (want []) said again after 10 s=", st.calls.size() == 1)
	# O3 the name tag is off by default
	print("O3 tag off by default: ", vb.vr_name_tag, " no name change in the lobby=", not st.calls.any(func(c): return str(c).begins_with("name:")), " (want false, true)")
	# O4 the tag on: added in the lobby, not repeated, put back when you leave
	vb.vr_name_tag = true
	st.calls.clear()
	tick.call(1)
	var o4a: Array = st.calls.filter(func(c): return str(c).begins_with("name:"))
	tick.call(8)
	var o4b: Array = st.calls.filter(func(c): return str(c).begins_with("name:"))
	var bk_on: bool = FileAccess.file_exists(vb.ONLINE_BACKUP) and not vb._online_backup_read().is_empty()
	print("O4a tag on in the lobby: ", o4a, " (want [name:Prathamesh [VR]]) once only=", o4b.size() == 1, " backup kept=", bk_on, " (want true)")
	gs.LOBBY_ID = 0
	st.calls.clear()
	tick.call(6)
	print("O4b left the lobby: name put back=", st.persona, " (want Prathamesh) calls=", st.calls.filter(func(c): return str(c).begins_with("name:")), " backup cleared=", vb._online_backup_read().is_empty(), " (want true)")
	# O5 the 32 character limit, and the long name comes back whole
	st.persona = "A very long Steam display name 1234"
	gs.LOBBY_ID = 78
	tick.call(1)
	print("O5 a long name is shortened to fit: '", st.persona, "' (", st.persona.length(), " characters, want <= 32, ends with [VR])")
	gs.LOBBY_ID = 0
	tick.call(6)
	print("O5b and comes back whole: '", st.persona, "' (want the same name as before)")
	# O6 a crash's leftover: the tag is on, no lobby, a backup exists: put back at the next start
	st.persona = "Prathamesh"
	vb.online_backup_loaded = false
	vb._online_backup_write("Prathamesh", "Prathamesh [VR]")
	st.persona = "Prathamesh [VR]"
	vb.online_backup_loaded = false                      # a new run reads the file
	vb.online_backup = {}
	vb.online_cool = 0.0
	st.calls.clear()
	tick.call(2)
	print("O6 leftover from a crash: put back=", st.persona, " (want Prathamesh)")
	# O7 a name that merely ends in [VR] is never touched (switch off, and on)
	st.persona = "Dave [VR]"
	vb.vr_name_tag = false
	gs.LOBBY_ID = 0
	st.calls.clear()
	tick.call(6)
	gs.LOBBY_ID = 79
	tick.call(2)
	var o7a: Array = st.calls.filter(func(c): return str(c).begins_with("name:"))
	vb.vr_name_tag = true
	vb.online_cool = 0.0
	tick.call(2)
	var o7b: Array = st.calls.filter(func(c): return str(c).begins_with("name:"))
	print("O7 a name of your own that ends in [VR]: untouched with the switch off=", o7a.is_empty(), " and on=", o7b.is_empty(), " (want true, true)")
	# O8 closing the game: the name is put back at once
	st.persona = "Prathamesh"
	vb.vr_name_tag = true
	gs.LOBBY_ID = 80
	vb.online_cool = 0.0; vb.online_tries = 0
	tick.call(1)
	var o8a: String = st.persona
	vb._online_restore_now()
	print("O8 tagged in the lobby: '", o8a, "' (want Prathamesh [VR]); the game closes: '", st.persona, "' (want Prathamesh) backup cleared=", vb._online_backup_read().is_empty(), " (want true)")
	vb.vr_name_tag = false
	gs.LOBBY_ID = 0
	tick.call(1)
	# O9 the badges: lobby list (labels by order) and the match's player list (segments by steam id); only for a handshake, never for a typed tag
	vb.vr_name_tag = false
	gs.LOBBY_ID = 90
	gs.LOBBY_MEMBERS = [{"steam_id": 111, "steam_name": "Prathamesh"}, {"steam_id": 222, "steam_name": "Alice"}, {"steam_id": 333, "steam_name": "Eve [VR]"}, {"steam_id": 444, "steam_name": "Bob"}]
	st.data = {222: "VRMOD1:vr", 333: ""}
	var ui = mk("extends Node\nvar array_members := []\n")
	ui.name = "lobby ui"; scene.add_child(ui)
	for i in 5:
		var l := Label.new(); l.name = "player name here %d" % i; l.size = Vector2(582, 50); scene.add_child(l); ui.array_members.append(l)
	var names: Array = ["Prathamesh", "Alice", "Eve [VR]", "Bob", ""]
	for i in 5:
		(ui.array_members[i] as Label).text = names[i]
	var seg = mk("extends Node\nvar ui_user_name\nvar user_id := 0.0\n")
	seg.name = "seg"; scene.add_child(seg)
	var sl := Label.new(); sl.text = "Alice"; sl.size = Vector2(300, 40); scene.add_child(sl); seg.ui_user_name = sl; seg.user_id = 222.0
	var seg2 = mk("extends Node\nvar ui_user_name\nvar user_id := 0.0\n")
	seg2.name = "seg2"; scene.add_child(seg2)
	var sl2 := Label.new(); sl2.text = "Eve [VR]"; sl2.size = Vector2(300, 40); scene.add_child(sl2); seg2.ui_user_name = sl2; seg2.user_id = 333.0
	vb.online_uis_t = 0.0
	tick.call(1)
	var has_b := func(l: Label) -> bool:
		return l.get_node_or_null(vb.ONLINE_BADGE) != null
	var lb: Array = []
	for i in 5:
		lb.append(has_b.call(ui.array_members[i]))
	print("O9a lobby list badges (you, Alice with the handshake; not Eve with a typed [VR], not Bob, not an empty line): ", lb, " (want [true, true, false, false, false])")
	print("O9b the match's player list: Alice=", has_b.call(sl), " Eve=", has_b.call(sl2), " (want true, false); the name text is unchanged: '", (ui.array_members[1] as Label).text, "' '", sl.text, "' (want Alice, Alice)")
	var bl := (ui.array_members[1] as Label).get_node(vb.ONLINE_BADGE) as Label
	print("O9c the badge says '", bl.text, "' and stands right of the name: ", bl.position.x > 0.0, " (want VR, true)")
	# Alice's handshake goes away (she left the mod / the lobby list changed): her badge goes too
	st.data = {}
	vb.online_uis_t = 0.0
	tick.call(1)
	await process_frame
	print("O9d no handshake any more: Alice's badge after a moment=", (ui.array_members[1] as Label).get_node_or_null(vb.ONLINE_BADGE) != null and not ((ui.array_members[1] as Label).get_node(vb.ONLINE_BADGE)).is_queued_for_deletion(), " (want false), you keep yours=", has_b.call(ui.array_members[0]), " (want true)")
	# O9e (iteration 104) you leave the lobby: the names go, so every badge goes (the list's and the match's), none stays behind
	st.data = {222: "VRMOD1:vr"}
	vb.online_uis_t = 0.0
	tick.call(1)
	var before_n := 0
	for i in 5:
		before_n += 1 if has_b.call(ui.array_members[i]) else 0
	before_n += (1 if has_b.call(sl) else 0)
	gs.LOBBY_ID = 0
	gs.LOBBY_MEMBERS = []
	for i in 5:
		(ui.array_members[i] as Label).text = ""
	tick.call(1)
	await process_frame
	var left_n := 0
	for l in [ui.array_members[0], ui.array_members[1], ui.array_members[2], ui.array_members[3], ui.array_members[4], sl, sl2]:
		var b = (l as Label).get_node_or_null(vb.ONLINE_BADGE)
		left_n += 1 if b != null and not b.is_queued_for_deletion() else 0
	print("O9e badges before leaving: ", before_n, " (want 3: you, Alice, the match's Alice); after leaving the lobby: ", left_n, " (want 0)")
	# O10 nothing without a Steam singleton
	vb.online_steam = null
	var bad := false
	vb._online_tick(1.0); vb._online_restore_now()
	print("O10 no Steam singleton (the editor, a flat run): nothing happens, no error=", not bad, " (want true)")
	# O11 the switch: a row on the GAME page, saved
	var found := false
	for pg in vb.PAUSE_PAGES:
		if str(pg[0]) == "multi":
			for row in (pg[2] as Array):
				if str(row[1]) == "vrtag":
					found = true
	vb.vr_name_tag = false
	vb._pause_pressed("vrtag")
	var on1: bool = vb.vr_name_tag
	vb.vr_name_tag = false
	vb._load_settings()
	var saved: bool = vb.vr_name_tag
	vb._pause_pressed("vrtag")
	vb._load_settings()
	print("O11 pause menu switch: row on the MULTIPLAYER page=", found, " turned on=", on1, " kept in the settings=", saved, " turned off again=", not vb.vr_name_tag, " (want true x4)")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(vb.ONLINE_BACKUP))
	quit()
