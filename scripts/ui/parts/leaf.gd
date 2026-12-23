class_name Leaf
extends PanelContainer
## Strona gazetki: bialy papier z czerwonym naglowkiem, trescia i stopka. Uzywaja jej sklep, lobby,
## ustawienia, publiczne gry i tworcy.

var header: HBoxContainer
var body: VBoxContainer
## Stopka z przyciskami. Pojawia sie dopiero, gdy cos do niej dodasz przez add_foot().
var footer: HBoxContainer

var _all: VBoxContainer


func _init(title: String, page_size: Vector2) -> void:
	add_theme_stylebox_override("panel", UiKit.paper())
	custom_minimum_size = page_size
	_all = UiKit.vbox(0)
	add_child(_all)
	var bar := UiKit.sheet(UiKit.paper(UiKit.RED, [27, 0]))
	bar.custom_minimum_size.y = 90
	_all.add_child(bar)
	header = UiKit.hbox(21)
	bar.add_child(header)
	var logo := UiKit.head(title, 67, UiKit.WHITE, true, 1.0)
	logo.uppercase = true
	header.add_child(logo)
	body = UiKit.vbox(0)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_all.add_child(body)


## Strona na srodku ekranu.
static func centered(parent: Control, title: String, page_size: Vector2) -> Leaf:
	var center := CenterContainer.new()
	UiKit.full_rect(center)
	parent.add_child(center)
	var leaf := Leaf.new(title, page_size)
	center.add_child(leaf)
	return leaf


func add_foot(control: Control) -> Control:
	if footer == null:
		_all.add_child(UiKit.line())
		var margin := MarginContainer.new()
		margin.custom_minimum_size.y = 74
		margin.add_theme_constant_override("margin_left", 19)
		_all.add_child(margin)
		footer = UiKit.hbox(14)
		margin.add_child(footer)
	if not control.size_flags_vertical & Control.SIZE_EXPAND:
		control.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	footer.add_child(control)
	return control


## Glowny przycisk strony: czerwony blok w prawym rogu stopki.
func add_main(b: Button) -> Button:
	UiKit.primary(b)
	(b as LeafButton).set_block()
	add_foot(b)
	return b
