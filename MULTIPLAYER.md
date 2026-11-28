# Multiplayer in VR: research notes and plan

Status (2026-11-12, iteration 44): first version written, **never run in a real lobby or match** (only offline tests with stand-ins for the game's multiplayer classes). Done: phase 0, phase 1, and the hand part of phase 2 as "squeeze = click" (below). Not done: item gestures in multiplayer (drink, smoke, ...), phase 3, VR presence.

What iteration 44 does (code in `src/37_mp.gd`):
- `mp_lobby`: handled like the main menu (the game's screen on the floating panel, laser + trigger).
- `mp_main`: the single-player hooks stay out. Your own user instance is the `user_properties` node with `is_active` true. You sit where its camera is at the `home` socket (big scale, 13.2 units per metre, as at the single-player table); the other camera sockets (shells, health counter) are ignored, you look yourself.
- Laser: fed into the game's own mouse ray (`MP_MouseRaycast.result`, its own processing switched off, only while the game has `getting_selection` on). Trigger = `MP_InteractionManager.MainInteractionEvent()`.
- Hands: a squeeze with the hand on the shotgun, the briefcase intake, a grid slot or an item = the game's click on it (pick up the gun, take an item out of the briefcase, put it on a slot, use an item - including the remote, the jammer and stolen items after adrenaline). A fingertip on a jammer button (left / forward / right / confirm) presses it.
- (iteration 72) After an item is used by hand the turn comes back after the game's 0.6 s pick-up glide, not after its whole first-person animation (`MPII_SUB_SRC`: `MP_ItemInteraction.EndItemInteraction` called early, the game's own later call for that use skipped). Host only: the host's `MP_PacketVerification` checks `has_turn`.
- Choosing whom to shoot: the laser's direction (more than 25 degrees left / right of your seat's forward) sets the mouse x the game reads (`MP_UserLook.CheckDirection`), so your character turns its head as for a flat player; pointing the laser at a player and pulling the trigger shoots them (the game's "hover pan object").
- Everything goes through the game's own functions; no packet is built by the mod.

Sources: the game's own multiplayer scripts and scenes (game version 2.2.0.6, decompiled copy in the private `VR Modding/Buckshot Roulette/multiplayer` folder; 96 scripts, scenes `mp_lobby.tscn` and `mp_main.tscn`). Game files are never copied into this repository. Only names and behaviour are noted here.

## How the game's multiplayer works

- **Scenes.** The menu leads to `res://multiplayer/scenes/mp_lobby.tscn` (lobby, match settings, matchmaking). A match runs in `mp_main.tscn` (root node `mp_main`). Both are separate from the single-player `main` scene, and none of the single-player scripts the mod hooks (`InteractionManager`, `ItemInteraction`, `RoundManager`, ...) exist there. The multiplayer versions are all new classes with an `MP_` prefix.
- **Network.** Steam P2P (`Steam.sendP2PPacket`, channel 0, reliable). A packet is a Dictionary turned into bytes and GZIP-compressed (`MP_PacketManager.gd`). Up to 4 players, one per seat ("socket" 0-3).
- **Host-authoritative.** A client never changes the game itself. It sends a *request* to the host (`send_p2p_packet_directly_to_host`). The host checks it in `MP_PacketVerification.VerifyPacket` (is it your turn, are you holding the shotgun, and so on) and sends the confirmed result to everyone. Clients ignore packets that do not come from the host.
- **Only a few kinds of request exist** (packet ids):
  - 10 pick up the shotgun, 12 shoot a seat (`socket_to_shoot`), 15 look left/forward/right
  - 17 grab an item from the briefcase, 19 place it on a grid slot
  - 22 use an item (`item_id`, `local_grid_index`, `item_socket_number`, `stealing_item`)
  - 24 secondary item action (jammer target seat, adrenaline steal slot)
- **No positions are sent.** Hands, camera and items are not synced as positions. Every player sees canned first-person or third-person animations started by the confirmed packets. What a VR player really does with their hands is invisible to the others; they see the normal animation of that player's character.
- **Local input path** (`MP_InteractionManager.gd`). The mouse ray (`MP_MouseRaycast`) finds an `MP_InteractionBranch`, and a left click calls `InteractWith(alias, branch)`. The aliases are `shotgun`, `hover pan object` (picking the player to shoot), `item grid`, `item briefcase intake`, `item` and `jammer button`. Those functions build the request packets. Looking left/forward/right comes from the mouse's x position (`MP_UserLook.CheckDirection`) and also sends a packet (15).
- **Timeouts.** Each player's turn, item distribution, adrenaline, jammer and target selection have time limits set by the host (`MP_GameStateManager.MAIN_timeout_duration_*`, match customization). Slow physical VR actions must fit inside them.
- **New items in multiplayer:** jammer (id 3, skips a chosen player) and remote (id 10, flips the turn order). Also present: magnifying glass 2, cigarettes 4, beer 5, adrenaline 8, inverter 9, plus the others.
- **Local test mode.** `GlobalVariables.mp_debugging` makes the match run locally with placeholder players and no Steam traffic (`MP_UserInstanceHandler._ready` starts the game straight away; packets go through `PipeData` locally). It is a developer switch, not reachable from the menus.

## Hands (iteration 49, `src/38_mp_hands.gd`)

The user asked for physical interactions instead of the laser and for the single-player ones to be reused. Reused: the single-player hold (`_item_hold_begin` / `_item_hold_apply`: the item in the closed fist, `ITEM_HOLD` per item; the multiplayer "magnifier" uses the single-player "magnifying glass" spec), the hand shapes, the frames, the beer's mouth-and-tilt test. A gesture ends in the game's own multiplayer request:
- briefcase: squeeze it -> the game's grab request (as a click); the item the game hands out (`item_manager.active_instance`) comes into the squeezing hand (its `MP_SeparateLerp` stopped); let go over a free slot (an allowed "item grid" branch within 20 cm) -> `item_manager.PlaceItemRequest(grid_index)` (the game glides it from the hand to the slot); let go elsewhere -> it glides back to the game's spot (`active_res.pos_out_briefcase_local`) and can be squeezed again.
- items: squeeze an allowed "item" branch -> in the hand; gestures: beer (opening at the mouth, tilted, 0.5 s), cigarettes / expired medicine (mouth), magnifier (eye), burner phone (ear), adrenaline (your other hand), handsaw (25 cm of strokes within 15 cm of the shotgun), inverter (wrist rolled 70 degrees), or the trigger for any item -> `item_interaction.InteractWithItemRequest(item, is_stealing_item)`; the game's own `PickupItem` then glides it from the hand into its animation. Let go without using it: back on its place.
- shotgun: squeeze -> the game's pickup request; once the game picks targets (`look_manager.checking`) the hand that took it aims: the player whose camera is within 25 degrees of the hand's pointing direction is framed, or yourself when the hand is within 35 cm of your head pointing at it; trigger -> `shotgun.Shoot(null, socket)`.
- The item keeps its own scale when handed back (the hold may scale it).
- Iteration 50: the shotgun in the hand. When the game has lifted its first-person gun (it asks whom to shoot), the mod measures that gun (`shotgun main parent/shotgun secondary parent/shotgun visible model parent` of your instance) relative to the game camera and where the game's hand holds it (`main parent hand_shotgun holding R2DELETE`), hides both and shows a copy in your fist, turned relative to the controller as it was to the camera. The other hand can take the pump (squeeze within 18 cm of a point 55 % of the way from the grip to the muzzle): the barrel then points from the first hand through the second and that hand sits on the pump. The barrel of the copy aims. The game still fires and racks on its hidden gun; physical racking is not possible in multiplayer (the game racks inside its own shot animation). Frames: the single-player "[ ]" frames are drawn in multiplayer too (they were only drawn in the single-player scene, so none of the multiplayer frames were visible): white pulsing on everything the game allows now (slots only while you hold an item from the briefcase), green on the one in reach and on the player the gun points at.
- Not yet (before iteration 50): the shotgun model in your hand (the game still shows its own first-person gun animation), racking, the jammer's target buttons are by fingertip (iteration 44), the dealer-style hand shapes of single player (they need the single-player scene's dealer hands).

