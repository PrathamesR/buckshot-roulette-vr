# Playtest reports (iteration 142): numbered marks in the log and a report zip a playtester can send.
# (Part of the Buckshot Roulette VR mod. Chain position 48: this file extends 47_fingers.gd; see src/README.md.)
#
# The user (Sat 2026-11-28 15:26 IST): playtesters should be able to share a log, with their observations, that he can send on for debugging.
#  * Mark: a click of the right thumbstick (not while the gun is in that hand: that is the gun nudge) or "Mark" in the pause menu (GAME page,
#    "Playtest report") writes "===== PLAYTEST MARK n at hh:mm:ss (where) =====" into the log, flushes it, adds it to playtest_marks.txt and
#    shows "MARK n" in front of the eyes. The tester only has to remember the number and write down what happened at it later.
#  * Save report: the newest PT_LOGS_MAX logs (logs/godot*.log; the release's override.cfg keeps 20 instead of Godot's 5, so a crash log
#    survives a few restarts), the mod's settings files, the marks, a system.txt (mod / game version, OS, GPU, XR runtime, the settings that
#    matter) and, on Windows, the "Application Error" entries of the game from the Windows event log of the last 14 days (the crash offset that
#    iteration 89 needed the user to look up by hand) go into "<Desktop>/Buckshot VR playtest/BRVR-report_<time>.zip", plus a notes file next
#    to it with the marks since the last report listed and a few questions. The zip is made in a thread (no hitch in the headset).
#  * After a crash the game is started again and Save report is pressed: the crashed run's log is among the kept ones. If the game does not
#    start at all, "BRVR - save playtest report.bat" in the game folder does the same from outside (release/save_report.ps1).
extends "47_fingers.gd"

const PT_MARKS := "user://vr_mod/playtest_marks.txt"
const PT_WORK := "user://vr_mod/playtest_tmp"
const PT_DIR_NAME := "Buckshot VR playtest"
const PT_LOGS_MAX := 20
const PT_EVENTS_WAIT_S := 12.0                  # the event log query may take this long before the zip is made without it
const PT_TOAST_S := 2.5
const PT_STATUS_S := 6.0

var pt_marks_n := 0                             # marks in this run of the game
var pt_marks_new: Array = []                    # marks since the last report: [n, "hh:mm:ss", where]
var pt_toast := ""
var pt_toast_t := 0.0
var pt_state := 0                               # 0 idle, 1 waiting for the event log query, 2 zipping in a thread
var pt_pid := -1
var pt_t := 0.0
var pt_thread: Thread = null
var pt_job := {}                                # what the running report writes: zip, notes, files, stamp
var pt_status := ""                             # shown on the pause menu's "Save report" button for a while
var pt_status_t := 0.0
var pt_last_zip := ""

func _pt_iteration() -> int:
	var s = get_script()
	return int(s.get_script_constant_map().get("VR_ITERATION", 0)) if s != null else 0

# Where you are, in words for the log and the notes: the scene, and in multiplayer whether you host.
func _pt_where() -> String:
	var sc := str(cur_scene.name) if cur_scene != null and is_instance_valid(cur_scene) else "?"
	var w := sc
	if _in_mp_scene():
		var g := _mp_globals()
		var role := "multiplayer"
		if g[1] != null and g[1].get("STEAM_ID") != null and g[1].get("HOST_ID") != null:
			role = "multiplayer host" if int(g[1].get("STEAM_ID")) == int(g[1].get("HOST_ID")) else "multiplayer guest"
		w += ", " + role
	elif sc == "main":
		w += ", single player"
	if pause_open:
		w += ", pause menu open"
	return w

