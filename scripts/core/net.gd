extends Node
## Polaczenie miedzy graczami. Host jest autorytetem: trzyma liste graczy i decyduje o starcie gry.
## Ruch kazdy gracz liczy sam i wysyla go innym (co-op, bez cofania czasu).
##
## Dwa rodzaje polaczenia, reszta kodu jest wspolna:
## - Steam: lobby + SteamMultiplayerPeer przez Steam Relay (gra wydana),
## - IP (ENet): do testow dwoch kopii gry na jednym komputerze, bo Steam ma jedno konto na komputer.
##
## Wiadomosci przechodza przez RPC w tym autoloadzie, a nie przez wezly swiata, bo gracz dolaczajacy
## w trakcie gry nie ma jeszcze swiata, a autoload istnieje zawsze.
##
## Parametry linii polecen (po "--"): --host, --join=127.0.0.1, --port=24570, --name=Nick.

signal players_changed
## Gospodarz nacisnal Start: za chwile game_started. Jest czas zaslonic ekran.
signal game_starting
signal game_started
## Wrocilismy do menu. Pusty tekst oznacza zwykle wyjscie gracza.
signal session_ended(message: String)
## Stan ruchu innego gracza (pozycja, obrot, animacja). Odbiera go swiat.
signal player_state(peer_id: int, state: Dictionary)
## Paczka skompresowanego glosu od innego gracza. Odbiera ja Voice.
signal voice_received(peer_id: int, data: PackedByteArray, gain: float)
## Wiadomosc o przedmiocie (podniesienie, rzut, trafienie). Odbiera ja rejestr przedmiotow w swiecie.
signal item_message(peer_id: int, message: Dictionary)
## Polozenie przedmiotu od gracza, ktory liczy jego fizyke.
signal item_state(peer_id: int, item_id: int, state: Dictionary)
## Wiadomosc o puszkach, sklepie i stanie graczy. Odbiera ja Life.
signal game_message(peer_id: int, message: Dictionary)
## Polozenia postaci sterowanych przez gre: klucz -> [pozycja, obrot]. Wysyla je tylko gospodarz.
signal npcs_moved(moves: Dictionary)

enum Mode { NONE, STEAM, ENET }

const DEFAULT_PORT := 24570
## Tyle ma kazdy na zasloniecie ekranu, zanim zacznie sie budowac swiat (Transition.COVER_SECONDS).
const LAUNCH_SECONDS := 0.5
const MAX_PLAYERS := 4
## Kanal dla czestych, zawodnych pakietow ruchu, osobno od wiadomosci o stanie gry.
const MOTION_CHANNEL := 1
## Glos ma wlasny kanal, zeby zgubiona paczka glosu nie wstrzymywala ruchu ani odwrotnie.
const VOICE_CHANNEL := 2
## Polozenia lecacych przedmiotow, osobno od ruchu graczy.
const ITEM_CHANNEL := 3
const NPC_CHANNEL := 4
## Tyle sekund ma odrzucony gracz na odebranie powodu, zanim gospodarz sam go rozlaczy.
const KICK_SECONDS := 1.0

var mode := Mode.NONE
## peer_id -> {name, steam_id, ready, slot}. Slot wybiera postac i miejsce startu.
var players := {}
var in_game := false
var _launching := false

var _ending := false
## Gospodarz wlasnie konczy gre: goscie rozlaczaja sie po kolei i nie ma juz komu wysylac listy graczy.
var _closing := false
## Sloty graczy, ktorzy wyszli w trakcie gry (klucz z NetSession.slot_key). Po powrocie dostaja ten sam.
var _left_slots := {}
## Rosnie z kazda nowa sesja. Po czekaniu (await) poznajemy po nim, czy to wciaz ta sama gra.
var _session := 0


func _ready() -> void:
	# Pauza w solo nie moze wstrzymac sieci: dolaczenie gracza ja przerywa.
	process_mode = Node.PROCESS_MODE_ALWAYS
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)
	SteamService.lobby_created.connect(_on_steam_lobby_created)
	SteamService.lobby_joined.connect(_on_steam_lobby_joined)
	SteamService.lobby_failed.connect(func(message: String): _end(message))


