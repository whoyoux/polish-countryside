extends RefCounted
## Stan wszystkich fuch, wspolny dla calej wsi. Nie zna scen ani sieci: zmienia go tylko gospodarz,
## a pozostali dostaja kopie przez to_dict() i from_dict().
##
## Kazda fucha idzie w kolko: wolna -> wzieta -> zrobiona (czeka na wyplate) -> przerwa -> wolna.
## Pomagac moze kazdy, a zaplate dostaje ten, kto po nia przyjdzie.

enum Stage { FREE, ACTIVE, READY, RESTING }

const Data := preload("res://scripts/quests/quest_data.gd")
const ZulState := preload("res://scripts/gameplay/zul_state.gd")

## Id fuchy -> { stage, steps: numery zrobionych krokow, place: wylosowane miejsce, rest: sekundy przerwy }.
var _quests := {}


func _init() -> void:
	for id: StringName in Data.QUESTS:
		_quests[id] = { "stage": Stage.FREE, "steps": [], "place": 0, "rest": 0.0 }


func stage_of(id: StringName) -> Stage:
	return _quests[id].stage


func progress_of(id: StringName) -> int:
	return _quests[id].steps.size()


func place_of(id: StringName) -> int:
	return _quests[id].place


func is_step_done(id: StringName, step: int) -> bool:
	return _quests[id].steps.has(step)


## `place` to miejsce wylosowane przez gospodarza (kura).
func take(id: StringName, place := 0) -> bool:
	if stage_of(id) != Stage.FREE:
		return false
	_quests[id] = { "stage": Stage.ACTIVE, "steps": [], "place": place, "rest": 0.0 }
	return true


## Zalicza krok, kazdy tylko raz. Ostatni konczy robote.
func do_step(id: StringName, step: int) -> bool:
	var goal: int = Data.QUESTS[id]["goal"]
	if stage_of(id) != Stage.ACTIVE or step < 0 or step >= goal or is_step_done(id, step):
		return false
	_quests[id].steps.append(step)
	if progress_of(id) == goal:
		_quests[id].stage = Stage.READY
	return true


func can_pay(id: StringName, zul: ZulState) -> bool:
	if not zul.can_act():
		return false
	if Data.QUESTS[id].has("wants"):
		return stage_of(id) == Stage.ACTIVE and zul.has_products(Data.QUESTS[id]["wants"])
	return stage_of(id) == Stage.READY


## Wyplaca nagrode i premie temu graczowi. Zakupy zabiera mu przy okazji z kieszeni.
func pay(id: StringName, zul: ZulState, bonus := 0) -> bool:
	if not can_pay(id, zul):
		return false
	var quest: Dictionary = Data.QUESTS[id]
	if quest.has("wants"):
		zul.take_products(quest["wants"])
	if quest.has("product"):
		zul.add_product(quest["product"])
	zul.add_money(quest["money"] + bonus)
	_quests[id].stage = Stage.RESTING
	_quests[id].rest = Data.REST_SECONDS
	return true


## Zwraca fuchy, ktore wlasnie znowu sa wolne.
func tick(delta: float) -> Array[StringName]:
	var freed: Array[StringName] = []
	for id: StringName in _quests:
		if stage_of(id) != Stage.RESTING:
			continue
		_quests[id].rest -= delta
		if _quests[id].rest <= 0.0:
			_quests[id] = { "stage": Stage.FREE, "steps": [], "place": 0, "rest": 0.0 }
			freed.append(id)
	return freed


func to_dict(id: StringName) -> Dictionary:
	return _quests[id].duplicate(true)


func from_dict(id: StringName, data: Dictionary) -> void:
	if _quests.has(id):
		_quests[id] = data.duplicate(true)
