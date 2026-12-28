class_name Busking
extends LifeModule
## Gitara. Czasem lezy gdzies pod plotem, a kto ja znajdzie, ten gra z kolka gestow, gdziekolwiek stanie. Mieszkaniec
## rzuca drobne bardzo rzadko, a kumpel wtedy, kiedy chce. Po pijaku gitara falszuje i czasem placa za to, zeby przestac.
## Samo granie to gest &"guitar" (Gestures), a posiadanie gitary to ZulState.guitar.
## Wiadomosci: prosby "guitar_take" i "busk_tip" (gracz "o"), stan "guitar" (gdzie lezy "p", INF = nigdzie), "busk_coin" (komu "o").

const B := preload("res://scripts/village/builder.gd")

const CHANCE := 0.5
const PLACES: Array[Vector3] = [
	Vector3(-104.0, 0, 44.0), Vector3(-26.0, 0, 50.0), Vector3(9.5, 0, 37.5), Vector3(-9.0, 0, 25.0), Vector3(61.0, 0, 6.5), Vector3(-47.0, 0, 8.5),
]
const REACH := 2.8
## Co tyle sekund grania los decyduje, czy ktos cos wrzuci.
const ROLL_SECONDS := 10.0
const TIP_CHANCE := 0.04
const HEAR_DISTANCE := 11.0
## Tak blisko gitary nie wlacza sie zadna inna muzyka, a radio schodzi na drugi plan.
const MUSIC_DISTANCE := 20.0
const COINS: Array[int] = [50, 100, 100, 200]
const FRIEND_TIP := 100
const OUT_OF_TUNE := 2.0
const TUNE_DB := -9.0
const LINES: Array[String] = [
	"Ładnie. Mój nieboszczyk też grał, tylko lepiej.",
	"Masz, na struny. Albo na co tam zbierasz.",
	"O, to znam! Nie, jednak nie znam. Ale masz.",
]
const BAD_LINES: Array[String] = [
	"Masz tu na bilet. W jedną stronę.",
	"Dam ci, tylko przestań.",
]

static var random_places := true

var lying := Vector3.INF

var _model: Node3D
## Gracz -> AudioStreamPlayer3D z jego graniem.
var _tunes := {}
## Gracz -> sekundy grania od ostatniego losowania, tylko u gospodarza.
var _played := {}


func _ready() -> void:
	_model = B.model(self, "props/guitar", Vector3.ZERO)
	if life.is_authority() and random_places and randf() < CHANCE:
		lying = PLACES.pick_random()
	_show()


## Czy w tym miejscu slychac czyjas gitare.
func is_heard(at: Vector3) -> bool:
	return _tunes.values().any(func(tune: AudioStreamPlayer3D) -> bool: return tune.global_position.distance_to(at) < MUSIC_DISTANCE)


func is_playing(peer: int) -> bool:
	var player := life.world.player_of(peer)
	return player != null and player.gesture == &"guitar"


# --- Lokalny gracz -------------------------------------------------------------------

func candidates() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if lying != Vector3.INF and not life.local_zul().guitar:
		found.append({ "type": "guitar_take", "peer": 0, "point": lying + Vector3.UP * 0.4, "reach": REACH, "size": 0.6 })
	if life.local_zul().money >= FRIEND_TIP:
		for player: Player in life.world.players():
			if not player.is_local and is_playing(player.peer_id):
				found.append({ "type": "busk_tip", "peer": player.peer_id, "point": player.global_position + Vector3.UP * 0.8, "reach": Life.TALK_REACH, "size": 0.6 })
	return found


func hint_for(target: Dictionary) -> String:
	return tr("Weź gitarę") if target.type == "guitar_take" else tr("Wrzuć grajkowi %s") % Catalog.format_money(FRIEND_TIP)


func use_target(target: Dictionary) -> void:
	life.request({ "a": String(target.type), "o": target.peer })


# --- Gospodarz -----------------------------------------------------------------------

func handle(peer: int, player: Player, zul: ZulState, message: Dictionary) -> bool:
	match String(message.a):
		"guitar_take":
			if lying != Vector3.INF and not zul.guitar and zul.can_act() and player.global_position.distance_to(lying) <= Life.HOST_REACH:
				zul.guitar = true
				life.broadcast({ "a": "guitar", "p": Vector3.INF })
				life.tell(peer, { "a": "note", "t": "Masz gitarę! Stań, gdzie ludzie chodzą, i wybierz granie z kółka gestów." })
		"busk_tip":
			var other := int(message.get("o", 0))
			var friend := life.zul_of(other)
			if other != peer and friend != null and is_playing(other) and zul.can_act() and zul.money >= FRIEND_TIP and life.near(player, life.world.player_of(other)):
				zul.add_money(-FRIEND_TIP)
				friend.add_money(FRIEND_TIP)
				life.send_zul(other)
				life.tell(other, { "a": "note", "t": "Kumpel wrzucił ci złotówkę. Prawdziwy mecenas." })
				life.broadcast({ "a": "busk_coin", "o": other })
		_:
			return false
	return true


