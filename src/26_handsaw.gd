# Handsaw item
# (Part of the Buckshot Roulette VR mod. Chain position 26: this file extends 25_display.gd; see src/README.md.)
extends "25_display.gd"

const SAW_BLADE_OPEN := 2.649                      # the game's own "use handsaw" animation: the blade swings out to this (rotation y)

const SAW_SND_LOOP_A := 1.0                        # the saw sound (a part of the game's clip): this part is the sawing, repeated...

const SAW_SND_LOOP_B := 1.75

const SAW_SND_END := 1.8                           # ...and from here the clip is the cut-through and the piece dropping

const SAW_NEAR_M := 0.05                           # the saw this close to the piece of the barrel that comes off

const SAW_STROKE_M := 0.8                          # real metres of sawing needed
const SAW_MP_SHARE := 0.5                          # (iteration 106) in a multiplayer match half of that is enough (the user: "shorten the time it takes to saw the gun in half")

# (iteration 106) the sawing needed in this mode (real metres)
func _saw_need() -> float:
	return SAW_STROKE_M * (SAW_MP_SHARE if _in_mp_match() else 1.0)

var saw_blade: Node3D = null

var saw_open := false

var saw_open_t := 0.0

var saw_rest := 0.0

var saw_idle := 0.0

const SAW_TOUCH_M := 0.03                          # (iteration 42) the blade's edge this close above the barrel (real metres) drops onto it...

const SAW_PUSH_M := 0.16                           # ...and rests on it until the hand has pushed this far past it (then it slips off)

const SAW_SIDE_M := 0.04                           # the blade crossing the barrel this close to the cut catches there (0.07 to stay)

const SAW_CUT_SHARE := 0.85                        # the blade sinks this share of the barrel's thickness while you saw (then the piece drops)

# (iteration 71) only the toothed edge saws. (iteration 85) the teeth are on the blade mesh's +z side, not -z as 71 took them: the game's
# "handsaw blade" has a straight edge along -z (a vertex every 0.073 along the blade, all at z -0.37 to -0.39) and the saw-tooth zigzag
# along +z (alternate vertices 0.1 to 0.2 apart across z, period 0.145). The smooth back passes over the barrel without catching.
const SAW_TEETH_AXIS := 2
const SAW_TEETH_SIGN := 1.0

var saw_eng := 0.0                 # (iteration 40) 0..1: the blade sits in its cut on the barrel

var saw_lag := 0.0                 # where the barrel crosses the blade, along the blade (world units from the blade's middle)

var saw_lag_ok := false

var saw_n := Vector3.ZERO          # (iteration 42) the side of the barrel the blade came from (kept while it sits on it)

var saw_shift := Vector3.ZERO      # ...and how far the saw (and the hand on it) is moved from where the controller is

func _saw_segment() -> Node:
	if gun_main == null or not is_instance_valid(gun_main):
		return null
	var s := gun_main.find_child("shotgun cut segment", true, false)
	if s is Node3D:
		if gun_state == 0 and (s as Node3D).is_visible_in_tree():
			return s
		if _gun_held_free() and _vis_between(s, gun_main):
			return s                                   # (its copy on the gun in your hand shows it)
	return null

func _saw_blade_ready(par: Node3D) -> bool:
	if saw_blade != null and is_instance_valid(saw_blade) and saw_blade.get_parent() == par:
		return true
	var b := par.get_node_or_null("handsaw blade") as Node3D
	if b == null:
		return false
	saw_blade = b
	saw_rest = b.rotation.y
	saw_open = false
	saw_open_t = 0.0
	saw_idle = 0.0
	return true

func _saw_reset() -> void:
	if saw_blade != null and is_instance_valid(saw_blade):
		saw_blade.rotation.y = saw_rest
	saw_blade = null
	saw_open = false
	saw_open_t = 0.0
	saw_idle = 0.0
	saw_eng = 0.0
	saw_lag_ok = false
	saw_n = Vector3.ZERO
	saw_shift = Vector3.ZERO

