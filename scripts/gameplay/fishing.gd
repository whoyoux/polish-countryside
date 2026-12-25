class_name Fishing
extends LifeModule
## Ryby w stawie. Kij i zylke kazdy sobie znajdzie, wiec wystarczy stanac nad woda i zarzucic. Gdy splawik zniknie,
## trzeba szybko zaciac. We dwoch bierze szybciej, a ryb jest codziennie tylko tyle, ile POND_FISH na cala ekipe.
## Rybe kupuje pani Halina albo zjada sie ja samemu.
## Wiadomosci: prosby "fish_cast", "fish_pull" i "fish_sell", stan "fish" (kto "o", splawik "p", INF = zwiniete),
## "fish_bite" (komu bierze "o") i "fish_got" (co wyciagnal "k").

const Village := preload("res://scripts/village/village.gd")
const B := preload("res://scripts/village/builder.gd")

const FISH: Array[StringName] = [&"carp", &"pike"]
## Halina placi mniej, niz karpie sa warte, ale nie pyta, skad sa.
const PAY := { &"carp": 250, &"pike": 1200 }
const POND_FISH := 10
## Woda zaczyna sie troche wczesniej niz brzeg z siatki.
const WATER := Village.POND_RADIUS - 1.0
const SHORE := 2.6
const CAST := 3.6
const REACH := 7.0
const WAIT := Vector2(14.0, 30.0)
## Tyle zostaje z czekania, gdy lowi ktos jeszcze.
const TOGETHER := 0.6
const BITE_SECONDS := 1.5
const WALKS_OFF := 1.4
const TIP := Vector3(0.22, 1.95, -2.3)
const HAND := Vector3(0.28, 1.05, -0.4)
## Szanse: ryba, w tym szczupak, i opakowania. Reszta to kalosz.
const FISH_CHANCE := 0.55
const PIKE_CHANCE := 0.09
const BOTTLE_CHANCE := 0.28
const BOOTS: Array[String] = [
	"Kalosz. Lewy. Taki sam masz już w domu.",
	"Kalosz! Bierze na kukurydzę, jak widać.",
	"Kalosz, rozmiar 43. Wrzucasz z powrotem, niech podrośnie.",
]
const HALINA: Array[String] = [
	"Świeża? A skąd ja mam wiedzieć, że to nie z zamrażarki u Magdy? Dobra, daj.",
	"O, będzie na piątek! Tylko nie mów księdzu, że w środę.",
]

## Gracz -> { "p": splawik, "at": gdzie stal, "wait": do brania, "bite": ile jeszcze bierze }. U gosci tylko "p" i "bite".
var lines := {}
## Ile ryb zostalo dzis w stawie, tylko u gospodarza.
var stock := POND_FISH

## Gracz -> [kij, zylka, splawik].
var _models := {}


func _halina() -> Npc:
	return life.gestures.npc_of(&"halina")


## Czy stad da sie zarzucic: z brzegu, z kladki albo po kostki w wodzie.
static func by_water(point: Vector3) -> bool:
	return Vector2(point.x - Village.POND.x, point.z - Village.POND.z).length() < WATER + SHORE


## Splawik laduje przed graczem, ale zawsze na wodzie.
static func float_place(from: Vector3, yaw: float) -> Vector3:
	var at := from + Basis(Vector3.UP, yaw) * Vector3(0, 0, -CAST)
	var out := Vector2(at.x - Village.POND.x, at.z - Village.POND.z).limit_length(WATER - 1.2)
	return Vector3(Village.POND.x + out.x, 0.05, Village.POND.z + out.y)


static func fish_count(zul: ZulState) -> int:
	var total := 0
	for kind in FISH:
		total += int(zul.products.get(kind, 0))
	return total


# --- Lokalny gracz -------------------------------------------------------------------

