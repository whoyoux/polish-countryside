<img src="assets/icon.svg" width="64" height="64" alt="">

# polish-countryside

Kooperacyjna gra typu „friends-slop” dla 2–4 osób, robiona w Godocie, z graniem przez Steam. Gotowa jest baza: menu, lobby, czat głosowy, ustawienia i testowa polana, na której razem nosi się i rzuca przedmioty. Pomysł na rozgrywkę oraz kolejne etapy i zadania dojdą wkrótce.

## Uruchomienie

1. Zainstaluj [Godota 4.7.2](https://godotengine.org/download) (zwykła wersja, bez .NET).
2. Pobierz GodotSteam: `bash tools/fetch_godotsteam.sh` (na Windowsie w Git Bash). Bez niego gra też działa, ale tylko po IP.
3. Otwórz folder w Godocie i naciśnij F5. Do grania przez Steam musi być włączony Steam.

| Polecenie | Co robi |
|---|---|
| `tools/check.sh` | Sprawdza całą grę bez okna: skrypty, menu, przedmioty i sieć na kilku kopiach naraz. Trwa około minuty. Uruchom przed każdym pushem kodu |
| `tools/run_two.sh` | Otwiera dwie kopie gry obok siebie, połączone po IP, bo Steam pozwala na jedno konto na komputer |

Jeśli Godot nie jest w `/Applications` ani w `PATH`, podaj ścieżkę jako argument, np. `tools/check.sh /sciezka/do/godot`.

Po każdym pushu kodu na `main` GitHub sprawdza grę i buduje wersję na Windows. Plik jest w [Actions](https://github.com/whoyoux/polish-countryside/actions), przy danym buildzie, przez 3 dni. Tag `v0.1.0` (dowolny numer) tworzy wydanie na Windows i macOS.

Na razie gra używa testowego numeru Steam 480 (Spacewar), więc znajomi widzą na Steamie nazwę „Spacewar”.

## Jak pracujemy

Praca jest podzielona na **etapy**, a etapy na **zadania**. Każde zadanie to osobny plik w folderze [`etapy/`](etapy/README.md).

Kilka osób i ich agenci mogą pracować równocześnie, bo obowiązuje jedna zasada: **zanim zaczniesz zadanie, ustaw mu status `in-progress` i od razu wypchnij tę zmianę na `main`.** Wtedy wszyscy widzą, że jest zajęte, i nikt nie robi go drugi raz.

- Pełny opis (statusy, zajmowanie, kończenie, dodawanie zadań i etapów): [etapy/README.md](etapy/README.md)
- Jak zbudowany jest kod i gdzie co dodać: [docs/kod.md](docs/kod.md)
- Zasady dla agentów AI: [AGENTS.md](AGENTS.md)
- Licencje modeli, dźwięków i czcionek: [docs/licencje.md](docs/licencje.md)

## Kto może wprowadzać zmiany

Repo jest publiczne, ale zmieniać je mogą tylko [@whoyoux](https://github.com/whoyoux) i [@Wiktorioos](https://github.com/Wiktorioos).
