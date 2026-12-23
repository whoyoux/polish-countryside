class_name ConnectingScreen
extends Control
## Czekanie na polaczenie z gospodarzem.

var _menu: MainMenu


func _init(menu: MainMenu) -> void:
	_menu = menu


func _ready() -> void:
	var leaf := Leaf.centered(self, "Łączenie…", Vector2(560, 300))
	var margin := UiKit.scroll_padding(UiKit.wrap(UiKit.label("Już, już. Ktoś poszedł po klucze do bramy.", 22)), 27)
	leaf.body.add_child(margin)
	leaf.body.add_child(UiKit.spacer())
	var bar := Barcode.new(506, 30)
	bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	leaf.body.add_child(bar)
	leaf.body.add_child(UiKit.spacer())
	leaf.add_foot(UiKit.button("Anuluj", _menu.leave, UiSound.Cue.BACK))
	# Kod kreskowy zapelnia sie w kolko, zeby bylo widac, ze gra nie stanela.
	var tween := bar.create_tween().set_loops()
	tween.tween_property(bar, "value", 1.0, 1.6).from(0.0)
	tween.tween_interval(0.2)
