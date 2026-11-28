# VR interactions for the other players: head, hands, held items and the gun are sent to the other mod players and drawn at their seat
# (Part of the Buckshot Roulette VR mod. Chain position 45: this file extends 44_vr_lobby.gd; see src/README.md.)
extends "44_vr_lobby.gd"

# (iteration 101) The user: "now work on VR interactions working for other players ... work on all interactions, hands, face, items etc."
# Until now the other players saw only the game's own third-person animation (a floating mask and two canned hands) and never what a VR player really does.
# The game reads one Steam P2P channel (0) and refuses anything from a non-host player, so nothing can ride on its packets; the mod uses a channel of its own
# (SHARE_CHAN) and only between players who said (43_online.gd's handshake) that they run the mod. Fixed 146 byte packet, SHARE_HZ times a second, unreliable:
#   header (seq, which parts are valid, hand shape of each hand, the saw's state, your world scale), head (position + turn), both hands (position + turn),
#   the gun in your hand (position, turn, size), the item in your hand (which one + position, turn, size).
# Everything is sent in the frame of your seat (the game's user instance root: all seats are the same scene turned about the table), so the receiver puts it
# under the sender's seat in his own world and it lands at the sender's real place. The receiver draws: a head (a dark skull with a visor; the game's own
# name tag stays), the two hands in the shape the sender's hand has (the mod's own baked hand shapes), the gun (the mod's gun copy) and the item (the mod's
# single-player item model, the saw with its blade out when it is out). While a player's poses are fresh the game's own hand / head / item / gun pictures of
# that player are taken off the render layers (never their visible flags: the game keeps toggling those), and they come back when the poses stop for
# SHARE_STALE_S, the player leaves or the match ends. Nothing is sent when nobody else in the lobby runs the mod.
# (iteration 105) The curls of a tracked hand's five fingers are shared too (47_fingers.gd): the shape "fingers" and 6 more bytes after the packet (an older mod ignores them and shows the open hand).
# Not shared: the gun's pump and recoil, an item's parts (a pill strip, a lit cigarette, the phone's flap), the item
# a hand picks up in the seconds before it is lifted (the game's own animation shows that), and the body (the game has none).

const SHARE_CHAN := 7
const SHARE_HZ := 15.0
const SHARE_MAGIC := 0x56
const SHARE_VER := 1
const SHARE_BYTES := 146                            # the packet; (iteration 105) 6 bytes more (SHARE_BYTES_FING) follow when a hand's fingers are tracked
const SHARE_BYTES_FING := 152                       # ... byte 146: bit 0 / 1 = the left / right hand's five curls follow, bytes 147 - 151: the ten curls, 4 bits each (the left hand's thumb ... little finger, then the right hand's)
const SHARE_STALE_S := 1.2
const SHARE_READ_MAX := 24                          # packets read in one frame (the rest wait for the next one)
const SHARE_SMOOTH_TAU := 0.05                      # the others' poses come 15 times a second; they are smoothed with this time constant
const SHARE_AV := "VRBootAvatar"
const SHARE_ITEMS := ["beer", "cigarettes", "expired medicine", "magnifier", "burner phone", "adrenaline", "handsaw", "inverter", "handcuffs"]
const SHARE_HIDE_S := 0.1                           # how often the game's own gun / hand pictures of a player are looked for again

var share_t := 0.0
var share_seq := 0
var share_remote := {}                              # steam id -> {"t", "seq", the poses...}
var share_av := {}                                  # steam id -> {"root", "head", "hands", "item", "gun", "hide"...}
var share_logged := {}
var share_sent := 0
var share_got := 0
var share_bad := 0
var share_hide_t := 0.0

func _share_pose_names() -> Array:
	return POSES + ITEM_SHAPES + ["wave", "victory", "fingers", "handsup"]      # (iteration 102, 104, 105) new shapes go at the end: the indices of every older shape stay (a mod without them shows the open hand)

