# Items on the table: take, carry, drop, hold pose, dealer hand shape
# (Part of the Buckshot Roulette VR mod. Chain position 33: this file extends 32_doors.gd; see src/README.md.)
extends "32_doors.gd"

const INV_HOLD_K := 0.90                           # (iteration 37: 0.62, too small; 41: 0.80, still too small; 42: 0.90; at 1.0 it was too big) the inverter (and with it the hand shape that holds it) is shown this much smaller in the hand

const ITEM_GRAB_M := 0.12                          # a hand this close (real metres) to the item box, with the grip squeezed, takes an item out

const ITEM_MIN_CARRY_S := 0.6                      # an item cannot be let go of before the game has set up its slots

const ITEM_FIST_HOLE := Vector3(-0.018, 0.012, -0.055)   # where the closed fist is, from the controller's grip point (real metres, right hand; x mirrored for the left). (73) the centre of the loop the fingers of the "fist" shape make round an upright shaft: checked in pictures of that shape with a shaft along grip Y

const ITEM_BLEND_S := 0.18                         # an item glides into the fist in this time

const ITEM_HOLD_DEFAULT := [Vector3(0.5, 0.5, 0.5), Vector3(1, 0, 0), Vector3(0, 1, 0)]

# How each item sits in the fist: [where the hand holds it (fractions of the item's box), the item's own axis that points
# forward, the item's own axis that runs along the fist (up), optional: a shift in the grip's frame (real metres, right hand;
# x mirrored for the left)]. Box items and table items alike.
# (iteration 42, both checked in an offline picture of the fist with the game's models) The handsaw's handle now runs through
# the fist at a slant, like a real saw's (butt down and back, the blade out between thumb and forefinger, forward and about
# level, teeth down); it used to stick straight forward through the fingers. The medicine box is held by its back end (the
# fist clamps the last 2 cm: fingers on one flat side, palm on the other); the fist used to be in the middle of the box.
const ITEM_HOLD := {
	"beer": [Vector3(0.5, 0.40, 0.5), Vector3(1, 0, 0), Vector3(0, 1, 0)],
	"cigarettes": [Vector3(0.5, 0.5, 0.6), Vector3(1, 0, 0), Vector3(0, 0, -1)],
	"expired medicine": [Vector3(0.92, 0.5, 0.5), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0.006, 0.0, 0.0)],
	"burner phone": [Vector3(0.70, 0.75, 0.5), Vector3(0, 0, 1), Vector3(-1, 0, 0)],
	"handsaw": [Vector3(0.74, 0.5, 0.45), Vector3(-0.819, 0, -0.574), Vector3(-0.574, 0, 0.819)],
	"magnifying glass": [Vector3(0.5, 0.13, 0.5), Vector3(1, 0, 0), Vector3(0, 1, 0)],
	# (iteration 57) the multiplayer-only items: the remote like a TV remote (its back end in the fist, the buttons on top
	# pointing ahead); (58) the jammer by its outer edge (the right hand its right edge, the left hand its left edge; see
	# _item_hold_begin) like a tablet, screen up and readable, its four buttons in a row on the side nearer you
	"indicator remote": [Vector3(0.80, 0.35, 0.5), Vector3(-1, 0, 0), Vector3(0, 1, 0)],
	"jammer": [Vector3(0.95, 0.5, 0.40), Vector3(0, 0, -1), Vector3(0, 1, 0)],
	"handcuffs": [Vector3(0.5, 0.5, 0.5), Vector3(1, 0, 0), Vector3(0, 0, 1)],
	"adrenaline": [Vector3(0.55, 0.5, 0.5), Vector3(0, 0, 1), Vector3(1, 0, 0)],
	"inverter": [Vector3(0.5, 0.5, 0.5), Vector3(1, 0, 0), Vector3(0, 0, 1)],
	# (iteration 91) the bathroom's pill bottle and its cap, held like a can (the bottle's axis, model +Y, runs along the fist's up): the
	# middle of the bottle's body / the middle of the cap in the fist (see 42_pills.gd, the room's special models in 41)
	"pills": [Vector3(0.5, 0.40, 0.5), Vector3(1, 0, 0), Vector3(0, 1, 0)],
	"pill cap": [Vector3(0.5, 0.5, 0.5), Vector3(1, 0, 0), Vector3(0, 1, 0)]}

# (iteration 91) The game's pill bottle (the node "pill bottle main": three surfaces, body, cap, label), in its own model units: the bottle stands on
# y = 0 along +Y, the cap sits on top of the body. Its node is scaled 0.414 in the game, which is 0.0314 real metres a unit at the usual world size.
const PILL_KK := 0.414 / 13.2
const PILL_BB := AABB(Vector3(-1.3286, 0.0, -1.3286), Vector3(2.6571, 4.8774, 2.6571))
const PILL_CAP_BB := AABB(Vector3(-1.3286, 3.5574, -1.3286), Vector3(2.6571, 1.3200, 2.6571))
const PILL_BODY_R := 1.0191
const PILL_BODY_H := 3.5574
const PILL_CAP_R := 1.3286
const PILL_RB := Basis(Vector3(0.0, 0.0, -1.0), Vector3(0.0, 1.0, 0.0), Vector3(1.0, 0.0, 0.0))     # the same turn as a can in the fist (a (1,0,0), b (0,1,0))

# (iteration 78) The left hand holds an item as the mirror image of the right hand's hold. An item cannot be mirrored (its text and
# faces would read backwards), so it is turned over instead, about the middle of ONE of its own axes that the item is nearly the same on
# both sides of: "a" (its forward side, front to back), "b" (its up side, upside down) or "c" (its flat face: the other face then
# points outward; the way it was held before 78, which showed the back of the cigarette pack and the other side of the handcuffs).
# Each is the choice with the smallest mismatch to the true mirror image near the fist, measured on the game's models (tools/fit_grips):
# a box, can, syringe or lens is the same front to back, the handcuffs (two rings) are the same top to bottom. An item that is not here keeps
# "c" (the handsaw: it is only the same on both faces).
const ITEM_MIRROR := {"beer": "a", "cigarettes": "a", "expired medicine": "a", "magnifying glass": "a", "adrenaline": "a", "handcuffs": "b", "pills": "a", "pill cap": "a"}

