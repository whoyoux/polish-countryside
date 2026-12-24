class_name Moonshine
extends LifeModule
## Bimbrownia w melinie: z dwoch cukrow i drozdzy robia sie trzy butelki. Zacier sam sie grzeje: za zimny
## stoi w miejscu, a za goracy wybucha, wiec ktos musi pilnowac kurka. Zapach sciaga dzielnicowego, a on
## zabiera wszystko i daje mandat, chyba ze aparature zdazy sie nakryc plandeka.
## Wiadomosci: prosby "brew" (zrob to, co teraz trzeba), "brew_cover" i "brew_sell", stan "still".

const Data := preload("res://scripts/npc/npc_data.gd")
const B := preload("res://scripts/village/builder.gd")

enum Stage { EMPTY, COOKING, READY }

const WANTS := { &"sugar": 2, &"yeast": 1 }
const BOTTLES := 3
const SELL_PRICE := 1500
const COOK_SECONDS := 60.0
## Tyle sekund od zimnego do wybuchu, gdy nikt nie skreca.
const HEAT_SECONDS := 42.0
const COOL_STEP := 0.35
const GOOD_FROM := 0.3
const START_HEAT := 0.35
const SMELL_SECONDS := Vector2(20, 40)
const RAID_DISTANCE := 7.0
const BLAST_DISTANCE := 3.5
const SYNC_SECONDS := 0.5

var stage := Stage.EMPTY
var heat := 0.0
var progress := 0.0
var covered := false
## Dzielnicowy idzie za zapachem.
var raid := false

var _smell_in := 0.0
var _sync_in := 0.0
var _label: Label3D
var _tarp: Node3D
var _zdzisiek: Npc


func _ready() -> void:
	for npc: Npc in life.in_village("npc"):
		if npc.npc_id == &"zdzisiek":
			_zdzisiek = npc
	_label = Label3D.new()
	_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.font_size = 64
	_label.pixel_size = 0.0035
	_label.outline_size = 16
	_label.visibility_range_end = 12.0
	add_child(_label)
	_tarp = B.group(self, "Tarp", Vector3.ZERO)
	B.box(_tarp, Vector3(1.1, 1.25, 0.9), Vector3.ZERO, Color("3f6b8a"), false)
	B.box(_tarp, Vector3(1.3, 0.05, 1.1), Vector3.ZERO, Color("35596f"), false)


func _place() -> Vector3:
	return life.den.point_of(&"still")


func _process(_delta: float) -> void:
	var built := life.den.has(&"still")
	_label.visible = built and stage != Stage.EMPTY
	_tarp.visible = built and covered
	if not built:
		return
	_label.global_position = _place() + Vector3.UP * 1.75
	_tarp.global_transform = Transform3D(life.den.basis_of(), _place())
	if stage == Stage.READY:
		_label.text = tr("Gotowe!")
		_label.modulate = Color("8fe07a")
	else:
		_label.text = "%d°C  %d%%" % [roundi(20.0 + heat * 80.0), roundi(progress * 100.0)]
		_label.modulate = Color("ff5a3c") if heat > 0.8 else (Color("7ab8ff") if heat < GOOD_FROM else Color.WHITE)


# --- Lokalny gracz ----------------------------------------------------------------------------

func candidates() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var zul := life.local_zul()
	if life.den.has(&"still"):
		var side := life.den.basis_of().z * 0.4
		found.append({ "type": "brew", "point": _place() - side + Vector3.UP * 1.0, "reach": Life.TALK_REACH, "size": 0.4 })
		if stage != Stage.EMPTY or covered:
			found.append({ "type": "brew_cover", "point": _place() + side + Vector3.UP * 0.6, "reach": Life.TALK_REACH, "size": 0.4 })
	if zul.products.get(&"moonshine", 0) > 0:
		# Nizej niz zwykla rozmowa, zeby dalej dalo sie brac fuche.
		found.append({ "type": "brew_sell", "point": _zdzisiek.global_position + Vector3.UP * 0.7, "reach": Life.TALK_REACH, "size": 0.35 })
	return found


func hint_for(target: Dictionary) -> String:
	match String(target.type):
		"brew_cover":
			return tr("Odkryj aparaturę") if covered else tr("Nakryj aparaturę plandeką")
		"brew_sell":
			return tr("Sprzedaj bimber panu Zdziśkowi (%s)") % Catalog.format_money(SELL_PRICE)
	if covered:
		return tr("Pod plandeką nic nie widać")
	match stage:
		Stage.EMPTY:
			return tr("Nastaw zacier (cukier ×2, drożdże)")
		Stage.COOKING:
			return tr("Skręć gaz")
	return tr("Zabierz bimber (%d)") % BOTTLES


func use_target(target: Dictionary) -> void:
	life.request({ "a": String(target.type) })


# --- Gospodarz --------------------------------------------------------------------------------

