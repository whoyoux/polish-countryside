class_name TownMenu
extends CanvasLayer
## Miasto: ekran zamiast osobnej mapy. Otwiera sie sam, gdy PKS dowiezie gracza, i zamyka, gdy rusza powrotny.
## Wyjsc wczesniej sie nie da, ale Esc otwiera pauze. Zasady sa w TownRules, a o wyniku decyduje gospodarz (BusTrip).

const TownRules := preload("res://scripts/gameplay/town_rules.gd")
const Catalog := preload("res://scripts/gameplay/catalog.gd")

const PAGE := Vector2(1168, 666)
const ART := { &"buyback": &"harnol", &"pawn": &"radiator", &"flask": &"flask", &"hotdog": &"hotdog", &"bar": &"mug", &"sing": &"hat" }
## Ponizej tylu sekund do odjazdu zegar robi sie czerwony.
const HURRY := 20.0

var life: Life
var is_open := false

var _root: Control
var _leaf: Leaf
var _speech: Label
var _departs: Label
var _cards := {}
var _money: PriceLabel
var _seen_money := -1
var _clock: Label
var _clock_box: PanelContainer
var _doing: Label
var _bar: ProgressBar
var _condition: Label
var _friends: Label


func _ready() -> void:
	# Jak sklep: pod pauza (6), nad HUD-em.
	layer = 5
	_root = Control.new()
	UiKit.full_rect(_root)
	_root.theme = UiKit.theme()
	_root.visible = false
	add_child(_root)
	_root.add_child(Skyline.new())
	_leaf = Leaf.centered(_root, "Wielkie miasto", PAGE)
	_speech = UiKit.wrap(UiKit.label("", 20, UiKit.WHITE))
	_speech.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_speech.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_leaf.header.add_child(_speech)
	var columns := UiKit.hbox(0)
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_leaf.body.add_child(columns)
	columns.add_child(_build_places())
	columns.add_child(UiKit.line(UiKit.BLACK, 2, true))
	columns.add_child(_build_side())
	_leaf.add_foot(UiKit.label("Każda sprawa zajmuje czas. Na wsi dzień też biegnie dalej.", 18, UiKit.TEXT))
	life.trip.town_said.connect(_on_said)


## Pola leza na czarnym tle, a szpary miedzy nimi robia linie.
func _build_places() -> Control:
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 2)
	grid.add_theme_constant_override("v_separation", 2)
	for what: StringName in TownRules.PLACES:
		var place: Dictionary = TownRules.PLACES[what]
		var card := PlaceCard.new(place["name"], ART[what], place["seconds"])
		card.pressed.connect(func(): life.request({ "a": "town", "k": what }))
		_cards[what] = card
		grid.add_child(card)
	var back := UiKit.sheet(UiKit.paper(UiKit.BLACK))
	back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	back.add_child(grid)
	return back


func _build_side() -> Control:
	var side := UiKit.sheet(UiKit.paper(UiKit.WHITE, [22, 16]))
	side.custom_minimum_size.x = 316
	var box := UiKit.vbox(14)
	side.add_child(box)
	var wallet := UiKit.hbox(8)
	box.add_child(wallet)
	wallet.add_child(UiKit.label("MASZ", 18, UiKit.BLACK, true))
	wallet.add_child(UiKit.spacer())
	_money = PriceLabel.new(70, UiKit.BLACK).set_money(0)
	wallet.add_child(_money)
	_clock_box = UiKit.sheet(UiKit.paper(UiKit.YELLOW, [18, 12], 5))
	box.add_child(_clock_box)
	var timer := UiKit.vbox(0)
	_clock_box.add_child(timer)
	_departs = UiKit.name_label("", 18, UiKit.BLACK, true)
	timer.add_child(_departs)
	_clock = UiKit.head_name("", 104, UiKit.BLACK, true, 0.9)
	timer.add_child(_clock)
	var now := UiKit.sheet(UiKit.paper(UiKit.BLACK, [18, 14]))
	box.add_child(now)
	var work := UiKit.vbox(10)
	now.add_child(work)
	_doing = UiKit.wrap(UiKit.head_name("", 34, UiKit.WHITE, false, 0.95))
	_doing.uppercase = true
	work.add_child(_doing)
	_bar = ProgressBar.new()
	_bar.max_value = 1.0
	_bar.show_percentage = false
	_bar.custom_minimum_size.y = 16
	_bar.add_theme_stylebox_override("background", UiKit.paper(UiKit.TEXT))
	_bar.add_theme_stylebox_override("fill", UiKit.paper(UiKit.YELLOW))
	work.add_child(_bar)
	_condition = UiKit.name_label("", 18, UiKit.BLACK, true)
	box.add_child(_condition)
	box.add_child(UiKit.spacer())
	_friends = UiKit.wrap(UiKit.name_label("", 18, UiKit.TEXT))
	box.add_child(_friends)
	return side


