extends RefCounted
## Kronika wsi: co kto zrobil i jaki tytul za to dostaje. Same zasady, bez scen i sieci.
## Uczynki zbiera ZulState.note_deed(): nazwa -> liczba, a "from:<kto>" to puszki zabrane tej osobie.

const FROM := "from:"
## Uczynek -> [tytul, uzasadnienie, ile na dzien to juz wyczyn]. Wyczyny porownuje sie dzieki temu miedzy
## soba: dwa rowy to wiecej niz piec puszek.
const TITLES := {
	"cans": ["Król Kaucji", "zebrane puszki: %d", 25.0],
	"drinks": ["Suche Gardło", "wypite kolejki: %d", 4.0],
	"ditch": ["Postrach Rowów", "zaliczone rowy: %d", 2.0],
	"stolen": ["Lepkie Ręce", "cudze puszki: %d", 5.0],
	"jail": ["Gość Izby", "noclegi na koszt gminy: %d", 1.0],
	"fines": ["Sponsor Komendy", "mandaty: %s", 1500.0],
	"scrap": ["Magnat Złomu", "utarg na złomie: %s", 2500.0],
	"jobs": ["Złota Rączka", "zrobione fuchy: %d", 2.0],
	"robbed": ["Dobro Wspólne", "puszki oddane bez walki: %d", 5.0],
	"shared": ["Złote Serce", "połówki dla kumpli: %d", 1.0],
	"kicks": ["Noga Sezonu", "celne kopniaki: %d", 3.0],
	"cards": ["Dziecko Szczęścia", "zdrapane zdrapki: %d", 3.0],
	"sober": ["Czarna Owca", "wytrzeźwienia na dobre: %d", 1.0],
}
## Uczynki liczone w groszach.
const MONEY: Array[String] = ["fines", "scrap"]
## Dla tych, ktorzy w niczym nie byli najlepsi. Tyle, ile miejsc w grze.
const IDLE := {
	"idle_0": ["Cień Sklepu", "obecność niepotwierdzona"],
	"idle_1": ["Świadek Zdarzeń", "wie wszystko, nie powie nic"],
	"idle_2": ["Cisza przed Burzą", "jutro na pewno coś zrobi"],
	"idle_3": ["Wolny Słuchacz", "zawsze obok, zawsze kiwa głową"],
}


## `crew` to [{ "n": nazwa, "s": uczynki }]. Zwraca te same osoby z tytulem "t" (klucz z TITLES albo IDLE),
## od najwiekszych wyczynow. Kazda ma jeden tytul i zaden sie nie powtarza.
static func rows(crew: Array) -> Array:
	var claims: Array[Dictionary] = []
	for i in crew.size():
		for deed: String in TITLES:
			var amount := int(crew[i].s.get(deed, 0))
			# Tytul nalezy sie tylko najlepszemu. Kto zebral mniej, nie zostanie Krolem Kaucji na pocieszenie.
			if amount > 0 and crew.all(func(other: Dictionary) -> bool: return int(other.s.get(deed, 0)) <= amount):
				claims.append({ "who": i, "deed": deed, "score": amount / float(TITLES[deed][2]) })
	claims.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.score > y.score if x.score != y.score else x.who < y.who)
	var titles := {}
	for claim in claims:
		if not titles.has(claim.who) and not titles.values().has(claim.deed):
			titles[claim.who] = claim.deed
	var spare := IDLE.keys()
	var found: Array = []
	for i in crew.size():
		found.append({ "n": crew[i].n, "s": crew[i].s.duplicate(), "t": titles[i] if titles.has(i) else spare.pop_front() })
	found.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return score_of(x.s) > score_of(y.s))
	return found


static func score_of(deeds: Dictionary) -> float:
	var total := 0.0
	for deed: String in TITLES:
		total += int(deeds.get(deed, 0)) / float(TITLES[deed][2])
	return total


static func title_of(title: String) -> String:
	return (TITLES[title] if TITLES.has(title) else IDLE[title])[0]


## Komu ta osoba zabrala puszki: [kto, ile], od najbardziej poszkodowanych.
static func victims_of(deeds: Dictionary) -> Array:
	var found: Array = []
	for deed: String in deeds:
		if deed.begins_with(FROM):
			found.append([deed.trim_prefix(FROM), int(deeds[deed])])
	found.sort_custom(func(x: Array, y: Array) -> bool: return x[1] > y[1])
	return found


## Zmyslona ekipa do zrzutow ekranu.
static func example() -> Array:
	return rows([
		{ "n": "Zenek", "s": { "cans": 41, "drinks": 3, "ditch": 1 } },
		{ "n": "Heniek spod Biedaszopy", "s": { "cans": 12, "drinks": 2, "stolen": 11, FROM + "Zenek": 8, FROM + "Wiesiek": 3 } },
		{ "n": "Wiesiek", "s": { "cans": 17, "drinks": 9, "ditch": 4, "jail": 2 } },
		{ "n": "Olo", "s": { "cans": 6, "drinks": 1 } },
	])
