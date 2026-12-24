class_name OddJobs
extends LifeModule
## Fuchy u soltysa: malowanie plotu, koszenie laki i przerzucanie gnoju. Bierze sie je i rozlicza przy tablicy obok
## soltysa, po jednej naraz i kazda raz dziennie. Robote robi cala ekipa, a zaplata dzieli sie po rowno.
## Kazdy ruch to klikniecie na pasku: im blizej srodka, tym lepsza jakosc. Fuszerke widac w swiecie, da sie ja
## poprawic (poza gnojem) i dostaje sie za nia mniej.
## Wiadomosci: prosby "odd_talk" i "odd_step" (miejsce "i", jakosc "q"), stan "odd" (robota "k", jakosci "q",
## kto robil "w", zrobione dzis "d") i "odd_hit" (kto "o", co "k", gdzie "i", jak dobrze "q").

const B := preload("res://scripts/village/builder.gd")
const Data := preload("res://scripts/npc/npc_data.gd")

const JOBS := {
	&"fence": { "title": "Pomaluj gminny płot", "short": "Malowanie płotu", "money": 1200, "steps": 8, "do": "Maluj", "redo": true },
	&"mow": { "title": "Skoś gminną łąkę", "short": "Koszenie łąki", "money": 1000, "steps": 9, "do": "Koś", "redo": true },
	&"manure": { "title": "Przerzuć gnój na przyczepę", "short": "Przerzucanie gnoju", "money": 1500, "steps": 10, "do": "Przerzuć gnój", "redo": false },
}
const LINES := {
	&"offer_fence": "Płot przy łące ma być zielony. Płacę za sztachetę, nie za trawnik na zielono.",
	&"offer_mow": "Łąka gminna zarosła, radni się w niej gubią. Kosić równo!",
	&"offer_manure": "Gnój na przyczepę. Na przyczepę, mówię, nie obok. Bierz widły i nie oddychaj.",
	&"wait": "Jeszcze nieskończone. Widzę z okna. Okna też są do umycia.",
	&"good": "Elegancko! Zrobię zdjęcie i powiem, że to z funduszy unijnych.",
	&"fair": "Ujdzie. Jak na gminę, to nawet za dobrze.",
	&"bad": "To jest robota? Kura Grażyna zrobiłaby to lepiej. Macie na otarcie łez.",
	&"none": "Na dziś wszystko rozdane. Jutro płot znowu się złuszczy, spokojna głowa.",
}

const BOARD := Vector3(28.4, 0, -4.3)
const FENCE := Vector3(24, 0, -24)
const PANEL := 2.0
const PICKETS := 7
const MEADOW := Vector3(28, 0, -31)
const PATCH := 2.4
const TUFTS := 8
const PILE := Vector3(24, 0, -33)
const TRAILER := Vector3(21.2, 0, -33)
const STEP_REACH := 3.0
const STEP_SECONDS := 0.9
## Ponizej tej jakosci miejsce mozna poprawic.
const GOOD := 0.8
const FAIR := 0.45
## Zielone pole na srodku paska. Trafienie w nie to pelna jakosc.
const ZONE := 0.2
const SWING := 2.4
const DRUNK_SWING := 1.3

const WOOD := Color("8d8374")
const PAINT := Color("3f8f5b")
const DUNG := Color("5a4028")

var active := &""
## Robota -> jakosci miejsc, -1 to jeszcze nieruszone.
var quality := {}
## Gracz -> ile razy cos zrobil przy obecnej robocie.
var workers := {}
var done_today: Array[StringName] = []
## Znacznik na pasku lokalnego gracza, 0-1.
var marker := 0.5

var _swing := 0.0
var _next := 0.0
## Tylko u gospodarza: gracz -> kiedy moze znowu.
var _next_step := {}
var _board: Label3D
var _pickets: Array[Array] = []
var _tufts: Array[Array] = []
var _pile: Node3D
var _load: Node3D
var _splats: Array[Node3D] = []


func _ready() -> void:
	for kind: StringName in JOBS:
		quality[kind] = _untouched(kind)
	_build_board()
	_build_fence()
	_build_meadow()
	_build_manure()
	_show()


