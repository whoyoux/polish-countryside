# Jak zbudowany jest kod

## Zasada działania sieci

Jeden z graczy jest gospodarzem, reszta łączy się z nim. Każdy komputer buduje ten sam świat sam, a przez sieć idą tylko zmiany.

- **Ruch:** każdy gracz liczy swoją postać i wysyła jej stan. Pozostałe postaci na ekranie to kukiełki, które płynnie podążają za odebranym stanem.
- **Przedmioty:** o tym, kto trzyma przedmiot, decyduje gospodarz. Lot i upadek liczy ten, kto ostatnio go trzymał, a reszta to odtwarza.
- **Wspólny stan gry** (punkty, czas, zadania): ma go trzymać gospodarz. Goście wysyłają prośby, gospodarz rozsyła wynik.
- **Dołączanie w trakcie gry:** nowy gracz musi dostać aktualny stan. Każda nowa rzecz w świecie potrzebuje więc wiadomości ze stanem początkowym, tak jak `sync` w `items.gd`.
- Wiadomości przechodzą przez `Net`, a nie przez węzły świata, bo dołączający gracz nie ma jeszcze świata.

## Gdzie co jest

| Pliki | Co robią |
|---|---|
| `scripts/core/main.gd` | Przełącza menu i świat, obsługuje parametry uruchomienia (lista na górze pliku) |
| `scripts/core/net.gd` | Sesja, lista graczy, wiadomości |
| `scripts/core/steam_service.gd` | Konto Steam, lobby, zaproszenia |
| `scripts/core/voice.gd` | Czat głosowy |
| `scripts/core/settings.gd`, `settings_options.gd` | Ustawienia i ich zapis |
| `scripts/core/music.gd`, `game_sound.gd` | Muzyka i dźwięki w miejscu zdarzenia ([dzwiek.md](dzwiek.md)) |
| `scripts/player/player.gd` | Ruch, kamera, podnoszenie i rzucanie, kukiełki |
| `scripts/player/view_hands.gd` | Ręce lokalnego gracza w kadrze: reklamówka z prawdziwą liczbą puszek, picie, jedzenie, siekiera, rączka wózka, kopiąca noga. Pozę zatrzymuje `--hands=sip:0.7` |
| `scripts/items/` | Przedmioty i ich synchronizacja |
| `scripts/world/world.gd`, `field.gd` | Świat gry i testowa polana, na której działają testy ruchu i przedmiotów |
| `scripts/world/effects.gd`, `scripts/gameplay/life_effects.gd` | Drobinki (kurz, monety, wióry, pióra, dym) i miejsca, w których się pojawiają. Wszystkie naraz pokazuje `--show-effects` |
| `scripts/ui/` | Menu, HUD, pauza i wspólny wygląd (`ui_kit.gd`). Jak mają wyglądać ekrany, opisuje [interfejs.md](interfejs.md) |
| `scripts/ui/parts/` | Gotowe części interfejsu: cena, kupon, strona gazetki, przycisk, rysunki towaru. Wszystkie naraz pokazuje `--menu-screen=parts` |
| `scripts/ui/drunk_view.gd`, `assets/shaders/` | Obraz po pijaku, na kacu i przy trzeźwieniu: warstwa nad światem, a pod cenówkami |
| `scripts/ui/transition.gd`, `scripts/world/intro.gd`, `scripts/ui/first_steps.gd` | Droga z lobby do wsi: kartki zasłaniające ekran, lot nad wsią i podpowiedzi na pierwszą minutę. Do testów i zrzutów są wyłączone, włącza je `--show-off` |
| `scripts/ui/menu/` | Ekrany menu głównego, `menu.gd` tylko je przełącza |
| `scripts/village/`, `scripts/npc/` | Mapa wsi i postacie. Miejsca na mapie (puszki, śmietniki, lada, start) znajduje się po grupach |
| `scripts/characters/character_model.gd` | Składa model postaci ze wspólnymi animacjami. `npc.gd` bierze go po id postaci albo po polu `model` z `npc_data.gd` |
| `scripts/gameplay/life.gd` | Puszki, sklep, picie i stan graczy w świecie gry i przez sieć |
| `scripts/gameplay/day_cycle.gd`, `scrap.gd`, `rival.gd`, `station.gd`, `cart.gd`, `guard_dog.gd`, `vow.gd` | Części rozgrywki podłączone do `Life`: dzień z flaszką, złom, Mietek (też złodziej), komisariat z izbą wytrzeźwień, wózek, pies, umowa z księdzem. Nowa część to klasa dziedzicząca po `LifeModule` |
| `scripts/gameplay/residents.gd` | Plan dnia mieszkańców, świadkowie kradzieży, donosy pani Haliny i opinia o graczu |
| `scripts/gameplay/gestures.gd`, `scripts/player/gesture_pose.gd`, `scripts/ui/emote_wheel.gd` | Gesty: zasady i reakcje mieszkańców, pozy oraz kółko pod klawiszem. Kółko na zrzucie otwiera `--gesture-wheel=0..4` |
| `scripts/gameplay/slapstick.gd`, `scripts/player/ragdoll_pose.gd` | Kopniak i wywrotka po pijaku. O trafieniu decyduje gospodarz, a szmacianą lalkę każdy liczy sam z tych samych liczb, więc wygląda tak samo |
| `scripts/gameplay/den.gd`, `haul.gd`, `heist.gd` | To, co robi się razem: melina ze sprzętem, kumpel w wózku, skok we dwóch |
| `scripts/gameplay/cart_shop.gd`, `race.gd`, `moonshine.gd` | Ulepszenia wózka, wyścigi i bimbrownia w melinie |
| `scripts/village/outskirts.gd`, `places_west.gd`, `places_east.gd` | Melina i nowe końce wsi: działki i wysypisko na zachodzie, remiza, boisko, PGR i stacja na wschodzie. Wzdłuż drogi mapa sięga do `EDGE_X` |
| `scripts/gameplay/property_guard.gd`, `allotments.gd`, `watchman.gd` | Strażnik terenu i dwaj, którzy z niego korzystają: działkowiec z grabiami i stróż z latarką |
| `scripts/gameplay/train.gd`, `wedding.gd`, `match_day.gd` | Pociąg, impreza w remizie i mecz o stałych porach. Miejsca z meta `event` zapełnia `Life.fill_event()` |
| `scripts/gameplay/mushrooms.gd`, `debt.gd`, `finale.gd` | Grzyby z halucynkami, zeszyt u Magdy z Sebą, ławka i wybory na Króla Żuli (ekran: `scripts/ui/finale_page.gd`) |
| `scripts/village/outskirts.gd` | Miejsca dobudowane do wsi poza `village.gd` |
| `scripts/npc/walker.gd`, `village_nav.gd` | Chodzenie postaci po wsi, liczone u gospodarza |
| `scripts/npc/officer.gd`, `officer_rules.gd` | Dzielnicowy: obchód, pościg i mandat (`LifeModule`) oraz same zasady tego, co widzi |
| `scripts/gameplay/day_event.gd`, `day_events.gd` | Zdarzenie dnia: treść, losowanie i wpływ na zasady (`DayEvent`) oraz sieć i poczęstunki (`DayEvents`, `LifeModule`) |
| `scripts/village/nature.gd` | Zieleń: gatunki drzew, krzaki, łąka i staw. Miejsca drzew wybierają `village.gd` i `outskirts.gd`. To, czym może ruszać wiatr, jest w grupie `leaves` |
| `scripts/village/roadside.gd` | Pobocze, rów z przepustami, łaty na asfalcie, znaki, tablice z nazwą wsi, hydrant i słup ogłoszeniowy. Przystanek i słupy z drutami są w `village.gd` |
| `scripts/village/daylight.gd`, `assets/shaders/village_sky.gdshader` | Pora dnia: słońce, niebo, mgła, latarnie i telewizory w oknach. Liczy wszystko z godziny i `gloom` (chmury), a kolory są w tabeli `HOURS`. Do zrzutów służy `--hour=20.5` |
| `scripts/gameplay/weather.gd`, `scripts/village/wind.gd` | Pogoda dnia (`Weather`): mgła, wiatr, deszcz z tęczą i upał. Siła zjawisk wynika z dnia i godziny (`now_at`), więc nic nie idzie przez sieć. `wind.gd` rusza zielenią z grupy `leaves`. Do zrzutów służy `--weather=1` |
| `scripts/village/clouds.gd`, `laundry.gd` | Chmury i pranie na wietrze. Tylko do patrzenia, są też w tle menu |
| `scripts/gameplay/bus.gd`, `village_cat.gd`, `wildlife.gd` | PKS według rozkładu (`RUNS`), kot Puszek i ptaki. Położenie autobusu, kota i bociana wynika z samej godziny, więc nic nie idzie przez sieć. Wróble każdy komputer liczy sobie |
| `scripts/characters/wear.gd`, `scripts/gameplay/wardrobe.gd`, `scripts/ui/wardrobe_page.gd` | Ciuchy z wysypiska: lista dodatków, zapis szafy gracza i ubieranie modelu (`Wear`), skąd się biorą i kto co ma na sobie (`Wardrobe`, `LifeModule`) oraz ekran w menu i przy lustrze w melinie |
| `scripts/gameplay/bells.gd` | Zegar na wieży, bicie w południe i o 18:00 oraz sznur od dzwonu, który budzi całą wieś |
| `scripts/gameplay/night_shift.gd` | Nocka w PGR co drugi dzień: zapisy pod bramą, ciężki złom niesiony we dwóch, korki, hałas, podział łupu |
| `scripts/gameplay/tractor.gd` | Ursus składany z części z nocki: wrak, miejsca dla czterech, jazda liczona u gospodarza, gaśnięcie i potrącenia |
| `scripts/core/save_game.gd` | Zapisy gry gospodarza w `user://saves`: jeden plik na rozgrywkę, z sumą kontrolną. Co się zapisuje, decydują `Life.to_save()` i `saved()` w modułach. W testach i na zrzutach wyłączone |
| `scripts/gameplay/barrow.gd` | Taczka ze złomowiska: kradzież, kto trzyma uchwyty, gubienie w nocy. Wożenie kumpla jest w `haul.gd` |
| `scripts/gameplay/busking.gd` | Gitara: gdzie leży, granie (gest `guitar` w `gestures.gd`), drobne od mieszkańców i kumpli. Utwór `busking` jest w `tools/audio/songs.py` |
| `scripts/gameplay/election.gd`, `election_rules.gd` | Wybory na sołtysa: kampania, kiełbasa, tabliczki, głosowanie w nocy i prawa. Wszystkie liczby są w `election_rules.gd`, ekran w `scripts/ui/election_menu.gd` |
| `scripts/gameplay/goat.gd` | Koza: sznurek, zjadanie puszek i tabliczek, koszenie łąki, pilnowanie przed Mietkiem. Szkielet i animacje modelu są od psa (`dog.py`) |
| `scripts/gameplay/gossip.gd` | Plotki o uczynkach z `ZulState.game_deeds`: świadek, roznoszenie i coraz bardziej przesadzone wersje |
| `scripts/gameplay/fishing.gd` | Ryby w stawie: zarzucanie, branie, zacięcie, co się trafia i sprzedaż pani Halinie |
| `scripts/gameplay/kickabout.gd` | Mecz graczy na boisku: gole, wynik na tablicy, bramkarze. Mecz Orła według zegara jest w `match_day.gd` |
| `scripts/gameplay/photos.gd`, `photo_rules.gd` | Zdjęcia do porannej gazetki. Gospodarz wybiera śmieszną chwilę, a zdjęcie każdy komputer robi sam drugą kamerą i zapisuje w `user://photos`. Punkty, podpisy i miejsce kamery są w `photo_rules.gd`. Do prób służy `--show-photo=hurl` |
| `scripts/village/yards.gd` | Podwórka: co stoi przy którym domu i jakie ma kolizje |
| `scripts/gameplay/odd_jobs.gd` | Fuchy przy tablicy sołtysa: płot, łąka i gnój, wspólna robota, jakość z paska i podział zapłaty |
| `scripts/gameplay/babble.gd` | Głosy mieszkańców (`Babble`). Każda kwestia z `life.subtitle` z imieniem postaci sama dostaje bełkot, który słyszą też inni. Nowa postać potrzebuje wpisu w `VOICES` |
| `scripts/gameplay/bus_trip.gd`, `town_rules.gd` | Kurs PKS-em do miasta: wsiadanie, jazda, kanar i powrót (`BusTrip`, `LifeModule`) oraz ceny i zajęcia w mieście bez sieci (`town_rules.gd`). Ekran miasta to `scripts/ui/town_menu.gd` |
| `scripts/gameplay/scratch_card.gd`, `scratching.gd` | Zdrapki u Magdy: szanse, cena i wypłata bez sieci (`scratch_card.gd`) oraz zakup przez sieć i kartonik w rękach kumpla (`Scratching`, `LifeModule`) |
| `scripts/ui/scratch_menu.gd`, `parts/scratch_foil.gd` | Ekran zdrapki, otwiera się sam, gdy gracz ma niezdrapaną (`ScratchMenu`), i srebrna farba schodząca pod kursorem (`ScratchFoil`) |
| `scripts/gameplay/chronicle_rules.gd`, `chronicle.gd` | Kronika wsi: tytuły za uczynki (`chronicle_rules.gd`) i rozsyłanie ich przez gospodarza (`Chronicle`, `LifeModule`). Stronę w gazetce rysują `parts/chronicle_page.gd` i `parts/chronicle_table.gd` w `scripts/ui/` |
| `scripts/gameplay/records.gd` | Rekordy na tym komputerze (`user://records.cfg`, a przy `--settings-path` plik obok tych ustawień). Ekran w menu to `scripts/ui/records_panel.gd` |
| `scripts/village/event_scene.gd`, `rain.gd` | Jak zdarzenie dnia wygląda we wsi. Na koniec dnia `EventScene` sama wszystko cofa |
| `scripts/npc/inspector.gd` | Inspektor z gminy, chodzi tylko w dniu kontroli i woła dzielnicowego |
| `scripts/quests/` | Fuchy od mieszkańców: treść i nagrody (`quest_data.gd`), zasady (`quest_log.gd`), gra i sieć (`quests.gd`, też `LifeModule`), kura i rekwizyty |
| `scripts/theft/` | Podkradanie puszek graczom: zasady klikania (`grab.gd`), gra i sieć (`theft.gd`, też `LifeModule`). Ostrzeżenie rysuje `scripts/ui/theft_hud.gd` |
| `scripts/dispute/` | Kłótnia o puszki: zasady kości i oczka (`dice.gd`, `cards.gd`, wspólne `table_game.gd`), gra i sieć (`dispute.gd`, też `LifeModule`), stół ze stawką (`dispute_table.gd`). Ekrany to `dispute_menu.gd` i `dispute_hud.gd` w `scripts/ui/` |
| `scripts/gameplay/` (reszta) | Same zasady i ceny, bez scen i sieci |
| `assets/models/`, `tools/models/` | Własne modele 3D i skrypty Blendera, z których powstają ([modele.md](modele.md)) |
| `tests/` | Testy uruchamiane przez `tools/check.sh`, nie trafiają do wydanej gry. Osobno działa `--test=perf` (`tests/game/perf_test.gd`): mierzy czas klatki w kilku miejscach i mówi, ile kosztuje każda część gry |