func host_tick(delta: float) -> void:
	for peer: int in life.zuls:
		if not is_playing(peer):
			_played.erase(peer)
			continue
		_played[peer] = float(_played.get(peer, 0.0)) + delta
		if _played[peer] >= ROLL_SECONDS:
			_played[peer] = 0.0
			if randf() < TIP_CHANCE:
				host_tip(peer)


## Ktos z okolicy wrzuca drobne. false, gdy nikt nie slucha.
func host_tip(peer: int) -> bool:
	var listener := _listener_near(life.world.player_of(peer).global_position)
	if listener == null:
		return false
	var zul := life.zul_of(peer)
	zul.add_money(COINS.pick_random())
	life.send_zul(peer)
	var lines := BAD_LINES if zul.promile >= OUT_OF_TUNE else LINES
	life.tell(peer, { "a": "line", "w": listener.display_name, "t": lines.pick_random() })
	life.broadcast({ "a": "busk_coin", "o": peer })
	return true


## Mietek sam zbiera, a dzielnicowy bierze, nie daje.
func _listener_near(point: Vector3) -> Npc:
	for id: StringName in Residents.PLAN:
		var npc := life.gestures.npc_of(id)
		if npc != null and npc.global_position.distance_to(point) < HEAR_DISTANCE:
			return npc
	return null


## Wola to DayCycle po nocy. Nastepna pojawia sie dopiero, gdy poprzednia ktos zabral.
func after_night() -> void:
	if lying == Vector3.INF and random_places and randf() < CHANCE and life.zuls.values().any(func(zul: ZulState) -> bool: return not zul.guitar):
		life.broadcast({ "a": "guitar", "p": PLACES.pick_random() })


func saved() -> Dictionary:
	return { "a": "guitar", "p": lying }


# --- U wszystkich --------------------------------------------------------------------

func sync_messages() -> Array[Dictionary]:
	return [{ "a": "guitar", "p": lying }]


func apply(message: Dictionary) -> void:
	match String(message.a):
		"guitar":
			lying = message.p
			_show()
		"busk_coin":
			var player := life.world.player_of(int(message.o))
			if player != null:
				GameSound.play(GameSound.Kind.COINS, self, player.global_position)


## Oparta o plot, a nie na bacznosc.
func _show() -> void:
	_model.visible = lying != Vector3.INF
	if _model.visible:
		_model.transform = Transform3D(Basis.from_euler(Vector3(-1.25, lying.x, 0.0)), lying + Vector3.UP * 0.08)


func _process(_delta: float) -> void:
	for peer: int in _tunes.keys():
		if not is_playing(peer):
			(_tunes[peer] as Node).queue_free()
			_tunes.erase(peer)
	for player: Player in life.world.players():
		if player.gesture != &"guitar":
			continue
		if not _tunes.has(player.peer_id):
			_tunes[player.peer_id] = _make_tune()
		var tune: AudioStreamPlayer3D = _tunes[player.peer_id]
		tune.global_position = player.global_position + Vector3.UP
		tune.volume_db = TUNE_DB + life.music.aside_db()
		var zul := life.zul_of(player.peer_id)
		var off := clampf((zul.promile - 1.0) / 3.0, 0.0, 1.0) if zul != null else 0.0
		tune.pitch_scale = 1.0 + off * (0.07 * sin(GameClock.now() * 1.7) + 0.05 * sin(GameClock.now() * 4.3))


func _make_tune() -> AudioStreamPlayer3D:
	var tune := AudioStreamPlayer3D.new()
	tune.stream = Music.stream("busking", true)
	tune.bus = SettingsOptions.BUS_TUNES
	tune.unit_size = 6.0
	tune.max_distance = 40.0
	tune.volume_db = TUNE_DB
	add_child(tune)
	# Druga gitara wchodzi w tym samym miejscu melodii, zamiast grac swoje.
	var others := _tunes.values()
	tune.play(0.0 if others.is_empty() else (others[0] as AudioStreamPlayer3D).get_playback_position())
	return tune
