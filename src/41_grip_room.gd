# Grip tuner room: a room of its own for setting item grips, with floating item buttons and a big hand you pull with the controllers
# (Part of the Buckshot Roulette VR mod. Chain position 41: this file extends 40_grip_tuner.gd; see src/README.md.)
extends "40_grip_tuner.gd"

# (iteration 76) WHAT THIS IS. The grip tuner of iteration 75 needed an item in your hand in a game, and the game does not hand out
# every item every round. This is a room of its own (pause menu -> "Grip tuner room", also from the game's main menu): the game is
# hidden (the viewport gets a world of its own) and paused, nothing of it reacts to the controllers, and in front of you:
#   - ITEMS (left): one floating button for every item that has a tunable grip; press one and it is on the workbench.
#   - the WORKBENCH (middle): the right hand holding the item, magnified (x1.5 / x2 / x3), the way the game holds it. The stick
#     turns it. On the hand there is a small ball ("handle") at the end of every finger bone. SQUEEZE (grip) with a controller
#     next to a ball and pull it: the finger follows (inverse kinematics, inside natural ranges, 40_grip_tuner.gd _ik_pull) and
#     turning your wrist while you hold it twists that joint. SQUEEZE the item itself and move or turn it: it follows your
#     controller, and the item's position and turn are set from that. (Pointing at a ball and pressing the trigger picks it.)
#   - the TUNER panel (right): the finger curls, palm and the item's position / turn / size as numbers (iteration 75's panel).
#   - the JOINT panel (behind the bench): bend / side / twist of the picked joint as numbers, - and +.
# "Hold: left / right hand" takes the item and the tuned hand off the bench into your own controller at its real size, exactly the
# way the game holds it (41 uses the game's own hold code, _item_hold_begin / _item_hold_apply), to feel it; the buttons then say
# "Back to bench". Everything is saved by itself, per item, in the same file as the in-game tuner (the same grip in every mode).
# (96) The inverter and the burner phone are rows like the others (they were greyed out, "the dealer's hand"): your own hand holds them in every
# mode with the grip made here. Their hold depends on the hand (the inverter's dial faces the other hand, the phone's screen faces the palm), so
# the bench works out the left hand's hold with the game's own code too (GR_SIDE_AWARE).

const GR_ITEMS := [["beer", "Beer"], ["cigarettes", "Cigarettes"], ["expired medicine", "Expired medicine"], ["handcuffs", "Handcuffs"],
	["magnifier", "Magnifying glass"], ["adrenaline", "Adrenaline"], ["handsaw", "Hand saw"], ["handsaw~open", "Hand saw, blade open"], ["jammer", "Jammer"], ["shotgun", "Shotgun"], ["shotgun~hand1", "Shotgun: 2nd hand"], ["paper", "God letter / waiver"], ["pills", "Pill bottle"], ["pill cap", "Pill bottle cap"], ["inverter", "Inverter"], ["burner phone", "Burner phone"], ["burner phone~open", "Burner phone, open"], ["indicator remote", "Indicator remote"]]
# (77) the shotgun and the paper letter are not table items: their grips are used by the gun hold (17) and the paper hold (35)
const GR_SPECIAL := ["shotgun", "paper", "pills", "pill cap"]       # (91) the pill bottle and its cap are no table items either: 42_pills.gd uses their grips
const GR_EXTRA_SCENES := {"jammer": "res://multiplayer/instances/item instances/mp_item_jammer.tscn",
	"indicator remote": "res://multiplayer/instances/item instances/mp_item_indicator remote.tscn"}   # (87) items that only exist in the multiplayer scenes; (97) the remote
const GR_NOMINAL := {"jammer": Vector3(0.11, 0.026, 0.142), "indicator remote": Vector3(0.148, 0.023, 0.073)}   # (87) their size in the hand (real metres; from the log of a match); (97) the remote's (same)
const GR_PAPER_M := Vector2(0.21, 0.297)           # the stand-in sheet (width, height; real metres) used where the game's own paper is not at hand
const GR_GUN_KK := 0.065                           # real metres a model unit of the gun stand-in is
const GR_GUN_CACHE := "user://vr_mod/vr_gun_model.scn"      # (80) the gun's parts, read once from the game's scene and kept here (user data, not in the mod)
const GR_GUN_SCENE := "res://scenes/main.tscn"                 # where the game's own shotgun lives ...
const GR_GUN_NODE := "tabletop parent/shotgun main parent"     # ... under this node (its meshes: the gun, the forearm, the bolt, the cut piece)
const GR_SIDE_AWARE := ["inverter", "burner phone"]     # (96) items whose hold differs between the hands beyond the mirror image: _item_hold_begin is run for each hand
const GR_ZOOMS := [1.5, 2.0, 3.0]
const GR_AIM_LEN_M := 2.4                           # (83) the aim line: its length and thickness (metres at the size of the bench's zoom)
const GR_AIM_THICK_M := 0.003
const GR_OFF_PX := Vector2(-50.0, -50.0)            # (83) where a release is sent when the laser is not on the panel
const GR_ITEMS_PX := Vector2i(440, 1412)               # (97) 18 rows: 92 + 62 * rows + 204 (the buttons below the list)
const GR_ITEMS_WORLD := Vector2(0.34, 1.0911)
const GR_JOINT_PX := Vector2i(760, 640)
const GR_JOINT_WORLD := Vector2(0.56, 0.4716)
# where things stand in front of you when you step in: [right, up, forward] from the head, real metres (times the world scale)
const GR_HANDS_PX := Vector2i(760, 560)            # (iteration 87) the panel for the second hand's grips on the gun (shown with "Shotgun: 2nd hand" only); (90) taller
const GR_HANDS_WORLD := Vector2(0.56, 0.4126)
const GR_POS_HANDS := Vector3(0.0, 0.69, 0.95)
const GR_HAND_STEP_M := [0.01, 0.002]              # (iteration 90) a press of "hand ahead / back": big, small step (real metres)
const GR_POS_BENCH := Vector3(0.0, -0.24, 0.62)
const GR_POS_ITEMS := Vector3(-0.52, -0.02, 0.62)
const GR_POS_TUNER := Vector3(0.52, -0.02, 0.62)
const GR_POS_JOINT := Vector3(0.0, 0.20, 0.88)
const GR_BENCH_YAW := 35.0                         # the bench's first turn (degrees); the stick turns it
const GR_STICK_DEG_S := 100.0
const GR_HANDLE_R := 0.0075                        # a handle's radius on the hand (real metres, before the zoom)
const GR_TOUCH_M := 0.045                          # a squeeze this near a handle takes it (real metres, from the controller's reach point)
const GR_ITEM_TOUCH_M := 0.03                      # ... and this near the item takes the item
const GR_REACH := Vector3(0.0, 0.0, -0.05)         # the controller's reach point in its grip frame (the same one the game's grabs use)
const GR_FLOOR_R := 2.5

var gr_root: Node3D
var gr_world: World3D
var gr_prev_world: World3D
var gr_floor: MeshInstance3D
var gr_bench: Node3D
var gr_hand_mi: MeshInstance3D
var gr_hand_mat: ShaderMaterial
var gr_handles := {}                               # bone name -> MeshInstance3D (a ball), children of gr_bench in the hand's grip frame
var gr_handle_mats := {}
var gr_panels := {}                                # "items" / "joint" / "tuner" -> {"vp","quad","px","world","last","mat"}
var gr_aim: MeshInstance3D                         # (83) the aim line
var gr_item_btns := {}                             # item key -> Button
var gr_hand_btns: Array = []
var gr_zoom_btn: Button
var gr_balls := true                               # (80) the joint balls are shown (the button on the items panel hides them; hidden balls cannot be grabbed)
var gr_balls_btn: Button
var gr_gun_scene := GR_GUN_SCENE                   # (80) variables so that the tests can point them at a scene and a cache of their own
var gr_gun_cache := GR_GUN_CACHE
var gr_gun_state := ""                             # "" / "loading" (the game's scene is read in the background) / "done" / "failed"
var gr_gun_t0 := 0
var gr_gun_mem: Node3D = null                      # the gun's parts as the game's scene gave them (not in the tree)
var gr_joint_title: Label
var gr_joint_hint: Label
var gr_item: Node3D = null                         # the item on the bench (or in the hand)
var gr_key := ""                                   # its multiplayer-style key (GR_ITEMS)
var gr_base := ""                                  # the baked hand shape the tuned hand starts from (GRIP_BASE key)
var gr_k0 := 1.0                                   # the item node's own scale at the nominal size
var gr_ws := 1.0                                   # (97) the world size (world_scale) the item on the bench was sized at
var gr_hv := {}                                    # (80) the hold variables of the item as the bench shows it (the RIGHT hand's), kept while it is held in a hand for a try
var gr_hb := {}                                    # (80) the item's base turn and held point as each hand holds it: {"right": [rb, grasp], "left": [rb, grasp]}
var gr_zoom := 2.0
var gr_yaw := GR_BENCH_YAW
var gr_face := Basis.IDENTITY                      # grip frame -> world when yaw is 0: palm toward you, thumb up
var gr_bench_pos := Vector3.ZERO
var gr_grab := {"left": {}, "right": {}}
var gr_touch := {"left": "", "right": ""}
var gr_sq_prev := {"left": false, "right": false}
var gr_hold_hand: Hand = null                      # the controller that holds the item for a try ("Hold: ...")
var gr_ptr_panel := ""
var gr_ptr_handle := ""
var gr_ptr_dist := INF
var gr_press_panel := ""
var gr_mesh_key := ""
var gr_hidden: Array = []
var gr_tree_paused := false
var gr_sel_item_key := ""
var gr_side := "right"                              # (77) which hand's grip the room edits (the left hand's own grip is made on the first switch)
var gr_side_btn: Button
var gr_side_label: Label
var gr_hspot_btns: Array = []                      # (iteration 87) the four spot buttons of the second-hand grips
var gr_hspot_label: Label
var gr_hpos_label: Label                           # (iteration 90) where the hand is on the gun, as words


# ------------------------------------------------------------------ the room

func _gr_can_open() -> String:
	if grip_room_open:
		return ""
	if xr_cam == null or fx_root == null or left_hand == null or right_hand == null:
		return "VR is not ready"
	if item_hand != null or gun_state != 0 or pill_state != 0 or mph_mode != "" or left_hand.holding or right_hand.holding or tv_state != 0:
		return "Put down what you hold"
	return ""

func _gr_theme() -> Theme:
	var th := Theme.new()
	th.default_font = _game_font()
	th.default_font_size = 28
	th.set_stylebox("normal", "Button", _box(UI_BLACK, UI_WHITE, 3))
	th.set_stylebox("hover", "Button", _box(UI_LIME, UI_LIME, 3))
	th.set_stylebox("pressed", "Button", _box(UI_WHITE, UI_WHITE, 3))
	th.set_stylebox("disabled", "Button", _box(UI_BLACK, Color(0.35, 0.35, 0.35), 3))
	th.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	th.set_color("font_color", "Button", UI_WHITE)
	th.set_color("font_hover_color", "Button", UI_BLACK)
	th.set_color("font_pressed_color", "Button", UI_BLACK)
	th.set_color("font_disabled_color", "Button", Color(0.5, 0.5, 0.5))
	th.set_color("font_color", "Label", UI_WHITE)
	return th