## One grip for every mode (iteration 75, `src/40_grip_tuner.gd`)

The multiplayer table items are smaller than the single-player ones (0.63-0.87), and iteration 74 gave them their own smaller grip. Now an item is brought to its single-player size in the hand (`grip_size_match`, pause menu "Item size in hand") and has ONE grip, so the grip tuner's saved changes (`vr_grips.cfg`, keyed by the single-player item name) are the same in the practice table, a match and the single-player game. The tuner could be opened in a match too until iteration 79 removed it (the item had to be held; a trigger on the free hand presses the panel, the laser is shown while it is open even with "MP laser" off).

## Grip tuner room (iteration 76, `src/41_grip_room.gd`)

Iteration 80: nothing multiplayer-specific changed; the room's hold for a try and the game's hold (table items, the hand pick-up) are one code path (`_item_hold_begin` / `_item_hold_xf`), and the bench now shows exactly that hold for both hands, so a grip tuned in the room fits in multiplayer as in single player (the saved grip numbers are what matter; the multiplayer items are brought to the single-player size by `grip_size_match`).

Iteration 83: the room's click fix (`_gr_release_all`) applies to the multiplayer scenes too (the room there does not pause the tree; the stuck press was the same); the shotgun's whole hand + gun turn is part of the grip, so it is the same in every mode (`_gun_pose` is the single-player and multiplayer gun hold).
Iteration 82: nothing multiplayer-specific changed; the shotgun's grip (the room's recreation of the game's own gun hand, or whatever you saved) is the same in every mode, as every grip is.
Iteration 79: the room IS available in the multiplayer scenes now (the in-game tuner, the only way to tune there, was removed). `_gr_can_open` no longer refuses `_in_mp_scene()`. The room pauses the tree only in the single-player `main` scene (`gr_tree_paused = _in_main_scene()`), never in `mp_lobby` / `mp_main`, so the network keeps running; but the mod's own `_process` is skipped while the room is open (nothing of the mod is sent or updated) and the game goes on without you, so open it at the practice table or the lobby, not in the middle of a turn of a real match. Not verified in the headset. (Iteration 76 had refused it here: "it hides the game and pauses it, which a networked table must not do"; only the first half is true in these scenes.)

