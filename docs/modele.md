# Modele 3D

Każdy model powstaje ze skryptu, a w repo leży też gotowy plik. Do grania, testów i budowania wersji Blender nie jest potrzebny, potrzebuje go tylko ten, kto zmienia modele.

| Co | Gdzie |
|---|---|
| Skrypt modelu | `tools/models/<folder>/<nazwa>.py` |
| Gotowy model | `assets/models/<folder>/<nazwa>.glb` |
| Kolory | `tools/models/palette.py`, a gotowy obrazek to `assets/models/palette.png` |
| Klocki do budowania | `tools/models/kit.py` |
| Części budynków i drobiazgi do wielu modeli | `tools/models/parts.py` |
| Puszki, butelki i etykiety | `tools/models/goods.py` |
| Gałęzie, korony, źdźbła i kłosy | `tools/models/plants.py` |
| Złom, opona i worek ze śmieciami | `tools/models/junk.py` |
| Rama grządki | `tools/models/garden.py` |
| Części postaci | `tools/models/people.py` |
| Szkielet i animacje zwierząt | `tools/models/rig.py` i skrypt zwierzęcia |
| Szkielet i animacje ludzi | `assets/animations/people.glb` |

## Polecenia

Blender na macOS: `brew install --cask blender`. Dotychczasowe modele powstały w wersji 5.3.1.

```bash
tools/models/build.sh                              # wszystkie modele
tools/models/build.sh props/bench                  # tylko wybrane
tools/models/preview.sh props/bench /tmp/lawka.png # zrzut z kilku stron, w świetle gry
```

Podgląd stawia obok przedmiotu postać gracza, żeby było widać skalę, a postacie pokazuje w pozach z gry: stoi, idzie, biegnie, leży, siedzi i niesie. Zwierzę pokazuje w dwóch chwilach każdej animacji. Ten sam skrypt daje zawsze identyczny plik, więc git pokazuje tylko modele, które naprawdę się zmieniły.

## Nowy model

1. Napisz skrypt z funkcją `build(m)`. Wzory: `props/bench.py` (prosty) i `props/trash_bin.py` (bogatszy).
2. Zbuduj go i obejrzyj podgląd. Poprawiaj, aż z daleka od razu widać, co to jest.
3. Wstaw go do gry: `B.model(rodzic, "props/bench", pozycja, obrót)`. Kolizję dodaj osobno prostą bryłą: `B.solid(rodzic, rozmiar, pozycja)`.
   Wiele jednakowych sztuk rysuj razem: `B.many_models(rodzic, "props/roll", miejsca)`.
4. Uruchom `tools/check.sh`. Test `tests/models/test_models.gd` sam sprawdzi nowy model.
5. Zrób commit skryptu, pliku `.glb` i pliku `.glb.import`, który tworzy Godot.

W skrypcie obowiązuje ten sam układ co w `builder.gd`: X w prawo, Y w górę, przód to +Z, jednostką jest metr, a pozycja klocka to środek jego podstawy.