# A panel of the room: its own viewport, drawn on a quad. Returns the Control to put the buttons on.
func _gr_panel(pname: String, px: Vector2i, world: Vector2, title: String) -> Control:
	var vp := SubViewport.new()
	vp.name = "VRBootRoomUI_" + pname
	vp.size = px
	vp.disable_3d = true
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(vp)
	var root := Control.new()
	root.theme = _gr_theme()
	root.size = Vector2(px)
	vp.add_child(root)
	var frame := ColorRect.new()
	frame.color = UI_WHITE
	frame.size = Vector2(px)
	root.add_child(frame)
	var bg := ColorRect.new()
	bg.color = UI_BLACK
	bg.position = Vector2(6, 6)
	bg.size = Vector2(px) - Vector2(12, 12)
	root.add_child(bg)
	var title_label := _tuner_label(root, title, Vector2(0, 8), Vector2(px.x, 46), 38)
	var shader := Shader.new()
	shader.code = PAUSE_SHADER.replace("render_mode unshaded, cull_disabled;", "render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;")
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.render_priority = 102
	mat.set_shader_parameter("tex", vp.get_texture())
	var quad := QuadMesh.new()
	quad.size = world
	var mi := MeshInstance3D.new()
	mi.name = "VRBootRoomQuad_" + pname
	mi.mesh = quad
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	gr_root.add_child(mi)
	gr_panels[pname] = {"vp": vp, "quad": mi, "px": Vector2(px), "world": world, "last": NO_HIT, "mat": mat, "title": title_label}
	return root

func _gr_handle_material(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.no_depth_test = true
	m.render_priority = 20
	m.albedo_color = c
	return m

# Built once: the nodes, the lights, the panels.
func _gr_build() -> void:
	if gr_root != null:
		return
	gr_root = Node3D.new()
	gr_root.name = "VRBootGripRoom"
	gr_root.visible = false
	fx_root.add_child(gr_root)
	gr_world = World3D.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.04, 0.04, 0.06)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.62, 0.68)
	env.ambient_light_energy = 0.9
	gr_world.environment = env
	for ang in [Vector3(-55.0, 25.0, 0.0), Vector3(-25.0, 200.0, 0.0)]:
		var dl := DirectionalLight3D.new()
		dl.rotation_degrees = ang
		dl.light_energy = 0.9 if ang.y < 100.0 else 0.5
		dl.shadow_enabled = false
		gr_root.add_child(dl)
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.13, 0.13, 0.15)
	fm.roughness = 0.95
	var cyl := CylinderMesh.new()
	cyl.top_radius = 1.0
	cyl.bottom_radius = 1.0
	cyl.height = 0.02
	cyl.radial_segments = 48
	cyl.rings = 1
	gr_floor = MeshInstance3D.new()
	gr_floor.mesh = cyl
	gr_floor.material_override = fm
	gr_floor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gr_root.add_child(gr_floor)
	# the bench: the hand on it, in the grip frame (real metres) under a node that carries the zoom and the world scale
	gr_bench = Node3D.new()
	gr_bench.name = "VRBootGripBench"
	gr_root.add_child(gr_bench)
	var am := StandardMaterial3D.new()
	am.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	am.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	am.no_depth_test = true
	am.render_priority = 19
	am.albedo_color = Color(0.2, 1.0, 0.45, 0.6)
	gr_aim = MeshInstance3D.new()
	gr_aim.name = "VRBootGripAimLine"
	gr_aim.mesh = BoxMesh.new()
	gr_aim.material_override = am
	gr_aim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gr_aim.visible = false
	gr_root.add_child(gr_aim)
	gr_hand_mat = _make_hand_material()
	gr_hand_mi = _make_hand_mi(ArrayMesh.new(), false, gr_hand_mat)
	gr_bench.add_child(gr_hand_mi)
	gr_handle_mats = {"normal": _gr_handle_material(Color(0.3, 0.8, 1.0, 0.55)), "picked": _gr_handle_material(Color(0.7, 1.0, 0.2, 0.9)),
		"near": _gr_handle_material(Color(1.0, 1.0, 1.0, 0.9)), "held": _gr_handle_material(Color(1.0, 0.55, 0.15, 0.95))}
	var sph := SphereMesh.new()
	sph.radius = GR_HANDLE_R
	sph.height = GR_HANDLE_R * 2.0
	sph.radial_segments = 12
	sph.rings = 6
	for di in 5:
		for nm in RIG_DIGITS[TUNE_DIGITS[di]]:
			var h := MeshInstance3D.new()
			h.name = "Handle_" + str(nm)
			h.mesh = sph
			h.material_override = gr_handle_mats["normal"]
			h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			gr_bench.add_child(h)
			gr_handles[str(nm)] = h
	# the panels
	var ir := _gr_panel("items", GR_ITEMS_PX, GR_ITEMS_WORLD, "ITEMS")
	_tuner_label(ir, "press one to put it on the bench", Vector2(0, 52), Vector2(GR_ITEMS_PX.x, 28), 20)
	var y := 92.0
	for it in GR_ITEMS:
		gr_item_btns[str(it[0])] = _tuner_button_at(ir, "gr:item:" + str(it[0]), str(it[1]), Vector2(24, y), Vector2(392, 54), 26)
		y += 62.0
	gr_hand_btns.append(_tuner_button_at(ir, "gr:hand:left", "Hold: left hand", Vector2(24, y + 10.0), Vector2(192, 58), 22))
	gr_hand_btns.append(_tuner_button_at(ir, "gr:hand:right", "Hold: right hand", Vector2(224, y + 10.0), Vector2(192, 58), 22))
	gr_zoom_btn = _tuner_button_at(ir, "gr:zoom", "", Vector2(24, y + 76.0), Vector2(192, 58), 22)
	gr_balls_btn = _tuner_button_at(ir, "gr:balls", "", Vector2(224, y + 76.0), Vector2(192, 58), 22)
	_tuner_button_at(ir, "gr:leave", "Leave the room", Vector2(24, y + 142.0), Vector2(392, 58), 24)
	var jr := _gr_panel("joint", GR_JOINT_PX, GR_JOINT_WORLD, "JOINT")
	gr_joint_title = (gr_panels["joint"] as Dictionary)["title"] as Label
	gr_joint_hint = _tuner_label(jr, "squeeze a blue ball with the grip and pull it", Vector2(0, 54), Vector2(GR_JOINT_PX.x, 28), 20)
	_tuner_row(jr, "jb", "Bend", 24.0, 100.0, 160.0, 712.0)
	_tuner_row(jr, "js", "Side", 24.0, 164.0, 160.0, 712.0)
	_tuner_row(jr, "jt", "Twist", 24.0, 228.0, 160.0, 712.0)
	_tuner_button_at(jr, "gr:jreset", "Reset joint", Vector2(24, 300), Vector2(230, 58), 24)
	_tuner_button_at(jr, "gr:freset", "Reset finger", Vector2(265, 300), Vector2(230, 58), 24)
	_tuner_button_at(jr, "step", "Step: small / big", Vector2(506, 300), Vector2(230, 58), 22)
	_tuner_button_at(jr, "gr:jprev", "< previous joint", Vector2(24, 368), Vector2(350, 58), 24)
	_tuner_button_at(jr, "gr:jnext", "next joint >", Vector2(386, 368), Vector2(350, 58), 24)
	gr_side_btn = _tuner_button_at(jr, "gr:side", "", Vector2(24, 446), Vector2(350, 58), 24)
	_tuner_button_at(jr, "gr:lfollow", "Left = right grip", Vector2(386, 446), Vector2(350, 58), 24)
	gr_side_label = _tuner_label(jr, "", Vector2(0, 508), Vector2(GR_JOINT_PX.x, 28), 20)
	_tuner_button_at(jr, "gr:l2r", "Copy left grip to right", Vector2(24, 540), Vector2(350, 58), 22)
	_tuner_label(jr, "turn your wrist while you hold a ball: it twists", Vector2(0, 602), Vector2(GR_JOINT_PX.x, 28), 18)
	var hr := _gr_panel("hands", GR_HANDS_PX, GR_HANDS_WORLD, "SECOND HAND ON THE GUN")
	_tuner_label(hr, "up to four places where the free hand can take the gun: pick one, then set its grip", Vector2(0, 56), Vector2(GR_HANDS_PX.x, 28), 18)
	gr_hspot_label = _tuner_label(hr, "", Vector2(0, 90), Vector2(GR_HANDS_PX.x, 30), 20)
	for n in range(1, GUN_HAND_N + 1):
		gr_hspot_btns.append(_tuner_button_at(hr, "gr:hspot:%d" % n, "Spot %d" % n, Vector2(24.0 + (n - 1) * 182.0, 132), Vector2(166, 62), 24))
	_tuner_button_at(hr, "gr:hclear", "Clear this spot", Vector2(24, 210), Vector2(350, 62), 24)
	_tuner_button_at(hr, "gr:hmain", "Edit the main grip", Vector2(386, 210), Vector2(350, 62), 24)
	# (iteration 90) put the hand where it belongs by holding the free controller against the (big) gun, then press: the hand's place and turn come from the controller
	_tuner_label(hr, "Hold the FREE controller on the big gun where the hand should be, then press:", Vector2(24, 282), Vector2(GR_HANDS_PX.x - 48, 32), 20)
	_tuner_button_at(hr, "gr:hplace", "Put the hand where my controller is", Vector2(24, 318), Vector2(712, 66), 28)
	gr_hpos_label = _tuner_label(hr, "", Vector2(0, 398), Vector2(GR_HANDS_PX.x, 30), 22)
	_tuner_button_at(hr, "ha-", "< hand back", Vector2(24, 438), Vector2(350, 62), 26)
	_tuner_button_at(hr, "ha+", "hand ahead >", Vector2(386, 438), Vector2(350, 62), 26)
	_tuner_label(hr, "A spot that is still the main grip is not used. Change its fingers in the other panels.", Vector2(24, 510), Vector2(GR_HANDS_PX.x - 48, 40), 19, true, true)
	_gr_balls_apply()

# (80) The joint balls are shown or hidden (hidden: the hand is easier to see; the joints are then set with the sliders and the joint buttons).
func _gr_balls_apply() -> void:
	for nm in gr_handles:
		(gr_handles[nm] as Node3D).visible = gr_balls

func _gr_balls_set(on: bool) -> void:
	gr_balls = on
	if not on:
		for side in ["left", "right"]:
			if str((gr_grab[side] as Dictionary).get("kind", "")) == "joint":
				_gr_grab_end(side)
		gr_ptr_handle = ""
		gr_touch = {"left": "", "right": ""}
	_gr_balls_apply()
	_gr_handles_color()
	_gr_items_refresh()
	print("VRBoot: grip room: joint balls ", "shown" if on else "hidden")

# World position of a point [right, up, forward] in front of the head (real metres).
func _gr_at(head: Vector3, right: Vector3, fwd: Vector3, v: Vector3) -> Vector3:
	var ws := world_scale
	return head + right * (v.x * ws) + Vector3.UP * (v.y * ws) + fwd * (v.z * ws)

func _gr_place() -> void:
	var ws := world_scale
	var cam := xr_cam.global_transform
	var fwd := -cam.basis.z
	fwd.y = 0.0
	if fwd.length() < 0.2:
		fwd = Vector3(-sin(anchor_yaw), 0.0, -cos(anchor_yaw))
	fwd = fwd.normalized()
	var right := fwd.cross(Vector3.UP).normalized()
	var head := cam.origin
	for pn in [["items", GR_POS_ITEMS], ["joint", GR_POS_JOINT], ["tuner", GR_POS_TUNER], ["hands", GR_POS_HANDS]]:
		var pd: Dictionary = gr_panels[str(pn[0])]
		var p := _gr_at(head, right, fwd, pn[1])
		var quad := pd["quad"] as MeshInstance3D
		(quad.mesh as QuadMesh).size = (pd["world"] as Vector2) * ws
		quad.global_transform = Transform3D(Basis.looking_at(p - head, Vector3.UP), p)
		quad.visible = true
		(pd["vp"] as SubViewport).render_target_update_mode = SubViewport.UPDATE_ALWAYS
		pd["last"] = NO_HIT
	gr_bench_pos = _gr_at(head, right, fwd, GR_POS_BENCH)
	gr_face = Basis(fwd, Vector3.UP, fwd.cross(Vector3.UP))               # grip x away from you, y up: palm toward you, fingers to your left
	gr_floor.scale = Vector3(GR_FLOOR_R * ws, ws, GR_FLOOR_R * ws)
	gr_floor.position = Vector3(head.x, origin.global_position.y - 0.01 * ws, head.z)
	_gr_hands_refresh()

