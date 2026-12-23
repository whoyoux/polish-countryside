class_name Vow
extends LifeModule
## Umowa z ksiedzem: 3 minuty z 0 promili za pieniadze, ktore rosna z kazdym dniem. Po 5 minutach na
## trzezwo gra sie konczy, wiec zostaje malo czasu, zeby wrocic po zaplate i sie napic. Lyk alkoholu
## zrywa umowe. Zasady sa w ZulState. Prosby: "vow" (przysiega) i "vow_pay" (zaplata).

const Data := preload("res://scripts/npc/npc_data.gd")
## Tyle czasu na decyzje po propozycji ksiedza.
const ASK_SECONDS := 12.0

var _priest: Npc
var _asked := 0.0
## Kto ma umowe, tylko u gospodarza. Stad wiadomo, ze ktos ja zerwal.
var _bound := {}


func _ready() -> void:
	for npc: Node in life.in_village("npc"):
		if npc.npc_id == &"priest":
			_priest = npc


func _physics_process(delta: float) -> void:
	_asked = maxf(_asked - delta, 0.0)


## Przed umowa i po jej dotrzymaniu zastepuje zwykla rozmowe z ksiedzem.
func candidates() -> Array[Dictionary]:
	var zul := life.local_zul()
	if not zul.can_vow() and not zul.vow_is_kept():
		return []
	return [{ "type": "vow", "point": _priest.global_position + Vector3.UP * 1.3, "reach": Life.TALK_REACH, "size": 0.55 }]


func hint_for(_target: Dictionary) -> String:
	var zul := life.local_zul()
	if zul.vow_is_kept():
		return tr("Odbierz nagrodę za trzeźwość (%s)") % Catalog.format_money(zul.vow_pay)
	if _asked <= 0.0:
		return tr("Zagadaj")
	return tr("Przysięgnij 3 minuty na 0‰ za %s") % Catalog.format_money(DayRules.vow_pay(life.day))


func use_target(_target: Dictionary) -> void:
	_priest.talk_to(life.world.local_player())
	if life.local_zul().vow_is_kept():
		life.request({ "a": "vow_pay" })
	elif _asked > 0.0:
		_asked = 0.0
		life.request({ "a": "vow" })
	else:
		_asked = ASK_SECONDS
		life.subtitle.emit(_priest.display_name, _priest.say("offer"))


# --- Gospodarz ------------------------------------------------------------------------

func handle(peer: int, player: Player, zul: ZulState, message: Dictionary) -> bool:
	match String(message.a):
		"vow":
			if life.near(player, _priest) and zul.take_vow(DayRules.vow_pay(life.day)):
				_bound[peer] = true
				life.tell(peer, { "a": "note", "t": "Umowa stoi. Zegar ruszy, gdy zejdziesz do 0‰. Ani łyka!" })
		"vow_pay":
			if life.near(player, _priest) and zul.finish_vow() > 0:
				_bound.erase(peer)
				_says(peer, "kept")
		_:
			return false
	return true


func host_tick(_delta: float) -> void:
	for peer: int in life.zuls:
		var zul := life.zul_of(peer)
		if zul.vow_pay > 0:
			_bound[peer] = true
		elif _bound.erase(peer) and not zul.is_out():
			_says(peer, "broken")


func _says(peer: int, topic: String) -> void:
	life.tell(peer, { "a": "line", "w": _priest.display_name, "t": Data.PEOPLE[&"priest"]["lines"][topic].pick_random() })