# ---- the packet -----------------------------------------------------------------------------------------------------------------------
func _share_put_q(b: PackedByteArray, o: int, q: Quaternion) -> void:
	var qq := q.normalized()
	if qq.w < 0.0:
		qq = Quaternion(-qq.x, -qq.y, -qq.z, -qq.w)
	b.encode_s16(o, int(round(clampf(qq.x, -1.0, 1.0) * 32767.0)))
	b.encode_s16(o + 2, int(round(clampf(qq.y, -1.0, 1.0) * 32767.0)))
	b.encode_s16(o + 4, int(round(clampf(qq.z, -1.0, 1.0) * 32767.0)))
	b.encode_s16(o + 6, int(round(clampf(qq.w, -1.0, 1.0) * 32767.0)))

func _share_get_q(b: PackedByteArray, o: int) -> Quaternion:
	var q := Quaternion(float(b.decode_s16(o)) / 32767.0, float(b.decode_s16(o + 2)) / 32767.0, float(b.decode_s16(o + 4)) / 32767.0, float(b.decode_s16(o + 6)) / 32767.0)
	if q.length() < 0.5:
		return Quaternion.IDENTITY
	return q.normalized()

# position (3 floats) + turn (4 shorts) = 20 bytes; with a size (a float) 24 bytes
func _share_put_xf(b: PackedByteArray, o: int, xf: Transform3D, with_scale: bool) -> void:
	b.encode_float(o, xf.origin.x)
	b.encode_float(o + 4, xf.origin.y)
	b.encode_float(o + 8, xf.origin.z)
	_share_put_q(b, o + 12, Quaternion(xf.basis.orthonormalized()))
	if with_scale:
		b.encode_float(o + 20, xf.basis.x.length())

func _share_get_xf(b: PackedByteArray, o: int, with_scale: bool) -> Variant:
	var p := Vector3(b.decode_float(o), b.decode_float(o + 4), b.decode_float(o + 8))
	if not (is_finite(p.x) and is_finite(p.y) and is_finite(p.z)) or p.length() > 200.0:
		return null
	var bs := Basis(_share_get_q(b, o + 12))
	if with_scale:
		var s := b.decode_float(o + 20)
		if not is_finite(s) or s <= 0.0 or s > 100.0:
			return null
		bs = bs * Basis.from_scale(Vector3.ONE * s)
	return Transform3D(bs, p)

func _share_hand_pose_index(hh: Hand) -> int:
	var names := _share_pose_names()
	var p := hh.pose
	if p == "tuned":
		p = tuned_base
	elif p == "point_soft":
		p = "point"                                 # (iteration 135) the others see the plain point
	var i := names.find(p)
	return i if i >= 0 else names.find("open")

# What the mod has of you now, in the frame of your seat; empty when there is nothing to send.
func _share_encode() -> PackedByteArray:
	var out := PackedByteArray()
	if not _mp_ok():
		return out
	var root := mp_props.get("instance_root") as Node3D
	if root == null or not is_instance_valid(root) or not root.is_inside_tree():
		return out
	var inv := root.global_transform.affine_inverse()
	out.resize(SHARE_BYTES)
	var flags := 0
	out.encode_u8(0, SHARE_MAGIC)
	out.encode_u8(1, SHARE_VER)
	out.encode_u16(2, share_seq & 0xFFFF)
	out.encode_float(8, world_scale)
	if xr_cam != null and is_instance_valid(xr_cam) and xr_cam.is_inside_tree():
		flags |= 1
		_share_put_xf(out, 12, inv * xr_cam.global_transform, false)
	var hands := [left_hand, right_hand]
	for i in 2:
		var hh = hands[i]
		if hh == null or hh.visual == null or not is_instance_valid(hh.visual) or not hh.visual.is_inside_tree() or not hh.was_active:
			continue
		flags |= (2 << i)
		out.encode_u8(5 + i, clampi(_share_hand_pose_index(hh), 0, 255))
		_share_put_xf(out, 32 + 20 * i, inv * hh.visual.global_transform, false)
		if hh.pose == "fingers" and _fingers_shown(hh):                # (iteration 105) the five curls of this hand (4 bits each) after the packet
			if out.size() < SHARE_BYTES_FING:
				out.resize(SHARE_BYTES_FING)
			out.encode_u8(146, out.decode_u8(146) | (1 << i))
			var cs := _fing_curls(hh)
			for f in 5:
				var pos := i * 5 + f
				var nib := clampi(roundi(clampf(float(cs[f]), 0.0, 1.0) * 15.0), 0, 15)
				out.encode_u8(147 + (pos >> 1), out.decode_u8(147 + (pos >> 1)) | (nib << (4 * (pos & 1))))
	if gun_state == 1 and gun_prop != null and is_instance_valid(gun_prop) and gun_prop.is_inside_tree():
		flags |= 8
		_share_put_xf(out, 72, inv * gun_prop.global_transform, true)
	if item_hand != null and item_node != null and is_instance_valid(item_node) and item_node.is_inside_tree() and item_node.get_child_count() > 1:
		var sp := str(item_node.get_child(1).get("itemName"))
		var key := ""
		for k in MPI_SP_NAME:
			if str(MPI_SP_NAME[k]) == sp:
				key = str(k)
		if key == "":
			key = sp
		var idx := SHARE_ITEMS.find(key)
		if idx >= 0:
			var side := 0 if item_hand == left_hand else 1
			flags |= (16 << side)
			out.encode_u8(96 + 25 * side, idx + 1)
			_share_put_xf(out, 97 + 25 * side, inv * item_node.global_transform, true)
			var blade := item_node.get_node_or_null("handsaw blade") as Node3D
			if blade != null and absf(wrapf(blade.rotation.y - SAW_BLADE_OPEN, -PI, PI)) < 0.4:
				out.encode_u8(7, out.decode_u8(7) | (1 << side))
	out.encode_u8(4, flags)
	return out

