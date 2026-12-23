extends RefCounted
## Kto mieszka we wsi, jak wygląda i co mówi.
##
## Każda postać ma temat "greet". Pozostałe tematy wywołuje rozgrywka, na przykład
## "no_money", gdy gracza nie stać na zakup.

const PEOPLE := {
	&"magda": {
		"name": "Pani Magda",
		"look": {"top": Color("b3282d"), "legs": Color("3a3f55"), "hair": Color("8a3b1f"), "apron": Color("ece7da"), "bun": true},
		"lines": {
			"greet": [
				"No, słucham, co podać? Tylko nie chuchaj na bułki.",
				"O, stały klient. Wycieraj buty.",
				"Harnaś w promocji. Znaczy w normalnej cenie, ale z uśmiechem.",
			],
			"no_money": [
				"Na zeszyt nie daję. Zeszyt się skończył w dziewięćdziesiątym ósmym.",
				"Brakuje ci. Idź pozbieraj puszki, rower też ma kosz.",
			],
			"too_drunk": [
				"Ty już masz dość. Usiądź na ławce, policz do dziesięciu, jak umiesz.",
				"Lada jest tutaj. Tam to jest lodówka.",
			],
			"sold": ["Proszę. Puszkę przynieś, kaucja czeka.", "Na zdrowie. I nie pod sklepem, bo dzielnicowy łazi."],
			"empties": ["Pięćdziesiąt groszy sztuka, zgniecione po dychu. Licz ze mną.", "Ty to pół wsi wysprzątałeś."],
		},
	},
	&"officer": {
		"name": "Dzielnicowy Pałka",
		"look": {"top": Color("2b3f66"), "legs": Color("20293f"), "hair": Color("3b2a1c"), "hat": Color("20293f")},
		"lines": {
			"greet": ["Dokumenty są? Domyślałem się.", "Ja tu tylko patroluję. Ale patrzę.", "Co w tej reklamówce tak brzęczy?"],
			"fine": ["Spożywanie w miejscu publicznym. Mandacik.", "Slalom na prostej drodze? To będzie mandat."],
			"no_money": ["Pusto w kieszeni? To pouczenie. Długie.", "Zapiszę. Ja mam dobrą pamięć i słaby długopis."],
		},
	},
	&"priest": {
		"name": "Ksiądz Marian",
		"look": {"top": Color("1d1d20"), "legs": Color("1d1d20"), "hair": Color("8d8a84"), "robe": true},
		"lines": {
			"greet": ["Szczęść Boże. Dawno cię na mszy nie było. Tak ze dwadzieścia lat.", "Puszki z tacy proszę zostawić."],
			"offer": ["Wytrzymasz trochę na trzeźwo, dam ci parę groszy. Co ty na to?", "Parafia dołoży, tylko odstaw butelkę."],
			"kept": ["Dotrzymałeś słowa! Proszę, zasłużyłeś.", "A jednak cuda się zdarzają."],
			"broken": ["Czuję chmiel, synu. Umowa była inna.", "No cóż. Spróbujemy znowu jutro."],
		},
	},
	&"rival": {
		"name": "Mietek Szybki",
		"look": {"top": Color("5f6b45"), "legs": Color("5a4a3a"), "hair": Color("6b6660"), "hat": Color("7d3b34"), "beard": true, "bag": true},
		"lines": {
			"greet": ["Ta puszka przy ławce? Moja. Ja ją wczoraj widziałem.", "Północ wsi jest moja, południe też. Reszta do dogadania.", "Kierowniku, masz pożyczyć dwa złote?"],
			"beaten": ["Eee, ja ją pierwszy zauważyłem!", "Młode to, szybkie, bez szacunku."],
			"robbed": ["Gdzie moje puszki?! Tu stały!", "Złodziej na wsi! Znaczy, drugi złodziej!"],
		},
	},
	&"dog": {
		"name": "Burek",
		"look": {"top": Color("8a6238"), "dog": true},
		"lines": {"greet": ["Hau!", "Wrrr..."], "chase": ["HAU HAU HAU!", "WRRRAU!"], "lost": ["Hau... (wraca do budy)"]},
	},
	&"halina": {
		"name": "Pani Halina",
		"look": {"top": Color("7d5a94"), "legs": Color("4b4b52"), "hair": Color("c9c4bb"), "bun": true},
		"lines": {"greet": ["Ja nic nie mówię, ale Kowalska znowu nową firankę ma.", "Widziałam cię wczoraj za przystankiem. Wszystko widziałam.", "Kury mi nie widziałeś? Ruda taka, z charakterem."]},
	},
	&"zdzisiek": {
		"name": "Pan Zdzisiek",
		"look": {"top": Color("4f6d8a"), "legs": Color("3b4a5c"), "hair": Color("7a5a3a"), "hat": Color("5b5b4a")},
		"lines": {"greet": ["Drewno samo się nie porąbie. Ja próbowałem czekać.", "Ciągnik stoi od marca. Ale jak ruszy, to zobaczysz.", "Za stodołą leży trochę butelek. Nie moje, bo puste."]},
	},
	&"soltys": {
		"name": "Sołtys Bogdan",
		"look": {"top": Color("8a8062"), "legs": Color("4a4238"), "hair": Color("4a3a2a"), "mustache": true},
		"lines": {"greet": ["Będzie nowy chodnik. Mówię to od trzech kadencji.", "Puszki zbierasz? Bardzo ekologicznie. Wpiszę do sprawozdania.", "W tym roku dożynki bez incydentów. Patrzę na ciebie."]},
	},
	&"jadzia": {
		"name": "Babcia Jadzia",
		"look": {"top": Color("a85f6e"), "legs": Color("55434a"), "hair": Color("5b7f6a"), "scarf": true},
		"lines": {"greet": ["Chudy taki. Zjadłbyś coś, a nie tylko pił.", "Mój świętej pamięci Staszek też tak chodził. Zygzakiem.", "Pomodlę się za ciebie. Za tamtego Mietka też, ale krócej."]},
	},
}