func candidates() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var player := life.world.local_player()
	if player == null:
		return found
	if lines.has(player.peer_id):
		# Zacina sie bez celowania, bo liczy sie refleks.
		found.append({ "type": "fish_pull", "point": lines[player.peer_id].p, "reach": REACH, "size": 2.0 })
	elif by_water(player.global_position):
		found.append({ "type": "fish_cast", "point": float_place(player.global_position, player.yaw), "reach": REACH, "size": 1.0 })
	if fish_count(life.local_zul()) > 0:
		found.append({ "type": "fish_sell", "point": _halina().global_position + Vector3.UP * 0.7, "reach": Life.TALK_REACH, "size": 0.35 })
	return found


func hint_for(target: Dictionary) -> String:
	match String(target.type):
		"fish_cast":
			return tr("Zarzuć wędkę")
		"fish_sell":
			return tr("Sprzedaj ryby pani Halinie (%d)") % fish_count(life.local_zul())
	return tr("BIERZE! Zacinaj!") if float(lines[Net.local_id()].bite) > 0.0 else tr("Zwiń wędkę")


func use_target(target: Dictionary) -> void:
	life.request({ "a": String(target.type) })


# --- Gospodarz -----------------------------------------------------------------------

func handle(peer: int, player: Player, zul: ZulState, message: Dictionary) -> bool:
	match String(message.a):
		"fish_cast":
			if not lines.has(peer) and _can_fish(peer) and by_water(player.global_position):
				life.broadcast({ "a": "fish", "o": peer, "p": float_place(player.global_position, player.yaw) })
				lines[peer].at = player.global_position
				lines[peer].wait = _wait_for(peer)
		"fish_pull":
			if lines.has(peer):
				_pull(peer, zul)
		"fish_sell":
			if zul.can_act() and life.near(player, _halina()):
				_sell(peer, zul)
		_:
			return false
	return true


func _can_fish(peer: int) -> bool:
	var zul := life.zul_of(peer)
	return zul != null and zul.can_act() and not life.is_busy(peer) and not life.trip.is_away(peer)


func _wait_for(peer: int) -> float:
	var seconds := randf_range(WAIT.x, WAIT.y)
	return seconds * TOGETHER if lines.keys().any(func(other: int) -> bool: return other != peer) else seconds


func host_tick(delta: float) -> void:
	for peer: int in lines.keys():
		var line: Dictionary = lines[peer]
		var player := life.world.player_of(peer)
		if player == null or not _can_fish(peer) or player.global_position.distance_to(line.at) > WALKS_OFF:
			_reel_in(peer)
			continue
		if line.bite > 0.0:
			line.bite -= delta
			if line.bite <= 0.0:
				line.wait = _wait_for(peer)
				life.broadcast({ "a": "fish_bite", "o": peer, "s": 0.0 })
				life.tell(peer, { "a": "note", "t": "Zjadła kukurydzę i popłynęła. Siedź dalej." })
			continue
		line.wait -= delta
		if line.wait <= 0.0:
			life.broadcast({ "a": "fish_bite", "o": peer, "s": BITE_SECONDS })


func _reel_in(peer: int) -> void:
	life.broadcast({ "a": "fish", "o": peer, "p": Vector3.INF })


func _pull(peer: int, zul: ZulState) -> void:
	var caught: bool = lines[peer].bite > 0.0
	_reel_in(peer)
	if caught:
		_land(peer, zul, catch_for(randf()))


## Co wisi na haczyku przy takim losie 0-1.
func catch_for(luck: float) -> StringName:
	if luck < FISH_CHANCE and stock > 0:
		return &"pike" if luck < PIKE_CHANCE else &"carp"
	return &"glass_bottle" if luck > 1.0 - BOTTLE_CHANCE else &"boot"


func _land(peer: int, zul: ZulState, what: StringName) -> void:
	if what in FISH:
		stock -= 1
		zul.add_product(what)
	elif what == &"glass_bottle":
		if not zul.collect(what):
			life.tell(peer, { "a": "note", "t": zul.full_bag_note() })
			return
	life.broadcast({ "a": "fish_got", "o": peer, "k": what, "t": BOOTS.pick_random() })


func _sell(peer: int, zul: ZulState) -> void:
	var money := 0
	for kind in FISH:
		var count := int(zul.products.get(kind, 0))
		if count > 0:
			zul.take_products({ kind: count })
			money += count * int(PAY[kind])
	if money > 0:
		zul.add_money(money)
		life.tell(peer, { "a": "line", "w": _halina().display_name, "t": HALINA.pick_random() })


