# Modele 3D

Każdy model powstaje ze skryptu, a w repo leży też gotowy plik. Do grania, testów i budowania wersji Blender nie jest potrzebny, potrzebuje go tylko ten, kto zmienia modele.

| Co | Gdzie |
|---|---|
| Skrypt modelu | `tools/models/<folder>/<nazwa>.py` |
| Gotowy model | `assets/models/<folder>/<nazwa>.glb` |
| Kolory | `tools/models/palette.py`, a gotowy obrazek to `assets/models/palette.png` |
| Klocki do budowania | `tools/models/kit.py` |

## Polecenia

Blender na macOS: `brew install --cask blender`. Dotychczasowe modele powstały w wersji 5.3.1.

```bash
tools/models/build.sh                              # wszystkie modele
tools/models/build.sh props/bench                  # tylko wybrane
tools/models/preview.sh props/bench /tmp/lawka.png # zrzut z czterech stron, w świetle gry
```

Podgląd stawia obok modelu postać gracza, żeby było widać skalę. Ten sam skrypt daje zawsze identyczny plik, więc git pokazuje tylko modele, które naprawdę się zmieniły.

## Nowy model

1. Napisz skrypt z funkcją `build(m)`. Wzory: `props/bench.py` (prosty) i `props/trash_bin.py` (bogatszy).
2. Zbuduj go i obejrzyj podgląd. Poprawiaj, aż z daleka od razu widać, co to jest.
3. Wstaw go do gry: `B.model(rodzic, "props/bench", pozycja, obrót)`. Kolizję dodaj osobno prostą bryłą, przez `B.collider`.
4. Uruchom `tools/check.sh`. Test `tests/models/test_models.gd` sam sprawdzi nowy model.
5. Zrób commit skryptu, pliku `.glb` i pliku `.glb.import`, który tworzy Godot.

W skrypcie obowiązuje ten sam układ co w `builder.gd`: X w prawo, Y w górę, przód to +Z, jednostką jest metr, a pozycja klocka to środek jego podstawy.

| Klocek | Do czego |
|---|---|
| `m.box(size, pos, color, bevel, turn, top)` | Deski, ściany, pudła. `top` zwęża górę, na przykład `(0, 1)` daje dach |
| `m.cylinder(radius, height, pos, color, top, sides)` | Rury, koła, słupy. `top=0` daje szpic |
| `m.lathe(profile, pos, color, sides)` | Butelki, puszki, wazony |
| `m.ball(size, pos, color, wobble)` | Worki, korony drzew, głowy |
| `m.part = "Door"` | Kolejne klocki trafią do osobnego węzła o tej nazwie, którym gra może ruszać |
| `m.part = "Glass"` | Przezroczysta szyba. Działa każda nazwa zaczynająca się na `Glass` |

## Styl

Wzorem są postacie z paczki KayKit: model ma wyglądać jak zabawka z tego samego pudełka.

- **Kształty grube i proste.** Lepiej trzy grube deski niż osiem cienkich. Zmniejszenie prawdziwego przedmiotu zwykle nie wystarcza, trzeba go pogrubić.
- **Sfazowane krawędzie** na wszystkim, co widać z bliska. Na drobiazgach `bevel=0`, bo faza potraja liczbę trójkątów.
- **Kolory tylko z palety.** Gradient i jaśniejsza krawędź robią się same. Nowy kolor dopisz na końcu listy, nigdy w środku.
- **Jeden żart albo ślad użycia na model:** deska z innego kompletu, niedomknięta klapa, łata na dachu.
- **Bez drobnego tekstu i prawdziwych marek.** Szyldy i ceny rysuje gra, żeby dało się je tłumaczyć.

## Limity trójkątów

| Folder | Limit |
|---|---|
| `characters` | 4500 |
| `buildings` | 3000 |
| `props` | 800, a puszki i butelki około 150 |
| `nature` | 300 |