| Klocek | Do czego |
|---|---|
| `m.box(size, pos, color, bevel, turn, top)` | Deski, ściany, pudła. `top` zwęża górę, na przykład `(0, 1)` daje dach |
| `m.cylinder(radius, height, pos, color, top, sides)` | Rury, koła, słupy. `top=0` daje szpic |
| `m.lathe(profile, pos, color, sides)` | Butelki, puszki, wazony |
| `m.rod(start, end, radius, color)` | Pręt od punktu do punktu: drut, kij, ołówek |
| `m.tube(points, radius, color, closed)` | Rurka przez kolejne punkty: sznurek, oprawka okularów, pasmo włosów |
| `m.ball(size, pos, color, wobble, square)` | Worki, korony drzew, głowy. `square` robi z kuli pudełko o miękkich rogach |
| `m.loft(rings, pos, color, square)` | Bryły o owalnym przekroju, który zmienia się z wysokością: tułów, czapka |
| `m.shell(rings, pos, color, arc)` | Płat leżący na takiej bryle: fartuch, włosy, klapa kurtki |
| `m.prism(outline, depth, pos, color)` | Płaski kształt o dowolnym obrysie: szczyt domu, łuk, ząbek markizy |
| `m.tile(size, pos, color, tone, turn)` | Prostokąt z dwóch trójkątów: kafel, płyta chodnika, cegła na ścianie |
| `m.flat(outline, pos, color)` | Płaski kształt o dowolnym obrysie, bez boków: firanka, serce, okrągłe okienko |
| `m.ring(size, thick, depth, pos, color)` | Prostokątna ramka z jednego kawałka, tańsza niż cztery deski |
| `m.wrap(outline, pos, radius, sides, color)` | Naklejka na walcu: etykieta, znaczek. Promień i liczba boków takie jak w bryle pod spodem |
| `with m.at(pos, turn):` | Klocki w środku stoją w nowym układzie: okno na bocznej ścianie, krzywy szyld |
| `with m.shade(low, high):` | Jeden gradient na kilka klocków, żeby ściana z kawałków nie miała widocznych łączeń |
| `m.part = "Door"` | Kolejne klocki trafią do osobnego węzła o tej nazwie, którym gra może ruszać |
| `m.pivots["Wheel"] = (x, y, z)` | Środek obrotu osobnej części, np. oś koła. Podaj go przed jej pierwszym klockiem |
| `m.part = "Glass"` | Przezroczysta szyba. Działa każda nazwa zaczynająca się na `Glass` |
| `m.part = "Leaves"` | Korona, trawa, kłosy: osobny materiał, żeby gra mogła ruszać nim na wietrze. `B.many_models` dodaje takie części do grupy `leaves` |
| `m.part = "Light"` | Świeci własnym światłem: świetlówka, okno nocą. Działa każda nazwa zaczynająca się na `Light`. Światło na otoczenie dodaje gra |

## Budynki

Gotowe części są w `parts.py`, a wzorem są `buildings/shop.py` (z wnętrzem) i `buildings/house_gable.py` (sam dom). Wszystkie budują przodem do +Z, na inną ścianę przestawia je `m.at`.

| Część | Co robi |
|---|---|
| `parts.wall(m, width, height, depth, pos, bands, openings)` | Ściana z otworami na drzwi i okna, w poziomych pasach koloru, na przykład z lamperią |
| `parts.window`, `parts.frame`, `parts.sun_grille` | Okno z szybą i parapetem, sama rama, krata w słoneczko |
| `parts.awning`, `parts.downpipe`, `parts.bare_brick` | Markiza w pasy, rynna, dziura w tynku z cegłami |
| `parts.tiles`, `parts.planks` | Podłoga z kafli albo płyt, boazeria i drzwi z desek |
| `parts.gable_roof`, `parts.gables` | Dach dwuspadowy z blachy, eternitu, dachówki albo gontu (`kind`, a na duży dach `coarse=2`) i szczyty, gładkie albo z desek |
| `parts.home_window`, `parts.home_door`, `parts.steps` | Okno z firankami, kwiatami i okiennicami, drzwi, schodki. Okno samo dokłada światło do `LightWindows` |
| `parts.chimney`, `parts.gutter`, `parts.antenna`, `parts.satellite_dish` | Komin, rynna pod okapem, antena i talerz |
| `parts.blocks`, `parts.path` | Ściana z gołych pustaków, płyty od furtki do drzwi |
| `parts.crate`, `parts.bottle` | Skrzynka na piwo i góra butelki |

