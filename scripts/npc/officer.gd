class_name Officer
extends LifeModule
## Dzielnicowy Palka: obchodzi wies stala trasa i lapie za picie na widoku, za bycie zbyt pijanym i za kradziony zlom.
## Najpierw sie przyglada, potem krzyczy i daje chwile na ucieczke, a potem goni wolniej, niz gracz
## sprintuje. Za picie jest mandat (bez grosza: pouczenie), a za zygzaki pouczenie z komisariatu (Station).
## Skradziony zlom konfiskuje razem z wozkiem, a kradziona taczke sama, i na tym poprzestaje.
## W grze z kumplami zabiera do izby nieprzytomnego, ktorego znajdzie na ziemi, wiec trzeba go wywiezc (Haul).
## Kto zniknie mu z oczu, tego szuka tam, gdzie go ostatnio widzial. Zasady wzroku sa w OfficerRules.
## Wiadomosc: "officer" (stan "s", gracz "t"). Liczy wszystko gospodarz.

const OfficerRules := preload("res://scripts/npc/officer_rules.gd")

enum State { PATROL, LOOK, SHOUT, CHASE, SEARCH, TICKET }

const WALK_SPEED := 1.8
## Szybciej, niz gracz idzie (4,5), ale wolniej od sprintu (6,5).
const CHASE_SPEED := 5.2
const EYE_HEIGHT := 1.65
const CATCH_DISTANCE := 1.5
## Tyle stoi na kazdym przystanku trasy i rozglada sie.
const PAUSE_SECONDS := 4.0
const SHOUT_SECONDS := 2.0
## Potem brakuje mu tchu.
const CHASE_SECONDS := 25.0
## Tyle jeszcze pamieta, dokad biegl ktos, kto wlasnie zniknal.
const MEMORY_SECONDS := 0.7
const SEARCH_SECONDS := 6.0
const TICKET_SECONDS := 2.5
## Pouczenie dla kogos bez grosza trwa dluzej.
const LECTURE_SECONDS := 6.0
## Po mandacie i po udanej ucieczce daje temu graczowi spokoj.
const CALM_AFTER_TICKET := 60.0
const CALM_AFTER_ESCAPE := 20.0
const WANTED_SECONDS := 60.0
const TIP_SPEED := 3.2

## Obchod w kolko: sklep, zachodnia droga, przystanek, kosciol, wschodnia droga, stodola.
const ROUTE: Array[Vector3] = [
	Vector3(2, 0, -14), Vector3(3, 0, -42), Vector3(2, 0, -14), Vector3(28, 0, -1), Vector3(56, 0, 1), Vector3(28, 0, 1),
	Vector3(10, 0, 3), Vector3(2, 0, 22), Vector3(-6, 0, 2), Vector3(-15, 0, -4), Vector3(-34, 0, 1), Vector3(-56, 0, 0), Vector3(-34, 0, 1), Vector3(-15, 0, -4),
]

## Znak nad glowa widza wszyscy. Zolty wykrzyknik maja juz zleceniodawcy fuch.
const MARKS := {
	State.LOOK: ["?", Color("ff9a1f")],
	State.SHOUT: ["!", Color("e3121d")],
	State.CHASE: ["!", Color("e3121d")],
	State.SEARCH: ["?", Color("ff9a1f")],
}

var state := State.PATROL
## Gracz, ktorego dotyczy stan, albo 0.
var target := 0

var _npc: Npc
var _mark: Label3D
# Reszta tylko u gospodarza.
var _walker: Walker
var _covers: Array[AABB] = []
var _stop := 0
var _left := 0.0
var _chase_left := 0.0
var _last_seen := Vector3.ZERO
var _unseen := 0.0
## Za co goni: true za picie na widoku, false za zygzaki.
var _for_drinking := false
var _look_yaw := 0.0
## Gracz -> ile sekund jeszcze widac, ze pil.
var _drinking := {}
## Gracz -> 0-1, jak bardzo dzielnicowy jest pewien, ze cos jest nie tak.
var _notice := {}
## Gracz -> sekundy spokoju.
var _calm := {}
## Gracz -> ile sekund szuka go z donosu, a do tego miejsce, w ktorym byl widziany.
var _wanted := {}
var _tip := Vector3.INF
## Lezacy, po ktorego idzie, albo 0.
var _sleeper := 0


func _ready() -> void:
	for npc: Node in life.in_village("npc"):
		if npc.npc_id == &"officer":
			_npc = npc
	for node: Node3D in life.in_village("cover"):
		var size: Vector3 = node.get_meta("size")
		_covers.append(AABB(node.global_position - Vector3(size.x, 0.0, size.z) * 0.5, size))
	_mark = Label3D.new()
	_mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_mark.font_size = 160
	_mark.pixel_size = 0.004
	_mark.outline_size = 36
	_mark.position.y = 2.75
	_mark.visible = false
	_npc.add_child(_mark)


