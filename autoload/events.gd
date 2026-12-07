extends Node
## Signals only. Used to talk across branches of the scene tree.

## Lines are dictionaries with speaker, mood and text.
signal dialogue_requested(lines: Array)
signal dialogue_finished
## The player walked into a door or a district edge (map id, spot name).
signal map_exit_entered(map_id: String, spot_name: String)
## Main finished loading a map through a door and faded back in.
signal map_entered(map_id: String)
## The player started talking to this person (camera leans in).
signal talk_started(person: Node2D)
## The text box began a line (the speaker reacts).
signal line_started(speaker: String, mood: String)
## Something jolted the screen. Strength in pixels.
signal shake_requested(strength: float)