# The reflection through the middle of the item's axis ITEM_MIRROR names (a basis in the item's own space; it flips that axis only).
func _item_mirror_s(iname: String) -> Basis:
	var spec: Array = ITEM_HOLD.get(iname, ITEM_HOLD_DEFAULT)
	var a: Vector3 = (spec[1] as Vector3).normalized()
	var b: Vector3 = (spec[2] as Vector3).normalized()
	var c: Vector3 = a.cross(b).normalized()
	a = b.cross(c).normalized()
	var ax := c
	var which := str(ITEM_MIRROR.get(iname, "c"))
	if which == "a":
		ax = a
	elif which == "b":
		ax = b
	return Basis(Vector3(1.0 - 2.0 * ax.x * ax.x, -2.0 * ax.x * ax.y, -2.0 * ax.x * ax.z),
		Vector3(-2.0 * ax.y * ax.x, 1.0 - 2.0 * ax.y * ax.y, -2.0 * ax.y * ax.z),
		Vector3(-2.0 * ax.z * ax.x, -2.0 * ax.z * ax.y, 1.0 - 2.0 * ax.z * ax.z))

# The left hand's hold from the right hand's: [the item's base turn, the point of the item the fist closes around]. rb is the right hand's
# turn (own axes -> the grip's axes), centre the middle of the item's box. The mirror image of the right hand's hold (x of the grip frame
# flipped) with the item turned over by ITEM_MIRROR; an item that is not in the table is left as it was (held with the right hand's turn).
func _item_left_hold(iname: String, rb: Basis, grasp: Vector3, centre: Vector3) -> Array:
	if not ITEM_MIRROR.has(iname):
		return [rb, grasp]
	var ms := _item_mirror_s(iname)
	return [Basis.from_scale(Vector3(-1.0, 1.0, 1.0)) * rb * ms, centre + ms * (grasp - centre)]

# (iteration 74) The grip fitted to each item: [the item's box in the single-player game (real metres), hand shape,
# shift from ITEM_FIST_HOLE (grip frame, right hand, x mirrored for the left)].
# Made offline by tools/fit_grips (a rig replica of the hand, the item's model and a search for the shape and shift that wrap
# the item with the fingers and palm and put nothing through it); pictures in docs/grips.
# (iteration 75) ONE grip per item for every mode: the multiplayer items (0.63 to 0.87 of the single-player size) used to get a
# second, smaller grip; now they are held at the single-player size (_item_grip_pick's third number; pause menu "Grip size match")
# so the same grip, and the grip tuner's saved changes (40_grip_tuner.gd), fit them too.
const ITEM_GRIP := {
	"beer": [Vector3(0.18, 0.1015, 0.099), "g_beer", Vector3(-0.065, 0.015, 0.066)],
	"cigarettes": [Vector3(0.1524, 0.0885, 0.0478), "g_cigarettes", Vector3(0.012, -0.004, 0.039)],
	"expired medicine": [Vector3(0.194, 0.131, 0.03), "g_medicine", Vector3(-0.005, 0.019, 0.08)],
	"handcuffs": [Vector3(0.262, 0.187, 0.041), "g_cuffs", Vector3(-0.008, 0.025, 0.018)],
	"magnifying glass": [Vector3(0.27, 0.121, 0.021), "fist", Vector3(0.004, -0.007, 0.018)],
	"adrenaline": [Vector3(0.255, 0.072, 0.0506), "fist", Vector3(0.005, 0.008, -0.018)],
	"handsaw": [Vector3(0.283, 0.076, 0.03), "fist", Vector3(0.013, -0.023, 0.08)],
	# (iteration 96) the inverter and the phone are held with your own hand (grip room rows) at their single-player size (the volumes the mod had learnt in single player: 0.00102594 and 0.000263356 m3); the plain fist until a grip is made
	"inverter": [Vector3(0.197, 0.046, 0.11321), "fist", Vector3.ZERO],
	"burner phone": [Vector3(0.14, 0.025, 0.07525), "fist", Vector3.ZERO]}

# The grip of an item: [hand shape, shift, size factor]. The factor takes the item to its single-player size (cube root of the
# box volumes; 1 when it already is, or within 3 %). [] = no fitted grip for it.
# (iteration 87) The factor is no longer held between 0.8 and 2.2: the hand grows and shrinks with the world size (and a far row's items are
# bigger on the table), so an item lifted at a size far from the one the grips were made for needs a factor far from 1; with the old
# limits it stayed too big in the hand ("the hand does not scale down to the item") and now only a broken box (ITEM_K_MIN/MAX) is held back.
const ITEM_K_MIN := 0.04
const ITEM_K_MAX := 25.0
func _item_grip_pick(iname: String, dims: Vector3) -> Array:
	var g: Array = ITEM_GRIP.get(iname, [])
	if g.is_empty():
		return []
	var ref: Vector3 = g[0]
	var vol := dims.x * dims.y * dims.z
	var f := 1.0 if vol <= 0.0 else pow((ref.x * ref.y * ref.z) / vol, 1.0 / 3.0)
	if absf(f - 1.0) < 0.03:
		f = 1.0
	return [g[1], g[2], clampf(f, ITEM_K_MIN, ITEM_K_MAX)]

# (iteration 85) Items with no fitted grip (inverter, jammer, burner phone ...) have no single-player reference size in the table above: the
# mod learns it. Every time one is held in the single-player game its volume is remembered (and saved); in a match the item is brought to
# that size (the same cube root rule as `_item_grip_pick`, 1 within 3 %). Nothing is known until it was held once in single player.
func _sp_dims_note(iname: String, dims: Vector3) -> void:
	var vol := dims.x * dims.y * dims.z
	if vol <= 0.0 or not _in_main_scene() or ITEM_GRIP.has(iname):
		return
	var old := float(sp_item_vol.get(iname, 0.0))
	if absf(old - vol) > old * 0.02:
		sp_item_vol[iname] = vol
		_save_settings()

func _sp_dims_factor(iname: String, dims: Vector3) -> float:
	var vol := dims.x * dims.y * dims.z
	var ref := float(sp_item_vol.get(iname, 0.0))
	if ref <= 0.0 or vol <= 0.0 or _in_main_scene():
		return 1.0
	var f := clampf(pow(ref / vol, 1.0 / 3.0), ITEM_K_MIN, ITEM_K_MAX)
	return 1.0 if absf(f - 1.0) < 0.03 else f