func _pt_mark(src: String) -> void:
	pt_marks_n += 1
	var t := Time.get_time_string_from_system()
	var where := _pt_where()
	print("VRBoot: ===== PLAYTEST MARK ", pt_marks_n, " at ", t, " (", where, ") by ", src, ", iteration ", _pt_iteration(), " =====")
	_log_flush("playtest mark " + str(pt_marks_n))
	pt_marks_new.append([pt_marks_n, t, where])
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(PT_MARKS.get_base_dir()))
	var f := FileAccess.open(PT_MARKS, FileAccess.READ_WRITE if FileAccess.file_exists(PT_MARKS) else FileAccess.WRITE)
	if f != null:
		f.seek_end()
		f.store_line("%s  mark %d  %s  (%s, iteration %d)" % [Time.get_date_string_from_system(), pt_marks_n, t, where, _pt_iteration()])
		f.close()
	pt_toast = "MARK %d SAVED\nnote what happened later" % pt_marks_n
	pt_toast_t = PT_TOAST_S
	for h in [left_hand, right_hand]:
		var hh: Hand = h
		if hh != null and hh.grip != null and hh.was_active:
			hh.grip.trigger_haptic_pulse("haptic", 0.0, 0.4, 0.08, 0.0)
	pt_status = "Mark %d saved" % pt_marks_n
	pt_status_t = PT_STATUS_S

func _pt_button_texts() -> Array:
	var mark := "Mark" if pt_marks_n == 0 else "Mark (%d)" % pt_marks_n
	var rep := "Save report"
	if pt_state != 0:
		rep = "Saving..."
	elif pt_status_t > 0.0 and pt_status.begins_with("Saved"):
		rep = "Saved"
	elif pt_status_t > 0.0 and pt_status.begins_with("Not saved"):
		rep = "Failed"
	return [mark, rep]

func _pt_out_dir() -> String:
	var desk := OS.get_system_dir(OS.SYSTEM_DIR_DESKTOP)
	if desk != "":
		var d := desk.path_join(PT_DIR_NAME)
		if DirAccess.make_dir_recursive_absolute(d) == OK or DirAccess.dir_exists_absolute(d):
			return d
	var u := ProjectSettings.globalize_path("user://playtest_reports")
	DirAccess.make_dir_recursive_absolute(u)
	return u

# The settings that matter for reading a log, and what the machine is.
func _pt_system_text() -> String:
	var g := _mp_globals()
	var L: Array = []
	L.append("Buckshot Roulette VR playtest report")
	L.append("saved: %s %s (UTC %s)" % [Time.get_date_string_from_system(), Time.get_time_string_from_system(), Time.get_datetime_string_from_system(true)])
	L.append("mod iteration: %d" % _pt_iteration())
	var gv = g[0].get("version") if g[0] != null else null
	L.append("game version: %s" % (str(gv) if gv != null else "(see the log: 'running full version name')"))
	L.append("OS: %s %s, %s" % [OS.get_name(), OS.get_version(), OS.get_locale()])
	L.append("GPU: %s / %s, %s" % [RenderingServer.get_video_adapter_vendor(), RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_api_version()])
	L.append("CPU: %s, %d threads, RAM %s" % [OS.get_processor_name(), OS.get_processor_count(), str(OS.get_memory_info().get("physical", -1))])
	var xi := XRServer.find_interface("OpenXR")
	L.append("XR: %s" % ("OpenXR on, render target per eye " + str(xi.get_render_target_size()) if xi != null and xi.is_initialized() else "not in VR"))
	L.append("scene now: %s" % _pt_where())
	L.append("world size %.2f, seat height %.3f, monitor view %s, floating panel %s, multiplayer laser %s, game animation on trigger %s" % [world_scale, seat.y, monitor_view, panel_alpha_on, mp_laser, trigger_anim])
	L.append("hand position mm %s, tilt deg %s" % [hand_off, hand_tilt_deg])
	L.append("marks in this run: %d" % pt_marks_n)
	return "\n".join(PackedStringArray(L)) + "\n"

