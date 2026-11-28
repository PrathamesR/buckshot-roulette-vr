extends SceneTree
# (iteration 142) playtest marks and the report zip
var vb
func _initialize():
	vb = load("@MOD@").new()
	root.add_child(vb); vb.set_process(false); vb.set_physics_process(false)
	vb.fx_root = Node3D.new(); root.add_child(vb.fx_root)
	vb.origin = XROrigin3D.new(); vb.xr_cam = XRCamera3D.new(); vb.origin.add_child(vb.xr_cam); root.add_child(vb.origin)
	vb.left_hand = vb._make_hand("left", Color.BLUE)
	vb.right_hand = vb._make_hand("right", Color.RED)
	vb._make_dot()
	vb._make_pause()
	var scene := Node3D.new(); scene.name = "main"; root.add_child(scene)
	vb.cur_scene = scene
	DirAccess.remove_absolute(ProjectSettings.globalize_path(vb.PT_MARKS))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://logs"))
	var lf := FileAccess.open("user://logs/godot_test_old.log", FileAccess.WRITE); lf.store_string("an old run\n"); lf.close()
	print("A1 the buttons before anything: ", vb._pt_button_texts(), " (want [Mark, Save report])")
	vb.stick_pend_hand = vb.right_hand
	vb.stick_pend_due = 0
	vb._stick_pending()
	print("A2 a right stick click is a mark: ", vb.pt_marks_n, " (want 1), shown: ", vb.pt_toast.begins_with("MARK 1"), " (want true)")
	vb._pause_pressed("playtest:0")
	var mf := FileAccess.get_file_as_string(vb.PT_MARKS)
	print("A3 the pause menu's Mark: ", vb.pt_marks_n, " (want 2), the marks file has both: ", mf.contains("mark 1") and mf.contains("mark 2"), ", where: ", mf.contains("main, single player"), " (want true true)")
	print("A4 the button reads ", (vb.pause_btns["playtest:0"] as Button).text, " (want Mark (2))")
	vb.stick_pend_hand = vb.left_hand
	vb._stick_pending()
	print("A5 the left stick still recenters, no mark: ", vb.pt_marks_n, " (want 2)")
	vb._pause_pressed("playtest:1")
	print("R1 saving: state ", vb.pt_state, " (want 1), button ", vb._pt_button_texts()[1], " (want Saving...)")
	var n := 0
	while vb.pt_state != 0 and n < 600:
		vb._pt_tick(0.05)
		OS.delay_msec(5)
		n += 1
	print("R2 done: ", vb.pt_status, " (want Saved), button ", vb._pt_button_texts()[1], " (want Saved)")
	var zr := ZIPReader.new()
	var ok := zr.open(vb.pt_last_zip) == OK
	var names: PackedStringArray = zr.get_files() if ok else PackedStringArray()
	var has_log := false
	for nm in names:
		if nm.begins_with("logs/") and nm.ends_with(".log"): has_log = true
	print("R3 the zip: opens ", ok, ", has logs ", has_log, ", system.txt ", names.has("system.txt"), ", the marks ", names.has("vr_mod/playtest_marks.txt"), " (want true true true true)")
	var sys := zr.read_file("system.txt").get_string_from_utf8() if ok else ""
	print("R4 system.txt names the iteration: ", sys.contains("mod iteration: %d" % vb._pt_iteration()), " (want true)")
	zr.close()
	var notes := FileAccess.get_file_as_string(vb.pt_last_zip.get_base_dir().path_join("BRVR-notes_" + str(vb.pt_job["stamp"]) + ".txt"))
	print("R5 the notes file lists the marks: ", notes.contains("Mark 1 - ") and notes.contains("Mark 2 - "), ", asks: ", notes.contains("What happened:"), ", names the zip: ", notes.contains(vb.pt_last_zip.get_file()), " (want true true true)")
	print("R6 marks since the report are cleared: ", vb.pt_marks_new.size(), " (want 0); the next notes say no marks: ", vb._pt_notes_text("x.zip").contains("no marks since the last report"), " (want true)")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://logs/godot_test_old.log"))
	quit()
