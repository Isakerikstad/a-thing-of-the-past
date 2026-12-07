# res://scenes/minigames/trial_game.gd
class_name TrialGame
extends MinigamePanel
## Your trial in the Basilica Julia. The person you fought accuses you, a
## witness lies, you make a speech. Three rounds; each answer swings the
## fifteen jurors. Then they drop wax tablets in the urn: A (absolvo) frees
## you, C (condemno) sends you to the gladiator school. Either way a man in
## a clean toga is waiting (the next story step). Your item gives you a
## special answer in round two. Text: justice.json "trial".

enum Step { SAY, CHOOSE, VOTE, DONE }

const JURORS: int = 15
const START_VOTES: int = 6
## Votes needed to go free (a simple majority).
const FREE_VOTES: int = 8
const FLIP_SECONDS: float = 0.12
const VOTE_SECONDS: float = 0.16
const SCALE: float = 3.0
const SPRITE_SIZE: Vector2 = Vector2(16.0, 24.0)
const JUDGE_FEET: Vector2 = Vector2(320.0, 152.0)
const ACCUSER_FEET: Vector2 = Vector2(150.0, 160.0)
const YOU_FEET: Vector2 = Vector2(490.0, 160.0)
const JUROR_Y: float = 182.0
const PLAYER_TEXTURE: String = "res://assets/sprites/player_placeholder.png"
const FALLBACK_TEXTURE: String = "res://assets/sprites/npc/extra_a.png"

var _step: Step = Step.SAY
var _round: int = 0
var _queue: Array = []
var _line: Dictionary = {}
var _choices: Array = []
var _choice_index: int = 0
var _votes: int = START_VOTES
var _shown_votes: float = START_VOTES
var _counted: int = 0
var _vote_timer: float = 0.0
var _accuser: String = ""
var _textures: Dictionary = {}


func _ready() -> void:
	_accuser = Justice.opponent if not Justice.opponent.is_empty() else Justice.TEST_OPPONENT
	_textures = {
		"praetor": _load("res://assets/sprites/npc/praetor.png"),
		"accuser": _load("res://assets/sprites/npc/%s.png" % _accuser),
		"you": _player_texture(),
	}
	_start_round()


func _process(delta: float) -> void:
	super(delta)
	var before: int = roundi(_shown_votes)
	_shown_votes = move_toward(_shown_votes, float(_votes), delta / FLIP_SECONDS)
	if roundi(_shown_votes) != before:
		Sfx.play_ui(self, Sfx.TICK, -14.0, 1.6 if _votes > before else 0.8)
	if _step == Step.VOTE:
		_update_vote(delta)


func _unhandled_input(event: InputEvent) -> void:
	if _step == Step.CHOOSE and (event.is_action_pressed("move_up") or event.is_action_pressed("move_down")):
		get_viewport().set_input_as_handled()
		_choice_index = wrapi(_choice_index + (1 if event.is_action_pressed("move_down") else -1), 0, _choices.size())
		Sfx.play_ui(self, Sfx.TICK, -14.0, 1.3)
	elif event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		_on_interact()


func _on_interact() -> void:
	match _step:
		Step.SAY:
			Sfx.play_ui(self, Sfx.TICK, -10.0)
			_next_line()
		Step.CHOOSE:
			_answer(_choices[_choice_index])
		Step.DONE:
			_finish()


# ---------------------------------------------------------------- rounds


func _rounds() -> Array:
	var rounds: Variant = DataStore.get_justice("trial").get("rounds", [])
	return rounds if rounds is Array else []


func _start_round() -> void:
	var rounds: Array = _rounds()
	var part: Dictionary = rounds[_round] if _round < rounds.size() and rounds[_round] is Dictionary else {}
	if part.is_empty():
		_start_vote()
		return
	_queue = Justice.fill(_list(part.get("say", [])), _accuser)
	_choices = _list(part.get("choices", []))
	var item_choices: Variant = part.get("item_choices", {})
	if item_choices is Dictionary and not item_choices.is_empty():
		var mine: Variant = item_choices.get(GameState.item_id, item_choices.get("default", {}))
		if mine is Dictionary:
			_choices.push_front(mine)
	_step = Step.SAY
	_next_line()