func _gr_open() -> bool:
	var why := _gr_can_open()
	gr_msg = why
	if why != "":
		gr_msg_t = 2.5
		return false
	if grip_room_open:
		return true
	_grips_load()
	_grips_backup("open")                              # (81) a dated copy of the saved grips (nothing is made when it equals the newest one)
	tuner_undo = {}
	tuner_reset_arm = 0.0
	if not _rig_load():
		gr_msg = "hand rig missing"
		gr_msg_t = 2.5
		return false
	_tuner_make()
	_gr_build()
	gr_panels["tuner"] = {"vp": tuner_vp, "quad": tuner_quad, "px": Vector2(TUNER_PX), "world": TUNER_WORLD, "last": NO_HIT, "mat": tuner_mat}
	_gr_release_all()                                  # (83) no press from an earlier visit is still held by a panel
	gr_hidden.clear()
	for c in fx_root.get_children():
		if c is Node3D and (c as Node3D).visible and c != gr_root and c != tuner_quad and c != dot and c != left_hand.laser and c != right_hand.laser:
			(c as Node3D).visible = false
			gr_hidden.append(c)
	for n in [blackout, vignette]:
		if n != null and (n as Node3D).visible:
			(n as Node3D).visible = false
			gr_hidden.append(n)
	grip_room_open = true
	_gr_sync_input()
	gr_root.visible = true
	gr_prev_world = null
	if xr_vp != null:
		gr_prev_world = xr_vp.world_3d
		xr_vp.world_3d = gr_world
	gr_tree_paused = _in_main_scene()
	if gr_tree_paused:
		get_tree().paused = true
	_gr_place()
	tuner_close_btn.text = "Leave room"
	tuner_quad.visible = true
	tuner_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	gr_grab = {"left": {}, "right": {}}
	gr_touch = {"left": "", "right": ""}
	gr_sq_prev = {"left": left_hand.grip_sq, "right": right_hand.grip_sq}
	gr_hold_hand = null
	room_joint = ""
	item_tune = {}
	gr_item = null
	_gr_select(gr_sel_item_key if gr_sel_item_key != "" else str(GR_ITEMS[0][0]))
	print("VRBoot: grip tuner room open")
	return true

# (79) The room starts from what the hands do right now: a trigger or a button that is held when the room opens (the one that clicked
# "Grip tuner room" is still down) is not a new press, and nothing of the game's own pointer is left over.
func _gr_sync_input() -> void:
	for h in [left_hand, right_hand]:
		var hh: Hand = h
		var c := hh.grip
		hh.trigger_down = c.get_float("trigger") > TRIGGER_ON or c.is_button_pressed("trigger_click")
		hh.ax_down = c.is_button_pressed("ax_button")
		hh.by_down = c.is_button_pressed("by_button")
		hh.menu_down = c.is_button_pressed("menu_button")
		hh.world_click_sent = false
	ui_active = false
	world_hit = false
	pause_click_down = false
	click_in_ui = false
	tuner_rep_id = ""
	gr_press_panel = ""
	gr_ptr_panel = ""
	gr_ptr_handle = ""
	gr_ptr_dist = INF

func _gr_leave(why := "") -> void:
	if not grip_room_open:
		return
	if gr_hold_hand != null:
		_gr_to_bench()
	for side in ["left", "right"]:
		gr_grab[side] = {}
	item_tune = {}
	_grips_prune()
	_grips_save()
	_gr_clear_item()
	grip_room_open = false
	for pn in gr_panels:
		var pd: Dictionary = gr_panels[pn]
		(pd["quad"] as MeshInstance3D).visible = false
		(pd["vp"] as SubViewport).render_target_update_mode = SubViewport.UPDATE_DISABLED
	gr_root.visible = false
	tuner_close_btn.text = "Close"
	for n in gr_hidden:
		if is_instance_valid(n):
			(n as Node3D).visible = true
	gr_hidden.clear()
	if xr_vp != null:
		xr_vp.world_3d = gr_prev_world
	if gr_tree_paused:
		get_tree().paused = false
	gr_tree_paused = false
	ui_active = false
	world_hit = false
	room_joint = ""
	item_tune = {}
	for h in [left_hand, right_hand]:
		var hh: Hand = h
		hh.laser.visible = false
		hh.holding = false
		hh.trigger_down = hh.grip.get_float("trigger") > TRIGGER_ON or hh.grip.is_button_pressed("trigger_click")   # (79) the press that left the room is not a click in the game
		hh.world_click_sent = false
	click_in_ui = false
	call_deferred("_gr_release_all")                    # (83) after the press that is running now (the Leave button) is over
	print("VRBoot: grip tuner room left", (" (" + why + ")") if why != "" else "")


# ------------------------------------------------------------------ the item on the bench

func _gr_clear_item() -> void:
	if gr_item != null and is_instance_valid(gr_item):
		if gr_item.get_parent() != null:
			gr_item.get_parent().remove_child(gr_item)
		gr_item.queue_free()
	gr_item = null
	gr_key = ""
	gr_base = ""
	tuned_base = ""
	item_node = null
	item_hand = null
	_gr_hands_refresh()

# A single-player item scene, prepared the way the multiplayer proxy prepares it (its script replaced, its colliders off), or a plain
# box of the item's size when the game's scene is not there.
func _gr_item_make(key: String, sp_name: String) -> Node3D:
	var path := str(mpi_scenes.get(key, GR_EXTRA_SCENES.get(key, "")))
	var inst: Node3D = null
	if path != "" and ResourceLoader.exists(path):
		var ps := load(path) as PackedScene
		inst = ps.instantiate() as Node3D if ps != null else null
		if inst != null and inst.get_child_count() < 2:
			inst.free()
			inst = null
		if inst != null:
			if mpi_stub == null:
				mpi_stub = GDScript.new()
				mpi_stub.source_code = MPI_STUB_SRC
				mpi_stub.reload()
			var ind: Node = inst.get_child(0)
			ind.set_script(mpi_stub)
			ind.set("itemName", sp_name)
			var br: Node = inst.get_child(1)
			br.set("itemName", sp_name)
			br.set("interactionAlias", "item")
			br.set("interactionAllowed", false)
			for co in inst.find_children("*", "CollisionObject3D", true, false):
				(co as CollisionObject3D).collision_layer = 0
				(co as CollisionObject3D).collision_mask = 0
	if inst == null:
		inst = _gr_box_item(sp_name)
		print("VRBoot: grip room: no scene for '", key, "', a box stands in")
	inst.name = "VRBootRoomItem"
	return inst

# A plain box of the item's size (real metres) for when the game's scene is not there or its box is no good (iteration 97: also the second case).
func _gr_box_item(sp_name: String) -> Node3D:
	var inst := Node3D.new()
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	var dims: Vector3 = (ITEM_GRIP[sp_name] as Array)[0] if ITEM_GRIP.has(sp_name) else (GR_NOMINAL.get(sp_name, Vector3(0.15, 0.08, 0.05)) as Vector3)
	bm.size = dims
	mi.mesh = bm
	inst.add_child(mi)
	inst.name = "VRBootRoomItem"
	return inst

# (iteration 97) A box that can be measured: three sizes that are real numbers and above nothing.
func _gr_box_ok(bb: AABB) -> bool:
	var z := bb.size
	return is_finite(z.x) and is_finite(z.y) and is_finite(z.z) and z.x > 0.000001 and z.y > 0.000001 and z.z > 0.000001

# (iteration 97) How big the model on the bench is (its node scale): the single-player size of the item (the cube root rule, 77); an item with no known
# size gets its longest side to 20 cm; and whatever the rule gives, an item whose longest side would be under 2 cm or over 60 cm is brought to 20 cm too
# (a model whose box is not the whole item - a hidden part, a part far off - made the inverter and the phone "extremely large" before).
func _gr_size_k(bb: AABB, nominal: Vector3) -> float:
	var ws := world_scale
	if not _gr_box_ok(bb):
		return ws * 0.2
	var longest := maxf(bb.size.x, maxf(bb.size.y, bb.size.z))
	var k := ws * 0.2 / longest
	if nominal.x > 0.0 and nominal.y > 0.0 and nominal.z > 0.0:
		# (77) exactly the single-player size: the game's item models are 10 to 15 times bigger than their size on the table, and the
		# old limit (0.1 to 20 times) held them 17 % too big, so the grips set here did not fit the items in the game
		var vol := bb.size.x * bb.size.y * bb.size.z
		k = clampf(ws * pow((nominal.x * nominal.y * nominal.z) / vol, 1.0 / 3.0), ws * 0.0001, ws * 10000.0)
	var lm := longest * k / ws
	if not (lm >= 0.02 and lm <= 0.6):
		print("VRBoot: grip room: the box of the model looked wrong (longest side ", snappedf(lm, 0.001), " m): brought to 20 cm")
		k = ws * 0.2 / longest
	return k

# (iteration 98) The baked hand shape (a GRIP_BASE key) the item's hold starts from. An item held with a hand whose saved grip bends fingers has item_fist
# "tuned" (a shape made at run time from that grip, see _tuned_hand_apply); the baked shape under it is tuned_base. The bench draws its hand from the baked
# shape: with "tuned" it drew none and left the item at its raw scale inside the bench (the "extremely large" inverter and phone).
func _gr_base_shape() -> String:
	if GRIP_BASE.has(item_fist):
		return item_fist
	if GRIP_BASE.has(tuned_base):
		return tuned_base
	print("VRBoot: grip room: the hand shape '", item_fist, "' is not a baked one: the plain fist stands in")
	return "fist"

# (iteration 86) A room entry can be a state of an item ("handsaw~open"): the item's own name and the state.
func _gr_sp_name(key: String) -> String:
	var base := key.get_slice("~", 0)
	return str(MPI_SP_NAME.get(base, base))

func _gr_variant_of(key: String) -> String:
	return key.get_slice("~", 1) if key.contains("~") else ""

# The item on the bench in a state: the hand saw with its blade swung out (the game's own angle). The blade remembers its closed angle.
func _gr_variant_set(inst: Node3D, variant: String, on: bool) -> void:
	if inst == null or variant != "open":
		return                                           # (87) "hand1".."hand4" (the gun's second-hand grips) are no state of the model
	var b := inst.get_node_or_null("handsaw blade") as Node3D
	if b != null:
		if not b.has_meta("rest_y"):
			b.set_meta("rest_y", b.rotation.y)
		b.rotation.y = SAW_BLADE_OPEN if on else float(b.get_meta("rest_y"))
	var pv := inst.get_node_or_null("burner phone pivot") as Node3D
	if pv != null:
		# (97) the phone's flip part swung open, to the angle the game's own animation ends at (the one the game's hold uses, 24_phone.gd)
		if not pv.has_meta("rest_rot"):
			pv.set_meta("rest_rot", pv.rotation)
		var r: Vector3 = pv.get_meta("rest_rot")
		pv.rotation = Vector3(r.x, r.y, r.z + PHONE_OPEN) if on else r

