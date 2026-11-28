extends SceneTree
# (iteration 91; iteration 93: the copy is a graded shader, `dim` is the share of the light) The god letter's copy follows the game's lights: it dims when they dim (and is never black).
var vb
func _initialize():
	vb = load("@MOD@").new()
	root.add_child(vb); vb.set_process(false); vb.set_physics_process(false)
	vb.fx_root = Node3D.new(); root.add_child(vb.fx_root)
	var scene := Node3D.new(); scene.name = "main"; root.add_child(scene)
	vb.cur_scene = scene
	var lamp := OmniLight3D.new(); scene.add_child(lamp); lamp.omni_range = 30.0; lamp.light_energy = 1.0; lamp.global_position = Vector3(0.0, 4.0, 0.0)
	var lamp2 := OmniLight3D.new(); scene.add_child(lamp2); lamp2.omni_range = 5.0; lamp2.light_energy = 2.0; lamp2.global_position = Vector3(100.0, 0.0, 0.0)   # too far: no light here
	var prop := Node3D.new(); vb.fx_root.add_child(prop)
	var mi := MeshInstance3D.new(); mi.mesh = BoxMesh.new(); prop.add_child(mi)
	var mat := StandardMaterial3D.new(); mat.albedo_color = Color(1.0, 1.0, 1.0); mi.set_surface_override_material(0, mat)
	vb.pp_root = prop; vb.pp_c = Vector3.ZERO; vb.pp_kind = "god"
	vb._paper_bright(prop)
	var m: ShaderMaterial = vb.pp_mats[0][0]
	print("L1 the copy has its own material and sees the lights: materials=", vb.pp_mats.size(), " (want 1) lights=", vb.pp_lights.size(), " (want 2) screen tone ", snappedf(float(m.get_shader_parameter("tone")), 0.01), " (want 0.85) graded unshaded both-sided shader ", m.shader.code.contains("unshaded, cull_disabled"), " (want true) listed for the grading updates ", vb.paper_gmats.size(), " (want 1)")
	vb._paper_light_follow(0.3)
	var k1: float = vb.pp_light_k
	print("L2 the first reading is the full light: k=", snappedf(k1, 0.01), " (want 1) dim ", snappedf(float(m.get_shader_parameter("dim")), 0.01), " (want 1)")
	lamp.light_energy = 0.4
	vb._paper_light_follow(0.3)
	print("L3 the game dims its light to 40 %: k=", snappedf(vb.pp_light_k, 0.01), " (want 0.53: 22 % + 78 % of the 40 %) dim ", snappedf(float(m.get_shader_parameter("dim")), 0.01), " (want about 0.53)")
	lamp.light_energy = 0.0
	vb._paper_light_follow(0.3)
	print("L4 the light is out: k=", snappedf(vb.pp_light_k, 0.01), " (want 0.22, never black) dim ", snappedf(float(m.get_shader_parameter("dim")), 0.01), " (want about 0.22)")
	lamp.light_energy = 1.0
	vb._paper_light_follow(0.3)
	print("L5 the light is back: k=", snappedf(vb.pp_light_k, 0.01), " (want 1)")
	# the reading is not taken every frame
	lamp.light_energy = 0.4
	vb._paper_light_follow(0.01)
	print("L6 a frame later the reading is not retaken yet: k=", snappedf(vb.pp_light_k, 0.01), " (want 1)")
	vb._paper_light_follow(0.3)
	print("L7 then it follows: k=", snappedf(vb.pp_light_k, 0.01), " (want 0.53)")
	# no lights at all in the scene: full brightness (nothing to follow)
	vb.pp_lights.clear(); vb.pp_light_ref = 0.0
	vb._paper_light_follow(0.3)
	print("L8 no light known: k=", snappedf(vb.pp_light_k, 0.01), " (want 1)")
	quit()
