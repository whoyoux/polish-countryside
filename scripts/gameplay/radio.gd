class_name Radio
extends RefCounted
## Radio Blotnica: ramowka na caly dzien. Wynika tylko z numeru dnia i zdarzenia, wiec wszyscy slysza to samo
## i nic nie idzie przez siec. Gra ja LifeMusic.

const STATION := "Radio Błotnica"
## Plik -> tempo (tools/audio/songs.py, zeby tanczacy trafiali w rytm), wykonawca i tytul.
const SONGS := {
	"menu": [128.0, "Zespół Kanister", "Oddaj mi butelkę"],
	"radio_polka": [122.0, "Kapela Znad Rowu", "Polka za dziesięć groszy"],
	"radio_slow": [76.0, "Krystian i Syntezator", "Ostatni PKS do ciebie"],
	"radio_dance": [140.0, "DJ Remiza", "Wesele w OSP"],
	"radio_block": [88.0, "Jedyny Blok", "Trzepak"],
	"radio_rock": [120.0, "Zapalniczka", "Zasięg tylko na górce"],
	"radio_feast": [186.0, "Ciocia Krysia z wujkami", "Jeszcze po maluchu"],
}
## Co leci w remizie, zaleznie od tego, czy to wesele, czy stypa.
const PARTY: Array[String] = ["radio_dance", "menu", "radio_feast", "radio_polka"]
const FUNERAL: Array[String] = ["radio_slow", "radio_feast"]

const ADS: Array[Array] = [
	["Skup złomu u Zenka. Nie pytamy, skąd masz.", "Pytamy, ile waży."],
	["Komis Igła zaprasza! Każdym autem jeździł emeryt z Niemiec.", "Ten sam. Bardzo dużo jeździł."],
	["Solarium Mahoń w Błotnicy Dużej.", "Wejdź jako Janusz, wyjdź jako meblościanka."],
	["Angielski w trzy dni! Uczysz się w autokarze.", "Autokar jedzie do Londynu."],
	["Telefon z klapką już za złotówkę!", "Klapka sprzedawana osobno."],
	["Meble Kwadrat. Wersalka na raty.", "W styczniu siedzisko, w lutym oparcie."],
	["Wypożyczalnia kaset Relaks. Mamy oba filmy.", "Prosimy przewijać."],
	["Kafejka internetowa Modem. Godzina za dwa złote.", "Strona otwiera się w czterdzieści minut."],
	["Wesela, chrzciny, stypy. Zespół Kanister.", "Gramy to samo, tylko wolniej."],
	["Pizzeria Wenecja. Ciasto, ser i sos czosnkowy.", "Pizza za dopłatą."],
]
const NEWS: Array[Array] = [
	["Komunikat. Zaginął rower.", "Rower proszony jest o powrót do domu."],
	["Prognoza pogody. W dzień jasno, wieczorem ciemniej.", "Szczegóły za oknem."],
	["Uwaga, kierowcy! Na drodze przez Błotnicę leży kot.", "Kot ma pierwszeństwo."],
	["Pozdrowienia dla Halinki od kogoś, kto wie.", "Halinka też wie. Wszyscy wiedzą."],
	["Sport. Orzeł Błotnica znów zagrał najlepiej w tabeli.", "Od dołu."],
	["Horoskop. Panny: dziś dobry dzień na zmiany.", "Zacznij od skarpet."],
	["Konkurs! Pytanie brzmi: która jest godzina?", "Naprawdę pytamy, zegar w studiu stanął."],
	["Sołtys przypomina, że zebranie jest obowiązkowe.", "Ciasto też jest."],
	["Uwaga na rury przy torach. To znaczy już ich nie ma.", "Uwaga na brak rur."],
	["Dzwoni słuchacz z Błotnicy. Prosi, żeby ciszej.", "Słuchacz mieszka nad studiem."],
]
const EVENT_NEWS := {
	&"promo": ["Promocja u pani Magdy! Kolejka sięga ławki.", "Ławka zaczyna się przy drzwiach."],
	&"strike": ["Śmieciarze strajkują. Kto widział śmietnik, ten wie.", "Zbieracze puszek proszą, żeby nie negocjować."],
	&"inspection": ["Do wsi przyjechał inspektor z gminy.", "Prosimy wyglądać na trzeźwych. Chociaż do piętnastej."],
	&"blackout": ["Mówimy do państwa z akumulatora."],
	&"harvest": ["Dożynki! Przy stodole poczęstunek dla każdego.", "Po jednej porcji. Wujku Rysiu, po jednej."],
	&"rain": ["Leje. Rolnicy zadowoleni, reszta mokra.", "Kto ma jeszcze kapcie na dworze, ten miał kapcie."],
	&"birthday": ["Dziś urodziny Mietka! Sto lat i sto puszek.", "Puszki ma już swoje."],
}

