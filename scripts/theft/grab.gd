extends RefCounted
## Cudza reka w reklamowce. Znacznik jedzie raz przez pasek, a okradany musi kliknac, gdy jest na zielonym.
## Klikniecie za wczesnie, za pozno albo wcale oznacza strate puszek. Nie zna scen ani sieci.

## WAITING: jeszcze nic sie nie rozstrzygnelo.
enum Result { WAITING, EARLY, SAVED, LATE }

## Szerokosc zielonego pola, a potem gdzie moze wypasc jego srodek. Pasek ma dlugosc 1.
const ZONE := 0.2
const FIRST_ZONE := 0.5
const LAST_ZONE := 0.85
const SECONDS := 2.4
## Klikniecia tuz po ostrzezeniu sie nie licza, bo dotyczyly jeszcze czegos innego.
const GRACE := 0.3
## O tyle szybciej jedzie znacznik zupelnie pijanemu.
const DRUNK_SPEED := 0.5

var zone := FIRST_ZONE
var marker := 0.0
var result := Result.WAITING

var _speed := 1.0 / SECONDS
var _time := 0.0


## `sway` (0-1) to upojenie okradanego.
func _init(zone_middle: float, sway := 0.0) -> void:
	zone = zone_middle
	_speed *= 1.0 + DRUNK_SPEED * sway


static func random_zone() -> float:
	return randf_range(FIRST_ZONE, LAST_ZONE)


## Wynik klikniecia, gdy znacznik byl w miejscu `at`. Tym samym wzorem liczy go gospodarz.
static func judge(at: float, zone_middle: float) -> Result:
	if at < zone_middle - ZONE / 2.0:
		return Result.EARLY
	return Result.SAVED if at <= zone_middle + ZONE / 2.0 else Result.LATE


func tick(delta: float) -> void:
	if result != Result.WAITING:
		return
	_time += delta
	marker = minf(marker + delta * _speed, 1.0)
	if marker >= 1.0:
		result = Result.LATE


func press() -> void:
	if result == Result.WAITING and _time >= GRACE:
		result = judge(marker, zone)
