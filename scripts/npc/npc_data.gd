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
				"Harnol w promocji. Znaczy w normalnej cenie, ale z uśmiechem.",
				"Bułki świeże. Jak na wczorajsze.",
				"Polecam to, co zwykle. Czyli wyjść przed zamknięciem.",
				"Reklamówka płatna. Rada darmowa: idź się umyj.",
				"Kolejka jest jednoosobowa, a ty i tak się wpychasz.",
				"Piwo zimne, obsługa chłodna. Wszystko się zgadza.",
				"Tylko oglądasz? To nie muzeum. Chociaż ser mamy zabytkowy.",
			],
			"no_money": [
				"Na zeszyt nie daję. Zeszyt się skończył w dziewięćdziesiątym ósmym.",
				"Brakuje ci. Idź pozbieraj puszki, rower też ma kosz.",
				"Dobre chęci przyjmuję w poniedziałki. Dzisiaj tylko gotówka.",
				"To jest guzik. Od koszuli. Twojej.",
				"Kartą? Chyba rowerową.",
			],
			"too_drunk": [
				"Ty już masz dość. Usiądź na ławce, policz do dziesięciu, jak umiesz.",
				"Lada jest tutaj. Tam to jest lodówka.",
				"Mówisz do stojaka z gazetami. Ale on cię wysłucha.",
				"Ty stoisz prosto, tylko sklep ci się przechyla, co?",
				"Dzień dobry mówiłeś już trzy razy. Raz do lodówki.",
			],
			"sold": [
				"Proszę. Puszkę przynieś, kaucja czeka.",
				"Na zdrowie. I nie pod sklepem, bo dzielnicowy łazi.",
				"Trzymaj prosto. Siebie też.",
				"Paragon weź na pamiątkę, bo innych wspomnień nie będzie.",
			],
			"empties": [
				"Pięćdziesiąt groszy sztuka, zgniecione po dychu. Licz ze mną.",
				"Ty to pół wsi wysprzątałeś.",
				"Ta jest jeszcze ciepła. Nie pytam.",
				"Słychać cię było od przystanku. Dzwonisz jak kościół na sumę.",
				"Kaucja to jedyna wypłata, na którą się nie spóźniasz.",
			],
		},
	},
	&"officer": {
		"name": "Dzielnicowy Pałka",
		"look": {"top": Color("2b3f66"), "legs": Color("20293f"), "hair": Color("3b2a1c"), "hat": Color("20293f")},
		"lines": {
			"greet": [
				"Dokumenty są? Domyślałem się.",
				"Ja tu tylko patroluję. Ale patrzę.",
				"Co w tej reklamówce tak brzęczy?",
				"Prawo jazdy proszę. Wiem, że idziesz pieszo.",
				"Widziałeś dziś kogoś podejrzanego? Poza lustrem.",
				"Nazwisko znam. Adres: ławka. Wszystko mam w notesie.",
				"Alkomat przy tobie poprosił o urlop.",
				"Radiowóz w naprawie, więc pościg będzie pieszy. Zaczekasz na mnie?",
				"Cisza nocna jest od dwudziestej drugiej. U ciebie najlepiej od południa.",
			],
			"fine": [
				"Spożywanie w miejscu publicznym. Mandacik.",
				"Slalom na prostej drodze? To będzie mandat.",
				"Stał pan w miejscu niedozwolonym. Znaczy, leżał.",
				"Mandat jest jak chodnik od sołtysa. Tyle że prawdziwy.",
				"Tłumacz się, tłumacz. Zapiszę: „bełkot, dwie strony”.",
			],
			"no_money": [
				"Pusto w kieszeni? To pouczenie. Długie.",
				"Zapiszę. Ja mam dobrą pamięć i słaby długopis.",
				"Nie masz? To przesłucham puszki w charakterze świadków.",
				"Dobra, idź. Ale prosto, bo doliczę slalom.",
			],
		},
	},
	&"priest": {
		"name": "Ksiądz Marian",
		"look": {"top": Color("1d1d20"), "legs": Color("1d1d20"), "hair": Color("8d8a84"), "robe": true},
		"lines": {
			"greet": [
				"Szczęść Boże. Dawno cię na mszy nie było. Tak ze dwadzieścia lat.",
				"Puszki z tacy proszę zostawić.",
				"Wino mszalne jest policzone, synu. Od wczoraj dwa razy dziennie.",
				"Spowiedź jest w sobotę. Dla ciebie zarezerwuję cały weekend.",
				"Widziałem cię na klęczkach! Ach, puszka się pod ławkę poturlała.",
				"Kazanie było o tobie. Bez nazwiska, ale wszyscy się obejrzeli.",
				"Organista też fałszuje, a przychodzi. Zapraszam.",
				"Wejdź, wejdź. Tylko reklamówkę zostaw, bo echo niesie.",
			],
			"offer": [
				"Wytrzymasz trochę na trzeźwo, dam ci parę groszy. Co ty na to?",
				"Parafia dołoży, tylko odstaw butelkę.",
				"Świat powstał w sześć dni. Ty wytrzymaj jeden.",
				"Ty odstawisz piwo, ja odstawię kazanie. Uczciwie?",
			],
			"kept": [
				"Dotrzymałeś słowa! Proszę, zasłużyłeś.",
				"A jednak cuda się zdarzają.",
				"Trzeźwy! Kościelny mi nie uwierzy.",
				"Trzymaj. I nie wydaj tego tam, gdzie obaj wiemy.",
			],
			"broken": [
				"Czuję chmiel, synu. Umowa była inna.",
				"No cóż. Spróbujemy znowu jutro.",
				"Mówisz, że to syrop? Syrop nie ma pianki.",
				"Pan Bóg wybacza. Skarbonka nie.",
			],
		},
	},
	&"rival": {
		"name": "Mietek Szybki",
		"look": {"top": Color("5f6b45"), "legs": Color("5a4a3a"), "hair": Color("6b6660"), "hat": Color("7d3b34"), "beard": true, "bag": true},
		"lines": {
			"greet": [
				"Ta puszka przy ławce? Moja. Ja ją wczoraj widziałem.",
				"Północ wsi jest moja, południe też. Reszta do dogadania.",
				"Kierowniku, masz pożyczyć dwójkę?",
				"Ja się nie spóźniłem. Ja jestem wcześniej na jutro.",
				"Pracowałem kiedyś. W czwartek. Do dziesiątej.",
				"Znam się na gwiazdach. Ta duża to latarnia.",
				"Mam plan pięcioletni. Od pięciu lat ten sam.",
				"Na diecie jestem. Między piwem a piwem nic nie jem.",
				"Ja na tej ławce nie śpię. Ja jej pilnuję z zamkniętymi oczami.",
				"Po Europie jeździłem. Palcem, ale po całej.",
				"Pamięć mam jak słoń. Tylko nie pamiętam, gdzie go zostawiłem.",
			],
			"beaten": [
				"Eee, ja ją pierwszy zauważyłem!",
				"Młode to, szybkie, bez szacunku.",
				"Ja się dopiero schylałem! To trwa, kolano mam zabytkowe.",
				"Falstart! Ja jeszcze myślałem!",
			],
			"duel_won": [
				"Dobra, dobra! Bierz te puszki, tylko czapkę zostaw!",
				"Au! To był cios poniżej pasa. A ja nawet paska nie mam.",
				"Wygrałeś, bo mi słońce świeciło. Od środka.",
			],
			"duel_lost": [
				"Trenowałem na sąsiadach! Puszki poproszę.",
				"I co, kozaku? Mietek trzy, świat zero.",
				"Z takim refleksem to tylko w szachy.",
			],
			"robbed": [
				"Gdzie moje puszki?! Tu stały!",
				"Złodziej na wsi! Znaczy, konkurencja!",
				"Spałem na jedno oko! Tylko nie na to, co trzeba.",
				"Dzwonię na policję! Niech mi ktoś pożyczy telefon!",
			],
		},
	},
	# Wychodzi z domu, gdy ktos kradnie zlom z posesji.
	&"owner": {
		"name": "Właściciel",
		"roaming": true,
		"look": {"top": Color("e8e4da"), "legs": Color("49607a"), "hair": Color("5a4634"), "mustache": true},
		"lines": {
			"greet": ["Czego tu?"],
			"caught": [
				"Te! Zostaw to! To jest pamiątka po teściu!",
				"Złodziej! Stój, bo psem poszczuję! Psa nie mam, ale stój!",
				"Ja wszystko widzę! Firanka też ma oczy!",
			],
			"fined": [
				"Mam cię! Oddawaj, a dzielnicowy już wypisuje.",
				"Daleko nie uciekłeś. Mandacik i do widzenia.",
			],
			"lost": [
				"Uciekaj, uciekaj! Ja i tak miałem to wyrzucić!",
				"Uff... Kolana już nie te. Następnym razem!",
			],
		},
	},
	&"dog": {
		"name": "Burek",
		"look": {"top": Color("8a6238"), "dog": true},
		"lines": {
			"greet": [
				"Hau!",
				"Wrrr...",
				"Hau? (patrzy na reklamówkę)",
				"Wrr... (ziewa w połowie)",
			],
			"chase": [
				"HAU HAU HAU!",
				"WRRRAU!",
				"HAU! (to chyba było przekleństwo)",
			],
			"lost": [
				"Hau... (wraca do budy)",
				"Wrr... (udaje, że sam tak chciał)",
			],
		},
	},
	&"halina": {
		"name": "Pani Halina",
		"look": {"top": Color("7d5a94"), "legs": Color("4b4b52"), "hair": Color("c9c4bb"), "bun": true},
		"lines": {
			"greet": [
				"Ja nic nie mówię, ale Kowalska znowu nową firankę ma.",
				"Widziałam cię wczoraj za przystankiem. Wszystko widziałam.",
				"Kury mi nie widziałeś? Ruda taka, z charakterem.",
				"Ja nie plotkuję. Ja informuję, tylko szybciej niż radio.",
				"Firanka sama mi się odsunęła. Trzeci raz dzisiaj.",
				"Nie pytam, skąd wracasz. Powiedz tylko, z kim i o której.",
				"Lornetkę mam do ptaków. Akurat szedłeś jak bocian.",
				"Nikomu nie powiem. Najwyżej w sklepie i na przystanku.",
				"Sołtys ma nowe buty. Chodnika nie ma, a buty są.",
			],
		},
	},
	&"zdzisiek": {
		"name": "Pan Zdzisiek",
		"look": {"top": Color("4f6d8a"), "legs": Color("3b4a5c"), "hair": Color("7a5a3a"), "hat": Color("5b5b4a")},
		"lines": {
			"greet": [
				"Drewno samo się nie porąbie. Ja próbowałem czekać.",
				"Ciągnik stoi od marca. Ale jak ruszy, to zobaczysz.",
				"Za stodołą leży trochę butelek. Nie moje, bo puste.",
				"Ciągnik nie jest zepsuty. On odpoczywa, tak samo jak ja.",
				"Po naprawie zostały mi trzy śruby. Znaczy, że były zbędne.",
				"Płot się nie przewraca. On się kładzie, bo późno.",
				"Miałem to zrobić jutro, ale wczoraj też tak mówiłem.",
				"Sznurkiem naprawisz wszystko. A jak nie, to za krótki sznurek.",
				"Pogoda będzie. Jaka, to się okaże.",
			],
		},
	},
	&"soltys": {
		"name": "Sołtys Bogdan",
		"look": {"top": Color("8a8062"), "legs": Color("4a4238"), "hair": Color("4a3a2a"), "mustache": true},
		"lines": {
			"greet": [
				"Będzie nowy chodnik. Mówię to od trzech kadencji.",
				"Puszki zbierasz? Bardzo ekologicznie. Wpiszę do sprawozdania.",
				"W tym roku dożynki bez incydentów. Patrzę na ciebie.",
				"Droga jest równa. To auta mają krzywe koła.",
				"Mamy strategię rozwoju wsi. Leży pod szafą, żeby się nie kiwała.",
				"Był inwestor. Zapytał o drogę i pojechał.",
				"Zebranie w piątek. Obecność obowiązkowa, sens dowolny.",
				"Nie obiecuję, że zrobię. Obiecuję, że obiecam.",
				"Turyści pytali o zabytki. Pokazałem im ciebie na ławce.",
			],
		},
	},
	&"jadzia": {
		"name": "Babcia Jadzia",
		"look": {"top": Color("a85f6e"), "legs": Color("55434a"), "hair": Color("5b7f6a"), "scarf": true},
		"lines": {
			"greet": [
				"Chudy taki. Zjadłbyś coś, a nie tylko pił.",
				"Mój świętej pamięci Staszek też tak chodził. Zygzakiem.",
				"Pomodlę się za ciebie. Za tamtego Mietka też, ale krócej.",
				"Zjedz rosołu. Na kaca, na katar i na głupotę. Na głupotę dwa talerze.",
				"Za moich czasów puszek nie było. Człowiek potykał się o butelki.",
				"Czapkę załóż. Jak rozumu nie ma, to niech chociaż będzie ciepło.",
				"Mam ciasto z niedzieli. Nie powiem której.",
				"Staszek też wyszedł tylko po chleb. Wrócił w środę, bez chleba.",
				"Kawaler? Nie dziwię się, ale się modlę.",
			],
		},
	},
}
