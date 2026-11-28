extends SceneTree
# (iteration 111) (A) the lobby screen: the VR ONLY row takes the friends-only box's place, that box and the player limit move down, nothing above moves;
# (B) the host's mod writes "vr_host" into the lobby, the lobby search reads it (and a host change makes an old value count for nothing); (C) after the trigger
# the gun is held still and the controller beats lub-dub until the bang; (D) the shell probe runs.
var vb
func mk(src: String) -> Object:
	var gs := GDScript.new()
	gs.source_code = src
	gs.reload()
	return gs.new()
func _initialize():
	var sub = mk("extends \"@MOD@\"\nvar beats := []\nfunc _mpg_beat(h, a, d):\n\tbeats.append(snappedf(a, 0.01))\n")
	vb = sub
	root.add_child(vb); vb.set_process(false); vb.set_physics_process(false)
	vb.fx_root = Node3D.new(); root.add_child(vb.fx_root)
	vb.origin = XROrigin3D.new(); vb.xr_cam = XRCamera3D.new(); vb.origin.add_child(vb.xr_cam); root.add_child(vb.origin)
	vb.left_hand = vb._make_hand("left", Color.BLUE)
	vb.right_hand = vb._make_hand("right", Color.RED)
	var rh = vb.right_hand
	rh.was_active = true
	vb.t_alive = 10.0

	# ---- A: the lobby screen
	var lui = mk("extends Node\nvar ui_friends_only_toggle\nvar ui_invite_friends\nvar ui_copy_id\nvar ui_button_start_game\nvar ui_parent_lobby_home\nvar matchmaking\nvar speaker_button_press\nvar speaker_button_hover\n")
	root.add_child(lui)
	var home := Control.new(); root.add_child(home); lui.ui_parent_lobby_home = home
	var mkl := func(nm: String, p: Vector2) -> Label:
		var l := Label.new(); l.name = nm; l.text = nm; l.position = p; home.add_child(l); return l
	var head: Label = mkl.call("customize", Vector2(700, 404))
	var inv: Label = mkl.call("invite", Vector2(700, 425))
	var cid: Label = mkl.call("copy", Vector2(700, 445))
	var fo: Label = mkl.call("friends only", Vector2(700, 466))
	var lim: Label = mkl.call("limit", Vector2(704, 487))
	var far: Label = mkl.call("far", Vector2(100, 480))
	var farx: Label = mkl.call("farx", Vector2(700, 700))
	var b := Button.new(); b.name = "btn"; fo.add_child(b)
	lui.ui_friends_only_toggle = fo; lui.ui_invite_friends = inv; lui.ui_copy_id = cid
	var ok: bool = vb._vrl_row_ensure(lui)
	vb._vrl_layout(lui, true)
	var row: Label = home.get_node_or_null(vb.VRL_ROW)
	print("A1 the host: the VR ONLY row is there ", ok and row != null, " (want true) at the friends-only box's old place ", row.position if row != null else "-", " (want (700, 466))")
	print("A2 nothing above moved: header ", head.position.y, " invite ", inv.position.y, " copy ", cid.position.y, " (want 404 425 445)")
	print("A3 friends-only and the player limit moved down one row: ", fo.position.y, " / ", lim.position.y, " (want 487 / 508); a label elsewhere stays: ", far.position.y, " / ", farx.position.y, " (want 480 / 700)")
	vb._vrl_layout(lui, true)
	vb._vrl_layout(lui, true)
	print("A4 asked again and again it does not creep: ", fo.position.y, " / ", lim.position.y, " (want 487 / 508)")
	vb._vrl_row_remove(lui)
	print("A5 not the host any more: everything back: ", fo.position.y, " / ", lim.position.y, " (want 466 / 487)")

	# ---- B: the VR host
	var st = mk("extends RefCounted\nvar ldata := {}\nvar owners := {}\nvar sets := []\nfunc getLobbyData(l, k):\n\treturn str(ldata.get(str(l) + \":\" + str(k), \"\"))\nfunc setLobbyData(l, k, v):\n\tsets.append(str(k) + \"=\" + str(v))\n\tldata[str(l) + \":\" + str(k)] = str(v)\n\treturn true\nfunc setLobbyMemberData(l, k, v):\n\treturn true\nfunc getLobbyOwner(l):\n\treturn int(owners.get(l, 0))\n")
	vb.online_steam = st
	var gs = mk("extends Node\nvar STEAM_ID := 111\nvar HOST_ID := 111\nvar LOBBY_ID := 55\nvar LOBBY_MEMBERS := []\n")
	gs.name = "GlobalSteam"; root.add_child(gs)
	vb.online_hand_t = 0.0; vb.online_lobby = 0
	vb._online_handshake(st, 55)
	print("B1 the host's mod writes its id into the lobby: ", st.sets, " (want [vr_host=111])")
	gs.HOST_ID = 222; vb.online_hand_t = 0.0; vb.online_lobby = 0; st.sets.clear(); st.ldata.clear()
	vb._online_handshake(st, 55)
	print("B2 a guest writes nothing: ", st.sets, " (want [])")
	st.ldata["77:vr_host"] = "999"
	st.owners[77] = 999
	var c1: bool = vb._vrl_host_vr(st, 77)
	st.owners[77] = 5
	var c2: bool = vb._vrl_host_vr(st, 77)
	st.owners.clear()
	var c3: bool = vb._vrl_host_vr(st, 77)
	var c4: bool = vb._vrl_host_vr(st, 78)
	print("B3 the mark counts for the owner ", c1, " (want true), not after a host change ", not c2, " (want true), with no owner known ", c3, " (want true), with no value ", not c4, " (want true)")
	var nl := Label.new(); nl.text = "2/4"; root.add_child(nl)
	vb._online_badge(nl, true, "VR ONLY")
	var bd: Label = nl.get_node_or_null(vb.ONLINE_BADGE)
	var t1: String = bd.text if bd != null else "-"
	vb._online_badge(nl, true, "VR")
	print("B4 the badge text follows: ", t1, " (want VR ONLY) then ", bd.text if bd != null else "-", " (want VR)")

	# ---- C: the wait after the trigger
	var props = mk("extends Node\nvar shell_list := [1, 0]\nvar shotgun\n")
	root.add_child(props); vb.mp_props = props
	vb.gun_prop = Node3D.new(); root.add_child(vb.gun_prop)
	vb.gun_prop.global_transform = Transform3D(Basis.IDENTITY, Vector3(1, 2, 3))
	vb.mpg_pre = false
	vb._mpg_prefire(rh, "test")
	var pos0: Vector3 = vb.gun_prop.global_position
	var moved := 0.0
	for i in 25:
		vb.gun_prop.global_position = Vector3(1, 2, 3) + Vector3(0.01 * i, 0, 0)       # the pose code moves it each frame
		vb._mpg_wait_tick(rh, 0.1)
		moved = maxf(moved, (vb.gun_prop.global_position - pos0).length())
	var strong := 0
	var weak := 0
	for a in vb.beats:
		if a > 0.5: strong += 1
		else: weak += 1
	print("C1 held still for 2.5 s although the pose code moved it every frame: largest distance from the press place ", snappedf(moved, 0.0001), " m (want 0)")
	print("C2 lub-dub: ", strong, " strong and ", weak, " weak beats in 2.5 s (want 3 and 3), the first is a strong one: ", vb.beats[0] > 0.5 if vb.beats.size() > 0 else false, " (want true)")
	vb.mpg_pre = false
	vb.beats.clear()
	vb._mpg_wait_tick(rh, 0.1)
	print("C3 no wait, no beats and no hold: ", vb.beats.size(), " (want 0)")
	vb._mpg_prefire(rh, "test")
	vb._mpg_wait_tick(rh, vb.MPG_WAIT_MAX_S + 1.0)
	print("C4 given up after ", vb.MPG_WAIT_MAX_S, " s: waiting=", vb.mpg_pre, " (want false)")
	vb.mpg_pre = false
	vb.mpg_t_press = 0
	vb._mpg_prefire(rh, "test")
	print("C5 the press time is kept for the timing log: ", vb.mpg_t_press > 0, " (want true)")

	# ---- D: the shell probe
	vb._mpg_probe_shell()
	print("D1 the shell probe ran without error (see the log line above)")
	quit()
