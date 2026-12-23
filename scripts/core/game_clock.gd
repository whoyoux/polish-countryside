class_name GameClock
extends RefCounted
## Czas gry w sekundach: jak Time.get_ticks_msec, ale bez okresow pauzy (pauza dziala tylko w solo).
## Odliczania w rozgrywce powinny liczyc z niego, zeby pauza zatrzymywala cala gre.

static var _paused_total := 0.0
static var _paused_since := -1.0


static func now() -> float:
	var wall := Time.get_ticks_msec() / 1000.0
	var paused := _paused_total + (wall - _paused_since if _paused_since >= 0.0 else 0.0)
	return wall - paused


static func set_paused(paused: bool) -> void:
	var wall := Time.get_ticks_msec() / 1000.0
	if paused and _paused_since < 0.0:
		_paused_since = wall
	elif not paused and _paused_since >= 0.0:
		_paused_total += wall - _paused_since
		_paused_since = -1.0


static func is_paused() -> bool:
	return _paused_since >= 0.0