# The box around the meshes of `root` in the frame `frame` (not world-aligned: the frame's own axes). size -1 = none.
func _saw_local_box(root: Node, frame: Transform3D) -> AABB:
	var meshes: Array = []
	if root is MeshInstance3D:
		meshes.append(root)
	_collect_meshes(root, meshes)
	var inv := frame.affine_inverse()
	var out := AABB()
	var first := true
	for o in meshes:
		var mi := o as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		var bb := mi.mesh.get_aabb()
		var xf := inv * mi.global_transform
		for i in 8:
			var p: Vector3 = xf * bb.get_endpoint(i)
			if first:
				out = AABB(p, Vector3.ZERO)
				first = false
			else:
				out = out.expand(p)
	if first:
		out.size = Vector3(-1.0, -1.0, -1.0)
	return out

# (iteration 42; 40 had it turn the saw square to the barrel and drag it, which pushed the hand about, and measured the opened
# blade in the handle's frame, where its box is far too wide: it hovered) The saw rests on the gun. Nothing is turned: the saw
# stays the way the hand holds it. When the blade crosses the barrel near the cut and its edge comes down to the barrel, the
# saw (with the hand on it) is moved only so far that the edge lies ON the barrel, at the cut: it cannot go through the metal,
# and it sinks in as the cut gets deeper (SAW_CUT_SHARE). The barrel is taken as round (the cut piece's box in the gun's frame
# gives its two half-thicknesses). Push SAW_PUSH_M past it, lift it SAW_TOUCH_M off or slide off the blade's end and it is free.
# Returns how far the barrel moved along the blade this frame (world units; 0 when the blade is not on the barrel).
func _saw_stick(hh: Hand, par: Node3D, seg: Node, delta: float, want: bool) -> float:
	var ws := world_scale
	var moved := 0.0
	var engaged := false
	if want and gun_main != null and is_instance_valid(gun_main):
		var lb := _saw_local_box(seg, gun_main.global_transform)
		var bnode: Node3D = saw_blade if (saw_blade != null and is_instance_valid(saw_blade)) else par
		var bxf := bnode.global_transform
		var bl := _saw_local_box(bnode, bxf)                   # (in the blade's OWN frame: it is turned in the handle's)
		if lb.size.x >= 0.0 and bl.size.x >= 0.0:
			var gx := _gun_xf()
			var ax := (gx.basis * Vector3.UP).normalized()
			var lc := lb.get_center()
			var yc: float = lb.position.y if absf(lb.position.y) < absf(lb.end.y) else lb.end.y
			var cut: Vector3 = gx * Vector3(lc.x, yc, lc.z)        # the middle of the barrel where it is cut
			var ext := [bl.size.x * bxf.basis.x.length(), bl.size.y * bxf.basis.y.length(), bl.size.z * bxf.basis.z.length()]
			var li := 0                                            # the blade: long along li, thin along ti, wide along wi
			var ti := 0
			for i in 3:
				if float(ext[i]) > float(ext[li]):
					li = i
				if float(ext[i]) < float(ext[ti]):
					ti = i
			if li != ti:
				var wi := 3 - li - ti
				var ob := bxf.basis.orthonormalized()
				var xp: Vector3 = ob[li]
				var wd: Vector3 = ob[wi]
				var bc: Vector3 = bxf * bl.get_center()
				if absf(xp.dot(ax)) < 0.85:                        # (the blade has to lie across the barrel, not along it)
					var n := xp.cross(ax).normalized()             # square to both: the way the edge comes down on the barrel
					if saw_eng > 0.0 and saw_n != Vector3.ZERO:
						if n.dot(saw_n) < 0.0:
							n = -n
					elif n.dot(bc - cut) < 0.0:
						n = -n
					var teeth_ok := true
					if wi == SAW_TEETH_AXIS:
						wd = ob[wi] * SAW_TEETH_SIGN               # (iteration 71) the toothed edge only
						teeth_ok = wd.dot(n) < 0.0
					elif wd.dot(n) > 0.0:
						wd = -wd                                   # the edge that faces the barrel
					var edge := bc + wd * (float(ext[wi]) * 0.5)
					var ex := gx.basis.x
					var ez := gx.basis.z
					var rad := Vector2(n.dot(ex.normalized()) * lb.size.x * 0.5 * ex.length(), n.dot(ez.normalized()) * lb.size.z * 0.5 * ez.length()).length()
					var prog := clampf(rit_stroke / _saw_need(), 0.0, 1.0)
					var level := rad * (1.0 - 2.0 * SAW_CUT_SHARE * prog)   # the bottom of the cut, from the barrel's middle
					var d := edge - cut
					var gap := d.dot(n) - level                    # > 0: the edge is above the metal, < 0: pushed into it
					var d2 := d - n * d.dot(n)
					var w := n.cross(ax)
					var t := -d2.dot(w) / xp.dot(w)                # the barrel crosses the edge here (along the blade, from its middle)
					var u := (d2 + xp * t).dot(ax)                 # ...and this far from the cut (along the barrel)
					var on := saw_eng > 0.5
					engaged = teeth_ok and absf(t) <= float(ext[li]) * 0.5 + 0.01 * ws \
						and absf(u) <= (0.09 if on else SAW_SIDE_M) * ws \
						and gap <= (0.05 if on else SAW_TOUCH_M) * ws and gap >= -SAW_PUSH_M * ws
					if engaged:
						saw_n = n
						saw_shift = -n * gap - ax * u
						if saw_lag_ok:
							moved = absf(t - saw_lag)
						saw_lag = t
						saw_lag_ok = true
	if not engaged:
		saw_lag_ok = false
	saw_eng = move_toward(saw_eng, 1.0 if engaged else 0.0, delta / 0.10)
	if saw_eng > 0.0:
		# (iteration 56) while it rests on the barrel it is held out of the metal at once (the 0.1 s ease let it sink in)
		var sh := saw_shift * (1.0 if engaged else saw_eng)
		par.global_position += sh
		hh.visual.global_position += sh
	else:
		saw_n = Vector3.ZERO
		saw_shift = Vector3.ZERO
	return moved if saw_eng >= 0.6 else 0.0

