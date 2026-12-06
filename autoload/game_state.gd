# res://autoload/game_state.gd
extends Node
## Run-wide state: the chosen item, the input mode and story flags.

enum Mode { EXPLORE, DIALOGUE, CUTAWAY, TRANSITION }

var item_id: String = ""
var mode: Mode = Mode.EXPLORE
## Flags set by chats (runner episodes), e.g. "r3_1". Keys only.
var flags: Dictionary = {}