func _gr_select(key: String) -> void:
	tuner_reset_arm = 0.0                              # (81) a half-done "Reset item" does not follow you to another item
	if gr_hold_hand != null:
		_gr_to_bench()
	_gr_clear_item()
	var sp_name := _gr_sp_name(key)
	var variant := _gr_variant_of(key)
	var bkey := key.get_slice("~", 0)
	var side_left: Array = []
	var special := GR_SPECIAL.has(bkey)
	var inst := _gr_special_model(bkey) if special else _gr_item_make(bkey, sp_name)
	gr_root.add_child(inst)
	inst.scale = Vector3.ONE * world_scale
	var bb := _item_local_aabb(inst)
	if not special and not _gr_box_ok(bb):
		# (97) the model has nothing to measure (no visible mesh, or a broken box): a box of the item's size stands in, never the raw model (10 to 15 times too big)
		print("VRBoot: grip room: '", sp_name, "' has no usable box (", bb, "): a box stands in")
		gr_root.remove_child(inst)
		inst.free()
		inst = _gr_box_item(sp_name)
		gr_root.add_child(inst)
		inst.scale = Vector3.ONE * world_scale
		bb = _item_local_aabb(inst)
	var nominal: Vector3 = (ITEM_GRIP[sp_name] as Array)[0] if ITEM_GRIP.has(sp_name) else (GR_NOMINAL.get(sp_name, Vector3.ZERO) as Vector3)
	var k := world_scale
	if special:
		k = world_scale * float(inst.get_meta("kk", 1.0))
	else:
		k = _gr_size_k(bb, nominal)
	gr_ws = world_scale                                 # (97) the world size this item was sized at: the bench keeps the item's size against the hand from it (_gr_item_local)
	gr_k0 = k
	inst.scale = Vector3.ONE * k
	var side_aware := GR_SIDE_AWARE.has(sp_name) and not special
	item_hand = right_hand if (sp_name == "jammer" or side_aware) else null     # (87) the jammer's hold (like a tablet, by its edge) needs a hand; (96) so does the inverter's (dial side) and the phone's (screen side)
	var keep := grip_size_match
	grip_size_match = true                              # the room always sets the grip for the single-player size
	if special:
		_gr_special_setup(bkey, "right", inst)
	else:
		_item_hold_begin(inst, sp_name)
		if side_aware:
			item_hand = left_hand                        # (96) the left hand's own hold of it (dial / screen side, then the mirror image) ...
			_item_hold_begin(inst, sp_name)
			side_left = [item_rb, item_grasp]
			item_hand = right_hand
			_item_hold_begin(inst, sp_name)              # ... and the right hand's again: the bench starts from that
	grip_size_match = keep
	if side_aware:
		item_hand = null
	var jam_left: Array = []
	if sp_name == "jammer":
		item_hand = null
		tab_hand = null
		item_fist = "tab"
		var rb_r := item_rb
		var g_r := item_grasp
		_jm_tab_hold(item_loc, true)                    # the left hand holds the other edge
		jam_left = [item_rb, item_grasp]
		item_rb = rb_r
		item_grasp = g_r
	var base_fist := _gr_base_shape()                   # (98) the baked shape, never "tuned" (see _gr_base_shape)
	gr_hv = {"name": item_name, "from": item_from, "scale": item_scale, "loc": item_loc, "grasp": item_grasp, "shift": item_shift, "fist": base_fist, "rb": item_rb}
	gr_hb = {"right": [item_rb, item_grasp]}
	if special:
		_gr_special_setup(bkey, "left", inst)
		gr_hb["left"] = [item_rb, item_grasp]
		_gr_special_setup(bkey, "right", inst)
	else:
		gr_hb["left"] = side_left if not side_left.is_empty() else (jam_left if not jam_left.is_empty() else _item_left_hold(item_name, item_rb, item_grasp, item_loc.get_center()))
	gr_base = base_fist
	_grips_load()
	tuner_key = _grip_key(sp_name) + (("~" + variant) if variant != "" else "")
	var entry := _tune_entry(tuner_key)
	if not entry.has("bones"):
		entry["bones"] = {}
	item_tune = _gr_edit_tune()
	tuned_base = gr_base if GRIP_BASE.has(gr_base) else ""
	gr_root.remove_child(inst)
	gr_bench.add_child(inst)
	gr_item = inst
	_gr_variant_set(inst, variant, true)               # (86) the state shows after the hold was worked out on the plain item (as in the game)
	gr_key = key
	gr_sel_item_key = key
	room_joint = ""
	gr_mesh_key = ""
	gr_dirty = true
	_gr_items_refresh()
	_tuner_refresh()
	_gr_refresh()
	_gr_hands_refresh()
	print("VRBoot: grip room: '", sp_name, "' on the bench (hand shape ", gr_base, ", item ", (bb.size * k / world_scale).snapped(Vector3.ONE * 0.001), " m)")

# ---- (77) the shotgun and the paper letter

# The model of the shotgun or the paper letter: a node in its own units with its size in real metres per unit in the meta "kk".
# The shotgun is the game's own (copied from the gun in the scene and kept in a file for the times it is not there), else a stand-in;
# the paper letter is a plain sheet of the usual size (the game's paper only exists while a letter is in play).
func _gr_special_model(key: String) -> Node3D:
	var inst: Node3D = null
	if key == "shotgun":
		inst = _gr_gun_cached()
		if inst == null:
			_gr_gun_preload()                              # (80) the game's own gun, read in the background: swapped in when it is there
			inst = _gr_gun_copy()                          # meanwhile: the live gun (a round is running) else the stand-in
		if inst == null:
			inst = _gr_gun_standin()
	elif key == "pills" or key == "pill cap":
		inst = _gr_pill_model(key == "pill cap")
	else:
		inst = Node3D.new()
		var sheet := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(GR_PAPER_M.x, GR_PAPER_M.y, 0.003)
		sheet.mesh = bm
		var pm := StandardMaterial3D.new()
		pm.albedo_color = Color(0.93, 0.9, 0.78)
		pm.roughness = 0.9
		sheet.material_override = pm
		inst.add_child(sheet)
		var bar := MeshInstance3D.new()                  # a dark bar near the top edge shows which way up and which side is the front
		var bbm := BoxMesh.new()
		bbm.size = Vector3(GR_PAPER_M.x * 0.62, 0.022, 0.0036)
		bar.mesh = bbm
		bar.position = Vector3(0.0, GR_PAPER_M.y * 0.5 - 0.045, 0.0)
		var dm := StandardMaterial3D.new()
		dm.albedo_color = Color(0.25, 0.1, 0.1)
		bar.material_override = dm
		inst.add_child(bar)
		inst.set_meta("kk", 1.0)
	inst.name = "VRBootRoomItem"
	return inst

# (iteration 91) The pill bottle (or just its cap) on the bench: the game's own mesh while the bathroom's bottle is in the scene, else a stand-in of
# the same measures (a body, a label band and a wider cap), in the bottle's own model units (see PILL_BB), "kk" metres a unit.
func _gr_pill_model(cap_only: bool) -> Node3D:
	var inst := Node3D.new()
	if pill_node != null and is_instance_valid(pill_node) and pill_node.mesh != null:
		var mats: Array = []
		for i in pill_node.mesh.get_surface_count():
			mats.append(pill_node.get_active_material(i))
		if not cap_only:
			inst.add_child(_pill_part(pill_node.mesh, mats, [0, 2]))
		inst.add_child(_pill_part(pill_node.mesh, mats, [1]))
	else:
		if not cap_only:
			var body := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = PILL_BODY_R
			cm.bottom_radius = PILL_BODY_R
			cm.height = PILL_BODY_H
			cm.radial_segments = 24
			body.mesh = cm
			body.position = Vector3(0.0, PILL_BODY_H * 0.5, 0.0)
			var bm := StandardMaterial3D.new()
			bm.albedo_color = Color(0.82, 0.44, 0.10)
			bm.roughness = 0.6
			body.material_override = bm
			body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			inst.add_child(body)
			var lab := MeshInstance3D.new()
			var lm := CylinderMesh.new()
			lm.top_radius = PILL_BODY_R * 1.01
			lm.bottom_radius = PILL_BODY_R * 1.01
			lm.height = 1.9
			lm.radial_segments = 24
			lab.mesh = lm
			lab.position = Vector3(0.0, 1.84, 0.0)
			var lmat := StandardMaterial3D.new()
			lmat.albedo_color = Color(0.9, 0.88, 0.8)
			lmat.roughness = 0.9
			lab.material_override = lmat
			lab.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			inst.add_child(lab)
		var cap := MeshInstance3D.new()
		var cpm := CylinderMesh.new()
		cpm.top_radius = PILL_CAP_R
		cpm.bottom_radius = PILL_CAP_R
		cpm.height = PILL_CAP_BB.size.y
		cpm.radial_segments = 24
		cap.mesh = cpm
		cap.position = Vector3(0.0, PILL_CAP_BB.position.y + PILL_CAP_BB.size.y * 0.5, 0.0)
		var cmat := StandardMaterial3D.new()
		cmat.albedo_color = Color(0.92, 0.92, 0.9)
		cmat.roughness = 0.5
		cap.material_override = cmat
		cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		inst.add_child(cap)
	inst.set_meta("kk", PILL_KK)
	return inst

# A copy of the meshes of the game's shotgun that are showing now, in the gun's own units (barrel +Y, up +Z); null when the gun is not
# in the scene. Kept in a file the first time so that the room has the real gun at other times too (best effort).
func _gr_gun_copy() -> Node3D:
	if gun_main == null or not is_instance_valid(gun_main):
		return null
	var top: Node = gun_src if (gun_src != null and is_instance_valid(gun_src)) else gun_main
	var meshes: Array = []
	_collect_meshes(top, meshes)
	var root := Node3D.new()
	var inv := gun_main.global_transform.affine_inverse()
	var n := 0
	for o in meshes:
		var mi: MeshInstance3D = o
		if mi.mesh == null or not _gun_part_vis(mi):
			continue
		var c := MeshInstance3D.new()
		c.mesh = mi.mesh
		c.transform = inv * mi.global_transform
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in mi.mesh.get_surface_count():
			var m := mi.get_active_material(i)
			if m != null:
				c.set_surface_override_material(i, m)
		root.add_child(c)
		n += 1
	if n == 0:
		root.free()
		return null
	root.set_meta("kk", maxf(gun_main.global_transform.basis.x.length(), 0.0001) / maxf(world_scale, 0.0001))
	return root

# (80) The game's own shotgun, read from the game's scene file: the parts the game shows on its gun (the hidden dealer hands, the spare
# copy of the gun and the muzzle flash stay out), each one's transform relative to the gun's node, in the gun's own units (barrel +Y, up +Z).
# "gk" = game units per model unit of the gun, "kk" = real metres per model unit at the table's size.
func _gr_gun_from_state(ps: PackedScene, gun_path: String, per_metre: float) -> Node3D:
	if ps == null:
		return null
	var st := ps.get_state()
	var local := {}
	var shown := {}
	var par := {}
	var glob := {}
	var parts: Array = []                                # [path, node index]
	for i in st.get_node_count():
		var p := str(st.get_node_path(i))               # "." for the root, "./a/b" for the rest
		if p == ".":
			p = ""
		elif p.begins_with("./"):
			p = p.substr(2)
		var xf := Transform3D.IDENTITY
		var vis := true
		for j in st.get_node_property_count(i):
			var pn := str(st.get_node_property_name(i, j))
			if pn == "transform":
				xf = st.get_node_property_value(i, j)
			elif pn == "visible":
				vis = bool(st.get_node_property_value(i, j))
		var pp := p.get_base_dir() if p.contains("/") else ""
		par[p] = pp
		local[p] = xf
		shown[p] = vis
		glob[p] = (glob[pp] if glob.has(pp) else Transform3D.IDENTITY) * xf
		if p.begins_with(gun_path + "/") and str(st.get_node_type(i)) == "MeshInstance3D":
			parts.append([p, i])
	if not glob.has(gun_path):
		return null
	var inv: Transform3D = (glob[gun_path] as Transform3D).affine_inverse()
	var root := Node3D.new()
	for pr in parts:
		var path := str(pr[0])
		var i := int(pr[1])
		var ok := true
		var x := path
		while x != gun_path and x != "":
			if not bool(shown.get(x, true)) or x.get_file().begins_with("muzzle flash"):
				ok = false
				break
			x = str(par.get(x, ""))
		if not ok:
			continue
		var c := MeshInstance3D.new()
		c.name = path.get_file()
		var has_mesh := false
		for j in st.get_node_property_count(i):
			var pn := str(st.get_node_property_name(i, j))
			var v = st.get_node_property_value(i, j)
			if pn == "mesh" and v is Mesh:
				c.mesh = v
				has_mesh = true
			elif pn == "material_override" and v is Material:
				c.material_override = v
			elif pn.begins_with("surface_material_override/") and v is Material and c.mesh != null:
				var si := int(pn.get_slice("/", 1))
				if si < c.mesh.get_surface_count():
					c.set_surface_override_material(si, v)
		if not has_mesh:
			c.free()
			continue
		c.transform = inv * (glob[path] as Transform3D)
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(c)
	if root.get_child_count() == 0:
		root.free()
		return null
	var gk := maxf((glob[gun_path] as Transform3D).basis.x.length(), 0.0001)
	root.set_meta("gk", gk)
	root.set_meta("kk", gk / maxf(per_metre, 0.0001))
	return root

