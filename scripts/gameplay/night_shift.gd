class_name NightShift
extends LifeModule
## Nocna zmiana w PGR: co drugi wieczor ekipa zbiera sie pod brama i zamiast spac wynosi po ciemku duzy zlom.
## We dwoch niesie sie go z dwoch stron, w pojedynke ciagnie wolno i glosno. Gdy niosacy sie rozejda albo
## ktorys upadnie, zlom spada z hukiem, a stroz idzie tam, gdzie huknelo. Rzucona butelka go odciaga,
## a po wykreceniu korkow gasna lampy i stroz idzie je naprawiac. Lup oddaje sie przy dziurze w plocie.
## Wiadomosci: prosby "shift_join", "shift_lift" (rzecz "i"), "shift_put", "shift_fuse" i "shift_throw" (obrot "y", "x"),
## stan "shift" (wszystko naraz), "shift_crash" i "shift_scrape" (huk i szuranie w "p"), "shift_pay" (dzialka "n") i "shift_lob" (butelka z "f" do "t" w "s" sekund).

const B := preload("res://scripts/village/builder.gd")
const East := preload("res://scripts/village/places_east.gd")

enum Phase { OFF, ON, ENDING }

const EVERY_DAYS := 2
const CALL_HOUR := 19.0
const JOIN_HOUR := 20.0
const SHIFT_SECONDS := 180.0
const ENDING_SECONDS := 5.0
## Rodzaj -> grosze przy dziurze w plocie i nazwa w bierniku. Czesc idzie do Ursusa.
const KINDS := {
	&"engine": { "price": 6000, "name": "silnik" },
	&"bath": { "price": 4000, "name": "wannę" },
	&"radiator": { "price": 3000, "name": "żeliwny kaloryfer" },
	&"milk": { "price": 2500, "name": "bańki po mleku" },
	&"part": { "price": 0, "name": "część do Ursusa" },
}
const SPOTS: Array[Vector3] = [Vector3(79, 0, 22), Vector3(95, 0, 22), Vector3(80, 0, 50), Vector3(94, 0, 50), Vector3(97, 0, 43), Vector3(74, 0, 46)]
## Za dziura w plocie od strony drogi.
const DROP_OFF := Vector3(98.5, 0, 10.8)
const DROP_RADIUS := 2.6
const FUSES := Vector3(86.1, 1.3, 25.25)
const LAMPS: Array[Vector3] = [Vector3(77, 0, 30.5), Vector3(97.5, 0, 38.5)]

const DUO_PACE := 0.62
const SOLO_PACE := 0.34
## Dalej od siebie niosacy nie utrzymaja.
const MAX_APART := 3.4
const LOUD := 45.0
const DRAG_LOUD := 11.0
const DRAG_NOISE_SECONDS := 1.5
const FIX_SECONDS := 12.0
const FUSE_REST := 45.0
## Przy zapalonych lampach stroz widzi szerzej i dalej.
const LIT_SIGHT := 15.0
const LIT_ANGLE := deg_to_rad(38.0)
const THROW_SPEED := 13.0
const CAUGHT_HANGOVER := 70.0

var phase := Phase.OFF
var left := 0.0
var pot := 0
## Zapisani, a w trakcie: kto jest na nocce.
var crew: Array[int] = []
var lights_out := false
## { k, p, y, c }: rodzaj, miejsce i obrot, gdy lezy, oraz niosacy (najwyzej dwoch).
var things: Array[Dictionary] = []

var _models: Array[Node3D] = []
var _lamps: Array[Node3D] = []
var _called := -1
# Tylko u gospodarza.
var _caught := {}
var _fixing := 0.0
var _fuse_rest := 0.0
var _drag_in := 0.0
var _dragged_from := {}
## Butelki w locie: { p, s }.
var _flying: Array[Dictionary] = []