func _pt_report_start() -> void:
	if pt_state != 0:
		return
	pt_stamp_now()
	var stamp: String = pt_job["stamp"]
	print("VRBoot: ===== PLAYTEST REPORT ", stamp, " being saved (", _pt_where(), ", iteration ", _pt_iteration(), ", marks ", pt_marks_n, ") =====")
	_log_flush("playtest report")
	var work := ProjectSettings.globalize_path(PT_WORK)
	DirAccess.make_dir_recursive_absolute(work)
	var sf := FileAccess.open(work.path_join("system.txt"), FileAccess.WRITE)
	if sf != null:
		sf.store_string(_pt_system_text())
		sf.close()
	var ev := work.path_join("windows_crash_events.txt")
	if FileAccess.file_exists(ev):
		DirAccess.remove_absolute(ev)
	pt_t = 0.0
	pt_pid = -1
	if OS.get_name() == "Windows":
		# The game's "Application Error" / "Windows Error Reporting" entries of the last 14 days: the faulting module and offset of a crash.
		var ps := "$e = Get-WinEvent -FilterHashtable @{LogName='Application'; StartTime=(Get-Date).AddDays(-14)} -ErrorAction SilentlyContinue | " \
			+ "Where-Object { ($_.ProviderName -eq 'Application Error' -or $_.ProviderName -eq 'Windows Error Reporting' -or $_.ProviderName -eq 'Application Hang') -and $_.Message -like '*Buckshot*' } | " \
			+ "Select-Object -First 30; if ($e) { $e | Format-List TimeCreated,ProviderName,Id,Message | Out-File -Encoding utf8 -Width 400 '" + ev + "' } " \
			+ "else { 'No Application Error entries of the game in the last 14 days.' | Out-File -Encoding utf8 '" + ev + "' }"
		pt_pid = OS.create_process("powershell.exe", ["-NoProfile", "-NonInteractive", "-WindowStyle", "Hidden", "-Command", ps])
	pt_state = 1
	pt_status = "Saving..."
	pt_status_t = 60.0

func pt_stamp_now() -> void:
	var dt := Time.get_datetime_dict_from_system()
	pt_job = {"stamp": "%04d-%02d-%02d_%02d-%02d-%02d" % [dt.year, dt.month, dt.day, dt.hour, dt.minute, dt.second]}

# The files that go into the zip: [absolute path, name in the zip].
func _pt_file_list() -> Array:
	var out: Array = []
	var logs := ProjectSettings.globalize_path("user://logs")
	var found: Array = []
	var d := DirAccess.open(logs)
	if d != null:
		for fn in d.get_files():
			if fn.ends_with(".log"):
				var p := logs.path_join(fn)
				found.append([FileAccess.get_modified_time(p), p, "logs/" + fn])
	found.sort_custom(func(a, b): return int(a[0]) > int(b[0]))
	for i in mini(found.size(), PT_LOGS_MAX):
		out.append([found[i][1], found[i][2]])
	var mod := ProjectSettings.globalize_path("user://vr_mod")
	var md := DirAccess.open(mod)
	if md != null:
		for fn in md.get_files():
			if fn.ends_with(".cfg") or fn.ends_with(".txt"):
				out.append([mod.path_join(fn), "vr_mod/" + fn])
	var work := ProjectSettings.globalize_path(PT_WORK)
	for fn in ["system.txt", "windows_crash_events.txt"]:
		if FileAccess.file_exists(work.path_join(fn)):
			out.append([work.path_join(fn), fn])
	return out

func _pt_zip_thread(job: Dictionary) -> Dictionary:
	var zp := ZIPPacker.new()
	var err := zp.open(str(job["zip"]))
	if err != OK:
		return {"ok": false, "why": "cannot write the zip (error %d)" % err, "n": 0}
	var n := 0
	var missed: Array = []
	for e in job["files"]:
		var data := FileAccess.get_file_as_bytes(str(e[0]))
		if data.is_empty() and FileAccess.get_open_error() != OK:
			missed.append(str(e[1]))
			continue
		zp.start_file(str(e[1]))
		zp.write_file(data)
		zp.close_file()
		n += 1
	if not missed.is_empty():
		zp.start_file("not_included.txt")
		zp.write_file(("These files could not be read:\n" + "\n".join(PackedStringArray(missed)) + "\n").to_utf8_buffer())
		zp.close_file()
	zp.close()
	return {"ok": true, "n": n, "missed": missed.size()}