# (iteration 91) A copy of the pill bottle's mesh that shows only some of its surfaces (0 body, 1 cap, 2 label): the others are swapped for a
# material that draws nothing. The meshes are the game's own; the cap and the bottle are two copies of one mesh.
func _pill_part(mesh: Mesh, mats: Array, shown: Array) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var nothing := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = "shader_type spatial;\nvoid fragment() {\n\tdiscard;\n}\n"
	nothing.shader = sh
	for i in mesh.get_surface_count():
		if shown.has(i):
			if i < mats.size() and mats[i] != null:
				mi.set_surface_override_material(i, mats[i])
		else:
			mi.set_surface_override_material(i, nothing)
	return mi

# The tuner's rotation (degrees about the grip's x, y, z; right hand) as a basis; the left hand gets its mirror image.
func _tune_basis(rot_deg: Vector3, left: bool) -> Basis:
	var b := Basis(Vector3.RIGHT, deg_to_rad(rot_deg.x)) * Basis(Vector3.UP, deg_to_rad(rot_deg.y)) * Basis(Vector3.BACK, deg_to_rad(rot_deg.z))
	if left:
		var m := Basis.from_scale(Vector3(-1.0, 1.0, 1.0))
		b = m * b * m
	return b

# (iteration 33/34) the dealer's own hand shapes for the inverter and the burner phone (his `dealer hand left_inverter` and
# `dealer hand right_phone` meshes, borrowed at run time). Numbers worked out from the game's scene: where the palm is on that
# mesh, how the controller's axes lie on it (mesh: fingers -X, palm -Y, thumb on the Z side), and where the item sits against
# the palm. "base" is the side the mesh is a hand of; the other side gets the mirror image of everything.
const DH_INV_UNIT := 4.41773                       # the hand mesh's units per inverter unit

const DH_INV_P := Vector3(-0.264994, -0.8735, 1.848805)   # the palm's middle (hand mesh space) = the controller's grip point

const DH_INV_T := Vector3(0.0, 0.0, 1.0)           # the thumb axis of that mesh (the mirror plane's normal)

const DH_INV_GT := Basis(Vector3(0.0, 0.0, 1.0), Vector3(-1.0, 0.0, 0.0), Vector3(0.0, -1.0, 0.0))   # hand mesh axes -> grip axes (left hand: fingers -Z, thumb up, palm to +X)

const DH_INV_RB := Basis(Vector3(-0.616867, 0.739176, -0.27036), Vector3(0.707702, 0.370591, -0.601515), Vector3(-0.344433, -0.562389, -0.751721))   # inverter axes -> grip axes (left hand)

const DH_INV_GRASP := Vector3(-0.9513, -0.638816, 0.234716)   # the inverter's point that lies in the palm (slid along so that the dial is clear of the hand)

const DH_PH_UNIT := 1.0                            # the phone hand mesh's units per phone unit

const DH_PH_P := Vector3(-0.019474, 0.395918, -0.615603)

const DH_PH_T := Vector3(0.002784, 0.231544, 0.97282)

const DH_PH_GT := Basis(Vector3(0.12772, 0.002784, 0.991806), Vector3(0.964775, 0.231544, -0.124889), Vector3(-0.229995, 0.97282, 0.026887))   # (right hand: fingers -Z, thumb up, palm to -X)

const DH_PH_RB := Basis(Vector3(-0.275139, -0.370197, 0.887273), Vector3(-0.843785, 0.535312, -0.038305), Vector3(-0.460787, -0.759207, -0.459652))

const DH_PH_GRASP := Vector3(-0.244961, -0.540075, 0.188353)

const DH_RM_UNIT := 1.435                          # (iteration 59) remote units are this much bigger than phone units (0.068 against 0.0474 m in the hand): same hand size
const DH_RM_GRASP := Vector3(0.30, -0.35, 0.16)     # the remote's point in the palm: as the phone's (1.5 cm under its back, 1.1 cm across), 2 cm back from its middle so the buttons lie in front of the thumb
const DH_JM_M := Basis(Vector3(0, 0, -1), Vector3(0, 1, 0), Vector3(1, 0, 0))   # (iteration 67) jammer axes -> phone axes
const DH_JM_UNIT := 1.72                           # jammer units (0.0816 m in the hand at 1.2x) per phone unit (0.0474 m)
const DH_JM_GRASP := Vector3(-0.55, -0.35, -0.07)  # the palm 1.5 cm under its back, at its outer side edge (held like a tablet by its edge)
# (iteration 71) the jammer held like a tablet by its outer edge (right hand: its +x edge, left hand: its -x edge), hand shape
# "tab": the four fingers flat behind it, the thumb over the edge on its top (+y, the screen and buttons). Grip frame, real
# metres, right hand (x mirrored for the left), measured on the "tab" shape (73: the new hand; fingers flat and together, the
# thumb bent over): the edge lies just in front of the knuckles, its back 6 mm over the plane the finger pads make; the jammer
# reaches along the fingers (JM_TAB_F), its top faces the thumb (JM_TAB_N, the normal of that plane). The thumb tip lies 2 cm
# in from the edge, 1.8 cm over the back.
const JM_TAB_HOLE := Vector3(-0.0027, 0.005, -0.058)
const JM_TAB_F := Vector3(0.0754, -0.0337, -0.9966)
const JM_TAB_N := Vector3(-0.761, 0.6439, -0.0793)
const DH_PH_C := -0.0425                           # the phone's middle plane along its width (z): the mirror for the other hand

const PHONE_HOLD_K := 0.8                          # the phone shrinks to this much of its table size in the hand (the dealer's phone is small next to his hand)

var item_down := {}                 # hand side -> grip was squeezed last frame

var item_name := ""                 # the item in the hand

var item_grasp := Vector3.ZERO      # the point of it (own space) that the fist closes around

var item_rb := Basis.IDENTITY       # its own axes -> the grip's axes

var dealer_names_logged := false

var item_shift := Vector3.ZERO      # (iteration 42) the item's extra shift in the grip frame (ITEM_HOLD's 4th entry)

var item_from := Transform3D.IDENTITY   # where it was when taken (it glides from there into the fist)

# (iteration 86) Some items have a second grip for a state they get in the hand: the hand saw with its blade opened. The grip room has
# an entry for each ("handsaw~open", 41); the game switches when the state changes and blends from the old grip to the new one.
const ITEM_VAR_BLEND_S := 0.20
var item_var := ""                  # the state the grip in item_tune is for ("" = the plain grip)
var item_var_old := {}              # the grip before the last switch (the blend starts from it)
var item_var_t0 := -1.0             # when that switch happened (t_alive); < 0: none going on

