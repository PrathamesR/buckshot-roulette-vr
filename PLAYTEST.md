# Playtesting: how reports are made and how to read them

Set up in iteration 142 (user, 2026-11-28: share the mod with playtesters to test multiplayer before going public; they send a log and
their observations to the user, who passes them on for debugging). Tester-facing text: `release/PLAYTESTING.txt` (in the release zip).

## What the tester does
1. **Mark** a moment while playing: a click of the **right thumbstick** (not while the shotgun is in the right hand: that click is the gun
   nudge), or pause menu > GAME > *Playtest report* > **Mark**. The log gets
   `VRBoot: ===== PLAYTEST MARK n at hh:mm:ss (scene, single player / multiplayer host / multiplayer guest[, pause menu open]) by right stick|pause menu, iteration N =====`
   (flushed at once), `user://vr_mod/playtest_marks.txt` gets a line, "MARK n SAVED" shows in front of the eyes, both controllers buzz.
   Marks are numbered per run of the game.
2. **Save report**: pause menu > GAME > *Playtest report* > **Save report**. Into `<Desktop>/Buckshot VR playtest/`:
   - `BRVR-report_<YYYY-MM-DD_HH-MM-SS>.zip`: `logs/` (the newest 20 `godot*.log`), `vr_mod/*.cfg|*.txt` (settings, grips, marks),
     `system.txt` (iteration, game version, OS, GPU, CPU, XR render size, the settings that matter, hand position), and on Windows
     `windows_crash_events.txt` (Application Error / Windows Error Reporting / Application Hang entries naming Buckshot, last 14 days:
     faulting module, exception code, **fault offset**). `not_included.txt` lists files that could not be read.
   - `BRVR-notes_<same>.txt`: questions (name, headset + connection, what was played, were the others modded, crash?) and every mark
     since the last report with "What happened / What you expected" to fill in.
   The log gets `===== PLAYTEST REPORT <stamp> being saved ... =====` before the zip is made.
3. **After a crash**: start the game again and Save report (the release's `override.cfg` keeps 20 logs, Godot's default is 5). If the
   game does not start: `BRVR - save playtest report.bat` in the game folder runs `vr_mod/save_report.ps1` (same zip + notes from outside;
   its `system.txt` says so).
4. Sends the zip and the notes file to the user.

## What the agent does with a report
1. `python3 tools/read_report.py <zip> --notes <notes.txt>` (unpacks next to the zip): system, crash entries, per log (newest first)
   the iteration, clean end or **STOPPED DEAD** (no "leaked at exit" / pause-menu quit: crash, freeze or kill) with its last real lines,
   the scene timeline, host / guest, script errors, then each mark with the 25 real log lines before it (the game's shader error flood
   is skipped), then the notes.
2. Check the iteration in `system.txt` against AGENTS.md's installed one: an old build means the tester's problem may be fixed already.
3. A crash: compare the fault offset with the known one, `Buckshot Roulette.exe` 0xc0000005 at **0xce4e4** (iteration 89, game engine,
   on leaving a multiplayer match / loading the lobby; see MULTIPLAYER.md). Same module + offset = the known game bug.
4. Multiplayer problems usually need both sides: ask for the other player's report too (same time window; the marks' clock is the
   tester's local time, the game's packet lines carry `[hh:mm:ss]`).
5. Privacy: the logs hold Steam names / IDs of the tester and of everyone in their lobbies. Do not copy them into the repo docs.

## Where the code is
`src/48_playtest.gd` (marks, report, notes, the event-log query via `powershell.exe` started with `OS.create_process`, the zip made by
`ZIPPacker` in a `Thread`), `src/34_pointer.gd` `_stick_pending` (the right stick), `src/28_pause_menu.gd` (the GAME page row
`playtest`), `release/save_report.ps1` + `release/BRVR - save playtest report.bat`, `release/override.cfg` and the launcher's
`overrideCfg` (`[debug] file_logging/max_log_files=20`), `tools/make_release.py` (puts all of it in the zip), `tools/read_report.py`.
