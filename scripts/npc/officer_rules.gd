extends RefCounted
## Zasady dzielnicowego: co mu przeszkadza, jak daleko widzi i co go zaslania. Bez scen i sieci.

const ZulState := preload("res://scripts/gameplay/zul_state.gd")

## Od tylu promili widac z daleka, ze ktos jest zbyt pijany.
const TOO_DRUNK := 2.5
## Tyle sekund po wypiciu widac jeszcze, co gracz mial w rece.
const DRINKING_SECONDS := 4.0

## Kat w bok od kierunku wzroku. W poscigu rozglada sie szerzej i widzi dalej.
const VIEW_ANGLE := deg_to_rad(60.0)
const ALERT_ANGLE := deg_to_rad(110.0)
const VIEW_DISTANCE := 16.0
const ALERT_DISTANCE := 24.0
const CROUCH_SIGHT := 0.5
## Kto siedzi w krzakach, tego widac dopiero z bliska.
const FIND_DISTANCE := 2.0

## Po tylu sekundach patrzenia z bliska i z daleka uznaje, ze trzeba dzialac.
const NOTICE_NEAR := 0.5
const NOTICE_FAR := 2.0


static func offends(zul: ZulState, drinking: bool) -> bool:
	return zul.can_act() and (drinking or zul.promile >= TOO_DRUNK or not zul.stolen_scrap.is_empty())


## Czy glowa gracza jest w zasiegu i kacie wzroku. yaw jak u postaci: 0 to +Z. `sight` skraca zasieg, np. w ulewie.
static func in_view(eye: Vector3, yaw: float, head: Vector3, crouch: float, alert: bool, sight := 1.0) -> bool:
	var to := Vector3(head.x - eye.x, 0.0, head.z - eye.z)
	var reach := (ALERT_DISTANCE if alert else VIEW_DISTANCE) * lerpf(1.0, CROUCH_SIGHT, crouch) * sight
	if to.length() > reach:
		return false
	return to.length() < 0.1 or Vector3.BACK.rotated(Vector3.UP, yaw).angle_to(to) <= (ALERT_ANGLE if alert else VIEW_ANGLE)


## Krzaki, zboze i wnetrze sklepu to pudelka. Zaslaniaja, gdy wzrok przez nie przechodzi, wiec stojacy
## wystaje ponad zboze, a kucajacy znika.
static func is_covered(covers: Array[AABB], eye: Vector3, head: Vector3) -> bool:
	if Vector2(head.x - eye.x, head.z - eye.z).length() <= FIND_DISTANCE:
		return false
	return covers.any(func(cover: AABB) -> bool: return cover.has_point(head) or cover.intersects_segment(eye, head) != null)


static func notice_seconds(distance: float) -> float:
	return lerpf(NOTICE_NEAR, NOTICE_FAR, clampf(distance / VIEW_DISTANCE, 0.0, 1.0))