const WEATHER_NEWS := {
	Weather.Kind.FOG: ["Pogoda. Mgła, że oko wykol.", "Kto znalazł naszą antenę, niech da znać."],
	Weather.Kind.WIND: ["Pogoda. Wieje.", "Pranie pani Halinki widziano już w sąsiedniej gminie."],
	Weather.Kind.SHOWER: ["Pogoda. Po południu popada, a potem tęcza.", "Na jej końcu stoi skup. Podobno płacą więcej."],
	Weather.Kind.HEAT: ["Pogoda. Upał taki, że asfalt się poci.", "Prosimy pić dużo płynów. Wiedzą państwo, jakich."],
}

## Sekundy ciszy przed kwestia i po niej.
const BREATH := 0.7


## Kolejne pozycje: { kind: "song" | "ident" | "talk", file, from, length } a w "talk" takze lines: [[od, do, tekst, wykonawca, tytul]].
static func program(day: int, event: StringName, weather: int, day_length: float) -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	rng.seed = day * 7919 + 13
	var songs := _shuffled(SONGS.keys(), rng)
	var ads := _shuffled(ADS, rng)
	var news := _shuffled(NEWS, rng)
	if WEATHER_NEWS.has(weather):
		news.push_front(WEATHER_NEWS[weather])
	if EVENT_NEWS.has(event):
		news.push_front(EVENT_NEWS[event])
	var show: Array[Dictionary] = []
	var at := 0.0
	var i := 0
	while at < day_length:
		var song: String = songs[i % songs.size()]
		# Na zmiane komunikat i reklama, a po nich zapowiedz piosenki.
		var talk: Array = news[(i / 2) % news.size()] if i % 2 == 0 else ads[(i / 2) % ads.size()]
		at = _add(show, "ident", "radio_ident", at, length_of("radio_ident"))
		at = _add_talk(show, at, talk, song)
		at = _add(show, "song", song, at, length_of(song))
		i += 1
	return show


static func length_of(file: String) -> float:
	return Music.stream(file, false).get_length()


## Pozycja, ktora leci w tej sekundzie. Po ostatniej ramowka zaczyna sie od nowa.
static func item_at(show: Array[Dictionary], second: float) -> Dictionary:
	var last: Dictionary = show.back()
	second = fposmod(second, last.from + last.length)
	for item in show:
		if second < item.from + item.length:
			return item
	return last


## Ktora piosenka z listy leci w tej chwili i od ktorej sekundy: [plik, sekunda].
static func song_at(list: Array[String], second: float) -> Array:
	var total := 0.0
	for file in list:
		total += length_of(file)
	second = fposmod(second, total)
	for file in list:
		if second < length_of(file):
			return [file, second]
		second -= length_of(file)
	return [list[0], 0.0]


## Tekst kwestii w jezyku gracza.
static func text_of(line: Array) -> String:
	var text := TranslationServer.translate(line[2])
	return String(text) % [TranslationServer.translate(line[3]), TranslationServer.translate(line[4])] if line.size() > 3 else String(text)


static func _add(show: Array[Dictionary], kind: String, file: String, at: float, length: float) -> float:
	show.append({ "kind": kind, "file": file, "from": at, "length": length })
	return at + length


static func _add_talk(show: Array[Dictionary], from: float, texts: Array, song: String) -> float:
	var lines := []
	var at := BREATH
	for text: String in texts:
		# Dlugosc liczy sie z polskiego tekstu, zeby gra po angielsku nie rozjechala sie z polska.
		var length := _seconds_of(text)
		lines.append([at, at + length, text])
		at += length + 0.3
	lines.append([at, at + 4.0, "A teraz %s i „%s”.", SONGS[song][1], SONGS[song][2]])
	at += 4.0 + BREATH
	show.append({ "kind": "talk", "file": "radio_bed", "from": from, "length": at, "lines": lines })
	return from + at


static func _seconds_of(text: String) -> float:
	return 1.6 + text.length() * 0.055


static func _shuffled(from: Array, rng: RandomNumberGenerator) -> Array:
	var left := from.duplicate()
	var out := []
	while not left.is_empty():
		out.append(left.pop_at(rng.randi_range(0, left.size() - 1)))
	return out
