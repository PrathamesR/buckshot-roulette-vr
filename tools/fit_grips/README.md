# fit_grips: how the item grips of iteration 74 were found (offline, not run by the mod)

These are the scratch tools used once to fit a hand shape and a shift to each item. Paths are hard-coded to the work folders
(`/tmp/an` for these scripts, `/tmp/xb/out` for `bake_hands.gd`'s output, `/tmp/rel` for the repo) and the item models are read
from the game's own extracted `.tscn` files (`view.py`, `I = ...`): the game's files are not in this repo.

1. `export_rig.gd` (Godot, headless, next to `bake_hands.gd`): writes `rig.json`, the XR Tools hand's skeleton, weights and
   pose animations. `rig.py` replays the same skinning in Python (checked against the baked meshes: 5e-7 m).
2. `grips.py` / `items_cfg.py`: the item (game model, real size, the grasp point and axes of `ITEM_HOLD`) placed in the grip frame
   as `_item_hold_begin` places it; `solve.py` makes a signed-distance grid of it.
3. `solve2.py`: the cost: no hand surface inside the item (a small allowance), the palm and the inner side of every finger touching
   it, the part of the item near the hand wrapped. `run3.py <item> <scale>` fits the library pose (a slider along the "ladder"
   Grip, Grip 1, ... or one pure pose) and a 3-D shift; `joint.py <item>` fits one shape per item for both sizes.
4. `viewsol.py`: six-view pictures of the hand and the item, used to check by eye that each hold is natural.

What was chosen is in `ITEM_GRIP` (33_items.gd) and `SHAPES` (bake_hands.gd). A cost that only counted clipping gave hands
floating beside the item, so the cost trades a little clipping (up to about 1 cm) for a natural hold.

`compact_rig.py <rig.json> <out>` makes `assets/hands/rig.json` (the rig the in-game grip tuner skins at run time) from the `export_rig.gd` dump.

Iteration 78 (the left hand's mirror, `ITEM_MIRROR` in 33_items.gd; same hard-coded paths, game models read from the extracted `.tscn`):
`item_symmetry.py` prints how far each item is from the same on both sides of the middle plane of its a / b / c axis (mean distance of the
reflected surface points, as a share of the item's size); `mirror_fit.py` scores, for each item, the left-hand holds "turn the item over about
a / b / c" against the true mirror image of the right hand's hold (mean surface distance within 10 cm of the fist); `mirror_radius.py` does
the same at 3 / 4.5 / 6 / 10 cm from the fist (the handcuffs: about b near the fist, 0.23 to 0.6 cm; about c, the way it was, 0.7 cm and
the other face outward; boxes, cans, syringe and lens: about a, 0.05 to 0.25 cm).

Iteration 82 (the shotgun's starting grip, `GUN_ORIG_*` in 40_grip_tuner.gd): `fit_gun.gd` (Godot 4.1.1, headless, in the offline test project: `godot --headless --path tests/project -s fit_gun.gd`, add `-- refine` for the second pass without the bone values; paths are hard-coded to `/tmp/rel` for the mod and `/tmp/fit` for the work files) places the room's rig hand against the game's own gun hand. The target is `/tmp/fit/target_gun_units.json`: the vertices of the game's `dealer hand_shotgun right` mesh (`scenes/main.tscn`, the sub_resource that `_ensure_gun_pose` borrows) taken through `GUN_HAND_LIN` / `GUN_HAND_ORG` (17_gun_aim.gd) into the gun's model units, as a list of `[x, y, z]`; it is game data and is not in the repo. The cost is a clipped two-way mean nearest-point distance; the search is a (1+10) evolution strategy over position, turn and the 12 finger values (ten start turns), then the joints. The printed `FINAL` line is what went into the constants (rounded).
