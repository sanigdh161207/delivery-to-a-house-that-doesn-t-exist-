extends RefCounted

enum State { OBSERVATION, STALKING, HUNTING }
enum Cue { NONE, DOORWAY, GLIMPSE, BEHIND, FLICKER, NOISE, CROSS, RUN, CRAWL, RUSH, FACE, SNAP, SWIPE, DROP, RISE, FOOTSTEPS }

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
	if state == State.OBSERVATION:
		_cue_left = _rng.randf_range(5.0,8.0)
		var roll := _rng.randf()
		if roll < .25: return Cue.SNAP
		if roll < .65: return Cue.FOOTSTEPS
		return Cue.DOORWAY
	var pressure := aggression/MAX_AGGRESSION
	_cue_left = _rng.randf_range(lerpf(3.1,1.65,pressure),lerpf(5.4,3.7,pressure))
	if _rng.randf() < lerpf(.12,.24,pressure):
		_cue_left += _rng.randf_range(3.5,6.5)
		return Cue.NONE
	var cues: Array[Cue] = [Cue.GLIMPSE,Cue.BEHIND,Cue.FLICKER,Cue.NOISE,Cue.CROSS,Cue.RUN,Cue.CRAWL,Cue.RUSH,Cue.FACE,Cue.SNAP,Cue.SWIPE,Cue.DROP,Cue.RISE,Cue.FOOTSTEPS]
	cues.append(Cue.DOORWAY)
	cues.erase(_last_cue)
	_last_cue = cues[_rng.randi_range(0,cues.size()-1)]
	return _last_cue

func _update_phase() -> void:
	if state == State.OBSERVATION and (elapsed >= STALK_AFTER or aggression >= 2.0):
		state = State.STALKING
		_cue_left = minf(_cue_left,1.4)