func npc_body() -> Npc:
	return _npc


## Goni albo wypisuje mandat, wiec nie ma czasu na pogawedki.
func is_on_duty() -> bool:
	return state != State.PATROL and state != State.LOOK


## Przy wypisywaniu mandatu gracz stoi.
func is_busy(peer: int) -> bool:
	return state == State.TICKET and peer == target


# --- Gospodarz ----------------------------------------------------------------

func handle(peer: int, _player: Player, zul: ZulState, message: Dictionary) -> bool:
	# Tylko podglada: samo picie obsluguje Life.
	if message.a == "consume":
		var product := StringName(message.get("p", ""))
		if zul.can_act() and zul.products.get(product, 0) > 0 and Catalog.PRODUCTS[product]["promile"] > 0.0:
			_drinking[peer] = OfficerRules.DRINKING_SECONDS
	return false


## Donos na gracza (Residents): idzie tam, gdzie go widziano, i lapie, gdy go zobaczy.
func tip_off(peer: int, point: Vector3) -> void:
	_wanted[peer] = WANTED_SECONDS
	_calm.erase(peer)
	if state == State.PATROL:
		_tip = point
		_left = 0.0
	life.tell(peer, { "a": "note", "t": "Dzielnicowy cię szuka! Przeczekaj minutę w krzakach." })


## Idzie sprawdzic podejrzane miejsce, na przyklad bimbrownie. false, gdy jest zajety.
func check_out(point: Vector3) -> bool:
	if state != State.PATROL or _tip != Vector3.INF or _walker == null:
		return false
	_tip = point
	_left = 0.0
	return true


func is_checking() -> bool:
	return _tip != Vector3.INF


func host_tick(delta: float) -> void:
	if _walker == null:
		_walker = Walker.new(life.nav, _npc.position, _npc.rotation.y)
	_count_down(_drinking, delta)
	_count_down(_calm, delta)
	_count_down(_wanted, delta)
	_left -= delta
	if state != State.PATROL and state != State.LOOK and not _target_is_here():
		_back_to_patrol()
	match state:
		State.PATROL:
			_look_for_sleepers()
			_patrol(delta)
			_watch(delta)
		State.LOOK:
			_watch(delta)
		State.SHOUT:
			_see_target()
			_walker.face(_last_seen)
			if _left <= 0.0:
				_chase_left = CHASE_SECONDS
				_set_state(State.CHASE, target)
		State.CHASE:
			_chase(delta)
		State.SEARCH:
			_chase_left -= delta
			# Rozglada sie dookola.
			_walker.yaw = _look_yaw + sin((SEARCH_SECONDS - _left) * 1.6) * 2.2
			if _see_target() and _chase_left > 0.0:
				_set_state(State.CHASE, target)
			elif _left <= 0.0:
				_give_up()
		State.TICKET:
			_walker.face(life.world.player_of(target).global_position)
			if _left <= 0.0:
				_back_to_patrol()


## Inspektor pokazal palcem winnego: dzielnicowy biegnie tam, gdzie ten ostatnio byl.
func report(peer: int) -> bool:
	if is_on_duty() or _calm.has(peer) or _walker == null or life.election.has_law(&"no_police"):
		return false
	_last_seen = life.world.player_of(peer).global_position
	_for_drinking = _drinking.has(peer)
	_chase_left = CHASE_SECONDS
	_set_state(State.CHASE, peer)
	return true


## Czy gracz robi teraz cos, za co mozna oberwac.
func offends(peer: int) -> bool:
	return OfficerRules.offends(life.zul_of(peer), _drinking.has(peer)) or (life.barrow.is_hot(peer) and life.zul_of(peer).can_act())


func _lies_around(peer: int) -> bool:
	var zul := life.zul_of(peer)
	var player := life.world.player_of(peer)
	return zul != null and player != null and zul.is_passed_out() and not life.haul.rides.has(peer) and not life.trip.is_away(peer) \
		and not life.den.is_inside(player.global_position)