Iteration 77: the room also has the shotgun and the god letter / waiver (grips "shotgun" and "paper"), and a grip of its own for the left hand. In a match or at the practice table the multiplayer shotgun uses the same `_gun_pose` (17), so a saved shotgun grip applies there too (the hand is fixed to the gun like the game's gun hand); a saved paper grip applies to the paper letters of the single-player game. The room sets item grips at the exact single-player size; keep the pause menu's "Item size in hand: same in all modes" on so the table items are held at that size.
Iteration 78: in a match or at the practice table the left hand holds the table items (beer, cigarettes, medicine, handcuffs, magnifier, adrenaline) as the mirror image of the right hand's hold with the same face outward (`ITEM_MIRROR` in 33_items.gd); the dealer's own hands and the jammer / inverter / burner phone holds are not changed.

## Items and shotgun the single-player way (iteration 51, `src/39_mp_items.gd`)

The user (practice table, 13:21): almost none of the item interactions worked; many frames at once; the gun did not point with the hand; all of it should be exactly as in single player. Iteration 49/50 had their own simplified gestures (bring it to the mouth / eye / ear, wrist roll, trigger), a frame on everything the game allowed, and a copy of the game's first-person gun turned the way the game holds it to its camera (it measured the game's hand 3.6 model units below the gun: the gun hung beside the hand).

Now:
- **Items**: the multiplayer item models are single meshes (no lid, dial, blade, strip, cap). When a hand takes one, the game's item is hidden and the single-player item (`res://instances/item_*.tscn`, its scripts swapped for a stand-in) is laid exactly over it; then the single-player code runs as it is: pack flicked open and a cigarette taken out, beer drunk, magnifier smashed and looked through at the breech, barrel sawn, inverter dial turned with the other hand, pills stripped and eaten, phone flicked open and put to the ear, adrenaline cap pulled and the other arm jabbed, cuffs held out over the table. Where single player changes the game itself, the game's own multiplayer request is sent (`InteractWithItemRequest(item, is_stealing_item)`), at the moment the single-player code would use the item up (magnifier: the smash; phone: at the ear; the rest: when done). The host's answer has the shell in the chamber (`MAIN_shell_to_eject`): the magnifier shows it through the glass, the beer throws it out of the table gun. The game's own first-person animation of the item (and its first-person gun) is hidden; the table gun stays shown. Without an answer in 8 s the item shows again. Jammer and remote (multiplayer only): hold and pull the trigger (38).
- **Frames**: only what a hand is at (nearest within twice its reach), one per hand, as in single player.
- **Adrenaline (iteration 87)**: while you steal, the seat glides to the game's "steal item view" socket and is pushed on (`mp_steal_p`) so the other players' items are within reach of the hands (log `[mp] stealing: the others' items (n) are x m further on than the game's view`).
- **Shotgun**: the centerpiece gun's mesh is the single-player mesh moved by `MPG_OFF`; the single-player gun code runs on a node at that offset: the stock in your fist, the barrel where your hand points, the other hand on the barrel, recoil. Taking it does not tell the game (as in single player): open your hand over its place to put it back. Pull the trigger when it is aimed (steady 0.35 s) at a player (the nearest head within 25 degrees of the barrel) or at yourself (single-player test): the game's pickup request, then `Shoot` for that player once the game has lifted it. After the shot it settles back on the table. Physical racking does not exist in multiplayer (the game racks in its shot animation).
- **Single-player pieces**: the dealer's hand shapes (inverter, phone, gun) and the phone's screen pictures are read once from `res://scenes/main.tscn` in the background (`load_threaded_request`, the log says how long it took); without them the fist is used.

