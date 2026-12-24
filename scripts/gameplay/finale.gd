class_name Finale
extends LifeModule
## Walka o lawke pod sklepem i final. Codziennie liczy sie, kto oddal wiecej puszek: ekipa czy Mietek.
## Zwyciezca ma nazajutrz lawke, a na swojej lawce kac mija duzo szybciej.
## Co siedem dni sa dozynki i wybory na Krola Żuli: glosuje cala wies, takze Burek. Potem gra sie dalej.
## Wiadomosci: "bench" (puszki ekipy "c" i Mietka "m", czyja lawka "o") i "finale" (wyniki "r").

const B := preload("res://scripts/village/builder.gd")
const Data := preload("res://scripts/npc/npc_data.gd")

## Wyniki wyborow dla FinalePage: tablica { name, votes, cans, earned }, od zwyciezcy.
signal election(rows: Array)

enum Owner { NOBODY, CREW, RIVAL }

const DAYS := 7
const BENCH := Vector3(-20.8, 0, -6.8)
const BENCH_RADIUS := 2.2
const BENCH_RELIEF := 1.5
const VOTERS: Array[StringName] = [&"halina", &"zdzisiek", &"soltys", &"jadzia", &"priest"]
## Glos Mietka na samego siebie.
const RIVAL := 0

var crew_cans := 0
var rival_cans := 0
## Wszystkie puszki Mietka od ostatnich wyborow.
var rival_total := 0
var bench := Owner.NOBODY

var _sign: Label3D


func _ready() -> void:
	var board := B.group(self, "BenchSign", BENCH + Vector3(-1.3, 0, 0))
	B.box(board, Vector3(0.06, 1.7, 0.06), Vector3.ZERO, Color("7a5a3a"), false)
	B.box(board, Vector3(1.1, 0.5, 0.05), Vector3(0, 1.3, 0), Color("ece7da"), false)
	_sign = B.sign_text(board, "", Vector3(0, 1.55, 0.04), 0.13, Color("b3282d"))
	_sign.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED


func _process(_delta: float) -> void:
	_sign.text = "%s\n%s" % [tr(["ŁAWKA NICZYJA", "ŁAWKA EKIPY", "ŁAWKA MIETKA"][bench]), tr("Dziś: ekipa %d, Mietek %d") % [crew_cans, rival_cans]]


# --- Gospodarz --------------------------------------------------------------------------------------

func crew_sold(count: int) -> void:
	life.broadcast(_message(crew_cans + count, rival_cans, bench))


func rival_sold(count: int) -> void:
	rival_total += count
	life.broadcast(_message(crew_cans, rival_cans + count, bench))


func host_tick(delta: float) -> void:
	if bench != Owner.CREW:
		return
	for player: Player in life.world.players():
		var zul := life.zul_of(player.peer_id)
		if zul != null and zul.can_act() and player.global_position.distance_to(BENCH) < BENCH_RADIUS:
			zul.hangover = maxf(zul.hangover - BENCH_RELIEF * delta, 0.0)


## Wola to DayCycle, zanim zacznie sie nowy dzien.
func before_night() -> void:
	var winner := Owner.NOBODY
	if crew_cans != rival_cans:
		winner = Owner.CREW if crew_cans > rival_cans else Owner.RIVAL
	life.broadcast(_message(0, 0, winner))
	life.broadcast({ "a": "bench_won", "o": winner })
	if life.day % DAYS == 0:
		life.broadcast({ "a": "finale", "r": count_votes() })
		rival_total = 0
		for zul: ZulState in life.zuls.values():
			zul.stats = {}


## Kazdy mieszkaniec glosuje na tego, kogo najbardziej lubi, a gdy nikogo, to na najlepszego zbieracza.
## Pani Magda patrzy na zarobek, a Burek na nic.
func count_votes() -> Array:
	var rows := {}
	rows[RIVAL] = { "name": life.rival.npc_body().display_name, "votes": 0, "cans": rival_total, "earned": rival_total * 50 }
	for peer: int in life.zuls:
		var stats: Dictionary = life.zul_of(peer).stats
		rows[peer] = { "name": String(Net.players.get(peer, {}).get("name", "?")), "votes": 0, "cans": int(stats.get("cans", 0)), "earned": int(stats.get("earned", 0)) }
	var best_collector := _best(rows, "cans")
	for id in VOTERS:
		var favourite := best_collector
		var liked := 0
		for peer: int in life.zuls:
			var opinion := int(life.zul_of(peer).opinion.get(id, 0))
			if opinion > liked:
				liked = opinion
				favourite = peer
		rows[favourite].votes += 1
	rows[_best(rows, "earned")].votes += 1
	rows[rows.keys().pick_random()].votes += 1
	var sorted := rows.values()
	sorted.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return [x.votes, x.cans, x.earned] > [y.votes, y.cans, y.earned])
	return sorted


static func _best(rows: Dictionary, field: String) -> int:
	var best: int = rows.keys()[0]
	for peer: int in rows:
		if rows[peer][field] > rows[best][field]:
			best = peer
	return best


func _message(crew: int, mietek: int, whose: Owner) -> Dictionary:
	return { "a": "bench", "c": crew, "m": mietek, "o": whose }


# --- U wszystkich ----------------------------------------------------------------------------------------

func saved() -> Dictionary:
	return { "bench": _message(crew_cans, rival_cans, bench), "total": rival_total }


func restore(data: Dictionary) -> void:
	apply(data.bench)
	rival_total = int(data.total)


func sync_messages() -> Array[Dictionary]:
	return [_message(crew_cans, rival_cans, bench)]


func apply(message: Dictionary) -> void:
	match String(message.a):
		"bench":
			crew_cans = int(message.c)
			rival_cans = int(message.m)
			bench = int(message.o) as Owner
		"bench_won":
			_announce(int(message.o) as Owner)
		"finale":
			election.emit(message.r)


## Dopiero gdy zniknie gazetka z nowym dniem.
func _announce(whose: Owner) -> void:
	await get_tree().create_timer(1.0, false).timeout
	while FrontPage.is_morning:
		await get_tree().create_timer(0.2, false).timeout
	match whose:
		Owner.CREW:
			life.subtitle.emit("", "Ekipa oddała więcej puszek niż Mietek. Ławka pod sklepem jest wasza, kac na niej mija.")
		Owner.RIVAL:
			life.subtitle.emit(life.rival.npc_body().display_name, "Moja ławka! Policzyłem puszki, wyszło mi, że wygrałem. Dwa razy liczyłem!")
