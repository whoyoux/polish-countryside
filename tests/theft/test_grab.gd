extends SceneTree
## godot --headless --path . --script res://tests/theft/test_grab.gd

const Grab := preload("res://scripts/theft/grab.gd")
const STEP := 1.0 / 60.0

var _failures := 0


func _init() -> void:
	_test_moments()
	_test_no_click()
	_test_grace()
	_test_always_fair()
	print("grab: %s" % ("OK" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		printerr("FAIL: " + what)


## Klika, gdy znacznik dojedzie do `at`.
func _click_at(zone: float, at: float, sway := 0.0) -> Grab.Result:
	var grab := Grab.new(zone, sway)
	while grab.marker < at and grab.result == Grab.Result.WAITING:
		grab.tick(STEP)
	grab.press()
	return grab.result


func _test_moments() -> void:
	_check(_click_at(0.6, 0.6) == Grab.Result.SAVED, "a click on green saves the cans")
	_check(_click_at(0.6, 0.45) == Grab.Result.EARLY, "a click before green is too early")
	_check(_click_at(0.6, 0.75) == Grab.Result.LATE, "a click after green is too late")
	_check(_click_at(0.6, 0.6, 1.0) == Grab.Result.SAVED, "a drunk can save them too")
	var grab := Grab.new(0.6)
	while grab.marker < 0.45:
		grab.tick(STEP)
	grab.press()
	while grab.marker < 0.6 and grab.result == Grab.Result.WAITING:
		grab.tick(STEP)
	grab.press()
	_check(grab.result == Grab.Result.EARLY, "only the first click counts")


func _test_no_click() -> void:
	var grab := Grab.new(0.6)
	var seconds := 0.0
	while grab.result == Grab.Result.WAITING and seconds < 10.0:
		grab.tick(STEP)
		seconds += STEP
	_check(grab.result == Grab.Result.LATE, "no click means too late")
	_check(absf(seconds - Grab.SECONDS) < 0.05, "and it takes %.1f s" % Grab.SECONDS)


func _test_grace() -> void:
	var grab := Grab.new(0.6)
	grab.tick(STEP)
	grab.press()
	_check(grab.result == Grab.Result.WAITING, "a click right after the warning does not count")


## Takze zupelnie pijany ma czas zareagowac, a zielone pole miesci sie na pasku.
func _test_always_fair() -> void:
	for i in 200:
		var zone := Grab.random_zone()
		_check(zone - Grab.ZONE / 2.0 > 0.0 and zone + Grab.ZONE / 2.0 < 1.0, "green fits on the bar")
		var grab := Grab.new(zone, 1.0)
		var before := 0.0
		while Grab.judge(grab.marker, zone) == Grab.Result.EARLY:
			grab.tick(STEP)
			before += STEP
		_check(before >= 0.6, "there is time to react, got %.2f s" % before)