func is_online() -> bool:
	return mode != Mode.NONE


func is_host() -> bool:
	return is_online() and multiplayer.is_server()


func local_id() -> int:
	return multiplayer.get_unique_id() if is_online() else 1


func local_name() -> String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--name="):
			return arg.trim_prefix("--name=")
	if SteamService.active:
		return SteamService.persona_name
	return Settings.player_value("name", tr("Gracz"))


# --- Start i koniec sesji -------------------------------------------------

func host_steam(visibility: SteamService.Visibility) -> void:
	_reset()
	SteamService.create_lobby(visibility)


func join_steam(lobby_id: int) -> void:
	_reset()
	SteamService.join_lobby(lobby_id)


func host_enet(port := DEFAULT_PORT) -> Error:
	_reset()
	var peer := ENetMultiplayerPeer.new()
	# Jedno polaczenie wiecej niz miejsc: nadmiarowy gracz dostaje komunikat, ze gra jest pelna,
	# zamiast czekac pol minuty na brak odpowiedzi.
	var error := peer.create_server(port, MAX_PLAYERS)
	if error != OK:
		_end(tr("Nie można otworzyć portu %d.") % port)
		return error
	_start_as_host(peer, Mode.ENET)
	return OK


func join_enet(address: String, port := DEFAULT_PORT) -> Error:
	_reset()
	var peer := ENetMultiplayerPeer.new()
	var error := peer.create_client(address, port)
	if error != OK:
		_end(tr("Nie można połączyć się z %s.") % address)
		return error
	multiplayer.multiplayer_peer = peer
	mode = Mode.ENET
	return OK


## Wyjscie z sesji z menu albo pauzy. Gospodarz najpierw mowi graczom, ze konczy gre.
func leave() -> void:
	if is_host() and not multiplayer.get_peers().is_empty():
		_closing = true
		_host_quit.rpc()
		var session := _session
		await NetSession.flush(multiplayer.multiplayer_peer, get_tree())
		# W tym czasie gracz mogl juz zaczac nowa gre: tej nie wolno zamknac.
		if session != _session:
			return
	_end("")


@rpc("authority", "reliable")
func _host_quit() -> void:
	_end(NetSession.HOST_QUIT)


func _start_as_host(peer: MultiplayerPeer, new_mode: Mode) -> void:
	multiplayer.multiplayer_peer = peer
	mode = new_mode
	players.clear()
	players[1] = _new_player(local_name(), SteamService.steam_id if new_mode == Mode.STEAM else 0, 0)
	players_changed.emit()


## Klasa z GodotSteam, brana po nazwie. Dzieki temu projekt otwiera sie i dziala po IP takze wtedy,
## gdy ktos nie pobral jeszcze GodotSteam (tools/fetch_godotsteam.sh), i na Linuksie w CI.
func _steam_peer() -> MultiplayerPeer:
	return ClassDB.instantiate("SteamMultiplayerPeer") as MultiplayerPeer


func _on_steam_lobby_created(lobby_id: int) -> void:
	var peer := _steam_peer()
	var error: Error = peer.call("host_with_lobby", lobby_id)
	if error != OK:
		_end(tr("Nie udało się uruchomić gry przez Steam (%s).") % error_string(error))
		return
	_start_as_host(peer, Mode.STEAM)


func _on_steam_lobby_joined(lobby_id: int) -> void:
	var peer := _steam_peer()
	var error: Error = peer.call("connect_to_lobby", lobby_id)
	if error != OK:
		_end(tr("Nie udało się połączyć z gospodarzem (%s).") % error_string(error))
		return
	multiplayer.multiplayer_peer = peer
	mode = Mode.STEAM


func _reset() -> void:
	_session += 1
	_ending = true
	if multiplayer.multiplayer_peer != null and not multiplayer.multiplayer_peer is OfflineMultiplayerPeer:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	SteamService.leave_lobby()
	mode = Mode.NONE
	players.clear()
	_left_slots.clear()
	in_game = false
	_closing = false
	_ending = false


