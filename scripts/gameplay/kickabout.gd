class_name Kickabout
extends LifeModule
## Mecz graczy na boisku LZS. Zaczyna sie od kopniecia pilki, ktora czeka na srodku, i konczy, gdy ktos strzeli piec goli
## albo nikt juz nie gra. Gdy graczy brakuje, na bramkach staja mieszkancy. W czasie meczu Orla boisko jest zajete.
## Pilka to zwykly przedmiot (Ball), a gola liczy gospodarz z jej drogi przez linie.
## Wiadomosci: stan "game" (czy gra "x", wynik "s", czy sa bramkarze "k"), "goal" (kto "n", wynik "s") i "game_over" (wynik "s").

const East := preload("res://scripts/village/places_east.gd")

const GOALS_TO_WIN := 5
const IDLE_SECONDS := 45.0
const GOAL_HALF := 2.1
const BAR := 2.1
## Po golu pilka chwile lezy w siatce, zanim wroci na srodek.
const RESET_SECONDS := 2.0
## Od tylu graczy na boisku bramkarze sa juz niepotrzebni.
const FULL_TEAM := 3
const KEEPER_SPEED := 2.3
const KEEPER_REACH := 0.75
const KEEPER_LINE := 0.7
const SAVE_PUSH := 7.0
const KEEPERS: Array[StringName] = [&"footballer", &"footballer_guest"]
const SAVES: Array[String] = ["Mam! Znaczy, piłkę mam.", "Nie dziś, kolego!", "Obronione. Browar się należy."]

var on := false
## Gole do lewej (zachodniej) i prawej bramki.
var score: Array[int] = [0, 0]
var keepers_on := false

var _left := 0.0
var _ball: Item
var _last := Vector3.INF
var _last_kick := 0
var _reset_in := 0.0
var _save_in := 0.0
var _keepers: Array[Npc] = []
## Polozenie bramkarzy na linii, u gospodarza.
var _keeper_z: Array[float] = [0.0, 0.0]


static func center() -> Vector3:
	var middle := East.PITCH.get_center()
	return Vector3(middle.x, Ball.RADIUS + 0.02, middle.y)


## Ktora bramka padla miedzy tymi dwoma miejscami pilki: 0 lewa, 1 prawa, -1 zadna.
static func goal_between(from: Vector3, to: Vector3) -> int:
	var middle := center()
	for side in 2:
		var line := East.PITCH.position.x if side == 0 else East.PITCH.end.x
		var out := -1.0 if side == 0 else 1.0
		var before := (from.x - line) * out
		var after := (to.x - line) * out
		if before > 0.0 or after <= 0.0:
			continue
		var at := from.lerp(to, -before / maxf(after - before, 0.001))
		if absf(at.z - middle.z) < GOAL_HALF and at.y < BAR:
			return side
	return -1


func is_on() -> bool:
	return on and not life.match_day.on


func score_text() -> String:
	return tr("DZIKA LIGA %d : %d") % score


# --- Gospodarz -----------------------------------------------------------------------

## Slapstick: ten gracz wlasnie kopnal ten przedmiot.
func touched(item: Item, peer: int) -> void:
	if not item is Ball:
		return
	if life.match_day.on or not East.PITCH.grow(1.5).has_point(Vector2(item.global_position.x, item.global_position.z)):
		return
	_ball = item
	_last_kick = peer
	_left = IDLE_SECONDS
	if not on:
		score = [0, 0]
		_last = item.global_position
		_send(true)


func _players_here() -> int:
	return life.world.players().filter(func(player: Player) -> bool:
		return East.PITCH.grow(4.0).has_point(Vector2(player.global_position.x, player.global_position.z))).size()


func host_tick(delta: float) -> void:
	if not is_instance_valid(_ball):
		_ball = life.world.items.host_spawn("ball", Transform3D(Basis.IDENTITY, center()))
	if not on:
		return
	_left -= delta
	if _left <= 0.0 or life.match_day.on:
		_finish()
		return
	if keepers_on != (_players_here() < FULL_TEAM):
		_send(true)
	if _reset_in > 0.0:
		_reset_in -= delta
		if _reset_in <= 0.0:
			_bring_back()
		return
	if _ball.is_held():
		# Z pilka pod pacha gola nie ma.
		_last = Vector3.INF
		return
	var now := _ball.global_position
	if keepers_on:
		_keep(delta, now)
	var side := goal_between(_last, now) if _last != Vector3.INF else -1
	_last = now
	if side >= 0:
		_goal(side)