static func _untouched(kind: StringName) -> Array[float]:
	var fresh: Array[float] = []
	fresh.resize(JOBS[kind]["steps"])
	fresh.fill(-1.0)
	return fresh


# --- Zasady ---------------------------------------------------------------------------------

## Jakosc ruchu, gdy znacznik byl w miejscu `at`.
static func quality_at(at: float) -> float:
	return clampf(1.0 - (absf(at - 0.5) - ZONE / 2.0) / (0.5 - ZONE / 2.0), 0.0, 1.0)


func steps_done(kind: StringName) -> int:
	return (quality[kind] as Array).filter(func(value: float) -> bool: return value >= 0.0).size()


func is_finished() -> bool:
	return active != &"" and steps_done(active) == JOBS[active]["steps"]


## Srednia jakosc zrobionych miejsc.
func average(kind: StringName) -> float:
	var total := 0.0
	for value: float in quality[kind]:
		total += maxf(value, 0.0)
	return total / maxi(steps_done(kind), 1)


func pay_for(kind: StringName, level: float) -> int:
	var money: float = JOBS[kind]["money"] * level
	if level >= FAIR:
		money += life.events.today.job_bonus()
	return roundi(money / 10.0) * 10


func _next_job() -> StringName:
	for kind: StringName in JOBS:
		if not done_today.has(kind):
			return kind
	return &""


# --- Lokalny gracz ----------------------------------------------------------------------------

func candidates() -> Array[Dictionary]:
	var found: Array[Dictionary] = [{ "type": "odd_talk", "point": BOARD + Vector3.UP * 1.4, "reach": Life.TALK_REACH, "size": 0.8 }]
	if active == &"":
		return found
	for i: int in JOBS[active]["steps"]:
		if _can_do(active, i):
			found.append({ "type": "odd_step", "index": i, "point": _point_of(active, i), "reach": STEP_REACH, "size": 1.0 if active != &"fence" else 0.8 })
	return found


## Miejsce jeszcze nieruszone albo sfuszerowane. Gnoj idzie po kolei, bo lezy na jednej kupie.
func _can_do(kind: StringName, index: int) -> bool:
	if index < 0 or index >= JOBS[kind]["steps"]:
		return false
	var level: float = quality[kind][index]
	if not JOBS[kind]["redo"]:
		return index == steps_done(kind)
	return level < GOOD


func _point_of(kind: StringName, index: int) -> Vector3:
	match kind:
		&"fence":
			return FENCE + Vector3((index + 0.5) * PANEL, 0.75, 0)
		&"mow":
			return patch_place(index) + Vector3.UP * 0.35
	return PILE + Vector3(0, 0.7, 0)


func patch_place(index: int) -> Vector3:
	@warning_ignore("integer_division")
	return MEADOW + Vector3((index % 3) * PATCH, 0, -(index / 3) * PATCH)


func hint_for(target: Dictionary) -> String:
	if target.type == "odd_step":
		return tr("Popraw po fachowcu") if quality[active][target.index] >= 0.0 else tr(JOBS[active]["do"])
	if is_finished():
		return tr("Rozlicz robotę u sołtysa (jakość %d%%)") % roundi(average(active) * 100.0)
	if active != &"":
		return tr("Zapytaj o robotę")
	var next := _next_job()
	return tr("Na dziś brak robót") if next == &"" else tr("Weź robotę: %s") % tr(JOBS[next]["title"])


func use_target(target: Dictionary) -> void:
	if target.type == "odd_talk":
		life.request({ "a": "odd_talk" })
	elif GameClock.now() >= _next:
		_next = GameClock.now() + STEP_SECONDS
		life.request({ "a": "odd_step", "i": target.index, "q": quality_at(marker) })


## Pasek widac, gdy gracz patrzy na cos do zrobienia i nie jest w trakcie ruchu.
func shows_bar() -> bool:
	return life.target.get("type", "") == "odd_step" and not Player.menu_open


func is_working() -> bool:
	return GameClock.now() < _next


func _process(delta: float) -> void:
	var zul := life.local_zul()
	if zul == null or is_working():
		return
	_swing += delta * SWING * (1.0 + DRUNK_SWING * zul.sway())
	marker = 0.5 + 0.5 * sin(_swing)


