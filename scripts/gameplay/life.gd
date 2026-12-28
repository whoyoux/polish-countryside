class_name Life
extends Node3D
## Zycie zula w swiecie gry: puszki lezace po wsi, smietniki, sklep, picie i stan kazdego gracza.
## O wszystkim decyduje gospodarz. Gracze wysylaja prosby, a dostaja wynik:
## - prosby: "collect", "search", "sell", "buy", "consume", "reset",
## - "sync": caly stan, gdy ktos wchodzi do gry,
## - "spot" i "bin": zmiana w jednym miejscu z puszka albo w smietniku,
## - "zul": stan jednego gracza, "said": kwestia postaci, "note": komunikat, "sip": ktos pije albo je, "move": pobudka gdzie indziej.
## Zasady i liczby sa w ZulState, Catalog i DayRules.

const ZulState := preload("res://scripts/gameplay/zul_state.gd")
const Catalog := preload("res://scripts/gameplay/catalog.gd")
const DayRules := preload("res://scripts/gameplay/day_rules.gd")
const EmptiesModel := preload("res://scripts/gameplay/empties_model.gd")
const Npc := preload("res://scripts/npc/npc.gd")

## Czesci rozgrywki w osobnych plikach. Kolejnosc nie ma znaczenia.
const Nav := preload("res://scripts/npc/village_nav.gd")
const MOVE_SECONDS := 0.1

## Tekst na ekranie: kto mowi (albo pusto) i co. Oba to polskie klucze tlumaczen.
signal subtitle(who: String, text: String)
signal shop_opened
## Pani Magda odpowiada na zakupy.
signal shop_said(text: String)
## Lokalny gracz zaplacil mandat (w groszach).
signal fined(amount: int)

## Gospodarz zapisuje gre rano, przy wyjsciu i co tyle sekund, gdyby cos sie wylozylo.
const SAVE_SECONDS := 60.0

const EMPTY_NAMES := {
	&"can": "puszkę",
	&"crushed_can": "zgniecioną puszkę",
	&"plastic_bottle": "plastikową butelkę",
	&"glass_bottle": "szklaną butelkę",
}
## Co lezy na ziemi i jak czesto (wagi).
const LITTER := { &"can": 60, &"crushed_can": 10, &"plastic_bottle": 18, &"glass_bottle": 12 }
const START_LITTER := 42
const MAX_LITTER := 48
const RESPAWN_SECONDS := 6.0
## Puszka nie pojawia sie na oczach gracza.
const RESPAWN_DISTANCE := 10.0
const BIN_SECONDS := 60.0
const BIN_EMPTY_CHANCE := 0.25
const STATE_SECONDS := 0.5
## Gospodarz widzi innych z opoznieniem, wiec sprawdza odleglosc z zapasem.
const HOST_REACH := 5.0
const REACH := 2.6
const TALK_REACH := 3.4
const TOO_DRUNK := 3.0

var world: World
var village: Node3D
## Zmienia ja DayCycle.
var day := 1
var events: DayEvents
var weather: Weather
var day_cycle: DayCycle
var scrap: Scrap
var rival: Rival
var quests: Quests
var theft: Theft
var station: Station
var cart: Cart
var dog: GuardDog
var vow: Vow
var officer: Officer
var dispute: Dispute
var residents: Residents
var den: Den
var haul: Haul
var heist: Heist
var cart_shop: CartShop
var race: Race
var moonshine: Moonshine
var mushrooms: Mushrooms
var debt: Debt
var finale: Finale
var allotments: Allotments
var watchman: Watchman
var train: Train
var wedding: Wedding
var match_day: MatchDay
var slapstick: Slapstick
var bus: Bus
var trip: BusTrip
var cat: VillageCat
var wildlife: Wildlife
var gestures: Gestures
var sounds: LifeSounds
var effects: LifeEffects
var babble: Babble
var music: LifeMusic
var ambience: Ambience
var inspector: Inspector
var bells: Bells
var wardrobe: Wardrobe
var night_shift: NightShift
var tractor: Tractor
var odd_jobs: OddJobs
var chronicle: Chronicle
var barrow: Barrow
var busking: Busking
var election: Election
var goat: Goat
var gossip: Gossip
var fishing: Fishing
var kickabout: Kickabout
var photos: Photos
## Drogi dla chodzacych postaci, tylko u gospodarza.
var nav: Nav
var _nav_steps := 0
## Rodzaj opakowania w kazdym miejscu albo &"".
var spots: Array[StringName] = []
## Sekundy, po ktorych smietnik da sie znowu przeszukac.
var bins: Array[float] = []
## To, na co patrzy lokalny gracz: { type, index, point }. Puste, gdy nic.
var target := {}

