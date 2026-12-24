extends SceneTree
## Pogoda wynika z numeru dnia: kazdy rodzaj trafia sie rowno czesto, a deszcz i tecza koncza sie przed noca.

var _failed := 0


func _initialize() -> void:
	# Dopiero tutaj, bo skrypt testu kompiluje sie przed autoloadami.
	var weather: GDScript = load("res://scripts/gameplay/weather.gd")
	load("res://scripts/gameplay/day_events.gd").random_days = true
	_check(weather.kind_of(1) == weather.Kind.CLEAR, "pierwszy dzien jest pogodny")
	var orders := {}
	for week in 6:
		var seen := {}
		var order := []
		for i in weather.Kind.size():
			var day: int = 2 + week * weather.Kind.size() + i
			var kind: int = weather.kind_of(day)
			_check(kind == weather.kind_of(day), "dzien %d: u wszystkich ta sama pogoda" % day)
			seen[kind] = true
			order.append(kind)
		_check(seen.size() == weather.Kind.size(), "piatka %d: kazda pogoda raz %s" % [week, order])
		orders[str(order)] = true
	_check(orders.size() > 2, "kolejnosc sie zmienia")
	weather.forced = weather.Kind.SHOWER
	for day in range(2, 12):
		var rained := 0.0
		var shone := 0.0
		for step in 141:
			var now: Dictionary = weather.now_at(day, 8.0 + step * 0.1)
			rained = maxf(rained, now.rain)
			shone = maxf(shone, now.rainbow)
			for key: String in now:
				_check(now[key] >= 0.0 and now[key] <= 1.0, "%s miesci sie od 0 do 1" % key)
		_check(rained == 1.0 and shone > 0.99, "dzien %d: pada i jest tecza" % day)
		var night: Dictionary = weather.now_at(day, 21.5)
		_check(night.rain == 0.0 and night.rainbow == 0.0, "dzien %d: w nocy juz po wszystkim" % day)
	weather.forced = weather.Kind.FOG
	_check(weather.now_at(3, 8.0).mist == 1.0 and weather.now_at(3, 13.0).mist == 0.0, "mgla opada przed poludniem")
	print("pogoda: ", "wszystko dobrze" if _failed == 0 else "%d bledow" % _failed)
	quit(1 if _failed > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
		print("BLAD: ", what)