func handle(peer: int, player: Player, zul: ZulState, message: Dictionary) -> bool:
	var action := String(message.a)
	if not action.begins_with("brew"):
		return false
	if not zul.can_act():
		return true
	if action == "brew_sell":
		if life.near(player, _zdzisiek) and zul.take_products({ &"moonshine": 1 }):
			zul.add_money(SELL_PRICE)
			life.tell(peer, { "a": "line", "w": _zdzisiek.display_name, "t": Data.PEOPLE[&"zdzisiek"]["lines"]["moonshine"].pick_random() })
		return true
	if not life.den.has(&"still") or player.global_position.distance_to(_place()) > Life.HOST_REACH:
		return true
	if action == "brew_cover":
		if stage != Stage.EMPTY or covered:
			covered = not covered
	elif not covered:
		_work(peer, zul)
	_send()
	return true


func _work(peer: int, zul: ZulState) -> void:
	match stage:
		Stage.EMPTY:
			if not zul.take_products(WANTS):
				life.tell(peer, { "a": "note", "t": "Potrzeba dwóch cukrów i drożdży. Pani Magda ma, tylko dziwnie patrzy." })
				return
			stage = Stage.COOKING
			heat = START_HEAT
			progress = 0.0
			raid = false
			_smell_in = randf_range(SMELL_SECONDS.x, SMELL_SECONDS.y)
			life.tell(peer, { "a": "note", "t": "Bulgocze! Skręcaj gaz, zanim się zagotuje, i nie wystudź." })
		Stage.COOKING:
			heat = maxf(heat - COOL_STEP, 0.0)
		Stage.READY:
			zul.add_product(&"moonshine", BOTTLES)
			_empty()
			life.tell(peer, { "a": "note", "t": "Trzy butelki! Pan Zdzisiek weźmie po piętnaście złotych, patrz mu na ręce." })


func _empty() -> void:
	stage = Stage.EMPTY
	heat = 0.0
	progress = 0.0
	covered = false
	raid = false


func host_tick(delta: float) -> void:
	if stage == Stage.EMPTY:
		return
	if stage == Stage.COOKING:
		if covered:
			heat = maxf(heat - delta / HEAT_SECONDS, 0.0)
		else:
			heat += delta / HEAT_SECONDS
			if heat >= GOOD_FROM:
				progress += delta / COOK_SECONDS
			if heat >= 1.0:
				_explode()
				return
			if progress >= 1.0:
				stage = Stage.READY
				_send()
	_tick_raid(delta)
	_sync_in -= delta
	if _sync_in <= 0.0:
		_sync_in = SYNC_SECONDS
		_send()


func _tick_raid(delta: float) -> void:
	if not raid:
		if not covered:
			_smell_in -= delta
		if _smell_in <= 0.0 and life.officer.check_out(_place()):
			raid = true
			_tell_den("Dzielnicowy węszy i idzie prosto do meliny! Nakryj aparaturę!")
		return
	if life.officer.npc_body().position.distance_to(_place()) > RAID_DISTANCE:
		# Zajety czym innym zapomina o zapachu.
		if not life.officer.is_checking():
			raid = false
			_smell_in = SMELL_SECONDS.y
		return
	raid = false
	_smell_in = SMELL_SECONDS.y * 2.0
	if covered:
		_officer_says("sniff_nothing")
		return
	_officer_says("sniff_found")
	for player: Player in life.world.players():
		if life.den.is_inside(player.global_position):
			life.charge_fine(player.peer_id)
	_empty()
	_send()


func _tell_den(text: String) -> void:
	life.broadcast({ "a": "note", "t": text })


func _officer_says(topic: String) -> void:
	life.broadcast({ "a": "line", "w": Data.PEOPLE[&"officer"]["name"], "t": Data.PEOPLE[&"officer"]["lines"][topic].pick_random() })


func _explode() -> void:
	for player: Player in life.world.players():
		if player.global_position.distance_to(_place()) < BLAST_DISTANCE:
			var zul := life.zul_of(player.peer_id)
			zul.hangover = minf(zul.hangover + 30.0, ZulState.MAX_STAT)
			zul.promile += 0.3
			life.send_zul(player.peer_id)
	_empty()
	_send()
	life.broadcast({ "a": "brew_bang" })


func _send() -> void:
	life.broadcast(_message())


func _message() -> Dictionary:
	return { "a": "still", "s": stage, "h": heat, "p": progress, "c": covered }


# --- U wszystkich ----------------------------------------------------------------------------

func sync_messages() -> Array[Dictionary]:
	return [_message()]


func apply(message: Dictionary) -> void:
	match String(message.a):
		"still":
			stage = int(message.s) as Stage
			heat = float(message.h)
			progress = float(message.p)
			covered = bool(message.c)
		"brew_bang":
			life.subtitle.emit("", "BUM! Zacier na suficie, brwi w przeszłości.")
