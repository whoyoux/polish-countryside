<img src="assets/icon.svg" width="64" height="64" alt="">

# polish-contryside

Kooperacyjna gra typu „friends-slop” robiona w Godocie, z graniem przez Steam. Projekt dopiero startuje: na razie jest tu opis tego, jak pracujemy. Pomysł na rozgrywkę, etapy i zadania dojdą wkrótce.

## Technologia (założenia na start)

- **Silnik:** Godot 4.
- **Sieć:** Steam przez GodotSteam, czyli lobby, zaproszenia i połączenie między graczami. Bez własnych serwerów: jeden z graczy jest gospodarzem, reszta łączy się z nim.
- **Testy na jednym komputerze:** Steam pozwala na jedno konto na komputer, więc do sprawdzania dwóch kopii gry obok siebie potrzebne będzie też połączenie po IP.

## Jak pracujemy

Praca jest podzielona na **etapy**, a etapy na **zadania**. Każde zadanie to osobny plik w folderze [`etapy/`](etapy/README.md).

Kilka osób i ich agenci mogą pracować równocześnie, bo obowiązuje jedna zasada: **zanim zaczniesz zadanie, ustaw mu status `in-progress` i od razu wypchnij tę zmianę na `main`.** Wtedy wszyscy widzą, że jest zajęte, i nikt nie robi go drugi raz.

- Pełny opis (statusy, zajmowanie, kończenie, dodawanie zadań i etapów): [etapy/README.md](etapy/README.md)
- Zasady dla agentów AI: [AGENTS.md](AGENTS.md)

## Kto może wprowadzać zmiany

Repo jest publiczne, ale zmieniać je mogą tylko [@whoyoux](https://github.com/whoyoux) i [@Wiktorioos](https://github.com/Wiktorioos).