# --- U wszystkich --------------------------------------------------------------------

func sync_messages() -> Array[Dictionary]:
	var messages: Array[Dictionary] = []
	for peer: int in lines:
		messages.append({ "a": "fish", "o": peer, "p": lines[peer].p })
	return messages


func apply(message: Dictionary) -> void:
	match String(message.a):
		"fish":
			var peer := int(message.o)
			if message.p == Vector3.INF:
				lines.erase(peer)
				_clear(peer)
			else:
				lines[peer] = { "p": message.p, "at": Vector3.ZERO, "wait": WAIT.y, "bite": 0.0 }
				GameSound.play(GameSound.Kind.SPLASH, self, message.p, -8.0, 1.5)
		"fish_bite":
			if lines.has(int(message.o)):
				lines[int(message.o)].bite = float(message.s)
				if float(message.s) > 0.0:
					GameSound.play(GameSound.Kind.SPLASH, self, lines[int(message.o)].p, 0.0, 1.2)
					Effects.burst(Effects.Kind.DROPS, self, lines[int(message.o)].p)
		"fish_got":
			_celebrate(int(message.o), StringName(message.k), String(message.t))
		"night":
			stock = POND_FISH


func _celebrate(peer: int, what: StringName, boot: String) -> void:
	var player := life.world.player_of(peer)
	if player == null:
		return
	GameSound.play(GameSound.Kind.SPLASH, self, player.global_position, 0.0, 0.9)
	if peer != Net.local_id():
		return
	match what:
		&"carp":
			life.subtitle.emit("", "Karaś! Mały, ale swój.")
		&"pike":
			life.subtitle.emit("", "SZCZUPAK! Większy, niż będziesz opowiadać. Nie, jednak nie.")
		&"glass_bottle":
			life.subtitle.emit("", "Stara flaszka. Pusta, ale kaucja jest.")
		_:
			life.subtitle.emit("", boot)


func _clear(peer: int) -> void:
	for node: Node in _models.get(peer, []):
		node.queue_free()
	_models.erase(peer)


func _process(_delta: float) -> void:
	for peer: int in _models.keys():
		if life.world.player_of(peer) == null or not lines.has(peer):
			_clear(peer)
	for peer: int in lines:
		var player := life.world.player_of(peer)
		if player == null:
			continue
		if not _models.has(peer):
			_models[peer] = [_stick(0.014, Color("8a6a42")), _stick(0.004, Color("f2f2ee")), _make_float()]
		var body := player.get_global_transform_interpolated().origin
		var turn := Basis(Vector3.UP, player.yaw)
		var biting: bool = lines[peer].bite > 0.0
		var tip := body + turn * (TIP - Vector3(0, 0.35 if biting else 0.0, 0))
		var at: Vector3 = lines[peer].p
		at.y += -0.12 if biting else 0.02 * sin(GameClock.now() * 2.0 + peer)
		_stretch(_models[peer][0], body + turn * HAND, tip)
		_stretch(_models[peer][1], tip, at)
		(_models[peer][2] as Node3D).global_position = at


func _stick(radius: float, color: Color) -> MeshInstance3D:
	var stick := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius * 0.6
	mesh.bottom_radius = radius
	mesh.height = 1.0
	mesh.radial_segments = 5
	mesh.rings = 0
	stick.mesh = mesh
	stick.material_override = B.material(color)
	add_child(stick)
	return stick


func _make_float() -> Node3D:
	var bobber := B.group(self, "Float", Vector3.ZERO)
	B.cylinder(bobber, 0.05, 0.07, Vector3(0, -0.03, 0), Color("ece7da"), false)
	B.cylinder(bobber, 0.05, 0.07, Vector3(0, 0.04, 0), Color("d9372f"), false)
	return bobber


static func _stretch(stick: MeshInstance3D, from: Vector3, to: Vector3) -> void:
	var way := to - from
	if way.length() > 0.05:
		stick.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, way.normalized())).scaled_local(Vector3(1, way.length(), 1)), (from + to) / 2.0)