func _ready() -> void:
	# Po graczach, zeby niesiona rzecz nie zostawala w tyle.
	process_priority = 5
	var gate := B.group(self, "FuseBox", FUSES - Vector3.UP * 0.35)
	B.box(gate, Vector3(0.5, 0.7, 0.14), Vector3.ZERO, Color("5f7a6a"), false)
	B.sign_text(gate, "KORKI. NIE WYKRĘCAĆ", Vector3(0, 0.55, 0.08), 0.07, Color("ffd84a"))
	var board := B.group(self, "DropOff", DROP_OFF + Vector3(2.4, 0, 0.6))
	B.box(board, Vector3(0.1, 1.6, 0.1), Vector3.ZERO, Color("7a5a3a"), false)
	B.box(board, Vector3(1.5, 0.6, 0.05), Vector3(0, 1.1, -0.08), Color("ece7da"), false)
	var plate := B.group(board, "Plate", Vector3(0, 0, -0.11), 180.0)
	B.sign_text(plate, "SKUP NOCNY", Vector3(0, 1.5, 0), 0.24, Color("b3282d"))
	B.sign_text(plate, "NIE PYTAMY, NIE ŚWIECIMY", Vector3(0, 1.24, 0), 0.1, Color("26262a"))
	for at in LAMPS:
		var pole := B.group(self, "Lamp", at)
		B.box(pole, Vector3(0.14, 4.6, 0.14), Vector3.ZERO, Color("8d959a"), false)
		B.box(pole, Vector3(0.7, 0.12, 0.3), Vector3(0, 4.6, 0), Color("5b5e60"), false)
		var shine := B.group(pole, "Shine", Vector3(0, 4.5, 0))
		B.glow(shine, Vector3(0.56, 0.06, 0.24), Vector3(0, 0, 0), Color("fff0c0"))
		var bulb := OmniLight3D.new()
		bulb.position.y = -0.3
		bulb.omni_range = 15.0
		bulb.light_energy = 2.4
		bulb.light_color = Color("ffe2a0")
		shine.add_child(bulb)
		shine.visible = false
		_lamps.append(shine)


# --- Dla reszty gry -------------------------------------------------------------------------

func is_shift_day() -> bool:
	return life.day % EVERY_DAYS == 0


## Czy ten gracz niesie teraz duzy zlom.
func is_carrying(peer: int) -> bool:
	return thing_of(peer) >= 0


func thing_of(peer: int) -> int:
	for i in things.size():
		if (things[i].c as Array).has(peer):
			return i
	return -1


## Jaka czescia predkosci idzie niosacy.
func pace(peer: int) -> float:
	var index := thing_of(peer)
	if index < 0:
		return 1.0
	return DUO_PACE if things[index].c.size() == 2 else SOLO_PACE


func hour_ok() -> bool:
	return is_shift_day() and life.day_cycle.hour() >= JOIN_HOUR


## Dzien sie skonczyl. true, gdy noc ma jeszcze poczekac, bo trwa nocka.
func holds_night() -> bool:
	if phase == Phase.OFF and is_shift_day() and not crew.is_empty():
		_start()
	return phase != Phase.OFF


# --- Lokalny gracz ----------------------------------------------------------------------------

func candidates() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var player := life.world.local_player()
	var me := Net.local_id()
	if player == null:
		return found
	if hour_ok() and phase != Phase.ENDING and not (phase == Phase.ON and crew.has(me)):
		found.append({ "type": "shift_join", "point": (life.in_village("pgr_gate")[0] as Node3D).global_position + Vector3(1.5, 1.2, 0), "reach": 5.0, "size": 1.6 })
	if phase != Phase.ON:
		return found
	if is_carrying(me):
		# Niosac nie da sie patrzec na wszystko, wiec odlozyc mozna zawsze.
		var aim := -Basis.from_euler(Vector3(player.pitch, player.yaw, 0.0)).z
		return [{ "type": "shift_put", "point": player.global_position + Vector3.UP * player.head.position.y + aim * 0.6, "reach": 2.0, "size": 2.0 }]
	for i in things.size():
		if things[i].c.size() < 2:
			found.append({ "type": "shift_lift", "index": i, "point": place_of(i).origin + Vector3.UP * 0.35, "reach": Life.TALK_REACH, "size": 0.8 })
	if not lights_out:
		found.append({ "type": "shift_fuse", "point": FUSES, "reach": Life.REACH, "size": 0.5 })
	return found


