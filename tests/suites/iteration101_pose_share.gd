extends SceneTree
# (iteration 101) VR interactions for the other players (45_pose_share.gd) with a stand-in for the Steam P2P calls, the game's GlobalSteam and a match
# of three seats: yours, a mod player's (222) and a player without the mod (333). The packet (head, hands and their shapes, gun, held item), who it is sent
# to, what is accepted, how the other player is drawn at his seat (the head, hands, item and gun; the game's own pictures of him off the render
# layers meanwhile and back when the poses stop), and that nothing of this happens outside a match.
var vb
func mk(src: String) -> Object:
	var gs := GDScript.new()
	gs.source_code = src
	gs.reload()
	return gs.new()
func near(a: Transform3D, b: Transform3D, eps: float = 0.01) -> bool:
	return a.origin.distance_to(b.origin) < eps and a.basis.x.distance_to(b.basis.x) < eps and a.basis.y.distance_to(b.basis.y) < eps and a.basis.z.distance_to(b.basis.z) < eps
func mesh_node(parent: Node, nm: String) -> MeshInstance3D:
	var m := MeshInstance3D.new(); m.name = nm; m.mesh = BoxMesh.new(); parent.add_child(m)
	return m
func seat(scene: Node, id: int, nm: String, xf: Transform3D, active: bool) -> Dictionary:
	var inst := Node3D.new(); inst.name = "user_instance_" + nm; inst.transform = xf; scene.add_child(inst)
	var p = mk("extends Node\nvar user_id := 0\nvar user_name := \"\"\nvar instance_root\nvar is_active := false\nvar customization\nvar hands\nvar shotgun\nvar user_item_array_mesh_L := []\nvar user_item_array_mesh_R := []\nvar user_item_array_hand_L := []\nvar user_item_array_hand_R := []\n")
	p.name = "user_properties"; inst.add_child(p)
	p.user_id = id; p.user_name = nm; p.instance_root = inst; p.is_active = active
	var head := Node3D.new(); head.name = "heads"; inst.add_child(head)
	var hm := mesh_node(head, "head mesh")
	p.customization = mk("extends RefCounted\nvar customization_mesh_by_id_head := []\nvar main_hand_instance_array := []\n")
	p.customization.customization_mesh_by_id_head = [head]
	var hp_l := Node3D.new(); hp_l.name = "hand L"; inst.add_child(hp_l)
	var hp_r := Node3D.new(); hp_r.name = "hand R"; inst.add_child(hp_r)
	var hl_m := mesh_node(hp_l, "hl"); var hr_m := mesh_node(hp_r, "hr")
	p.hands = mk("extends RefCounted\nvar hand_parent_L\nvar hand_parent_R\nvar hand_parent_L_on_shotgun\nvar hand_parent_R_on_shotgun\n")
	p.hands.hand_parent_L = hp_l; p.hands.hand_parent_R = hp_r
	var sg := Node3D.new(); sg.name = "sg"; inst.add_child(sg)
	var sg_m := mesh_node(sg, "sgm")
	p.shotgun = mk("extends RefCounted\nvar localparent_shotgun\n")
	p.shotgun.localparent_shotgun = sg
	var itl := Node3D.new(); itl.name = "itL"; inst.add_child(itl)
	var it_m := mesh_node(itl, "itm")
	p.user_item_array_mesh_L = [itl]
	return {"inst": inst, "props": p, "head": hm, "hl": hl_m, "hr": hr_m, "sg": sg_m, "it": it_m}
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
	var scene := Node3D.new(); scene.name = "mp_main"; root.add_child(scene)
	vb.cur_scene = scene
	var me := seat(scene, 111, "Me", Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0.0, 0.0, 2.0)), true)
	var al := seat(scene, 222, "Alice", Transform3D(Basis(Vector3.UP, PI * 1.5), Vector3(0.0, 0.0, -2.0)), false)
	var bo := seat(scene, 333, "Bob", Transform3D(Basis(Vector3.UP, PI), Vector3(2.0, 0.0, 0.0)), false)
	vb.mp_props = me["props"]
	var st = mk("extends RefCounted\nvar sent := []\nvar inbox := []\nfunc sendP2PPacket(id, data, t, ch):\n\tsent.append([int(id), data, int(t), int(ch)])\n\treturn true\nfunc getAvailableP2PPacketSize(ch):\n\tif int(ch) != 7 or inbox.is_empty():\n\t\treturn 0\n\treturn (inbox[0][\"data\"] as PackedByteArray).size()\nfunc readP2PPacket(size, ch):\n\tif int(ch) != 7 or inbox.is_empty():\n\t\treturn {}\n\treturn inbox.pop_front()\nfunc getLobbyData(l, k):\n\treturn \"\"\n")
	vb.online_steam = st
	var gs = mk("extends Node\nvar STEAM_ID := 111\nvar HOST_ID := 111\nvar LOBBY_ID := 55\nvar LOBBY_MEMBERS := []\n")
	gs.name = "GlobalSteam"; root.add_child(gs)
	vb.online_vr = {111: true, 222: true}
	# your pose: head, both hands in different shapes
	var cam_xf := Transform3D(Basis(Vector3.UP, 0.3), Vector3(0.1, 1.4, 1.7))
	vb.xr_cam.global_transform = cam_xf
	var lx := Transform3D(Basis(Vector3.RIGHT, 0.4), Vector3(-0.3, 1.1, 1.4))
	var rx := Transform3D(Basis(Vector3.FORWARD, 0.5), Vector3(0.3, 1.2, 1.3))
	vb.left_hand.visual.global_transform = lx
	vb.right_hand.visual.global_transform = rx
	vb.left_hand.was_active = true
	vb.right_hand.was_active = true
	vb.left_hand.pose = "thumbsup"
	vb.right_hand.pose = "point"
	var names: Array = vb._share_pose_names()
	# P1 the packet: size, header, and the poses come back in the frame of your seat
	var pk: PackedByteArray = vb._share_encode()
	var d: Dictionary = vb._share_decode(pk)
	var inv: Transform3D = (me["inst"] as Node3D).global_transform.affine_inverse()
	print("P1 packet: ", pk.size(), " bytes (want 146) magic=", pk[0], " (want 86) decoded parts: head=", d.has("head"), " hands=", d.has("hand0"), d.has("hand1"), " gun=", d.has("gun"), " item=", d.has("item0") or d.has("item1"), " (want true, true true, false, false)")
	print("P1b poses in the seat's frame: head=", near(d["head"], inv * cam_xf), " left=", near(d["hand0"], inv * lx), " right=", near(d["hand1"], inv * rx), " shapes=", names[d["pose0"]], "/", names[d["pose1"]], " (want true, true, true, thumbsup/point)")
	# P2 who it is sent to: only the other mod players, on the mod's own channel, unreliable, about 15 a second; nothing outside a match
	for i in 50:
		vb.t_alive += 0.01
		vb._share_tick(0.01)
	var to: Array = st.sent.map(func(s): return s[0])
	var chans: Array = st.sent.map(func(s): return s[3])
	var types: Array = st.sent.map(func(s): return s[2])
	print("P2 sent in 0.5 s: ", st.sent.size(), " packets (want 7 or 8, 15 a second), all to 222=", to.all(func(x): return x == 222), " (not Bob 333, not yourself) channel 7=", chans.all(func(x): return x == 7), " unreliable=", types.all(func(x): return x == 0), " (want true, true, true)")
	st.sent.clear()
	vb.online_vr = {111: true}
	for i in 10:
		vb.t_alive += 0.05
		vb._share_tick(0.05)
	print("P2b nobody else runs the mod: nothing sent=", st.sent.is_empty(), " (want true)")
	vb.online_vr = {111: true, 222: true}
	vb.cur_scene = Node3D.new(); vb.cur_scene.name = "mp_lobby"
	for i in 10:
		vb.t_alive += 0.05
		vb._share_tick(0.05)
	print("P2c in the lobby screen (no match): nothing sent=", st.sent.is_empty(), " (want true)")
	vb.cur_scene = scene
	# P3 what is accepted: bad magic, too short, a NaN, a player without the handshake, yourself, an older packet
	var bad := 0
	var good_pk: PackedByteArray = vb._share_encode()
	var before: int = vb.share_bad
	var junk := good_pk.duplicate(); junk[0] = 7
	var short := good_pk.slice(0, 100)
	var nan := good_pk.duplicate(); nan.encode_float(12, NAN)
	var huge := good_pk.duplicate(); huge.encode_float(12, 1.0e9)
	var zero_ws := good_pk.duplicate(); zero_ws.encode_float(8, 0.0)
	for p in [junk, short, nan, huge, zero_ws]:
		st.inbox.append({"data": p, "steam_id_remote": 222})
	st.inbox.append({"data": good_pk, "steam_id_remote": 333})     # no handshake
	st.inbox.append({"data": good_pk, "steam_id_remote": 111})     # yourself
	vb._share_read(st)
	print("P3 rejected: ", vb.share_bad - before, " of 7 (want 7); nothing stored=", vb.share_remote.is_empty(), " (want true)")
	# P4 a good packet from Alice is drawn at her seat, in her seat's frame (what the packet says relative to the sender's seat)
	vb.world_scale = 0.5
	var gun := Node3D.new(); root.add_child(gun)
	gun.global_transform = Transform3D(Basis(Vector3.UP, 0.2) * Basis.from_scale(Vector3.ONE * 0.8), Vector3(0.0, 1.3, 1.2))
	vb.gun_prop = gun
	vb.gun_state = 1
	var ip := Node3D.new(); root.add_child(ip)
	var ind := Node.new(); ip.add_child(ind)
	var br = mk("extends Node\nvar itemName := \"handsaw\"\n")
	ip.add_child(br)
	ip.global_transform = Transform3D(Basis.IDENTITY, Vector3(-0.3, 1.15, 1.35))
	vb.item_node = ip
	vb.item_hand = vb.left_hand
	var blade := Node3D.new(); blade.name = "handsaw blade"; ip.add_child(blade)
	blade.rotation.y = vb.SAW_BLADE_OPEN
	vb.share_seq += 1
	var pk2: PackedByteArray = vb._share_encode()
	var d2: Dictionary = vb._share_decode(pk2)
	print("P4a gun and item in the packet: gun=", d2.has("gun"), " item on the left hand=", d2.has("item0"), " is the saw=", d2.has("item0") and vb.SHARE_ITEMS[d2["itemkey0"]] == "handsaw", " blade out=", (d2["variants"] & 1) != 0, " scale ws=", d2["ws"], " gun size=", snappedf(d2["gun"].basis.x.length(), 0.01), " (want true, true, true, true, 0.5, 0.8)")
	st.inbox.append({"data": pk2, "steam_id_remote": 222})
	vb.t_alive += 0.1
	vb._share_tick(0.1)
	var av = (al["inst"] as Node3D).get_node_or_null(vb.SHARE_AV)
	print("P4b Alice is drawn under her own seat: avatar there=", av != null, " (want true) Bob (no mod) has none=", (bo["inst"] as Node3D).get_node_or_null(vb.SHARE_AV) == null, " you have none=", (me["inst"] as Node3D).get_node_or_null(vb.SHARE_AV) == null, " (want true, true)")
	var al_xf: Transform3D = (al["inst"] as Node3D).global_transform
	var expect_head: Transform3D = al_xf * d2["head"]
	var h: Node3D = av.get_node("Head")
	print("P4c her head is where her seat's frame says (the same place relative to her seat as yours is to yours): ", near(h.global_transform.orthonormalized(), expect_head.orthonormalized()) or near(h.global_transform, expect_head * Transform3D(Basis.from_scale(Vector3.ONE * 0.5), Vector3.ZERO)), " shown=", h.visible, " (want true, true)")
	var hl: Node3D = av.get_node("HandL")
	var hr: Node3D = av.get_node("HandR")
	var vis_l := 0
	for c in hl.get_children():
		if c is MeshInstance3D and c.visible:
			vis_l += 1
	print("P4d hands: left at its place=", hl.global_transform.origin.distance_to((al_xf * d2["hand0"]).origin) < 0.01, " right=", hr.global_transform.origin.distance_to((al_xf * d2["hand1"]).origin) < 0.01, " drawn at the sender's scale 0.5=", snappedf(hl.global_transform.basis.x.length(), 0.01), " exactly one shape shown on the left=", vis_l, " (want true, true, 0.5, 1)")
	var gn: Node3D = av.get_node_or_null("Gun")
	var itn: Node3D = av.get_node_or_null("Item")
	print("P4e gun at its place=", gn != null and gn.visible and gn.global_transform.origin.distance_to((al_xf * d2["gun"]).origin) < 0.01, " item at its place=", itn != null and itn.global_transform.origin.distance_to((al_xf * d2["item0"]).origin) < 0.01, " (want true, true)")
	# P5 the game's own pictures of Alice are off the render layers (head, hands, item, gun) and Bob's / yours are not
	var lay := func(m: MeshInstance3D) -> int: return m.layers
	print("P5 Alice's own meshes hidden: head=", lay.call(al["head"]) == 0, " left=", lay.call(al["hl"]) == 0, " right=", lay.call(al["hr"]) == 0, " gun=", lay.call(al["sg"]) == 0, " item=", lay.call(al["it"]) == 0, " untouched: Bob=", lay.call(bo["head"]) == 1 and lay.call(bo["hl"]) == 1, " you=", lay.call(me["head"]) == 1 and lay.call(me["hl"]) == 1, " (want all true)")
	# P6 more packets move her; the pose change takes effect; an older packet is ignored
	vb.left_hand.pose = "fist"
	vb.share_seq += 1
	var pk3: PackedByteArray = vb._share_encode()
	st.inbox.append({"data": pk3, "steam_id_remote": 222})
	vb.t_alive += 0.1
	vb._share_tick(0.1)
	var d3: Dictionary = vb._share_decode(pk3)
	var shown_idx: int = vb.share_av[222]["hands"][0]["pose"]
	var seq_new: int = vb.share_remote[222]["seq"]
	var older := pk2.duplicate()
	st.inbox.append({"data": older, "steam_id_remote": 222})
	st.inbox.append({"data": pk3, "steam_id_remote": 222})         # the same one again
	vb._share_read(st)
	print("P6 pose change: the left hand now shows ", names[shown_idx], " (want fist); an older packet and a repeated one are ignored: seq stays=", vb.share_remote[222]["seq"] == seq_new, " newer than the first=", seq_new > d2["seq"], " (want true, true)")
	# P7 the gun goes down and the item is put away: their pictures go, her own gun / item pictures are given back
	vb.gun_state = 0
	vb.item_node = null
	vb.item_hand = null
	vb.share_seq += 1
	var pk4: PackedByteArray = vb._share_encode()
	st.inbox.append({"data": pk4, "steam_id_remote": 222})
	vb.t_alive += 0.2
	vb._share_tick(0.2)
	var gn2: Node3D = av.get_node_or_null("Gun")
	var it2 = av.get_node_or_null("Item")
	print("P7 gun down, item away: gun hidden=", gn2 == null or not gn2.visible, " item gone=", it2 == null or it2.is_queued_for_deletion(), " game's gun picture back=", lay.call(al["sg"]) == 1, " item picture back=", lay.call(al["it"]) == 1, " head still hidden=", lay.call(al["head"]) == 0, " (want true x5)")
	# P8 the poses stop: after the stale time everything is given back and the avatar is gone
	vb.t_alive += vb.SHARE_STALE_S + 0.5
	vb._share_tick(0.1)
	await process_frame
	print("P8 poses stopped: avatar gone=", (al["inst"] as Node3D).get_node_or_null(vb.SHARE_AV) == null, " head back=", lay.call(al["head"]) == 1, " hands back=", lay.call(al["hl"]) == 1 and lay.call(al["hr"]) == 1, " remote forgotten=", vb.share_remote.is_empty(), " (want true x4)")
	# P9 a player who leaves the mod set (handshake gone) while poses arrive: not drawn again
	st.inbox.append({"data": pk4, "steam_id_remote": 222})
	vb._share_read(st)
	vb.online_vr = {111: true}
	vb.t_alive += 0.1
	vb._share_tick(0.1)
	print("P9 no handshake any more: nothing drawn=", (al["inst"] as Node3D).get_node_or_null(vb.SHARE_AV) == null, " (want true)")
	vb.online_vr = {111: true, 222: true}
	# P10 the shape the grip tuner makes is sent as the baked shape it starts from; leaving the match clears everything
	vb.right_hand.pose = "tuned"
	vb.tuned_base = "g_beer"
	var d10: Dictionary = vb._share_decode(vb._share_encode())
	print("P10 tuned hand: sent as ", names[d10["pose1"]], " (want g_beer)")
	st.inbox.append({"data": vb._share_encode(), "steam_id_remote": 222})
	vb.t_alive += 0.1
	vb._share_tick(0.1)
	var drawn: bool = (al["inst"] as Node3D).get_node_or_null(vb.SHARE_AV) != null
	vb.cur_scene = Node3D.new(); vb.cur_scene.name = "mp_lobby"
	vb._share_tick(0.1)
	await process_frame
	print("P11 left the match: was drawn=", drawn, " now avatar gone=", (al["inst"] as Node3D).get_node_or_null(vb.SHARE_AV) == null, " layers back=", lay.call(al["head"]) == 1, " (want true x3)")
	# P12 (iteration 105) the curls of tracked fingers ride in 6 bytes after the packet (146 -> 152); an older packet still reads; his skinned hand shows them
	vb.cur_scene = scene
	vb.online_vr = {111: true, 222: true}
	vb.fing_make_nodes = false
	vb.left_hand.pose = "fingers"
	vb.right_hand.pose = "fingers"
	vb.fing_rd["right"] = {"ok": false, "sm": [0.0, 1.0, 0.5, 0.2, 0.9]}
	vb.fing_rd["left"] = {"ok": true, "sm": [1.0, 0.0, 0.0, 0.0, 0.3]}
	var no_fing: PackedByteArray = vb._share_encode()                    # the right hand's finger data is not trusted: its curls are not sent; the left hand's are
	vb.fing_rd["right"]["ok"] = true
	vb.share_seq += 1
	var pk12: PackedByteArray = vb._share_encode()
	var d12: Dictionary = vb._share_decode(pk12)
	var old12: Dictionary = vb._share_decode(pk12.slice(0, 146))
	var cs1: Array = (d12.get("fing1", []) as Array).map(func(x): return snappedf(float(x), 0.01))
	var cs0: Array = (d12.get("fing0", []) as Array).map(func(x): return snappedf(float(x), 0.01))
	vb.left_hand.pose = "open"
	vb.right_hand.pose = "open"
	var plain: PackedByteArray = vb._share_encode()
	print("P12 fingers in the packet: ", pk12.size(), " bytes (want 152; ", plain.size(), " without fingers, want 146), shape ", names[d12["pose1"]], " (want fingers), right curls ", cs1, " (want 0, 1, 0.53, 0.2, 0.93), left ", cs0, " (want 1, 0, 0, 0, 0.33); the right hand's data not trusted: sent for the left only=", no_fing.size() == 152 and (no_fing.decode_u8(146) == 1), " (want true); an older receiver's 146 bytes: shape still read=", old12.has("pose1"), " no curls=", not old12.has("fing1"), " (want true x2)")
	vb.left_hand.pose = "fingers"
	vb.right_hand.pose = "fingers"
	vb.cur_scene = scene
	st.inbox.append({"data": pk12, "steam_id_remote": 222})
	vb.t_alive += 0.1
	vb._share_tick(0.1)
	var av12 = (al["inst"] as Node3D).get_node_or_null(vb.SHARE_AV)
	var hr12: Dictionary = vb.share_av[222]["hands"][1] if vb.share_av.has(222) else {}
	var fi: int = names.find("fingers")
	var fmi = (hr12.get("meshes", {}) as Dictionary).get(fi)
	var want_cr: Array = vb._fing_cr(d12["fing1"])
	print("P12b the other player's hand shows the fingers: skinned hand made=", hr12.has("fing"), " visible=", fmi != null and (fmi as MeshInstance3D).visible, " only it=", (hr12.get("meshes", {}) as Dictionary).keys().all(func(k): return int(k) == fi or not (hr12["meshes"][k] as MeshInstance3D).visible), " the bones follow the curls=", hr12.has("fing") and str(want_cr) == str((hr12["fing"] as Dictionary)["key"]), " (want true x4)")
	quit()
