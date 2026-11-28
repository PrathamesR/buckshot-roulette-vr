# Shared state: the constants and variables that more than one module uses
# (Part of the Buckshot Roulette VR mod. Chain position 00: this file extends Node; see src/README.md.)
extends Node

const Hand = preload("hand.gd")   # one controller (see hand.gd)

const HOME_POS := Vector3(-13.59, 7.323, 0.024)   # the game's "home" camera socket

const HOME_YAW := -1.5707963                       # looking along +X, towards the dealer

# The size gesture's readout counts from these references ("SIZE 100 %" and "HEIGHT +0 CM" = the old defaults).
const REF_SCALE_BIG := 6.6

const REF_SEAT_Y_BIG := 0.62

const REF_SCALE_SMALL := 0.9

const REF_SEAT_Y_SMALL := 0.64

# The real defaults (iteration 13): size 50 % and height +15 cm in that readout.
const DEFAULT_SCALE_BIG := 13.2                    # game units per real metre: table, lobby, restroom (= 6.6 / 0.5)

const DEFAULT_SEAT_BIG := Vector3(0.0, 2.6, 1.37)  # where the head sits relative to the game camera (units): 0.62 + 0.15 m * 13.2

const DEFAULT_SCALE_SMALL := 1.8                   # car intro and menu (= 0.9 / 0.5)

const DEFAULT_SEAT_SMALL := Vector3(0.0, 0.91, 0.12)   # 0.64 + 0.15 m * 1.8

const SIZE_STEP := 0.05                            # pause menu: one press of the size buttons changes the readout by this much (5 %)

const HELP_SIZE := Vector2(11.0, 8.0)

const HELP_PX := Vector2i(1100, 800)

# Look of our own screens: only what the game itself uses (its menu font, black, white, and the green-yellow of its option values)
const UI_FONT_PATH := "res://fonts/fake receipt.otf"

const UI_BLACK := Color(0.0, 0.0, 0.0)

const UI_WHITE := Color(1.0, 1.0, 1.0)

const UI_LIME := Color(0.776471, 0.87451, 0.380392)

const RAY_MAX_UNITS := 3000.0                      # how far the pointer can reach (the lobby door is ~80 away)

const STICK_ON := 0.6

const STICK_OFF := 0.3

const NO_HIT := Vector2(-1.0, -1.0)

const FINGER_ALIASES := ["signature machine button", "release form on table"]   # the waiver and the name machine's keys: touched with a fingertip (the laser works too)

const LASER_ALIASES := ["double yes", "double no"]   # at the table only these still need the pointer

const PRESS_ALIASES := ["double yes", "double no"]   # (iteration 43) ...and they are pressed with a fingertip too (no trigger needed)

const POKE_PAD_M := 0.02                           # how far off a button still counts as touching it

const GUN_MODEL_GRIP := Vector3(0.01, -2.86, -0.217) # the point of the narrow neck of the stock (behind the trigger guard) that your hand closes around (model units; barrel +Y, up +Z, right +X)

const GUN_CAL_MAX := 0.08                         # ...and how far it may go from the standard place

const ITEM_CARRY := Vector3(0.0, -0.02, -0.09)     # where a carried item sits in the controller's grip frame (real metres)

const ITEM_FOLLOW_RATE := 16.0                     # how quickly a carried item catches up with the hand (per second)

const TITEM_MIN_S := 0.3                           # it cannot be used or put back before it has been held this long

const TITEM_HINTS := {"head": "BRING IT TO YOUR FACE", "gun": "HOLD IT TO THE SHOTGUN", "dealer": "HOLD IT OUT TO THE DEALER", "rit": ""}

const PP_WV_FALLBACK_S := 40.0                     # a waiver nobody picks up for this long can be touched with a fingertip again

const MAG_DWELL_S := 0.5                           # (old) the glass held at the shotgun this long: it breaks and shows the shell

const PHONE_ANIM_B := 6.1                          # ...and the screen is done at 6.1 s

const FLICK_W := 7.5                               # a wrist flick: the hand turns at least this fast (rad/s)

