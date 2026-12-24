class_name Gossip
extends LifeModule
## Plotki. Glupi uczynek (ZulState.game_deeds) widzi jeden mieszkaniec z okolicy, a potem historia idzie dalej i przy
## kazdym powtorzeniu jest bardziej przesadzona. Gracz slyszy ja, gdy z kims zagada. Nic od tego nie zalezy.
## Pamieta i roznosi gospodarz. Wiadomosc "gossip" do sluchacza: kto mowi "w", o czym "k", jak bardzo "l" i o kim "n".

## Uczynek -> kolejne wersje. %s to bohater.
const STORIES := {
	"ditch": [
		"%s zaległ w rowie. Sam widok, mówię ci.",
		"Podobno %s śpi w rowie co noc, bo tam ma ciszę.",
		"%s wykupił rów od gminy. Będą domki letniskowe.",
		"%s wyszedł z rowu we Francji. To jest przejście, tylko nie mów nikomu.",
	],
	"jail": [
		"%s nocował w izbie. Rano dostał herbatę.",
		"Dzielnicowy trzyma dla %s stałe łóżko, z imieniem.",
		"%s siedział pięć lat, wczoraj, między siódmą a ósmą.",
		"%s uciekł z Alcatraz. Nasza izba to filia.",
	],
	"kicks": [
		"%s kopnął kogoś w tyłek. Na oczach ludzi!",
		"%s kopie tak, że ludzie lądują w sąsiedniej gminie.",
		"Po %s przyjechali z Legii, ale szkoda czasu na dojazdy.",
		"%s kopnął księżyc. Dlatego teraz świeci bokiem.",
	],
	"stolen": [
		"%s ma lepkie ręce. Pilnuj siatki.",
		"%s ukradł taczkę, a w taczce drugą taczkę.",
		"W Wiedniu brakuje obrazu, a %s ma nową ceratę. Myśl.",
		"%s ukradł most. Pytasz jaki? No właśnie, już nie ma.",
	],
	"shared": [
		"%s podzielił się flaszką. Dobrowolnie!",
		"%s oddał koledze ostatnią koszulę i popitkę.",
		"%s utrzymuje sierociniec. I browar przy nim.",
		"Biskup już pytał o %s. Szykują pomnik, tylko cokół ktoś wypił.",
	],
	"sober": [
		"%s wytrzeźwiał. Biedactwo.",
		"%s przestał pić, bo się zapisał do sekty.",
		"%s biega rano. Bez powodu, nikt go nie goni!",
		"Kosmici podmienili %s. Prawdziwy nie odmówiłby kolejki.",
	],
}
## Dalej nikt niczego nie widzial.
const WITNESS := 45.0
const LOOK_SECONDS := 1.0
const SPREAD_SECONDS := 45.0
const TELL_CHANCE := 0.6
const MAX_RUMORS := 4

## { "k": uczynek, "n": bohater, "l": { postac: stopien przesady } }, od najstarszej.
var rumors: Array[Dictionary] = []

## Gracz -> jego uczynki przy ostatnim sprawdzeniu.
var _seen := {}
var _look_in := LOOK_SECONDS
var _spread_in := SPREAD_SECONDS
## [gracz, uczynek, bohater, postac] -> juz mu to opowiedziala.
var _told := {}


# --- Gospodarz -----------------------------------------------------------------------

func host_tick(delta: float) -> void:
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = LOOK_SECONDS
		_look()
	_spread_in -= delta
	if _spread_in <= 0.0:
		_spread_in = SPREAD_SECONDS
		spread()


func _look() -> void:
	for peer: int in life.zuls:
		var deeds: Dictionary = life.zul_of(peer).game_deeds
		var before: Dictionary = _seen.get(peer, deeds)
		_seen[peer] = deeds.duplicate()
		for kind: String in STORIES:
			if int(deeds.get(kind, 0)) > int(before.get(kind, 0)):
				_start(peer, kind)


func _start(peer: int, kind: String) -> void:
	var player := life.world.player_of(peer)
	var who := String(Net.players.get(peer, {}).get("name", ""))
	if player == null or who.is_empty() or rumors.any(func(rumor: Dictionary) -> bool: return rumor.k == kind and rumor.n == who):
		return
	var witness := &""
	var closest := WITNESS
	for id: StringName in Residents.PLAN:
		var distance := life.gestures.npc_of(id).global_position.distance_to(player.global_position)
		if distance < closest:
			closest = distance
			witness = id
	if witness == &"":
		return
	rumors.append({ "k": kind, "n": who, "l": { witness: 0 } })
	if rumors.size() > MAX_RUMORS:
		rumors.pop_front()


## Kazda plotka idzie do jednej nowej osoby, a ta dodaje cos od siebie.
func spread() -> void:
	for rumor in rumors:
		var fresh := Residents.PLAN.keys().filter(func(id: StringName) -> bool: return not rumor.l.has(id))
		if not fresh.is_empty():
			var level: int = rumor.l.values().max()
			rumor.l[fresh.pick_random()] = mini(level + 1, STORIES[rumor.k].size() - 1)


## Mowi to, co zwykle, a czasem zamiast tego plotke. Prosby "chat" sluchaja tez inne moduly.
func handle(peer: int, player: Player, zul: ZulState, message: Dictionary) -> bool:
	if String(message.a) == "chat" and zul.can_act() and randf() < TELL_CHANCE:
		var id := StringName(message.get("n", ""))
		var npc := life.gestures.npc_of(id) if Residents.PLAN.has(id) else null
		if npc != null and life.near(player, npc):
			tell_story(peer, id)
	return false


## Prawda, gdy ta postac miala cos nowego do opowiedzenia.
func tell_story(peer: int, id: StringName) -> bool:
	for rumor in rumors:
		var key := [peer, rumor.k, rumor.n, id]
		if rumor.l.has(id) and not _told.has(key):
			_told[key] = true
			life.tell(peer, { "a": "gossip", "w": life.gestures.npc_of(id).display_name, "k": rumor.k, "l": rumor.l[id], "n": rumor.n })
			return true
	return false


func saved() -> Dictionary:
	return { "r": rumors.duplicate(true) }


func restore(data: Dictionary) -> void:
	rumors.assign((data.r as Array).duplicate(true))


# --- U sluchacza ---------------------------------------------------------------------

func apply(message: Dictionary) -> void:
	if String(message.a) == "gossip" and STORIES.has(String(message.k)):
		var story: Array = STORIES[String(message.k)]
		life.subtitle.emit(String(message.w), tr(story[clampi(int(message.l), 0, story.size() - 1)]) % String(message.n))