# --- Gospodarz ---------------------------------------------------------------------------------

func handle(peer: int, player: Player, zul: ZulState, message: Dictionary) -> bool:
	match String(message.a):
		"odd_talk":
			if zul.can_act() and player.global_position.distance_to(BOARD) <= Life.HOST_REACH:
				_talk(peer)
		"odd_step":
			_step(peer, player, zul, int(message.get("i", -1)), clampf(float(message.get("q", 0.0)), 0.0, 1.0))
		_:
			return false
	return true


func _talk(peer: int) -> void:
	if is_finished():
		_pay()
		return
	if active != &"":
		_says(peer, &"wait")
		return
	var next := _next_job()
	if next == &"":
		_says(peer, &"none")
		return
	active = next
	workers.clear()
	_send()
	for other: int in life.zuls:
		_says(other, StringName("offer_%s" % next))


func _step(peer: int, player: Player, zul: ZulState, index: int, level: float) -> void:
	if active == &"" or not _can_do(active, index) or not zul.can_act() or life.is_busy(peer) or GameClock.now() < float(_next_step.get(peer, 0.0)):
		return
	if player.global_position.distance_to(_point_of(active, index)) > Life.HOST_REACH:
		return
	# Zapas, bo prosby z sieci nie przychodza rowno.
	_next_step[peer] = GameClock.now() + STEP_SECONDS - 0.2
	_work(peer, index, level)


## Pierwsza nieskoszona kepa albo -1.
func untouched_patch() -> int:
	return (quality[&"mow"] as Array[float]).find(-1.0)


## Koza kosi za tego, kto ja przyprowadzil.
func goat_mows(peer: int, index: int, level: float) -> void:
	if active == &"mow" and _can_do(active, index):
		_work(peer, index, level)


func _work(peer: int, index: int, level: float) -> void:
	quality[active][index] = maxf(quality[active][index], level)
	workers[peer] = int(workers.get(peer, 0)) + 1
	var finished := is_finished()
	_send()
	life.broadcast({ "a": "odd_hit", "o": peer, "k": active, "i": index, "q": level })
	if finished:
		for other: int in workers:
			if life.zuls.has(other):
				life.tell(other, { "a": "note", "t": "Robota skończona. Po zapłatę do tablicy sołtysa, chyba że chcecie coś poprawić." })


## Zaplate dostaja po rowno wszyscy, ktorzy cokolwiek zrobili i sa jeszcze w grze.
func _pay() -> void:
	var level := average(active)
	var paid: Array[int] = []
	for peer: int in workers:
		if life.zuls.has(peer):
			paid.append(peer)
	@warning_ignore("integer_division")
	var share := pay_for(active, level) / maxi(paid.size(), 1) / 10 * 10
	for peer in paid:
		var zul := life.zul_of(peer)
		zul.add_money(share)
		if level >= GOOD or level < FAIR:
			zul.change_opinion(&"soltys", 1 if level >= GOOD else -1)
		life.send_zul(peer)
		_says(peer, &"good" if level >= GOOD else (&"fair" if level >= FAIR else &"bad"))
		life.tell(peer, { "a": "odd_pay", "n": share, "q": level })
	done_today.append(active)
	active = &""
	workers.clear()
	_send()


func _says(peer: int, topic: StringName) -> void:
	life.tell(peer, { "a": "line", "w": Data.PEOPLE[&"soltys"]["name"], "t": LINES[topic] })


func _send() -> void:
	life.broadcast(_message())


func _message() -> Dictionary:
	return { "a": "odd", "k": active, "q": quality.duplicate(true), "w": workers.duplicate(), "d": done_today.duplicate() }


# --- U wszystkich --------------------------------------------------------------------------------

func saved() -> Dictionary:
	return _message()


func sync_messages() -> Array[Dictionary]:
	return [_message()]


