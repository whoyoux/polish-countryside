extends "res://tests/game/test_base.gd"
## Laduje kazdy skrypt i kazda scene z projektu. Skrypt z bledem, ktorego nikt akurat nie uzywa,
## nie zepsulby innych testow, a zepsulby gre pozniej.


func _ready() -> void:
	label = "pliki"
	for path in _files("res://scripts", ".gd") + _files("res://scenes", ".tscn"):
		var resource := load(path)
		var good := resource != null
		if resource is GDScript:
			good = (resource as GDScript).can_instantiate() or (resource as GDScript).is_abstract()
		check(good, path)
	# Wszystkie typy przedmiotow, ktore stoja na mapie, da sie utworzyc.
	for entry: Array in Field.ITEMS:
		var item := Items.make(entry[0])
		check(item != null, "przedmiot %s" % entry[0])
		if item != null:
			item.free()
	finish()


func _files(folder: String, ending: String) -> PackedStringArray:
	var found := PackedStringArray()
	for file in DirAccess.get_files_at(folder):
		if file.ends_with(ending):
			found.append(folder.path_join(file))
	for sub in DirAccess.get_directories_at(folder):
		found.append_array(_files(folder.path_join(sub), ending))
	return found
