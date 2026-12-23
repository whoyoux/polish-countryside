class_name OfferBox
extends Button
## Ramka z oferta obok towaru: podpis, wielki napis, zdanie i cena (skup puszek, flaszka na wieczor).

var _title: Label
var _about: Label
var _price: PriceLabel
var _face: Color


func _init(caption: String, face: Color, ink: Color, accent: Color) -> void:
	_face = face
	custom_minimum_size.y = 128
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var border := UiKit.RED if state.contains("hover") or state == "pressed" else UiKit.BLACK
		add_theme_stylebox_override(state, UiKit.paper(face, 0, 5, border))
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	UiKit.feel(self, UiSound.Cue.CONFIRM)
	var margin := UiKit.scroll_padding(UiKit.vbox(6), 16)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiKit.full_rect(margin)
	add_child(margin)
	var box := margin.get_child(0) as VBoxContainer
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	var small := UiKit.label(caption, 15, ink if accent == UiKit.RED else accent, true)
	small.uppercase = true
	box.add_child(small)
	var row := UiKit.hbox(8)
	box.add_child(row)
	_title = UiKit.head_name("", 52, ink, accent != UiKit.RED)
	_title.uppercase = true
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_title)
	_price = PriceLabel.new(62, accent).set_money(0)
	row.add_child(_price)
	_about = UiKit.wrap(UiKit.name_label("", 17, ink))
	box.add_child(_about)


func show_offer(title: String, about: String, price: int, on: bool) -> void:
	_title.text = title
	_about.text = about
	_price.set_money(price)
	_price.visible = on
	disabled = not on