var gr_variant_for := ""            # (iteration 97) the grip room's own hold of a state ("burner phone~open"): the item and the state it is held in
var gr_variant_on := ""

func _item_variant(iname: String) -> String:
	if gr_variant_on != "" and iname == gr_variant_for:
		return gr_variant_on                             # the room holds the item in the state of the entry being edited
	if iname == "handsaw" and saw_open:
		return "open"
	if iname == "burner phone" and (phone_state == 1 or phone_state == 2):
		return "open"                                    # (iteration 97) the flip part is open (waiting for the ear, then the screen animation): its own grip
	return ""

# Called every frame while an item is held: a new state takes its grip (and its finger shape).
func _item_var_tick(hh: Hand) -> void:
	var v := _item_variant(item_name)
	if v == item_var:
		return
	item_var_old = item_tune
	item_var = v
	item_var_t0 = t_alive
	item_tune = _grip_tune_for(item_name, hh.side, v)
	_tuned_variant_switch()
	print("VRBoot: item '", item_name, "' state ", v if v != "" else "plain", ": its grip ", "changed" if not item_tune.is_empty() else "is the plain one")

func _item_nodes() -> Array:
	if interaction == null or not is_instance_valid(interaction) or not _in_main_scene():
		return []
	var im = interaction.get("itemManager")
	if not (im is Node) or not is_instance_valid(im):
		return []
	var br = im.get("interaction_intake")
	if not (br is Node) or not is_instance_valid(br):
		return []
	return [im, br]

func _update_items(delta: float) -> void:
	if pause_open:
		return
	_fx_update(delta)
	var nodes := _item_nodes()
	if nodes.is_empty():
		if adr_tp_on:
			_adr_tp_end("left the game")
		if item_hand != null:
			_item_end("left the game")
		if rit != "":
			_rit_abort("left the game")
		grab_items_ok = false
		return
	var im: Node = nodes[0]
	var intake: Node = nodes[1]
	item_im = im
	_steal_update(im, delta)
	if rit != "":
		grab_items_ok = false
		_rit_tick(delta)
		return
	if item_hand != null:
		grab_items_ok = false
		if item_br != null or item_handoff:
			_titem_carry(im, delta)
		else:
			_item_carry(im, delta)
		return
	var ws := world_scale
	var tavail := mode == "table" and not walk_to_table and not size_active and (gun_state == 0 or _gun_held_free()) and pill_state == 0 \
		and not _items_locked() and not bool(im.get("moving")) and not cuffed
	grab_items_ok = tavail
	var avail := mode == "table" and not walk_to_table and not size_active and (gun_state == 0 or _gun_held_free()) and _allowed(intake) \
		and not _alias_locked("briefcase intake") and int(im.get("numberOfOccupiedGrids")) < 8 and not cuffed
	var box := _branch_world_box(intake, false)
	for h in [left_hand, right_hand]:
		var hh: Hand = h
		var sq: bool = hh.grip_sq
		var edge: bool = sq and not bool(item_down.get(hh.side, false))
		item_down[hh.side] = sq
		if tavail and hh.was_active and not hh.holding and _titem_try_take(hh, im, edge):
			return
		if not avail or not hh.was_active or box.size.x < 0.0 or hh.holding:
			continue
		var reach := hh.grip.global_transform * (Vector3(0.0, 0.0, -0.05) * ws)
		var d := _point_box_dist(reach, box)
		if d <= ITEM_GRAB_M * 2.5 * ws:
			_pk_flat(box)                              # frame it: an item can be taken here
		if edge and d <= ITEM_GRAB_M * ws:
			_item_take(hh, im, intake)
			return

func _item_take(hh: Hand, im: Node, intake: Node) -> void:
	var before = im.get("activeItem")
	interaction.set("activeInteractionBranch", intake)
	interaction.call("MainInteractionEvent")
	var it = im.get("activeItem")
	if not (it is Node3D) or not is_instance_valid(it) or it == before or not bool(im.get("moving")):
		print("VRBoot: item box - the game did not hand out an item this time")
		return
	im.set("moving", false)                        # the game's glide towards its own "hand" stops: this hand carries it
	item_hand = hh
	item_node = it
	item_t = 0.0
	item_slot = -1
	item_home = (it as Node3D).transform
	var nm := ""
	if it.get_child_count() > 1:
		nm = str(it.get_child(1).get("itemName"))
	_item_hold_begin(it, nm)
	hh.holding = true
	hh.grip.trigger_haptic_pulse("haptic", 0.0, 0.6, 0.1, 0.0)
	print("VRBoot: took an item out of the box with the ", hh.side, " hand")

func _item_carry(im: Node, delta: float) -> void:
	var hh := item_hand
	var it := item_node
	if it == null or not is_instance_valid(it) or not it.is_inside_tree() or hh == null or not hh.was_active:
		_item_end("lost it")
		return
	if bool(im.get("moving")):
		_item_end("the game moves it now")           # a slot was clicked with the laser
		return
	item_t += delta
	_item_hold_apply(hh, it)
	var slot := _item_nearest_slot(im, it.global_position)
	if slot != item_slot:
		item_slot = slot
		hh.grip.trigger_haptic_pulse("haptic", 0.0, 0.25, 0.04, 0.0)
	if slot >= 0:
		var sb := _item_slot_box(im, slot)
		if sb.size.x >= 0.0:
			_pk_flat(sb)                               # the frame shows where it would go
	if item_t >= ITEM_MIN_CARRY_S and not hh.grip_sq and slot >= 0:
		_item_drop(im, slot)

# The free slot nearest to a point (-1 = none).
func _item_nearest_slot(im: Node, p: Vector3) -> int:
	var grids = im.get("gridParentArray")
	var occ = im.get("gridOccupiedArray")
	var off = im.get("activeItem_offset_pos")
	var par = im.get("itemSpawnParent")
	if not (grids is Array) or not (occ is Array) or not (par is Node3D) or not (off is Vector3):
		return -1
	var best := -1
	var best_d := INF
	for i in grids.size():
		if i < occ.size() and bool(occ[i]):
			continue
		var g = grids[i]
		if not (g is Node3D) or not is_instance_valid(g):
			continue
		var d := ((par as Node3D).global_transform * ((g as Node3D).transform.origin + (off as Vector3))).distance_to(p)
		if d < best_d:
			best_d = d
			best = i
	return best