`Settings`, `SteamService`, `Net`, `UiSound` i `Voice` są dostępne z każdego skryptu (autoload).

## Jak coś dodać

- **Przedmiot:** nowy plik z klasą dziedziczącą po `Item` (wzór: `scripts/items/crate.gd`), wpis w `Items.make()` i miejsce na mapie w `Field.ITEMS`.
- **Zdarzenie dnia:** wpis w `EVENTS` w `day_event.gd` (nagłówek i zdanie do gazetki). Wpływ na zasady to metoda w `DayEvent`, o którą pyta reszta gry przez `life.events.today`, a wygląd to funkcja `_build_...` w `event_scene.gd`. Rzeczy zmieniane we wsi idą przez `_change()`, wtedy same wracają do normy. Postać skomentuje dzień, gdy w `npc_data.gd` ma temat `event_<id>`. Do prób służy `--day-event=<id>`.
- **Fucha:** wpis w `QUESTS` w `quest_data.gd`, tematy `job_offer`, `job_wait`, `job_done` i `job_rest` u zleceniodawcy w `npc_data.gd`, opis w `Quests.describe()`. Jeden zleceniodawca ma jedną fuchę. Robota, która polega na nowej czynności, potrzebuje jeszcze wpisu w `candidates()`, `hint_for()`, `use_target()` i `handle()` w `quests.gd`.
- **Czynność, przy której gracz stoi** (pojedynek, kradzież): moduł zwraca `true` z `is_busy(peer)`, a `Life` zatrzymuje gracza i chowa mu inne podpowiedzi. Zanim zaczniesz taką czynność, sprawdź u gospodarza `life.is_busy(peer)` dla obu stron. Pasek na wyczucie rysuje `TimingBar`.
- **Coś, co jeździ albo chodzi o stałej porze:** funkcja `where(time)` z sekundy dnia na miejsce, jak w `bus.gd`, `train.gd` i `village_cat.gd`. Wtedy wszyscy widzą to samo bez żadnych wiadomości. Postacie schodzą z drogi autobusowi, bo `Walker.danger` pokazuje kawałek, którym zaraz przejedzie.
- **Przewrócenie gracza:** u gospodarza `life.slapstick.trip(peer)`. Samo sprawdza, czy gracz może teraz upaść (nie w izbie, nie w wózku, nie przy kościach), i zabiera mu najwyżej jedną puszkę. Leżący ma `player.is_fallen()`.
- **Gest:** wpis w `Gestures.LIST` (kółko samo dzieli się na kawałki), poza w `GesturePose` dla innych graczy i w `ViewHands._gesture_pose()` dla własnych rąk, rysunek w `EmoteWheel`. Używaj lewej ręki, bo w prawej jest reklamówka.
- **Kara od dzielnicowego:** u gospodarza `life.station.warn(peer, &"zigzag")` daje pouczenie, a trzecie jednego dnia samo zamyka gracza w izbie na 5 minut. `life.station.lock_up(peer)` zamyka od razu. Gracz w izbie ma `zul.is_jailed()`, więc `can_act()` zwraca `false`.
- **Kradzież, którą ktoś może zobaczyć:** u gospodarza `life.residents.saw_crime(peer)`. Resztę (opinia, donos, dzielnicowy) robi `Residents`.
- **Chodząca postać:** jej kolizje muszą być pominięte przy budowie dróg (`nav.build` w `Life._host_tick`), inaczej zablokuje miejsce, w którym stała na początku.
- **Zajęcie w mieście:** wpis w `PLACES` w `town_rules.gd`, cena w `cost()`, powód odmowy w `refusal()`, wynik w `finish()`, a w `town_menu.gd` rysunek w `ART` i zdanie w `_about()`.
- **Rzecz, która ma przetrwać wyjście z gry:** w module `saved()` zwraca słownik, a `restore(data)` go wczytuje (domyślnie podaje go do `apply()`). Bez numerów graczy, bo po wczytaniu są inne. Nowe pole w `ZulState` wystarczy dopisać do `to_dict()` i `from_dict()`. Zmiana znaczenia starego pola wymaga podniesienia `SaveGame.VERSION`.
- **Gracz poza wsią:** wycieczka leży w `ZulState.trip`, a `life.trip.is_away(peer)` mówi, że gracza nie ma we wsi. Kto szuka graczy po położeniu, na przykład żeby kogoś gonić, ma o to zapytać. Przez cały ten czas gracz jest też zajęty (`is_busy`).
- **Kryjówka przed dzielnicowym:** `_cover()` w `village.gd` z rozmiarem. Kto kucnie w środku albo za nią, tego nie widać z daleka, o ile kryjówka jest wyższa niż oczy kucającego (0,95 m). Krzaki dopisuje się w `BUSHES`.
- **Chwila do sfotografowania:** wpis w `KINDS` w `photo_rules.gd` (punkty, opóźnienie, podpisy), a u gospodarza `_expect("rodzaj", peer)` w `photos.gd`.
- **Uczynek do kroniki:** u gospodarza `zul.note_deed("nazwa")`, a tytuł za niego to wpis w `TITLES` w `chronicle_rules.gd`.
- **Ekran albo tabliczka w grze:** części z `scripts/ui/parts/` i `UiKit` (`sheet`, `badge`, `head`, `keycap`), bez własnych kolorów i czcionek. Nowy towar potrzebuje rysunku w `product_art.gd`.
- **Ustawienie:** jeden wpis w `SettingsOptions.OPTIONS`. Panel ustawień narysuje je sam.
- **Klawisz:** akcja w `project.godot`, w sekcji `[input]`, i wpis w `Keybinds.ACTIONS`.
- **Tekst na ekranie:** w kodzie piszemy po polsku, a angielską wersję dopisujemy w `translations/en.po`. Tekst z liczbą albo nazwą tłumaczymy przed wstawieniem: `tr("Dzień %d") % dzien`. `tools/check.sh` wykrywa brakujące tłumaczenia.
- **Własny model 3D:** skrypt w `tools/models/`, a w grze `B.model(rodzic, "props/bench", pozycja)`. Zasady i polecenia są w [modele.md](modele.md).
- **Ciuch:** model `props/wear_<id>` zrobiony na głowie albo tułowiu z `people.py` (przód to +Z, spód na zerze) i wpis w `Wear.ITEMS`, gdzie `y` to wysokość spodu na postaci. Czapka i okulary, które postać ma na stałe, to osobne części modelu `Hat` i `Glasses`, więc gra chowa je pod nowymi.
- **Światło, które pali się wieczorem:** `daylight.add_evening_light()` wołane w `_add_evening_lights()` w `village.gd`. Żółte światło w oknie domu jest zajęte: znaczy, że właściciel patrzy.
- **Odgłos:** funkcja i wpis w `SOUNDS` w `tools/audio/sounds.py`, `tools/audio/build.sh <nazwa>`, a w `scripts/core/game_sound.gd` rodzaj w `Kind`, `FILES` i `LEVELS_DB`. Gra go `GameSound.play(rodzaj, self, pozycja)`, najlepiej z `scripts/gameplay/life_sounds.gd`. Pętla to `GameSound.make_loop()`. Szczegóły i zasady głośności są w [dzwiek.md](dzwiek.md).
- **Muzyka:** funkcja i wpis w `SONGS` w `tools/audio/songs.py` i `tools/audio/build.sh <nazwa>`. Gra ją `Music.play("nazwa", decybele)`, a krótki dżingiel `Music.jingle("nazwa")`. O tym, co gra we wsi, decyduje `scripts/gameplay/life_music.gd`, a piosenkę do radia dopisuje się w `Radio.SONGS`. Głośnik w świecie ma szynę `SettingsOptions.BUS_TUNES`, żeby cichł, gdy ktoś mówi.
- **Drobinki:** rodzaj w `Effects.Kind` (`scripts/world/effects.gd`) z kolorami w `COLORS`, kształtem w `SHAPES` i siatką w `_mesh_of()`, a `Effects.burst(rodzaj, self, pozycja)` w `life_effects.gd`, na podstawie wiadomości albo zmiany stanu gracza. Dzięki temu widzą je wszyscy.
- **Cudzy model, dźwięk albo czcionka:** tylko z licencją, która pozwala na użycie w grze. Dopisz autora w `scripts/ui/credits_panel.gd` i w [licencje.md](licencje.md).
- **Test:** plik `tests/<folder>/test_<nazwa>.gd` (skrypt `extends SceneTree`, który kończy się przez `quit(0)` albo `quit(1)`). `tools/check.sh` uruchomi go sam. Zachowanie w grze i przez sieć dopisz w `tests/game/`: testy sieciowe same uruchamiają kilka kopii gry i porównują, co widzi każda z nich.

Po zmianie wiadomości wysyłanych przez sieć podnieś `PROTOCOL` w `steam_service.gd`. Dzięki temu gracze ze starszą wersją nie dołączą do niezgodnej gry.
