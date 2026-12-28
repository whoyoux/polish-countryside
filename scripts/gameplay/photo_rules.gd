extends RefCounted
## Zdjecia do gazetki bez scen i sieci: ktora chwila jest smieszniejsza, podpis i skad zrobic zdjecie.

## Punkty wybieraja zdjecie na pierwsza strone. `wait` to sekundy od zdarzenia do najlepszej pozy.
const KINDS := {
	&"hurl": { "score": 6, "wait": 0.4, "texts": ["%s na chwilę opuszcza wieś. Górą.", "Pierwszy lot załogowy z naszej wsi: %s."] },
	&"chase": { "score": 5, "wait": 1.2, "texts": ["Bieg na przełaj. %s jeszcze prowadzi.", "%s i dzielnicowy dbają o kondycję."] },
	&"blackout": { "score": 4, "wait": 1.6, "texts": ["%s odpoczywa. Prosimy nie deptać.", "Film się urwał, zdjęcie zostało. Na zdjęciu %s."] },
	&"kicked": { "score": 3, "wait": 0.45, "texts": ["%s w locie. Sprawca prosi o anonimowość.", "Kopniak tygodnia. Odbiera %s."] },
	&"fall": { "score": 2, "wait": 0.45, "texts": ["%s kontra grawitacja. Bez niespodzianki.", "%s sprawdza, czy ziemia jest twarda. Jest."] },
}
## Kazdy kumpel w kadrze dodaje punkt.
const MAX_FRIENDS := 3

const ANGLES := 16
const HEIGHTS: Array[float] = [1.2, 2.1]
## Najpierw ladna odleglosc, a w ciasnym miejscu coraz blizej.
const CLOSER: Array[float] = [1.0, 0.7, 0.45]
const NEAR := 3.4
const FAR := 8.0
## Najladniej jest z ukosa od przodu: cosinus kata miedzy kierunkiem ruchu a kamera.
const BEST_SIDE := 0.55


static func score_of(kind: StringName, friends: int) -> int:
	return int(KINDS[kind].score) + mini(friends, MAX_FRIENDS)


## Podpis juz przetlumaczony. `roll` to ta sama liczba u wszystkich.
static func caption(kind: StringName, hero: String, friends: Array, roll: int) -> String:
	var texts: Array = KINDS[kind].texts
	var text := String(TranslationServer.translate(texts[roll % texts.size()])) % hero
	if friends.is_empty():
		return text
	return text + " " + String(TranslationServer.translate("W tle: %s.")) % ", ".join(friends)


## Miejsce kamery: z boku, na wolnym powietrzu, z widokiem na wszystkie `points` (pierwszy to bohater).
## `free` dostaje miejsce kamery i punkt, a mowi, czy nic nie stoi miedzy nimi. Vector3.INF, gdy bohatera znikad nie widac.
static func camera_spot(points: Array[Vector3], forward: Vector3, free: Callable) -> Vector3:
	var middle := middle_of(points)
	var spread := 0.0
	for point in points:
		spread = maxf(spread, middle.distance_to(point))
	var distance := clampf(NEAR + spread * 1.3, NEAR, FAR)
	var way := Vector3(forward.x, 0.0, forward.z).normalized()
	for part in CLOSER:
		var best := Vector3.INF
		var best_score := -INF
		for i in ANGLES:
			var side := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / ANGLES)
			for height in HEIGHTS:
				var spot := Vector3(middle.x, points[0].y, middle.z) + side * distance * part + Vector3.UP * height * maxf(part, 0.6)
				if not free.call(spot, points[0]):
					continue
				var score := -absf(side.dot(way) - BEST_SIDE) - height * 0.1
				for point in points.slice(1):
					score += 1.0 if free.call(spot, point) else 0.0
				if score > best_score:
					best = spot
					best_score = score
		if best != Vector3.INF:
			return best
	return Vector3.INF


## Bohater liczy sie podwojnie, zeby byl blizej srodka kadru.
static func middle_of(points: Array[Vector3]) -> Vector3:
	var sum := points[0]
	for point in points:
		sum += point
	return sum / (points.size() + 1)