func _item_slot_box(im: Node, i: int) -> AABB:
	var out := AABB()
	out.size = Vector3(-1.0, -1.0, -1.0)
	var grids = im.get("gridParentArray")
	if not (grids is Array) or i < 0 or i >= grids.size():
		return out
	var g = grids[i]
	if not (g is Node3D) or not is_instance_valid(g) or (g as Node3D).get_child_count() < 2:
		return out
	var cs = (g as Node3D).get_child(1).get_child(0) if (g as Node3D).get_child(1).get_child_count() > 0 else null
	if not (cs is CollisionShape3D) or (cs as CollisionShape3D).shape == null:
		return out
	var dm := (cs as CollisionShape3D).shape.get_debug_mesh()
	if dm == null:
		return out
	return (cs as CollisionShape3D).global_transform * dm.get_aabb()

func _item_drop(im: Node, slot: int) -> void:
	var hh := item_hand
	im.set("moving", false)
	im.call("PlaceDownItem", slot)
	if hh != null:
		hh.grip.trigger_haptic_pulse("haptic", 0.0, 0.5, 0.08, 0.0)
	print("VRBoot: item put into slot ", slot)
	_item_end("placed")


# ================================================================ iteration 22
# ---- boxes and held items -------------------------------------------------------------------------------------------

# The item's own box (in the item node's local space).
func _item_local_aabb(par: Node3D) -> AABB:
	var out := AABB()
	out.size = Vector3(-1.0, -1.0, -1.0)
	var inv := par.global_transform.affine_inverse()
	var meshes: Array = []
	if par is MeshInstance3D:
		meshes.append(par)
	_collect_meshes(par, meshes)
	var first := true
	for o in meshes:
		var mi: MeshInstance3D = o
		if mi.mesh == null or not mi.visible:
			continue
		var bb: AABB = (inv * mi.global_transform) * mi.mesh.get_aabb()
		if first:
			out = bb
			first = false
		else:
			out = out.merge(bb)
	return out

# The item goes into the hand: the point of the item that a hand holds (ITEM_HOLD) lands in the closed fist, with the item's
# handle along the fist (the grip's Y axis) and its long side forward.
func _item_hold_begin(par: Node3D, iname: String) -> void:
	if not dealer_names_logged and cur_scene != null:
		# (iteration 42) once per run: which hand shapes the game has for the dealer (some could be borrowed for more items)
		dealer_names_logged = true
		var found: Array = []
		for o in cur_scene.find_children("dealer hand*", "MeshInstance3D", true, false):
			found.append(str((o as Node).name))
		print("VRBoot: the game's dealer hand shapes: ", found)
	item_name = iname
	item_from = par.global_transform
	item_scale = par.global_transform.basis.get_scale()
	var slot_s := item_scale.x                    # (iteration 87) the size it had where it lay (the log shows it, see the hold detail line)
	var size_f := 1.0
	var bb := _item_local_aabb(par)
	if bb.size.x < 0.0:
		bb = AABB(Vector3(-0.5, -0.5, -0.5), Vector3.ONE)
	item_loc = bb
	var spec: Array = ITEM_HOLD.get(iname, ITEM_HOLD_DEFAULT)
	var fr: Vector3 = spec[0]
	item_grasp = bb.position + bb.size * fr
	item_shift = spec[3] if spec.size() > 3 else Vector3.ZERO
	item_fist = str(spec[4]) if spec.size() > 4 else "fist"
	var gp := _item_grip_pick(iname, bb.size * item_scale / world_scale)
	item_var = _item_variant(iname)
	item_var_old = {}
	item_var_t0 = -1.0
	item_tune = _grip_tune_for(iname, item_hand.side if item_hand != null else "right", item_var)   # (75) the grip tuner's saved changes for this item (same in every mode); (77) the left hand's own grip if it has one
	if not gp.is_empty():
		item_fist = str(gp[0])                   # (iteration 74) the hand shape and the shift fitted to this item
		item_shift = gp[1]
		if grip_size_match:
			size_f = float(gp[2])
			item_scale *= size_f                 # (iteration 75) a multiplayer item is held at the single-player size
	else:
		var dims0 := bb.size * item_scale / world_scale
		_sp_dims_note(iname, dims0)               # (iteration 85) single player: learn the size
		if grip_size_match:
			size_f = _sp_dims_factor(iname, dims0)
			item_scale *= size_f                 # a match: bring it to the size learnt in single player
	var a: Vector3 = (spec[1] as Vector3).normalized()
	var b: Vector3 = (spec[2] as Vector3).normalized()
	dealer_sp = _dealer_spec(iname, item_hand.side) if item_hand != null else {}
	# (iteration 93) in a multiplayer match the inverter, the phone and the remote are held with your own hand's shape (the tuned grip), not the dealer's hand;
	# (96) in every mode: `dealer_hand_items` is off, so the grip made in the grip room is the one used (the old dealer-hand hold is only kept for its tests)
	inv_dealer = dealer_hand_items and not dealer_sp.is_empty() and not _in_mp_scene() and _ensure_dealer_pose(item_hand, iname)
	dealer_key = ("dealer_" + iname) if inv_dealer else ""
	if not inv_dealer:
		dealer_sp = {}
	if inv_dealer and iname == "burner phone":
		item_scale *= PHONE_HOLD_K
	if inv_dealer and iname == "inverter":
		item_scale *= INV_HOLD_K                  # (iteration 37) the hand shape grows with the item: a smaller inverter, a smaller hand
	if iname == "inverter" and item_hand != null and not inv_dealer:
		# the dial is on one flat side of the inverter: that side has to face the other hand (the right hand holds it with the
		# item's +y toward the left, the left hand the other way round)
		var dl := par.get_node_or_null("inverter dial") as MeshInstance3D
		if dl != null and dl.mesh != null:
			var dc: Vector3 = par.global_transform.affine_inverse() * (dl.global_transform * dl.mesh.get_aabb().get_center())
			if (signf(dc.y - bb.get_center().y) > 0.0) == (item_hand.side == "left"):
				b = -b
			# (iteration 32) the fist holds the end of the long side that is farthest from the dial, the rest points forward
			var far_hi := dc.x < bb.get_center().x
			fr.x = 0.88 if far_hi else 0.12
			item_grasp = bb.position + bb.size * fr
			if far_hi:
				a = -a
				b = -b
	if iname == "jammer" and item_hand != null and item_hand.side == "left":
		fr.x = 1.0 - fr.x                        # (iteration 58) each hand holds the jammer by its own outer edge
		item_grasp = bb.position + bb.size * fr
	if iname == "burner phone" and item_hand != null and item_hand.side == "left":
		a = -a                                   # (iteration 33) the mirror image: the screen faces the palm side of this hand too
	var c: Vector3 = a.cross(b).normalized()
	a = b.cross(c).normalized()
	var local_b := Basis(a, b, c)
	var grip_b := Basis(Vector3(0.0, 0.0, -1.0), Vector3(0.0, 1.0, 0.0), Vector3(1.0, 0.0, 0.0))
	item_rb = grip_b * local_b.transposed()
	if item_hand != null and item_hand.side == "left" and not inv_dealer:
		# (iteration 78) the mirror of the right hand's hold, the same face of the item outward (see ITEM_MIRROR)
		var lh := _item_left_hold(iname, item_rb, item_grasp, bb.get_center())
		item_rb = lh[0]
		item_grasp = lh[1]
	if inv_dealer:
		item_rb = dealer_sp["rb"]
		item_grasp = dealer_sp["grasp"]
	tab_hand = null
	if iname == "jammer" and item_hand != null and not inv_dealer:
		_jm_tab_hold(bb, item_hand.side == "left")
		tab_hand = item_hand
		item_fist = "tab"                                # (iteration 87) the shape the jammer grip is tuned from (GRIP_BASE "tab")
	var up := par.get_parent() as Node3D
	item_floor_y = (up.global_transform * item_home.origin).y if up != null else par.global_position.y
	_tuned_hand_apply()                                  # (iteration 75) fingers changed in the grip tuner: the hand shape for them
	print("VRBoot: item '", iname, "' in the hand: ", (bb.size * item_scale / world_scale).snapped(Vector3.ONE * 0.001), " m")
	# (iteration 86) one line to compare a box take with a table take (grips that do not match what comes out of the box): where from, the raw box and scale, the grip in use
	print("VRBoot: hold detail: '", iname, "' from ", "the table" if item_br != null else "the box or elsewhere", ", hand ", item_hand.side if item_hand != null else "?", ", raw box ", bb.size.snapped(Vector3.ONE * 0.001), " at ", bb.position.snapped(Vector3.ONE * 0.001), ", scale ", item_scale.snapped(Vector3.ONE * 0.001), " (it lay at ", snappedf(slot_s, 0.001), ", size factor ", snappedf(size_f, 0.001), ", world ", snappedf(world_scale, 0.01), "), grip saved ", not item_tune.is_empty(), ", shape '", item_fist, "', mesh nodes ", par.find_children("*", "MeshInstance3D", true, false).size())

