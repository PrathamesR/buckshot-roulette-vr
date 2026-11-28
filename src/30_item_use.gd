# Using items: tick dispatcher helpers and the beer
# (Part of the Buckshot Roulette VR mod. Chain position 30: this file extends 29_medicine.gd; see src/README.md.)
extends "29_medicine.gd"

const BEER_MOUTH_M := 0.12                         # the can's opening this close (real metres) to your mouth...

const BEER_TILT := 0.8                             # ...and tilted this far (cosine to straight up) = drinking

const BEER_DRINK_S := 1.8                          # drink this long to finish it

# (iteration 91) The can has to be OPENED first: the other hand pinches the pull tab and lifts it (the tab swings up about its hinge as the hand rises;
# lifted far enough it pops over, the lid under it goes, and the can can be drunk). Let go early and it settles back. The tab is the can's own
# "beer can_tab" and the lid its own "beer can_lid" (the game's first-person drinking animation does the same two things to its own copy).
const BEER_TAB_GRAB_M := 0.06                      # the other hand's reach point this close (real metres) to the tab's pull end: a squeeze pinches it
const BEER_TAB_LIFT_M := 0.035                     # the tab is all the way up after the hand has risen this far (real metres, along the can)
const BEER_TAB_POP := 0.8                          # ...and it pops over (stays up, the can is open) from this much of that
const BEER_TAB_OPEN_RAD := 1.51327                 # how far up it swings (the game's own animation turns it by this)
const BEER_TAB_GRIP := Vector3(-0.22, 0.0, 0.0)    # where the fingers take it: near the pull end (the tab's own space; the hinge is its origin)
const BEER_HINT_EVERY_S := 4.0                     # the "open the tab first" note comes back this often while the shut can is at your mouth
const BEER_HINT_FIRST_S := 6.0                          # (iteration 92) ...and it is up this long after a shut can was taken, wherever the can is

# ---- using the items by hand ---------------------------------------------------------------------------------------------
# Returns 1 = used up, 0 = still carrying, 2 = this cannot be done by hand right now (the old "let go in the zone" instead).
func _rit_item_tick(iname: String, hh: Hand, par: Node3D, br: Node, delta: float) -> int:
	match iname:
		"beer":
			return _rit_beer_tick(hh, par, delta)
		"magnifying glass":
			return _rit_mag_tick(hh, par, delta)
		"handsaw":
			return _rit_saw_tick(hh, par, delta)
		"cigarettes":
			return _rit_cig_tick(hh, par, delta)
		"inverter":
			return _rit_inv_tick(hh, par, delta)
		"expired medicine":
			return _rit_med_tick(hh, par, delta)
		"burner phone":
			return _rit_phone_tick(hh, par, delta)
		"adrenaline":
			return _rit_adr_tick(hh, par, delta)
	return 2

