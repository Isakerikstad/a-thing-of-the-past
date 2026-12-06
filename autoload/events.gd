# res://autoload/events.gd
extends Node
## Signals only. Used to talk across branches of the scene tree.

## Lines are dictionaries with speaker, mood and text.
signal dialogue_requested(lines: Array)
signal dialogue_finished