## W pojedynke nikt by lezacego nie uratowal, wiec wtedy dzielnicowy udaje, ze go nie widzi.
func _look_for_sleepers() -> void:
	if _sleeper != 0:
		if not _lies_around(_sleeper):
			_sleeper = 0
			_tip = Vector3.INF
		elif _walker.position.distance_to(life.world.player_of(_sleeper).global_position) < CATCH_DISTANCE:
			var found := _sleeper
			_sleeper = 0
			_tip = Vector3.INF
			life.station.lock_up(found, &"asleep")
		return
	if life.zuls.size() < 2 or life.election.has_law(&"no_police") or _tip != Vector3.INF:
		return
	for player: Player in life.world.players():
		if _lies_around(player.peer_id) and not _calm.has(player.peer_id) and _sees(player, false):
			_sleeper = player.peer_id
			_tip = player.global_position
			_left = 0.0
			for peer: int in life.zuls:
				if peer != _sleeper:
					life.tell(peer, { "a": "note", "t": "Dzielnicowy zauważył leżącego i idzie po niego. Zabierzcie kumpla!" })
			return


func _patrol(delta: float) -> void:
	if _left > 0.0:
		_walker.yaw = _look_yaw + sin((PAUSE_SECONDS - _left) / PAUSE_SECONDS * TAU) * 1.0
		return
	var on_tip := _tip != Vector3.INF
	_walker.go_to(_tip if on_tip else ROUTE[_stop])
	_walker.step(delta, TIP_SPEED if on_tip else WALK_SPEED)
	if not _walker.is_moving():
		if on_tip:
			_tip = Vector3.INF
		else:
			_stop = (_stop + 1) % ROUTE.size()
		_left = PAUSE_SECONDS
		_look_yaw = _walker.yaw


## Im dluzej widzi, ze ktos rozrabia, tym jest pewniejszy. Najbardziej podejrzanemu sie przyglada.
func _watch(delta: float) -> void:
	if life.election.has_law(&"no_police"):
		_notice.clear()
		if state == State.LOOK:
			_set_state(State.PATROL)
		return
	var suspect := 0
	for player: Player in life.world.players():
		var peer := player.peer_id
		var zul := life.zul_of(peer)
		if zul == null or zul.is_jailed():
			continue
		var notice: float = _notice.get(peer, 0.0)
		if not _calm.has(peer) and (offends(peer) or (_wanted.has(peer) and zul.can_act())) and _sees(player, false):
			notice += delta / OfficerRules.notice_seconds(_walker.position.distance_to(player.global_position))
			if peer == target:
				_last_seen = player.global_position
		else:
			notice -= delta / OfficerRules.NOTICE_FAR
		_notice[peer] = clampf(notice, 0.0, 1.0)
		if notice > 0.0 and notice > float(_notice.get(suspect, 0.0)):
			suspect = peer
	if suspect == 0:
		if state == State.LOOK:
			_set_state(State.PATROL)
		return
	if suspect != target:
		_last_seen = life.world.player_of(suspect).global_position
	_walker.face(_last_seen)
	if float(_notice[suspect]) >= 1.0:
		_notice.clear()
		_set_state(State.SHOUT, suspect, SHOUT_SECONDS)
		_for_drinking = _drinking.has(suspect)
		_tip = Vector3.INF
		var stolen := not life.zul_of(suspect).stolen_scrap.is_empty() or life.barrow.is_hot(suspect)
		_says("shout_drinking" if _for_drinking else ("shout_stolen" if stolen else ("shout_reported" if _wanted.has(suspect) else "shout_drunk")))
	elif target != suspect:
		_set_state(State.LOOK, suspect)
		life.tell(suspect, { "a": "note", "t": "Dzielnicowy się na ciebie gapi. Znikaj, póki czas!" })


func _chase(delta: float) -> void:
	_chase_left -= delta
	var player := life.world.player_of(target)
	var seen := _see_target()
	_unseen = 0.0 if seen else _unseen + delta
	# Kto nagle jest gdzie indziej, bo obudzil sie w rowie, tego juz nie sledzi.
	if _unseen > 0.0 and _unseen < MEMORY_SECONDS and _last_seen.distance_to(player.global_position) < 1.0:
		_last_seen = player.global_position
	if seen and _walker.position.distance_to(player.global_position) < CATCH_DISTANCE:
		_catch()
	elif _chase_left <= 0.0:
		_give_up()
	else:
		_walker.go_to(_last_seen)
		_walker.step(delta, CHASE_SPEED * life.weather.chase())
		if not seen and not _walker.is_moving():
			_look_yaw = _walker.yaw
			_set_state(State.SEARCH, target, SEARCH_SECONDS)