func hint_for(target: Dictionary) -> String:
	match String(target.type):
		"shift_join":
			return tr("Wypisz się z nocki") if crew.has(Net.local_id()) else tr("Zapisz się na nockę w PGR")
		"shift_put":
			return tr("Odłóż po cichu")
		"shift_fuse":
			return tr("Wykręć korki")
	var thing := things[target.index]
	if thing.c.size() == 1:
		return tr("Złap z drugiej strony")
	return tr("Podnieś %s") % tr(KINDS[thing.k]["name"])


func use_target(target: Dictionary) -> void:
	life.request({ "a": String(target.type), "i": int(target.get("index", -1)) })


func _physics_process(_delta: float) -> void:
	var player := life.world.local_player()
	var zul := life.local_zul()
	if phase != Phase.ON or player == null or zul == null or not player.has_control() or not zul.can_act() or player.is_fallen() or is_carrying(player.peer_id):
		return
	if Input.is_action_just_pressed("use") and East.PGR.grow(8.0).has_point(Vector2(player.global_position.x, player.global_position.z)) and zul.empties.get(&"glass_bottle", 0) > 0:
		life.request({ "a": "shift_throw", "y": player.yaw, "x": player.pitch })


# --- Gospodarz ---------------------------------------------------------------------------------

func handle(peer: int, player: Player, zul: ZulState, message: Dictionary) -> bool:
	var action := String(message.a)
	if not action.begins_with("shift_"):
		return false
	if not zul.can_act() or player.is_fallen():
		return true
	match action:
		"shift_join":
			_join(peer, player)
		"shift_lift":
			_lift(peer, player, int(message.get("i", -1)))
		"shift_put":
			var index := thing_of(peer)
			if index >= 0:
				_let_go(index, peer)
				_send()
		"shift_fuse":
			_pull_fuses(peer, player)
		"shift_throw":
			_throw(player, zul, float(message.get("y", 0.0)), float(message.get("x", 0.0)))
	return true


func _join(peer: int, player: Player) -> void:
	if not hour_ok() or phase == Phase.ENDING or player.global_position.distance_to((life.in_village("pgr_gate")[0] as Node3D).global_position) > 8.0:
		return
	if _caught.has(peer):
		life.tell(peer, { "a": "note", "t": "Stróż zapamiętał twoją gębę. Na dziś koniec roboty." })
		return
	if crew.has(peer):
		if phase == Phase.OFF:
			crew.erase(peer)
	else:
		crew.append(peer)
		life.tell(peer, { "a": "note", "t": "Jesteś na liście. Zaczynamy o 22:00, latarek nie bierzemy." if phase == Phase.OFF else "Dołączasz do nocki. Schyl się i nie kaszl." })
	_send()


func _start() -> void:
	phase = Phase.ON
	left = SHIFT_SECONDS
	pot = 0
	lights_out = false
	_caught.clear()
	_fixing = 0.0
	_fuse_rest = 0.0
	_flying.clear()
	things.clear()
	var places := SPOTS.duplicate()
	places.shuffle()
	var kinds: Array[StringName] = [&"engine", &"bath", &"radiator", &"milk"]
	if not life.tractor.is_built():
		kinds.push_front(&"part")
	for i in kinds.size():
		things.append({ "k": kinds[i], "p": places[i], "y": randf() * TAU, "c": [] })
	_send()
	for peer in crew:
		life.tell(peer, { "a": "note", "t": "Nocka! Wynieście złom do dziury w płocie z tyłu, od strony drogi. We dwóch lżej i ciszej." })


func _lift(peer: int, player: Player, index: int) -> void:
	if phase != Phase.ON or index < 0 or index >= things.size() or things[index].c.size() >= 2 or is_carrying(peer):
		return
	if player.global_position.distance_to(place_of(index).origin) > Life.HOST_REACH:
		return
	if _caught.has(peer):
		life.tell(peer, { "a": "note", "t": "Stróż zapamiętał twoją gębę. Na dziś koniec roboty." })
		return
	if not crew.has(peer):
		crew.append(peer)
	things[index].c.append(peer)
	_send()


