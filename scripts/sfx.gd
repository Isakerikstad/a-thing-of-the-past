# res://scripts/sfx.gd
class_name Sfx
extends RefCounted
## Plays one-shot sounds. Placeholder sounds come from tools/sfx/build_sfx.py.

const TALK_BLIP: AudioStream = preload("res://assets/sfx/talk_blip.wav")
const STEPS: Array[AudioStream] = [
	preload("res://assets/sfx/step_1.wav"),
	preload("res://assets/sfx/step_2.wav"),
	preload("res://assets/sfx/step_3.wav"),
]
const BOX_OPEN: AudioStream = preload("res://assets/sfx/box_open.wav")
const TICK: AudioStream = preload("res://assets/sfx/tick.wav")
const POP: AudioStream = preload("res://assets/sfx/pop.wav")
const COIN: AudioStream = preload("res://assets/sfx/coin.wav")
const CHIME: AudioStream = preload("res://assets/sfx/chime.wav")
const FLAP: AudioStream = preload("res://assets/sfx/flap.wav")
const COO: AudioStream = preload("res://assets/sfx/coo.wav")
const FOUNTAIN_LOOP: AudioStream = preload("res://assets/sfx/fountain_loop.wav")
const STREET_LOOP: AudioStream = preload("res://assets/sfx/street_loop.wav")
const SPLAT: AudioStream = preload("res://assets/sfx/splat.wav")
const CLAP: AudioStream = preload("res://assets/sfx/clap.wav")
const CHEER: AudioStream = preload("res://assets/sfx/cheer.wav")
const RATTLE: AudioStream = preload("res://assets/sfx/rattle.wav")
const WHISTLE: AudioStream = preload("res://assets/sfx/whistle.wav")
const SLASH: AudioStream = preload("res://assets/sfx/slash.wav")
const PUNCH: AudioStream = preload("res://assets/sfx/punch.wav")
const FART: AudioStream = preload("res://assets/sfx/fart.wav")
const BANG: AudioStream = preload("res://assets/sfx/bang.wav")

## Pixels at which a world sound fades out completely.
const HEARING_PX: float = 320.0


## A sound with no place (text box, purse).
static func play_ui(owner: Node, stream: AudioStream, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	var player: AudioStreamPlayer = AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = pitch
	player.finished.connect(player.queue_free)
	owner.add_child(player)
	player.play()


## A sound in the street that gets quieter with distance.
static func play_at(owner: Node2D, stream: AudioStream, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	var player: AudioStreamPlayer2D = AudioStreamPlayer2D.new()
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = pitch
	player.max_distance = HEARING_PX
	player.finished.connect(player.queue_free)
	owner.add_child(player)
	player.play()


## Turns a WAV into an endless loop (once; the stream is shared).
static func make_loop(stream: AudioStream) -> AudioStream:
	var wav: AudioStreamWAV = stream as AudioStreamWAV
	if wav != null and wav.loop_mode == AudioStreamWAV.LOOP_DISABLED:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = int(wav.get_length() * wav.mix_rate)
	return stream
