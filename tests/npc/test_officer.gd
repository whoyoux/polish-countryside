extends SceneTree
## godot --headless --path . --script res://tests/npc/test_officer.gd

const OfficerRules := preload("res://scripts/npc/officer_rules.gd")
const ZulState := preload("res://scripts/gameplay/zul_state.gd")
const EYE := Vector3(0, 1.65, 0)
const STANDING := 1.5
const CROUCHED := 0.95

var _failures := 0


func _init() -> void:
	_test_offences()
	_test_view()
	_test_covers()
	_test_notice()
	print("officer: %s" % ("OK" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		printerr("FAIL: " + what)


func _test_offences() -> void:
	var zul := ZulState.new()
	_check(not OfficerRules.offends(zul, false), "a tipsy villager is left alone")
	_check(OfficerRules.offends(zul, true), "drinking is an offence")
	zul.promile = OfficerRules.TOO_DRUNK
	_check(OfficerRules.offends(zul, false), "being too drunk is an offence")
	zul.blackout_left = 5.0
	_check(not OfficerRules.offends(zul, true), "someone unconscious is left alone")


func _sees(at: Vector3, crouch := 0.0, alert := false, yaw := 0.0) -> bool:
	return OfficerRules.in_view(EYE, yaw, at, crouch, alert)


func _test_view() -> void:
	_check(_sees(Vector3(0, STANDING, 15)), "sees ahead")
	_check(not _sees(Vector3(0, STANDING, 17)), "but not too far")
	_check(_sees(Vector3(0, STANDING, 17), 0.0, true), "further when alert")
	_check(not _sees(Vector3(0, STANDING, -5)), "not behind")
	_check(_sees(Vector3(0, STANDING, -5), 0.0, false, PI), "unless turned around")
	_check(_sees(Vector3(5, STANDING, 5)), "sees 45 degrees to the side")
	_check(not _sees(Vector3(5, STANDING, 0)), "but not 90")
	_check(_sees(Vector3(5, STANDING, 0), 0.0, true), "90 when alert")
	_check(_sees(Vector3(0, CROUCHED, 7), 1.0) and not _sees(Vector3(0, CROUCHED, 9), 1.0), "crouching halves the distance")
	_check(_sees(EYE + Vector3.DOWN * 0.2), "someone in the same spot is seen")


func _test_covers() -> void:
	# Zboze ma metr i zaczyna sie 5 m przed dzielnicowym.
	var field: Array[AABB] = [AABB(Vector3(-10, 0, 5), Vector3(20, 1.0, 20))]
	_check(not OfficerRules.is_covered(field, EYE, Vector3(0, STANDING, 8)), "someone standing sticks out of the crops")
	_check(OfficerRules.is_covered(field, EYE, Vector3(0, CROUCHED, 8)), "someone crouching disappears")
	_check(OfficerRules.is_covered(field, Vector3(0, 1.65, 7), Vector3(0, CROUCHED, 12)), "also when he walks into the crops")
	_check(not OfficerRules.is_covered(field, Vector3(0, 1.65, 7), Vector3(0, CROUCHED, 8.5)), "until he gets close")
	_check(not OfficerRules.is_covered(field, EYE, Vector3(0, CROUCHED, 4)), "crouching in front of the crops is not enough")
	var bush: Array[AABB] = [AABB(Vector3(-1, 0, 5), Vector3(2, 1.3, 2))]
	_check(OfficerRules.is_covered(bush, EYE, Vector3(0, CROUCHED, 8)), "a bush covers what is behind it")
	_check(not OfficerRules.is_covered(bush, EYE, Vector3(3, CROUCHED, 8)), "but not what is next to it")


func _test_notice() -> void:
	_check(is_equal_approx(OfficerRules.notice_seconds(0.0), OfficerRules.NOTICE_NEAR), "quick from up close")
	_check(is_equal_approx(OfficerRules.notice_seconds(100.0), OfficerRules.NOTICE_FAR), "slow from far away")
	_check(OfficerRules.notice_seconds(OfficerRules.VIEW_DISTANCE) < OfficerRules.DRINKING_SECONDS, "one beer in view is enough to notice")
