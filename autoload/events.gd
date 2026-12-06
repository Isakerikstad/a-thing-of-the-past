extends Node
## Signals only. Used to talk across branches of the scene tree.

## Lines are dictionaries with speaker, mood and text.
signal dialogue_requested(lines: Array)
signal dialogue_finished
## The player walked into a door or a district edge (map id, spot name).
signal map_exit_entered(map_id: String, spot_name: String)
