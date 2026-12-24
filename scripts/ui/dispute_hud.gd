class_name DisputeHud
extends CanvasLayer
## Klotnia o puszki: propozycja gry, a potem kartonik z koscmi albo kartami obu stron i ruchami do wyboru.
## Stoi w prawym dolnym rogu, bo na srodku widac stol i przeciwnika.

const TableGame := preload("res://scripts/dispute/table_game.gd")
const Dice := preload("res://scripts/dispute/dice.gd")
const Cards := preload("res://scripts/dispute/cards.gd")

## Szerszy zaslanialby stol na srodku ekranu.
const WIDTH := 440.0
const RIGHT := 22.0
## Nad licznikiem klatek.
const BOTTOM := 46.0
const FACE := 42.0
const CARD_HEIGHT := 64.0
## Ruch -> nazwa i co z niego bedzie.
const MOVES := {
	&"reroll": ["Rzuć od nowa", "Uczciwie, wszystkie trzy."],
	&"swap": ["Podmień kość", "Najsłabsza zmieni się w szóstkę."],
	&"watch": ["Patrz na ręce", "Kości zostają, a oszust przegrywa."],
	&"hit": ["Dobierz", "Byle nie ponad 21."],
	&"stand": ["Wystarczy", "Zostajesz z tym, co masz."],
	&"sleeve": ["Karta z rękawa", "Zamiast ostatniej. Na pewno lepsza."],
	&"accuse": ["Sprawdź rękaw", ""],
	&"accept": ["Uznaj przegraną", "Zdarza się najlepszym."],
}
const DONE := { &"reroll": "Rzut od nowa", &"swap": "Podmiana!", &"watch": "Patrzy na ręce", &"ready": "Gotowe" }

var life: Life

var _root: PanelContainer
var _box: VBoxContainer
var _clock: Label
## To, co jest teraz narysowane. Kazda wiadomosc to nowy slownik, wiec wystarczy porownac, czy to ten sam.
var _shown := {}


func _ready() -> void:
	layer = 4
	_root = UiKit.sheet(UiKit.paper(UiKit.YELLOW, [16, 12], 7))
	_root.theme = UiKit.theme()
	_root.custom_minimum_size.x = WIDTH
	_root.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_root.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_root.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_root.visible = false
	add_child(_root)
	_box = UiKit.vbox(10)
	_root.add_child(_box)
	life.dispute.asked.connect(UiSound.play.bind(UiSound.Cue.JOIN))


## Zwija kartonik do rogu, a on sam rosnie w gore i w lewo. reset_size() trzymaloby lewy gorny rog i spychalo reszte za ekran.
func _fit() -> void:
	_root.offset_left = -RIGHT
	_root.offset_right = -RIGHT
	_root.offset_top = -BOTTOM
	_root.offset_bottom = -BOTTOM


func is_shown() -> bool:
	return _root.visible


func _process(_delta: float) -> void:
	if not is_instance_valid(life):
		_root.visible = false
		return
	var dispute := life.dispute
	var game: Dictionary = dispute.games.get(dispute.table_of(Net.local_id()), {})
	var now := game if not game.is_empty() else dispute.ask
	var was_shown := _root.visible
	_root.visible = not now.is_empty() and not Player.menu_open
	if now.is_empty():
		_shown = {}
		return
	if not is_same(now, _shown):
		var same_table: bool = _shown.get("a", "") == now.a
		_shown = now
		for child in _box.get_children():
			_box.remove_child(child)
			child.queue_free()
		if game.is_empty():
			_build_ask(now)
		else:
			_build_game(now)
		_fit()
		if not was_shown or not same_table:
			UiKit.pop_in(_root)
	_clock.text = str(ceili(maxf(game.v.l if not game.is_empty() else now.left, 0.0)))


# --- Propozycja ---------------------------------------------------------------

func _build_ask(ask: Dictionary) -> void:
	var mine: bool = ask.f == Net.local_id()
	_add_header(tr("Kłótnia z: %s") % life.dispute.name_of(ask.t if mine else ask.f))
	var what := tr("%s, po %d szt. od każdego") % [tr(DisputeMenu.GAMES[ask.g][0]), ask.n]
	_box.add_child(UiKit.name_label(what, 22, UiKit.BLACK, true))
	if mine:
		_box.add_child(UiKit.wrap(UiKit.label("Propozycja padła. Czekaj na odpowiedź i nie odchodź.", 19)))
		return
	for answer: Array in [["interact", "Spójrz w twarz: gramy"], ["alt_use", "Nie ma mowy"]]:
		var row := UiKit.hbox(10)
		_box.add_child(row)
		row.add_child(_key(answer[0]))
		row.add_child(UiKit.label(answer[1], 20, UiKit.BLACK, true))


func _key(action: String) -> Control:
	var key := UiKit.keycap(Keybinds.label_of(action))
	key.custom_minimum_size.x = 52
	return key


func _add_header(title: String) -> void:
	var row := UiKit.hbox(12)
	_box.add_child(row)
	var head := UiKit.ellipsis(UiKit.head_name(title, 37, UiKit.BLACK, false, 1.0))
	head.uppercase = true
	row.add_child(head)
	_clock = UiKit.head_name("", 32, UiKit.WHITE, false, 1.0)
	_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_clock.custom_minimum_size.x = 34
	row.add_child(UiKit.badge(_clock, UiKit.BLACK, [6, 0]))


# --- Gra ----------------------------------------------------------------------