var zuls := {}
## Stan graczy, ktorzy wyszli. Po powrocie dostaja go z powrotem.
var _left := {}
var _keys := {}
var _names := {}
var spot_nodes: Array[Node3D] = []
var _bin_nodes: Array[Node3D] = []
var _models := {}
var _respawn_in := RESPAWN_SECONDS
var _state_in := 0.0
var _move_in := 0.0
var _modules: Array[LifeModule] = []
## Plik tej rozgrywki. Pusty u goscia i w testach.
var _save_path := ""
var _save_in := SAVE_SECONDS
var _was_restored := false


func _ready() -> void:
	# Po graczu, bo dopisujemy sie do podpowiedzi, ktore on co krok czysci.
	process_physics_priority = 10
	for node: Node in in_village("can_spot"):
		spot_nodes.append(node as Node3D)
		spots.append(&"")
	for node: Node in in_village("trash_bin"):
		_bin_nodes.append(node as Node3D)
		bins.append(0.0)
	events = _add_module(DayEvents.new(), "DayEvents")
	day_cycle = _add_module(DayCycle.new(), "DayCycle")
	weather = _add_module(Weather.new(), "Weather")
	scrap = _add_module(Scrap.new(), "Scrap")
	rival = _add_module(Rival.new(), "Rival")
	quests = _add_module(Quests.new(), "Quests")
	theft = _add_module(Theft.new(), "Theft")
	station = _add_module(Station.new(), "Station")
	cart = _add_module(Cart.new(), "Cart")
	dog = _add_module(GuardDog.new(), "GuardDog")
	vow = _add_module(Vow.new(), "Vow")
	officer = _add_module(Officer.new(), "Officer")
	dispute = _add_module(Dispute.new(), "Dispute")
	residents = _add_module(Residents.new(), "Residents")
	den = _add_module(Den.new(), "Den")
	haul = _add_module(Haul.new(), "Haul")
	heist = _add_module(Heist.new(), "Heist")
	cart_shop = _add_module(CartShop.new(), "CartShop")
	race = _add_module(Race.new(), "Race")
	moonshine = _add_module(Moonshine.new(), "Moonshine")
	mushrooms = _add_module(Mushrooms.new(), "Mushrooms")
	debt = _add_module(Debt.new(), "Debt")
	finale = _add_module(Finale.new(), "Finale")
	allotments = _add_module(Allotments.new(), "Allotments")
	watchman = _add_module(Watchman.new(), "Watchman")
	train = _add_module(Train.new(), "Train")
	wedding = _add_module(Wedding.new(), "Wedding")
	match_day = _add_module(MatchDay.new(), "MatchDay")
	slapstick = _add_module(Slapstick.new(), "Slapstick")
	trip = _add_module(BusTrip.new(), "BusTrip")
	bus = _add_module(Bus.new(), "Bus")
	cat = _add_module(VillageCat.new(), "VillageCat")
	wildlife = _add_module(Wildlife.new(), "Wildlife")
	gestures = _add_module(Gestures.new(), "Gestures")
	sounds = _add_module(LifeSounds.new(), "LifeSounds")
	effects = _add_module(LifeEffects.new(), "LifeEffects")
	babble = _add_module(Babble.new(), "Babble")
	music = _add_module(LifeMusic.new(), "LifeMusic")
	ambience = _add_module(Ambience.new(), "Ambience")
	inspector = _add_module(Inspector.new(), "Inspector")
	_add_module(Scratching.new(), "Scratching")
	bells = _add_module(Bells.new(), "Bells")
	wardrobe = _add_module(Wardrobe.new(), "Wardrobe")
	night_shift = _add_module(NightShift.new(), "NightShift")
	tractor = _add_module(Tractor.new(), "Tractor")
	odd_jobs = _add_module(OddJobs.new(), "OddJobs")
	barrow = _add_module(Barrow.new(), "Barrow")
	busking = _add_module(Busking.new(), "Busking")
	election = _add_module(Election.new(), "Election")
	goat = _add_module(Goat.new(), "Goat")
	gossip = _add_module(Gossip.new(), "Gossip")
	fishing = _add_module(Fishing.new(), "Fishing")
	kickabout = _add_module(Kickabout.new(), "Kickabout")
	photos = _add_module(Photos.new(), "Photos")
	chronicle = _add_module(Chronicle.new(), "Chronicle")
	if is_authority() and SaveGame.enabled:
		_load_save()
	Net.game_message.connect(_on_message)
	Net.npcs_moved.connect(_on_npcs_moved)
	Net.players_changed.connect(_on_players_changed)
	_on_players_changed()
	if is_authority():
		for i in START_LITTER:
			_drop_litter(false)
		for message in _sync_messages():
			Net.send_game(message)


