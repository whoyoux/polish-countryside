# Interfejs: gazetka promocyjna

Cała gra wygląda jak gazetka z wiejskiego sklepu: wielkie ceny, cenówki, kupony na fuchy i kody kreskowe zamiast pasków. Zadania są w etapie [E05](../etapy/E05/ETAP.md).

Makiety mają wymiary gry, czyli 1280×720. Otwórz [makieta.html](interfejs/makieta.html) w przeglądarce: liczby z jej CSS (położenie, wielkość pisma, odstępy) można przepisywać do kodu wprost. `makieta.html#lobby` pokazuje jeden ekran.

| | | |
|---|---|---|
| ![Menu główne](interfejs/menu.jpg) `menu` | ![Publiczne gry](interfejs/gry.jpg) `gry` | ![Lobby](interfejs/lobby.jpg) `lobby` |
| ![Ustawienia](interfejs/ustawienia.jpg) `ustawienia` | ![Pauza](interfejs/pauza.jpg) `pauza` | ![Gra](interfejs/gra.jpg) `gra` |
| ![Bójka i ostrzeżenia](interfejs/bojka.jpg) `bojka` | ![Kradzież](interfejs/kradziez.jpg) `kradziez` | ![Fuchy i kieszenie](interfejs/fuchy.jpg) `fuchy` |
| ![Sklep](interfejs/sklep.jpg) `sklep` | ![Nowy dzień](interfejs/dzien.jpg) `dzien` | ![Urwany film](interfejs/film.jpg) `film` |

## Kolory

| Kolor | Wartość | Do czego |
|---|---|---|
| Czerwony | `#e3121d` | Najważniejszy przycisk, nagłówki, ceny, alarm |
| Ciemny czerwony | `#c10f19` | Drobne czerwone napisy na białym |
| Żółty | `#ffd900` | Wybrana rzecz, podpowiedzi klawiszy, promile |
| Czarny | `#111111` | Tekst, linie, klawisze |
| Biały | `#ffffff` | Papier |
| Zielony | `#19b34a` | Pole do trafienia na pasku |
| Ciemny zielony | `#19803a` | „Gotowy”, „Mówisz” |
| Szary | `#767676` | Rzeczy niedostępne. Jaśniejszy byłby na białym nieczytelny |

## Pismo

- **Sofia Sans Extra Condensed**, najgrubsza (900): nagłówki, ceny, liczby i przyciski. Pochylona tylko w tytułach i alarmach.
- **Sofia Sans** (500 i 800): zdania, opisy i podpisy. Imiona nad postaciami biorą ją z `assets/fonts/name_tag.tres`.
- Najmniejsze pismo ma 14 px przy 1280×720.

## Części

| Część | Wygląd |
|---|---|
| Cena | Duże złote, małe grosze nad kreską, pod nią „zł”. Tak samo wyglądają promile |
| Cenówka | Prostokąt z drobnym podpisem i wielką liczbą. Biała, żółta albo czerwona |
| Kod kreskowy | Pasek 0–100%: czarne kreski to wartość, jasne to reszta |
| Kupon | Biała kartka z przerywaną ramką |
| Gwiazda | Czerwona wycinanka z hasłem, tylko w menu głównym |
| Strona gazetki | Biała kartka z czerwonym nagłówkiem: sklep, lobby, ustawienia, publiczne gry |
| Przycisk | Biały z czarną ramką, a najważniejszy na ekranie czerwony |
| Klawisz | Czarny prostokąt z jasnym napisem |

## Zasady

- **Bez zaokrągleń, cieni i przezroczystych tabliczek.** Papier jest płaski, a tekst zawsze stoi na pełnym kolorze, dlatego nie potrzebuje obrysu.
- **Jedna krzykliwa rzecz naraz.** Na ekranie menu jest jeden czerwony przycisk. W grze cenówki trzymają się rogów, a środek jest wolny, dopóki nic się nie dzieje.
- **Krzywo stoją tylko tytuły i alarmy.** Wszystko, co się czyta albo klika, stoi prosto.
- **Ruch jest krótki:** element wskakuje na miejsce w 0,15 s. Nic nie kołysze się bez przerwy.
- **Prawy dolny róg jest wolny**, bo tam stoi licznik klatek.
- **Kolor nigdy nie jest jedyną informacją.** Obok zawsze jest słowo, liczba albo rysunek.
- **Rzecz niedostępna** jest szara, ale dalej widać, co to jest i ile kosztuje.
- **Marki, logo i etykiety są zmyślone.** Nie naśladujemy gazetki żadnej prawdziwej sieci sklepów.

## Teksty

- Krótko i po ludzku, z humorem w szczegółach, ale nazwa przycisku zawsze mówi wprost, co on robi.
- Każdy ekran musi się zmieścić po polsku i po angielsku. Nicki i nazwy gier mogą być długie, więc je ucinamy wielokropkiem.
- Wielkie litery ustawia się w wyglądzie (`uppercase`), a w kodzie i tłumaczeniach zostaje zwykły zapis.

## Jak sprawdzić ekran

Zrzut robi sama gra. Porównaj go z makietą:

```bash
/Applications/Godot.app/Contents/MacOS/Godot --path . --audio-driver Dummy --resolution 1280x720 -- \
  --no-steam --lang=pl --settings-path=/tmp/zrzut.cfg --menu-screen=settings --shot=/tmp/ustawienia.png
```

Wszystkie części naraz pokazuje `--menu-screen=parts`, a rekordy `--menu-screen=records`. Ekrany gry: `--open-shop`, `--open-pause`, `--open-jobs`, `--take-quests`, `--show-theft`, `--show-duel`, `--show-night=0..2`, `--show-blackout`, `--show-over`, `--show-law`, `--show-jail`, `--show-scratch=flask`, `--show-chronicle=day` (albo `game`), `--show-town=buyback` (miasto, a z `--hour=9.35` jazda PKS-em), a `--stuff` wkłada coś do kieszeni. Zdarzenie dnia wybiera `--day-event=promo|strike|inspection|blackout|harvest|rain|birthday`, na pierwszej stronie razem z `--show-night`. Działają razem z `--host --autostart=1` i są opisane na górze `scripts/core/main.gd`. Nowy ekran dostaje swój parametr.

Zrzuty zrób po polsku i po angielsku, w 1280×720 i w szerokim oknie (`--resolution 1720x720`), a przy ekranach gry także z ustawieniem „Rozmiar interfejsu” na najmniejszym.
