# Forward declarations (stubs) for calls that go up the chain
# (Part of the Buckshot Roulette VR mod. Chain position 01: this file extends 00_core.gd; see src/README.md.)
extends "00_core.gd"

# Forward declarations: functions that an EARLIER module calls but a LATER module defines. A script cannot call
# a function of a script that extends it, so a stub with the same signature stands here; the real one (further
# down the chain) overrides it at run time. Regenerate with tools/split_check.py if you add a cross-module call.

func _laser_wanted() -> bool:
	return false

func _pill_held() -> void:
	pass

func _pause_open() -> void:
	pass

func _pause_close() -> void:
	pass

func _game_ts_stop() -> void:
	pass

func _ensure_gun_pose(hh: Hand) -> void:
	pass

func _item_hold_begin(par: Node3D, iname: String) -> void:
	pass

func _item_hold_apply(hh: Hand, par: Node3D) -> void:
	pass

func _item_ref(par: Node3D) -> Vector3:
	return Vector3.ZERO

func _titem_pick(im: Node, reach: Vector3) -> Array:
	return []

func _titem_consume(par: Node3D, iname: String, toss := true) -> bool:
	return false

func _perm_back() -> void:
	pass

func _titem_end(restore: bool, why: String) -> void:
	pass

func _cuffs_retarget(par: Node3D) -> void:
	pass

func _flicked(hh: Hand, thr: float = FLICK_W) -> bool:
	return false

func _gun_part_vis(o: Node) -> bool:
	return false

# (iteration 123) another mod player's shared pose has the gun in hand (45_pose_share.gd)
func _share_gun_out() -> bool:
	return false

# (iteration 122) the network-lag notice, defined in 39_mp_items.gd
func _net_lag_tick(delta: float) -> void:
	pass

func _gun_held_free() -> bool:
	return false

# (iteration 44) multiplayer, defined in 37_mp.gd
func _in_mp_scene() -> bool:
	return false

func _mp_anchor(delta: float = 0.0) -> bool:
	return false

# (iteration 107) the single-player copy of an item taken out of the multiplayer item box, defined in 39_mp_items.gd
func _mph_copy_make(inst: Node3D, raw: String) -> Node3D:
	return null

func _mp_world_click(pressed: bool) -> bool:
	return false

func _mp_feed_ok() -> bool:
	return true

func _mp_practice_label() -> String:
	return ""

func _mp_practice_toggle() -> bool:
	return false

func _in_mp_match() -> bool:
	return false

func _mp_menu_open() -> bool:
	return false

func _mp_menu_toggle() -> void:
	pass

func _mp_panel_live() -> bool:
	return true

func _mph_update(delta: float) -> void:
	pass

func _mpd_phone_answered() -> void:
	pass

func _mp_game_state():
	return null

func _mph_item_take(hh: Hand, br: Node) -> bool:
	return false

func _mph_gun(edges: Dictionary) -> void:
	pass

func _mp_hands(_delta: float) -> void:
	pass

func _mp_hover_frame() -> void:
	pass

func _mpi_wait_on(inst: Node3D, nm: String, stealing := false) -> void:
	pass

func _mpj_begin(hh: Hand, inst: Node3D) -> void:
	pass

func _mpi_used(hh: Hand, par: Node3D, iname: String, toss: bool, why: String) -> int:
	return 2

func _mpi_commit() -> bool:
	return false

# (iteration 75) the grip tuner, defined in 40_grip_tuner.gd
func _grip_tune_for(iname: String, side := "right", variant := "") -> Dictionary:
	return {}

func _tuned_variant_switch() -> void:
	pass

# (iteration 87) the second hand's grips on the gun (40_grip_tuner.gd)
func _gun2_grips(side: String) -> Array:
	return []

func _gun2_ready(hh: Hand, n: int) -> bool:
	return false

func _tuned_hand_apply() -> void:
	pass

# (iteration 77) the gun and the paper letter are held with a grip of their own too (40_grip_tuner.gd)
func _hold_tuned_ready(hh: Hand, key: String) -> bool:
	return false

func _gun_tune_pose(hh: Hand) -> Array:
	return []

func _tuned_pose_add(hh: Hand, skin: ShaderMaterial) -> void:
	pass

# (iteration 76) the grip tuner room, defined in 41_grip_room.gd
func _gr_down(id: String) -> void:
	pass

func _gr_hand_nudge(dir: int) -> void:
	pass

func _gr_leave(why := "") -> void:
	pass

func _gr_open() -> bool:
	return false

func _gr_frame(delta: float) -> void:
	pass

func _gr_can_open() -> String:
	return ""

# (iteration 102) the wave (46_wave.gd): the gesture, the shape's mesh and its place among a hand's shapes
func _wave_gesture(hh: Hand, trig: bool, touch := false) -> bool:
	return false

func _wave_mesh(left: bool) -> ArrayMesh:
	return null

func _wave_pose_add(hh: Hand, skin: ShaderMaterial) -> void:
	pass

# (iteration 104) the victory sign (46_wave.gd), the same way
func _victory_gesture(hh: Hand, trig: bool, touch := false) -> bool:
	return false

func _victory_mesh(left: bool) -> ArrayMesh:
	return null

# (iteration 106) the hands-up pose (46_wave.gd)
func _handsup_gesture(hh: Hand) -> bool:
	return false

func _handsup_mesh(left: bool) -> ArrayMesh:
	return null

# (iteration 105) finger tracking (47_fingers.gd)
func _fingers_update(hh: Hand, dt := -1.0) -> void:
	pass

func _fingers_shown(hh: Hand) -> bool:
	return false

func _fingers_pose_add(hh: Hand, skin: ShaderMaterial) -> void:
	pass

func _fing_curls(hh: Hand) -> Array:
	return [0.0, 0.0, 0.0, 0.0, 0.0]

func _fing_build(left: bool, mat: Material) -> Dictionary:
	return {}

func _fing_apply(h: Dictionary, curls: Array) -> void:
	pass

# (iteration 100) 43_online.gd: your Steam name is put back (the pause menu's quit, the window's close)
func _online_restore_now() -> void:
	pass

# (iteration 106) the sound helpers, defined in 09_fx.gd
func _anim_stream(anim_name: String, word: String) -> AudioStream:
	return null

func _fx_play(s: AudioStream, db: float = -2.0, from := 0.0) -> AudioStreamPlayer:
	return null

func _point_pick(hh) -> String:                  # (iteration 135) 47_fingers.gd
	return "point"
func _pose_meshes_adjust() -> void:               # (iteration 138) 47_fingers.gd
	pass
func _pt_mark(src: String) -> void:               # (iteration 142) 48_playtest.gd
	pass
func _pt_report_start() -> void:                  # (iteration 142) 48_playtest.gd
	pass
func _pt_button_texts() -> Array:                 # (iteration 142) 48_playtest.gd
	return ["Mark", "Save report"]