func _add_module(module: LifeModule, module_name: String) -> LifeModule:
	module.name = module_name
	module.life = self
	_modules.append(module)
	add_child(module)
	return module


## Zapis obejmuje takze graczy, ktorzy wyszli wczesniej.
func _exit_tree() -> void:
	save_game()


func _load_save() -> void:
	var data := SaveGame.read(SaveGame.chosen)
	_save_path = SaveGame.new_path() if data.is_empty() else SaveGame.chosen
	SaveGame.chosen = ""
	if not data.is_empty():
		_was_restored = true
		restore(data)
		_note_restored.call_deferred()


func _note_restored() -> void:
	subtitle.emit("", tr("Gracie dalej. Dzień %d, wszystko stoi tak, jak zostawiliście.") % day)


func save_game() -> void:
	_save_in = SAVE_SECONDS
	# Gra wlaczona i zaraz wylaczona nie zostawia zapisu, bo zaslonilaby ten wlasciwy.
	if _save_path != "" and (_was_restored or day > 1 or day_cycle.time >= SAVE_SECONDS):
		SaveGame.write(_save_path, to_save())


## Stan rozgrywki dla SaveGame. Gracze sa po kluczu z NetSession, bo numery sa za kazdym razem inne.
func to_save() -> Dictionary:
	var players := _left.duplicate(true)
	for peer: int in zuls:
		players[_keys[peer]] = _leaving(peer)
	var modules := {}
	for module in _modules:
		var part := module.saved()
		if not part.is_empty():
			modules[String(module.name)] = part
	return { "day": day, "names": players.values().map(func(entry: Dictionary) -> String: return entry.name), "players": players, "modules": modules }


## Przed wejsciem graczy: kazdy dostanie swoje rzeczy tak, jakby tylko wyszedl na chwile.
func restore(data: Dictionary) -> void:
	day = int(data.day)
	for key: String in data.players:
		var entry: Dictionary = data.players[key].duplicate(true)
		# Zapis sprzed nowej rzeczy w ZulState nie ma jej wcale.
		var zul := ZulState.new().to_dict()
		zul.merge(entry.zul, true)
		# Pobudka i wycieczka zalezaly od miejsca, w ktorym gracz juz nie jest.
		zul.blackout_left = 0.0
		zul.trip = {}
		entry.zul = zul
		_left[key] = entry
	for module in _modules:
		if data.modules.has(String(module.name)):
			module.restore(data.modules[String(module.name)])


