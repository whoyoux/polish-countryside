extends SceneTree
## Zdjecia do gazetki: ktore wygrywa, podpis i miejsce kamery.

const Rules := preload("res://scripts/gameplay/photo_rules.gd")

var _failed := 0


func _initialize() -> void:
	_check(Rules.score_of(&"hurl", 0) > Rules.score_of(&"fall", 0), "lot jest lepszy od potkniecia")
	_check(Rules.score_of(&"fall", 2) == Rules.score_of(&"fall", 0) + 2 and Rules.score_of(&"fall", 9) == Rules.score_of(&"fall", 3), "kumple w kadrze dodaja punkty")
	for kind: StringName in Rules.KINDS:
		for roll in 4:
			var alone := Rules.caption(kind, "100%", [], roll)
			_check(alone.contains("100%") and not alone.contains("%s"), "%s: podpis ma imie" % kind)
			_check(Rules.caption(kind, "Zenek", ["Rysiek", "Janusz"], roll).contains("Rysiek, Janusz"), "%s: i kumpli" % kind)
	var hero: Array[Vector3] = [Vector3(5, 1, 5)]
	var open := func(_spot: Vector3, _point: Vector3) -> bool: return true
	var spot := Rules.camera_spot(hero, Vector3.FORWARD, open)
	_check(spot.distance_to(hero[0]) > 3.0 and spot.y > hero[0].y, "aparat stoi obok, a nie w oczach gracza")
	_check((spot - hero[0]).dot(Vector3.FORWARD) > 0.0, "i widzi twarz, a nie plecy")
	var walled := func(place: Vector3, _point: Vector3) -> bool: return place.x > 5.5
	_check(Rules.camera_spot(hero, Vector3.LEFT, walled).x > 5.5, "nie staje za sciana")
	var tight := func(place: Vector3, point: Vector3) -> bool: return place.distance_to(point) < 2.4
	_check(Rules.camera_spot(hero, Vector3.LEFT, tight) != Vector3.INF, "w ciasnym miejscu podchodzi blizej")
	var nowhere := func(_spot: Vector3, _point: Vector3) -> bool: return false
	_check(Rules.camera_spot(hero, Vector3.LEFT, nowhere) == Vector3.INF, "a gdy nic nie widac, nie robi zdjecia")
	print("zdjecia: ", "wszystko dobrze" if _failed == 0 else "%d bledow" % _failed)
	quit(1 if _failed > 0 else 0)


func _check(condition: bool, what: String) -> void:
	if not condition:
		_failed += 1
		print("BLAD ", what)
