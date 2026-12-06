# res://autoload/events.gd
extends Node
## Signals only. Used to talk across branches of the scene tree.

## Lines are dictionaries with speaker, mood and text.
signal dialogue_requested(lines: Array)
signal dialogue_finished

## Asks Main to play a Rome cutaway: "cut_03", "cut_04" or "cut_05".
signal cutaway_requested(cutaway_id: String)