func _end(message: String) -> void:
	if _ending:
		return
	_reset()
	# Komunikat to polski klucz albo zdanie juz przetlumaczone przy formatowaniu (tr przed %).
	session_ended.emit(tr(message))


# --- Lista graczy ---------------------------------------------------------

func _new_player(player_name: String, player_steam_id: int, slot: int) -> Dictionary:
	return { "name": player_name, "steam_id": player_steam_id, "ready": false, "slot": slot }


func _free_slot() -> int:
	for slot in MAX_PLAYERS:
		if _slot_free(slot):
			return slot
	return -1


func _slot_free(slot: int) -> bool:
	for info: Dictionary in players.values():
		if int(info.slot) == slot:
			return false
	return true


func _on_peer_connected(_id: int) -> void:
	# Host czeka, az klient sie przedstawi (_hello). Klienci dostaja liste od hosta.
	if multiplayer.is_server():
		NetSession.tune_enet(multiplayer.multiplayer_peer, _id)


func _on_connected_to_server() -> void:
	var my_steam := SteamService.steam_id if mode == Mode.STEAM else 0
	NetSession.tune_enet(multiplayer.multiplayer_peer, 1)
	_hello.rpc_id(1, local_name(), my_steam)


@rpc("any_peer", "reliable")
func _hello(player_name: String, player_steam_id: int) -> void:
	if not multiplayer.is_server():
		return
	var id := multiplayer.get_remote_sender_id()
	if players.has(id):
		return
	var slot := _free_slot()
	var old_slot: int = _left_slots.get(NetSession.slot_key(player_name.left(32), player_steam_id), -1)
	if old_slot >= 0 and _slot_free(old_slot):
		slot = old_slot
	if slot < 0:
		_kick.rpc_id(id, "Gra jest pełna.")
		_drop_later(id)
		return
	players[id] = _new_player(player_name.left(32), player_steam_id, slot)
	_broadcast_players()
	if in_game:
		_begin_game.rpc_id(id)


@rpc("authority", "reliable")
func _kick(message: String) -> void:
	_end(message)


## Odrzucony gracz rozlacza sie sam. Gdyby tego nie zrobil, dostawalby dalej wiadomosci z gry.
func _drop_later(id: int) -> void:
	var session := _session
	await get_tree().create_timer(KICK_SECONDS, true, false, true).timeout
	if session == _session and not players.has(id) and multiplayer.get_peers().has(id):
		multiplayer.multiplayer_peer.disconnect_peer(id)


func _on_peer_disconnected(id: int) -> void:
	if _closing:
		return
	if multiplayer.is_server() and in_game and players.has(id):
		_left_slots[NetSession.slot_key(players[id].name, players[id].steam_id)] = int(players[id].slot)
	if multiplayer.is_server() and players.erase(id):
		_broadcast_players()


func _broadcast_players() -> void:
	_sync_players.rpc(players)
	players_changed.emit()


@rpc("authority", "reliable")
func _sync_players(new_players: Dictionary) -> void:
	players = new_players
	players_changed.emit()


func set_ready(ready: bool) -> void:
	if is_host():
		_apply_ready(1, ready)
	else:
		_request_ready.rpc_id(1, ready)


@rpc("any_peer", "reliable")
func _request_ready(ready: bool) -> void:
	if multiplayer.is_server():
		_apply_ready(multiplayer.get_remote_sender_id(), ready)


func _apply_ready(id: int, ready: bool) -> void:
	if players.has(id):
		players[id].ready = ready
		_broadcast_players()


## Host moze zaczac, gdy wszyscy goscie sa gotowi. Sam gospodarz nie musi klikac gotowosci.
func can_start() -> bool:
	if not is_host():
		return false
	for id: int in players:
		if id != 1 and not players[id].ready:
			return false
	return true


## Start z lobby: najpierw zapowiedz dla wszystkich, potem gra.
func launch() -> void:
	if _launching or not can_start():
		return
	_launching = true
	_announce.rpc()
	_announce()
	await get_tree().create_timer(LAUNCH_SECONDS).timeout
	_launching = false
	start_game()