# The packet as poses; {} when it is not one of ours or is nonsense.
func _share_decode(b: PackedByteArray) -> Dictionary:
	if b.size() < SHARE_BYTES or b.decode_u8(0) != SHARE_MAGIC or b.decode_u8(1) > SHARE_VER:
		return {}
	var ws := b.decode_float(8)
	if not is_finite(ws) or ws <= 0.0 or ws > 100.0:
		return {}
	var flags := b.decode_u8(4)
	var d := {"seq": b.decode_u16(2), "flags": flags, "ws": ws, "variants": b.decode_u8(7)}
	if flags & 1:
		var h = _share_get_xf(b, 12, false)
		if h == null:
			return {}
		d["head"] = h
	for i in 2:
		if flags & (2 << i):
			var x = _share_get_xf(b, 32 + 20 * i, false)
			if x == null:
				return {}
			d["hand" + str(i)] = x
			d["pose" + str(i)] = b.decode_u8(5 + i)
	if flags & 8:
		var g = _share_get_xf(b, 72, true)
		if g == null:
			return {}
		d["gun"] = g
	for i in 2:
		if flags & (16 << i):
			var it := b.decode_u8(96 + 25 * i)
			var x2 = _share_get_xf(b, 97 + 25 * i, true)
			if x2 == null or it < 1 or it > SHARE_ITEMS.size():
				return {}
			d["item" + str(i)] = x2
			d["itemkey" + str(i)] = it - 1
	if b.size() >= SHARE_BYTES_FING:                                     # (iteration 105) the fingers' curls (older packets have none)
		var fb := b.decode_u8(146)
		for i in 2:
			if fb & (1 << i):
				var cs: Array = []
				for f in 5:
					var pos := i * 5 + f
					cs.append(float((b.decode_u8(147 + (pos >> 1)) >> (4 * (pos & 1))) & 15) / 15.0)
				d["fing" + str(i)] = cs
	return d

# ---- sending and receiving ------------------------------------------------------------------------------------------------------------
func _share_me() -> int:
	var g := _mp_globals()
	return int(g[1].get("STEAM_ID")) if g[1] != null and g[1].get("STEAM_ID") != null else 0

func _share_tick(delta: float) -> void:
	var st := _online_steam()
	var lid := _online_lobby_id()
	if st == null or lid <= 0:
		_share_clear_all()
		return
	_share_read(st)
	if not _in_mp_match() or not _mp_ok():
		_share_clear_all()
		return
	_share_send(st, delta)
	_share_apply(delta)