func _rit_saw_tick(hh: Hand, par: Node3D, delta: float) -> int:
	var seg := _saw_segment()
	if seg == null or not (gun_state == 0 or _gun_held_free()):
		return 2
	if _saw_blade_ready(par):
		if not saw_open:
			# a folding blade: flick the cutter open (as the game's own animation does) before you can cut
			if item_t >= FLICK_HOLD_S and _flicked(hh):
				saw_open = true
				saw_open_t = 0.0
				rit_prev = _item_ref(par)
				rit_stroke = 0.0
				hh.grip.trigger_haptic_pulse("haptic", 0.0, 0.7, 0.08, 0.0)
				var ap := _fx_play(_anim_stream("player use handsaw", "handsaw"), -4.0)
				if ap != null:
					get_tree().create_timer(0.7).timeout.connect(func():
						if is_instance_valid(ap):
							ap.stop()
							ap.queue_free())
				print("VRBoot: cutter flicked open")
		if saw_open and saw_open_t < 0.2:
			saw_open_t += delta
			saw_blade.rotation.y = lerpf(saw_rest, SAW_BLADE_OPEN, smoothstep(0.0, 0.12, saw_open_t))
		if not saw_open:
			rit_prev = _item_ref(par)                  # (the strokes are counted from the moment it is open)
			return 0
	var ws := world_scale
	var ref := _item_ref(par)
	var segbox := _gun_part_box(seg)
	if segbox.size.x < 0.0:
		return 2
	var tip := segbox.get_center()
	var ibox := _node_world_aabb(par, true)
	var near := ibox.size.x >= 0.0 and ibox.grow(SAW_NEAR_M * ws).intersects(segbox)
	var cut_ok := saw_open or saw_blade == null or not is_instance_valid(saw_blade)
	var mv := _saw_stick(hh, par, seg, delta, cut_ok and hh.grip_sq and (near or saw_eng > 0.0))
	rit_prev = ref
	var stuck := saw_eng >= 0.6
	var sawing := stuck and mv > 0.0008 * ws
	if near or stuck:
		poke_boxes.append(segbox)
	if sawing:
		rit_stroke += mv / ws
		rit_haptic_t -= delta
		if rit_haptic_t <= 0.0:
			rit_haptic_t = 0.05
			var spd := mv / maxf(delta, 0.0001) / ws
			hh.grip.trigger_haptic_pulse("haptic", 0.0, clampf(0.3 + spd * 0.6, 0.3, 0.75), 0.05, 0.0)    # the teeth bite
		saw_idle = 0.0
		if rit_snd == null or not is_instance_valid(rit_snd) or not rit_snd.playing:
			# only the sawing part of the game's clip, repeated: its end (the cut-through and the piece dropping) waits for the cut
			rit_snd = _fx_play(_anim_stream("player use handsaw", "handsaw"), -2.0, SAW_SND_LOOP_A)
		elif rit_snd.get_playback_position() >= SAW_SND_LOOP_B:
			rit_snd.seek(SAW_SND_LOOP_A)
	elif rit_snd != null and is_instance_valid(rit_snd):
		saw_idle += delta
		if saw_idle > 0.2 or not (near or stuck):
			rit_snd.stop()
			rit_snd.queue_free()
			rit_snd = null
	if rit_stroke > 0.01:
		_ring_show(tip + Vector3.UP * (0.10 * ws), clampf(rit_stroke / _saw_need(), 0.0, 1.0), sawing, 0.05)
	else:
		_ring_show(tip + Vector3.UP * (0.10 * ws), -1.0, near or stuck, 0.05)
	if rit_stroke < _saw_need():
		return 0
	var ii = _ii()
	var rm = ii.get("roundManager") if ii != null else null
	var sm := seg.get_node_or_null("segment manager")
	var mp := _in_mp_match()
	if (rm == null or sm == null) and not mp:
		return 2
	var piece := _fx_clone_gun_part(seg as Node3D) if _gun_held_free() else _fx_clone_visual(seg as Node3D)     # (made before the game fades its own piece out)
	for c in piece.get_children():
		if c is MeshInstance3D:
			var mi := c as MeshInstance3D
			for i in mi.mesh.get_surface_count():
				var m := mi.get_active_material(i)
				if m is StandardMaterial3D:
					var d: StandardMaterial3D = (m as StandardMaterial3D).duplicate()
					d.albedo_color.a = 1.0
					mi.set_surface_override_material(i, d)
	if mp:
		# (iteration 55) multiplayer: the host saws it off; meanwhile the game's piece's parent (which the game itself hides
		# and shows again when the barrel grows back) is hidden, so the gun you see is sawn off at once
		var real: Node = seg.get_meta("vrboot_src") if seg.has_meta("vrboot_src") else seg
		if real.get_parent() is Node3D:
			(real.get_parent() as Node3D).visible = false
	else:
		sm.call("HideSegment")
		rm.set("barrelSawedOff", true)
		rm.set("currentShotgunDamage", 2)
	var down := (_gun_xf().basis * Vector3(1.0, 0.0, 0.0)).normalized()
	_fx_fall(piece, down * 0.25 * ws + Vector3.UP * 0.3 * ws, Vector3(3.0, 1.0, 5.0), gun_main.global_position.y - 0.04, 1.8)
	hh.grip.trigger_haptic_pulse("haptic", 0.0, 0.9, 0.15, 0.0)
	_fx_play(_anim_stream("player use handsaw", "handsaw"), -2.0, SAW_SND_END)     # the cut-through and the piece dropping: now
	if not _titem_consume(par, "handsaw"):
		return 2
	_titem_end(false, "sawed")
	get_tree().create_timer(1.0).timeout.connect(_perm_back)
	print("VRBoot: barrel sawed off by hand")
	return 1
