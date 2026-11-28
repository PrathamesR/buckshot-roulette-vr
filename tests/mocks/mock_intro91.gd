extends Node
# (iteration 91) The pieces of the game's intro (bathroom) that the pill bottle code reads.
var intbranch_pillbottle: Node = null
var parent_pills: Node3D = null
var animator_pillchoice = null
var speaker_pillchoice = null
var btn_screen = null
var intbranch_bathroomdoor = null
var intbranch_crt = null
var answered := -1
func SelectedPill(v: bool) -> void:
	answered = 1 if v else 0