func _rit_beer_tick(hh: Hand, par: Node3D, delta: float) -> int:
	var ws := world_scale
	var ref := _item_ref(par)
	var top := par.global_transform * (item_loc.position + Vector3(item_loc.size.x * 0.5, item_loc.size.y, item_loc.size.z * 0.5))
	var axis := (par.global_transform.basis * Vector3(0.0, 1.0, 0.0)).normalized()
	var mouth := xr_cam.global_position - xr_cam.global_transform.basis.y.normalized() * (0.06 * ws)
	var near := top.distance_to(mouth) <= BEER_MOUTH_M * ws
	if not _beer_tab_tick(hh, par, delta):
		# (iteration 91) still shut: only the tab can be worked; the mouth just says what to do
		rit_drink = 0.0
		_ring_show(mouth, -1.0, false, 0.06)
		# (iteration 92) the note stands in front of your eyes (at the mouth it was inside the can) and stays up for the first seconds after the can
		# was taken and whenever it is near your face; a buzz comes with it every BEER_HINT_EVERY_S
		var near_face := top.distance_to(mouth) <= BEER_MOUTH_M * ws * 3.0
		if (item_t < BEER_HINT_FIRST_S or near_face) and _tut_new("beer_tab"):      # (iteration 93) a tutorial word like the others: only while the tutorial messages are on
			_hint_front("OPEN THE PULL TAB FIRST\nPINCH IT WITH YOUR OTHER HAND AND LIFT", 0.9)
			beer_tab_hint_t -= delta
			if beer_tab_hint_t <= 0.0:
				beer_tab_hint_t = BEER_HINT_EVERY_S
				hh.grip.trigger_haptic_pulse("haptic", 0.0, 0.3, 0.08, 0.0)
		return 0
	_tut_done("beer_tab")                                # (iteration 93) the can is open: the word has done its job
	var ok := near and axis.dot(Vector3.UP) < BEER_TILT
	if ok:
		rit_drink += delta
		rit_haptic_t -= delta
		if rit_haptic_t <= 0.0:
			rit_haptic_t = 0.32
			hh.grip.trigger_haptic_pulse("haptic", 0.0, 0.2, 0.06, 0.0)
	else:
		rit_drink = maxf(rit_drink - delta * 0.6, 0.0)
	if rit_drink > 0.05:
		_ring_show(mouth, clampf(rit_drink / BEER_DRINK_S, 0.0, 1.0), ok, 0.06)    # the ring fills while you drink
	else:
		_ring_show(mouth, -1.0, near, 0.06)
	if rit_drink < BEER_DRINK_S:
		return 0
	if _in_mp_match():
		# (iteration 51) multiplayer: the game's own use request; (iteration 54) then rack the gun on the table by hand, as in single
		# player - the shell the host took out flies out when you do (_beer_eject in 39)
		var r := _mpi_used(hh, par, "beer", true, "drunk")
		if r == 1:
			rit = "beer_rack"
			rit_t = 0.0
			rit_pull = 0.0
			rit_pulled = false
			rit_final = false
			print("VRBoot: beer drunk - now the shotgun has to be racked")
		return r
	var ii = _ii()
	var rm = ii.get("roundManager") if ii != null else null
	if rm == null:
		return 2
	var seq = rm.get("shellSpawner").get("sequenceArray")
	if not (seq is Array) or seq.is_empty():
		return 2
	rit_final = seq.size() == 1
	var pd = rm.get("playerData")
	if pd != null:
		pd.set("stat_beerDrank", int(pd.get("stat_beerDrank")) + 330)
	if not _titem_consume(par, "beer"):
		return 2
	hh.grip.trigger_haptic_pulse("haptic", 0.0, 0.5, 0.15, 0.0)
	# (iteration 106) the clip of that animation (its first key, "player use.ogg") has no "beer" in its name: the old word matched nothing,
	# so drinking the beer was silent
	_fx_play(_anim_stream("player use beer", "player use"))
	_titem_end(false, "drunk")
	rit = "beer_rack"
	rit_t = 0.0
	rit_pull = 0.0
	rit_pulled = false
	print("VRBoot: beer drunk - now the shotgun has to be racked")
	return 1

func _beer_tab_node(par: Node3D) -> MeshInstance3D:
	return par.get_node_or_null("beer can_tab") as MeshInstance3D if par != null and is_instance_valid(par) else null

# Puts the tab up by k (0 = as the can came, 1 = all the way up).
func _beer_tab_set(tab: MeshInstance3D, k: float) -> void:
	var rest: Transform3D = tab.get_meta("vrb_rest")
	tab.transform = Transform3D(rest.basis * Basis(Vector3(0.0, 0.0, 1.0), -BEER_TAB_OPEN_RAD * k), rest.origin)

