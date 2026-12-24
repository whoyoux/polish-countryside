extends Node3D
## Stol do klotni o puszki: skrzynka po piwie, kosci albo karty i stawka na ziemi obok. Widza go wszyscy.
## Strona 0 siedzi od -Z, strona 1 od +Z.

const TableGame := preload("res://scripts/dispute/table_game.gd")
const Dice := preload("res://scripts/dispute/dice.gd")
const Cards := preload("res://scripts/dispute/cards.gd")
const EmptiesModel := preload("res://scripts/gameplay/empties_model.gd")
const B := preload("res://scripts/village/builder.gd")

const TOP := 0.335
const DIE := 0.09
const DIE_GAP := 0.2
const ROW := 0.2
const THROW_SECONDS := 0.9
const CARD := Vector2(0.13, 0.185)
const CARD_SECONDS := 0.3
## Oczka -> obrot kosci, przy ktorym sa u gory.
const FACES := {
	1: Vector3.ZERO, 6: Vector3(PI, 0, 0), 2: Vector3(-PI / 2.0, 0, 0), 5: Vector3(PI / 2.0, 0, 0),
	3: Vector3(0, 0, PI / 2.0), 4: Vector3(0, 0, -PI / 2.0),
}

var _game: StringName
var _names: Array = []
var _shown_phase := -1
var _label: Label3D
## Strona -> lista kosci: { node, value, from, to, turn, axis, spin, time, seconds }.
var _dice := [[], []]
## Strona -> pokazane karty.
var _cards := [[], []]
var _card_nodes := [[], []]


## `mine`: gra lokalny gracz, wiec wynik ma na ekranie i napis nad stolem tylko by zaslanial.
func set_up(game: StringName, stake: Array, names: Array, mine: bool) -> void:
	_game = game
	_names = names
	B.model(self, "props/dice_table", Vector3.ZERO)
	for i in stake.size():
		var can := EmptiesModel.make(stake[i], i)
		can.position = Vector3(0.62 + (i % 2) * 0.27, 0, -0.45 + i * 0.1)
		add_child(can)
	_label = Label3D.new()
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_label.font = UiKit.head_font(72)
	_label.font_size = 72
	_label.pixel_size = 0.0028
	_label.outline_size = 20
	_label.outline_modulate = UiKit.BLACK
	_label.modulate = UiKit.YELLOW
	# Nad glowami i na wierzchu, bo gracze stoja tuz przy stole i zaslaniali wynik.
	_label.position.y = 2.0
	_label.no_depth_test = true
	_label.visible = not mine
	add_child(_label)
	if game == &"dice":
		for side in 2:
			for i in Dice.DICE:
				var node := Node3D.new()
				add_child(node)
				# Model stoi na ziemi, a kosc ma sie krecic wokol srodka.
				B.model(node, "props/die", Vector3.DOWN * DIE / 2.0)
				_dice[side].append({ "node": node, "value": 0, "time": 1.0, "seconds": 1.0 })


func show_view(view: Dictionary) -> void:
	var phase: int = view.p
	for side in 2:
		if _game == &"dice":
			_show_dice(side, view, phase)
		else:
			_show_cards(side, view.d[side])
	_label.text = _text(view, phase)
	_shown_phase = phase


func _text(view: Dictionary, phase: int) -> String:
	if phase == TableGame.Phase.DEAL or (_game == &"cards" and phase == TableGame.Phase.CHOOSE):
		return "%s : %s" % _names
	var rules: GDScript = Dice if _game == &"dice" else Cards
	var text := "%s %d : %d %s" % [_names[0], rules.points(view.d[0]), rules.points(view.d[1]), _names[1]]
	if view.c != TableGame.NOBODY:
		text += "\n" + tr("Oszustwo! Winowajca: %s") % _names[view.c]
	elif view.f != TableGame.NOBODY:
		text += "\n" + tr("Fałszywe oskarżenie!")
	elif phase == TableGame.Phase.RESULT:
		text += "\n" + (tr("Remis! Jeszcze raz.") if view.w == TableGame.NOBODY else tr("Puszki zgarnia: %s") % _names[view.w])
	return text


# --- Kosci --------------------------------------------------------------------

func _show_dice(side: int, view: Dictionary, phase: int) -> void:
	var fresh := phase != _shown_phase
	for i in Dice.DICE:
		var die: Dictionary = _dice[side][i]
		var value: int = view.d[side][i]
		var rolled: bool = fresh and (phase == TableGame.Phase.DEAL or (phase == TableGame.Phase.REVEAL and view.h[side] == Dice.REROLL))
		if rolled or die.value == 0:
			_throw(die, side, i, value)
		elif value != die.value:
			# Podmieniona kosc tylko podskakuje.
			_move_die(die, value, die.to, die.to, 0.35, 4.0)