## Jeden z niosacych puszcza. Gdy nikt nie zostal, rzecz lezy tam, gdzie byla.
func _let_go(index: int, peer: int) -> void:
	var at := place_of(index)
	(things[index].c as Array).erase(peer)
	if things[index].c.is_empty():
		things[index].p = Vector3(at.origin.x, 0.0, at.origin.z)
		things[index].y = at.basis.get_euler().y
	_dragged_from.erase(index)


func _crash(index: int) -> void:
	var at := place_of(index).origin
	for peer: int in things[index].c.duplicate():
		_let_go(index, peer)
		life.tell(peer, { "a": "note", "t": "Poszło na ziemię! Słychać było do Miasta." })
	life.broadcast({ "a": "shift_crash", "p": at })
	noise(at, LOUD)
	_send()


## Stroz slyszy halas w promieniu `loud` i idzie sprawdzic.
func noise(point: Vector3, loud: float) -> void:
	life.watchman.hear(point, loud)


func _pull_fuses(peer: int, player: Player) -> void:
	if phase != Phase.ON or lights_out or player.global_position.distance_to(FUSES) > Life.HOST_REACH:
		return
	if _fuse_rest > 0.0:
		life.tell(peer, { "a": "note", "t": "Stróż dopiero co je dokręcił. Jeszcze ciepłe." })
		return
	lights_out = true
	_fixing = 0.0
	_send()
	for other in crew:
		life.tell(other, { "a": "note", "t": "Ciemność! Stróż idzie do korków, macie chwilę." })


func _throw(player: Player, zul: ZulState, yaw: float, pitch: float) -> void:
	if phase != Phase.ON or is_carrying(player.peer_id) or zul.empties.get(&"glass_bottle", 0) < 1:
		return
	zul.empties[&"glass_bottle"] -= 1
	if zul.empties[&"glass_bottle"] == 0:
		zul.empties.erase(&"glass_bottle")
	life.send_zul(player.peer_id)
	var from := player.global_position + Vector3.UP * player.head.position.y
	var speed := -Basis.from_euler(Vector3(clampf(pitch, -1.4, 1.4) + 0.2, yaw, 0.0)).z * THROW_SPEED
	var space := get_world_3d().direct_space_state
	var at := from
	var seconds := 0.0
	while seconds < 4.0 and at.y > 0.0:
		var next := at + speed * 0.05
		speed.y -= 9.8 * 0.05
		seconds += 0.05
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at, next, Item.LAYER_WORLD, [player.get_rid()]))
		at = hit.position if not hit.is_empty() else next
		if not hit.is_empty():
			break
	at.y = maxf(at.y, 0.05)
	life.broadcast({ "a": "shift_lob", "f": from, "t": at, "s": seconds })
	_flying.append({ "p": at, "s": seconds })


## Stroz zlapal kogos w PGR-ze. Wola to Watchman.
func caught(peer: int) -> void:
	if phase != Phase.ON:
		return
	var index := thing_of(peer)
	if index >= 0:
		_crash(index)
	_caught[peer] = true
	crew.erase(peer)
	life.charge_fine(peer)
	life.tell(peer, { "a": "note", "t": "Koniec nocki. Bez udziału w zysku, za to z mandatem i porannym kacem." })
	_send()


func host_tick(delta: float) -> void:
	for peer in crew.duplicate():
		if not life.zuls.has(peer) or life.zul_of(peer).is_out():
			crew.erase(peer)
			_send()
	match phase:
		Phase.ON:
			_run_shift(delta)
		Phase.ENDING:
			left -= delta
			if left <= 0.0:
				_finish()


