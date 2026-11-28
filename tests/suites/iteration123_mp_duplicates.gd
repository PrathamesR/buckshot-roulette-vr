extends SceneTree
# (iteration 123) the mod's table gun follows the game's own switch (intermediary.globalparent_shotgun_main): hidden while another player uses the saw /
# beer with the gun in their hands, also while your own hand holds an item; shown for your own item use.
var vb
func mk(src: String) -> Object:
	var gs := GDScript.new()
	gs.source_code = src
	gs.reload()
	return gs.new()
func _initialize():
	vb = load("@MOD@").new()
	root.add_child(vb); vb.set_process(false); vb.set_physics_process(false)
	vb.fx_root = Node3D.new(); root.add_child(vb.fx_root)
	var mp := Node3D.new(); mp.name = "mp_main"; root.add_child(mp); vb.cur_scene = mp
	var glob := MeshInstance3D.new(); glob.name = "shotgun mesh_base"; mp.add_child(glob)
	var inner := MeshInstance3D.new(); glob.add_child(inner)
	vb.mpg_inner = inner
	var inter = mk("extends Node\nvar globalparent_shotgun_main: Node3D\n")
	inter.globalparent_shotgun_main = glob
	mp.add_child(inter)
	var me = mk("extends Node\nvar intermediary\nvar is_holding_shotgun := false\nvar is_interacting_with_item := false\n")
	me.name = "user_properties"; me.intermediary = inter
	var other = mk("extends Node\nvar is_holding_shotgun := false\nvar is_interacting_with_item := false\n")
	other.name = "user_properties"
	var a := Node.new(); mp.add_child(a); a.add_child(me)
	var b := Node.new(); mp.add_child(b); b.add_child(other)
	vb.mp_props = me
	vb.t_alive = 10.0
	print("A1 nothing going on: the table gun is shown: ", vb._mpg_table_wanted(), " (want true)")
	other.is_interacting_with_item = true
	glob.visible = false                     # the game: SetShotgunVisible_Global(false), the gun in their hands
	print("A2 another player saws / drinks with the gun in their hands: hidden: ", not vb._mpg_table_wanted(), " (want true)")
	vb.rit = "x"
	print("A3 ...also while something of yours is going on: hidden: ", not vb._mpg_table_wanted(), " (want true)")
	vb.rit = ""
	other.is_interacting_with_item = false
	print("A4 your own first-person use (the game hides its table gun, nobody else busy) with your item in use: shown: ", (func(): vb.rit = "x"; var r: bool = vb._mpg_table_wanted(); vb.rit = ""; return r).call(), " (want true)")
	glob.visible = true
	other.is_interacting_with_item = true
	print("A5 another player uses an item that leaves the gun on the table (cigarettes): shown: ", vb._mpg_table_wanted(), " (want true)")
	other.is_holding_shotgun = true
	print("A6 another player holds the shotgun: hidden: ", not vb._mpg_table_wanted(), " (want true)")
	other.is_holding_shotgun = false
	# ---- B: another VR player's gun / item, shown by his mod before his game knows
	var g := Node3D.new(); root.add_child(g)
	vb.share_av[42] = {"root": Node3D.new(), "props": other, "gun_node": g, "hidden": {}}
	root.add_child(vb.share_av[42]["root"])
	print("B1 another VR player has the gun in hand (his pose): the table gun is not drawn: ", not vb._mpg_table_wanted(), " (want true)")
	g.visible = false
	print("B2 he put it back: drawn again: ", vb._mpg_table_wanted(), " (want true)")
	var slot := Node3D.new(); mp.add_child(slot); slot.global_position = Vector3(1.0, 0.0, 0.0)
	var mesh := MeshInstance3D.new(); slot.add_child(mesh)
	var br = mk("extends Node\nvar interactionAlias := \"item\"\nvar itemName := \"handsaw\"\n")
	slot.add_child(br)
	var far := Node3D.new(); mp.add_child(far); far.global_position = Vector3(5.0, 0.0, 0.0)
	var mesh2 := MeshInstance3D.new(); far.add_child(mesh2)
	var br2 = mk("extends Node\nvar interactionAlias := \"item\"\nvar itemName := \"handsaw\"\n")
	far.add_child(br2)
	vb.mp_branches = [br, br2]
	vb.world_scale = 1.0
	var e: Dictionary = vb.share_av[42]
	vb._share_grid_hide(e, "handsaw", Vector3(1.2, 0.1, 0.0))
	print("B3 he holds a saw: the saw on the table where he took it is not drawn: ", mesh.layers == 0, ", the other saw is: ", mesh2.layers != 0, " (want true true)")
	vb._share_grid_show(e)
	print("B4 he put it down: drawn again: ", mesh.layers != 0, " (want true)")
	quit()