- **Kolizje:** otwory w modelu muszą pasować do brył w `village.gd`, bo model ich nie zmienia.
- **Kolor z gry:** części `Walls` i `Roof` zbuduj z koloru `tint`, a gra pomaluje je przez `B.tint(model, "Walls", kolor)`. Dzięki temu jeden model daje domy w różnych kolorach.
- **Domy** wybiera tabela `HOUSES` w `village.gd`: miejsce, kolor ścian i dachu, model i płot. Nowy dom musi mieć 9 na 8 metrów, drzwi na środku frontu i część `LightWindows`.
- **Światła na wieczór:** części `Light*` przekaż do `_evening_light(model)` w `village.gd`. Trafią do grupy `evening_light` i zgasną, aż zapali je pora dnia. Wyjątkiem są okna domów (`house_light`), bo tam światło znaczy, że właściciel pilnuje.
- **Wnętrze** to osobny model (`shop_inside`), a meble i sprzęty to osobne pliki w `props`. Każdy ma wtedy własny limit trójkątów.
- **Prętom, których końce chowają się w czymś innym, daj `caps=False`.** Cienki pręt ma wtedy o jedną trzecią trójkątów mniej.

## Postacie

Człowieka składa się z gotowych części z `people.py`. Wzorem jest `characters/magda.py`:

```python
people.body(m, top="red", legs="navy", shoes="white", build="stout")   # albo build="slim"
people.head(m, brows="hair_red")
people.hair(m, "hair_red")
people.apron(m, "white", build="stout")
```

- **Nowa część garderoby** to nowa funkcja w `people.py`, a nie kopia w skrypcie jednej postaci. Przekrój ciała na dowolnej wysokości daje `people.torso(build, y, out)`, a głowy `people.skull(y, out)`. Ubranie to ten sam przekrój, odsunięty o `out`.
- **Gotowe części:** zanim napiszesz nową, sprawdź, czy nie ma jej w tabeli niżej. Większość ma parametry na kolor, sylwetkę (`build`) i długość.
- **Drobiazgi na ubraniu:** `people.stud()` kładzie guzik, kropkę albo łatę płasko na ciele, a `people.spot()` podaje samo miejsce i obrót.
- **Kości:** przed klockami wywołaj `m.bone("head")` (sztywno) albo `m.chain("y", [...])` (zgina się). Dół spódnicy i fartucha przypnij do `"upperleg.*"`, wtedy idzie za obiema nogami.
- **Skala:** postacie są w skali szkieletu KayKit (około 2,2 jednostki). Gra zmniejsza je przez `CharacterModel.SCALE`.
- **W grze:** nazwij plik tak jak id postaci w `npc_data.gd`, na przykład `halina.glb`. `npc.gd` sam go wczyta, dobierze animację do prędkości i obróci postać do gracza w rozmowie. Bez zmian w kodzie. Każda postać musi mieć model: własny albo cudzy, wskazany polem `model`, tak jak Seba bierze `zul_dres`.
- **Animacje:** `npc.gd` używa `Idle`, `Walking_A`, `Running_A` i `Lie_Idle`. Ludzie biorą je ze wspólnej biblioteki. Zwierzę ma własne, pod tymi samymi nazwami (niżej).
- **Gracze** to `zul_dres`, `zul_waciak`, `zul_sweter` i `zul_marynarka`, po kolei na miejsca w lobby (`Player.CHARACTERS`). Mają się różnić z daleka: każdy ma inne nakrycie głowy i inny główny kolor.
- **Ręce graczy:** `CarryPose` trzyma je przed brzuchem (niesienie) albo na rączce wózka, a `SipPose` podnosi towar do ust. Obie pozy nakładają się na chodzenie, więc nie potrzebują osobnych animacji.
- **Poza `npc.gd`:** `CharacterModel.make("magda")` zwraca model z odtwarzaczem `AnimationPlayer`.
- **Brakuje animacji?** Z paczki KayKit wyrzuciliśmy czary, strzelanie i broń. Jak przywrócić którąś z nich, opisuje `tools/models/extract_animations.py`.