func _run_shift(delta: float) -> void:
	left = maxf(left - delta, 0.0)
	_fuse_rest = maxf(_fuse_rest - delta, 0.0)
	var guard := life.watchman
	guard.sight = Watchman.BEAM if lights_out else LIT_SIGHT
	guard.view_angle = Watchman.BEAM_ANGLE if lights_out else LIT_ANGLE
	_tick_fuses(delta)
	for bottle in _flying.duplicate():
		bottle.s -= delta
		if bottle.s <= 0.0:
			_flying.erase(bottle)
			noise(bottle.p, LOUD)
	for i in range(things.size() - 1, -1, -1):
		_tick_thing(i)
	_drag_in -= delta
	if _drag_in <= 0.0:
		_drag_in = DRAG_NOISE_SECONDS
		_drag_noise()
	if left <= 0.0 or crew.is_empty() or things.is_empty():
		_end()


func _tick_fuses(delta: float) -> void:
	var guard := life.watchman
	guard.blind = false
	if not lights_out:
		return
	var at := Vector3(FUSES.x, 0.0, FUSES.z + 1.0)
	if guard.prey != 0:
		return
	if not guard.is_near(at):
		guard.hear(at, INF)
		return
	# Zajety korkami nie widzi nic poza nimi.
	guard.blind = true
	guard.hold_at(FUSES)
	_fixing += delta
	if _fixing >= FIX_SECONDS:
		lights_out = false
		guard.blind = false
		_fuse_rest = FUSE_REST
		_send()


func _tick_thing(index: int) -> void:
	var carriers: Array = things[index].c
	if carriers.is_empty():
		return
	var bodies: Array[Player] = []
	for peer: int in carriers.duplicate():
		var player := life.world.player_of(peer)
		var zul := life.zul_of(peer)
		if player == null or zul == null:
			_let_go(index, peer)
			_send()
			return
		if player.is_fallen() or not zul.can_act():
			_crash(index)
			return
		bodies.append(player)
	if bodies.size() == 2 and bodies[0].global_position.distance_to(bodies[1].global_position) > MAX_APART:
		_crash(index)
		return
	var at := place_of(index).origin
	if Vector2(at.x - DROP_OFF.x, at.z - DROP_OFF.z).length() < DROP_RADIUS:
		_deliver(index)


func _deliver(index: int) -> void:
	var kind: StringName = things[index].k
	things.remove_at(index)
	pot += int(KINDS[kind]["price"])
	_dragged_from.clear()
	_send()
	if kind == &"part":
		life.tractor.add_part()
		return
	for peer in crew:
		life.tell(peer, { "a": "note", "t": "Jest! Towar za płotem, wracajcie po następny." })


func _drag_noise() -> void:
	for i in things.size():
		if things[i].c.size() != 1:
			_dragged_from.erase(i)
			continue
		var at := place_of(i).origin
		if _dragged_from.has(i) and at.distance_to(_dragged_from[i]) > 0.4:
			noise(at, DRAG_LOUD)
			life.broadcast({ "a": "shift_scrape", "p": at })
		_dragged_from[i] = at


func _end() -> void:
	phase = Phase.ENDING
	left = ENDING_SECONDS
	for thing in things:
		(thing.c as Array).clear()
	things.clear()
	var guard := life.watchman
	guard.blind = false
	guard.sight = Watchman.BEAM
	guard.view_angle = Watchman.BEAM_ANGLE
	@warning_ignore("integer_division")
	var share := pot / maxi(crew.size(), 1) / 10 * 10
	for peer in crew:
		life.zul_of(peer).add_money(share)
		life.send_zul(peer)
		life.tell(peer, { "a": "shift_pay", "n": share })
	_send()


func _finish() -> void:
	phase = Phase.OFF
	crew.clear()
	lights_out = false
	_send()
	life.day_cycle.host_night()
	for peer: int in _caught:
		var zul := life.zul_of(peer)
		if zul != null:
			zul.hangover = maxf(zul.hangover, CAUGHT_HANGOVER)
			life.send_zul(peer)
	_caught.clear()


func _send() -> void:
	life.broadcast(_message())


func _message() -> Dictionary:
	return { "a": "shift", "s": phase, "t": left, "m": pot, "c": crew.duplicate(), "l": lights_out, "i": things.duplicate(true) }


