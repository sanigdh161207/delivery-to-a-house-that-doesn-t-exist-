extends RefCounted

enum State { OBSERVATION, STALKING, HUNTING }
enum Cue { NONE, FLICKER, NOISE, FOOTSTEPS }

const STALK_AFTER := 26.0
const MAX_AGGRESSION := 8.0

var state := State.OBSERVATION
var aggression := 0.0
var elapsed := 0.0
var recovery_left := 0.0
var wrong_codes := 0
var _cue_left := 3.0
var _last_cue := Cue.NONE
var _rng := RandomNumberGenerator.new()

func escalate(amount: float) -> void:
	aggression = minf(MAX_AGGRESSION,aggression+amount)
	_update_phase()

func reject_code() -> void:
	wrong_codes += 1
	escalate(.35 if wrong_codes == 1 else .65)

func is_hunting() -> bool:
	return state == State.HUNTING

func enter_darkness(scripted: bool) -> void:
	if scripted or (state == State.STALKING and recovery_left <= 0.0):
		state = State.HUNTING

func leave_darkness() -> void:
	if !is_hunting():
		return
	state = State.STALKING
	recovery_left = lerpf(13.0,6.75,aggression/MAX_AGGRESSION)
	_cue_left = maxf(_cue_left,2.0)

func advance(delta: float, allow_cue: bool) -> Cue:
	elapsed += delta
	recovery_left = maxf(0.0,recovery_left-delta)
	_update_phase()
	if !allow_cue or is_hunting():
		return Cue.NONE
	_cue_left -= delta
	if _cue_left > 0.0:
		return Cue.NONE
	var pressure := aggression/MAX_AGGRESSION
	_cue_left = _rng.randf_range(lerpf(10.0,6.0,pressure),lerpf(16.0,11.0,pressure))
	var cues: Array[Cue] = [Cue.NOISE,Cue.FOOTSTEPS]
	if state == State.STALKING:
		cues.append(Cue.FLICKER)
	cues.erase(_last_cue)
	_last_cue = cues[_rng.randi_range(0,cues.size()-1)]
	return _last_cue

func _update_phase() -> void:
	if state == State.OBSERVATION and (elapsed >= STALK_AFTER or aggression >= 2.0):
		state = State.STALKING
		_cue_left = minf(_cue_left,1.4)