## Shows the next line. When the round's lines run out, you answer.
func _next_line() -> void:
	if _queue.is_empty():
		if _choices.is_empty():
			_round += 1
			_start_round()
			return
		_step = Step.CHOOSE
		_choice_index = 0
		_line = {}
		return
	_line = _queue.pop_front()
	if str(_line.get("mood", "")) == "alarmed":
		Events.shake_requested.emit(3.0)


func _answer(choice: Dictionary) -> void:
	_votes = clampi(_votes + int(choice.get("votes", 0)), 0, JURORS)
	_queue = Justice.fill(_list(choice.get("lines", [])), _accuser)
	_choices = []
	_step = Step.SAY
	Sfx.play_ui(self, Sfx.CHEER if int(choice.get("votes", 0)) > 0 else Sfx.POP, -10.0)
	_next_line()


# ---------------------------------------------------------------- the vote


func _start_vote() -> void:
	_step = Step.VOTE
	_counted = 0
	_vote_timer = 0.6
	_line = {"speaker": "narrator", "text": str(_trial().get("vote", ""))}


## One tablet into the urn at a time.
func _update_vote(delta: float) -> void:
	_vote_timer -= delta
	if _vote_timer > 0.0:
		return
	if _counted >= JURORS:
		_step = Step.DONE
		Sfx.play_ui(self, Sfx.CHEER if _is_free() else Sfx.WHISTLE, -4.0)
		return
	_counted += 1
	_vote_timer = VOTE_SECONDS
	Sfx.play_ui(self, Sfx.TICK, -8.0, 1.4 if _counted <= _votes else 0.7)


func _is_free() -> bool:
	return _votes >= FREE_VOTES


## Flags the verdict and hands the praetor's last word to the text box.
func _finish() -> void:
	var free: bool = _is_free()
	GameState.flags["verdict_free" if free else "verdict_ludus"] = true
	GameState.add_stat("trials_won" if free else "trials_lost")
	Sfx.play_ui(self, Sfx.TICK, -8.0)
	finished.emit(Justice.fill(_list(_trial().get("free" if free else "guilty", [])), _accuser))


func _trial() -> Dictionary:
	return DataStore.get_justice("trial")


func _list(value: Variant) -> Array:
	return (value as Array).duplicate() if value is Array else []


func _load(path: String) -> Texture2D:
	return load(path if ResourceLoader.exists(path) else FALLBACK_TEXTURE) as Texture2D


func _player_texture() -> Texture2D:
	var player: Node = get_tree().get_first_node_in_group("player")
	var sprite: Sprite2D = player.get_node_or_null("Sprite") as Sprite2D if player != null else null
	return sprite.texture if sprite != null and sprite.texture != null else _load(PLAYER_TEXTURE)


# ---------------------------------------------------------------- drawing


func _draw() -> void:
	draw_box()
	write_centred(320.0, 52.0, str(_trial().get("title", "")), 14, GOLD)
	var rounds: Array = _rounds()
	if _round < rounds.size() and _step != Step.VOTE and _step != Step.DONE:
		write_centred(320.0, 68.0, str(rounds[_round].get("name", "")), 11, CREAM_DIM)
	draw_rect(Rect2(250.0, 124.0, 140.0, 30.0), Color("#DCC7A0"))   # the dais
	_draw_person("praetor", JUDGE_FEET, 1.0)
	_draw_person("accuser", ACCUSER_FEET, 1.0)
	_draw_person("you", YOU_FEET, -1.0)
	write_centred(ACCUSER_FEET.x, ACCUSER_FEET.y + 12.0, DataStore.get_speaker_name(_accuser), 10, RED)
	write_centred(YOU_FEET.x, YOU_FEET.y + 12.0, str(_trial().get("you", "")), 10, TEAL)
	_draw_jurors()
	match _step:
		Step.CHOOSE:
			_draw_choices()
		Step.VOTE, Step.DONE:
			_draw_vote()
		_:
			_draw_line()