# --- U wszystkich --------------------------------------------------------------------------------

## Gdzie jest rzecz: lezy, wisi miedzy dwoma niosacymi albo wlecze sie przed jednym.
func place_of(index: int) -> Transform3D:
	var thing := things[index]
	var bodies: Array[Player] = []
	for peer: int in thing.c:
		var player := life.world.player_of(peer)
		if player != null:
			bodies.append(player)
	if bodies.is_empty():
		return Transform3D(Basis(Vector3.UP, thing.y), thing.p)
	var first := bodies[0].global_position
	if bodies.size() == 1:
		var turn := Basis(Vector3.UP, bodies[0].yaw)
		return Transform3D(turn, first + turn * Vector3(0, 0.03, -1.05))
	var second := bodies[1].global_position
	var along := second - first
	return Transform3D(Basis(Vector3.UP, atan2(-along.z, along.x)), (first + second) / 2.0 + Vector3.UP * 0.5)


func sync_messages() -> Array[Dictionary]:
	return [_message()]


func apply(message: Dictionary) -> void:
	match String(message.a):
		"shift":
			_set_state(message)
		"shift_crash":
			GameSound.play(GameSound.Kind.TUMBLE, self, message.p, 8.0, 0.7)
			GameSound.play(GameSound.Kind.STAMP, self, message.p, 6.0, 0.6)
		"shift_scrape":
			GameSound.play(GameSound.Kind.ITEM_BUMP, self, message.p, 4.0, 0.6)
		"shift_lob":
			_fly(message.f, message.t, float(message.s))
		"shift_pay":
			life.subtitle.emit("", tr("Koniec nocki. Twoja działka: %s.") % Catalog.format_money(int(message.n)))


func _set_state(message: Dictionary) -> void:
	phase = int(message.s) as Phase
	left = float(message.t)
	pot = int(message.m)
	crew.assign(message.c)
	lights_out = bool(message.l)
	var fresh: Array = (message.i as Array).duplicate(true)
	things.assign(fresh)
	for lamp in _lamps:
		lamp.visible = phase == Phase.ON and not lights_out
	while _models.size() > things.size():
		(_models.pop_back() as Node).queue_free()
	for i in things.size():
		if i < _models.size() and _models[i].get_meta("kind") == things[i].k:
			continue
		var model := B.model(self, "props/heavy_%s" % things[i].k, Vector3.ZERO)
		model.set_meta("kind", things[i].k)
		model.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		if i < _models.size():
			_models[i].queue_free()
			_models[i] = model
		else:
			_models.append(model)


func _process(delta: float) -> void:
	if phase == Phase.ON and not life.is_authority():
		left = maxf(left - delta, 0.0)
	if is_shift_day() and _called != life.day and life.day_cycle.hour() >= CALL_HOUR and life.day_cycle.hour() < CALL_HOUR + 1.0:
		_called = life.day
		life.subtitle.emit("", "Dziś nocka w PGR-ze. Zapisy pod bramą od 20:00, robota od 22:00.")
	for i in _models.size():
		var goal := place_of(i)
		var now := _models[i].global_transform
		_models[i].global_transform = goal if now.origin.distance_to(goal.origin) > 3.0 else now.interpolate_with(goal, 1.0 - exp(-18.0 * delta))


func _fly(from: Vector3, to: Vector3, seconds: float) -> void:
	var bottle := B.model(self, "props/glass_bottle", from)
	bottle.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var high := 9.8 * seconds * seconds / 8.0
	var tween := create_tween()
	tween.tween_method(func(part: float) -> void:
		bottle.global_position = from.lerp(to, part) + Vector3.UP * high * 4.0 * part * (1.0 - part)
		bottle.rotation.x = part * 14.0, 0.0, 1.0, maxf(seconds, 0.05))
	tween.tween_callback(func() -> void:
		GameSound.play(GameSound.Kind.GLASS_PICK, self, to, 12.0, 0.7)
		GameSound.play(GameSound.Kind.CLINK, self, to, 6.0, 0.8)
		bottle.queue_free())