func apply(message: Dictionary) -> void:
	match String(message.a):
		"odd":
			active = StringName(message.k)
			for kind: StringName in JOBS:
				var fresh: Array[float] = []
				fresh.assign(message.q[kind])
				quality[kind] = fresh
			workers = (message.w as Dictionary).duplicate()
			var finished: Array = (message.d as Array).duplicate()
			done_today.assign(finished)
			_show()
		"odd_hit":
			_hit(message)
		"odd_pay":
			life.subtitle.emit("", tr("Jakość %d%%, twoja działka: %s.") % [roundi(float(message.q) * 100.0), Catalog.format_money(int(message.n))])
		"night":
			# Przez noc plot sie luszczy, trawa odrasta, a krowy robia swoje.
			active = &""
			workers.clear()
			done_today.clear()
			for kind: StringName in JOBS:
				quality[kind] = _untouched(kind)
			_show()


func _hit(message: Dictionary) -> void:
	var kind := StringName(message.k)
	var at := _point_of(kind, int(message.i))
	var level := float(message.q)
	var player := life.world.player_of(int(message.o))
	if player != null:
		player.play_action("1H_Melee_Attack_Chop" if kind != &"fence" else "Interact", STEP_SECONDS)
	match kind:
		&"fence":
			GameSound.play(GameSound.Kind.SPLASH, self, at, 2.0, 1.5)
		&"mow":
			GameSound.play(GameSound.Kind.WHOOSH, self, at, 3.0, 0.9)
			Effects.burst(Effects.Kind.CHIPS, self, at, 0.8)
		&"manure":
			GameSound.play(GameSound.Kind.STEP_GRASS if level >= FAIR else GameSound.Kind.SPLASH, self, at, 4.0, 0.7)
			Effects.burst(Effects.Kind.DUST, self, at, 0.8)


# --- Wyglad ------------------------------------------------------------------------------------------

func _build_board() -> void:
	var board := B.group(self, "Board", BOARD)
	for x: float in [-0.75, 0.75]:
		B.box(board, Vector3(0.1, 2.0, 0.1), Vector3(x, 0, 0), Color("7a5a3a"))
	B.box(board, Vector3(1.7, 1.05, 0.06), Vector3(0, 0.95, 0), Color("ece7da"), false)
	B.sign_text(board, "ROBOTY U SOŁTYSA", Vector3(0, 1.84, 0.05), 0.2, Color("2b4a80"))
	_board = B.sign_text(board, "", Vector3(0, 1.38, 0.05), 0.15, Color("2b2b2b"))
	_board.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED


func _build_fence() -> void:
	var fence := B.group(self, "Fence", FENCE)
	var steps: int = JOBS[&"fence"]["steps"]
	var length := steps * PANEL
	for i in steps + 1:
		B.box(fence, Vector3(0.12, 1.25, 0.12), Vector3(i * PANEL, 0, 0), WOOD.darkened(0.2), false)
	for y: float in [0.35, 0.85]:
		B.box(fence, Vector3(length, 0.08, 0.05), Vector3(length / 2.0, y, -0.05), WOOD.darkened(0.15), false)
	B.solid(fence, Vector3(length, 1.2, 0.15), Vector3(length / 2.0, 0, 0))
	var picket := BoxMesh.new()
	picket.size = Vector3(0.17, 1.1, 0.04)
	for i in steps:
		var row: Array[MeshInstance3D] = []
		for k in PICKETS:
			var mesh := MeshInstance3D.new()
			mesh.mesh = picket
			mesh.position = Vector3(i * PANEL + 0.2 + k * (PANEL - 0.4) / (PICKETS - 1), 0.65 + (k * 7 + i * 3) % 4 * 0.02, 0)
			mesh.rotation.z = sin(i * 3.1 + k * 1.7) * 0.03
			fence.add_child(mesh)
			row.append(mesh)
		_pickets.append(row)


func _build_meadow() -> void:
	var grass := load("res://assets/forest/Grass_1_A_Color1.gltf") as PackedScene
	var field := B.group(self, "Meadow", Vector3.ZERO)
	for i: int in JOBS[&"mow"]["steps"]:
		var row: Array[Node3D] = []
		for k in TUFTS:
			var tuft := grass.instantiate() as Node3D
			var angle := k * 2.4 + i
			tuft.position = patch_place(i) + Vector3(cos(angle), 0, sin(angle)) * (0.25 + 0.12 * k)
			tuft.rotation.y = angle * 3.0
			field.add_child(tuft)
			row.append(tuft)
		_tufts.append(row)


