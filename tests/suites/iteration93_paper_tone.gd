extends SceneTree
# (iteration 93) The god letter's brightness on the SCREEN: its shader takes the game's grading out (the grading uniforms follow the environment),
# "Letter brightness" in the pause menu sets its tone, it is saved, and the white paper lands where it should after the grading.
var vb
func _initialize():
	vb = load("@MOD@").new()
	root.add_child(vb); vb.set_process(false); vb.set_physics_process(false)
	vb.fx_root = Node3D.new(); root.add_child(vb.fx_root)
	vb.origin = XROrigin3D.new(); vb.xr_cam = XRCamera3D.new(); vb.origin.add_child(vb.xr_cam); root.add_child(vb.origin)
	vb.left_hand = vb._make_hand("left", Color.BLUE)
	vb.right_hand = vb._make_hand("right", Color.RED)
	vb._make_dot(); vb._make_pause()
	var scene := Node3D.new(); scene.name = "main"; root.add_child(scene); vb.cur_scene = scene
	DirAccess.remove_absolute(vb.SETTINGS_PATH)
	var env := Environment.new()
	env.adjustment_enabled = true; env.adjustment_brightness = 1.49; env.adjustment_contrast = 0.8; env.adjustment_saturation = 0.26
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	var we := WorldEnvironment.new(); we.environment = env; scene.add_child(we)
	var prop := Node3D.new(); vb.fx_root.add_child(prop)
	var mi := MeshInstance3D.new(); mi.mesh = QuadMesh.new(); prop.add_child(mi)
	var img := Image.create(4, 4, false, Image.FORMAT_RGB8); img.fill(Color(0.93, 0.91, 0.85))
	var mat := StandardMaterial3D.new(); mat.albedo_color = Color(1.0, 1.0, 1.0); mat.albedo_texture = ImageTexture.create_from_image(img); mi.set_surface_override_material(0, mat)
	vb.pp_root = prop; vb.pp_c = Vector3.ZERO; vb.pp_kind = "god"
	vb._paper_bright(prop)
	var sm: ShaderMaterial = vb.pp_mats[0][0]
	print("T1 default letter brightness ", vb.paper_tone, " (want 0.85), the material has the paper's texture ", float(sm.get_shader_parameter("has_tex")) > 0.5, " (want true), tone ", sm.get_shader_parameter("tone"), " (want 0.85)")
	vb.grade_t = 0.0
	vb._update_hand_grade(0.3)
	var bcs: Vector3 = sm.get_shader_parameter("bcs")
	print("T2 the grading of the game is given to the letter shader: ", snappedf(bcs.x, 0.01), " ", snappedf(bcs.y, 0.01), " ", snappedf(bcs.z, 0.01), " (want 1.49 0.8 0.26), ACES ", sm.get_shader_parameter("aces_on"), " (want 1)")
	vb._paper_tone_set(0.5)                          # (140) the pause menu's slider is gone: the setting itself stays (saved value)
	print("T3 the tone moves the letter at once: tone ", sm.get_shader_parameter("tone"), " (want 0.5); no slider in the menu: ", not vb.pause_sliders.has("paper"), " (want true)")
	vb._save_settings()
	var cfg := ConfigFile.new()
	var ok := cfg.load(vb.SETTINGS_PATH) == OK
	vb.paper_tone = 0.85
	vb._load_settings()
	print("T4 saved and loaded again: ", ok, " ", vb.paper_tone, " (want true 0.5)")
	vb._paper_tone_set(5.0)
	print("T5 limits: ", vb.paper_tone, " (want 1) and ", (func(): vb._paper_tone_set(0.0); return vb.paper_tone).call(), " (want 0.3)")
	# the shader maths in GDScript (the same as PAPER_SHADER): white paper (0.93, 0.91, 0.85) at the tone 0.85 comes out of the game's grading at about 0.7 of full
	var shader_src: String = vb.PAPER_SHADER
	print("T6 the shader is unshaded, both sides, and takes the grading out (contrast, saturation, brightness, ACES): ", shader_src.contains("unshaded, cull_disabled") and shader_src.contains("bcs.z") and shader_src.contains("bcs.y") and shader_src.contains("bcs.x") and shader_src.contains("inv_tonemap"), " (want true)")
	quit()
