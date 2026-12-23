---
id: E05
title: Nowy interfejs, gazetka promocyjna
---

## Cel

Menu, ekran gry i sklep wyglądają jak gazetka z wiejskiego sklepu, a gracz szybciej znajduje to, czego szuka. Dzisiejszy styl (kremowe karty, brązowe obrysy, zaokrąglone przyciski) znika w całości.

Makiety wszystkich ekranów, kolory, pismo i zasady są w [docs/interfejs.md](../../docs/interfejs.md). Przeczytaj ten plik, zanim zaczniesz którekolwiek zadanie.

## Gotowe, gdy

- Każdy ekran wygląda jak jego makieta i nigdzie nie widać starego stylu.
- Podczas gry na ekranie jest jedna fucha, a reszta czeka pod klawiszem Tab.
- W sklepie od razu widać, co daje każdy towar i ile brakuje do flaszki.
- Okradany gracz od razu widzi, że ktoś mu kradnie i co ma nacisnąć.
- Wszystko mieści się po polsku i po angielsku, w 1280×720, w szerokim oknie i przy najmniejszym „Rozmiarze interfejsu”.

## Wspólne zasady

- Zmieniamy wygląd i układ. Zasady gry, wiadomości sieciowe i `PROTOCOL` zostają bez zmian.
- Kolory, pismo i części bierzesz z `scripts/ui/ui_kit.gd`. Gdy brakuje części, której użyją też inne ekrany, dopisz ją tam jako nową funkcję i wypchnij od razu, osobnym commitem. Istniejących części nie zmieniaj przy okazji, bo korzystają z nich inne ekrany.
- Każde zadanie ma swoje pliki i rusza tylko je. Wspólne są `ui_kit.gd`, `translations/en.po` i `scripts/core/main.gd`, więc tam tylko dopisuj.
- Testy znajdują przyciski po polach `text`. Duży przycisk złożony z kilku napisów też musi mieć to pole, na przykład z niewidocznym pismem. Jeśli zmieniasz napis, zmień go również w teście.
- Każdy ekran sprawdzasz na zrzutach obok makiety. Jak je zrobić, opisuje koniec `docs/interfejs.md`.
- Nowe ekrany z innych etapów (na przykład E03-02) po skończeniu E05-01 też korzystają z tych części.
