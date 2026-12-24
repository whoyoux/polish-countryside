class_name World
extends Node3D
## Swiat gry: mapa, przedmioty i postaci graczy. Powstaje, gdy gospodarz zacznie gre (Net.game_started),
## i znika po wyjsciu do menu. Kazdy komputer buduje go sam, a przez siec ida tylko zmiany (Net).

const PLAYER_SCENE := preload("res://scenes/player.tscn")
const VILLAGE_SCENE := preload("res://scenes/village/village.tscn")

## Testy ruchu i przedmiotow dzialaja na testowej polanie (Field) zamiast we wsi.
static var use_test_field := false

var items: Items
## Tylko we wsi.
var life: Life

var _players := {}
var _spawns: Array[Vector3] = Field.SPAWNS.duplicate()
## Modele wczytane raz na cala gre. Bez trzymania referencji Godot moglby je zwolnic i wczytywac
## z dysku przy kazdym nowym graczu, co daje przyciecia.
static var _kept: Array[Resource] = []


func _ready() -> void:
	if _kept.is_empty():
		_kept.append(load(CharacterModel.ANIMATIONS))
		for id in Player.CHARACTERS:
			_kept.append(load(CharacterModel.FOLDER % id))
	GameSound.preload_all()
	var map: Node3D = Field.new() if use_test_field else VILLAGE_SCENE.instantiate()
	map.name = "Map"
	add_child(map)
	items = Items.new()
	items.name = "Items"
	items.world = self
	add_child(items)
	if not use_test_field:
		# Wies nie zna ustawien gry, zeby dalo sie ja testowac osobno.
		var sun := map.get_node("Sun") as DirectionalLight3D
		sun.add_to_group(SettingsOptions.SUN_GROUP)
		sun.shadow_enabled = SettingsOptions.sun_shadows(Settings)
		_spawns.assign(get_tree().get_nodes_in_group("player_spawn").map(func(node: Node) -> Vector3: return (node as Node3D).global_position + Vector3.UP * 0.05))
		# Przedmioty startowe sa ulozone pod polane.
		for entry in Field.ITEMS.size():
			items._remove(entry + 1)
	Net.players_changed.connect(_sync_players)
	_sync_players()
	if not use_test_field:
		life = Life.new()
		life.name = "Life"
		life.world = self
		life.village = map
		add_child(life)


## Dodaje postaci nowych graczy i usuwa tych, ktorzy wyszli.
func _sync_players() -> void:
	for id: int in _players.keys():
		if not Net.players.has(id):
			(_players[id] as Node).queue_free()
			_players.erase(id)
	for id: int in Net.players:
		if _players.has(id):
			continue
		var info: Dictionary = Net.players[id]
		var player := PLAYER_SCENE.instantiate() as Player
		player.setup(id, info, id == Net.local_id(), _spawns[int(info.slot) % _spawns.size()])
		player.items = items
		_players[id] = player
		add_child(player)


func local_player() -> Player:
	return player_of(Net.local_id())


func player_of(peer: int) -> Player:
	return _players.get(peer) as Player


func players() -> Array:
	return _players.values()