func in_village(group: String) -> Array:
	return get_tree().get_nodes_in_group(group).filter(func(node: Node) -> bool: return village.is_ancestor_of(node))


func is_authority() -> bool:
	return Net.is_host() or not Net.is_online()


func zul_of(peer: int) -> ZulState:
	return zuls.get(peer) as ZulState


func local_zul() -> ZulState:
	return zul_of(Net.local_id())


func is_busy(peer: int) -> bool:
	return _modules.any(func(module: LifeModule) -> bool: return module.is_busy(peer))


func litter_count() -> int:
	var total := 0
	for i in spots.size():
		# Miejsca wydarzen (pociag, mecz) maja wlasne puszki i nie licza sie do zwyklego limitu.
		total += 1 if spots[i] != &"" and not spot_nodes[i].has_meta("event") else 0
	return total


## U gospodarza: zapelnia miejsca wydarzenia, na przyklad peron po odjezdzie pociagu.
func fill_event(event: String) -> void:
	for i in spots.size():
		if spots[i] == &"" and spot_nodes[i].get_meta("event", "") == event:
			broadcast({ "a": "spot", "i": i, "k": _random_litter() })


# --- Prosby lokalnego gracza --------------------------------------------------

func request(message: Dictionary) -> void:
	if is_authority():
		_handle_request(Net.local_id(), message)
	else:
		Net.send_game(message, 1)


func _physics_process(delta: float) -> void:
	if is_authority():
		_host_tick(delta)
	target = {}
	var player := world.local_player()
	var zul := local_zul()
	if player == null or zul == null:
		return
	_apply_to_players()
	if not player.has_control():
		return
	if zul.is_out():
		player.hints = [[Keybinds.label_of("interact"), tr("Zacznij od nowa")]]
		if Input.is_action_just_pressed("interact"):
			request({ "a": "reset" })
		return
	if zul.is_passed_out() or zul.is_jailed():
		player.hints = []
		return
	if player.is_fallen():
		player.hints = []
		return
	if Input.is_action_just_pressed("drink"):
		_consume_first(zul, true)
	elif Input.is_action_just_pressed("eat"):
		_consume_first(zul, false)
	# W pojedynku albo przy kradziezy stoi, zamiast uzywac rzeczy dookola.
	if is_busy(player.peer_id):
		player.speed_scale = 0.0
		player.hints = []
		return
	if player.focus != null or player.items.held_by(player.peer_id) != null:
		return
	target = _find_target(player)
	if target.is_empty():
		return
	player.hints = [[Keybinds.label_of("interact"), _hint_for(target)]]
	if Input.is_action_just_pressed("interact"):
		_use_target()


func _apply_to_players() -> void:
	for player: Player in world.players():
		var zul := zul_of(player.peer_id)
		if zul != null:
			player.lying = zul.is_down()
			player.speed_scale = zul.speed_multiplier() * (race.speed_boost() if player.is_local else 1.0) * night_shift.pace(player.peer_id) * barrow.pace(player.peer_id)
			player.sway = zul.sway()


## Pierwszy pasujacy towar z kieszeni: alkohol albo jedzenie.
static func first_product(zul: ZulState, drink: bool) -> StringName:
	for product: StringName in Catalog.PRODUCTS:
		if zul.products.get(product, 0) > 0 and not Catalog.is_ingredient(product) and (Catalog.PRODUCTS[product]["promile"] > 0.0) == drink:
			return product
	return &""


func _consume_first(zul: ZulState, drink: bool) -> void:
	var product := first_product(zul, drink)
	if product != &"":
		request({ "a": "consume", "p": product })


