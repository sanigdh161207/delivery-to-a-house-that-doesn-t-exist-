extends RefCounted

enum Seal { GENERATOR, MASK, WINE }

const MASK_SECONDS := 3.0

var seals_broken := 0
var wine_active := false
var painting_carried := false
var painting_mounted := false
var mask_seconds_left := 0.0
var _last_mask_cycle := -1
var _unsealed: Dictionary = {}

func unseal(artifact: Seal) -> bool:
	if is_unsealed(artifact):
		return false
	_unsealed[artifact] = true
	seals_broken += 1
	return true

func is_unsealed(artifact: Seal) -> bool:
	return _unsealed.has(artifact)

func carry_painting() -> bool:
	if painting_carried or painting_mounted:
		return false
	painting_carried = true
	return true

func mount_painting() -> bool:
	if !painting_carried or painting_mounted:
		return false
	painting_carried = false
	painting_mounted = true
	return true

func drink_wine() -> bool:
	if wine_active or !is_unsealed(Seal.WINE):
		return false
	wine_active = true
	return true

func player_speed_factor() -> float:
	return 1.25 if wine_active else 1.0

func ghost_speed_bonus() -> float:
	return 0.5 if wine_active else 0.0

func control_direction() -> float:
	return -1.0 if mask_seconds_left > 0.0 else 1.0

func activate_mask(blackout_left: float, cycle: int) -> bool:
	if !mask_ready(cycle) or blackout_left < MASK_SECONDS:
		return false
	mask_seconds_left = MASK_SECONDS
	_last_mask_cycle = cycle
	return true

func mask_ready(cycle: int) -> bool:
	return is_unsealed(Seal.MASK) and cycle != _last_mask_cycle

func tick_mask(delta: float, blackout: bool) -> void:
	mask_seconds_left = maxf(0.0,mask_seconds_left-delta) if blackout else 0.0
	if mask_seconds_left < 0.000001:
		mask_seconds_left = 0.0
