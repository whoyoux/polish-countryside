class_name DisputeMenu
extends CanvasLayer
## Zaczynanie klotni: wybor gry i stawki. Otwiera sie po zagadaniu gracza twarza w twarz, zamyka je Esc.

const SIZE := Vector2(800, 500)
const GAMES := {
	&"dice": ["Kości", "Trzy kości, wygrywa wyższa suma. Kostkę można podmienić, o ile nikt nie patrzy na ręce."],
	&"cards": ["Oczko", "Kto bliżej 21, ale nie wyżej. As to 11, król 4, dama 3, walet 2. Rękawy bywają szerokie."],
}

var life: Life
var is_open := false

var _root: Control
var _leaf: Leaf
var _title: Label
var _text: Label
var _options: VBoxContainer
var _peer := 0
var _game := &"dice"
var _stake := 1


func _ready() -> void:
	# Jak sklep: pod pauza (6), nad HUD-em.
	layer = 5
	_root = Control.new()
	UiKit.full_rect(_root)
	_root.theme = UiKit.theme()
	_root.visible = false
	add_child(_root)
	_root.add_child(UiKit.shade(0.5))
	_leaf = Leaf.centered(_root, "To moje puszki!", SIZE)
	var margin := UiKit.scroll_padding(_build(), 28)
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_leaf.body.add_child(margin)
	_leaf.add_foot(UiKit.keycap(Keybinds.label_of("pause")))
	_leaf.add_foot(UiKit.button("Odpuść", close, UiSound.Cue.BACK))
	_leaf.add_foot(UiKit.spacer())
	_leaf.add_main(UiKit.button("Pokłóć się", _propose))
	life.dispute.wanted.connect(open)
	# Z otwartym menu nie da sie zlapac zlodzieja za reke.
	life.theft.warned.connect(close)


func _build() -> Control:
	var box := UiKit.vbox(16)
	_title = UiKit.ellipsis(UiKit.head_name("", 45, UiKit.BLACK, false, 1.0))
	_title.uppercase = true
	box.add_child(_title)
	_options = UiKit.vbox(12)
	box.add_child(_options)
	_text = UiKit.wrap(UiKit.label("", 19, UiKit.TEXT))
	box.add_child(_text)
	return box


## Przed pauza, zeby Esc zamknal najpierw to okno.
func _input(event: InputEvent) -> void:
	if is_open and event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		close()


func open(peer: int) -> void:
	_peer = peer
	_title.text = tr("Kłótnia z: %s") % life.dispute.name_of(peer)
	while _stake > _most() and _stake != Dispute.STAKES[0]:
		_stake = Dispute.STAKES[Dispute.STAKES.find(_stake) - 1]
	is_open = true
	_root.visible = true
	Player.menu_open = true
	if not Player.test_control:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	UiSound.play(UiSound.Cue.OPEN)
	_refresh()
	UiKit.pop_in(_leaf)


func close() -> void:
	if not is_open:
		return
	is_open = false
	_root.visible = false
	Player.menu_open = false
	if not Player.test_control:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## Najwieksza stawka, na ktora stac obu.
func _most() -> int:
	var mine := life.local_zul()
	var theirs := life.zul_of(_peer)
	return 0 if mine == null or theirs == null else mini(mine.empties_count(), theirs.empties_count())


func _refresh() -> void:
	for child in _options.get_children():
		_options.remove_child(child)
		child.queue_free()
	_options.add_child(UiKit.segmented(GAMES.keys().map(func(game: StringName) -> Array: return [game, GAMES[game][0]]), _game,
		func(game: StringName):
			_game = game
			_refresh(), 26))
	_text.text = GAMES[_game][1]
	_options.add_child(UiKit.label("Ile puszek wykłada każdy z was?", 19, UiKit.BLACK, true))
	var most := _most()
	_options.add_child(UiKit.segmented(Dispute.STAKES.filter(func(stake: int) -> bool: return stake <= most).map(func(stake: int) -> Array: return [stake, str(stake)]), _stake,
		func(stake: int):
			_stake = stake
			_refresh(), 26))


func _propose() -> void:
	life.request({ "a": "dispute", "o": _peer, "g": _game, "n": _stake })
	close()


func _process(_delta: float) -> void:
	if not is_open:
		return
	var zul := life.local_zul()
	if zul == null or not zul.can_act() or life.is_busy(Net.local_id()) or _most() < _stake:
		close()


func _exit_tree() -> void:
	if is_open:
		Player.menu_open = false