func _build_manure() -> void:
	_pile = B.group(self, "Pile", PILE)
	for lump: Array in [[Vector3(0, 0.1, 0), 1.0], [Vector3(0.45, 0, 0.3), 0.65], [Vector3(-0.5, 0, 0.15), 0.6], [Vector3(-0.05, 0, -0.5), 0.7]]:
		var mesh := MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radius = lump[1]
		ball.height = lump[1] * 1.5
		ball.radial_segments = 9
		ball.rings = 4
		mesh.mesh = ball
		mesh.material_override = B.material(DUNG)
		mesh.position = lump[0]
		_pile.add_child(mesh)
	var trailer := B.group(self, "Trailer", TRAILER)
	B.box(trailer, Vector3(1.8, 0.1, 3.0), Vector3(0, 0.62, 0), Color("6d757a"), false)
	for x: float in [-0.9, 0.9]:
		B.box(trailer, Vector3(0.06, 0.45, 3.0), Vector3(x, 0.7, 0), Color("3f6b8a"), false)
		for z: float in [-0.85, 0.85]:
			var wheel := B.group(trailer, "Wheel", Vector3(x * 0.85, 0.34, z))
			wheel.rotation_degrees.z = 90.0
			B.cylinder(wheel, 0.34, 0.2, Vector3(0, -0.1, 0), Color("26262a"), false)
	for z: float in [-1.5, 1.5]:
		B.box(trailer, Vector3(1.8, 0.45, 0.06), Vector3(0, 0.7, z), Color("3f6b8a"), false)
	B.solid(trailer, Vector3(1.9, 1.15, 3.1), Vector3.ZERO)
	_load = B.group(trailer, "Load", Vector3(0, 0.7, 0))
	B.box(_load, Vector3(1.68, 1.0, 2.88), Vector3.ZERO, DUNG, false)
	for i: int in JOBS[&"manure"]["steps"]:
		var angle := i * 2.4
		var splat := B.group(self, "Splat", PILE.lerp(TRAILER, 0.45) + Vector3(cos(angle) * 0.7, 0, sin(angle) * (0.6 + 0.13 * i)))
		B.cylinder(splat, 0.3 + 0.03 * (i % 4), 0.07, Vector3.ZERO, DUNG.lightened(0.05), false)
		_splats.append(splat)


## Swiat pokazuje jakosc: niedomalowane sztachety, zostawione kepy i gnoj obok przyczepy.
func _show() -> void:
	for i in _pickets.size():
		var level: float = quality[&"fence"][i]
		for k in PICKETS:
			# Co ktoras sztacheta, a nie pierwsze z brzegu.
			var painted := level >= 0.0 and (k * 3) % PICKETS < maxi(roundi(level * PICKETS), 1)
			(_pickets[i][k] as MeshInstance3D).material_override = B.material(PAINT if painted else WOOD)
	for i in _tufts.size():
		var level: float = quality[&"mow"][i]
		for k in TUFTS:
			var cut := level >= 0.0 and (k * 3) % TUFTS < maxi(roundi(level * TUFTS), 1)
			(_tufts[i][k] as Node3D).scale = Vector3(1.4, 0.35, 1.4) if cut else Vector3(1.8, 2.6, 1.8)
	var steps: int = JOBS[&"manure"]["steps"]
	var share := 1.0 - float(steps_done(&"manure")) / steps
	_pile.visible = share > 0.0
	_pile.scale = Vector3.ONE * lerpf(0.45, 1.15, share)
	var loaded := 0.0
	for i in steps:
		var level: float = quality[&"manure"][i]
		loaded += maxf(level, 0.0)
		_splats[i].visible = level >= 0.0 and level < GOOD
	_load.visible = loaded > 0.0
	_load.scale.y = maxf(loaded / steps * 0.55, 0.01)
	if active == &"":
		var next := _next_job()
		_board.text = tr("Na dziś brak robót") if next == &"" else "%s\n%s" % [tr(JOBS[next]["short"]), tr("do %s dla ekipy") % Catalog.format_money(JOBS[next]["money"])]
	else:
		_board.text = "%s\n%d/%d" % [tr(JOBS[active]["short"]), steps_done(active), JOBS[active]["steps"]]
