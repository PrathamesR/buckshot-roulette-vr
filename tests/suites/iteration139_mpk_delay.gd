extends SceneTree
# (iteration 139) the background read of the single-player scene waits MPK_DELAY_S after entering the multiplayer scenes
func _initialize():
	var vb = load("@MOD@").new()
	root.add_child(vb); vb.set_process(false); vb.set_physics_process(false)
	vb.mpk_wait = 1.0
	vb._mpk_tick()
	print("D1 1 s in the lobby: not asked yet: ", vb.mpk_state, " (want 0)")
	vb.mpk_wait = vb.MPK_DELAY_S + 0.1
	vb._mpk_tick()
	print("D2 after ", vb.MPK_DELAY_S, " s: asked (no game files here: 3): ", vb.mpk_state, " (want 3)")
	quit()
