# src/ - the mod's modules

GDScript has no partial classes, so the mod is one class built as a **chain of files**: every file `extends` the one before it,
the last one is extended by `vr_boot.gd` (the entry point, which Godot loads as the autoload `VRBoot`). All files together are
one object at run time: any function can use any variable, and calling a function is the same as before the split.
Nothing but the position of the code changed in iteration 39 (line counts below are of iteration 108).

| File (in chain order) | Lines | What it holds |
|---|---|---|
| `hand.gd` | 37 | One VR controller (`Hand`): its nodes and per-frame state; `const Hand = preload("hand.gd")` in `00_core.gd` |
| `00_core.gd` | 638 | Shared state: the constants and variables that more than one module uses (97) `hand_whole` |
| `01_forward.gd` | 226 | Forward declarations (stubs) for calls that go up the chain |
| `02_common.gd` | 321 | Small shared helpers: aliases, permissions, box maths, mouth point, seat/size references |
| `03_hands.gd` | 780 | The hands: building, shaders, poses, inputs, per-frame visuals; (95) `_hand_off_apply` moves each grip frame back by the fixed `HAND_BASE_BACK_MM` plus the hand room value (97) `_update_hand_poses` applies `hand_whole` (whole-palm turn) |
| `04_cigarette.gd` | 406 | Cigarettes: pack, flick, hold, mouth, burn, smoke |
| `05_bathroom.gd` | 105 | Bathroom: intro, CRT, TV |
| `06_brackets.gd` | 437 | Highlight frames (brackets), branch boxes, game highlight suppression |
| `07_game_scene.gd` | 297 | Scene tracking: game references, anchor, regime, placement, scale |
| `08_pills.gd` | 174 | Bathroom pill bottle |
| `09_fx.gd` | 316 | Visual effects and clones: shatter, toss, shards, animation helpers |
| `10_blood.gd` | 214 | Blood splash after a hit |
| `11_hints.gd` | 222 | On-screen hints, rings, gun label, tutorial messages (93: one tutorial switch and list per mode) |
| `12_gun_shell.gd` | 325 | Gun: shell eject, keep-the-gun logic, pump racking |
| `13_name_machine.gd` | 209 | Name machine guard and lowering |
| `14_settings.gd` | 226 | Saved settings, scene scan, diagnostics, probes; (85) `_gopt_*`: the game's own options (volume, music, colour-blind, grey on death) |
| `15_help_sign.gd` | 253 | Bathroom controls sign and the tutorial check box |
| `16_locomotion.gd` | 355 | Walking, turning, blackout, rig guard, bounds |
| `17_gun_aim.gd` | 699 | Gun: pose, two-hand hold, nudge, aim, trigger, slow-motion boost (93: the dealer's gun turned at your head, `_dealer_aim_*`) |
| `18_inverter.gd` | 312 | Inverter item |
| `19_gun_hold.gd` | 803 | Gun: take, release, put down, clone, make, free-hand updates |
| `20_poke.gd` | 586 | Fingertip pressing: TV buttons, briefcase, key machine, click targets |
| `21_map_dump.gd` | 150 | Developer tool: walkable-area map dump |
| `22_adrenaline.gd` | 423 | Adrenaline item and stealing |
| `23_magnifier.gd` | 501 | Magnifying glass item (smash, lens, window onto the shell) |
| `24_phone.gd` | 226 | Burner phone item |
| `25_display.gd` | 282 | Retro colours, PC monitor view, (98) the lobby VHS overlay switched off |
| `26_handsaw.gd` | 304 | Handsaw item |
| `27_world_size.gd` | 280 | World size and height (gesture, buttons, labels) |
| `28_pause_menu.gd` | 1168 | Pause menu (87: tabs on the left, a row per setting with a sentence, sliders / switches / choices; 108: two levels, the first has Game / Options / VR options, the VR options hold the pages Display, Size & seat, Comfort, Controls, Hands, Multiplayer) (93: letter brightness, trigger / tutorial switches; 108: the hand room = the glowing hands the controllers are put into, `_hand_goal`, `_hand_match`, `_hand_cfg_*`) |
| `29_medicine.gd` | 266 | Expired medicine item (strip, pills) |
| `30_item_use.gd` | 289 | Using items: tick dispatcher helpers and the beer; (91) the can's pull tab (`_beer_tab_tick`, pinch and lift with the other hand before drinking) |
| `31_titem.gd` | 397 | Table items by hand: pick, carry, use, end (dispatcher) |
| `32_doors.gd` | 280 | Doors, bathroom leg kick, club hold |
| `33_items.gd` | 873 | Items on the table: take, carry, drop, hold pose, dealer hand shape (96: off behind `dealer_hand_items`; `ITEM_GRIP` has the inverter and the phone); (86) `_item_variant` / `_item_var_tick`: a grip per item state; (78) `ITEM_MIRROR`: how the left hand turns an item over to mirror the right hand's hold (97) `_whole_hand_local` / `_whole_hand_world`, the phone's "open" variant, `gr_variant_*` |
| `34_pointer.gd` | 483 | Laser pointer, 2D panel, buttons and input |
| `35_paper.gd` | 704 | The waiver / GOD letter (paper) and its reading (93: the letter's grading-undo shader) (97) whole-palm turn in the tuned hold |
| `36_cuffs.gd` | 295 | Handcuffs and the money briefcase |
| `37_mp.gd` | 479 | Multiplayer: your seat, laser click, practice table, aim -> look |
| `38_mp_hands.gd` | 615 | Multiplayer by hand: briefcase, the multiplayer-only items (jammer, remote); (91) `_mpr_*`: the remote is powered on by pressing three random glowing buttons (93: `_mpd_*` the game's message in front of the eyes) |
| `39_mp_items.gd` | 1884 | Multiplayer: hands (frames, squeezes, jammer buttons), the single-player items and shotgun on the multiplayer table, the gun holder waiting for the gun; (107: `_mph_copy_make`, box items as single-player copies; 106) the trigger's kick at once (`_mpg_prefire`), the item sounds played as you use the item (`_mpi_use_sound`, `MPS_EARLY_IDS`) |
| `40_grip_tuner.gd` | 1384 | (iteration 75-83) The grip tuner: the hand rig skinned at run time (finger / palm values, per-joint bend / side / twist with natural ranges and the inverse kinematics for pulling, `assets/hands/rig.json`), the saved grip per item (`user://vr_mod/vr_grips.cfg`, same for every game mode; (77) a left hand grip of its own, the tuned hand for the gun and the paper letter; (82) the shotgun's starting grip = a recreation of the game's own gun hand, `_tune_base`; (83) the whole hand + gun turn `apos` / `arot`, `_tune_straighten`, `_gun_tune_pose` with 4 parts), the panel (the room uses it as its third panel; (79) the in-game panel and its laser pointer are gone) (97) whole-palm rows for every item (`tuner_whole_btns`) |
| `41_grip_room.gd` | 1853 | (iteration 76-83) The grip tuner room (the only grip UI since 79; also in multiplayer): a world of its own with item buttons, the big hand on a workbench, joint handles pulled with the controllers (inverse kinematics lives in 40), the joint panel, holding the item to try it; (77) left / right hand grips, the shotgun and the paper letter as room items; (80) the bench equals the hand hold, a button hides the joint balls, the shotgun is read from the game's own scene in the background; (83) the whole hand + gun turn on the bench and the aim line, `_gr_release_all` (no press stays held by a panel) (97) `_gr_size_k`, `_gr_world_check`, `gr_ws`, 18 rows (open phone, remote), (98) `_gr_base_shape` (the bench hand never starts from "tuned") |
| `42_pills.gd` | 298 | (iteration 91) The pill bottle by hand: a grip for the bottle, a cap twisted off with the other hand (and its own grip), a closed bottle is not swallowed; (92) the note in front of the eyes, tablets in the bottle, the hand drawn on the cap |
| `43_online.gd` | 292 | (iteration 100) The VR mark in online play: the optional " [VR]" in your Steam name (put back on leaving / quitting / the next start), the friends-list status, the handshake in the lobby member data and the gold "VR" badge next to real mod players' names |
| `44_vr_lobby.gd` | 302 | (iteration 101) The VR-only lobby: the "VR ONLY" tick box above friends-only (host), the removal of players without the mod after a grace time, START held back meanwhile, the gold "VR ONLY" tag and the gold "VR" in the lobby search |
| `45_pose_share.gd` | 548 | (iteration 101) VR interactions for the other players: head, hands (shape), held item and gun sent between mod players on Steam P2P channel 7 (146 byte packet, 15 Hz) and drawn at their seat, the game's own pictures of them hidden meanwhile |
| `46_wave.gd` | 414 | (iteration 102, reworked in 103, 104, 105 and 106) The wave (open hand only: a raised hello or swinging at any height, once started the height does not matter), the victory sign (raised hello + a thumb BUTTON pressed; since 106 it STAYS once shown and a new press ends it) and the hands-up pose (106: both hands up and open): detectors, the shapes built from the hand rig, shared with the other players |
| `47_fingers.gd` | 366 | (iteration 105) Finger tracking: reads the controller's per-finger data through a hidden `OpenXRHand` node (the only route Godot 4.1.1 offers), turns it into five curls, and shows a skinned hand (GPU skinning of the hand rig, left hand mirrored) in the new pose shape `fingers`; trust gates, the setting `finger_tracking`, shared with the other players |
| `48_playtest.gd` | 290 | (142) Playtest reports: marks in the log (right stick / pause menu), the report zip with logs, settings, system info and Windows crash entries, and a notes file, on the Desktop |
| `../vr_boot.gd` | 322 | Entry: the three engine callbacks (`_ready`, `_process`, `_input`) that call everything every frame |

## The rules of the chain
(iteration 51) A later file may override an earlier function on purpose: same signature, and its body calls `super(...)` (39 does this for the item and gun hooks in multiplayer). `check_modules.py` allows exactly that.

1. A function may call functions of **its own file and of earlier files** directly.
2. To call a function of a **later** file, a stub with the same signature must exist in `01_forward.gd` (the real one, further down,
   overrides it at run time). Only a handful are needed (about 16 today).
3. A variable or constant must be declared **in the earliest file that uses it**. State that more than one file uses lives in `00_core.gd`;
   state used by one file only is declared at the top of that file.
4. New file: name it `NN_name.gd` with `extends "NN-1_previous.gd"`, and make the file that followed it extend the new one
   (or put it last: change the `extends` line of `../vr_boot.gd`).
5. Run `python3 tools/check_modules.py` (from the mod folder): it lists every rule violation. Then run `tests/run.sh` (see `tests/README.md`).

Finding code: functions keep their names; `grep -n "func _gun_pose" src/*.gd` finds it. The order inside a file follows the
old single-file order, so related functions sit together.
