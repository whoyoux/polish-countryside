class_name PartsGallery
extends Control
## Wzornik: wszystkie czesci interfejsu naraz, do obejrzenia na jednym zrzucie (--menu-screen=parts).


func _ready() -> void:
	UiKit.full_rect(self)
	theme = UiKit.theme()
	var back := ColorRect.new()
	back.color = Color("7f9a63")
	UiKit.full_rect(back)
	add_child(back)
	var column := UiKit.vbox(14)
	column.position = Vector2(30, 24)
	add_child(column)

	var prices := UiKit.hbox(20)
	column.add_child(prices)
	for entry: Array in [[0, 110], [1240, 83], [99999, 72], [350, 46]]:
		var box := UiKit.sheet(UiKit.paper(UiKit.WHITE, 12))
		box.add_child(PriceLabel.new(entry[1]).set_money(entry[0]))
		prices.add_child(box)
	var promile := UiKit.sheet(UiKit.paper(UiKit.YELLOW, 12))
	promile.add_child(PriceLabel.new(110, UiKit.BLACK).set_promile(1.6))
	prices.add_child(promile)

	var buttons := UiKit.hbox(12)
	column.add_child(buttons)
	var off := UiKit.button("Nieczynne", func(): pass)
	off.disabled = true
	for b: Button in [UiKit.button("Publiczne gry", func(): pass), UiKit.primary(UiKit.button("Stwórz grę", func(): pass)), off,
			UiKit.button("Zaproś", func(): pass, UiSound.Cue.PRESS, 22)]:
		buttons.add_child(b)
	buttons.add_child(UiKit.keycap("E"))
	buttons.add_child(UiKit.keycap("Tab"))
	buttons.add_child(UiKit.keycap("Enter", 19, true))
	buttons.add_child(UiKit.avatar_rect(null, 60, "Zenek"))

	var inputs := UiKit.hbox(12)
	column.add_child(inputs)
	inputs.add_child(UiKit.segmented([[0, "Niska"], [1, "Średnia"], [2, "Wysoka"]], 1, func(_v): pass))
	var slider := HSlider.new()
	slider.custom_minimum_size.x = 260
	slider.value = 70
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	inputs.add_child(slider)
	var option := OptionButton.new()
	option.add_item("Bez zmian")
	option.custom_minimum_size.x = 200
	inputs.add_child(option)
	var edit := LineEdit.new()
	edit.placeholder_text = "Szukaj po nicku…"
	edit.custom_minimum_size.x = 220
	inputs.add_child(edit)
	var code := Barcode.new()
	code.value = 0.4
	inputs.add_child(code)

	var goods := UiKit.sheet(UiKit.paper(UiKit.WHITE, 14))
	column.add_child(goods)
	var row := UiKit.hbox(16)
	goods.add_child(row)
	for id: StringName in ProductArt.CANS.keys() + ProductArt.OTHERS.keys():
		row.add_child(ProductArt.image(id, 100))
		row.add_child(ProductArt.image(id, 28))

	var last := UiKit.hbox(20)
	column.add_child(last)
	var coupon := Coupon.new()
	coupon.custom_minimum_size = Vector2(300, 120)
	coupon.add_child(UiKit.head("Złap kurę Grażynę", 37))
	last.add_child(coupon)
	var burst := Burst.new(200)
	burst.position = Vector2(1040, 470)
	burst.rotation_degrees = 11
	add_child(burst)
