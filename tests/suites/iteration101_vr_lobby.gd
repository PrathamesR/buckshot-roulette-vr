extends SceneTree
# (iteration 101) The VR-only lobby (44_vr_lobby.gd) with a stand-in for the Steam singleton, the game's GlobalSteam, its lobby screen (friends-only tick box,
# invite / copy id buttons, START, the "high rollers" header, the lobby search results) and its lobby manager (KickPlayerInLobby, Console_Copypaste).
var vb
func mk(src: String) -> Object:
	var gs := GDScript.new()
	gs.source_code = src
	gs.reload()
	return gs.new()
func _initialize():
	vb = load("@MOD@").new()
	root.add_child(vb); vb.set_process(false); vb.set_physics_process(false)
	var scene := Node3D.new(); scene.name = "mp_lobby"; root.add_child(scene)
	vb.cur_scene = scene
	var sm := Node.new(); sm.name = "standalone managers"; scene.add_child(sm)
	# the game's lobby screen: a Label with a Button (the click area) and a NinePatchRect (the frame) whose first child is the tick
	var lui = mk("extends Node\nvar ui_friends_only_toggle\nvar ui_invite_friends\nvar ui_copy_id\nvar ui_button_start_game\nvar ui_parent_lobby_home\nvar matchmaking\nvar speaker_button_press\nvar speaker_button_hover\n")
	lui.name = "lobby ui"; sm.add_child(lui)
	var home := Control.new(); home.name = "home"; lui.add_child(home)
	lui.ui_parent_lobby_home = home
	var hr := Label.new(); hr.name = "high rollers"; hr.text = "HIGH ROLLERS"; hr.position = Vector2(100, 20); home.add_child(hr)
	var fo := Label.new(); fo.name = "friends only"; fo.text = "FRIENDS ONLY"; fo.position = Vector2(700, 466); home.add_child(fo)
	var fb := Button.new(); fb.name = "btn"; fo.add_child(fb)
	var fn := NinePatchRect.new(); fn.name = "frame"; fo.add_child(fn)
	var tick := TextureRect.new(); tick.name = "tick"; fn.add_child(tick)
	lui.ui_friends_only_toggle = fo
	var inv := Label.new(); inv.name = "invite"; inv.position = Vector2(700, 425); home.add_child(inv); lui.ui_invite_friends = inv
	var cid := Label.new(); cid.name = "copy"; cid.position = Vector2(700, 445); home.add_child(cid); lui.ui_copy_id = cid
	var start := Label.new(); start.name = "start"; home.add_child(start); lui.ui_button_start_game = start
	var sb := Button.new(); sb.name = "btn"; start.add_child(sb)
	var lm = mk("extends Node\nvar kicks := []\nvar said := []\nfunc KickPlayerInLobby(id):\n\tkicks.append(int(id))\nfunc Console_Copypaste(m):\n\tsaid.append(str(m))\n")
	lm.name = "lobby manager"; sm.add_child(lm)
	var snd = mk("extends Node\nvar n := 0\nfunc play():\n\tn += 1\n")
	root.add_child(snd); lui.speaker_button_press = snd
	var st = mk("extends RefCounted\nvar ldata := {}\nvar mdata := {}\nvar sets := []\nfunc getLobbyData(l, k):\n\treturn str(ldata.get(str(l) + \":\" + str(k), \"\"))\nfunc setLobbyData(l, k, v):\n\tsets.append(str(k) + \"=\" + str(v))\n\tldata[str(l) + \":\" + str(k)] = str(v)\n\treturn true\nfunc getLobbyMemberData(l, u, k):\n\treturn str(mdata.get(u, \"\"))\n")
	vb.online_steam = st
	var gs = mk("extends Node\nvar STEAM_ID := 111\nvar HOST_ID := 111\nvar LOBBY_ID := 55\nvar LOBBY_MEMBERS := []\n")
	gs.name = "GlobalSteam"; root.add_child(gs)
	gs.LOBBY_MEMBERS = [{"steam_id": 111, "steam_name": "Host"}, {"steam_id": 222, "steam_name": "Alice"}, {"steam_id": 333, "steam_name": "Bob"}]
	st.mdata = {333: "VRMOD1:vr"}
	var tk = func(n: int):
		for i in n:
			vb.t_alive += 1.0
			vb._vrl_tick(1.0)
	# L1 the host: the switch is one row above FRIENDS ONLY, the invite / copy id buttons made room, nothing is on yet
	tk.call(2)
	var row: Label = fo.get_parent().get_node_or_null(vb.VRL_ROW)
	print("L1 host: switch row there=", row != null, " text=", row.text if row != null else "-", " one row above friends-only=", row != null and absf(row.position.y - (fo.position.y - 21.0)) < 0.01, " invite/copy stay=", inv.position.y, "/", cid.position.y, " (want 425/445, 111) tick shown=", vb.vrl_mark.visible if vb.vrl_mark != null else "-", " (want false)")
	print("L1b (111) the friends-only box moved down one row: position=", fo.position, " (want 487) , " text=", fo.text, " has its button=", fb.get_parent() == fo, " START free=", not sb.disabled, " (want true)")
	# L2 the host switches it on: the lobby data, the console line, the sound, the tick and the header tag
	row.get_child(0).pressed.emit()
	tk.call(1)
	var tag: Label = home.get_node_or_null(vb.VRL_TAG)
	print("L2 switched on: lobby data=", st.ldata.get("55:vr_only", "-"), " (want 1) said=", lm.said, " sound played=", snd.n, " tick shown=", vb.vrl_mark.visible, " header tag=", tag != null and tag.visible, " text=", tag.text if tag != null else "-", " on=", vb.vrl_on)
	# L3 a player without the mod (222): START is greyed at once, not removed before the grace time, removed after it, not asked again at once, asked again later
	var kicks_early: Array = lm.kicks.duplicate()
	print("L3a START greyed while Alice has no mod: disabled=", sb.disabled, " shade=", start.self_modulate.r < 0.6, " kicked early=", kicks_early, " (want true, true, [])")
	tk.call(13)
	var before: Array = lm.kicks.duplicate()
	tk.call(3)
	var after: Array = lm.kicks.duplicate()
	tk.call(4)
	var again: Array = lm.kicks.duplicate()
	tk.call(6)
	print("L3b removal: after 14 s=", before, " after 17 s=", after, " not again within 8 s=", again, " asked again later=", lm.kicks.size() == 2, " Bob (has the mod) never=", not lm.kicks.has(333), " (want [], [222], [222], true, true)")
	print("L3c the host's note: ", lm.said.filter(func(m): return str(m).contains("REMOVED")), " (want [ALICE HAS NO VR MOD: REMOVED, ...])")
	# L4 Alice leaves (removed): START is free again
	gs.LOBBY_MEMBERS = [{"steam_id": 111, "steam_name": "Host"}, {"steam_id": 333, "steam_name": "Bob"}]
	tk.call(2)
	print("L4 only mod players left: START free=", not sb.disabled, " shade back=", start.self_modulate.r > 0.99, " (want true, true) removals sent=", vb.vrl_removed)
	# L5 Alice with the mod (handshake arrives within the grace time) is never removed
	gs.LOBBY_MEMBERS = [{"steam_id": 111, "steam_name": "Host"}, {"steam_id": 222, "steam_name": "Alice"}, {"steam_id": 333, "steam_name": "Bob"}]
	lm.kicks.clear()
	vb.vrl_seen.clear(); vb.vrl_kicked.clear()
	tk.call(5)
	st.mdata[222] = "VRMOD1:vr"
	tk.call(20)
	print("L5 handshake arrives in time: kicks=", lm.kicks, " (want []) START free=", not sb.disabled, " (want true)")
	# L6 the host switches it off: nobody is removed, the tag goes, START is free
	st.mdata.erase(222)
	row.get_child(0).pressed.emit()
	tk.call(1)
	print("L6 switched off: lobby data=", st.ldata.get("55:vr_only", "-"), " (want 0) tick shown=", vb.vrl_mark.visible, " (want false) on=", vb.vrl_on)
	tk.call(1)
	lm.kicks.clear()
	tk.call(30)
	print("L6b off: nobody removed=", lm.kicks.is_empty(), " tag gone=", vb.vrl_tag == null, " START free=", not sb.disabled, " (want true, true, true)")
	# L7 not the host: no switch, the game's own layout, the tag shown from the lobby's mark, never removes anybody, START left alone
	gs.HOST_ID = 333
	st.ldata["55:vr_only"] = "1"
	vb.vrl_hold = 0.0
	st.mdata.erase(222)
	lm.kicks.clear()
	tk.call(3)
	await process_frame
	var row2 = fo.get_parent().get_node_or_null(vb.VRL_ROW)
	var tag2: Label = vb.vrl_tag
	print("L7 guest: switch row gone=", row2 == null or row2.is_queued_for_deletion(), " invite/copy back at=", inv.position.y, "/", cid.position.y, " (want 425/445) tag shown=", tag2 != null and not tag2.is_queued_for_deletion(), " no removals=", lm.kicks.is_empty(), " START free=", not sb.disabled, " (want true, 425/445, true, true, true)")
	# L8 a guest pressing nothing: no data is written by a guest (the handler refuses)
	st.sets.clear()
	vb._vrl_pressed()
	print("L8 a guest's call to the switch writes nothing: ", st.sets, " (want [])")
	# L9 the lobby search: a gold VR beside the lobbies that are VR only
	var mm = mk("extends Node\nvar result_parent\n")
	var rp := VBoxContainer.new(); mm.result_parent = rp; mm.add_child(rp)
	lui.matchmaking = mm
	var ids := [500, 501]
	var labs := []
	for i in 2:
		var res := Node.new(); rp.add_child(res)
		var r = mk("extends Node\nvar button_class\nvar label_count\n")
		res.add_child(r)
		r.button_class = mk("extends RefCounted\nvar sub_alias := \"\"\n")
		r.button_class.sub_alias = str(ids[i])
		var lc := Label.new(); lc.text = "2 / 4"; r.add_child(lc); r.label_count = lc
		labs.append(lc)
	st.ldata["500:vr_only"] = "1"
	tk.call(1)
	print("L9 search list: VR only lobby marked=", labs[0].get_node_or_null(vb.ONLINE_BADGE) != null, " other not=", labs[1].get_node_or_null(vb.ONLINE_BADGE) == null, " (want true, true)")
	# L10 leaving the lobby screen: everything of ours is dropped
	vb.cur_scene = Node3D.new(); vb.cur_scene.name = "menu"
	tk.call(1)
	print("L10 left the lobby screen: state reset=", vb.vrl_row == null and not vb.vrl_on and vb.vrl_seen.is_empty(), " (want true)")
	quit()
