extends SceneTree
## Zasady fuch, bez sceny i sieci.
## godot --headless --path . --script res://tests/quests/test_quest_log.gd

const QuestLog := preload("res://scripts/quests/quest_log.gd")
const Data := preload("res://scripts/quests/quest_data.gd")
const NpcData := preload("res://scripts/npc/npc_data.gd")
const Catalog := preload("res://scripts/gameplay/catalog.gd")
const ZulState := preload("res://scripts/gameplay/zul_state.gd")

var _failures := 0


func _initialize() -> void:
	_test_data()
	_test_steps()
	_test_groceries()
	_test_rest()
	_test_copy()
	print("quest_log: %s" % ("OK" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		printerr("FAIL: " + what)


func _test_data() -> void:
	_check(Data.QUESTS.size() >= 3, "at least three quests")
	for id: StringName in Data.QUESTS:
		var quest: Dictionary = Data.QUESTS[id]
		_check(Data.quest_of(quest["giver"]) == id, "%s: one quest per giver" % id)
		_check(quest["money"] > 0 or Catalog.PRODUCTS.has(quest.get("product", &"")), "%s pays" % id)
		for topic: String in ["job_offer", "job_wait", "job_done", "job_rest"]:
			_check(NpcData.PEOPLE[quest["giver"]]["lines"].has(topic), "%s: giver has lines for %s" % [id, topic])
		if quest.has("wants"):
			var cost := 0
			for product: StringName in quest["wants"]:
				cost += Catalog.price_of(product) * quest["wants"][product]
			_check(quest["money"] > cost, "%s: shopping is worth it" % id)
	_check(Data.QUESTS[&"posters"]["goal"] == Data.POSTERS.size(), "one step per poster")


func _test_steps() -> void:
	var book := QuestLog.new()
	var zul := ZulState.new()
	_check(not book.do_step(&"posters", 0), "no work before taking the job")
	_check(book.take(&"posters") and not book.take(&"posters"), "a job can be taken once")
	_check(book.do_step(&"posters", 2) and not book.do_step(&"posters", 2), "each step counts once")
	_check(not book.do_step(&"posters", 4) and not book.do_step(&"posters", -1), "no such step")
	_check(not book.pay(&"posters", zul) and zul.money == 0, "no pay for unfinished work")
	for step: int in [0, 1, 3]:
		_check(book.do_step(&"posters", step), "step %d" % step)
	_check(book.stage_of(&"posters") == QuestLog.Stage.READY, "ready after the last step")
	zul.blackout_left = 5.0
	_check(not book.pay(&"posters", zul), "no pay when passed out")
	zul.blackout_left = 0.0
	_check(book.pay(&"posters", zul) and zul.money == Data.QUESTS[&"posters"]["money"], "pays once done")
	_check(not book.pay(&"posters", zul), "pays only once")
	book.take(&"wood")
	for step in 10:
		book.do_step(&"wood", book.progress_of(&"wood"))
	_check(book.pay(&"wood", zul) and zul.products.get(&"vodka_small", 0) == 1, "wood pays with a bottle")


func _test_groceries() -> void:
	var book := QuestLog.new()
	var zul := ZulState.new()
	zul.products = { &"roll": 3, &"sausage": 1, &"harnas": 1 }
	_check(not book.pay(&"groceries", zul), "shopping before taking the job does not count")
	book.take(&"groceries")
	zul.products[&"sausage"] = 0
	_check(not book.pay(&"groceries", zul) and zul.products[&"roll"] == 3, "part of the list is not enough")
	zul.products[&"sausage"] = 1
	_check(book.pay(&"groceries", zul), "all of the list is")
	_check(zul.products == { &"roll": 1, &"harnas": 1 }, "takes only what was on the list")


func _test_rest() -> void:
	var book := QuestLog.new()
	var zul := ZulState.new()
	book.take(&"hen", 2)
	_check(book.place_of(&"hen") == 2, "remembers the place")
	book.do_step(&"hen", 0)
	book.pay(&"hen", zul)
	_check(book.tick(Data.REST_SECONDS - 1.0).is_empty() and not book.take(&"hen"), "resting giver has no work")
	_check(book.tick(2.0) == [&"hen"] and book.take(&"hen"), "then the job is free again")
	_check(book.progress_of(&"hen") == 0, "and starts from zero")


func _test_copy() -> void:
	var book := QuestLog.new()
	book.take(&"posters")
	book.do_step(&"posters", 1)
	var copy := QuestLog.new()
	copy.from_dict(&"posters", book.to_dict(&"posters"))
	book.do_step(&"posters", 3)
	_check(copy.stage_of(&"posters") == QuestLog.Stage.ACTIVE and copy.is_step_done(&"posters", 1) and copy.progress_of(&"posters") == 1, "copy is independent")