func _catch() -> void:
	_calm[target] = CALM_AFTER_TICKET
	var zul := life.zul_of(target)
	var reported := _wanted.erase(target)
	if life.barrow.is_hot(target):
		life.barrow.confiscate()
		life.tell(target, { "a": "line", "w": _npc.display_name, "t": "Taczka wraca na złomowisko. Pasażer, jeśli jakiś był, wraca na nogi." })
		if zul.stolen_scrap.is_empty():
			_set_state(State.TICKET, target, TICKET_SECONDS)
			return
	if not zul.stolen_scrap.is_empty():
		_says("took_cart" if zul.confiscate() else "took_scrap")
		life.send_zul(target)
		_set_state(State.TICKET, target, TICKET_SECONDS)
		return
	var paid := life.charge_fine(target) if _for_drinking or reported else 0
	if paid > 0:
		_says("fine")
	elif life.station.warn(target, &"drinking" if _for_drinking else &"zigzag"):
		# Trzecie pouczenie: gracz juz siedzi w izbie.
		_back_to_patrol()
		return
	_set_state(State.TICKET, target, TICKET_SECONDS if paid > 0 else LECTURE_SECONDS)


func _give_up() -> void:
	_says("lost")
	_calm[target] = CALM_AFTER_ESCAPE
	_back_to_patrol()


## Wraca na najblizszy przystanek trasy, ale najpierw chwile sapie.
func _back_to_patrol() -> void:
	for i in ROUTE.size():
		if _walker.position.distance_to(ROUTE[i]) < _walker.position.distance_to(ROUTE[_stop]):
			_stop = i
	_look_yaw = _walker.yaw
	_set_state(State.PATROL, 0, PAUSE_SECONDS)


func _target_is_here() -> bool:
	var zul := life.zul_of(target)
	return zul != null and not zul.is_out() and not zul.is_jailed() and life.world.player_of(target) != null


## Widzi sciganego? Jesli tak, zapamietuje, gdzie.
func _see_target() -> bool:
	var player := life.world.player_of(target)
	if not _sees(player, true):
		return false
	_last_seen = player.global_position
	return true


func _sees(player: Player, alert: bool) -> bool:
	return sees_from(_npc, _walker, player, alert)


## Dla Station: czy widzi teraz tego gracza, gdziekolwiek patrzy sie rozejrzec.
func spots(player: Player) -> bool:
	return _walker != null and _sees(player, true)


## Czy ktos na patrolu widzi gracza. Tak samo patrzy inspektor z gminy (Inspector).
func sees_from(watcher: Npc, walker: Walker, player: Player, alert: bool) -> bool:
	# W PKS-ie rzadzi kanar.
	if life.trip.is_away(player.peer_id):
		return false
	var eye := walker.position + Vector3.UP * EYE_HEIGHT
	var head := player.global_position + Vector3.UP * lerpf(Player.EYE_HEIGHT, Player.CROUCH_EYE_HEIGHT, player.crouch_amount)
	if not OfficerRules.in_view(eye, walker.yaw, head, player.crouch_amount, alert, life.events.today.sight() * life.weather.sight()) or OfficerRules.is_covered(_covers, eye, head):
		return false
	var ray := PhysicsRayQueryParameters3D.create(eye, head, Item.LAYER_WORLD, watcher.body_rids())
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


func _says(topic: String) -> void:
	life.tell(target, { "a": "line", "w": _npc.display_name, "t": _npc.say(topic) })


func _set_state(new_state: State, peer := 0, seconds := 0.0) -> void:
	_left = seconds
	_unseen = 0.0
	if new_state != State.PATROL and new_state != State.CHASE:
		_walker.stop()
	life.broadcast({ "a": "officer", "s": new_state, "t": peer })


static func _count_down(times: Dictionary, delta: float) -> void:
	for peer: int in times.keys():
		times[peer] -= delta
		if times[peer] <= 0.0:
			times.erase(peer)


func movers() -> Dictionary:
	return { "officer": [_walker.position, _walker.yaw] } if _walker != null else {}


# --- U wszystkich -------------------------------------------------------------

func sync_messages() -> Array[Dictionary]:
	return [{ "a": "officer", "s": state, "t": target }]


func apply(message: Dictionary) -> void:
	match String(message.a):
		"officer":
			if int(message.s) == State.SHOUT and int(message.t) == Net.local_id() and state != State.SHOUT:
				UiSound.play(UiSound.Cue.ERROR)
			state = int(message.s) as State
			target = int(message.t)
			_mark.visible = MARKS.has(state)
			if _mark.visible:
				_mark.text = MARKS[state][0]
				_mark.modulate = MARKS[state][1]
		"night":
			# Noca wszyscy spia, dzielnicowy tez.
			_drinking.clear()
			_wanted.clear()
			_tip = Vector3.INF
			_sleeper = 0
			_notice.clear()
			if _walker != null and state != State.PATROL:
				_back_to_patrol()


func move(key: String, pos: Vector3, yaw: float) -> void:
	if key == "officer":
		_npc.move_to(pos, yaw)