func _share_send(st: Object, delta: float) -> void:
	share_t -= delta
	if share_t > 0.0 or not _online_has(st, "sendP2PPacket"):
		return
	share_t = 1.0 / SHARE_HZ
	var me := _share_me()
	var to := []
	for k in online_vr:
		if int(k) != me and int(k) != 0:
			to.append(int(k))
	if to.is_empty():
		return
	share_seq += 1
	var b := _share_encode()
	if b.is_empty():
		return
	for id in to:
		st.call("sendP2PPacket", id, b, 0, SHARE_CHAN)          # 0 = unreliable
		share_sent += 1
	if not share_logged.has("send"):
		share_logged["send"] = true
		print("VRBoot: [share] sending your head, hands and items to ", to.size(), " other mod player(s) on Steam channel ", SHARE_CHAN)

func _share_read(st: Object) -> void:
	if not _online_has(st, "getAvailableP2PPacketSize") or not _online_has(st, "readP2PPacket"):
		return
	var me := _share_me()
	for n in SHARE_READ_MAX:
		var size := int(st.call("getAvailableP2PPacketSize", SHARE_CHAN))
		if size <= 0:
			break
		var pk = st.call("readP2PPacket", size, SHARE_CHAN)
		if not (pk is Dictionary) or (pk as Dictionary).is_empty():
			continue
		var sid := int((pk as Dictionary).get("steam_id_remote", 0))
		var data = (pk as Dictionary).get("data")
		if sid == 0 or sid == me or not online_vr.has(sid) or not (data is PackedByteArray):
			share_bad += 1
			continue
		var d := _share_decode(data as PackedByteArray)
		if d.is_empty():
			share_bad += 1
			continue
		var old = share_remote.get(sid)
		if old is Dictionary:
			var diff := (int(d["seq"]) - int(old["seq"])) & 0xFFFF       # 1..32767 newer, 0 the same one again, the rest older (a 16 bit counter that wraps)
			if diff == 0 or diff >= 32768:
				continue                                                  # (unreliable packets may swap places or come twice)
		d["t"] = t_alive
		share_remote[sid] = d
		share_got += 1
		if not share_logged.has("got" + str(sid)):
			share_logged["got" + str(sid)] = true
			print("VRBoot: [share] receiving the poses of player ", sid)

# ---- drawing the others ---------------------------------------------------------------------------------------------------------------
func _share_props_of(sid: int) -> Node:
	for n in _mp_users():
		if n != mp_props and int(n.get("user_id") if n.get("user_id") != null else 0) == sid:
			return n
	return null

func _share_apply(delta: float) -> void:
	var k := 1.0 - exp(-delta / SHARE_SMOOTH_TAU)
	share_hide_t -= delta
	var rescan := share_hide_t <= 0.0
	if rescan:
		share_hide_t = SHARE_HIDE_S
	for sid in share_remote.keys():
		var d: Dictionary = share_remote[sid]
		var fresh := t_alive - float(d["t"]) <= SHARE_STALE_S and online_vr.has(sid)
		var props := _share_props_of(int(sid)) if fresh else null
		if not fresh or props == null:
			if share_av.has(sid):
				_share_av_free(int(sid))
				print("VRBoot: [share] the poses of player ", sid, " stopped: the game's own picture of him is back")
			if not fresh:
				share_remote.erase(sid)
			continue
		if not share_av.has(sid) or not is_instance_valid(share_av[sid]["root"]) or share_av[sid]["props"] != props:
			_share_av_free(int(sid))
			if not _share_av_make(int(sid), props):
				continue
		_share_av_set(share_av[sid], d, k, rescan)
	for sid in share_av.keys():
		if not share_remote.has(sid):
			_share_av_free(int(sid))

func _share_clear_all() -> void:
	for sid in share_av.keys():
		_share_av_free(int(sid))
	share_remote.clear()

# The avatar of one player: a node under his seat (so everything is in his seat's frame), his head, two hands, a gun and an item (shown when sent).
func _share_av_make(sid: int, props: Node) -> bool:
	var root := props.get("instance_root") as Node3D
	if root == null or not is_instance_valid(root) or not root.is_inside_tree():
		return false
	var av := Node3D.new()
	av.name = SHARE_AV
	root.add_child(av)
	var skin := _make_hand_material()
	var e := {"root": av, "props": props, "skin": skin, "item_key": -1, "item_node": null, "gun_node": null, "hidden": {}, "variants": 0}
	var head := _share_head_make()
	av.add_child(head)
	e["head"] = head
	e["hands"] = []
	for i in 2:
		var h := _share_hand_make(i == 0, skin)
		av.add_child(h["node"])
		e["hands"].append(h)
	share_av[sid] = e
	print("VRBoot: [share] ", str(props.get("user_name")), " is drawn with his real head and hands")
	return true