| Część | Funkcje w `people.py` |
|---|---|
| Twarz | `head` (oczy `look="open"`, `"sleepy"` albo `"happy"`, wielkość nosa, brwi), `smile`, `stubble`, `mustache`, `big_mustache`, `beard`, `glasses` (z `lenses` przeciwsłoneczne) |
| Włosy | `hair` (pod czapkę z `hat=True`), `bun`, `low_bun`, `curlers`, `comb_over`, `mullet` |
| Nakrycia głowy | `cap` (z kolorowym przodem `front`), `ushanka`, `fedora`, `flat_cap`, `peaked_cap` (od munduru), `beanie`, `biretta`, `headscarf` |
| Ubrania | `body` (osobny kolor rękawów `sleeves` i rękawiczek `gloves`), `jacket` (rozpięta z `gap`), `tie`, `skirt`, `apron`, `dungarees`, `belt`, `cross_belt`, `rope_belt`, `padded` (waciak), `scarf`, `stripes` (lampasy), `football_kit` (spodenki, getry i numer) |
| Buty | `body(footwear=...)`: `"shoes"`, `"boots"`, `"slippers"` albo `"sandals"`. Para kolorów w `shoes` daje dwa różne buty |

## Zwierzęta

Szkielet i animacje zwierzęcia są w jego skrypcie, a gotowy plik `.glb` ma wszystko w środku. Wzory: `characters/dog.py` i `characters/hen.py`.

```python
m.rig = rig.Rig({"hips": (None, (0, 0.6, -0.2)), "head": ("hips", (0, 1, 0.4))})  # kość: (rodzic, punkt obrotu)
m.rig.animate("Idle", 2.4, _idle)                                                # _idle(pose, t), t od 0 do 1
```

- **Poza:** `pose.turn` obraca kość, `pose.move` ją przesuwa, a `pose.place` i `pose.step` stawiają stopę w podanym miejscu i same zginają nogę.
- **Bez ślizgania:** `rig.pace()` liczy, przy jakiej prędkości stopy stoją w miejscu. Po zmianie kroku pomnóż wynik przez `CharacterModel.SCALE` i przepisz do `PACES` w `npc.gd` (pies) albo do `WALK_PACE` i `RUN_PACE` w `hen.gd` (kura).
- **Nowa animacja:** jeśli ma się powtarzać, dopisz ją do `LOOPED` w `character_model.gd`. Listę wymaganych animacji ma test modeli.
- **Pies** poza ruchem ma `Bark`, `Bite`, `Eat`, `Scratch`, `Dig` i `Lie_Idle`. Kiedy je pokazać, decyduje `guard_dog.gd`.
- **Kura** ma `Peck` i `Carried`. Wybiera je `hen.gd`, a w biegu macha skrzydłami.

## Styl

Wzorem są postacie z paczki KayKit: model ma wyglądać jak zabawka z tego samego pudełka.

- **Kształty grube i proste.** Lepiej trzy grube deski niż osiem cienkich. Zmniejszenie prawdziwego przedmiotu zwykle nie wystarcza, trzeba go pogrubić.
- **Sfazowane krawędzie** na wszystkim, co widać z bliska. Na drobiazgach `bevel=0`, bo faza potraja liczbę trójkątów.
- **Kolory tylko z palety.** Gradient i jaśniejsza krawędź robią się same. Nowy kolor dopisz na końcu listy, nigdy w środku. Gdy przy `git rebase` paleta się skonfliktuje, zostaw najpierw kolory z `main`, swoje dopisz po nich i zbuduj wszystkie modele od nowa.
- **Jeden żart albo ślad użycia na model:** deska z innego kompletu, niedomknięta klapa, łata na dachu.
- **Bez drobnego tekstu i prawdziwych marek.** Szyldy i ceny rysuje gra, żeby dało się je tłumaczyć.

## Limity trójkątów

| Folder | Limit |
|---|---|
| `characters` | 4500 |
| `buildings` | 3000 |
| `props` | 800, a puszki i butelki około 150 |
| `vehicles` | 1300 |
| `nature` | 300 |
