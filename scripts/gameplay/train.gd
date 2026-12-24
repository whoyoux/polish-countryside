class_name Train
extends LifeModule
## Osobowy, ktory raz dziennie staje w Blotnicy. Pasazerowie wyrzucaja butelki i po odjezdzie peron jest ich pelen.
## Polozenie wynika z godziny, wiec kazda kopia gry liczy je sama. Gospodarz kladzie puszki i pilnuje torow:
## kogo potraci pociag, ten laduje w rowie bez polowy puszek.

const B := preload("res://scripts/village/builder.gd")
const East := preload("res://scripts/village/places_east.gd")

const ARRIVES := 12.0
const DWELL_SECONDS := 18.0
const RIDE_SECONDS := 9.0
const AWAY := 130.0
const LENGTH := 26.0
const HALF_WIDTH := 1.7

enum Phase { AWAY, COMING, STANDING, LEAVING }

var phase := Phase.AWAY

var _model: Node3D
var _solid: CollisionShape3D
var _stop_z := 0.0
var _hit := {}


func _ready() -> void:
	_stop_z = East.PLATFORM.get_center().y
	_model = B.group(self, "Train", Vector3(East.RAIL_X, 0, -AWAY))
	for i in 3:
		# Z tylu i z przodu kabina, a w srodku zwykly czlon.
		B.model(_model, "vehicles/train_car" if i == 1 else "vehicles/train_cab", Vector3(0, 0, -8.8 + i * 8.8), 180.0 if i == 0 else 0.0)
	B.sign_text(_model, "BŁOTNICA", Vector3(0, 3.12, 13.13), 0.2, Color("ffc83a"))
	var body := AnimatableBody3D.new()
	body.sync_to_physics = false
	_solid = CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.7, 3.2, LENGTH)
	_solid.shape = shape
	_solid.position.y = 1.9
	_solid.disabled = true
	body.add_child(_solid)
	_model.add_child(body)
	_model.visible = false


static func seconds_at(hour: float) -> float:
	return (hour - DayCycle.MORNING_HOUR) / (DayCycle.EVENING_HOUR - DayCycle.MORNING_HOUR) * DayRules.DAY_SECONDS


## Gdzie jest pociag o tej sekundzie dnia: [faza, z].
func where(time: float) -> Array:
	var since := time - seconds_at(ARRIVES)
	if since < 0.0 or since > RIDE_SECONDS * 2.0 + DWELL_SECONDS:
		return [Phase.AWAY, -AWAY]
	if since < RIDE_SECONDS:
		return [Phase.COMING, lerpf(-AWAY, _stop_z, ease(since / RIDE_SECONDS, 0.45))]
	if since < RIDE_SECONDS + DWELL_SECONDS:
		return [Phase.STANDING, _stop_z]
	return [Phase.LEAVING, lerpf(_stop_z, AWAY, ease((since - RIDE_SECONDS - DWELL_SECONDS) / RIDE_SECONDS, 2.2))]


func _physics_process(_delta: float) -> void:
	var now := where(life.day_cycle.time)
	if now[0] != phase:
		_change(now[0])
	_model.visible = phase != Phase.AWAY
	_model.position.z = now[1]
	if life.is_authority() and (phase == Phase.COMING or phase == Phase.LEAVING):
		_run_over()


func _change(next: Phase) -> void:
	# Zegar goscia bywa cofniety o ulamek sekundy, wiec faza moze na chwile wrocic. Nic to nie psuje.
	phase = next
	_solid.set_deferred("disabled", phase != Phase.STANDING)
	match phase:
		Phase.COMING:
			_hit.clear()
			life.subtitle.emit("", "Osobowy do Błotnicy wjeżdża na tor pierwszy. I jedyny.")
			if DisplayServer.get_name() != "headless":
				GameSound.play(GameSound.Kind.WHISTLE, self, Vector3(East.RAIL_X, 3, _stop_z), 8.0, 0.55)
		Phase.LEAVING:
			if life.is_authority():
				life.fill_event("train")


func _run_over() -> void:
	for player: Player in life.world.players():
		var to := player.global_position - _model.position
		var zul := life.zul_of(player.peer_id)
		if zul == null or _hit.has(player.peer_id) or absf(to.x) > HALF_WIDTH or absf(to.z) > LENGTH / 2.0 + 1.0:
			continue
		_hit[player.peer_id] = true
		zul.remove_empties(ceili(zul.empties_count() / 2.0))
		life.send_zul(player.peer_id)
		life.tell(player.peer_id, { "a": "move", "p": Vector3(East.RAIL_X + 5.0, 0.05, clampf(player.global_position.z, -60.0, 60.0)) })
		life.tell(player.peer_id, { "a": "note", "t": "Potrącił cię osobowy. Maszynista pomachał, puszki pojechały dalej." })