func _share_av_free(sid: int) -> void:
	if not share_av.has(sid):
		return
	var e: Dictionary = share_av[sid]
	for mi in e["hidden"]:
		if is_instance_valid(mi):
			(mi as GeometryInstance3D).layers = int(e["hidden"][mi])
	var skin = e.get("skin")
	if skin != null:
		hand_mats.erase(skin)
	_share_grid_show(e)
	if is_instance_valid(e["root"]):
		(e["root"] as Node).queue_free()
	share_av.erase(sid)

func _share_head_make() -> Node3D:
	var h := Node3D.new()
	h.name = "Head"
	var skull := MeshInstance3D.new()
	var sp := SphereMesh.new()
	sp.radius = 0.095
	sp.height = 0.20
	skull.mesh = sp
	skull.position = Vector3(0.0, 0.03, 0.085)             # the head's frame is the eyes: the skull is behind and above them
	var m1 := StandardMaterial3D.new()
	m1.albedo_color = Color(0.22, 0.23, 0.26)
	skull.material_override = m1
	skull.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	h.add_child(skull)
	var visor := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.19, 0.095, 0.07)
	visor.mesh = bm
	visor.position = Vector3(0.0, 0.0, -0.03)
	var m2 := StandardMaterial3D.new()
	m2.albedo_color = Color(0.04, 0.05, 0.07)
	m2.emission_enabled = true
	m2.emission = Color(0.08, 0.2, 0.32)
	m2.emission_energy_multiplier = 0.7
	visor.material_override = m2
	visor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	h.add_child(visor)
	return h

# One hand: the mod's own baked shapes (hidden but the one in use); a box when the shapes are not there.
func _share_hand_make(is_left: bool, skin: ShaderMaterial) -> Dictionary:
	var n := Node3D.new()
	n.name = "HandL" if is_left else "HandR"
	var meshes := {}
	var prefix := "L_" if is_left else "R_"
	var names := _share_pose_names()
	for i in names.size():
		var key := prefix + str(names[i])
		var shape: Mesh = pose_meshes[key] if pose_meshes.has(key) else (_wave_mesh(is_left) if str(names[i]) == "wave" else (_victory_mesh(is_left) if str(names[i]) == "victory" else (_handsup_mesh(is_left) if str(names[i]) == "handsup" else null)))
		if shape != null:
			var mi := _make_hand_mi(shape, is_left, skin)
			mi.visible = false
			n.add_child(mi)
			meshes[i] = mi
	var box: MeshInstance3D = null
	if meshes.is_empty():
		box = MeshInstance3D.new()
		var bx := BoxMesh.new()
		bx.size = Vector3(0.05, 0.035, 0.13)
		box.mesh = bx
		box.position = Vector3(0.0, 0.0, 0.03)
		n.add_child(box)
	return {"node": n, "meshes": meshes, "box": box, "pose": -1}

