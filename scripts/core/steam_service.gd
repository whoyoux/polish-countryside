extends Node
## Konto Steam i lobby: tworzenie, dolaczanie, zaproszenia, lista publicznych lobby i awatary.
## Sama siec (SteamMultiplayerPeer) siedzi w Net. Bez Steama (brak klienta, brak GodotSteam,
## parametr --no-steam) `active` jest false, a gra dziala tylko w trybie po IP.

signal lobby_created(lobby_id: int)
signal lobby_joined(lobby_id: int)
## Nie udalo sie stworzyc lobby albo do niego wejsc. Tekst jest gotowy do pokazania graczowi.
signal lobby_failed(message: String)
## Wynik requestLobbyList: tablica slownikow {id, name, members, max}.
signal lobby_list_received(lobbies: Array)
## Gracz kliknal "Dolacz do gry" u znajomego albo przyjal zaproszenie.
signal join_requested(lobby_id: int)
signal avatar_ready(steam_id: int, texture: Texture2D)
## Ktos ze znajomych zmienil status albo gre. Moze przyjsc wiele razy na sekunde.
signal friends_changed

## Testowe ID Valve (Spacewar). Do zmiany na wlasne po zalozeniu strony gry na Steamie.
const APP_ID := 480
## Znacznik naszych lobby. Na ID 480 lista publicznych lobby pokazuje tez cudze gry.
const LOBBY_TAG_KEY := "polish_countryside"
## Podnosimy przy zmianach protokolu, zeby nie dolaczac do lobby niezgodnej wersji.
const PROTOCOL := "17"
const MAX_MEMBERS := 4

enum Visibility { FRIENDS, PUBLIC }

var active := false
var steam_id := 0
var persona_name := ""
## Lobby, w ktorym jestesmy, albo 0.
var lobby_id := 0
var is_lobby_owner := false

var _steam: Object
## Czekamy na odpowiedz Steama po createLobby albo joinLobby. Steam odpowiada takze wtedy, gdy gracz
## w tym czasie kliknal "Anuluj", wiec bez tego wchodzilby do gry, z ktorej zrezygnowal.
var _creating := false
var _joining := 0
var _avatars := {}
var _pending_avatars := {}


func _ready() -> void:
	# Pauza w solo nie moze wstrzymac sieci: dolaczenie gracza ja przerywa.
	process_mode = Node.PROCESS_MODE_ALWAYS
	var args := OS.get_cmdline_user_args()
	if DisplayServer.get_name() == "headless" or args.has("--no-steam") or not Engine.has_singleton("Steam"):
		print("Steam: wylaczony")
		return
	_steam = Engine.get_singleton("Steam")
	var result: Dictionary = _steam.steamInitEx(APP_ID, true)
	if int(result.get("status", -1)) != 0:
		print("Steam: brak polaczenia (%s)" % result.get("verbal", "?"))
		_steam = null
		return
	active = true
	steam_id = _steam.getSteamID()
	persona_name = _steam.getPersonaName()
	print("Steam: zalogowano jako %s" % persona_name)
	# Po tym znajomi z nasza gra poznaja, ze gramy w nia, a nie w inny projekt na ID 480.
	_steam.setRichPresence(LOBBY_TAG_KEY, PROTOCOL)
	_steam.lobby_created.connect(_on_lobby_created)
	_steam.lobby_joined.connect(_on_lobby_joined)
	_steam.lobby_match_list.connect(_on_lobby_match_list)
	_steam.join_requested.connect(_on_join_requested)
	_steam.join_game_requested.connect(_on_join_game_requested)
	_steam.avatar_loaded.connect(_on_avatar_loaded)
	_steam.persona_state_change.connect(func(_id, _flags): friends_changed.emit())
	_steam.friend_rich_presence_update.connect(func(_id, _app): friends_changed.emit())
	_check_launch_lobby()


## Gra uruchomiona z "Dolacz do gry", gdy byla wylaczona, dostaje "+connect_lobby <id>".
func _check_launch_lobby() -> void:
	var id := lobby_from(OS.get_cmdline_args())
	if id != 0:
		# Menu musi najpierw powstac, zeby odebrac sygnal.
		join_requested.emit.call_deferred(id)