func _build_game(game: Dictionary) -> void:
	var view: Dictionary = game.v
	var me: int = game.p.find(Net.local_id())
	_add_header("%s: %s" % [tr(DisputeMenu.GAMES[game.g][0]), tr("na stole %d szt.") % (game.n * 2)])
	for side: int in [me, 1 - me]:
		_box.add_child(_side_row(game, side, side == me))
	_box.add_child(UiKit.line(UiKit.BLACK, 3))
	if view.p == TableGame.Phase.RESULT:
		_add_result(game, me)
	elif not (view.x as Array).is_empty():
		for i in view.x.size():
			_box.add_child(_move_row(view.x[i], Dispute.KEYS[i], game))
	else:
		_box.add_child(UiKit.wrap(UiKit.label(_waiting_text(game, me), 20, UiKit.BLACK, true)))


## Czyje, co lezy na stole, suma i co ta strona zrobila.
func _side_row(game: Dictionary, side: int, mine: bool) -> Control:
	var view: Dictionary = game.v
	var paper := UiKit.sheet(UiKit.paper(UiKit.WHITE, [12, 6]))
	var row := UiKit.hbox(6)
	paper.add_child(row)
	var owner_name := UiKit.ellipsis(UiKit.head_name(tr("TY") if mine else life.dispute.name_of(game.p[side]), 28, UiKit.BLACK, false, 1.0))
	var who := UiKit.vbox(0)
	who.alignment = BoxContainer.ALIGNMENT_CENTER
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	who.add_child(owner_name)
	row.add_child(who)
	var did: StringName = view.h[side]
	if DONE.has(did):
		var caught: bool = view.c == side
		var badge := UiKit.badge(UiKit.label(DONE[did], 15, UiKit.WHITE, true), UiKit.RED if caught else UiKit.BLACK, [6, 1])
		badge.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		who.add_child(badge)
	var values: Array = view.d[side]
	for value: int in values:
		if game.g == &"dice":
			# Dopoki kosci sie tocza, wynik jest tajemnica.
			row.add_child(DieFace.new(value if view.p != TableGame.Phase.DEAL else 0, FACE))
		else:
			row.add_child(CardFace.new(value, CARD_HEIGHT if values.size() < 5 else CARD_HEIGHT * 0.8))
	var sum := UiKit.head_name(_sum_text(game, side), 52, UiKit.BLACK, false, 1.0)
	sum.custom_minimum_size.x = 56
	sum.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(sum)
	return paper


func _sum_text(game: Dictionary, side: int) -> String:
	var values: Array = game.v.d[side]
	if game.g == &"dice":
		return "?" if game.v.p == TableGame.Phase.DEAL else str(Dice.points(values))
	return "?" if Cards.HIDDEN in values else str(Cards.points(values))


func _move_row(move: StringName, action: String, game: Dictionary) -> Control:
	var row := UiKit.hbox(10)
	row.add_child(_key(action))
	var texts := UiKit.vbox(0)
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(texts)
	var title := UiKit.head(MOVES[move][0], 26, UiKit.BLACK, false, 1.0)
	title.uppercase = true
	texts.add_child(title)
	var text: String = tr(MOVES[move][1])
	if move == &"accuse":
		text = tr("Oszust przegrywa. Pomyłka kosztuje %d szt.") % Dispute.apology(game.n)
	texts.add_child(UiKit.ellipsis(UiKit.name_label(text, 17)))
	return row


func _waiting_text(game: Dictionary, me: int) -> String:
	match int(game.v.p):
		TableGame.Phase.DEAL:
			return "Kości się toczą..." if game.g == &"dice" else "Rozdanie. Bez podglądania!"
		TableGame.Phase.CHOOSE:
			return "Twój ruch już padł. Teraz druga strona."
	if game.g == &"dice":
		return "Karty na stół! Znaczy, kości."
	var mine := Cards.score(game.v.d[me])
	var theirs := Cards.score(game.v.d[1 - me])
	return "Remis. Tasowanie od nowa." if mine == theirs else "Wygrywasz, chyba że ktoś zajrzy ci w rękaw."


func _add_result(game: Dictionary, me: int) -> void:
	var view: Dictionary = game.v
	var won: bool = view.w == me
	var draw: bool = view.w == TableGame.NOBODY
	var title := UiKit.head("Remis" if draw else ("Wygrana!" if won else "Przegrana"), 52, UiKit.BLACK if draw else UiKit.WHITE, true, 1.0)
	title.uppercase = true
	_box.add_child(UiKit.badge(title, UiKit.WHITE if draw else (UiKit.GREEN_DARK if won else UiKit.RED), [14, 0]))
	var reason := UiKit.wrap(UiKit.name_label(_reason(game, me), 20, UiKit.BLACK, true))
	_box.add_child(reason)
	if not draw:
		UiSound.play(UiSound.Cue.CONFIRM if won else UiSound.Cue.ERROR)


func _reason(game: Dictionary, me: int) -> String:
	var view: Dictionary = game.v
	if view.w == TableGame.NOBODY:
		return tr("Nikt nie odpuszcza. Jeszcze raz!")
	var won: bool = view.w == me
	var text := tr("Zgarniasz ze stołu puszki: %d.") % (game.n * 2 + game.e) if won else tr("Przepadły puszki: %d.") % (game.n + game.e)
	if view.o:
		return tr("Walkower.") + " " + text
	if view.c != TableGame.NOBODY:
		return (tr("Oszust złapany za rękę!") if won else tr("Wydało się oszustwo.")) + " " + text
	if view.f != TableGame.NOBODY:
		return (tr("Rękaw był czysty. Przyjmij przeprosiny.") if won else tr("Rękaw był czysty. Trzeba przeprosić.")) + " " + text
	return text
