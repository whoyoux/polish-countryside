class_name ElectionRules
extends RefCounted
## Zasady wyborow na soltysa, bez scen i sieci. Kazdy mieszkaniec ma swoje poparcie (0-100) i tyle glosow, ile osob
## go slucha. Poparcie kupuje sie kielbasa, ale kolejna tego samego dnia dziala slabiej, a przez noc czesc znika,
## bo soltys tez rozdaje. Policzone tak, zeby przy zwyklej opinii trzeba bylo okolo czterdziestu kielbas.

## Kto ile glosow przynosi.
const HOUSEHOLDS := { &"halina": 14, &"zdzisiek": 12, &"jadzia": 13, &"priest": 15, &"magda": 10 }
## Rodzina soltysa i on sam.
const SURE_VOTES := 8
const FEE := 5000
## Tyle dni trwa kampania razem z dniem zgloszenia i tyle rzadzi nowy soltys.
const CAMPAIGN_DAYS := 4
const TERM_DAYS := 3

const GAIN := 10.0
const NEXT_GAIN := 0.85
const OPINION_GAIN := 0.15
const START_PER_OPINION := 5.0
const NIGHT_KEEPS := 0.85
const SIGN_GAIN := 1.0
const ENEMY := -2

const LAWS := {
	&"no_police": { "title": "Dzielnicowy ma wolne", "about": "Chodzi po wsi, ale nikogo nie zaczepia." },
	&"deposit": { "title": "Kaucja w górę", "about": "Pani Magda płaci za puszki o połowę więcej." },
	&"flask": { "title": "Flaszka z dotacją", "about": "Wieczorna flaszka za pół ceny." },
	&"no_rival": { "title": "Mietek pod nadzorem", "about": "Niczego nie kradnie i siedzi cicho." },
}
const DEPOSIT_RATE := 1.5
const FLASK_RATE := 0.5


static func total_votes() -> int:
	var total := SURE_VOTES
	for votes: int in HOUSEHOLDS.values():
		total += votes
	return total


static func needed() -> int:
	@warning_ignore("integer_division")
	return total_votes() / 2 + 1


## Z ilu punktow startuje kandydat o tej opinii.
static func start_support(opinion: int) -> float:
	return maxf(opinion * START_PER_OPINION, 0.0)


## Ile da nastepna kielbasa, gdy ten mieszkaniec dostal ich dzis juz `today`. 0, gdy jej nie wezmie.
static func gain(opinion: int, today: int) -> float:
	return 0.0 if opinion <= ENEMY else GAIN * (1.0 + OPINION_GAIN * opinion) * pow(NEXT_GAIN, today)


## Glosy na kandydata przy takim poparciu: postac -> punkty.
static func votes_for(support: Dictionary) -> int:
	var total := 0.0
	for id: StringName in HOUSEHOLDS:
		total += clampf(float(support.get(id, 0.0)), 0.0, 100.0) / 100.0 * HOUSEHOLDS[id]
	return floori(total)