## Numer lobby z tekstu "+connect_lobby <id>" albo 0.
static func lobby_from(args: PackedStringArray) -> int:
	var index := args.find("+connect_lobby")
	if index >= 0 and index + 1 < args.size() and args[index + 1].is_valid_int():
		return int(args[index + 1])
	return 0


# --- Lobby ---------------------------------------------------------------

func create_lobby(visibility: Visibility) -> void:
	if not active:
		lobby_failed.emit("Steam nie jest uruchomiony.")
		return
	leave_lobby()
	_creating = true
	_steam.createLobby(_lobby_type(visibility), MAX_MEMBERS)


func join_lobby(id: int) -> void:
	if not active:
		lobby_failed.emit("Steam nie jest uruchomiony.")
		return
	if id == lobby_id:
		return
	leave_lobby()
	_joining = id
	_steam.joinLobby(id)


func leave_lobby() -> void:
	if active and lobby_id != 0:
		_steam.leaveLobby(lobby_id)
		_steam.setRichPresence("connect", "")
	lobby_id = 0
	is_lobby_owner = false
	_creating = false
	_joining = 0


## Widocznosc mozna zmienic takze po utworzeniu lobby. Robi to tylko wlasciciel.
func set_visibility(visibility: Visibility) -> void:
	if active and lobby_id != 0 and is_lobby_owner:
		_steam.setLobbyType(lobby_id, _lobby_type(visibility))
		_steam.setLobbyData(lobby_id, "visibility", "public" if visibility == Visibility.PUBLIC else "friends")


func request_public_lobbies() -> void:
	if not active:
		lobby_list_received.emit([])
		return
	_steam.addRequestLobbyListStringFilter(LOBBY_TAG_KEY, PROTOCOL, _steam.LOBBY_COMPARISON_EQUAL)
	_steam.addRequestLobbyListDistanceFilter(_steam.LOBBY_DISTANCE_FILTER_WORLDWIDE)
	_steam.addRequestLobbyListResultCountFilter(50)
	_steam.requestLobbyList()


## Okno zaproszen z nakladki Steam.
func open_invite_overlay() -> void:
	if active and lobby_id != 0:
		_steam.activateGameOverlayInviteDialog(lobby_id)


func invite_friend(friend_id: int) -> bool:
	if not active or lobby_id == 0:
		return false
	return _steam.inviteUserToLobby(lobby_id, friend_id)


## Status znajomego, w kolejnosci na liscie.
enum FriendStatus { IN_OUR_GAME, IN_OTHER_GAME, ONLINE, OFFLINE }
const FRIEND_STATUS_TEXT: Array[String] = ["Gra w naszą grę", "W innej grze", "Online", "Offline"]


## Wszyscy znajomi: tablica slownikow {id, name, status}. Najpierw grajacy w nasza gre,
## potem w inne gry, potem online, na koncu offline. W kazdej grupie alfabetycznie.
func friends() -> Array:
	var result := []
	if not active:
		return result
	var flags: int = _steam.FRIEND_FLAG_IMMEDIATE
	for i in _steam.getFriendCount(flags):
		var id: int = _steam.getFriendByIndex(i, flags)
		var status := FriendStatus.OFFLINE
		if _steam.getFriendPersonaState(id) != _steam.PERSONA_STATE_OFFLINE:
			var game := int((_steam.getFriendGamePlayed(id) as Dictionary).get("id", 0))
			# Na ID 480 graja tez cudze projekty, wiec nasza gre poznajemy po wlasnym znaczniku obecnosci.
			var ours: bool = game == APP_ID and _steam.getFriendRichPresence(id, LOBBY_TAG_KEY) != ""
			status = FriendStatus.IN_OUR_GAME if ours else (FriendStatus.IN_OTHER_GAME if game != 0 else FriendStatus.ONLINE)
		result.append({ "id": id, "name": _steam.getFriendPersonaName(id), "status": status })
	result.sort_custom(func(a, b):
		if a.status != b.status:
			return a.status < b.status
		return String(a.name).naturalnocasecmp_to(b.name) < 0)
	return result


func friend_name(id: int) -> String:
	return _steam.getFriendPersonaName(id) if active else ""


func _lobby_type(visibility: Visibility) -> int:
	return _steam.LOBBY_TYPE_PUBLIC if visibility == Visibility.PUBLIC else _steam.LOBBY_TYPE_FRIENDS_ONLY