# The gun kept in the file (user data) by an earlier read of the game's scene; null when there is none (or it is empty).
func _gr_gun_cached() -> Node3D:
	var inst: Node3D = null
	if gr_gun_mem != null and is_instance_valid(gr_gun_mem):
		inst = gr_gun_mem.duplicate() as Node3D
		inst.set_meta("gk", gr_gun_mem.get_meta("gk", 1.0))
	elif ResourceLoader.exists(gr_gun_cache):
		var ps := load(gr_gun_cache) as PackedScene
		inst = ps.instantiate() as Node3D if ps != null else null
	if inst == null:
		return null
	if inst.get_child_count() == 0:
		inst.free()
		return null
	inst.set_meta("kk", float(inst.get_meta("gk", 1.0)) / maxf(scale_big, 0.0001))   # the size follows the table's size setting
	return inst

# Starts reading the game's scene in the background (reading it in one go would hold the frames for seconds): when it is in,
# _gr_gun_poll builds the gun from it, keeps it in the cache file and swaps it onto the bench.
func _gr_gun_preload() -> void:
	if gr_gun_state != "" or (gr_gun_mem != null and is_instance_valid(gr_gun_mem)) or ResourceLoader.exists(gr_gun_cache):
		return
	if not ResourceLoader.exists(gr_gun_scene):
		gr_gun_state = "failed"
		print("VRBoot: grip room: the game's own gun is not at hand (no scene), the stand-in stays")
		return
	if ResourceLoader.load_threaded_request(gr_gun_scene, "PackedScene", true) != OK:
		gr_gun_state = "failed"
		print("VRBoot: grip room: could not start reading the game's gun, the stand-in stays")
		return
	gr_gun_state = "loading"
	gr_gun_t0 = Time.get_ticks_msec()
	print("VRBoot: grip room: reading the game's own gun in the background")

func _gr_gun_poll() -> void:
	if gr_gun_state != "loading":
		return
	var stt := ResourceLoader.load_threaded_get_status(gr_gun_scene)
	if stt == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		return
	if stt != ResourceLoader.THREAD_LOAD_LOADED:
		gr_gun_state = "failed"
		print("VRBoot: grip room: reading the game's gun failed (", stt, "), the stand-in stays")
		return
	var ps := ResourceLoader.load_threaded_get(gr_gun_scene) as PackedScene
	var root := _gr_gun_from_state(ps, GR_GUN_NODE, scale_big)
	ps = null
	if root == null:
		gr_gun_state = "failed"
		print("VRBoot: grip room: the game's scene has no gun at ", GR_GUN_NODE, ", the stand-in stays")
		return
	var n := root.get_child_count()
	for c in root.get_children():
		c.owner = root
	var pk := PackedScene.new()
	var saved := false
	if pk.pack(root) == OK:
		DirAccess.make_dir_recursive_absolute(gr_gun_cache.get_base_dir())
		saved = ResourceSaver.save(pk, gr_gun_cache) == OK
	if gr_gun_mem != null and is_instance_valid(gr_gun_mem):
		gr_gun_mem.free()
	gr_gun_mem = root                                  # kept (not in the tree) so that this session has it even where the file could not be written
	gr_gun_state = "done"
	print("VRBoot: grip room: the game's own gun is in (", n, " parts, ", Time.get_ticks_msec() - gr_gun_t0, " ms, kept: ", saved, ")")
	if gr_key.get_slice("~", 0) == "shotgun" and gr_hold_hand == null and (gr_grab["left"] as Dictionary).is_empty() and (gr_grab["right"] as Dictionary).is_empty():
		_gr_select(gr_key)

# A shotgun of plain boxes in the gun's units (the neck of the stock at GUN_MODEL_GRIP, the muzzle at GUN_MODEL_MUZZLE).
func _gr_gun_standin() -> Node3D:
	var root := Node3D.new()
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color(0.12, 0.12, 0.13)
	metal.metallic = 0.3
	metal.roughness = 0.55
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.3, 0.17, 0.09)
	wood.roughness = 0.85
	# [size, centre, material] (x right, y along the barrel, z up)
	var parts := [
		[Vector3(0.34, 7.0, 0.34), Vector3(0.0, 3.3, 0.45), metal],          # barrel
		[Vector3(0.3, 5.2, 0.3), Vector3(0.0, 2.7, 0.0), metal],             # magazine tube
		[Vector3(0.62, 1.9, 0.52), Vector3(0.0, 2.3, 0.05), wood],           # pump
		[Vector3(0.62, 2.6, 0.82), Vector3(0.0, -0.4, 0.3), metal],          # receiver
		[Vector3(0.52, 5.2, 0.9), Vector3(0.0, -5.6, 0.15), wood],           # stock
		[Vector3(0.44, 0.8, 1.2), Vector3(0.0, -2.86, -0.5), wood],          # the neck of the stock
	]
	for p in parts:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = p[0]
		mi.mesh = bm
		mi.position = p[1]
		mi.material_override = p[2]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
	root.set_meta("kk", GR_GUN_KK)
	return root

# The hold variables for the shotgun / the paper letter on the bench or in a hand (side), set the way _item_hold_begin sets them for an
# item, so that the bench, the hold for a try and the game's own hold maths (_item_hold_xf) are the same ones.
func _gr_special_setup(key: String, side: String, inst: Node3D) -> void:
	item_name = key
	item_from = inst.global_transform
	item_scale = Vector3.ONE * (world_scale * float(inst.get_meta("kk", 1.0)))
	var bb := _item_local_aabb(inst)
	if bb.size.x < 0.0:
		bb = AABB(Vector3(-0.5, -0.5, -0.5), Vector3.ONE)
	item_loc = bb
	item_fist = "fist"
	inv_dealer = false
	dealer_sp = {}
	dealer_key = ""
	if key == "shotgun":
		item_rb = GUN_TO_HAND                            # model +Y (barrel) -> hand -Z, model +Z (up) -> hand +Y
		item_grasp = GUN_MODEL_GRIP
		item_shift = Vector3.ZERO                        # the neck of the stock in the middle of the closed fist
	elif key == "pills" or key == "pill cap":
		var pk := _pill_spec_hold(key, side)             # (91) the same maths the game's hold uses (42_pills.gd, _pill_hold_xf)
		item_rb = pk[0]
		item_grasp = pk[1]
		item_shift = Vector3.ZERO
		item_loc = PILL_BB if key == "pills" else PILL_CAP_BB
	else:
		var left := side == "left"
		item_rb = Basis(Vector3(0.0, 0.0, -1.0 if left else 1.0), Vector3(0.0, 1.0, 0.0), Vector3(1.0 if left else -1.0, 0.0, 0.0))
		item_grasp = Vector3((-1.0 if left else 1.0) * GR_PAPER_M.x * PP_FIST_ALONG, -(GR_PAPER_M.y * 0.5 - PP_FIST_IN_M), 0.0)
		item_shift = Vector3(PP_FIST_HOLE.x, PP_FIST_HOLE.y, PP_FIST_HOLE.z) - ITEM_FIST_HOLE

# (77) The grip the room edits now: the right hand's, or the left hand's own (a copy of the right's the first time it is asked for).
func _gr_edit_tune() -> Dictionary:
	var t := _tune_entry(tuner_key)
	tuner_side = gr_side
	if gr_side == "left":
		if not t.has("left"):
			t["left"] = _tune_copy(t)
		if not (t["left"] as Dictionary).has("bones"):
			(t["left"] as Dictionary)["bones"] = {}
		return t["left"]
	return t

func _gr_set_side(side: String) -> void:
	if gr_hold_hand != null or gr_item == null:
		return
	gr_side = side
	item_tune = _gr_edit_tune()
	gr_mesh_key = ""
	_gr_changed()

# Where the item stands on the bench, in the hand's grip frame (the same maths as _item_hold_xf).
func _gr_item_local() -> Transform3D:
	var hole := ITEM_FIST_HOLE + item_shift
	var tk := 1.0
	var tb := Basis.IDENTITY
	if not item_tune.is_empty():
		hole += item_tune.get("pos", Vector3.ZERO) as Vector3
		tk = float(item_tune.get("scale", 1.0))
		tb = _tune_basis(item_tune.get("rot", Vector3.ZERO) as Vector3, false)
	var bh := _gr_base_hold()
	# (97) the item's size against the hand is the one it was sized at (the bench's own scale follows the world size, so the item must not be divided by the
	# live one), and it is the bench's own number: the single-player / multiplayer hold code writes item_scale for its own items while the room is open
	var isc: Vector3 = (gr_hv["scale"] as Vector3) if (not gr_hv.is_empty() and gr_hold_hand == null) else item_scale
	var bl := tb * (bh[0] as Basis) * Basis.from_scale(isc / gr_ws * tk)
	return Transform3D(bl, hole - bl * (bh[1] as Vector3))

# (78) The item's base turn and fist point on the bench. The bench is always built as a RIGHT hand; for the left hand's grip it is turned into
# its mirror image (_gr_bench_xf), so a left hand holds the real item there. The item stands in the bench's own frame as the mirror image of
# what the left hand holds (the game's _item_hold_begin), flipped back by the mirror of the bench. The shotgun and the letter are the same
# either way round.
func _gr_base_hold() -> Array:
	if gr_hb.is_empty():
		return [item_rb, item_grasp]
	var hb: Array = gr_hb["left" if (gr_side == "left" and gr_hb.has("left")) else "right"]
	if gr_side == "left" and gr_hb.has("left"):
		return [Basis.from_scale(Vector3(-1.0, 1.0, 1.0)) * (hb[0] as Basis), hb[1]]
	return hb

# (83) Where the bench stands without the whole hand + gun turn: the controller's own frame (the aim line is drawn in it).
func _gr_bench_base_xf() -> Transform3D:
	var bs := Basis(Vector3.UP, deg_to_rad(gr_yaw)) * gr_face * Basis.from_scale(Vector3(-1.0 if gr_side == "left" else 1.0, 1.0, 1.0) * gr_zoom * world_scale)
	return Transform3D(bs, gr_bench_pos)

# (83) The shotgun's whole hand + gun turn and shift (the tune's "arot" about the fist point, then "apos"), in the grip frame (real metres, a right hand;
# the left hand's bench is the mirror image). The hand and the gun on the bench are turned and moved together by it.
func _gr_asm_local() -> Transform3D:
	if gr_hold_hand != null or item_tune.is_empty():                  # (97) every item has the whole palm turn (it was the gun's alone)
		return Transform3D.IDENTITY
	var a := _tune_basis(item_tune.get("arot", Vector3.ZERO) as Vector3, false)
	var piv := ITEM_FIST_HOLE
	return Transform3D(a, piv + (item_tune.get("apos", Vector3.ZERO) as Vector3) - a * piv)

