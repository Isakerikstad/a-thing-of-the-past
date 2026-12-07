# res://scenes/maps/hospital.gd
extends CityMap
## The sick ward of Aesculapius on the Tiber Island. Somebody is always
## letting go: every few seconds a patient makes a noise, says so, and
## jumps a little. Painted by tools/onion_street/hospital.py.

const PATIENTS: Array[String] = ["pansa", "opimia", "celadus", "syrus"]
const NOISE_GAP: Vector2 = Vector2(4.0, 9.0)
const NOISE_PITCH: Vector2 = Vector2(0.7, 1.4)
const NOISE_DB: float = -8.0
const BUBBLE_SECONDS: float = 1.4

var _noise_left: float = 2.0


func _process(delta: float) -> void:
	if GameState.mode != GameState.Mode.EXPLORE:
		return
	_noise_left -= delta
	if _noise_left > 0.0:
		return
	_noise_left = randf_range(NOISE_GAP.x, NOISE_GAP.y)
	_let_go()


func _let_go() -> void:
	var patients: Array[Node2D] = []
	for child: Node in _entities.get_children():
		if child is Npc and (child as Npc).npc_id in PATIENTS:
			patients.append(child as Node2D)
	if patients.is_empty():
		return
	var patient: Node2D = patients.pick_random()
	Sfx.play_at(patient, Sfx.FART, NOISE_DB, randf_range(NOISE_PITCH.x, NOISE_PITCH.y))
	var bubble: SpeechBubble = patient.get_node_or_null("Bubble") as SpeechBubble
	if bubble != null and not bubble.is_talking():
		bubble.say(DataStore.robbery_text("hospital", "noises"), BUBBLE_SECONDS)
	var motion: BodyMotion = patient.get_node_or_null("Motion") as BodyMotion
	if motion != null:
		motion.jolt()