# Put the poses of the latest packet on the avatar (smoothed), the item and the gun, and take the game's own pictures off the render layers.
func _share_av_set(e: Dictionary, d: Dictionary, k: float, rescan: bool) -> void:
	var ws := float(d["ws"])
	var flags := int(d["flags"])
	var head: Node3D = e["head"]
	head.visible = (flags & 1) != 0
	if flags & 1:
		_share_move(head, (d["head"] as Transform3D).scaled_local(Vector3.ONE * ws), k)
	var hands: Array = e["hands"]
	for i in 2:
		var h: Dictionary = hands[i]
		var n: Node3D = h["node"]
		var on := (flags & (2 << i)) != 0
		n.visible = on
		if not on:
			continue
		_share_move(n, (d["hand" + str(i)] as Transform3D).scaled_local(Vector3.ONE * ws), k)
		var pi := int(d["pose" + str(i)])
		if pi == _share_pose_names().find("fingers") and d.has("fing" + str(i)):      # (iteration 105) his fingers one by one: the skinned hand is made when first needed
			if not h.has("fing"):
				var fh := _fing_build(i == 0, e["skin"] as Material)
				if not fh.is_empty():
					n.add_child(fh["mi"] as Node)
					(fh["mi"] as MeshInstance3D).visible = false
					h["fing"] = fh
					h["fcur"] = [0.0, 0.0, 0.0, 0.0, 0.0]
					(h["meshes"] as Dictionary)[pi] = fh["mi"]
					h["pose"] = -1
			if h.has("fing"):
				var cur: Array = h["fcur"]
				var tgt: Array = d["fing" + str(i)]
				for f in 5:
					cur[f] = lerpf(float(cur[f]), float(tgt[f]), 1.0 if k >= 0.999 or int(h["pose"]) != pi else k)
				_fing_apply(h["fing"] as Dictionary, cur)
		if pi != int(h["pose"]):
			h["pose"] = pi
			for m in h["meshes"]:
				(h["meshes"][m] as MeshInstance3D).visible = (int(m) == pi)
			if not (h["meshes"] as Dictionary).has(pi) and not (h["meshes"] as Dictionary).is_empty():
				var op := _share_pose_names().find("open")
				if (h["meshes"] as Dictionary).has(op):
					((h["meshes"] as Dictionary)[op] as MeshInstance3D).visible = true
	_share_gun_set(e, d, k)
	_share_item_set(e, d, k)
	_share_hide_stock(e, d, rescan)

func _share_move(n: Node3D, target: Transform3D, k: float) -> void:
	if k >= 0.999 or n.get_meta("shared", false) == false:
		n.transform = target
		n.set_meta("shared", true)
	else:
		n.transform = n.transform.interpolate_with(target, k)

func _share_gun_set(e: Dictionary, d: Dictionary, k: float) -> void:
	var on := (int(d["flags"]) & 8) != 0
	var g = e["gun_node"]
	if not on:
		if g != null and is_instance_valid(g):
			(g as Node3D).visible = false
		return
	if g == null or not is_instance_valid(g):
		var copy: Node3D = _gr_gun_copy()
		if copy == null:
			copy = _gr_gun_standin()
		copy.name = "Gun"
		(e["root"] as Node3D).add_child(copy)
		e["gun_node"] = copy
		g = copy
	(g as Node3D).visible = true
	_share_move(g as Node3D, d["gun"] as Transform3D, k)

func _share_item_set(e: Dictionary, d: Dictionary, k: float) -> void:
	var side := -1
	for i in 2:
		if int(d["flags"]) & (16 << i):
			side = i
	var cur: Node3D = e["item_node"]
	if side < 0:
		if cur != null and is_instance_valid(cur):
			cur.queue_free()
		e["item_node"] = null
		e["item_key"] = -1
		_share_grid_show(e)
		return
	var idx := int(d["itemkey" + str(side)])
	var sig := idx * 4 + side
	if cur == null or not is_instance_valid(cur) or int(e["item_key"]) != sig:
		if cur != null and is_instance_valid(cur):
			cur.queue_free()
		var key := str(SHARE_ITEMS[idx])
		var inst := _gr_item_make(key, str(MPI_SP_NAME.get(key, key)))
		inst.name = "Item"
		(e["root"] as Node3D).add_child(inst)
		e["item_node"] = inst
		e["item_key"] = sig
		cur = inst
		_share_grid_hide(e, key, (e["root"] as Node3D).global_transform * (d["item" + str(side)] as Transform3D).origin)
	_gr_variant_set(cur, "open", (int(d["variants"]) & (1 << side)) != 0)
	_share_move(cur, d["item" + str(side)] as Transform3D, k)

# The game's own head / hands / items / gun of this player off the render layers while ours are drawn (layers, not visible: the game toggles
# visible). Found through the game's own exported references of MP_UserInstanceProperties (no scene node names are assumed):
# customization.customization_mesh_by_id_head (the head meshes), customization.main_hand_instance_array and hands.hand_parent_L/R(_on_shotgun)
# (the hand rig), user_item_array_mesh_L/R and user_item_array_hand_L/R (the item in hand), shotgun.localparent_shotgun (the gun in hand).
func _share_meshes_of(n, out: Array) -> void:
	if n == null or not (n is Node) or not is_instance_valid(n):
		return
	if n is MeshInstance3D:
		out.append(n)
	for m in (n as Node).find_children("*", "MeshInstance3D", true, false):
		out.append(m)