func _gr_bench_xf() -> Transform3D:
	return _gr_bench_base_xf() * _gr_asm_local()

# (83) The aim line: the line the controller points along (its forward direction), through the muzzle of the gun on the bench. The barrel lies along it
# when the gun points exactly where the controller points. A picture to compare with only: it changes nothing.
func _gr_aim_update() -> void:
	if gr_aim == null:
		return
	var on := tuner_aimline and _is_gun_key(tuner_key) and gr_hold_hand == null and gr_item != null and not item_tune.is_empty()
	gr_aim.visible = on
	if not on:
		return
	var base := _gr_bench_base_xf()
	var muzzle: Vector3 = _gr_bench_xf() * (_gr_item_local() * GUN_MODEL_MUZZLE)
	var d := -base.basis.z.normalized()
	var k := world_scale * gr_zoom
	var bx := Vector3.UP.cross(d)
	if bx.length() < 0.01:
		bx = Vector3.RIGHT
	bx = bx.normalized()
	var by := d.cross(bx).normalized()
	var len := GR_AIM_LEN_M * k
	gr_aim.global_transform = Transform3D(Basis(bx * (GR_AIM_THICK_M * k), by * (GR_AIM_THICK_M * k), d * len), muzzle + d * (len * 0.3))

func _gr_pose_q() -> Array:
	return _rig_pose_q(GRIP_BASE[gr_base], item_tune["adj"], item_tune["bones"] as Dictionary)

# The bench's hand, handles and item for the values now.
func _gr_refresh() -> void:
	gr_dirty = false
	if gr_bench == null:
		return
	gr_bench.global_transform = _gr_bench_xf()
	gr_bench.visible = gr_hold_hand == null
	_gr_aim_update()
	if gr_item != null and gr_hold_hand == null and not gr_hv.is_empty():
		gr_item.transform = _gr_item_local()            # (98) the item stands where the bench puts it even when no hand can be drawn: never at its raw scale
	if gr_item == null or gr_base == "" or not GRIP_BASE.has(gr_base) or item_tune.is_empty() or gr_hold_hand != null:
		return
	var q := _gr_pose_q()
	var mk := str(item_tune["adj"]) + str(item_tune["bones"]) + gr_base
	if mk != gr_mesh_key:
		gr_mesh_key = mk
		var arr := _rig_arrays(q, false)
		var m := gr_hand_mi.mesh as ArrayMesh
		m.clear_surfaces()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		gr_hand_mi.set_surface_override_material(0, gr_hand_mat)
		var g := _rig_fk(q)
		for nm in gr_handles:
			(gr_handles[nm] as Node3D).position = _rig_to_grip(_rig_handle_rig(g, str(nm)))
	gr_item.transform = _gr_item_local()
	_gr_hands_info()
	_gr_handles_color()

func _gr_handles_color() -> void:
	var held := {}
	for side in gr_grab:
		var gs: Dictionary = gr_grab[side]
		if str(gs.get("kind", "")) == "joint":
			held[str(gs["bone"])] = true
	var near := {}
	for side in gr_touch:
		if str(gr_touch[side]) != "":
			near[str(gr_touch[side])] = true
	for nm in gr_handles:
		var st := "normal"
		if held.has(nm):
			st = "held"
		elif near.has(nm) or gr_ptr_handle == nm:
			st = "near"
		elif room_joint == nm:
			st = "picked"
		(gr_handles[nm] as MeshInstance3D).material_override = gr_handle_mats[st]

func _gr_items_refresh() -> void:
	for k in gr_item_btns:
		var b: Button = gr_item_btns[k]
		var sel: bool = str(k) == gr_key or (str(k).begins_with("shotgun~hand") and gr_key.begins_with("shotgun~hand"))
		var nm := ""
		for it in GR_ITEMS:
			if str(it[0]) == str(k):
				nm = str(it[1])
		b.text = ("> " + nm + " <") if sel else nm
		if sel:
			b.add_theme_stylebox_override("normal", _box(UI_WHITE, UI_WHITE, 3))
			b.add_theme_color_override("font_color", UI_BLACK)
		else:
			b.remove_theme_stylebox_override("normal")
			b.remove_theme_color_override("font_color")
	var holding := gr_hold_hand != null
	(gr_hand_btns[0] as Button).text = "Back to bench" if holding else "Hold: left hand"
	(gr_hand_btns[1] as Button).text = "Back to bench" if holding else "Hold: right hand"
	gr_zoom_btn.text = "Size: x%.1f" % gr_zoom
	gr_balls_btn.text = "Balls: shown" if gr_balls else "Balls: hidden"
	if gr_joint_title != null:
		gr_joint_title.text = "JOINT: " + (_joint_label(room_joint).to_upper() if room_joint != "" else "none picked")
	if gr_side_btn != null:
		gr_side_btn.text = "Editing: LEFT hand" if gr_side == "left" else "Editing: RIGHT hand"
		var own: bool = tuner_key != "" and _tune_entry(tuner_key).has("left")
		gr_side_label.text = "the left hand has its own grip for this item" if own else "the left hand uses the right hand's grip (mirrored)"

# A press on a button of the room's panels (the ids come through 40's _tuner_down as "gr:...").
func _gr_down(id: String) -> void:
	print("VRBoot: room button '", id, "'")
	if id.begins_with("item:"):
		_gr_select(id.substr(5))
		return
	if id.begins_with("hspot:"):
		_gr_select(_gun2_key(int(id.substr(6))))
		return
	match id:
		"leave":
			_gr_leave("Leave button")
		"straight":
			if _is_gun_key(tuner_key) and not item_tune.is_empty():
				_tune_straighten(item_tune)                  # (83) the barrel points straight along the controller; the gun's grip point stays
				gr_dirty = true
				tuned_dirty = true
				tuner_save_t = 0.8
				_tuner_refresh()
		"hclear":
			_gr_hand_clear()
		"hplace":
			_gr_hand_place()
		"hmain":
			_gr_select("shotgun")
		"aimline":
			tuner_aimline = not tuner_aimline
			gr_dirty = true
			_tuner_refresh()
		"zoom":
			var i := GR_ZOOMS.find(gr_zoom)
			gr_zoom = float(GR_ZOOMS[(i + 1) % GR_ZOOMS.size()])
			gr_dirty = true
			_gr_items_refresh()
		"balls":
			_gr_balls_set(not gr_balls)
		"hand:left":
			_gr_hold(left_hand)
		"hand:right":
			_gr_hold(right_hand)
		"side":
			_gr_set_side("right" if gr_side == "left" else "left")
		"lfollow":
			if gr_hold_hand == null and tuner_key != "":
				_tune_entry(tuner_key).erase("left")
				gr_side = "right"
				item_tune = _gr_edit_tune()
				gr_mesh_key = ""
				_gr_changed()
		"l2r":
			if gr_hold_hand == null and tuner_key != "" and _tune_entry(tuner_key).has("left"):
				var te := _tune_entry(tuner_key)
				var lc := _tune_copy(te["left"])
				for k in lc:
					te[k] = lc[k]
				te.erase("left")
				gr_side = "right"
				item_tune = _gr_edit_tune()
				gr_mesh_key = ""
				_gr_changed()
		"jprev", "jnext":
			var names: Array = []
			for di in 5:
				for nm in RIG_DIGITS[TUNE_DIGITS[di]]:
					names.append(str(nm))
			var ci := names.find(room_joint)
			var ni := 0 if ci < 0 else (ci + (1 if id == "jnext" else names.size() - 1)) % names.size()
			room_joint = str(names[ni])
			_gr_changed()
		"jreset":
			if room_joint != "" and not item_tune.is_empty():
				(item_tune["bones"] as Dictionary).erase(room_joint)
				_gr_changed()
		"freset":
			if room_joint != "" and not item_tune.is_empty() and rig_axes.has(room_joint):
				for nm in RIG_DIGITS[str(rig_axes[room_joint]["digit"])]:
					(item_tune["bones"] as Dictionary).erase(nm)
				_gr_changed()

# ---- (iteration 87) the second hand's grips on the gun: "shotgun~hand1" ... "shotgun~hand4" (see 40 _gun2_*)
func _gr_hand_spot() -> int:
	return int(gr_key.substr(12)) if gr_key.begins_with("shotgun~hand") else 0

# A spot back to the main grip (it then does not count: the hand does not take the gun there any more).
func _gr_hand_clear() -> void:
	var n := _gr_hand_spot()
	if n == 0 or gr_hold_hand != null:
		return
	var k := _gun2_key(n)
	grip_tunes.erase(k)
	tuned_dirty = true
	tuner_save_t = 0.8
	_gr_select(k)                                      # shows the (main) grip again as this spot's start
	print("VRBoot: grip room: second-hand spot ", n, " cleared")

# (iteration 90) PUT THE HAND WHERE MY CONTROLLER IS. The gun stands big on the bench; the controller that does not point at the panel is the second
# hand: hold it on the gun where that hand should take it (the zoomed hand and the gun are in one scale, so the controller goes against the big gun
# the way the hand goes against the real one) and press. The grip's position and turn are worked out from the controller's pose against the gun, in
# the same maths as the item grab (_gr_item_set_local); the fingers start as they were and are changed as always. A left controller edits the left
# hand's own grip of this spot (made as a copy of the right one the first time).
func _gr_hand_place() -> void:
	var n := _gr_hand_spot()
	if n == 0 or gr_item == null or not is_instance_valid(gr_item) or gr_hold_hand != null or item_tune.is_empty():
		return
	var ph := _gr_pointer_hand()
	var oh: Hand = right_hand if ph == left_hand else left_hand
	if oh == null or not oh.was_active:
		gr_hpos_label.text = "the free controller is not tracked: hold it near the gun"
		print("VRBoot: grip room: spot ", n, ": the free controller is not tracked - nothing placed")
		return
	if oh.side != gr_side:
		_gr_set_side(oh.side)                            # the grip of the hand that is put on the gun is the one that is edited
	var c := oh.grip.global_transform
	var mir := Vector3(-1.0 if gr_side == "left" else 1.0, 1.0, 1.0) * (gr_zoom * world_scale)
	var hand := Transform3D(c.basis.orthonormalized() * Basis.from_scale(mir), c.origin)    # the bench's hand, put on the controller
	if not _gr_item_set_local(hand.affine_inverse() * gr_item.global_transform):
		gr_hpos_label.text = "too far from the gun: bring the controller onto it"
		print("VRBoot: grip room: spot ", n, ": the controller is too far from the gun - nothing placed")
		oh.grip.trigger_haptic_pulse("haptic", 0.0, 0.3, 0.2, 0.0)
		return
	oh.grip.trigger_haptic_pulse("haptic", 0.0, 0.5, 0.08, 0.0)
	_gr_changed()
	print("VRBoot: grip room: spot ", n, ": hand put where the ", oh.side, " controller is (", _gr_hands_text(), ")")

# The second hand along the gun, toward the muzzle (dir 1) or back: a press moves it GR_HAND_STEP_M. The hand's turn does not change.
func _gr_hand_nudge(dir: int) -> void:
	if _gr_hand_spot() == 0 or gr_item == null or not is_instance_valid(gr_item) or gr_hold_hand != null or item_tune.is_empty():
		return
	var l := _gr_item_local()
	var ax := l.basis.y.normalized()                     # the barrel's direction (toward the muzzle) in the hand's frame
	var d := float(GR_HAND_STEP_M[1 if tuner_fine else 0]) * float(dir)
	if _gr_item_set_local(Transform3D(l.basis, l.origin - ax * d)):
		tuner_save_t = 0.8
		_gr_changed()

# How far ahead of the stock's neck the hand's fist is on the gun (real metres, along the barrel; negative = behind it).
func _gr_hands_along() -> float:
	var l := _gr_item_local()
	var hm := l.affine_inverse() * (ITEM_FIST_HOLE + item_shift)         # the fist's centre in the gun's own units
	return (hm.y - GUN_MODEL_GRIP.y) * l.basis.y.length()