# (iteration 71) the jammer like a tablet by its edge (see JM_TAB_*): its edge in the hand, reaching along the fingers
func _jm_tab_hold(bb: AABB, left: bool) -> void:
	var f := JM_TAB_F.normalized()
	var n := JM_TAB_N.normalized()
	var hole := JM_TAB_HOLE
	if left:
		f.x = -f.x
		n.x = -n.x
	n = (n - f * n.dot(f)).normalized()
	var ix := -f if not left else f                # the item's x runs from the held edge into the jammer along the fingers
	item_rb = Basis(ix, n, ix.cross(n))
	var c := bb.get_center()
	item_grasp = Vector3(bb.position.x if left else bb.end.x, bb.position.y, c.z)   # the held edge, on its back
	item_shift = hole - ITEM_FIST_HOLE                  # (_item_hold_xf mirrors x for the left hand)

# (iteration 97) The whole palm: a grip can turn and shift the hand AND the item it holds together, about the fist point (the tune's "arot" and "apos";
# the shotgun had them since 83, now every item has). [turn, shift] in the grip frame (real metres; the left hand gets the mirror image), [] = none.
func _whole_hand_local(t: Dictionary, left: bool) -> Array:
	if t.is_empty():
		return []
	var ap: Vector3 = t.get("apos", Vector3.ZERO)
	var ar: Vector3 = t.get("arot", Vector3.ZERO)
	if ap.length() < 0.00005 and ar.length() < 0.05:
		return []
	var a := _tune_basis(ar, false)
	var sh := ITEM_FIST_HOLE + ap - a * ITEM_FIST_HOLE
	if left:
		sh.x = -sh.x
	return [_tune_basis(ar, left), sh]

# The same as a transform of the world (a hold place of the item goes through it), and the hand's for this frame (the visual, see _update_hand_poses).
func _whole_hand_world(hh: Hand, wl: Array) -> Transform3D:
	if wl.is_empty():
		return Transform3D.IDENTITY
	var hx := hh.grip.global_transform
	var gb := hx.basis.orthonormalized()
	var b := gb * (wl[0] as Basis) * gb.inverse()
	return Transform3D(b, hx.origin - b * hx.origin + gb * ((wl[1] as Vector3) * world_scale))

func _item_hold_xf(hh: Hand) -> Transform3D:
	var hx := hh.grip.global_transform
	var gb := hx.basis.orthonormalized()
	var hole := Vector3.ZERO if inv_dealer else ITEM_FIST_HOLE + item_shift
	var tk := 1.0
	var tb := Basis.IDENTITY
	if not item_tune.is_empty() and not inv_dealer:
		hole += item_tune.get("pos", Vector3.ZERO) as Vector3          # (iteration 75) the grip tuner's changes
		tk = float(item_tune.get("scale", 1.0))
		tb = _tune_basis(item_tune.get("rot", Vector3.ZERO) as Vector3, hh.side == "left")
	if hh.side == "left":
		hole.x = -hole.x
	var bs := gb * tb * item_rb * Basis.from_scale(item_scale * tk)
	var out := Transform3D(bs, hx.origin + gb * (hole * world_scale) - bs * item_grasp)
	if not inv_dealer and item_name != "shotgun":                       # (the shotgun has its own whole turn, _gun_tune_pose)
		var wl := _whole_hand_local(item_tune, hh.side == "left")      # (97) the whole palm turn: the item goes with the hand
		if not wl.is_empty():
			out = _whole_hand_world(hh, wl) * out
	return out

