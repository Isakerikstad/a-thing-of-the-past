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
## The text box began a line, with all its text (the gun goes off on "BANG").
signal line_shown(line: Dictionary)
## Something jolted the screen. Strength in pixels.
signal shake_requested(strength: float)
## The player picked an answer in the text box. The choice dictionary
## holds its text, "trust", "sets", "asses" and follow-up "lines".
signal choice_made(choice: Dictionary)
## Someone's trust in the player went up or down (new value 0-5).
signal trust_changed(npc_id: String, trust: int, amount: int)
## A mini-game should start now ("tali", "clap"). Main opens it.
signal minigame_requested(game_id: String)
## Float a short line over the street (journal finds, pots, thieves).
signal toast_requested(text: String, color: Color)
## The knife fight with a robber is over (true if the player won).
signal knife_fight_ended(won: bool)
## The player should stink for this many seconds (pots, the sick ward).
signal stink_requested(seconds: float)