func _share_stock_parts(props: Node, flags: int) -> Array:
	var list: Array = []
	if flags & 1:
		var cust = props.get("customization")
		if cust != null:
			for hm in (cust.get("customization_mesh_by_id_head") if cust.get("customization_mesh_by_id_head") is Array else []):
				_share_meshes_of(hm, list)
	if flags & 6:
		var hm2 = props.get("hands")
		if hm2 != null:
			for nm in ["hand_parent_L", "hand_parent_R", "hand_parent_L_on_shotgun", "hand_parent_R_on_shotgun"]:
				_share_meshes_of(hm2.get(nm), list)
		var cust2 = props.get("customization")
		if cust2 != null:
			for hi in (cust2.get("main_hand_instance_array") if cust2.get("main_hand_instance_array") is Array else []):
				_share_meshes_of(hi, list)
	if flags & 48:
		for nm2 in ["user_item_array_mesh_L", "user_item_array_mesh_R", "user_item_array_hand_L", "user_item_array_hand_R"]:
			var arr = props.get(nm2)
			if arr is Array:
				for it in arr:
					_share_meshes_of(it, list)
	if flags & 8:
		var sh = props.get("shotgun")
		if sh != null:
			_share_meshes_of(sh.get("localparent_shotgun"), list)
	return list

func _share_hide_stock(e: Dictionary, d: Dictionary, rescan: bool) -> void:
	if not rescan:
		return
	var hid: Dictionary = e["hidden"]
	var want := {}
	for mi in _share_stock_parts(e["props"], int(d["flags"])):
		want[mi] = true
		if not hid.has(mi):
			hid[mi] = (mi as GeometryInstance3D).layers
		(mi as GeometryInstance3D).layers = 0
	for mi2 in hid.keys():
		if not want.has(mi2):                                            # (a part is no longer sent: the game's picture of it comes back)
			if is_instance_valid(mi2):
				(mi2 as GeometryInstance3D).layers = int(hid[mi2])
			hid.erase(mi2)

# ---- (iteration 123) the same thing twice -------------------------------------------------------------------------------------------
# Another VR player's mod shows the gun and the item in his hand as soon as he takes them; his game hears of it only when he uses them (the gun at the
# trigger, the item at its use). Until then the game still shows them on the table here: the table gun (39 _mpg_table_wanted asks _share_gun_out) and
# the item on its slot (the game's item of that kind nearest to where his hand took it: his own slot, or yours when he steals it) is taken off the
# render layers while he holds it, and comes back when he puts it down.
func _share_gun_out() -> bool:
	for sid in share_av.keys():
		var g = share_av[sid].get("gun_node")
		if g != null and is_instance_valid(g) and (g as Node3D).visible:
			return true
	return false

func _share_grid_hide(e: Dictionary, key: String, at: Vector3) -> void:
	_share_grid_show(e)
	var best: Node3D = null
	var bd := 0.8 * world_scale                        # only an item near where it was taken
	for b in mp_branches:
		var br: Node = b
		if not is_instance_valid(br) or str(br.get("interactionAlias")) != "item" or str(br.get("itemName")) != key:
			continue
		var par := br.get_parent() as Node3D
		if par == null or not par.is_visible_in_tree():
			continue
		var dd := par.global_position.distance_to(at)
		if dd < bd:
			bd = dd
			best = par
	if best == null:
		return
	var hid := {}
	for v in best.find_children("*", "GeometryInstance3D", true, false):
		hid[v] = (v as GeometryInstance3D).layers
		(v as GeometryInstance3D).layers = 0
	e["grid_hidden"] = hid
	print("VRBoot: [share] ", str(e["props"].get("user_name")), " holds a ", key, ": the one on the table (", best.name, ") is not drawn meanwhile")

func _share_grid_show(e: Dictionary) -> void:
	var hid: Dictionary = e.get("grid_hidden", {})
	for v in hid:
		if is_instance_valid(v):
			(v as GeometryInstance3D).layers = int(hid[v])
	e["grid_hidden"] = {}