@rpc("authority", "reliable")
func _announce() -> void:
	game_starting.emit()


func start_game() -> void:
	if can_start():
		_begin_game.rpc()
		_begin_game()


@rpc("authority", "reliable")
func _begin_game() -> void:
	in_game = true
	game_started.emit()


func _on_connection_failed() -> void:
	_end("Nie udało się połączyć z gospodarzem.")


func _on_server_disconnected() -> void:
	_end(NetSession.HOST_LOST)


# --- Ruch -----------------------------------------------------------------

## Wysyla stan lokalnego gracza wszystkim innym. Host przekazuje pakiety miedzy klientami.
func send_state(state: Dictionary) -> void:
	if is_online() and multiplayer.get_peers().size() > 0:
		_state.rpc(state)


@rpc("any_peer", "unreliable_ordered", "call_remote", MOTION_CHANNEL)
func _state(state: Dictionary) -> void:
	var id := multiplayer.get_remote_sender_id()
	if players.has(id):
		player_state.emit(id, state)


# --- Glos -----------------------------------------------------------------

## `gain` to glosnosc mikrofonu nadawcy z jego ustawien, nakladana u odbiorcy.
func send_voice(data: PackedByteArray, gain: float) -> void:
	if is_online() and multiplayer.get_peers().size() > 0:
		_voice.rpc(data, gain)


@rpc("any_peer", "unreliable_ordered", "call_remote", VOICE_CHANNEL)
func _voice(data: PackedByteArray, gain: float) -> void:
	# Glos tylko od graczy z listy, zeby obcy peer nie mogl nam czegos odtwarzac.
	var id := multiplayer.get_remote_sender_id()
	if players.has(id):
		voice_received.emit(id, data, clampf(gain, 0.0, 2.0))


# --- Przedmioty -----------------------------------------------------------

## `to` = 0 wysyla do wszystkich pozostalych, inna liczba tylko do tego gracza.
func send_item(message: Dictionary, to := 0) -> void:
	if not is_online() or multiplayer.get_peers().is_empty():
		return
	if to == 0:
		_item.rpc(message)
	elif to != local_id():
		_item.rpc_id(to, message)


@rpc("any_peer", "reliable", "call_remote")
func _item(message: Dictionary) -> void:
	var id := multiplayer.get_remote_sender_id()
	if players.has(id):
		item_message.emit(id, message)


## Jak send_item, ale dla Life.
func send_game(message: Dictionary, to := 0) -> void:
	if not is_online() or multiplayer.get_peers().is_empty():
		return
	if to == 0:
		_game.rpc(message)
	elif to != local_id():
		_game.rpc_id(to, message)


@rpc("any_peer", "reliable", "call_remote")
func _game(message: Dictionary) -> void:
	var id := multiplayer.get_remote_sender_id()
	if players.has(id):
		game_message.emit(id, message)


func send_npcs(moves: Dictionary) -> void:
	if is_host() and not multiplayer.get_peers().is_empty() and not moves.is_empty():
		_npcs.rpc(moves)


@rpc("authority", "unreliable_ordered", "call_remote", NPC_CHANNEL)
func _npcs(moves: Dictionary) -> void:
	npcs_moved.emit(moves)


## Zwykle zawodnie i czesto; ostatni stan (przedmiot sie zatrzymal) pewnie.
func send_item_state(item_id: int, state: Dictionary, reliable := false) -> void:
	if not is_online() or multiplayer.get_peers().is_empty():
		return
	if reliable:
		_item_rest.rpc(item_id, state)
	else:
		_item_state.rpc(item_id, state)


@rpc("any_peer", "unreliable_ordered", "call_remote", ITEM_CHANNEL)
func _item_state(item_id: int, state: Dictionary) -> void:
	var id := multiplayer.get_remote_sender_id()
	if players.has(id):
		item_state.emit(id, item_id, state)


@rpc("any_peer", "reliable", "call_remote", ITEM_CHANNEL)
func _item_rest(item_id: int, state: Dictionary) -> void:
	var id := multiplayer.get_remote_sender_id()
	if players.has(id):
		item_state.emit(id, item_id, state)