## Rzecz najblizej celownika, ktora jest w zasiegu i ktorej nic nie zaslania.
func _find_target(player: Player) -> Dictionary:
	var eye := player.global_position + Vector3.UP * player.head.position.y
	var aim := -Basis.from_euler(Vector3(player.pitch, player.yaw, 0.0)).z
	var best := {}
	var best_miss := INF
	for entry: Dictionary in _candidates():
		var point: Vector3 = entry.point
		var along := (point - eye).dot(aim)
		if along < 0.2 or eye.distance_to(point) > float(entry.reach):
			continue
		var miss := (eye + aim * along).distance_to(point)
		if miss > float(entry.size) + along * 0.06 or miss >= best_miss or not sees(player, eye, point, float(entry.size)):
			continue
		best = entry
		best_miss = miss
	return best


func _candidates() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for i in spots.size():
		if spots[i] != &"":
			found.append({ "type": "spot", "index": i, "point": spot_nodes[i].global_position + Vector3.UP * 0.1, "reach": REACH, "size": 0.3 })
	for i in bins.size():
		found.append({ "type": "bin", "index": i, "point": _bin_nodes[i].global_position + Vector3.UP * 0.7, "reach": REACH, "size": 0.6 })
	for module in _modules:
		for entry in module.candidates():
			entry["module"] = module
			found.append(entry)
	for npc: Node in in_village("npc"):
		if (npc == rival.npc_body() and rival.can_fight()) or (npc == officer.npc_body() and officer.is_on_duty()):
			continue
		var height := 0.6 if npc.npc_id == &"dog" else 1.3
		found.append({ "type": "npc", "node": npc, "point": (npc as Node3D).global_position + Vector3.UP * height, "reach": TALK_REACH, "size": 0.55 })
	return found


