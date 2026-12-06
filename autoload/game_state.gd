# res://autoload/game_state.gd
extends Node
## Run-wide state: the chosen item and the current input mode.

enum Mode { EXPLORE, DIALOGUE, CUTAWAY, TRANSITION }

var item_id: String = ""
var mode: Mode = Mode.EXPLORE
