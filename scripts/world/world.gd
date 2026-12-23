class_name World
extends Node3D
## Swiat gry: mapa, przedmioty i postaci graczy. Powstaje, gdy gospodarz zacznie gre (Net.game_started),
## i znika po wyjsciu do menu. Kazdy komputer buduje go sam, a przez siec ida tylko zmiany (Net).

const PLAYER_SCENE := preload("res://scenes/player.tscn")

var field: Field
var items: Items

var _players := {}
## Modele wczytane raz na cala gre. Bez trzymania referencji Godot moglby je zwolnic i wczytywac
## z dysku przy kazdym nowym graczu, co daje przyciecia.
static var _kept: Array[Resource] = []


func _ready() -> void:
	if _kept.is_empty():
		for path in Player.CHARACTERS:
			_kept.append(load(path))
	GameSound.preload_all()
	field = Field.new()
	field.name = "Field"
	add_child(field)
	items = Items.new()
	items.name = "Items"
	items.world = self
	add_child(items)
	Net.players_changed.connect(_sync_players)
	_sync_players()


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
		player.setup(id, info, id == Net.local_id(), Field.SPAWNS[int(info.slot) % Field.SPAWNS.size()])
		player.items = items
		_players[id] = player
		add_child(player)


func local_player() -> Player:
	return player_of(Net.local_id())


func player_of(peer: int) -> Player:
	return _players.get(peer) as Player


func players() -> Array:
	return _players.values()