func sees(player: Player, eye: Vector3, point: Vector3, size: float) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(eye, point, Item.LAYER_WORLD, [player.get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	return hit.is_empty() or (hit.position as Vector3).distance_to(point) <= size


func _hint_for(what: Dictionary) -> String:
	if what.has("module"):
		return what.module.hint_for(what)
	match String(what.type):
		"spot":
			return tr("Podnieś %s") % tr(EMPTY_NAMES[spots[what.index]])
		"bin":
			return tr("Przeszukaj śmietnik") if bins[what.index] <= 0.0 else tr("Śmietnik jest pusty")
	if what.node.npc_id == &"magda":
		return tr("Zakupy")
	var mood := residents.mood_text(local_zul(), what.node.npc_id)
	return tr("Zagadaj") if mood.is_empty() else "%s (%s)" % [tr("Zagadaj"), mood]


func _use_target() -> void:
	if target.has("module"):
		target.module.use_target(target)
		return
	match String(target.type):
		"spot":
			request({ "a": "collect", "i": target.index })
		"bin":
			if bins[target.index] <= 0.0:
				request({ "a": "search", "i": target.index })
		"npc":
			var npc: Npc = target.node
			npc.talk_to(world.local_player())
			if npc.npc_id == &"magda":
				shop_opened.emit()
				shop_said.emit(npc.say("too_drunk" if local_zul().promile >= TOO_DRUNK else events.greeting_of(npc)))
			else:
				var topic := residents.topic_for(local_zul(), npc.npc_id)
				# Mieszkaniec, ktory ma o graczu zdanie, mowi o nim, a pozostali o tym, co sie dzis dzieje.
				subtitle.emit(npc.display_name, npc.say(events.greeting_of(npc) if topic == "greet" else topic))
				request({ "a": "chat", "n": npc.npc_id })


# --- Gospodarz ----------------------------------------------------------------

func _host_tick(delta: float) -> void:
	if nav == null:
		# Dopiero teraz fizyka zna wszystkie budynki.
		nav = Nav.new()
		_build_nav()
	elif _nav_steps > 0:
		_nav_steps -= 1
		if _nav_steps == 0:
			_build_nav()
	for module in _modules:
		module.host_tick(delta)
	_save_in -= delta
	if _save_in <= 0.0:
		save_game()
	_send_moves(delta)
	var sobering := DayRules.sobering_multiplier(day)
	for zul: ZulState in zuls.values():
		zul.tick(delta, sobering)
	for i in bins.size():
		if bins[i] > 0.0:
			bins[i] = maxf(bins[i] - delta, 0.0)
			if bins[i] == 0.0:
				Net.send_game({ "a": "bin", "i": i, "t": 0.0 })
	_respawn_in -= delta
	if _respawn_in <= 0.0:
		# Im wiecej graczy, tym wiecej puszek.
		_respawn_in = RESPAWN_SECONDS * 2.0 / (1.0 + zuls.size()) / events.today.litter() / weather.litter_rate()
		if litter_count() < MAX_LITTER * events.today.litter():
			_drop_litter(true)
	_state_in -= delta
	if _state_in <= 0.0:
		_state_in = STATE_SECONDS
		for peer: int in zuls:
			send_zul(peer)


func _build_nav() -> void:
	nav.build(get_world_3d().direct_space_state, rival.npc_body().body_rids() + dog.npc_body().body_rids()
		+ officer.npc_body().body_rids() + inspector.body_rids() + residents.body_rids())


## Cos stanelo we wsi albo zniknelo. Fizyka dowiaduje sie o tym dopiero po kroku.
func refresh_nav() -> void:
	_nav_steps = 3


func _handle_request(peer: int, message: Dictionary) -> void:
	var zul := zul_of(peer)
	var player := world.player_of(peer)
	if zul == null or player == null:
		return
	for module in _modules:
		if module.handle(peer, player, zul, message):
			send_zul(peer)
			return
	var index := int(message.get("i", -1))
	var product := StringName(message.get("p", ""))
	match String(message.get("a", "")):
		"collect":
			if index < 0 or index >= spots.size() or spots[index] == &"" or not near(player, spot_nodes[index]):
				return
			if zul.collect(spots[index]):
				set_spot(index, &"")
				Net.send_game({ "a": "spot", "i": index, "k": &"" })
			elif zul.can_act():
				tell(peer, { "a": "note", "t": zul.full_bag_note() })
		"search":
			if index < 0 or index >= bins.size() or bins[index] > 0.0 or not zul.can_act() or not near(player, _bin_nodes[index]):
				return
			bins[index] = BIN_SECONDS
			Net.send_game({ "a": "bin", "i": index, "t": BIN_SECONDS })
			_search_bin(peer, zul)
		"sell":
			var count := zul.empties_count()
			if at_counter(player) and zul.sell_empties(ElectionRules.DEPOSIT_RATE if election.has_law(&"deposit") else 1.0) > 0:
				finale.crew_sold(count)
				magda_says(peer, "empties")
		"buy":
			if not at_counter(player) or not zul.can_act() or not Catalog.is_sold(product):
				return
			magda_says(peer, "sold" if zul.buy(product, events.today.price_of(product)) else "no_money")
		"consume":
			if zul.consume(product):
				broadcast({ "a": "sip", "o": peer, "p": product })
		"reset":
			if zul.is_out():
				zul.reset()
				tell(peer, { "a": "move", "p": player.spawn_point })
	send_zul(peer)


func _search_bin(peer: int, zul: ZulState) -> void:
	if randf() < BIN_EMPTY_CHANCE:
		tell(peer, { "a": "note", "t": "Same obierki." })
		return
	var found := 0
	for i in randi_range(1, 3) * events.today.litter():
		if zul.collect(_random_litter()):
			found += 1
	tell(peer, { "a": "note", "t": "Coś się znalazło!" if found > 0 else zul.full_bag_note() })
	wardrobe.maybe_from_bin(peer)


func bin_position(index: int) -> Vector3:
	return _bin_nodes[index].global_position


func near(player: Player, node: Node3D) -> bool:
	return player.global_position.distance_to(node.global_position) <= HOST_REACH


func at_counter(player: Player) -> bool:
	return near(player, in_village("shop_counter")[0])


## Mietek zabiera puszke z tego miejsca.
func take_spot(index: int) -> bool:
	if spots[index] == &"":
		return false
	broadcast({ "a": "spot", "i": index, "k": &"" })
	return true


func _send_moves(delta: float) -> void:
	var moves := {}
	for module in _modules:
		moves.merge(module.movers())
	_on_npcs_moved(moves)
	_move_in -= delta
	if _move_in <= 0.0:
		_move_in = MOVE_SECONDS
		Net.send_npcs(moves)


func _on_npcs_moved(moves: Dictionary) -> void:
	for key: String in moves:
		for module in _modules:
			module.move(key, moves[key][0], moves[key][1])


func magda_says(peer: int, topic: String) -> void:
	tell(peer, { "a": "said", "t": topic })


static func _random_litter() -> StringName:
	var total := 0
	for weight: int in LITTER.values():
		total += weight
	var roll := randi() % total
	for kind: StringName in LITTER:
		roll -= LITTER[kind]
		if roll < 0:
			return kind
	return &"can"


## Kladzie nowe opakowanie w losowym pustym miejscu.
func _drop_litter(away_from_players: bool) -> void:
	var free: Array[int] = []
	for i in spots.size():
		if spots[i] == &"" and not spot_nodes[i].has_meta("event") and not (away_from_players and player_within(spot_nodes[i].global_position, RESPAWN_DISTANCE)):
			free.append(i)
	if free.is_empty():
		return
	var index: int = free.pick_random()
	set_spot(index, _random_litter())
	Net.send_game({ "a": "spot", "i": index, "k": spots[index] })


## Smieci na raz tyle, ile dzis moze lezec. Nie na oczach graczy.
func fill_litter() -> void:
	for i in mini(MAX_LITTER * events.today.litter(), spots.size()) - litter_count():
		_drop_litter(true)


func player_within(point: Vector3, distance: float) -> bool:
	for player: Player in world.players():
		if player.global_position.distance_to(point) < distance:
			return true
	return false


## Po urwanym filmie budzi sie w losowym miejscu wsi.
func _on_woke_up(peer: int) -> void:
	if trip.is_away(peer):
		tell(peer, { "a": "note", "t": "Ktoś szturcha cię parasolką. To jeszcze nie koniec trasy." })
		send_zul(peer)
		return
	if haul.wakes_in_place(peer):
		tell(peer, { "a": "note", "t": "Ktoś cię tu przywiózł. Masz kumpla, nie każdy ma." })
		send_zul(peer)
		return
	var spot: Node3D = spot_nodes.pick_random()
	tell(peer, { "a": "move", "p": spot.global_position + Vector3.UP * 0.05 })
	tell(peer, { "a": "note", "t": "Gdzie ja jestem? I gdzie moje puszki?" })
	send_zul(peer)


## Zabiera graczowi mandat, najwyzej tyle, ile ma przy sobie, i zwraca te kwote.
func charge_fine(peer: int) -> int:
	var zul := zul_of(peer)
	var amount := mini(DayRules.fine(day), zul.money)
	if amount > 0:
		zul.add_money(-amount)
		zul.note_deed("fines", amount)
		send_zul(peer)
		tell(peer, { "a": "fined", "n": amount })
	return amount


func send_zul(peer: int) -> void:
	Net.send_game({ "a": "zul", "o": peer, "z": zul_of(peer).to_dict() })


## Wiadomosc dla wszystkich, takze dla gospodarza.
func broadcast(message: Dictionary) -> void:
	Net.send_game(message)
	_apply(message)


## Wiadomosc dla jednego gracza, takze gdy to sam gospodarz.
func tell(peer: int, message: Dictionary) -> void:
	if peer == Net.local_id():
		_apply(message)
	else:
		Net.send_game(message, peer)


func _on_players_changed() -> void:
	for id: int in Net.players:
		if zuls.has(id):
			continue
		var zul := ZulState.new()
		zuls[id] = zul
		_names[id] = String(Net.players[id].name)
		_keys[id] = NetSession.slot_key(Net.players[id].name, Net.players[id].steam_id)
		if is_authority():
			if _left.has(_keys[id]):
				zul.from_dict(_left[_keys[id]].zul)
				if _left[_keys[id]].crew:
					day_cycle.crew.join(id)
				_left.erase(_keys[id])
			zul.woke_up.connect(_on_woke_up.bind(id))
			if id != Net.local_id():
				# Odroczone, zeby nowy gracz najpierw dostal start gry i zbudowal swiat.
				_send_sync.call_deferred(id)
	for id: int in zuls.keys():
		if not Net.players.has(id):
			_left[_keys[id]] = _leaving(id)
			day_cycle.crew.leave(id)
			zuls.erase(id)
			_keys.erase(id)
			_names.erase(id)


## To, co czeka na gracza, az wroci.
func _leaving(peer: int) -> Dictionary:
	return { "name": _names[peer], "zul": zul_of(peer).to_dict(), "crew": day_cycle.crew.members.has(peer) }


func _send_sync(peer: int) -> void:
	if Net.players.has(peer):
		for message in _sync_messages():
			Net.send_game(message, peer)


func _sync_messages() -> Array[Dictionary]:
	var all := {}
	for peer: int in zuls:
		all[peer] = zul_of(peer).to_dict()
	var messages: Array[Dictionary] = [{ "a": "sync", "s": Array(spots), "b": Array(bins), "z": all }]
	for module in _modules:
		messages.append_array(module.sync_messages())
	return messages


# --- Wiadomosci -----------------------------------------------------------------

func _on_message(sender: int, message: Dictionary) -> void:
	if is_authority():
		_handle_request(sender, message)
	elif sender == 1:
		_apply(message)


func _apply(message: Dictionary) -> void:
	for module in _modules:
		module.apply(message)
	match String(message.get("a", "")):
		"sync":
			for i in mini(spots.size(), message.s.size()):
				set_spot(i, message.s[i])
			for i in mini(bins.size(), message.b.size()):
				bins[i] = message.b[i]
			for peer: int in message.z:
				if zuls.has(peer):
					zul_of(peer).from_dict(message.z[peer])
		"spot":
			set_spot(int(message.i), message.k)
		"bin":
			bins[int(message.i)] = float(message.t)
		"zul":
			if zuls.has(int(message.o)):
				zul_of(int(message.o)).from_dict(message.z)
		"move":
			var player := world.local_player()
			if player != null:
				player.teleport(message.p)
		"sip":
			var drinker := world.player_of(int(message.o))
			if drinker != null:
				drinker.sip(StringName(message.p))
		"fined":
			fined.emit(int(message.n))
		"note":
			subtitle.emit("", String(message.t))
		"line":
			subtitle.emit(String(message.w), String(message.t))
		"said":
			for npc: Node in in_village("npc"):
				if npc.npc_id == &"magda":
					shop_said.emit(npc.say(String(message.t)))


func set_spot(index: int, kind: StringName) -> void:
	if spots[index] == kind:
		return
	spots[index] = kind
	if _models.has(index):
		(_models[index] as Node).queue_free()
		_models.erase(index)
	if kind != &"":
		var model := EmptiesModel.make(kind, index)
		_models[index] = model
		add_child(model)
		model.global_position = spot_nodes[index].global_position


## Ta sama puszka zmienia miejsce, na przyklad po kopnieciu.
func move_spot(from: int, to: int) -> void:
	if from == to or spots[from] == &"":
		return
	set_spot(to, &"")
	spots[to] = spots[from]
	spots[from] = &""
	_models[to] = _models[from]
	_models.erase(from)
	(_models[to] as Node3D).global_position = spot_nodes[to].global_position


func model_at(index: int) -> Node3D:
	return _models.get(index) as Node3D