func _pt_notes_text(zip_name: String) -> String:
	var L: Array = []
	L.append("BUCKSHOT ROULETTE VR - PLAYTEST NOTES")
	L.append("Send this file together with " + zip_name)
	L.append("")
	L.append("Your name (or Discord):")
	L.append("Headset and connection (Virtual Desktop / Link cable / Air Link / SteamVR):")
	L.append("What you played (single player / multiplayer host / multiplayer guest):")
	L.append("Were the other players in VR with this mod? (yes / no / some):")
	L.append("Did the game crash or freeze? About when, and what were you doing:")
	L.append("")
	L.append("MARKS - write what happened at each mark (what you did, what you saw, what you expected):")
	if pt_marks_new.is_empty():
		L.append("  (no marks since the last report)")
	for m in pt_marks_new:
		L.append("")
		L.append("Mark %d - %s - %s" % [int(m[0]), str(m[1]), str(m[2])])
		L.append("  What happened:")
		L.append("  What you expected:")
	L.append("")
	L.append("OTHER THINGS YOU NOTICED (odd, uncomfortable, confusing, too hard, nice) - roughly when:")
	L.append("-")
	L.append("")
	return "\r\n".join(PackedStringArray(L)) + "\r\n"

func _pt_tick(delta: float) -> void:
	if pt_toast_t > 0.0:
		pt_toast_t -= delta
		_hint_front(pt_toast, 0.8)
	if pt_status_t > 0.0:
		pt_status_t -= delta
		if pt_status_t <= 0.0 and pause_open:
			_pause_refresh()
	match pt_state:
		1:
			pt_t += delta
			if pt_pid > 0 and OS.is_process_running(pt_pid) and pt_t < PT_EVENTS_WAIT_S:
				return
			var dir := _pt_out_dir()
			pt_job["zip"] = dir.path_join("BRVR-report_%s.zip" % str(pt_job["stamp"]))
			pt_job["notes"] = dir.path_join("BRVR-notes_%s.txt" % str(pt_job["stamp"]))
			pt_job["files"] = _pt_file_list()
			pt_thread = Thread.new()
			if pt_thread.start(_pt_zip_thread.bind(pt_job.duplicate(true))) != OK:
				pt_thread = null
				_pt_done({"ok": false, "why": "no thread", "n": 0})
				return
			pt_state = 2
		2:
			if pt_thread != null and pt_thread.is_alive():
				return
			var res: Dictionary = pt_thread.wait_to_finish() if pt_thread != null else {"ok": false, "why": "no thread"}
			pt_thread = null
			_pt_done(res)

func _pt_done(res: Dictionary) -> void:
	pt_state = 0
	if bool(res.get("ok", false)):
		var zip_name := str(pt_job["zip"]).get_file()
		var nf := FileAccess.open(str(pt_job["notes"]), FileAccess.WRITE)
		if nf != null:
			nf.store_string(_pt_notes_text(zip_name))
			nf.close()
		pt_marks_new.clear()
		pt_last_zip = str(pt_job["zip"])
		pt_status = "Saved"
		pt_status_t = PT_STATUS_S * 2.0
		pt_toast = "REPORT SAVED\nDesktop > " + PT_DIR_NAME
		pt_toast_t = PT_TOAST_S * 1.5
		print("VRBoot: playtest report saved: ", pt_job["zip"], " (", int(res.get("n", 0)), " files, ", int(res.get("missed", 0)), " not readable) and ", pt_job["notes"])
	else:
		pt_status = "Not saved"
		pt_status_t = PT_STATUS_S * 2.0
		pt_toast = "REPORT NOT SAVED\n" + str(res.get("why", ""))
		pt_toast_t = PT_TOAST_S * 1.5
		print("VRBoot: playtest report NOT saved: ", res.get("why", ""))
	if pause_open:
		_pause_refresh()

func _mp_update(delta: float) -> void:
	super(delta)
	_pt_tick(delta)
