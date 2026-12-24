class_name CardFace
extends PanelContainer
## Karta do gry: figura i kolor, a zakryta (-1) czerwona z zoltym srodkiem.


func _init(card: int, height := 74.0) -> void:
	var hidden := card < 0
	add_theme_stylebox_override("panel", UiKit.paper(UiKit.RED if hidden else UiKit.WHITE, [2, 4], 4))
	custom_minimum_size = Vector2(height * 0.7, height)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if hidden:
		var middle := ColorRect.new()
		middle.color = UiKit.YELLOW
		middle.custom_minimum_size = Vector2(height * 0.26, height * 0.4)
		middle.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		middle.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(middle)
		return
	var box := UiKit.vbox(0)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(box)
	var rank := UiKit.head_name(CardArt.rank_of(card), roundi(height * 0.5), CardArt.color_of(card))
	rank.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(rank)
	var suit := TextureRect.new()
	suit.texture = CardArt.texture(card, height * 0.3)
	suit.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	suit.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(suit)
