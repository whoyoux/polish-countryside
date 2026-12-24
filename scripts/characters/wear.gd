class_name Wear
## Ciuchy z wysypiska: co mozna zalozyc postaci gracza i co gracz juz ma. Zdobyte dodatki sa zapisane na tym
## komputerze, wiec zostaja na nastepne gry. Znalezienie i sprzedaz robi Wardrobe, a wybor WardrobePage.

const MODEL := "res://assets/models/props/wear_%s.glb"
## Miejsce na ciele: kosc, do ktorej dodatek jest przyczepiony, i czesci modelu postaci, ktore trzeba wtedy schowac.
const SLOTS := {
	&"head": { "bone": "head", "hides": "Hat*", "name": "Na głowę" },
	&"face": { "bone": "head", "hides": "Glasses*", "name": "Na twarz" },
	&"body": { "bone": "chest", "hides": "", "name": "Na siebie" },
}
## y to wysokosc spodu dodatku na stojacej postaci, w skali szkieletu.
const ITEMS := {
	&"cone": { "slot": &"head", "y": 1.93, "name": "Pachołek drogowy" },
	&"pot": { "slot": &"head", "y": 1.82, "name": "Garnek po rosole" },
	&"helmet": { "slot": &"head", "y": 1.8, "name": "Kask z budowy" },
	&"crown": { "slot": &"head", "y": 1.86, "name": "Korona z puszek" },
	&"beret": { "slot": &"head", "y": 1.84, "name": "Moherowy beret" },
	&"straw": { "slot": &"head", "y": 1.82, "name": "Słomkowy kapelusz" },
	&"nest": { "slot": &"head", "y": 1.88, "name": "Gniazdo z jajkami" },
	&"shades": { "slot": &"face", "y": 1.46, "name": "Okulary z odpustu" },
	&"patch": { "slot": &"face", "y": 1.4, "name": "Opaska na oko" },
	&"nose": { "slot": &"face", "y": 1.28, "name": "Czerwony nos" },
	&"seat": { "slot": &"body", "y": 1.02, "name": "Deska na szyję" },
	&"float": { "slot": &"body", "y": 0.52, "name": "Dmuchana kaczka" },
}
const OWNED := "wear_owned"
const WORN := "wear_on"


# --- Szafa gracza ---------------------------------------------------------------------

static func owned() -> Array[StringName]:
	return _read(OWNED)


## Co ma teraz na sobie, najwyzej jedna rzecz w kazdym miejscu.
static func worn() -> Array[StringName]:
	return clean(_read(WORN))


## Kazdy moze przyslac cokolwiek, wiec zostaja tylko znane rzeczy, po jednej na miejsce.
static func clean(ids: Array) -> Array[StringName]:
	var kept: Array[StringName] = []
	var taken := {}
	for id: Variant in ids:
		if ITEMS.has(StringName(id)) and not taken.has(ITEMS[StringName(id)]["slot"]):
			taken[ITEMS[StringName(id)]["slot"]] = true
			kept.append(StringName(id))
	return kept


static func add(id: StringName) -> void:
	var all := owned()
	if not all.has(id):
		all.append(id)
		_write(OWNED, all)


## Zaklada dodatek w miejsce poprzedniego, a zalozony zdejmuje.
static func toggle(id: StringName) -> void:
	var now := worn()
	if now.has(id):
		now.erase(id)
	elif owned().has(id):
		now = now.filter(func(other: StringName) -> bool: return ITEMS[other]["slot"] != ITEMS[id]["slot"])
		now.append(id)
	_write(WORN, now)


## Losowa rzecz, ktorej gracz jeszcze nie ma, albo &"", gdy ma juz wszystko.
static func random_new() -> StringName:
	var mine := owned()
	var left := ITEMS.keys().filter(func(id: StringName) -> bool: return not mine.has(id))
	return &"" if left.is_empty() else left.pick_random()


static func _read(key: String) -> Array[StringName]:
	var found: Array[StringName] = []
	for id in Settings.player_value(key, "").split(",", false):
		if ITEMS.has(StringName(id)):
			found.append(StringName(id))
	return found


static func _write(key: String, ids: Array) -> void:
	Settings.set_player_value(key, ",".join(PackedStringArray(ids)))


# --- Na postaci -------------------------------------------------------------------------

## Ubiera model z CharacterModel.make(). Poprzednie dodatki znikaja, a schowana czapka wraca.
static func dress(model: Node3D, ids: Array) -> void:
	var skeleton := model.get_node("Rig/Skeleton3D") as Skeleton3D
	for old: Node in skeleton.find_children("Wear_*", "BoneAttachment3D", false, false):
		skeleton.remove_child(old)
		old.queue_free()
	var filled := {}
	for id in clean(ids):
		var item: Dictionary = ITEMS[id]
		var slot: Dictionary = SLOTS[item["slot"]]
		filled[item["slot"]] = true
		var holder := BoneAttachment3D.new()
		holder.name = "Wear_%s" % id
		skeleton.add_child(holder)
		holder.bone_name = slot["bone"]
		var thing := (load(MODEL % id) as PackedScene).instantiate() as Node3D
		# Dodatek jest zrobiony na stojacej postaci, wiec odejmujemy polozenie kosci w tej pozie.
		thing.transform = skeleton.get_bone_global_rest(skeleton.find_bone(slot["bone"])).affine_inverse() * Transform3D(Basis.IDENTITY, Vector3.UP * float(item["y"]))
		holder.add_child(thing)
	for slot: StringName in SLOTS:
		if not String(SLOTS[slot]["hides"]).is_empty():
			for part: Node in model.find_children(SLOTS[slot]["hides"], "MeshInstance3D", true, false):
				(part as Node3D).visible = not filled.has(slot)
