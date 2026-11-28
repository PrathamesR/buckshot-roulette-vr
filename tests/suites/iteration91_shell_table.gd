extends SceneTree
# (iteration 91) A shell thrown out of the gun (the rack of the pump, the beer's rack) always comes down on the table, where everyone can see it.
var vb
func _initialize():
	vb = load("@MOD@").new()
	root.add_child(vb); vb.set_process(false); vb.set_physics_process(false)
	vb.fx_root = Node3D.new(); root.add_child(vb.fx_root)
	var scene := Node3D.new(); scene.name = "main"; root.add_child(scene)
	vb.cur_scene = scene
	vb.world_scale = 13.2
	var ws := 13.2
	# the table: a flat top 24 x 12 units, its surface at y = 3.0, centred at x = 0, z = -8
	var top := MeshInstance3D.new(); top.name = "main tabletop"; scene.add_child(top)
	var pm := PlaneMesh.new(); pm.size = Vector2(24.0, 12.0); top.mesh = pm
	top.global_position = Vector3(0.0, 3.0, -8.0)
	print("T1 the table's surface is found: y=", snappedf(vb._table_surface_y(), 0.01), " (want 3) outline x ", snappedf(vb.table_rect.position.x, 0.1), "..", snappedf(vb.table_rect.end.x, 0.1), " (want -12..12), z ", snappedf(vb.table_rect.position.y, 0.1), "..", snappedf(vb.table_rect.end.y, 0.1), " (want -14..-2)")
	var land = func(pos: Vector3, right: Vector3, vy: float):
		var c := MeshInstance3D.new(); c.mesh = BoxMesh.new(); vb.fx_root.add_child(c)
		c.global_position = pos
		vb._fx_shell_throw(c, right, vy, 0.0)
		var e: Dictionary = vb.fx_list[vb.fx_list.size() - 1]
		var v0: Vector3 = e["v"]
		for i in 400:
			vb._fx_update(0.016)
			if absf(c.global_position.y - float(e["floor"])) < 0.0001 and i > 5:
				break
		var res := [c.global_position, v0]
		vb.fx_list.clear(); c.queue_free()
		return res
	var inside = func(p: Vector3) -> bool:
		return p.x >= -12.0 and p.x <= 12.0 and p.z >= -14.0 and p.z <= -2.0 and absf(p.y - 3.0 - 0.012 * ws) < 0.05
	# a throw that already lands on the table is left as it was
	var a: Array = land.call(Vector3(0.0, 3.0 + 0.3 * ws, -8.0), Vector3(1.0, 0.0, 0.0), 1.3)
	var v0a: Vector3 = a[1]
	print("T2 a throw that lands on the table already: lands on it=", inside.call(a[0]), " (want true), speed sideways=", snappedf(Vector2(v0a.x, v0a.z).length() / ws, 0.01), " m/s (want 0.9, the old throw)")
	# a gun held out over the right edge: the throw would end off the table
	var b: Array = land.call(Vector3(11.5, 3.0 + 0.3 * ws, -8.0), Vector3(1.0, 0.0, 0.0), 1.3)
	var v0b: Vector3 = b[1]
	print("T3 the gun over the right edge: lands on the table=", inside.call(b[0]), " (want true), sideways speed ", snappedf(Vector2(v0b.x, v0b.z).length() / ws, 0.01), " m/s (want 0.9 or less: bent back)")
	# a gun held at the far edge, thrown away from the table
	var c3: Array = land.call(Vector3(0.0, 3.0 + 0.3 * ws, -2.2), Vector3(0.0, 0.0, 1.0), 1.5)
	print("T4 thrown out over the near edge: lands on the table=", inside.call(c3[0]), " (want true)")
	# a gun held high and well outside the table
	var d: Array = land.call(Vector3(20.0, 3.0 + 1.0 * ws, -8.0), Vector3(1.0, 0.0, 0.0), 1.3)
	var v0d: Vector3 = d[1]
	print("T5 a gun held high beside the table: lands on the table=", inside.call(d[0]), " (want true), the throw is not faster than ", snappedf(Vector2(v0d.x, v0d.z).length() / ws, 0.1), " m/s (want 2.2 at most)")
	# no table known: the old throw
	var scene2 := Node3D.new(); scene2.name = "main"; root.add_child(scene2); vb.cur_scene = scene2
	var c0 := MeshInstance3D.new(); c0.mesh = BoxMesh.new(); vb.fx_root.add_child(c0); c0.global_position = Vector3(0.0, 5.0, 0.0)
	vb._fx_shell_throw(c0, Vector3(1.0, 0.0, 0.0), 1.3, 1.0)
	var e0: Dictionary = vb.fx_list[vb.fx_list.size() - 1]
	var vv: Vector3 = e0["v"]
	print("T6 without a known table the old throw stays: floor ", e0["floor"], " (want 1) velocity ", (vv / ws).snapped(Vector3.ONE * 0.01), " (want (0.9, 1.3, 0))")
	quit()