# ... as words ("hand 31 cm ahead of the stock's neck").
func _gr_hands_text() -> String:
	var along := _gr_hands_along()
	var cm := int(roundf(absf(along) * 100.0))
	return "hand %d cm %s the stock's neck" % [cm, "ahead of" if along >= 0.0 else "behind"]

func _gr_hands_info() -> void:
	if gr_hpos_label == null:
		return
	var on := _gr_hand_spot() > 0 and gr_item != null and is_instance_valid(gr_item) and not item_tune.is_empty()
	gr_hpos_label.text = _gr_hands_text() if on else ""

# The panel (only with a second-hand spot on the bench): which spots have a grip, which one is open.
func _gr_hands_refresh() -> void:
	if not gr_panels.has("hands"):
		return
	var n := _gr_hand_spot()
	var on := n > 0 and gr_item != null and is_instance_valid(gr_item)
	var pd: Dictionary = gr_panels["hands"]
	(pd["quad"] as MeshInstance3D).visible = on
	(pd["vp"] as SubViewport).render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	if not on:
		return
	_gr_hands_info()
	var used := 0
	for i in range(1, GUN_HAND_N + 1):
		var has := not _gun2_tune(i, gr_side).is_empty() if i != n else not _tune_is_default(_tune_entry(_gun2_key(i)), _gun2_key(i))
		used += 1 if has else 0
		var b := gr_hspot_btns[i - 1] as Button
		b.text = ("> %d <" % i) if i == n else ("%d  (set)" % i if has else "%d" % i)
		if i == n:
			b.add_theme_stylebox_override("normal", _box(UI_WHITE, UI_WHITE, 3))
			b.add_theme_color_override("font_color", UI_BLACK)
		else:
			b.remove_theme_stylebox_override("normal")
			b.remove_theme_color_override("font_color")
	var mine := not _tune_is_default(_tune_entry(_gun2_key(n)), _gun2_key(n))
	gr_hspot_label.text = "spot %d: %s   (%d of %d spots set)" % [n, "grip set" if mine else "still the main grip - change it to use it", used, GUN_HAND_N]

func _gr_changed() -> void:
	gr_dirty = true
	tuned_dirty = true
	tuner_save_t = 0.8
	_tuner_refresh()
	_gr_items_refresh()
	_gr_hands_refresh()


# ------------------------------------------------------------------ holding it for a try

func _gr_hold(hh: Hand) -> void:
	if gr_item == null:
		return
	if gr_hold_hand != null:
		_gr_to_bench()
		return
	if not hh.was_active:
		return
	for side in ["left", "right"]:
		gr_grab[side] = {}
	gr_bench.remove_child(gr_item)
	gr_root.add_child(gr_item)
	var kh := gr_k0 * world_scale / gr_ws                              # (97) at the world size it is now
	gr_item.scale = Vector3.ONE * kh
	gr_item.global_transform = Transform3D(Basis.from_scale(Vector3.ONE * kh), hh.grip.global_transform.origin)
	item_hand = hh
	item_node = gr_item
	hh.holding = true
	gr_hold_hand = hh
	var keep := grip_size_match
	grip_size_match = true
	if GR_SPECIAL.has(gr_key.get_slice("~", 0)):
		_gr_special_setup(gr_key.get_slice("~", 0), hh.side, gr_item)
	else:
		_gr_variant_set(gr_item, _gr_variant_of(gr_key), false)    # (86) the hold is worked out on the plain item, then the state shows again
		gr_variant_for = _gr_sp_name(gr_key)                       # (97) and the hand holds it with the grip of that state (it used to take the plain item's)
		gr_variant_on = _gr_variant_of(gr_key)
		_item_hold_begin(gr_item, _gr_sp_name(gr_key))
		_gr_variant_set(gr_item, _gr_variant_of(gr_key), true)
	grip_size_match = keep
	item_from = gr_item.global_transform
	item_t = 0.0
	tuned_dirty = true
	tuner_side = "left" if (hh.side == "left" and _tune_entry(tuner_key).has("left")) else "right"
	if item_tune.is_empty():
		item_tune = _tune_side(tuner_key, hh.side)
	gr_bench.visible = false
	_tuner_refresh()
	_gr_items_refresh()

func _gr_to_bench() -> void:
	var hh := gr_hold_hand
	gr_hold_hand = null
	gr_variant_on = ""
	gr_variant_for = ""
	if hh != null:
		hh.holding = false
	item_hand = null
	item_node = null
	if gr_item != null and is_instance_valid(gr_item):
		gr_item.get_parent().remove_child(gr_item)
		gr_bench.add_child(gr_item)
		gr_item.scale = Vector3.ONE * gr_k0
	if not gr_hv.is_empty():
		# (80) the hold variables are the bench's again (the hold in a hand had set the hand's own: the left hand's turn of the item, its
		# hand shape), so that the bench does not apply the left hand's mirroring a second time
		item_name = str(gr_hv["name"])
		item_from = gr_hv["from"]
		item_scale = gr_hv["scale"]
		item_loc = gr_hv["loc"]
		item_grasp = gr_hv["grasp"]
		item_shift = gr_hv["shift"]
		item_fist = str(gr_hv["fist"])
		item_rb = gr_hv["rb"]
		inv_dealer = false
		dealer_sp = {}
		dealer_key = ""
		tab_hand = null
	tuned_base = gr_base if GRIP_BASE.has(gr_base) else ""
	item_tune = _gr_edit_tune()
	gr_mesh_key = ""
	gr_dirty = true
	gr_bench.visible = true
	_tuner_refresh()
	_gr_items_refresh()
	_gr_refresh()


# ------------------------------------------------------------------ the frame

# Every frame while the room is open (vr_boot.gd): only the hands, the panels and the bench run; nothing of the game does.
# (iteration 90) Every text of the room's panels fits its place (a new text or size is fitted once).
func _gr_fit_all() -> void:
	for pn in gr_panels:
		_ui_fit_tree((gr_panels[pn] as Dictionary)["vp"] as Node)

# (97) The world size changed while the room is open (the game's scene change, a size gesture): the panels, the bench and the item were all made for the old
# size, so they are laid out again. Returns true when it did.
func _gr_world_check() -> bool:
	if gr_item == null or absf(world_scale - gr_ws) <= gr_ws * 0.0005:
		return false
	print("VRBoot: grip room: the world size changed (", snappedf(gr_ws, 0.001), " -> ", snappedf(world_scale, 0.001), "): the room is laid out again")
	var again := gr_key
	_gr_place()
	_gr_select(again)
	return true

func _gr_frame(delta: float) -> void:
	_gr_world_check()
	_gr_fit_all()
	_update_hand_poses()
	_update_hand_grade(delta)
	_gr_gun_poll()
	_gr_buttons()
	_gr_tick(delta)
	_tuner_tick(delta)
	_gr_pointer()
	_gr_laser()
	if pause_mat != null:
		for pn in gr_panels:
			var m = (gr_panels[pn] as Dictionary).get("mat")
			if m != null:
				for sp in ["bcs", "aces_on", "retro"]:
					(m as ShaderMaterial).set_shader_parameter(sp, pause_mat.get_shader_parameter(sp))

func _gr_pointer_hand() -> Hand:
	if gr_hold_hand != null:
		var o: Hand = right_hand if gr_hold_hand == left_hand else left_hand
		return o if o.was_active else null
	if active_hand != null and active_hand.was_active:
		return active_hand
	if right_hand.was_active:
		return right_hand
	return left_hand if left_hand.was_active else null

func _gr_buttons() -> void:
	for h in [left_hand, right_hand]:
		var hh: Hand = h
		if not hh.was_active:
			continue
		var c := hh.grip
		var trig := c.get_float("trigger")
		var down := trig > TRIGGER_ON or (hh.trigger_down and trig > TRIGGER_OFF) or c.is_button_pressed("trigger_click")
		if down and not hh.trigger_down:
			if hh != gr_hold_hand:
				active_hand = hh
				_gr_pointer()
				_gr_trigger(true)
		elif not down and hh.trigger_down:
			_gr_trigger(false)
		hh.trigger_down = down
		hh.ax_down = c.is_button_pressed("ax_button")
		var by := c.is_button_pressed("by_button")
		if by != hh.by_down:
			hh.by_down = by
			if by:
				if gr_hold_hand != null:
					_gr_to_bench()
				else:
					_gr_leave(hh.side + " B/Y button")
					return
		var mb := c.is_button_pressed("menu_button")
		if mb != hh.menu_down:
			hh.menu_down = mb
			if mb:
				_gr_leave(hh.side + " menu button")
				return

func _gr_push_button(pn: String, pressed: bool) -> void:
	if not gr_panels.has(pn):
		return
	var pd: Dictionary = gr_panels[pn]
	var last: Vector2 = pd["last"]
	if last.x < 0.0:
		if pressed:
			return
		last = GR_OFF_PX                               # (83) a release is always sent, also when the laser has left the panel: see _gr_release_all
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = pressed
	ev.position = last
	ev.global_position = last
	ev.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	(pd["vp"] as SubViewport).push_input(ev, true)

# (83) A press that is never released leaves the panel's viewport holding the button it hit, and the viewport then sends the
# next press to that same button. That was the bug "a click on an item closes the room": the press on "Leave the room" closes
# the room before the trigger release comes, so the release never reached the panel, and the first click of the next visit
# went to "Leave" again (and the same with a laser that left the panel before the release: the next click fired the old
# button). Every panel gets a release now when the room opens and after it closes, and a release is never dropped.
func _gr_release_all() -> void:
	for pn in gr_panels:
		var vp = (gr_panels[pn] as Dictionary).get("vp")
		if vp == null or not is_instance_valid(vp):
			continue
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = false
		ev.position = GR_OFF_PX
		ev.global_position = GR_OFF_PX
		ev.button_mask = 0
		(vp as SubViewport).push_input(ev, true)
	gr_press_panel = ""

# The trigger: a press on a panel's button, or picks the handle the laser is on.
func _gr_trigger(pressed: bool) -> void:
	if pressed:
		print("VRBoot: room trigger ", active_hand.side if active_hand != null else "?", " panel='", gr_ptr_panel, "' handle='", gr_ptr_handle, "'",
			"" if gr_ptr_panel == "" else ("  (the laser has not moved over it yet)" if (gr_panels[gr_ptr_panel] as Dictionary)["last"].x < 0.0 else ""))
		if gr_press_panel != "":
			_gr_push_button(gr_press_panel, false)            # (83) a press that is still open is closed first
			gr_press_panel = ""
		if gr_ptr_panel != "":
			gr_press_panel = gr_ptr_panel
			_gr_push_button(gr_press_panel, true)
		elif gr_ptr_handle != "":
			room_joint = gr_ptr_handle
			_gr_changed()
	elif gr_press_panel != "":
		_gr_push_button(gr_press_panel, false)
		gr_press_panel = ""

func _gr_push_motion(pn: String, hit: Vector2) -> void:
	var pd: Dictionary = gr_panels[pn]
	var px := hit * (pd["px"] as Vector2)
	var last: Vector2 = pd["last"]
	if last.distance_to(px) > 0.4:
		var ev := InputEventMouseMotion.new()
		ev.position = px
		ev.global_position = px
		if last.x >= 0.0:
			ev.relative = px - last
		pd["last"] = px
		(pd["vp"] as SubViewport).push_input(ev, true)

func _gr_leave_panel(pn: String) -> void:
	var pd: Dictionary = gr_panels[pn]
	if (pd["last"] as Vector2).x < 0.0:
		return
	var ev := InputEventMouseMotion.new()
	ev.position = Vector2(-50, -50)
	ev.global_position = ev.position
	pd["last"] = NO_HIT
	(pd["vp"] as SubViewport).push_input(ev, true)

