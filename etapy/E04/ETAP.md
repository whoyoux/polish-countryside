---
id: E04
title: Modele 3D
---

## Cel

Wieś, sklep i postacie wyglądają jak jedna gra, a nie jak pudełka. Dziś gracze to rycerz, barbarzyńca, mag i łotr z paczki KayKit, a mieszkańcy, budynki i towar są złożone z prostych brył w kodzie. Zastępujemy je własnymi modelami w stylu KayKit: mało trójkątów, grube i zaokrąglone kształty, duże głowy, płaskie ciepłe kolory bez drobnych tekstur.

## Gotowe, gdy

- Gracze, mieszkańcy, zwierzęta, budynki, sklep i przedmioty są modelami w jednym stylu.
- Rozgrywka się nie zmieniła: te same miejsca, wymiary i kolizje, a `tools/check.sh` przechodzi.
- Gra działa nie wolniej niż przed etapem.

## Wspólne zasady

- Modele robią skrypty Blendera z `tools/models/`, a w repo leży też gotowy plik `.glb`. Do uruchomienia gry i do testów Blender nie jest potrzebny.
- Gotowe modele leżą w `assets/models/characters`, `buildings`, `props` i `nature`. Kolory biorą z jednej wspólnej palety.
- 1 jednostka to 1 metr, model stoi na wysokości 0, a przodem jest +Z. Wyjątkiem są postacie: zostają w skali szkieletu KayKit, a gra zmniejsza je przez `CharacterModel.SCALE`.
- Górna granica trójkątów: postać 4500 (tyle co dzisiejsze ciała KayKit), budynek 3000, większy przedmiot 800, puszka albo butelka 150.
- Kolizje zostają prostymi bryłami z `builder.gd`. Model podmienia tylko wygląd.
- Napisy (szyldy, ceny) zostają w kodzie, żeby dało się je tłumaczyć i zmieniać. W modelu jest tylko pusta tablica.
- Marki, logo i etykiety są zmyślone.
- Wiele zadań zmienia `scripts/village/village.gd`. Każde rusza tylko swoją funkcję `_build_...`, dzięki czemu mogą iść równolegle.