# A short click and hiss of the can opening (made here: the game has no sound of its own for just the tab).
func _beer_pop_stream() -> AudioStream:
	if beer_pop_snd != null:
		return beer_pop_snd
	var rate := 22050
	var n := int(rate * 0.55)
	var data := PackedByteArray()
	data.resize(n * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 91
	var prev := 0.0
	for i in n:
		var t := float(i) / float(rate)
		var click := sin(TAU * 1400.0 * t) * exp(-t * 220.0) * 0.8
		var nz := rng.randf_range(-1.0, 1.0)
		var hiss := (nz - prev) * 0.5
		prev = nz
		var env := minf(t / 0.02, 1.0) * exp(-t * 5.0) * 0.5
		var v := clampf((click + hiss * env) * 0.7, -1.0, 1.0)
		data.encode_s16(i * 2, int(v * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.stereo = false
	w.data = data
	beer_pop_snd = w
	return w

# The pull tab of the can in your hand. Returns true when the can is open (or has no tab: then it is drunk as it always was).
func _beer_tab_tick(hh: Hand, par: Node3D, delta: float) -> bool:
	var tab := _beer_tab_node(par)
	if tab == null or par.has_meta("vrb_beer_open"):
		return true
	if not tab.has_meta("vrb_rest"):
		tab.set_meta("vrb_rest", tab.transform)
	if beer_tab_par != par:
		beer_tab_par = par
		beer_tab_state = 0
		beer_tab_k = 0.0
		beer_tab_down = false
		beer_tab_hint_t = 0.0
	var ws := world_scale
	var h2: Hand = right_hand if hh == left_hand else left_hand
	var sq: bool = h2.grip_sq or h2.trigger_down
	var edge: bool = sq and not beer_tab_down
	beer_tab_down = sq
	var inv := par.global_transform.affine_inverse()
	var reach := h2.grip.global_transform * (Vector3(0.0, 0.0, -0.05) * ws)
	if beer_tab_state == 0:
		var rest: Transform3D = tab.get_meta("vrb_rest")
		var gp := par.global_transform * (rest * BEER_TAB_GRIP)
		if h2.was_active and not h2.holding and not size_active:
			var d := reach.distance_to(gp)
			if d <= BEER_TAB_GRAB_M * ws * 1.8:
				var bx := _node_world_aabb(tab, true)
				if bx.size.x >= 0.0:
					poke_boxes.append(bx)                  # frame it: it can be taken
			if edge and d <= BEER_TAB_GRAB_M * ws:
				beer_tab_state = 1
				rit_hand2 = h2
				h2.holding = true
				beer_tab_start = inv * reach
				beer_tab_rel = tab.global_transform.affine_inverse() * h2.visual.global_transform   # (iteration 93) the hand is fixed to the tab from here
				# (iteration 107) ...with the tips of the thumb and the index finger on it: the point between them (the pinch shape's, as for the
				# inverter's lever) is put on the tab's grip point, the hand keeps the way it was turned; it glides there from where it was
				beer_tab_rel0 = beer_tab_rel
				var pk := INV_PINCH_AT
				if h2.side != "right":
					pk.x = -pk.x
				beer_tab_rel.origin = BEER_TAB_GRIP - beer_tab_rel.basis * pk
				beer_tab_g = 0.0
				h2.grip.trigger_haptic_pulse("haptic", 0.0, 0.4, 0.06, 0.0)
				print("VRBoot: the ", h2.side, " hand pinched the beer can's pull tab")
		beer_tab_k = move_toward(beer_tab_k, 0.0, delta * 5.0)        # (let go half way: it settles back)
	else:
		if not h2.was_active or not sq or rit_hand2 != h2:
			if rit_hand2 == h2:
				h2.holding = false
				rit_hand2 = null
			beer_tab_state = 0
			print("VRBoot: the beer can's pull tab let go of at ", snappedf(beer_tab_k, 0.01))
		else:
			var loc := inv * reach
			var sc := par.global_transform.basis.get_scale().y
			beer_tab_k = clampf((loc.y - beer_tab_start.y) * sc / ws / BEER_TAB_LIFT_M, 0.0, 1.0)
			if beer_tab_k >= BEER_TAB_POP:
				beer_tab_k = 1.0
				_beer_tab_set(tab, 1.0)
				par.set_meta("vrb_beer_open", true)
				var lid := par.get_node_or_null("beer can_lid") as Node3D
				if lid != null:
					lid.visible = false
				h2.holding = false
				rit_hand2 = null
				beer_tab_state = 0
				h2.grip.trigger_haptic_pulse("haptic", 0.0, 0.7, 0.1, 0.0)
				hh.grip.trigger_haptic_pulse("haptic", 0.0, 0.5, 0.1, 0.0)
				_fx_play(_beer_pop_stream(), -8.0)
				print("VRBoot: the beer can is open")
				return true
	_beer_tab_set(tab, beer_tab_k)
	if beer_tab_state == 1 and rit_hand2 != null and is_instance_valid(rit_hand2.visual):
		# (iteration 93) the pinching hand goes where the tab goes (it turns up with it): the fingers stay on the tab. The controller still
		# decides how far it opens (its lift); only what you see is attached.
		var trel := beer_tab_rel
		if beer_tab_g < 1.0:
			beer_tab_g = minf(beer_tab_g + delta / 0.12, 1.0)
			trel = beer_tab_rel0.interpolate_with(beer_tab_rel, smoothstep(0.0, 1.0, beer_tab_g))
		rit_hand2.visual.global_transform = tab.global_transform * trel
	return false

# Whatever was half done with the tab is undone when the can is let go of (an open can stays open: that is kept on the can).
func _beer_tab_reset() -> void:
	if beer_tab_par != null and is_instance_valid(beer_tab_par) and not beer_tab_par.has_meta("vrb_beer_open"):
		var tab := _beer_tab_node(beer_tab_par)
		if tab != null and tab.has_meta("vrb_rest"):
			_beer_tab_set(tab, 0.0)
	beer_tab_par = null
	beer_tab_state = 0
	beer_tab_k = 0.0
	beer_tab_down = false

# The shell leaves the gun: the game's own bookkeeping (BeerEjection_player counts it, takes it out of the sequence and out of
# what the dealer knows) without its animation (it starts from where the lifted gun would be); the shell itself flies from the
# open breech of the gun on the table.
func _beer_eject() -> void:
	if cur_scene == null:
		return
	var holder := cur_scene.find_child("shell parent_ejecting player side", true, false)
	var em: Node = holder.get_node_or_null("shell eject manager") if holder != null else null
	if em == null:
		return
	var sp = em.get("shellSpawner")
	var seq = sp.get("sequenceArray") if sp != null else null
	if not (seq is Array) or seq.is_empty():
		return
	var state := str(seq[0])
	var port := gun_main.global_position + Vector3.UP * 0.4 if gun_main != null else Vector3.ZERO
	var ex := cur_scene.find_child("shell examine", true, false)
	if ex != null:
		var sh = ex.get("shellParent")
		if sh is Node3D:
			port = _gun_stand_in(sh as Node3D).global_position
	em.call("BeerEjection_player")
	var an = em.get("animator")
	if an is AnimationPlayer:
		(an as AnimationPlayer).stop()
	var mesh = em.get("mesh")
	if mesh is Node3D:
		(mesh as Node3D).visible = false
	if not (mesh is MeshInstance3D) or (mesh as MeshInstance3D).mesh == null:
		return
	var c := MeshInstance3D.new()
	c.mesh = (mesh as MeshInstance3D).mesh
	var nsurf := c.mesh.get_surface_count()
	if nsurf > 0:
		c.set_surface_override_material(0, em.get("mat_brass"))
	if nsurf > 1:
		c.set_surface_override_material(1, em.get("mat_live") if state == "live" else em.get("mat_blank"))
	fx_root.add_child(c)
	c.global_transform = Transform3D(Basis.from_euler(Vector3(-1.5708, -0.741067, 0.0)), port)
	var right := (_gun_xf().basis * Vector3(1.0, 0.0, 0.0)).normalized()
	_fx_shell_throw(c, right, 1.5, gun_main.global_position.y - 0.04)          # (iteration 91) always lands on the table
	print("VRBoot: shell ejected by hand (", state, ")")
