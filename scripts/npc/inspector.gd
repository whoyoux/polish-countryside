class_name Inspector
extends LifeModule
## Inspektor z gminy: w dniu kontroli obchodzi wies w druga strone niz dzielnicowy. Mandatow nie daje, ale gdy
## zobaczy picie na widoku, zygzaki albo kradziony zlom, wola dzielnicowego i pokazuje mu winnego.
## Wiadomosc: "inspector" (czy wlasnie wola "s"). Liczy wszystko gospodarz.

const OfficerRules := preload("res://scripts/npc/officer_rules.gd")
const START := Vector3(-34, 0, 1)
const SPEED := 1.6
const PAUSE_SECONDS := 3.0
const SHOUT_SECONDS := 3.0
## Tyle potem wypelnia formularz i nikogo nie zglasza.
const PAPERWORK_SECONDS := 15.0

var _npc: Npc
var _mark: Label3D
# Reszta tylko u gospodarza.
var _walker: Walker
var _stop := 0
var _left := 0.0
var _paperwork := 0.0
var _shouting := false
## Gracz -> 0-1, jak dobrze juz widac, co robi.
var _notice := {}


func npc_body() -> Npc:
	return _npc


## Kolizje, ktorych nie widzi siatka drog.
func body_rids() -> Array[RID]:
	var none: Array[RID] = []
	return none if _npc == null else _npc.body_rids()


# --- Gospodarz ----------------------------------------------------------------

func host_tick(delta: float) -> void:
	if _npc == null:
		return
	if _walker == null:
		_walker = Walker.new(life.nav, _npc.position)
		_stop = Officer.ROUTE.find(START)
	_left -= delta
	_paperwork -= delta
	if _shouting:
		if _left <= 0.0:
			life.broadcast(_message(false))
		return
	if _paperwork <= 0.0:
		_watch(delta)
	if _left > 0.0:
		return
	_walker.go_to(Officer.ROUTE[_stop])
	_walker.step(delta, SPEED)
	if not _walker.is_moving():
		_stop = posmod(_stop - 1, Officer.ROUTE.size())
		_left = PAUSE_SECONDS


func _watch(delta: float) -> void:
	for player: Player in life.world.players():
		var peer := player.peer_id
		if life.zul_of(peer) == null:
			continue
		var notice: float = _notice.get(peer, 0.0)
		if life.officer.offends(peer) and life.officer.sees_from(_npc, _walker, player, false):
			notice += delta / OfficerRules.notice_seconds(_walker.position.distance_to(player.global_position))
		else:
			notice -= delta / OfficerRules.NOTICE_FAR
		_notice[peer] = maxf(notice, 0.0)
		if notice >= 1.0:
			_report(player)
			return


func _report(player: Player) -> void:
	_notice.clear()
	if not life.officer.report(player.peer_id):
		return
	_walker.stop()
	_walker.face(player.global_position)
	_left = SHOUT_SECONDS
	_paperwork = PAPERWORK_SECONDS
	life.broadcast(_message(true))
	life.tell(player.peer_id, { "a": "line", "w": _npc.display_name, "t": _npc.say("report") })


func movers() -> Dictionary:
	return { "inspector": [_walker.position, _walker.yaw] } if _walker != null else {}


func _message(shouting: bool) -> Dictionary:
	return { "a": "inspector", "s": shouting }


# --- U wszystkich -------------------------------------------------------------

func sync_messages() -> Array[Dictionary]:
	return [_message(_shouting)]


func apply(message: Dictionary) -> void:
	match String(message.a):
		"event":
			_set_present(message.e == DayEvents.DayEvent.INSPECTION)
		"inspector":
			_shouting = message.s
			if _mark != null:
				_mark.visible = _shouting


func _set_present(present: bool) -> void:
	if present == (_npc != null):
		return
	if not present:
		_npc.queue_free()
		_npc = null
		_mark = null
		_walker = null
		_shouting = false
		_notice.clear()
		return
	_npc = Npc.create(&"inspector")
	_npc.position = START
	life.village.add_child(_npc)
	_mark = Label3D.new()
	_mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_mark.text = "!"
	_mark.font_size = 160
	_mark.pixel_size = 0.004
	_mark.outline_size = 36
	_mark.modulate = Color("ff9a1f")
	_mark.position.y = 2.75
	_mark.visible = false
	_npc.add_child(_mark)


func move(key: String, pos: Vector3, yaw: float) -> void:
	if key == "inspector" and _npc != null:
		_npc.move_to(pos, yaw)