func _on_lobby_created(result: int, id: int) -> void:
	if not _creating:
		# Gracz anulowal, zanim Steam odpowiedzial.
		if result == 1:
			_steam.leaveLobby(id)
		return
	_creating = false
	if result != 1:
		lobby_failed.emit(tr("Steam nie utworzył lobby (kod %d).") % result)
		return
	lobby_id = id
	is_lobby_owner = true
	_steam.setLobbyData(id, LOBBY_TAG_KEY, PROTOCOL)
	_steam.setLobbyData(id, "name", persona_name)
	_steam.setLobbyJoinable(id, true)
	_steam.setRichPresence("connect", "+connect_lobby %d" % id)
	lobby_created.emit(id)


func _on_lobby_joined(id: int, _permissions: int, _locked: bool, response: int) -> void:
	var entered: bool = response == _steam.CHAT_ROOM_ENTER_RESPONSE_SUCCESS
	# Wlasciciel dostaje ten sygnal po lobby_created (albo tuz przed nim), siec uruchamia tamten.
	if _creating or id == lobby_id:
		return
	if id != _joining:
		if entered:
			_steam.leaveLobby(id)
		return
	_joining = 0
	if not entered:
		lobby_failed.emit(_join_error(response))
		return
	lobby_id = id
	is_lobby_owner = _steam.getLobbyOwner(id) == steam_id
	if is_lobby_owner:
		# Gospodarz wyszedl, zanim weszlismy, i Steam oddal lobby nam: nie ma do kogo sie laczyc.
		leave_lobby()
		lobby_failed.emit("To lobby już nie istnieje.")
		return
	if _steam.getLobbyData(id, LOBBY_TAG_KEY) != PROTOCOL:
		leave_lobby()
		lobby_failed.emit("To lobby ma inną wersję gry.")
		return
	_steam.setRichPresence("connect", "+connect_lobby %d" % id)
	lobby_joined.emit(id)


func _join_error(response: int) -> String:
	match response:
		2: return "To lobby już nie istnieje."
		3: return "Nie masz dostępu do tego lobby."
		4: return "Lobby jest pełne."
		5: return "Steam zgłosił nieoczekiwany błąd."
		6: return "Zostałeś zbanowany w tym lobby."
		7: return "Lobby jest tylko dla znajomych gospodarza."
		8: return "Lobby jest zamknięte, gra już trwa."
	return tr("Nie udało się dołączyć (kod %d).") % response


func _on_lobby_match_list(lobbies: Array) -> void:
	var result := []
	for id in lobbies:
		var members: int = _steam.getNumLobbyMembers(id)
		if members <= 0:
			continue
		result.append({
			"id": id,
			"name": _steam.getLobbyData(id, "name"),
			"members": members,
			"max": _steam.getLobbyMemberLimit(id),
		})
	lobby_list_received.emit(result)


func _on_join_requested(id: int, _friend: int) -> void:
	join_requested.emit(id)


## "Dolacz do gry" przez obecnosc w Steam, gdy gra juz dziala: ten sam tekst co w linii polecen.
func _on_join_game_requested(_friend: int, connect_text: String) -> void:
	var id := lobby_from(connect_text.split(" ", false))
	if id != 0:
		join_requested.emit(id)


# --- Awatary --------------------------------------------------------------

## Awatar z pamieci albo null. Brakujacy zostanie pobrany i przyjdzie sygnalem avatar_ready.
func avatar(id: int) -> Texture2D:
	if _avatars.has(id):
		return _avatars[id]
	if active and id != 0 and not _pending_avatars.has(id):
		_pending_avatars[id] = true
		# Duzy (184 px) z mipmapami: sredni 64 px byl rozmyty na 1440p i Retinie.
		_steam.getPlayerAvatar(_steam.AVATAR_LARGE, id)
	return null


func _on_avatar_loaded(id: int, size: int, data: PackedByteArray) -> void:
	_pending_avatars.erase(id)
	if size <= 0 or data.size() != size * size * 4:
		return
	var image := Image.create_from_data(size, size, false, Image.FORMAT_RGBA8, data)
	image.generate_mipmaps()
	var texture := ImageTexture.create_from_image(image)
	_avatars[id] = texture
	avatar_ready.emit(id, texture)
