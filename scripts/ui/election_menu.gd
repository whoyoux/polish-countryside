class_name ElectionMenu
extends CanvasLayer
## Tablica wyborcza: zgloszenie, poparcie w trakcie kampanii, a po wygranej wybor prawa. Po glosowaniu otwiera sie sama.

const Catalog := preload("res://scripts/gameplay/catalog.gd")
const Rules := preload("res://scripts/gameplay/election_rules.gd")
const Data := preload("res://scripts/npc/npc_data.gd")
const PAGE := Vector2(900, 610)

var life: Life
var finale: FinalePage

var _page: Control
## Wynik glosowania do pokazania: [kto, glosy, czy wygral].
var _result: Array = []


func _ready() -> void:
	layer = 5
	life.election.board_opened.connect(open)
	life.election.changed.connect(func(): if _page != null: _build())
	life.election.counted.connect(_on_counted)
	life.theft.warned.connect(close)


func _exit_tree() -> void:
	if _page != null:
		Player.menu_open = false


func is_open() -> bool:
	return _page != null


## Po gazetce, kronice i wynikach na Krola Żuli, gdy tego samego ranka jest jedno i drugie.
func _on_counted(who: String, votes: int, won: bool) -> void:
	await get_tree().create_timer(1.6, false).timeout
	while FrontPage.is_morning or Player.menu_open or finale.is_shown():
		await get_tree().create_timer(0.2, false).timeout
	_result = [who, votes, won]
	open()
	if won:
		Music.jingle("reward")


func open() -> void:
	if _page != null or Player.menu_open:
		return
	Player.menu_open = true
	if not Player.test_control:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	add_child(UiKit.shade(0.5))
	_build()
	UiSound.play(UiSound.Cue.OPEN)


func close() -> void:
	if _page == null:
		return
	_page = null
	_result = []
	for child in get_children():
		child.queue_free()
	Player.menu_open = false
	if not Player.test_control:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _process(_delta: float) -> void:
	if _page != null and (life.local_zul() == null or not life.local_zul().can_act()):
		close()


## Przed pauza, zeby Esc tylko odszedl od tablicy.
func _input(event: InputEvent) -> void:
	if _page != null and event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		close()


func _build() -> void:
	if _page != null:
		_page.queue_free()
	_page = Control.new()
	UiKit.full_rect(_page)
	_page.theme = UiKit.theme()
	add_child(_page)
	var leaf := Leaf.centered(_page, "Wybory na sołtysa", PAGE)
	var margin := UiKit.scroll_padding(UiKit.vbox(10), 22)
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	leaf.body.add_child(margin)
	var box := margin.get_child(0) as VBoxContainer
	if not _result.is_empty():
		box.add_child(UiKit.head_name(tr("%s wygrywa!") % _result[0] if _result[2] else tr("Bogdan zostaje"), 50, UiKit.RED, true, 1.0))
		box.add_child(UiKit.wrap(UiKit.name_label(tr("Głosy na %s: %d z %d, potrzeba było %d.") % [_result[0], _result[1], Rules.total_votes(), Rules.needed()], 22), 800))
	match life.election.phase:
		Election.Phase.IDLE:
			_build_idle(box, leaf)
		Election.Phase.CAMPAIGN:
			_build_campaign(box)
		Election.Phase.TERM:
			_build_term(box)
	leaf.add_foot(UiKit.button("Odejdź", close, UiSound.Cue.BACK))


func _build_idle(box: VBoxContainer, leaf: Leaf) -> void:
	if not _result.is_empty():
		box.add_child(UiKit.wrap(UiKit.label("Można próbować od nowa, tylko kiełbasy trzeba więcej.", 22), 800))
		return
	for text: String in ["Kampania trwa cztery dni. Poparcie kupuje się kiełbasą, a trzeba jej naprawdę dużo.",
			"Każda następna tego samego dnia działa słabiej, a przez noc część poparcia znika, bo sołtys też rozdaje.",
			"Kto cię lubi, tego przekonasz szybciej. Wróg nie weźmie nawet kęsa.",
			"Wygrany wprowadza jedno prawo na trzy dni."]:
		box.add_child(UiKit.wrap(UiKit.label(text, 23), 820))
	var join := leaf.add_foot(UiKit.primary(UiKit.button(tr("Startuję (%s)") % Catalog.format_money(Rules.FEE), func(): life.request({ "a": "elect_join" }), UiSound.Cue.CONFIRM)))
	(join as Button).disabled = life.local_zul().money < Rules.FEE


func _build_campaign(box: VBoxContainer) -> void:
	var election := life.election
	box.add_child(UiKit.head_name(election.candidate, 58, UiKit.RED, true, 1.0))
	var days := election.last_day - life.day
	box.add_child(UiKit.name_label(tr("Głosowanie dziś w nocy.") if days <= 0 else tr("Do głosowania zostało dni: %d") % days, 22, UiKit.BLACK, true))
	for id: StringName in Rules.HOUSEHOLDS:
		var row := UiKit.hbox(14)
		var who := UiKit.name_label(tr(Data.PEOPLE[id]["name"]), 22)
		who.custom_minimum_size.x = 240
		row.add_child(who)
		var bar := ProgressBar.new()
		bar.value = float(election.support.get(id, 0.0))
		bar.custom_minimum_size = Vector2(330, 24)
		bar.show_percentage = false
		bar.add_theme_stylebox_override("background", UiKit.paper(UiKit.LINE))
		bar.add_theme_stylebox_override("fill", UiKit.paper(UiKit.RED))
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(bar)
		row.add_child(UiKit.name_label("%d%%, %s" % [roundi(bar.value), tr("głosy: %d") % Rules.HOUSEHOLDS[id]], 20, UiKit.TEXT))
		box.add_child(row)
	box.add_child(UiKit.line())
	box.add_child(UiKit.name_label(tr("Dziś byłoby %d głosów z %d. Potrzeba %d.") % [election.votes(), Rules.total_votes(), Rules.needed()], 26, UiKit.BLACK, true))


func _build_term(box: VBoxContainer) -> void:
	var election := life.election
	if election.law != &"":
		box.add_child(UiKit.head_name(tr(Rules.LAWS[election.law]["title"]), 54, UiKit.RED, true, 1.0))
		box.add_child(UiKit.wrap(UiKit.label(Rules.LAWS[election.law]["about"], 23), 820))
		box.add_child(UiKit.name_label(tr("Obowiązuje do końca dnia %d. Potem można startować od nowa.") % election.last_day, 22))
		return
	box.add_child(UiKit.label("Pierwsza decyzja nowego sołtysa:", 24, UiKit.BLACK, true))
	for id: StringName in Rules.LAWS:
		var card := OfferCard.new(Rules.LAWS[id]["title"], Rules.LAWS[id]["about"], 28, false, "")
		card.custom_minimum_size.y = 62
		card.pressed.connect(func(): life.request({ "a": "elect_law", "l": id }))
		box.add_child(card)
