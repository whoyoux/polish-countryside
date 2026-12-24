extends Node
## Wspolne narzedzia testow: sprawdzenia, czekanie na warunek i udawanie klawiszy.
## Wynik to kod wyjscia (0 dobrze, 1 zle) i linie "OK" albo "BLAD" w konsoli.

var main: Node
var failures := 0
var label := "test"


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func check(condition: bool, what: String) -> bool:
	print("%s [%s] %5.1f s  %s" % ["OK  " if condition else "BLAD", label, Time.get_ticks_msec() / 1000.0, what])
	if not condition:
		failures += 1
	return condition


## Czeka, az warunek bedzie spelniony, najwyzej `seconds`. Zwraca, czy sie udalo.
func until(condition: Callable, seconds := 5.0) -> bool:
	var deadline := Time.get_ticks_msec() + int(seconds * 1000.0)
	while not condition.call():
		if Time.get_ticks_msec() > deadline:
			return false
		await get_tree().process_frame
	return true


func expect(what: String, condition: Callable, seconds := 5.0) -> bool:
	return check(await until(condition, seconds), what)


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func press(action: String) -> void:
	_send(action, true)


func let_go(action: String) -> void:
	_send(action, false)


## Krotkie wcisniecie, na tyle dlugie, zeby zlapal je krok fizyki.
func tap(action: String) -> void:
	press(action)
	await get_tree().physics_frame
	await get_tree().physics_frame
	await get_tree().physics_frame
	let_go(action)
	await get_tree().physics_frame


func _send(action: String, pressed: bool) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = pressed
	Input.parse_input_event(event)


## Obraca wzrok gracza na punkt.
func look_at_point(player: Player, point: Vector3) -> void:
	var to := point - (player.global_position + Vector3.UP * player.head.position.y)
	player.yaw = atan2(-to.x, -to.z)
	player.pitch = atan2(to.y, Vector2(to.x, to.z).length())


func finish() -> void:
	print("%s [%s] bledow: %d" % ["KONIEC" if failures == 0 else "NIEUDANY", label, failures])
	# Godot potrafi pasc przy zamykaniu w srodku trwajacej gry, wiec najpierw z niej wychodzimy.
	if Net.is_online():
		Net._end("")
	# Takze wtedy, gdy test sam przed chwila wyszedl z gry, jak join.
	await get_tree().create_timer(0.3).timeout
	get_tree().quit(0 if failures == 0 else 1)