# (iteration 91) The pill bottle ("pills") or its cap ("pill cap") in a hand: [the turn from the model to the grip frame, the point of the model
# that lies in the fist]. The same for the game (42_pills.gd) and the grip room (41), so a grip made in the room fits.
func _pill_spec_hold(key: String, side: String) -> Array:
	var spec: Array = ITEM_HOLD[key]
	var bb: AABB = PILL_BB if key == "pills" else PILL_CAP_BB
	var grasp := bb.position + bb.size * (spec[0] as Vector3)
	if side == "left":
		return _item_left_hold(key, PILL_RB, grasp, bb.get_center())
	return [PILL_RB, grasp]

# Where the bottle (or the cap) stands in the hand hh: the fist point, the grip tuner's saved changes (the left hand's own grip, else the right's
# mirrored), the same size in every world size (as the table's own items are held). The maths of _item_hold_xf.
func _pill_hold_xf(hh: Hand, key: String) -> Transform3D:
	var hk := _pill_spec_hold(key, hh.side)
	var t := _grip_tune_for(key, hh.side)
	var hx := hh.grip.global_transform
	var gb := hx.basis.orthonormalized()
	var hole := ITEM_FIST_HOLE
	var tk := 1.0
	var tb := Basis.IDENTITY
	if not t.is_empty():
		hole += t.get("pos", Vector3.ZERO) as Vector3
		tk = float(t.get("scale", 1.0))
		tb = _tune_basis(t.get("rot", Vector3.ZERO) as Vector3, hh.side == "left")
	if hh.side == "left":
		hole.x = -hole.x
	var bs := gb * tb * (hk[0] as Basis) * Basis.from_scale(Vector3.ONE * (world_scale * PILL_KK * tk))
	var out := Transform3D(bs, hx.origin + gb * (hole * world_scale) - bs * (hk[1] as Vector3))
	var wl := _whole_hand_local(t, hh.side == "left")                  # (97) the whole palm turn, as for every item
	if not wl.is_empty():
		hand_whole[hh.side] = wl
		out = _whole_hand_world(hh, wl) * out
	return out

func _item_hold_apply(hh: Hand, par: Node3D) -> void:
	_item_var_tick(hh)
	if not inv_dealer and item_name != "shotgun":
		var wl := _whole_hand_local(item_tune, hh.side == "left")
		if not wl.is_empty():
			hand_whole[hh.side] = wl                      # (97) the hand turns with the item (taken by _update_hand_poses next frame)
	var tgt := _item_hold_xf(hh)
	if item_var_t0 >= 0.0:
		var vk := clampf((t_alive - item_var_t0) / ITEM_VAR_BLEND_S, 0.0, 1.0)
		if vk >= 1.0:
			item_var_t0 = -1.0
		else:
			var keep := item_tune
			item_tune = item_var_old
			var oxf := _item_hold_xf(hh)                   # the old grip, following the hand
			item_tune = keep
			tgt = oxf.interpolate_with(tgt, vk * vk * (3.0 - 2.0 * vk))
	var u := clampf(item_t / ITEM_BLEND_S, 0.0, 1.0)
	u = u * u * (3.0 - 2.0 * u)
	par.global_transform = tgt if u >= 1.0 else item_from.interpolate_with(tgt, u)
	if inv_dealer:
		_dealer_follow(hh)

func _dealer_spec(iname: String, side: String) -> Dictionary:
	var sp := {}
	match iname:
		"inverter":
			sp = {"node": "dealer hand left_inverter", "base": "left", "unit": DH_INV_UNIT, "p": DH_INV_P, "t": DH_INV_T, "gt": DH_INV_GT,
				"rb": DH_INV_RB, "grasp": DH_INV_GRASP, "axis": 0, "c": 0.0}
		"burner phone":
			sp = {"node": "dealer hand right_phone", "base": "right", "unit": DH_PH_UNIT, "p": DH_PH_P, "t": DH_PH_T, "gt": DH_PH_GT,
				"rb": DH_PH_RB, "grasp": DH_PH_GRASP, "axis": 2, "c": DH_PH_C}
		# (iteration 71) the jammer is no longer in the dealer's phone hand (67): see JM_TAB_* (held like a tablet by its edge)
		"indicator remote":
			# (iteration 59) the remote is laid out like the closed phone (long along x with its front / the phone's hinge at -x,
			# buttons / keypad on +y, width along z), so the dealer's phone hand holds it the same way, at the same hand size
			sp = {"node": "dealer hand right_phone", "base": "right", "unit": DH_RM_UNIT, "p": DH_PH_P, "t": DH_PH_T, "gt": DH_PH_GT,
				"rb": DH_PH_RB, "grasp": DH_RM_GRASP, "axis": 2, "c": 0.0}
		_:
			return {}
	sp["mirror"] = side != str(sp["base"])
	if bool(sp["mirror"]):
		var sx := Basis.from_scale(Vector3(-1.0, 1.0, 1.0))
		var ax: int = sp["axis"]
		var sv := Vector3.ONE
		sv[ax] = -1.0
		var gt: Basis = sp["gt"]
		var rb: Basis = sp["rb"]
		sp["gt"] = sx * gt * _refl(sp["t"])
		sp["rb"] = sx * rb * Basis.from_scale(sv)
		var g: Vector3 = sp["grasp"]
		g[ax] = 2.0 * float(sp["c"]) - g[ax]
		sp["grasp"] = g
	return sp

# The dealer's hand shape for an item: borrowed from the game's scene (nothing is copied), put on this hand as one more shape.
func _ensure_dealer_pose(hh: Hand, iname: String) -> bool:
	var key := "dealer_" + iname
	if hh.poses.has(key):
		return true
	if cur_scene == null:
		return false
	var sp := _dealer_spec(iname, hh.side)
	if sp.is_empty():
		return false
	var src := cur_scene.find_child(str(sp["node"]), true, false) as MeshInstance3D
	if src == null or src.mesh == null or src.mesh.get_surface_count() == 0:
		return false
	var mesh: Mesh = src.mesh
	var mi := MeshInstance3D.new()
	mi.name = "VRBoot_" + key + "_" + hh.side
	mi.mesh = mesh
	if bool(sp["mirror"]):
		var n: Vector3 = (sp["t"] as Vector3).normalized()
		var p: Vector3 = sp["p"]
		mi.transform = Transform3D(_refl(n), 2.0 * p.dot(n) * n)
	var mat := _make_hand_material(mesh.surface_get_material(0))
	for i in mesh.get_surface_count():
		mi.set_surface_override_material(i, mat)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	hh.visual.add_child(mi)
	hh.poses[key] = mi
	print("VRBoot: the dealer's hand for the ", iname, " is the ", hh.side, " hand's shape for it")
	return true

