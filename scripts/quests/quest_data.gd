extends RefCounted
## Fuchy od mieszkancow: kto zleca, co trzeba zrobic i ile placi. Kwoty sa w groszach, liczby sa wstepne.
## Kwestie zleceniodawcow (tematy "job_...") sa w scripts/npc/npc_data.gd.
##
## "goal" to liczba krokow. Fucha z "wants" nie ma krokow: wystarczy przyniesc towar ze sklepu.

const QUESTS := {
	&"wood": { "giver": &"zdzisiek", "title": "Porąb drewno", "goal": 10, "money": 0, "product": &"vodka_small" },
	&"hen": { "giver": &"halina", "title": "Złap kurę Grażynę", "goal": 1, "money": 1000 },
	&"groceries": { "giver": &"jadzia", "title": "Zakupy dla Babci Jadzi", "goal": 0, "money": 1400, "wants": { &"roll": 2, &"sausage": 1 } },
	&"posters": { "giver": &"soltys", "title": "Powieś plakaty na dożynki", "goal": 4, "money": 900 },
}
## Po wyplacie zleceniodawca ma nowa fuche dopiero po tylu sekundach.
const REST_SECONDS := 180.0

## Pieniek do rabania, kolo stodoly i pana Zdziska.
const WOOD_BLOCK := Vector3(-7.8, 0, 30.2)
## Gdzie Grazyna lubi uciekac: punkt i jak o nim powiedziec.
const HEN_PLACES: Array[Array] = [
	[Vector3(-37, 0, 28.5), "przy stawie"],
	[Vector3(38, 0, 43), "w zbożu"],
	[Vector3(-7, 0, -57), "przy kościele"],
	[Vector3(-14, 0, -20.5), "za sklepem"],
]
## Sciany na plakaty: srodek plakatu, obrot (0 = widoczny od poludnia, +Z) i nazwa miejsca.
const POSTERS: Array[Array] = [
	[Vector3(-9.7, 1.6, -7.98), 0.0, "sklep"],
	[Vector3(11.0, 1.55, 7.32), 180.0, "przystanek"],
	[Vector3(3.45, 1.7, -46.98), 0.0, "kościół"],
	[Vector3(-3.1, 1.7, 27.98), 180.0, "stodoła"],
]


## Fucha, ktora zleca ta postac, albo &"".
static func quest_of(npc_id: StringName) -> StringName:
	for id: StringName in QUESTS:
		if QUESTS[id]["giver"] == npc_id:
			return id
	return &""