func _draw_person(key: String, feet: Vector2, face: float) -> void:
	var texture: Texture2D = _textures.get(key) as Texture2D
	if texture == null:
		return
	var talking: bool = _speaker_key() == key
	var size: Vector2 = SPRITE_SIZE * SCALE
	var bob: float = absf(sin(Time.get_ticks_msec() / 90.0)) * -3.0 if talking else 0.0
	draw_set_transform(feet + Vector2(0.0, bob), 0.0, Vector2(face, 1.0))
	var frame: Rect2 = Rect2(Vector2.ZERO, SPRITE_SIZE.min(texture.get_size()))
	draw_texture_rect_region(texture, Rect2(Vector2(-size.x / 2.0, -size.y), size), frame)
	draw_set_transform(Vector2.ZERO)


## Which of the three drawn people says the current line.
func _speaker_key() -> String:
	var speaker: String = str(_line.get("speaker", ""))
	if speaker == "praetor":
		return "praetor"
	if speaker == "player":
		return "you"
	return "accuser" if speaker == _accuser else ""


## Fifteen jurors, each holding up A (gold) or C (red).
func _draw_jurors() -> void:
	var for_you: int = roundi(_shown_votes)
	for i: int in JURORS:
		var x: float = 96.0 + i * 30.0
		var voted: bool = _step in [Step.VOTE, Step.DONE] and i < _counted
		var a: bool = i < for_you
		draw_rect(Rect2(x, JUROR_Y + 6.0, 12.0, 12.0), Color("#DCC7A0"))
		draw_rect(Rect2(x + 3.0, JUROR_Y, 6.0, 6.0), Color("#A86F48"))
		if not voted:
			draw_rect(Rect2(x + 9.0, JUROR_Y - 2.0, 9.0, 11.0), GOLD if a else RED)
			write_centred(x + 13.5, JUROR_Y + 7.0, "A" if a else "C", 9, BOX_COLOR)
	var text: String = str(_trial().get("jurors", "%d %d")) % [for_you, JURORS]
	write_centred(320.0, JUROR_Y + 32.0, text, 11, GOLD if for_you >= FREE_VOTES else RED)


func _draw_line() -> void:
	if _line.is_empty():
		return
	var speaker: String = str(_line.get("speaker", ""))
	var who: String = DataStore.get_speaker_name(speaker) if speaker != "narrator" else ""
	write(Vector2(92.0, 236.0), who, 12, GOLD)
	write(Vector2(92.0, 252.0), str(_line.get("text", "")), 11, CREAM, 456.0)
	write(Vector2(92.0, 288.0), str(_trial().get("press", "")), 10, CREAM_DIM)


func _draw_choices() -> void:
	for i: int in _choices.size():
		var chosen: bool = i == _choice_index
		var text: String = ("> " if chosen else "  ") + str(_choices[i].get("text", ""))
		write(Vector2(92.0, 240.0 + i * 15.0), text, 12, GOLD if chosen else CREAM_DIM)
	write(Vector2(92.0, 288.0), str(_trial().get("help", "")), 10, CREAM_DIM)


func _draw_vote() -> void:
	write(Vector2(92.0, 236.0), str(_line.get("text", "")), 11, CREAM, 456.0)
	var a: int = mini(_counted, _votes)
	var c: int = maxi(_counted - _votes, 0)
	write_centred(220.0, 276.0, str(_trial().get("tally", "%d %d")) % [a, c], 13, CREAM)
	if _step == Step.DONE:
		var word: String = str(_trial().get("free_word" if _is_free() else "guilty_word", ""))
		write_centred(420.0, 276.0, word, 18, GREEN if _is_free() else RED)
		write(Vector2(92.0, 290.0), str(_trial().get("press", "")), 10, GOLD)