## Practice table (iteration 45)

(Iteration 46: the pause menu opens in the menus too; before that the button could not be reached.) Pause menu button "MP practice table" (only in the main menu or the multiplayer menu, outside a Steam lobby). It sets the game's developer switch `GlobalVariables.mp_debugging` and `GlobalSteam.STEAM_ID` = 1234 (the id the game's test setup makes the active player, "MIKE"), then loads `mp_main`. The game then starts a match at once with three placeholder players ("RAM", "CROM", "BIT"); every request is handled on your computer (`PipeData`), nothing goes to Steam. The placeholders never act (their `cpu_enabled` flag is not used by any game code), and the test settings have no timeouts, so the first practice match stopped after your item handout (user test 2026-11-12 12:35). Iteration 47: in practice mode only, `_mp_bots()` plays them: grab and place items until their handout ends, on their turn pick up the gun and shoot a random living player (a third of the time themselves). It hands their requests to the game's local test pipe (`packets.PipeData`), the only place the mod builds a request; practice mode has no network. When you leave `mp_main` (pause menu "Leave practice table", or the game's own exit) both values are put back (`_mp_practice_guard`). Side effect while practising: the game's debug keys are live (keyboard only).

## What the user saw in the first public-lobby test (2026-11-12)

- Joining worked: the game connected to a host, passed the version check and got the match settings. A joined player then waits until the host starts the match; the host did not start within a minute, so it looked stuck. Not a mod problem.
- Second look at the same log (user: "I set my lobby to public"): right, the lobby was public from 11:56 ("THE LOBBY IS NOW PUBLIC"), for about 8 minutes, and nobody joined. The lobby list showed only 1-3 lobbies worldwide at a time, each with one player waiting. Very few people are in public lobbies; the user also joined two other hosts (LSDTZ, Katia Managan), and neither started a match while he waited.
- Hosting: the game creates every lobby **friends-only** (`MP_LobbyManager.CreateLobby`); strangers cannot see it until the host presses the lobby's public/private button ("MP_LOBBY SET PUBLIC" message). Nobody could have joined.
- The lobby logs a shader error every frame (`multiplayer/misc/vhs3.gdshader` line 82, the game's own VHS effect): the game's shader, not the mod's.

## Can VR and flat-screen players play together?

Yes, in principle, if the VR player's game sends exactly the same request packets the flat-screen game would. The host and the other players cannot tell the difference: they only ever see requests like "pick up shotgun", "shoot seat 2" or "use item 9". The rules stay host-checked, so the mod cannot desync or cheat as long as it never builds its own packets and only calls the game's own request functions.

The same holds for several VR players, and for a VR host.

What others will **not** see: real VR hand and head movement. That would need extra mod-to-mod packets, which unmodded players would receive but never read. This is a stretch goal with risks (see the end).

## Plan

Each phase is a separate iteration with its own tests (mocks of the `MP_` classes) and a headset test.

**Phase 0: safe in multiplayer (small).**
- Detect `mp_lobby` and `mp_main` (scene names).
- In both, the mod does nothing to the game: no item, gun or table code, no single-player hooks. It shows the game's normal screen on the floating panel with the laser pointer, as in the main menu.
- This alone may already make multiplayer playable in VR as a "screen in VR". Check whether the lobby UI and the in-match mouse work through the panel. In-match clicks need the mouse ray, so the laser's point on the panel must become the game's mouse position.
- Test: open the lobby and a match with a friend; nothing breaks, no errors in the log.

**Phase 1: seated VR at the table with the laser.**
- Put the VR camera at the player's seat camera (`MP_CameraManager` sockets, camera `home` of your seat). Your head moves freely; the seat follows the game's camera moves (pan to the items, look at the target).
- Laser plus trigger on 3D things: set the local `MP_InteractionManager.activeInteractionBranch` to the branch the laser hits and call `MainInteractionEvent()`, the same path a mouse click takes.
- Looking left/forward/right: from the head's yaw instead of the mouse x. Same thresholds, same packet 15, sent only when the direction changes.
- Everything else (animations of your own character) plays as in the flat game.
- Test with the local test mode first (a mod switch that turns on `mp_debugging`, only when no lobby is open), then with a friend.

**Phase 2: hands.**
- Reuse the single-player hand code where the action matches a request:
  - Picking up the shotgun by hand calls `PickupShotgun()`.
  - Aiming the barrel at a seat and pulling the trigger calls `Shoot(null, seat)` with the seat the barrel points at.
  - Taking an item out of the briefcase calls `GrabItemRequest()`, putting it on a slot calls `PlaceItemRequest(grid)`.
  - Using an item with its gesture (drink, smoke, break the glass, dial, inject) calls `InteractWithItemRequest(item, stealing)` at the moment the gesture completes.
  - Jammer and remote get their own gestures (press the jammer's button for a seat, press the remote).
- The game's first-person animation for the request still plays; hide or shorten it as in single player, but only on your own screen.
- Watch the timeouts: show a small turn timer near the hands, and fall back to the laser if a gesture would run out of time.

**Phase 3: comfort and polish.** All four seats, the turning centerpiece, the end-of-match screen, being shot and revived (camera effects), disconnect handling.

**Stretch: VR presence.** Players without the mod can never see your real head and hands: every message of the game starts a fixed animation, none carries a position, and a player's game only accepts messages from the host (checked in iteration 43/44: all ~30 message kinds). What they do see from a VR player: the normal animations, and while you choose whom to shoot, your character turning its head left / forward / right as you aim. Real head and hands for others need the mod on their side too: a small "viewer" part (could be in the same download, also for flat-screen players) that receives head and hand poses on a separate Steam channel and moves your character. Send only to players whose game answered "I have the mod", at a low rate, so unmodded players never get unread packets. Needs a look at how the multiplayer character models are built first.

## Rules for the multiplayer work

- Never build or send a packet ourselves (only exception: the practice table's placeholder players, local pipe only, never in a Steam lobby). Only call the game's own request functions (`PickupShotgun`, `Shoot`, `GrabItemRequest`, `PlaceItemRequest`, `InteractWithItemRequest`, `InteractWIthItemRequest_Secondary`, `MainInteractionEvent`).
- Never change the host's verification or game state directly.
- Turn `mp_debugging` on only for the local practice table, never while in a Steam lobby.
- Everyone in a lobby must run the same game version. The mod must not change that.

## Iteration 86 notes
- Grips per item state and off-hand gun spots are saved with the grips and apply in a match too (same code as single player). Items in a match are held with the same `_item_hold_begin`; the new `hold detail` log line also shows it for items from a match.

## Iteration 85 notes
- In a match the floating 2D panel only takes the laser while the MP laser is on or the game's own screen (Continue / Disconnect, opened from the pause menu's Options page with the game's "exit game" action, held 0.12 s and checked / repeated once by `_mp_menu_tick` since iteration 112; since 113 the node is found by its `viewing_ui` variable wherever it is, or by a visible Disconnect / Kick button, and the retry also sends an Escape key) is up; otherwise it is hidden (`_mp_panel_live`).
- Items in a match are held at the single-player size; for items without a fitted grip the size is learnt the first time they are held in single player (`sp_item_vol`).

- (iteration 113) The intro / end of a match at the big scale keeps the floor where the small scale had it (`_place_origin`): the head is raised, so you no longer stand in the ground.
- (iteration 114) That raise is only for the START of the intro: it fades out over 3 game units of camera travel (`_mp_raise_now`), so the walk no longer goes through walls.
- (iteration 122) Holding the saw (also a stolen one), the other hand can take the gun (visual only until the trigger). A "NETWORK LAG" notice fades in 2 s into any wait for the host (item from the box, item onto a slot, an item's use, the gun's lift, the shot) and out when the answer comes (`_net_wait` / `_net_lag_tick`).

## Review 123 (2026-11-22): two VR players, and flatscreen players with a VR host
Read from the mod's code and the game's decompiled multiplayer scripts (/tmp/mp in the session; MP_ItemInteraction, MP_ShotgunInteraction, MP_PacketManager, MP_GameStateManager). Nothing of this was tried with two headsets or with a flatscreen guest.
- **What travels between players.** The game: its own packets on Steam P2P channel 0, host authoritative; the mod never sends on it. Everything a VR player does that counts (taking the gun at the trigger, using an item, a box item, a slot) goes through the game's own calls, so every player, mod or not, gets the game's normal packets and plays its normal third-person animation. The mod's own channel 7 (45_pose_share, 15 Hz, unreliable) carries head, hands (shape, five finger curls), the gun and the held item, and only to players whose mod said "vr" in the lobby member data (43 handshake). The game accepts any P2P session (MP_PacketManager._on_p2p_session_request), so two guests reach each other too.
- **Two VR players.** Each sees the other's real head and hands (hand shapes, tracked fingers), the gun in the hand with its aim, the held item (the saw's blade state) at the other's real seat, smoothed; the game's own head / hands / item / gun pictures of that player are taken off the render layers while the poses are fresh (1.2 s) and come back when they stop. Not shared: the pump moving, the recoil, an item's moving parts (pill strip, lit cigarette, phone flap), the second before a picked-up item lifts. Fixed in 123: the gun / item shown twice while the other holds them before his game knows. Still to watch: the game's third-person animation of the other player's item use (after his use) is hidden while his poses are fresh, so the use itself is seen through his real hands only; the item's own animation (e.g. the beer can tipping) is not; a brief flicker is possible when an item he held is given back to the table picture.
- **Flatscreen guests (with or without the mod) and a VR host.** They get no poses (none are sent to them); they see the VR player as a normal player through the game's own animations: idle hands until the trigger / use, then the canned animation. The host's mod changes for everyone: (a) after the host's own shot the turn ends only when the host's gun is back on the table (MPE CheckIfEndingTurn waits, 90 s at most); (b) the host's own item use gives the turn back 0.7 s after the pick-up instead of after the whole animation (MPII); (c) the host's "gun holder" waits locally while the host holds the gun (MPC, local view only). A guest without the mod is not touched at all; a guest with the mod patches only his own scripts (his own view and requests). A VR-only lobby (opt-in switch) removes players without the mod in VR. Risks: a VR player is slower than a mouse, and the game's turn timeouts still run (the mod does not lengthen them); the host holding the gun after a shot delays everyone; the "host early shell answer" and the MP dealer aim items are still open.
- **A VR guest with a flatscreen host.** Works the same way; the waits for the host (gun lift, item use, box) are the host's network, now shown by the NETWORK LAG notice (122).
- (iteration 125) Aiming: other players' heads are taken at their seats (your head's place at your seat carried onto theirs), not from the game's camera nodes, which the game moves toward whoever a player looks at; your own head wins when the barrel is on it (`_mpg_aim`, `_mpg_seat_head`).
- (iteration 131) Solved, not the mod: the Quest recorder + grip held + aiming at your face makes the headset report the trigger as 0 (SP too). 126 / 128 / 130 removed; trigger edge back to 0.6.


## The new host gets no START button (the game's bug, checked 2026-11-28, iteration 137)

When the lobby's host leaves, Steam makes another member host. The game shows START only when every member is in `GlobalVariables.steam_id_version_checked_array` (`MP_LobbyUI.CheckAllVersions` / `CheckStartButton`). That list is filled only on the host's side, from the "check version" packet each player sends to the host when they join (`MP_LobbyManager.check_version` / `ReceivePacket_VersionCheck`). The new host never received those packets from the players who joined under the old host, so START stays hidden (the "checking" dots show instead) until those players leave and rejoin. The mod does not touch this (its VR ONLY gate only greys START, and only when VR ONLY is on). A possible mod fix: on becoming host, add the members who were already in the lobby to that list (they passed the old host's check). Not done; the user only asked.


## Crash on entering the lobby (2026-11-28, iteration 139)

One crash (log 13:47) a few seconds after entering `mp_lobby`, during the mod's background read of `res://scenes/main.tscn` (`_mpk_tick`). The read now starts 5 s after entering the MP scenes. The CRT shader compile failure and the "!version" error flood on entering the lobby are the game's own and happen every time.


## Crash when leaving a match (2026-11-28 14:15, iteration 140)

The log stops right after "exiting game and disbanding current lobby", the three "closing p2p sesion" lines and the VHS shader compile failure of the lobby scene: before the mod saw the new scene. Same pattern as iteration 89 (Windows: `Buckshot Roulette.exe` 0xc0000005 at offset 0xce4e4) and a Steam thread where the game closes after every multiplayer game without the mod. No mod cause found; compare the Event Viewer offset of the next one.