func _exit_tree() -> void:
	if is_open:
		Player.menu_open = false


func _process(_delta: float) -> void:
	var zul := life.local_zul()
	var here := zul != null and life.trip.stage(Net.local_id()) == BusTrip.Stage.TOWN
	if here != is_open:
		if here:
			_open(zul)
		else:
			_close()
	if not is_open:
		return
	# Zamknieta pauza oddaje sterowanie graczowi, a on dalej jest w miescie.
	if not Player.menu_open:
		_take_input()
	_show_state(zul)


func _open(zul: Object) -> void:
	is_open = true
	_root.visible = true
	_seen_money = zul.money
	_speech.text = "Dworzec PKS. Pachnie zapiekanką i wielkim światem."
	_departs.text = tr("Powrotny PKS o %s, za") % _hour_text(Bus.RUNS[zul.trip.r + 1][0])
	_take_input()
	UiSound.play(UiSound.Cue.OPEN)
	UiKit.pop_in(_leaf)


func _take_input() -> void:
	Player.menu_open = true
	if not Player.test_control:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _close() -> void:
	is_open = false
	_root.visible = false
	# Pauza otwarta nad miastem trzyma kursor dalej.
	if PauseMenu.is_open:
		return
	Player.menu_open = false
	if not Player.test_control:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


static func _hour_text(hour: float) -> String:
	return "%d:%02d" % [int(hour), roundi(fmod(hour, 1.0) * 60.0)]


func _show_state(zul: Object) -> void:
	_money.set_money(zul.money)
	if _seen_money != zul.money:
		UiKit.bump(_money)
	_seen_money = zul.money
	var left: float = maxf(life.trip.time_left(zul), 0.0)
	_clock.text = "%d:%02d" % [int(left / 60.0), int(left) % 60]
	(_clock_box.get_theme_stylebox("panel") as StyleBoxFlat).bg_color = UiKit.YELLOW if left > HURRY else UiKit.RED
	_clock.add_theme_color_override("font_color", UiKit.BLACK if left > HURRY else UiKit.WHITE)
	_departs.add_theme_color_override("font_color", UiKit.BLACK if left > HURRY else UiKit.WHITE)
	var busy: StringName = zul.trip.k
	for what: StringName in _cards:
		var pay := TownRules.offer(what, zul)
		var refusal := TownRules.refusal(what, zul, life.day, left)
		# Kto juz cos robi, temu nie trzeba szesc razy pisac, ze jedno na raz.
		(_cards[what] as PlaceCard).show_state(_about(what, zul) if refusal.is_empty() or busy != &"" else tr(refusal),
			refusal.is_empty(), busy == what, pay if pay > 0 else TownRules.cost(what, zul, life.day), pay > 0)
	_bar.visible = busy != &""
	if busy != &"":
		_doing.text = tr(TownRules.PLACES[busy]["name"])
		_bar.value = 1.0 - clampf((zul.trip.u - life.day_cycle.time) / TownRules.PLACES[busy]["seconds"], 0.0, 1.0)
	else:
		_doing.text = tr("Wolna chwila")
	_condition.text = tr("Głód %d%%, w wydechu %s‰") % [roundi(zul.hunger), ("%.2f" % zul.promile).replace(".", ",")]
	_friends.text = _who_else()


func _about(what: StringName, zul: Object) -> String:
	match what:
		&"buyback":
			return tr("Za puszki półtora raza tyle, co u Magdy.")
		&"pawn":
			return tr("Bierze złom. Nie pyta, skąd.")
		&"flask":
			return tr("Na wieczór. Do Magdy możesz nie zdążyć.")
		&"hotdog":
			return tr("Kopnij go, odda.") if zul.trip.get("j", false) else tr("Głód −45. Bywa, że połyka monety.")
		&"bar":
			return tr("Piwo z kija, +0,30‰.")
	return tr("Kapelusz na ziemię i jedziesz. Drobne same wpadną.")


## Kumple, ktorzy tez sa w miescie, i co robia.
func _who_else() -> String:
	var lines := PackedStringArray()
	for player: Player in life.world.players():
		if player.is_local or life.trip.stage(player.peer_id) != BusTrip.Stage.TOWN:
			continue
		var doing: StringName = life.zul_of(player.peer_id).trip.k
		lines.append("%s: %s" % [player.display_name, tr(TownRules.PLACES[doing]["name"]) if doing != &"" else tr("gapi się na tramwaj")])
	return "\n".join(lines) if not lines.is_empty() else tr("Nikogo znajomego. Wielki świat bywa samotny.")


func _on_said(text: String, earned: int) -> void:
	_speech.text = tr(text) + (" (+%s)" % Catalog.format_money(earned) if earned > 0 else "")
	UiKit.bump(_speech, 1.06)
	UiSound.play(UiSound.Cue.CONFIRM if earned > 0 else UiSound.Cue.TOGGLE)