func _keep(delta: float, ball: Vector3) -> void:
	_save_in -= delta
	var middle := center()
	for side in 2:
		var line := (East.PITCH.position.x + KEEPER_LINE) if side == 0 else (East.PITCH.end.x - KEEPER_LINE)
		_keeper_z[side] = move_toward(_keeper_z[side], clampf(ball.z - middle.z, -1.6, 1.6), KEEPER_SPEED * delta)
		var gap := Vector2(ball.x - line, ball.z - middle.z - _keeper_z[side])
		if _save_in <= 0.0 and gap.length() < KEEPER_REACH and ball.y < 1.9:
			_save_in = 1.0
			var back := 1.0 if side == 0 else -1.0
			life.world.items.host_push(_ball, Vector3(back * SAVE_PUSH, 2.5, randf_range(-3.0, 3.0)))
			_last = Vector3.INF
			life.broadcast({ "a": "goal_saved", "k": side, "t": SAVES.pick_random() })


func _goal(side: int) -> void:
	score[side] += 1
	_reset_in = RESET_SECONDS
	_left = IDLE_SECONDS
	life.broadcast({ "a": "goal", "n": String(Net.players.get(_last_kick, {}).get("name", "?")), "s": score.duplicate() })
	if score[side] >= GOALS_TO_WIN:
		_finish()


func _finish() -> void:
	life.broadcast({ "a": "game_over", "s": score.duplicate() })
	_send(false)
	_bring_back()


func _bring_back() -> void:
	_reset_in = 0.0
	_last = Vector3.INF
	if is_instance_valid(_ball) and not _ball.is_held():
		life.world.items.host_place(_ball, center())


func _send(playing: bool) -> void:
	life.broadcast({ "a": "game", "x": playing, "s": score.duplicate(), "k": playing and _players_here() < FULL_TEAM })


func movers() -> Dictionary:
	if not keepers_on:
		return {}
	var found := {}
	for side in 2:
		var x := (East.PITCH.position.x + KEEPER_LINE) if side == 0 else (East.PITCH.end.x - KEEPER_LINE)
		found["keeper_%d" % side] = [Vector3(x, 0, center().z + _keeper_z[side]), PI / 2.0 if side == 0 else -PI / 2.0]
	return found


# --- U wszystkich --------------------------------------------------------------------

func move(key: String, pos: Vector3, yaw: float) -> void:
	if key.begins_with("keeper_") and not _keepers.is_empty():
		_keepers[int(key.trim_prefix("keeper_"))].move_to(pos, yaw)


func sync_messages() -> Array[Dictionary]:
	return [{ "a": "game", "x": on, "s": score.duplicate(), "k": keepers_on }]


func apply(message: Dictionary) -> void:
	match String(message.a):
		"game":
			if bool(message.x) and not on:
				_whistle()
				if _is_close():
					life.subtitle.emit("", tr("Gramy! Kto pierwszy wbije %d goli, ten rządzi na osiedlu, którego nie ma.") % GOALS_TO_WIN)
			on = bool(message.x)
			score.assign((message.s as Array).duplicate())
			_show_keepers(bool(message.k))
		"goal":
			score.assign((message.s as Array).duplicate())
			_whistle()
			for side in 2:
				Effects.burst(Effects.Kind.STARS, self, Vector3(East.PITCH.position.x if side == 0 else East.PITCH.end.x, 1.6, center().z))
			GameSound.play(GameSound.Kind.CLAP, self, center(), 4.0)
			if _is_close():
				life.subtitle.emit("", tr("GOOOL! Strzelił: %s. Jest %d : %d.") % [String(message.n), score[0], score[1]])
		"goal_saved":
			if _is_close() and not _keepers.is_empty():
				GameSound.play(GameSound.Kind.HIT, self, _keepers[int(message.k)].global_position)
				life.subtitle.emit(_keepers[int(message.k)].display_name, String(message.t))
		"game_over":
			_whistle()
			if _is_close():
				life.subtitle.emit("", tr("Koniec meczu: %d : %d. Trzecia połowa w sklepie.") % [int(message.s[0]), int(message.s[1])])
		"night":
			if life.is_authority():
				if on:
					_send(false)
				_bring_back()


## Kto jest daleko, tego mecz nie obchodzi.
func _is_close() -> bool:
	var player := life.world.local_player()
	return player != null and player.global_position.distance_to(center()) < 40.0


func _whistle() -> void:
	GameSound.play(GameSound.Kind.WHISTLE, self, center(), 2.0)


func _show_keepers(shown: bool) -> void:
	if shown == keepers_on:
		return
	keepers_on = shown
	for npc in _keepers:
		npc.queue_free()
	_keepers.clear()
	if not shown:
		return
	for side in 2:
		var npc := Npc.create(KEEPERS[side]) as Npc
		add_child(npc)
		npc.position = Vector3((East.PITCH.position.x + KEEPER_LINE) if side == 0 else (East.PITCH.end.x - KEEPER_LINE), 0, center().z)
		npc.rotation.y = PI / 2.0 if side == 0 else -PI / 2.0
		_keepers.append(npc)