const FLICK_HOLD_S := 0.5                          # an item has to be held this long before a flick counts

const TUT_LONG_K := 0.68                            # (iteration 35) size of the long two-line tutorial words (1 = the other hints)

const PUMP_GRAB_M := 0.07                          # a hand this close (real metres) to the shotgun's pump can take it

const PUMP_PULL_OK := 0.85                         # pulled this far = racked

const GUN_HOLD_TS := 0.02                          # game speed while it waits for you to put the shotgun down

const GUN_PUT_DELAY_S := 0.5                      # after the bang the gun stays in your hand this long (recoil, flash)...

const GUN_PUT_S := 0.6                            # ...then glides this long into the game's own gun, which finishes the job (eject, put on the table)

# The pause menu is drawn by us into its own little 2D viewport and shown on a quad. Like the hands, it
# is passed backwards through the game's colour grading so it appears in the colours it was drawn in.
const PAUSE_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D tex : filter_linear;
uniform float tone = 0.9;
uniform float retro = 0.0;
uniform vec3 bcs = vec3(1.49, 0.8, 0.26);
uniform float aces_on = 1.0;
vec3 srgb_to_lin(vec3 c) {
	return mix(c / 12.92, pow((c + vec3(0.055)) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}
vec3 inv_tonemap(vec3 y) {
	if (aces_on < 0.5) {
		return y;
	}
	vec3 yw = clamp(y, vec3(0.0), vec3(0.97)) * 0.78107;
	vec3 qa = vec3(1.0) - yw * 0.983729;
	vec3 qb = vec3(0.0245786) - yw * 0.432951;
	vec3 qc = vec3(0.000090537) + yw * 0.238081;
	vec3 a = (-qb + sqrt(qb * qb + 4.0 * qa * qc)) / (2.0 * qa);
	return a / 1.8;
}
void fragment() {
	// With the retro colours on, the last step rounds every colour down to a level, so a white that comes out
	// a hair under 1.0 would turn light grey: whites are pushed clearly past 1.0, the other colours are exact.
	vec3 t = texture(tex, UV).rgb * mix(tone, 1.0, retro);
	vec3 m = vec3((t.r + t.g + t.b) / 3.0);
	vec3 c2 = m + (t - m) / max(bcs.z, 0.05);
	vec3 c1 = vec3(0.5) + (c2 - vec3(0.5)) / max(bcs.y, 0.05);
	vec3 p = clamp(c1 / max(bcs.x, 0.05), 0.0, 1.0);
	ALBEDO = inv_tonemap(srgb_to_lin(p));
	if (retro > 0.5 && min(t.r, min(t.g, t.b)) > 0.97) {
		ALBEDO = vec3(3.0);
	}
}
"""

var origin: XROrigin3D

var xr_cam: XRCamera3D
var xr_vp: SubViewport              # the viewport the headset is drawn from (vr_boot.gd makes it; the grip tuner room gives it a world of its own)

var fx_root: Node3D

var left_hand: Hand

var right_hand: Hand

var active_hand: Hand

var dot: MeshInstance3D

var panel_mat: ShaderMaterial

var world_scale := DEFAULT_SCALE_SMALL   # current values; swapped when the regime changes

var seat := DEFAULT_SEAT_SMALL           # x = right, y = up, z = back; game units

var regime_big := false           # true inside the building (table, lobby, restroom)

var scale_big := DEFAULT_SCALE_BIG

var seat_big := DEFAULT_SEAT_BIG

var scale_small := DEFAULT_SCALE_SMALL

var seat_small := DEFAULT_SEAT_SMALL

var panel_visible := true

var monitor_view := true           # setting: the PC monitor shows a copy of your view

var retro_look := true             # setting: the game's 7-level colour rounding is on in the headset

var ui_vp: SubViewport             # a copy of the game's 2D window (no monitor picture in it): the floating panel reads this

var blocker_alpha_raw := 0.0       # opacity of the game's black fade rectangle alone (no logos, no wall fade)

var retro_levels := Vector3.ZERO   # levels per colour the game uses in this scene (zero: none)

var retro_t := 0.0

var t_alive := 0.0

var needs_recenter := true

var recenter_at := 1.5
var recenter_keep_yaw := false     # (iteration 90) the pending re-seat keeps your facing (only your place is put right): after a size change from the pause menu

var glide := true

var prev_cam_pos := Vector3.ZERO

var blackout: MeshInstance3D

var blackout_mat: StandardMaterial3D

var blackout_alpha := 0.0

var mode := ""                    # "table" or "follow"

var anchor_pos := HOME_POS

var anchor_yaw := HOME_YAW

var game_cam: Camera3D

var cur_scene: Node

var interaction: Node             # the game's InteractionManager (null in menus)

var mouse_ray: Node               # the game's MouseRaycast

# --- walking, brackets, scene scans (iteration 4)
var stick_walk := true

var comfort_vignette := true

var hint_dim := false              # faint pulsing [ ] on everything you could click (off: only when pointed at)

var walk_off := Vector3.ZERO      # how far you have walked away from where the game put you

var walk_allowed := false

var walk_idle_t := 99.0           # seconds since your last stick input

var walk_to_table := false        # the game is at the table; you are still on your way there

var walk_to_table_t := 0.0

var hold_for_dealer := false      # you clicked the back-room door: the game's walk no longer carries you

var hold_t := 0.0

var beacon: MeshInstance3D

var beacon_mat: StandardMaterial3D

var assisted := false             # the pointer is currently snapped to a small click target

var turn_dir := 0

var anchor_speed := 0.0           # units/s the game is moving the anchor (scripted walks)

var vignette: MeshInstance3D

var vignette_mat: ShaderMaterial

var bracket: MeshInstance3D

var bracket_im: ImmediateMesh

var shape_cache := {}             # branch instance id -> [[CollisionShape3D, AABB], ...]

var hint_nodes: Array = []        # every "interaction branch" in the main scene

var postfx_nodes: Array = []      # the game's screen-copy post effects (hidden in VR)


var poke_in := {}                  # "side|branch id" -> fingertip is inside it right now

var poke_cool := {}                # branch id -> time it may be pressed again

var btn_state := {}                # "side|cap id" -> 0 free, 1 being pushed, 2 clicked (held down), 3 ignored (came from the side)

var btn_prev := {}                 # "side|cap id" -> how deep the fingertip was last frame (fraction of the travel)

var btn_driven := {}               # cap id -> the cap node we moved down with a finger

var btn_held := {}                 # cap id -> time a finger last held it

var poke_boxes: Array = []         # boxes of pressable things a fingertip is close to (brackets)

var gun_state := 0                  # 0 on the table, 1 in your hand (aiming), 2 fired (the game plays the shot), 3 handed back, 4 put it down!, 5 set down
var gun_banged := false             # the shot went off (gun state 2); (iteration 92) here because _gun_pose (17) needs it
var gun_keep := false               # (iteration 33; moved here in 93) the turn goes on after this shot: the gun stays in your hand
var gun_rack_early := false         # (iteration 93) the pump was racked while the game still finished its shot (the gun kept): no rack is needed once it is back

var item_hand: Hand = null          # the hand carrying an item out of the box
var item_fist := "fist"              # (iteration 74) the hand shape that holds the item in item_hand (ITEM_HOLD's 5th entry); (75) "tuned": the shape made at run time from the grip tuner's finger values
var item_tune := {}                  # (iteration 75) the grip tuner's values for the item in the hand (40_grip_tuner.gd: "adj", "pos", "rot", "scale"); {} = none
const HAND_DEFAULT_MM := Vector3(54.0, -24.0, -93.0)   # (iteration 135) the user's calibration in the hand room (Sat 2026-11-28; before: (-6, -4, -53) from iteration 112); the start value and what Reset gives
const HAND_DEFAULT_TILT_DEG := Vector3(-3.0, 21.0, 18.0)   # (iteration 135) ... and its tilt (pitch, yaw, roll; the baked hand was tilted against the grip frame)
const HAND_OFF_MAX_MM := 200                # (iteration 93) the largest hand correction (mm) that is read from the settings file
const HAND_BASE_BACK_MM := 20.0              # (iteration 95) the baked hand's fist centre lies about 20 mm in front of its grip point; every hand is moved back by this, so the centre of the hand sits on the controller's grip point (OpenXR: the centre of the closed fist)
var hand_off := HAND_DEFAULT_MM                # (iteration 93) where your hand sits against the controller, in mm (right hand's grip frame; the left is mirrored): x sideways (+ toward the thumb side), y up, z forward (+ away from you)
const TRIGGER_ON := 0.7
const TRIGGER_OFF := 0.35
var trigger_anim := false                   # (iteration 93) pulling the trigger on an item also plays the game's own animation for taking it (off: the trigger is only another way to squeeze the grip)
var paper_tone := 0.85                      # (iteration 93) how bright the god letter ends up ON SCREEN (after the game's grading), 0.3 .. 1.0 (pause menu, LOOK)
var paper_gmats: Array = []                 # (iteration 93) the letter copy's graded materials (the grading uniforms are kept up to date, see _update_hand_grade)
var hand_cfg_on := false                    # (iteration 93) the hand room is running (inside the pause)
var hand_cfg_step := 0                      # -1 waiting for / holding the arms-out pose, 2 the result is shown (94: the one-hand steps 0 and 1 are gone)
var hand_cfg_t := 0.0
var hand_cfg_prev := Vector3.ZERO           # the offset before the room (B / Y puts it back)
var hand_cfg_room: Node3D = null    # (iteration 93) the plain "room" of the hand set-up (its own world for the headset, lights and two glowing balls)
var hand_cfg_world: World3D = null
var hand_cfg_prev_world: World3D = null   # the headset viewport's world before the room
var hand_cfg_hidden: Array = []     # what the room hid (fx_root nodes), shown again when it ends
var hand_cfg_ghosts: Array = []     # (iteration 108) the glowing hands of the room (left, right)
var hand_cfg_vsum := Vector3.ZERO  # (108) the sum of the readings while the controllers are held still (mm)
var hand_cfg_res := Vector3.ZERO   # (108) the result shown (mm)
var hand_cfg_ctrls: Array = []      # (iteration 109) the stylised controllers drawn at the real tracked pose (left, right)
var hand_cfg_lines: Array = []      # ...and the thin line from each controller's grip point to its glowing hand's mark
var hand_cfg_balls: Array = []      # its two balls (left, right): lime while that hand is out to the side
var hand_cfg_span := 0.0            # the arm span (between the two controllers, real metres) read in the arms-out pose
var hand_cfg_est_mm := 0.0          # the forward correction worked out from it
var hand_cfg_fake := {}                     # (tests) side -> {"by": bool}: B / Y pressed
var hand_cfg_sum := 0.0                    # (94) the spans read while the pose is held (their mean is the arm span)
var hand_cfg_n := 0
var hand_cfg_done_t := 0.0                 # (94) seconds the result has been shown
var hand_off_raw := {}                      # (iteration 93) per side: the controller's own tracked transform, and what was written
var hand_off_out := {}
var grip_size_match := true          # (iteration 75) every mode holds an item at its single-player size (the multiplayer table items are smaller)
var sp_item_vol := {}              # (iteration 85) item name -> its volume (m^3) as held in single player, learnt each time and saved: the multiplayer item is brought to it
var grip_room_open := false          # (iteration 76) the grip tuner room is open (41_grip_room.gd): its own world, nothing of the game runs
var gr_dirty := false                # (76) the room's hand, handles and item are rebuilt next frame
var room_joint := ""                 # (76) the bone whose bend / side / twist the joint panel shows (a handle was picked)
var gr_msg := ""                     # (76) why the pause menu's "Grip tuner room" button could not open it (shown for gr_msg_t seconds)
var gr_msg_t := 0.0

var item_node: Node3D = null        # the item (the game's own node)

var item_t := 0.0

var item_slot := -1                 # the free slot the item would go into now

var item_br: Node = null            # the table item's InteractionBranch while a hand carries it (null: it comes out of the box)

var item_home := Transform3D.IDENTITY   # where that item lay on the table

var item_loc := AABB()              # its box (in its own space)

var item_scale := Vector3.ONE

var item_floor_y := 0.0             # the table's height where it lay

var item_handoff := false           # the dealer is taking the handcuffs out of the hand

var item_im: Node = null            # the game's ItemManager (for the grab arbitration)

var grab_gun_ok := false            # the shotgun can be taken now (so it competes with the items for a squeeze)

var grab_items_ok := false          # the same for the table items

var rit := ""                       # the physical part that goes on after an item is used up: beer_rack, beer_wait, examine

var rit_t := 0.0

var rit_hand: Hand = null           # the hand that holds the pump

var rit_pull := 0.0                 # how far the pump is pulled back (model units)

var rit_pulled := false

var rit_final := false              # the beer takes the last shell

var rit_drink := 0.0

var rit_hand2: Hand = null          # the second hand on the magnifying glass
var med_state := 0                   # the medicine: 0 strip in the box, 1 strip out, 2 the pill flies to the other hand, 3 the pill is in that hand (29; here since 03 reads it)
var med_hand: Hand = null            # ...the hand that pulls the strip / holds the pill
var item_check_node: Node = null     # (iteration 92) the held item whose grip was logged (40 _hold_check)
var beer_tab_state := 0             # (iteration 91) the beer can's pull tab: 0 = shut, 1 = pinched by the other hand and being lifted (open is kept on the can itself)
var beer_tab_k := 0.0               # how far the tab has been lifted (0 = flat, 1 = all the way up)
var beer_tab_rel := Transform3D.IDENTITY   # (iteration 93) the pinching hand's visual in the tab's own space: the hand is fixed to the tab while it is pinched
var beer_tab_rel0 := Transform3D.IDENTITY  # (iteration 107) ...where the hand was when it pinched (it glides from there onto the tab: beer_tab_rel puts the two fingertips on the tab)
var beer_tab_g := 1.0               # ...how far that glide is (0..1)
var beer_tab_start := Vector3.ZERO  # the other hand's reach point in the can's own space when it pinched the tab
var beer_tab_down := false          # the squeeze of the other hand was on last frame
var beer_tab_par: Node3D = null     # the can the tab state belongs to
var beer_tab_hint_t := 0.0          # seconds until the "open the tab first" note may come again
var beer_pop_snd: AudioStreamWAV = null

var mag_seen := false               # the shell was seen through the glass: the glass is spent, it has to be broken to go on

var rit_sep0 := 0.0

var rit_stroke := 0.0

var rit_prev := Vector3.ZERO

var rit_haptic_t := 0.0

var rit_snd: AudioStreamPlayer = null

var steal_on := false                # the game lets you take one of the dealer's items right now

var steal_held := false              # the item in your hand is one of the dealer's (stolen)

var adr_tp_on := false               # your head is at the middle of the table (stealing)

var adr_tp_re := false               # an item was put back: move to the table again

var fx_list: Array = []             # things that fall (used-up items, shards, the shell, the sawn-off piece)

var cuffed := false                 # the game has your hands tied

var gun_cal := Vector3.ZERO        # setting: your own nudge of the gun in your hand (real metres, right hand; x is mirrored for the left)

var gun_cal_on := false            # the nudge mode runs (click the stick of the hand that holds the shotgun)

var gun_game := true               # the game knows the shotgun is in your hand (false = only picked up so far: items and the pump still work)

var gun_fire_alias := ""           # the shot waits for the game's own pick-up to settle (a fraction of a second)

var gun_fire_t := 0.0

var gun_sup_w := 0.0               # 0..1: the barrel follows the line between your two hands (the other hand holds the pump)

var gun_sup_ok := false

var gun_sup_hand: Hand = null      # (iteration 37) the other hand holds the gun somewhere along the barrel (any time, any hand)

var gun_sup_down := {}
var gun_sup_n := 0                 # (iteration 87) which grip of the second hand (1..4, see 40 _gun2_grips) the holding hand has; 0 = the plain hold
var gun_prev_hand: Hand = null     # (iteration 87) the free hand that is near one of the second-hand grips: it shows that grip
# (iteration 113) The hand stays stuck to the gun for as long as the gun moves away from the controller after you let go (the put-down onto the table, the game's
# own gun taking over): it rides with the gun and then glides back to the controller, instead of snapping back to the controller at once (the "slip").
var gun_stick_hand: Hand = null
var gun_stick_tgt: Node3D = null              # what it is stuck to (our copy of the gun, later the game's own gun)
var gun_stick_rel := Transform3D.IDENTITY     # the hand's frame in the frame of that node
var gun_stick_pose := ""                      # the hand shape it had (kept while stuck)
var gun_stick_t := 0.0                        # seconds since it was stuck
var gun_stick_back := -1.0                    # >= 0: gliding back to the controller (seconds so far)
var gun_stick_from := Transform3D.IDENTITY    # where the hand was when the glide back began
# (iteration 114) The controller model of the hand set-up (and of the Hands page) can be moved and turned with +/- buttons, so that it can be lined up with the
# real controller. Temporary (the user asks for the buttons to be removed later). mm in the hand frame (x toward the thumb side, y up, z forward; the left
# hand mirrored), degrees (pitch about x, yaw about y, roll about z).
const HCTRL_STEP_MM := 5.0
const HCTRL_STEP_DEG := 5.0
var hand_ctrl_mm := Vector3.ZERO
var hand_ctrl_deg := Vector3.ZERO
# (iteration 132) The hand's tilt against the controller (degrees: pitch about x, yaw about y, roll about z of the grip frame; the left hand mirrored). The baked
# hand was put on the controller by an axis swap, never measured, so a tilt is likely; it turns the whole grip frame (hand, items, gun) about its centre.
# The user sets it (and the hand's place, hand_off) with the floating buttons of the hand room; the numbers then become the defaults and the buttons go.
const HAND_STEP_MM := 5.0
const HAND_STEP_DEG := 3.0
const HAND_TILT_MAX_DEG := 90.0
var hand_tilt_deg := HAND_DEFAULT_TILT_DEG
var hand_cfg_glove := false         # (iteration 134) the hand room opens straight into the manual buttons; true: the old glove matching first (tests)
# (iteration 117) A hand that stops being drawn on the gun (let go, put down, the shot over) glides back to its controller instead of jumping.
const HAND_BACK_S := 0.2
var hand_back := {}                 # side -> [world transform it was drawn at, seconds so far]
var hand_role_prev := {}            # side -> it was drawn by the gun code last frame
# (iteration 118) After the bang the game's eject animation tips its own shotgun to the side (the player racks it); the copy in your hand followed
# every part of it, so the whole gun slid sideways in your hand. The body (the biggest part) is now kept where it was when the gun was taken; the other
# parts (the pump, the shell) still move, relative to the body.
var gun_body_i := -1                       # index in gun_pairs of the body
var gun_body_rest := Transform3D.IDENTITY  # the body in the game gun's frame when the copy was made
var gun_body_off := 0.0                    # how far the game moved the body this frame (cm, for the trace)
var gun_prev_n := 0
var gun_prev_k := 0.0              # 0..1: how far the shown hand has glided onto the grip

var gun_pump_hand: Hand = null     # (iteration 37) the hand on the pump of the gun in your hand sits on the pump (it slides with it)
var world_hit_alias := ""           # the click target the pointing ray is on ("" = none)
var heaven_mgr: Node = null        # (iteration 91) the bad ending's own manager ("heaven manager"), found when asked for
var panel_alpha_on := false        # (iteration 91) the panel reads the window's own transparency (the bad ending draws black text)
var gun_pump_n := 0                # (iteration 91) the second-hand grip (see gun_sup_n) the hand on the pump shows instead of the plain fist; 0 = none made

var brief_node: Node = null        # the game's "briefcase machine" (its end-of-game case)

var brief_end0_ok := false

var brief_placed := false

var nm_sign: Node = null           # the game's "signature manager" (name machine + waiver)

var nm_find_t := 0.0

var nm_vis_seen := false           # its key panel was shown once (the name was being typed)

var nm_locked := false             # the name is in: keys and waiver are shut for good

var nm_lock_t := 0.0

var inv_dealer := false             # (iteration 33) the inverter / phone is held with the dealer's own hand shape
var dealer_hand_items := false      # (iteration 96) OFF: the inverter and the phone are held with YOUR hand and the grip made in the grip room, in every mode; true brings the old dealer-hand hold back (the offline tests of that code set it)
var hand_whole := {}                # (iteration 97) side -> [turn, shift] of the whole palm (grip frame, real metres) the item held in that hand asks for; the hold code sets it each frame, _update_hand_poses takes it (so it lapses when the item is let go)

var inv_knob_hand: Hand = null     # (iteration 59) the hand that turns the inverter's dial (hand shape "knob")
var tab_hand: Hand = null          # (iteration 71) the hand that holds the jammer like a tablet by its edge (hand shape "tab")
var mph_dealer_hand: Hand = null   # (iteration 59) a multiplayer-only item (the remote) held with a dealer hand shape: that hand
var dealer_key := ""               # (iteration 34) ...its entry in hh.poses

var dealer_sp := {}                # ...and its numbers (for this hand)

var tut_loaded := false

var tut_enabled := true            # (iteration 36) the check box on the bathroom sign (single player)
var tut_enabled_mp := true         # (iteration 93) the tutorial words in multiplayer: its own switch, on for the first playthrough

var help_check_on := true

var gun_eject_done := false        # the kept gun's shell has been taken out of the sequence

var gun_shell_pending := false     # ...and is shown leaving the gun when the pump is racked

var gun_need_rack := false         # (iteration 33) the gun was kept after a blank: the pump has to be racked before the next shot

var nm_hidden := false

var gun_hand: Hand = null
var pp_kind := ""                  # (35_paper.gd) a paper letter in play: "waiver" (name machine) or "god"
var pp_hand: Hand = null           # (35_paper.gd) the hand that holds it

var gun_prop: Node3D = null         # the shotgun in your hand (ours; the game's one is hidden meanwhile)

var gun_ctl: Node = null            # the game's ShotgunShooting
var gun_col: StaticBody3D = null    # its collider: layer 0 while the gun is held / being shot

var gun_main: Node3D = null         # "shotgun main parent"

var gun_src: Node3D = null          # (iteration 51) where the gun's meshes are, when not under gun_main (multiplayer: the centerpiece shotgun)

var mpj_hand: Hand = null             # (iteration 93: moved here from 39) the hand that holds the jammer while you choose whom to jam
var mpj_fist := ""                 # (iteration 93) the hand shape the jammer was taken with (the tuned grip or "tab"): kept while its screen is in the hand
var mph_hand: Hand = null             # (iteration 93: moved here from 38) the hand that holds the item taken from the briefcase / used in a match
var mph_mode := ""                 # "", "case" (an item from the briefcase), "item" (one of yours, to use)

var mpi_shell := ""                 # (iteration 51) multiplayer: the shell in the chamber, as the host told it after a magnifier / beer request

var gun_branch: Node = null         # the "shotgun" InteractionBranch

var gun_aim := ""                   # "dealer" / "self" / ""

var gun_aim_t := 0.0

var gun_locked := false

var gun_t := 0.0

var gun_recoil := 0.0

var gun_bang_prev := false

var gun_dir_cache := Vector3(0, 0, -1)

var gun_pairs := []                 # [[the game's mesh, our copy of it]] while the game's own gun model is in the hand

var gun_k := 1.0                    # game units per model unit of the gun

var gun_put_t := -1.0               # glide into the game's own gun: -1 = not gliding, counts up from GUN_PUT_DELAY_S

var gun_rest_box := AABB()

var gun_rest_xf := Transform3D.IDENTITY   # the game's shotgun as it lies on the table (moved here in 112: the dealer aim reads it)
var gun_rest_ok := false

var gun_put_label: Label3D

var hint_label: Label3D            # a short line of help floating next to what you touch / carry (doors, items)

var splat: GeometryInstance3D = null    # the game's blood layer (kept hidden: its low-resolution picture is replaced by ours)

var splat_prev := 1.0                   # the game's blood fade last frame (1 = invisible)

var splat_search_t := 0.0

var gun_gy := -3.0                  # where along the barrel (model units) the hand holds the gun right now

var help_hidden_run := false       # the sign was taken down by touch / trigger: hidden for this run only

var restroom_stage := false        # something here must be pressed with a finger: no laser, no hints

var pill_menu_active := false

var cig_pk_state := 0               # 0 pack closed, 1 open (a cigarette sticks out), 2 the other hand holds the cigarette

var pill_yes: Node

var pill_no: Node

# --- iteration 6/7: TV without the camera move, pill bottle in your hand, pause menu
var env_logged := false

var tv_state := 0                  # 0 off, 1 starting up, 2 running

var tv_close_pending := false      # asked to switch off while it was still starting up

var bath_left := false             # you pressed the bathroom door: TV and pills are done with

var pill_node: MeshInstance3D      # the game's pill bottle on the desk

var pill_prop: MeshInstance3D      # the copy in your hand

var pill_hand: Hand

var pill_cap_hand: Hand = null     # (iteration 91) the hand that has the pill bottle's cap (twisting it off, or holding it)
var pill_cap_state := 0            # 0 the cap is on the bottle, 1 a hand twists it, 2 the cap is off and in that hand, 3 the cap was let fall
var pill_state := 0                # 0 on the desk, 1 in your hand, 2 sliding back

var pill_busy := false             # swallowed: the game runs its own fade, the bottle stays gone

var kick_on := false               # the back-room / bathroom door sequence is running (you stay where you are)

var kick_bath := false             # ... and it is the bathroom door

var bath_pending := false          # you have just pressed the bathroom door; the kick starts any moment

var kick_leg: MeshInstance3D

var guard_prints := 0

var orig_leg: VisualInstance3D     # the game's own leg mesh (hidden, except while the game kicks the bathroom door)

var orig_leg_on := false

var hand_lit := true               # hands are lit by the game's lights (off: the old flat, always-bright look)
var fing_on := true                # (iteration 105) per-finger tracking when the runtime reports finger data (settings: finger_tracking; 47_fingers.gd)
var hand_tone := 1                 # (iteration 74) how bright the lit hands are: 0 dark, 1 normal, 2 light (HAND_TONES)

var club_pending := false          # the lobby stays until you have stepped through the door

var club_nodes: Array = []

var mp_laser := false              # (iteration 49) the laser in a multiplayer match (pause menu; off: hands only)
var vr_name_tag := false           # (iteration 100) " [VR]" added to your Steam name while you are in a lobby (pause menu, GAME; off: your name is never touched)

var pause_open := false

var pause_vp: SubViewport

var pause_mat: ShaderMaterial

# --- world size / height by hand (iteration 11)
var size_gesture := false          # setting: the two-hand gesture is on (off by default since iteration 24: it fired while you held the shotgun)

var size_active := false

var size_label: Label3D

# --- controls sign on the bathroom wall (iteration 11)
var help_sign := true              # setting: show the sign in the bathroom (off once you took it down)

var help_vp: SubViewport

var help_quad: MeshInstance3D

var help_mat: ShaderMaterial

var help_shown := false

var help_hover := false            # the pointing hand's laser is on the sign

var help_hit_dist := INF

var help_px := NO_HIT

var ui_font: Font

var size_use_nodes := false        # fallback: measure the hands from the node positions instead of the raw poses

var bounds_on := false

var gap_bath_open := false

var gap_back_open := false

var wall_fade := 0.0

var map_dump_state := 0            # 0 = not yet, 1 = running, 2 = done

var scan_times: Array = []

var probe_times: Array = []

var ui_size := Vector2(960, 540)

var panel_key := ""

var ui_active := false

var ui_px := NO_HIT

var last_panel_dist := INF

var world_hit := false

var world_hit_dist := INF

var world_hit_pos := Vector3.ZERO