# The laser of the pointing hand: the nearest panel, or the nearest handle on the hand.
func _gr_pointer() -> void:
	var h := _gr_pointer_hand()
	ui_active = false
	world_hit = false
	gr_ptr_panel = ""
	gr_ptr_handle = ""
	gr_ptr_dist = INF
	if h == null:
		for pn in gr_panels:
			_gr_leave_panel(str(pn))
		return
	var best := INF
	var best_hit := Vector3(-1.0, -1.0, INF)
	for pn in gr_panels:
		var pd: Dictionary = gr_panels[pn]
		if not (pd["quad"] as MeshInstance3D).visible:
			continue                                     # (86) the off-hand panel is only there with the shotgun
		var hit := _ray_quad(h.ray_o, h.ray_d, (pd["quad"] as MeshInstance3D).global_transform, (pd["world"] as Vector2) * world_scale)
		if hit.x >= 0.0 and hit.z < best:
			best = hit.z
			best_hit = hit
			gr_ptr_panel = str(pn)
	if gr_hold_hand == null and gr_balls:
		var rad := GR_HANDLE_R * gr_zoom * world_scale * 1.6
		for nm in gr_handles:
			var c := (gr_handles[nm] as Node3D).global_position
			var t := (c - h.ray_o).dot(h.ray_d)
			if t <= 0.0 or t >= best:
				continue
			if (h.ray_o + h.ray_d * t - c).length() < rad:
				best = t
				gr_ptr_handle = str(nm)
				gr_ptr_panel = ""
	for pn in gr_panels:
		if str(pn) == gr_ptr_panel:
			_gr_push_motion(str(pn), Vector2(best_hit.x, best_hit.y))
		else:
			_gr_leave_panel(str(pn))
	if gr_ptr_panel != "":
		ui_active = true
	gr_ptr_dist = best
	last_panel_dist = best

func _gr_laser() -> void:
	var ph := _gr_pointer_hand()
	for h in [left_hand, right_hand]:
		var hh: Hand = h
		var busy := not (gr_grab[hh.side] as Dictionary).is_empty() or hh == gr_hold_hand
		if not hh.was_active or busy:
			hh.laser.visible = false
			continue
		var is_active := hh == ph
		var length := LASER_IDLE_M * world_scale * (1.0 if is_active else 0.3)
		var tint := Color(0.5, 0.5, 0.55)
		if is_active:
			tint = Color(0.85, 0.85, 0.85)
			if gr_ptr_dist < INF:
				length = gr_ptr_dist
				tint = Color(0.4, 0.8, 1.0) if gr_ptr_panel != "" else Color(0.7, 1.0, 0.2)
		var d := hh.ray_d
		var ref := Vector3.UP if absf(d.y) < 0.98 else Vector3.RIGHT
		var bx := ref.cross(d).normalized()
		var bz := bx.cross(d).normalized()
		var thick := world_scale * (1.0 if is_active else 0.5)
		hh.laser.global_transform = Transform3D(Basis(bx * thick, d * length, bz * thick), hh.ray_o + d * (length * 0.5))
		hh.laser_mat.albedo_color = tint
		hh.laser.visible = true
	if ph != null and ph.was_active and gr_ptr_dist < INF and gr_hold_hand != ph:
		dot.visible = true
		dot.global_position = ph.ray_o + ph.ray_d * gr_ptr_dist
		(dot.material_override as StandardMaterial3D).albedo_color = Color(0.4, 0.8, 1.0) if gr_ptr_panel != "" else Color(0.7, 1.0, 0.2)
	else:
		dot.visible = false


# ------------------------------------------------------------------ the bench: turning it, grabbing handles and the item

func _gr_tick(delta: float) -> void:
	if gr_item == null:
		return
	if gr_hold_hand != null:
		if not gr_hold_hand.was_active:
			_gr_to_bench()
			return
		item_t += delta
		_item_hold_apply(gr_hold_hand, gr_item)
		return
	var grabbing := false
	for side in gr_grab:
		if not (gr_grab[side] as Dictionary).is_empty():
			grabbing = true
	if not grabbing:
		var sx := 0.0
		for h in [left_hand, right_hand]:
			var hh: Hand = h
			if hh.was_active:
				var v := hh.grip.get_vector2("primary").x
				if absf(v) > absf(sx):
					sx = v
		if absf(sx) > 0.25:
			gr_yaw -= sx * GR_STICK_DEG_S * delta
			gr_dirty = true
	var ws := world_scale
	for h in [left_hand, right_hand]:
		var hh: Hand = h
		var side := hh.side
		var gs: Dictionary = gr_grab[side]
		if not hh.was_active:
			if not gs.is_empty():
				_gr_grab_end(side)
			gr_touch[side] = ""
			gr_sq_prev[side] = false
			continue
		var reach := hh.grip.global_transform * (GR_REACH * ws)
		if gs.is_empty():
			var other := "right" if side == "left" else "left"
			var best := GR_TOUCH_M * ws
			var near := ""
			for nm in gr_handles:
				if not gr_balls or str((gr_grab[other] as Dictionary).get("bone", "")) == str(nm):
					continue
				var d := reach.distance_to((gr_handles[nm] as Node3D).global_position)
				if d < best:
					best = d
					near = str(nm)
			gr_touch[side] = near
			if hh.grip_sq and not bool(gr_sq_prev[side]):
				if near != "":
					_gr_grab_joint(hh, near)
				elif _gr_item_touched(reach):
					_gr_grab_item(hh)
		else:
			gr_touch[side] = ""
			if not hh.grip_sq:
				_gr_grab_end(side)
			elif str(gs["kind"]) == "joint":
				_gr_pull_joint(hh, gs)
			else:
				_gr_move_item(hh, gs)
		gr_sq_prev[side] = hh.grip_sq
	if gr_dirty:
		_gr_refresh()
	else:
		_gr_handles_color()

func _gr_item_touched(reach: Vector3) -> bool:
	if gr_item == null:
		return false
	var k := gr_item.global_transform.basis.get_scale().x
	if k <= 0.0:
		return false
	var pl := gr_item.global_transform.affine_inverse() * reach
	return item_loc.grow(GR_ITEM_TOUCH_M * gr_zoom * world_scale / k).has_point(pl)

func _gr_chain(nm: String) -> Array:
	var ax: Dictionary = rig_axes[nm]
	if int(ax["child"]) >= 0:
		return [nm]                                      # a joint handle turns its own bone
	var digit: Array = RIG_DIGITS[str(ax["digit"])]
	var lo := 0 if str(ax["digit"]) == "thumb" else 1
	var out: Array = []
	var i := digit.find(nm)
	while i >= lo and out.size() < 3:
		out.append(digit[i])
		i -= 1
	return out                                           # the fingertip pulls the whole finger (up to the knuckle)

func _gr_grab_joint(hh: Hand, nm: String) -> void:
	var inv := gr_bench.global_transform.affine_inverse()
	var tip := hh.grip.global_transform * (GR_REACH * world_scale)
	var bones: Dictionary = item_tune["bones"]
	var q := _rig_pose_q(GRIP_BASE[gr_base], item_tune["adj"], bones)
	var g := _rig_fk(q)
	var ax: Dictionary = rig_axes[nm]
	var gt := g[int(rig_idx[nm])] as Transform3D
	var tw := (rig_rot * (gt.basis * (ax["twist"] as Vector3))).normalized()
	var v: Vector3 = bones.get(nm, Vector3.ZERO)
	gr_grab[hh.side] = {"kind": "joint", "bone": nm, "off": (gr_handles[nm] as Node3D).position - inv * tip,
		"rc0": gr_bench.global_transform.basis.orthonormalized().inverse() * hh.grip.global_transform.basis.orthonormalized(),
		"tw": tw, "twist0": v.z}
	room_joint = nm
	hh.grip.trigger_haptic_pulse("haptic", 0.0, 0.5, 0.06, 0.0)
	_gr_changed()

func _gr_pull_joint(hh: Hand, gs: Dictionary) -> void:
	var nm := str(gs["bone"])
	var bt := gr_bench.global_transform
	var tip := hh.grip.global_transform * (GR_REACH * world_scale)
	var target := _grip_to_rig(bt.affine_inverse() * tip + (gs["off"] as Vector3))
	var bones: Dictionary = item_tune["bones"]
	var before: Vector3 = bones.get(nm, Vector3.ZERO)
	_ik_pull(_gr_chain(nm), nm, target, bones, GRIP_BASE[gr_base], item_tune["adj"], 3)
	var rc := bt.basis.orthonormalized().inverse() * hh.grip.global_transform.basis.orthonormalized()
	var dq := (rc * (gs["rc0"] as Basis).inverse()).get_rotation_quaternion()
	var rv := dq.get_axis() * dq.get_angle() if dq.get_angle() > 0.0001 else Vector3.ZERO
	var v: Vector3 = bones[nm]
	v.z = float(gs["twist0"]) + rad_to_deg(rv.dot(gs["tw"] as Vector3))
	bones[nm] = _joint_clamp(nm, v, _rig_pose_q(GRIP_BASE[gr_base], item_tune["adj"]))
	if (bones[nm] as Vector3).distance_to(before) > 0.01:
		gr_dirty = true
		tuned_dirty = true
		tuner_save_t = 0.8
		_tuner_refresh()

func _gr_grab_item(hh: Hand) -> void:
	var c := hh.grip.global_transform
	gr_grab[hh.side] = {"kind": "item", "c0": Transform3D(c.basis.orthonormalized(), c.origin), "w0": gr_item.global_transform}
	hh.grip.trigger_haptic_pulse("haptic", 0.0, 0.5, 0.06, 0.0)

# The item follows the controller (a rigid move of the item from where it was when it was taken); the item's position and turn
# in the tuner are worked out from where it ends up.
func _gr_move_item(hh: Hand, gs: Dictionary) -> void:
	var c := hh.grip.global_transform
	var cn := Transform3D(c.basis.orthonormalized(), c.origin)
	var w: Transform3D = (cn * (gs["c0"] as Transform3D).affine_inverse()) * (gs["w0"] as Transform3D)
	_gr_item_set_local(gr_bench.global_transform.affine_inverse() * w)
	gr_dirty = true
	tuner_save_t = 0.8
	_tuner_refresh()

# (iteration 90) The item's turn and position in the tuner, worked out from where the item stands in the bench's own frame (the hand's grip frame,
# in real metres; the left hand's bench is the mirror image). The one piece of maths of the item grab and of "Put the hand where my controller is".
# Returns false when the item would stand further from the hand than the grip may (nothing is changed then).
func _gr_item_set_local(l: Transform3D) -> bool:
	var s_vec := item_scale / world_scale * float(item_tune["scale"])
	var bh := _gr_base_hold()
	var hole := l.origin + l.basis * (bh[1] as Vector3)
	var pos := hole - (ITEM_FIST_HOLE + item_shift)
	var pm := _tune_pos_max(tuner_key)
	if absf(pos.x) > pm or absf(pos.y) > pm or absf(pos.z) > pm:
		if tuner_key.begins_with("shotgun~hand"):
			return false
		pos = pos.clamp(Vector3.ONE * -pm, Vector3.ONE * pm)
	var rot := (l.basis * ((bh[0] as Basis) * Basis.from_scale(s_vec)).inverse()).orthonormalized()
	var e := rot.get_euler(EULER_ORDER_XYZ)
	item_tune["rot"] = (Vector3(rad_to_deg(e.x), rad_to_deg(e.y), rad_to_deg(e.z))).clamp(Vector3.ONE * -180.0, Vector3.ONE * 180.0)
	item_tune["pos"] = pos
	return true

func _gr_grab_end(side: String) -> void:
	gr_grab[side] = {}
	tuner_save_t = 0.8
	gr_dirty = true