func _throw(die: Dictionary, side: int, i: int, value: int) -> void:
	var toward := -1.0 if side == 0 else 1.0
	# Od lewej do prawej z miejsca wlasciciela, tak jak na jego ekranie.
	var to := Vector3((i - 1) * DIE_GAP * toward + randf_range(-0.03, 0.03), TOP + DIE / 2.0, toward * ROW + randf_range(-0.05, 0.05))
	_move_die(die, value, Vector3(randf_range(-0.1, 0.1), TOP + 0.55, toward * 0.65), to, THROW_SECONDS + i * 0.12, randf_range(14.0, 20.0))


func _move_die(die: Dictionary, value: int, from: Vector3, to: Vector3, seconds: float, spin: float) -> void:
	die.merge({ "value": value, "from": from, "to": to, "time": 0.0, "seconds": seconds, "spin": spin, "landed": false,
		"turn": Basis(Vector3.UP, randf_range(-0.5, 0.5)) * Basis.from_euler(FACES[value]),
		"axis": Vector3(randf_range(-1, 1), randf_range(-0.4, 0.4), randf_range(-1, 1)).normalized() }, true)


func _process(delta: float) -> void:
	for side: Array in _dice:
		for die: Dictionary in side:
			if die.time < 1.0:
				_step_die(die, delta)


func _step_die(die: Dictionary, delta: float) -> void:
	die.time = minf(die.time + delta / die.seconds, 1.0)
	var t: float = die.time
	var at := (die.from as Vector3).lerp(die.to, 1.0 - pow(1.0 - t, 2.0))
	# Spada, odbija sie dwa razy i staje.
	at.y = lerpf(die.from.y, die.to.y, minf(t * 2.2, 1.0) ** 2) if t < 0.455 else die.to.y + absf(sin((t - 0.455) / 0.545 * TAU)) * 0.13 * (1.0 - t)
	if die.from == die.to:
		at.y += sin(t * PI) * 0.12
	if t >= 0.455 and not die.landed:
		die.landed = true
		GameSound.play(GameSound.Kind.ITEM_BUMP, self, to_global(at), 0.0, randf_range(1.7, 2.1))
	(die.node as Node3D).transform = Transform3D(Basis(die.axis, pow(1.0 - t, 2.0) * die.spin) * (die.turn as Basis), at)


# --- Karty --------------------------------------------------------------------

func _show_cards(side: int, cards: Array) -> void:
	if cards == _cards[side]:
		return
	var before: Array = _cards[side]
	_cards[side] = cards.duplicate()
	for node: Node in _card_nodes[side]:
		node.queue_free()
	_card_nodes[side].clear()
	var toward := -1.0 if side == 0 else 1.0
	var gap := minf(CARD.x + 0.015, 0.75 / cards.size())
	for i in cards.size():
		var node := _make_card(cards[i])
		add_child(node)
		_card_nodes[side].append(node)
		# Z perspektywy wlasciciela od lewej do prawej, kazda nastepna odrobine wyzej.
		var to := Vector3((i - (cards.size() - 1) / 2.0) * gap * toward, TOP + 0.004 + i * 0.002, toward * ROW)
		var turn := (PI if side == 0 else 0.0) + (i * 2.3 - floorf(i * 2.3) - 0.5) * 0.12
		node.rotation.y = turn
		if i < before.size() and before[i] == cards[i]:
			node.position = to
			continue
		node.position = to + Vector3(0, 0.25, toward * (0.45 if i >= before.size() else 0.0))
		var tween := node.create_tween()
		tween.tween_property(node, "position", to, CARD_SECONDS).set_delay(i * 0.08 if before.is_empty() else 0.0).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	GameSound.play(GameSound.Kind.ITEM_PICK, self, global_position + Vector3.UP * TOP, -4.0, 1.8)


static func _make_card(card: int) -> Node3D:
	var root := Node3D.new()
	B.box(root, Vector3(CARD.x, 0.002, CARD.y), Vector3.ZERO, UiKit.WHITE, false)
	if card == Cards.HIDDEN:
		B.box(root, Vector3(CARD.x - 0.016, 0.001, CARD.y - 0.016), Vector3.UP * 0.002, UiKit.RED, false)
		B.box(root, Vector3(CARD.x * 0.45, 0.001, CARD.y * 0.45), Vector3.UP * 0.003, UiKit.YELLOW, false)
		return root
	var rank := Label3D.new()
	rank.text = CardArt.rank_of(card)
	rank.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	rank.font = UiKit.head_font(96)
	rank.font_size = 96
	rank.pixel_size = 0.0009
	rank.outline_size = 0
	rank.modulate = CardArt.color_of(card)
	rank.rotation.x = -PI / 2.0
	rank.position = Vector3(0, 0.004, -0.04)
	root.add_child(rank)
	var suit := Sprite3D.new()
	suit.texture = CardArt.world_texture(card)
	suit.pixel_size = 0.0007
	suit.rotation.x = -PI / 2.0
	suit.position = Vector3(0, 0.004, 0.045)
	root.add_child(suit)
	return root
