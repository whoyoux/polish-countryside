class_name LifeModule
extends Node3D
## Czesc rozgrywki podlaczona do Life: dzien, zlom, Mietek. Life pyta kazda o rzeczy do uzycia
## i przekazuje jej wiadomosci, wiec nowa czesc to nowy plik i wpis w Life.MODULES.

const ZulState := preload("res://scripts/gameplay/zul_state.gd")
const Catalog := preload("res://scripts/gameplay/catalog.gd")
const DayRules := preload("res://scripts/gameplay/day_rules.gd")
const Npc := preload("res://scripts/npc/npc.gd")
const Walker := preload("res://scripts/npc/walker.gd")

## Ustawiane przed dodaniem do drzewa.
var life: Life


## Rzeczy, ktorych lokalny gracz moze uzyc klawiszem E: { type, point, reach, size, ... }.
func candidates() -> Array[Dictionary]:
	return []


func hint_for(_target: Dictionary) -> String:
	return ""


func use_target(_target: Dictionary) -> void:
	pass


## Gracz jest zajety czyms, przy czym stoi w miejscu i nie uzywa rzeczy dookola, np. pojedynkiem.
func is_busy(_peer: int) -> bool:
	return false


## U gospodarza, co krok fizyki.
func host_tick(_delta: float) -> void:
	pass


## U gospodarza: prosba gracza. true, gdy ta czesc ja obsluzyla.
func handle(_peer: int, _player: Player, _zul: ZulState, _message: Dictionary) -> bool:
	return false


## U wszystkich: wynik od gospodarza.
func apply(_message: Dictionary) -> void:
	pass


## Stan dla gracza, ktory wchodzi do gry: wiadomosci dla apply().
func sync_messages() -> Array[Dictionary]:
	return []


## U gospodarza: co z tej czesci ma przetrwac wyjscie z gry (SaveGame). Kto wysyla caly swoj stan jedna
## wiadomoscia, moze zwrocic wlasnie ja.
func saved() -> Dictionary:
	return {}


## U gospodarza, zanim gra ruszy: to, co zwrocilo saved().
func restore(data: Dictionary) -> void:
	apply(data)


## U gospodarza: polozenia chodzacych postaci, klucz -> [pozycja, obrot].
func movers() -> Dictionary:
	return {}


## U wszystkich: nowe polozenie postaci z movers().
func move(_key: String, _pos: Vector3, _yaw: float) -> void:
	pass