func _dealer_follow(hh: Hand) -> void:
	if dealer_sp.is_empty():
		return
	var hx := hh.grip.global_transform
	var gb := hx.basis.orthonormalized()
	var k := item_scale.x / float(dealer_sp["unit"])
	var gtb: Basis = dealer_sp["gt"]
	var pp: Vector3 = dealer_sp["p"]
	var bs := gb * gtb * Basis.from_scale(Vector3.ONE * k)
	hh.visual.global_transform = Transform3D(bs, hx.origin - bs * pp)

func _item_ref(par: Node3D) -> Vector3:
	return par.global_transform * item_loc.get_center()


# ---- who gets the squeeze: the nearest thing (the shotgun's own click box is huge, so it is measured to its axis) ------------

# The table item nearest to a point: [node, distance (world units), box]; node null = none.
func _titem_pick(im: Node, reach: Vector3) -> Array:
	var arr = im.get("items_dynamicInteractionArray")
	var best: Node = null
	var best_d := INF
	var best_box := AABB()
	if arr is Array:
		for e in arr:
			if not is_instance_valid(e) or not (e is Node) or not _allowed(e) or str(e.get("itemName")) == "":
				continue
			if not ((e as Node).get_parent() is Node3D) or ((e as Node).get_parent() as Node3D).get_child_count() < 2:
				continue
			if steal_on and not (((e as Node).get_parent() as Node3D).get_child(0).get("isDealerItem") == true):
				continue                               # (while stealing only the dealer's items can be taken)
			var bx := _branch_world_box(e, true)
			if bx.size.x < 0.0:
				continue
			var d := _point_box_dist(reach, bx)
			if d < best_d:
				best_d = d
				best = e
				best_box = _titem_frame(e, bx)
	return [best, best_d, best_box, _titem_quad(best, best_box) if best != null else {}]

# (iteration 36) The frame drawn round the handsaw and the magnifying glass was far too big (it is the game's whole click box):
# it is cut down to the item's own mesh box (a bit of margin), or scaled down when that is not known.
func _titem_frame(e: Node, bx: AABB) -> AABB:
	var nm := str(e.get("itemName"))
	if nm != "handsaw" and nm != "magnifying glass" and nm != "magnifier":   # (multiplayer: "magnifier")
		return bx
	var par := e.get_parent() as Node3D
	var ws := world_scale
	var small := AABB()
	var ok := false
	if par != null:
		var lb := _item_local_aabb(par)
		if lb.size.x > 0.0:
			var xf := par.global_transform
			var first := true
			for ix in 2:
				for iy in 2:
					for iz in 2:
						var cp: Vector3 = xf * (lb.position + Vector3(lb.size.x * ix, lb.size.y * iy, lb.size.z * iz))
						if first:
							small = AABB(cp, Vector3.ZERO)
							first = false
						else:
							small = small.expand(cp)
			small = small.grow(0.012 * ws)
			var cut := bx.intersection(small)
			if cut.size.x > 0.0 and cut.size.y > 0.0 and cut.size.z > 0.0 and cut.get_volume() < bx.get_volume() * 0.8:
				return cut
	var c := bx.get_center()
	var s := bx.size * 0.55
	return AABB(c - s * 0.5, s)


# (iteration 42) The frame of the handsaw and the magnifying glass: the outline of the thing itself, turned the way it lies on
# the table (see _add_bracket_quad). {} = draw the plain frame.
func _titem_quad(e: Node, bx: AABB) -> Dictionary:
	var nm := str(e.get("itemName"))
	if nm != "handsaw" and nm != "magnifying glass" and nm != "magnifier":   # (multiplayer: "magnifier")
		return {}
	var par := e.get_parent() as Node3D
	if par == null:
		return {}
	var lb := _item_local_aabb(par)
	if lb.size.x <= 0.0:
		return {}
	var xf := par.global_transform
	var pts: Array = []
	for i in 8:
		pts.append(xf * lb.get_endpoint(i))
	var best := {}
	var best_area := INF
	for k in 3:
		var d: Vector3 = xf.basis[k]
		d.y = 0.0
		if d.length() < 0.3 * xf.basis[k].length():
			continue                                   # (this side of the thing stands upright)
		d = d.normalized()
		var o := Vector3(-d.z, 0.0, d.x)
		var a0 := INF
		var a1 := -INF
		var b0 := INF
		var b1 := -INF
		for p in pts:
			var pv: Vector3 = p
			a0 = minf(a0, pv.dot(d))
			a1 = maxf(a1, pv.dot(d))
			b0 = minf(b0, pv.dot(o))
			b1 = maxf(b1, pv.dot(o))
		var area := (a1 - a0) * (b1 - b0)
		if area < best_area:
			best_area = area
			var r := d
			var b := o
			var hw := (a1 - a0) * 0.5
			var hh := (b1 - b0) * 0.5
			var mid := d * ((a0 + a1) * 0.5) + o * ((b0 + b1) * 0.5)
			if hh > hw:
				r = o
				b = -d
				var tmp := hw
				hw = hh
				hh = tmp
			best = {"r": r, "b": b, "hw": hw, "hh": hh, "c": mid}
	if best.is_empty():
		return {}
	var fy := bx.position.y
	var ts := _table_surface_y()
	if not is_nan(ts) and bx.end.y >= ts - 0.02 * BRACKET_UNIT:
		fy = maxf(fy, ts)
	var c: Vector3 = best["c"]
	c.y = fy + 0.012 * BRACKET_UNIT
	best["c"] = c
	return best


# ---- things that fall: the used-up item, glass shards, the shell, the cut-off piece -------------------------------------------

func _item_end(why: String) -> void:
	if item_handoff:
		_titem_end(false, why)          # (iteration 32) the handcuffs are gone to the dealer: the "being taken" flag must not stay on
		return
	if item_br != null:
		_titem_end(true, why)
		return
	if item_hand != null:
		item_hand.holding = false
	item_hand = null
	item_node = null
	item_slot = -1
	print("VRBoot: item carrying ended (", why, ")")
