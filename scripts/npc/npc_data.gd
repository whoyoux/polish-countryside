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
			"scratch_sold": [
				"Drap, drap. Tylko nie po ladzie.",
				"Ostatni, co wygrał, już tu nie przychodzi. Bo go stać.",
				"Zdrapka na szczęście. Szczęście w cenie.",
			],
			"scratch_lost": [
				"Ojej. Jaka szkoda. Następną?",
				"Nie ten sklep, nie ten dzień, nie ta ręka.",
				"Pustą proszę do kosza. Nie, nie do reklamówki.",
			],
			"scratch_won": [
				"No proszę, komuś się przyfarciło. Nie przyzwyczajaj się.",
				"Wygrana! Zaraz sprawdzę, czy to nie pleśń.",
			],
			"scratch_flask": [
				"FLASZKA?! Kto te zdrapki drukował?! Masz, i nikomu ani słowa.",
				"Cała flaszka. Dwadzieścia lat tu stoję i nic, a ty z ulicy...",
			],
			"event_rain": [
				"Wycieraj buty! Dwa razy! I nie kap mi na bułki!",
				"Leje jak z cebra. Cebry też mam, po dwanaście złotych.",
			],
			"event_strike": [
				"Śmieciarze strajkują. Pierwszy raz w życiu cieszę się na twój widok.",
				"Zbieraj te puszki, zbieraj. Dziś jesteś służbą komunalną.",
			],
			"event_blackout": [
				"Prądu nie ma. Piwo ciepłe, światło ze świeczki. Prawie randka.",
				"Kiełbasa za pół ceny. Bierz, zanim sama wyjdzie.",
				"Kasa nie działa, więc liczę w pamięci. Na moją korzyść.",
			],
			"event_promo": [
				"Promocja! Drukarka się pomyliła, a ja nie umiem tego cofnąć.",
				"Tylko dziś taniej. Nie pchaj się, i tak jesteś sam.",
			],
			"no_money": [
				"Za ładne oczy nie daję. Zeszyt mam, ale syna też mam.",
				"Brakuje ci. Idź pozbieraj puszki, rower też ma kosz.",
				"Dobre chęci przyjmuję w poniedziałki. Dzisiaj tylko gotówka.",
				"To jest guzik. Od koszuli. Twojej.",
				"Kartą? Chyba rowerową.",
			],
			"debt_take": [
				"Zapisuję. Do jutra do czternastej, i nie mów, że zegarka nie masz.",
				"Dycha dla ciebie, dwanaście dla mnie. Matematyka wiejska.",
			],
			"debt_no": [
				"Zeszyt pęka w szwach. Najpierw oddaj, potem gadaj.",
				"Więcej nie zapiszę. Seba już się rozgrzewa.",
			],
			"debt_paid": [
				"Skreślam. Aż mi się ręka trzęsie, tak rzadko to robię.",
				"No proszę, honorowy człowiek. Seba będzie zawiedziony.",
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
			"event_rain": [
				"Notes mi rozmókł. Masz dziś szczęście, obywatelu.",
				"Kto tu jest? A, to ty. Albo słup.",
			],
			"event_inspection": [
				"Kontrola jest z gminy, więc dziś udaję, że pracuję.",
				"Ten w kamizelce wszystko zapisuje. Mnie też, więc bez głupot.",
			],
			"fine": [
				"Spożywanie w miejscu publicznym. Mandacik.",
				"Slalom na prostej drodze? To będzie mandat.",
				"Stał pan w miejscu niedozwolonym. Znaczy, leżał.",
				"Mandat jest jak chodnik od sołtysa. Tyle że prawdziwy.",
				"Tłumacz się, tłumacz. Zapiszę: „bełkot, dwie strony”.",
			],
			"shout_drinking": [
				"Halo! Z tym piwem! Stać!",
				"Ej, co pijemy? Stój, sprawdzę etykietę!",
				"Stój, policja! Puszka na ziemię, ręce na widoku!",
			],
			"shout_drunk": [
				"Te, wężyk! Stój prosto! Albo chociaż stój!",
				"Stać! Obaj! A, to jeden.",
				"Proszę się zatrzymać! Domek też niech się zatrzyma!",
			],
			"shout_stolen": [
				"Stać! Ten kaloryfer ma jeszcze ciepłą wodę!",
				"Halo! Skąd ten złom? Tylko nie mów, że z drzewa!",
				"Stój! Rynna sama od domu nie odchodzi!",
			],
			"shout_reported": [
				"Stać! Pani Halina podała mi rysopis, wagę i zapach!",
				"Jest donos, jest pościg! Stój!",
			],
			"sniff_found": [
				"Aromaterapia? Konfiskuję. Aromat też.",
				"Bimbrownia! Zabieram dowody. Wszystkie trzy litry.",
			],
			"sniff_nothing": [
				"Coś tu pachnie. Pewnie kapusta. Ładna plandeka.",
				"Hm. Nos mi mówi jedno, a oczy, że to namiot.",
			],
			"took_cart": [
				"Wózek jedzie na komisariat. Jako dowód. I bo ma dobre kółka.",
				"Kradzione na kółkach? Konfiskuję razem z kółkami.",
			],
			"took_scrap": [
				"To zabieram. Właściciel już dzwonił. Trzy razy.",
				"Złom wraca do domu. Ty też mógłbyś.",
			],
			"lost": [
				"Uff... Sekunda... Buty służbowe obcierają.",
				"Wsiąkł. W notesie napiszę, że to był dzik.",
				"I gdzie on polazł? Nieważne, i tak kończę o czwartej.",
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
			"bell": [
				"Kto tam szarpie za sznur?! Msza jest w niedzielę!",
				"To dzwon, nie dzwonek do drzwi! Już dzwonię po dzielnicowego!",
			],
			"angry": [
				"Siódme: nie kradnij. To ta krótka rada, łatwa do zapamiętania.",
				"Najpierw spowiedź. Weź kanapki, bo to potrwa.",
			],
			"friendly": [
				"Zaczynam wierzyć w ciebie. A ja mam wprawę w wierzeniu.",
				"Gdyby nie zapach, byłbyś wzorem dla młodzieży.",
			],
			"saw": [
				"Synu! Góra widzi! I ja też widzę!",
				"Odłóż to, bo zadzwonię! Dzwonem!",
			],
			"gift": [
				"Masz z tacy. Pan Bóg zapłacił z góry.",
				"Weź parę groszy. To pożyczka na wieczność.",
			],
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
			"birthday_gift": [
				"Pamiętałeś! Trzymaj piwo. Moje, uczciwie znalezione.",
				"Aż mi się łezka zakręciła. Masz, wypij za mnie. Ja wypiję za ciebie.",
			],
			"event_birthday": [
				"Czterdzieste piąte urodziny. Trzeci raz, bo się spodobały.",
				"Dziś jestem dobrym człowiekiem. Jutro wracamy do interesów.",
				"Tort był. Teraz go nie ma. Wszystkiego najlepszego dla mnie.",
			],
			"beaten": [
				"Eee, ja ją pierwszy zauważyłem!",
				"Młode to, szybkie, bez szacunku.",
				"Ja się dopiero schylałem! To trwa, kolano mam zabytkowe.",
				"Falstart! Ja jeszcze myślałem!",
			],
			"spotted": [
				"Co się gapisz? Ja tylko przechodziłem!",
				"Ja do reklamówki? Ja sznurówkę wiązałem. Twoją.",
				"Dobra, dobra, już idę! Spacer to nie przestępstwo!",
				"O, nie śpisz. No to nic, przyjdę później.",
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
			"talk": [
				"Garnki? Nie kupuję. A z czego te garnki?",
				"Panie, a ten węgiel po ile teraz? Bo ja pamiętam po czterysta.",
				"Ankieta? O płotach? No, o płotach to ja mogę długo.",
				"Teściowa przyjeżdża w sobotę. Mówię panu, żeby ktoś wiedział.",
				"Kaloryfer nowy założyłem. Żeliwny, trzydzieści lat postoi!",
				"Pan nie jest z gazowni? Szkoda, bo właśnie coś czuję.",
			],
			"talk_end": [
				"No nic, zupa stygnie. Do widzenia!",
				"Zaraz, coś mi tu ciągnie po nogach...",
			],
		},
	},
	# Syn pani Magdy, sciaga dlugi z zeszytu.
	&"son": {
		"name": "Seba od Magdy",
		"roaming": true,
		"look": {"top": Color("2f4f8a"), "legs": Color("2f4f8a"), "hair": Color("4a3a2a"), "model": &"zul_dres"},
		"lines": {
			"greet": [
				"Ej! Mama mówi, że jesteś w zeszycie!",
				"Termin minął! Stój, bo mi się dresik poci!",
			],
			"collected": [
				"I po co było biegać? Mama pozdrawia.",
				"Rozliczone. Paragonu nie będzie.",
			],
			"took_cart": [
				"Kasy nie masz? To wózek. Mama się ucieszy, bo jej z parkingu zginął.",
			],
			"lost": [
				"Dobra, idę, serial się zaczyna! Ale wrócę!",
			],
		},
	},
	&"gardener": {
		"name": "Pan Henio z działek",
		"roaming": true,
		"look": {"top": Color("6d7f4a"), "legs": Color("4a4238"), "hair": Color("c9c4bb"), "hat": Color("d9c27a"), "model": &"zul_sweter"},
		"lines": {
			"greet": [
				"Moje ogórki! Stój, bo zagrabię!",
				"Złodziej na działkach! Statut tego zabrania!",
				"Ja cię widzę! Te grabie mają dwanaście zębów!",
			],
			"caught": [
				"Zagrabione. Następnym razem użyję szpadla.",
				"Won za bramę! I zamknij, bo sarny wejdą.",
			],
			"lost": [
				"Uciekł. Pomidory by tak rosły, jak on biega.",
				"Dobra, wracam do kompostu. On mnie rozumie.",
			],
		},
	},
	&"watchman": {
		"name": "Stróż Lucjan",
		"roaming": true,
		"look": {"top": Color("3f4a3a"), "legs": Color("2f332c"), "hair": Color("7a7468"), "hat": Color("2f332c"), "model": &"zul_waciak"},
		"lines": {
			"greet": [
				"Kto tam? Poświecę! O, żywy!",
				"Stać! Zakład nieczynny, ale kradzież też!",
				"Od trzydziestu lat nikt tu nie przyszedł i ty też nie przyjdziesz!",
			],
			"caught": [
				"Złom jest państwowy. Państwa nie ma, ale złom jest.",
				"Do widzenia. Wpiszę cię do zeszytu wejść i wyrzuceń.",
			],
			"lost": [
				"Pewnie kuna. Duża kuna w kurtce.",
				"Baterie słabe, oczy słabsze. Idę dalej.",
			],
		},
	},
	&"guest": {
		"name": "Wujek Rysiek",
		"roaming": true,
		"look": {"top": Color("2b2b33"), "legs": Color("2b2b33"), "hair": Color("5a4a3a"), "mustache": true, "model": &"zul_marynarka"},
		"lines": {
			"greet": [
				"Gorzko! Gorzko! A nie, to ogórek.",
			],
			"suspicious": [
				"A ty to z której strony? Bo ja znam obie.",
				"Czekaj, czekaj. Ty jesteś od cioci Krysi? Cioci Krysi nie ma.",
			],
			"thrown_out": [
				"Nikt cię tu nie zna! I kiełbasę masz w kieszeni!",
				"Za drzwi! Prezentu nie było, kotleta nie będzie!",
			],
		},
	},
	&"fan": {
		"name": "Kibic Orła",
		"roaming": true,
		"look": {"top": Color("b3282d"), "legs": Color("3a3f55"), "hair": Color("4a3a2a"), "hat": Color("ece7da")},
		"lines": {
			"greet": [
				"Sędzia kalosz! A ja mam drugi do pary!",
			],
		},
	},
	&"footballer": {
		"name": "Napastnik Orła",
		"roaming": true,
		"look": {"top": Color("d0342c"), "legs": Color("ece7da"), "hair": Color("4a3a2a")},
		"lines": {
			"greet": [
				"Podaj! Albo nie, zapalę.",
			],
		},
	},
	&"footballer_guest": {
		"name": "Obrońca gości",
		"roaming": true,
		"look": {"top": Color("2f5a8a"), "legs": Color("26262a"), "hair": Color("8a6a4a")},
		"lines": {
			"greet": [
				"My tu tylko na trzy punkty i kiełbasę.",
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
			"angry": [
				"Ja z tobą nie rozmawiam. Znaczy, już skończyłam. Złodziej!",
				"Fuchy nie ma. Kurę mam, zaufania nie mam.",
				"Cała wieś już wie. Zadbałam o to.",
			],
			"friendly": [
				"O, mój ulubieniec! Chodź, powiem ci, co u Kowalskiej.",
				"O tobie mówię tylko dobrze. I tylko połowę.",
			],
			"saw": [
				"Widziałam! Wszystko widziałam! Idę to komuś powiedzieć!",
				"Oho! Złodziej w biały dzień! Pałka się ucieszy!",
			],
			"gift": [
				"Bułkę weź, bo wyglądasz jak dowód rzeczowy.",
				"Masz bułkę. I opowiadaj, co słychać.",
			],
			"snitched": [
				"Panie władzo! To ten! Tam poszedł, zygzakiem!",
				"Zapisuje pan? Bo ja mam wszystko z godzinami.",
			],
			"bribed": [
				"Ja? Ja nic nie widziałam. Słońce mi świeciło.",
				"Pięć złotych? Pamięć już nie ta. Co mówiłeś?",
			],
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
			"job_offer": [
				"Kura mi zwiała! Ruda, złośliwa, wabi się Grażyna. Złap i przynieś, zapłacę.",
				"Grażyna znowu w długą. Podejdź do niej na kucaka, bo ucieka przed dorosłymi.",
				"Przynieś mi kurę. Rudą. Innych nie łap, bo sołtys swoje policzył.",
				"Kura uciekła, a rosół w niedzielę. Jej o tym nie mów.",
			],
			"job_wait": [
				"Grażyny dalej nie ma. Jajek też nie ma. Widzisz związek?",
				"Nie goń jej jak autobus. Kucnij i idź pomalutku.",
				"Widziałam przez lornetkę, jak przed tobą ucieka. Cała wieś widziała.",
				"Bez kury nie ma pieniędzy. Pióro się nie liczy.",
			],
			"job_done": [
				"Grażynka! Gdzieś ty była, latawico? A tobie dziękuję.",
				"Masz tu pieniądze. Podrapała cię? Ona tak wita.",
				"Cała i zdrowa. Kura, bo ty to różnie.",
				"Trzymaj. I nikomu nie mów, ile dałam. Sama powiem.",
			],
			"job_rest": [
				"Grażyna siedzi w domu i ma karę. Zajrzyj później.",
				"Na razie kura jest. Znając ją, to do wieczora.",
				"Płot załatany sznurkiem od Zdziśka. Daję mu godzinę.",
				"Patrzy na furtkę. Przyjdź później, ona coś kombinuje.",
			],
		},
	},
	&"zdzisiek": {
		"name": "Pan Zdzisiek",
		"look": {"top": Color("4f6d8a"), "legs": Color("3b4a5c"), "hair": Color("7a5a3a"), "hat": Color("5b5b4a")},
		"lines": {
			"angry": [
				"Od moich rzeczy z daleka. Siekierę przeliczyłem.",
				"Tobie to nawet drewna nie dam ukraść.",
			],
			"moonshine": [
				"O matko. Widzę ciągnik. Widzę dwa ciągniki! Biorę.",
				"Dobre. Łzy same lecą. To znaczy, że dobre.",
			],
			"set_dog": [
				"Burek! Bierz go! Tego od rynien!",
				"Burek, kolacja idzie! O, tam!",
			],
			"friendly": [
				"Siadaj, posiedzimy. Robota nie zając, zajęcy też nie ma.",
				"Z tobą to nawet ciągnik lepiej stoi.",
			],
			"saw": [
				"Ej! To chyba nie twoje! Tak patrzę i nie twoje!",
				"Widzę cię! Wstać mi się nie chce, ale widzę!",
			],
			"gift": [
				"Trzymaj piwko. Żona liczy, ale ja liczę szybciej.",
				"Masz, wypij za zdrowie ciągnika.",
			],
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
			"event_strike": [
				"Strajkują, bo robota śmierdzi. Ja strajkuję od osiemdziesiątego szóstego.",
			],
			"job_offer": [
				"Drewno leży, siekiera leży, ja też zaraz się położę. Pieniek jest przy stodole.",
				"Porąbiesz, dostaniesz małpkę. Siekiera tępa, ale ty też nie z tych ostrych.",
				"Dziesięć klocków przy stodole. Palców też masz dziesięć. Pilnuj, żeby się zgadzało.",
				"Zima idzie, a drewno w całości. Rąb, ja dopilnuję z krzesła.",
			],
			"job_wait": [
				"Samo się dalej nie rąbie. Sprawdzałem przed chwilą.",
				"Słucham i nie słyszę. Siekiera ma robić łup.",
				"Pieniek jest przy stodole. To ten niski, co nie zadaje pytań.",
				"Po pijaku rąb śmiało, tylko celuj trzeźwo.",
			],
			"job_done": [
				"No, równiutko. Jak na ten stan, to nawet pięknie.",
				"Małpka się należy. Żonie nie mów. Mojej.",
				"Szybko poszło. Ja bym to robił do Wielkanocy.",
				"Jakbym miał medal, to bym go sprzedał i kupił ci drugą.",
			],
			"job_rest": [
				"Na razie narąbane. Teraz drewno odpoczywa, ja też.",
				"Przyjdź później, klocki jeszcze rosną.",
				"Nie ma co rąbać. Stodoły nie ruszaj, trzyma się na słowo honoru.",
				"Fucha była, fuchy nie ma. Taka gospodarka.",
			],
		},
	},
	&"soltys": {
		"name": "Sołtys Bogdan",
		"look": {"top": Color("8a8062"), "legs": Color("4a4238"), "hair": Color("4a3a2a"), "mustache": true},
		"lines": {
			"angry": [
				"W sprawozdaniu jesteś w rubryce „straty”.",
				"Dla ciebie urząd dziś nieczynny. Jutro też.",
			],
			"friendly": [
				"Mój człowiek! Jak zbuduję chodnik, to nazwę go twoim imieniem.",
				"Na takich jak ty stoi gmina. Chwieje się, ale stoi.",
			],
			"saw": [
				"Kradzież mienia! I to w roku wyborczym!",
				"Zanotowałem! Tylko nie mam przy sobie długopisu!",
			],
			"gift": [
				"Masz parę groszy z funduszu na drobne nieporozumienia.",
				"Zapomoga gminna. Podpisu nie trzeba, śladu też.",
			],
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
			"event_harvest": [
				"Dożynki! Jedz, pij, a kto mi pomoże z robotą, temu dorzucę piątaka.",
				"Wieniec sam plotłem. To znaczy sam patrzyłem.",
			],
			"job_offer": [
				"Dożynki idą! Powieś cztery plakaty: sklep, przystanek, kościół, stodoła. Płacę z funduszu.",
				"Cztery plakaty, cztery miejsca. Krzywo może być, byle wszędzie tak samo.",
				"Promocja wsi! Plakat na sklepie, przystanku, kościele i stodole. Internet mamy, ale nie działa.",
				"Masz plakaty i taśmę. Taśma jest gminna, ma wrócić.",
			],
			"job_wait": [
				"Plakaty same nie wiszą. Radni próbowali to przegłosować.",
				"Sklep, przystanek, kościół, stodoła. Jak zapomnisz, to mnie też się zdarza.",
				"Bez plakatów nikt nie przyjdzie. Z plakatami też, ale będzie dokumentacja.",
				"Do raportu potrzebuję czterech. Trzy to już jest afera.",
			],
			"job_done": [
				"Pięknie wisi. Wstęgi nie mam, ale przetnę taśmę.",
				"Podpisz tutaj. I tutaj. Krzyżyk wystarczy. Oto wynagrodzenie.",
				"Frekwencja będzie rekordowa. Dwanaście osób, jak nie będzie padać.",
				"Rozliczone. W papierach jesteś agencją reklamową.",
			],
			"job_rest": [
				"Kampania trwa. Czekamy na efekty, zwykle jedną kadencję.",
				"Budżet wyczerpany. Był na cztery plakaty.",
				"Przyjdź później, drukarka w gminie stygnie.",
				"Teraz nic nie mam. Mogę ci najwyżej coś obiecać.",
			],
		},
	},
	&"jadzia": {
		"name": "Babcia Jadzia",
		"look": {"top": Color("a85f6e"), "legs": Color("55434a"), "hair": Color("5b7f6a"), "scarf": true},
		"lines": {
			"angry": [
				"Staszek też kradł. Ale mnie serce, a nie rynnę.",
				"Wstyd, chłopcze. Dziś bez zakupów i bez rosołu.",
			],
			"friendly": [
				"Moje słoneczko! Trochę śmierdzące, ale moje.",
				"Powiedziałam księdzu, że jesteś dobry chłopak. Kaszlał długo.",
			],
			"saw": [
				"A co to się robi? Odłóż, bo Staszkowi powiem! Świętej pamięci!",
				"Oj, oj, oj. Dopiszę cię do wieczornej modlitwy, na czerwono.",
			],
			"gift": [
				"Masz kiełbaski, bo wiatr cię porwie.",
				"Jedz, jedz. Chudych nawet w niebie nie poznają.",
			],
			"mushrooms_good": [
				"Śliczne! Do słoika pójdą. Proszę, zarobiłeś uczciwie, aż dziwne.",
				"O, i nierobaczywe. Będzie zupa na trzy dni.",
			],
			"mushrooms_bad": [
				"Otruć mnie chcesz?! Jeden z nich to halucynek! Wyrzuć!",
				"Po takim Staszek trzy dni był czajnikiem. Zabieraj to!",
			],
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
			"event_harvest": [
				"Pajdę zjedz, póki dają. Smalec mój, ogórek sąsiadki, wstyd wspólny.",
			],
			"event_rain": [
				"Czapkę byś włożył, bo zmokniesz! A ja mam parasol. Jeden.",
				"W kolanach mnie łamało od wtorku. Kolana nie kłamią.",
			],
			"job_offer": [
				"Wnuczek przyjeżdża. Przynieś od Magdy dwie bułki i kiełbasę, oddam z górką.",
				"Nogi już nie te. Dwie bułki i kiełbasa, tylko nie nadgryziona.",
				"Skocz do sklepu po dwie bułki i kiełbasę. Piwa nie dopisuj, czytać umiem.",
				"Staszek po chleb szedł trzy dni. Ty przynieś dwie bułki i kiełbasę jeszcze dziś.",
			],
			"job_wait": [
				"Dwie bułki i kiełbasa, słoneczko. Zapisz sobie na ręce.",
				"Kiełbasę czuję, ale to chyba z twojej kurtki. Idź do Magdy.",
				"Bułki mają być dwie, a nie jedna i wspomnienie po drugiej.",
				"Bez zakupów ciasta nie dam. Z zakupami też nie, ale zapłacę.",
			],
			"job_done": [
				"Złote dziecko. Masz, i kup sobie szalik.",
				"Wszystko jest, i nawet nienadgryzione. Cud, powiem księdzu.",
				"Trzymaj pieniążki. Tylko nie na głupoty. Na inne głupoty.",
				"Staszek by cię polubił. Też nic nie mówił, tylko się chwiał.",
			],
			"job_rest": [
				"Lodówka pełna, aż światełko zgasło. Przyjdź później.",
				"Na razie mam wszystko. Oprócz spokoju.",
				"Wnuczek je. Jak skończy, to cię zawołam.",
				"Później, słoneczko. Teraz mam serial.",
			],
		},
	},
	# Chodzi po wsi tylko w dniu kontroli z gminy (Inspector).
	&"inspector": {
		"name": "Inspektor Paragraf",
		"roaming": true,
		"look": {"top": Color("d9762b"), "legs": Color("4b4b52"), "hair": Color("8d8a84"), "mustache": true},
		"lines": {
			"greet": [
				"Proszę nie przeszkadzać. Kontroluję, czy jest co kontrolować.",
				"Ławka: jedna. Zgodna z planem. Obywatel na ławce: poza planem.",
				"Mam formularz na wszystko. Na pana też, w trzech kopiach.",
				"W tabelce jest rubryka „żul”. Proszę się podpisać.",
			],
			"report": [
				"Panie władzo! Tutaj! Obywatel naraża statystyki!",
				"Mam go! Paragraf czwarty, ustęp „chlanie”!",
				"Halo, policja! Proszę tu, bo mi się skończył długopis!",
			],
		},
	},
}
