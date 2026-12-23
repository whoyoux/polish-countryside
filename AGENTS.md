# Zasady dla agentów

W tym repo pracuje kilka osób i kilku agentów naraz. **Zanim zaczniesz pracę nad grą, przeczytaj [etapy/README.md](etapy/README.md) i zajmij zadanie.** Budowę kodu opisuje [docs/kod.md](docs/kod.md).

1. **Każda praca nad grą ma swoje zadanie w `etapy/`.** Jeśli prośba nie pasuje do żadnego, dodaj nowe zadanie i od razu je zajmij.
2. **Najpierw zajmij, potem pisz kod.** Zajęcie to status `in-progress` wypchnięty na `main`. Dopóki push się nie uda, zadanie nie jest twoje.
3. **Statusy czytaj z `origin/main` po `git fetch`**, nie z lokalnych plików, bo mogą być nieaktualne.
4. **Nie ruszaj cudzych zadań** ze statusem `in-progress`, nawet jeśli wyglądają na porzucone. Zapytaj człowieka, z którym pracujesz.
5. **Wszystko idzie prosto na `main`, bez pull requestów.** Dotyczy to i statusów, i kodu. Masz na to stałą zgodę, nie pytaj o nią za każdym razem.
6. **`main` ma zawsze działać.** Przed wypchnięciem kodu pobierz zmiany innych (`git fetch origin`, `git rebase origin/main`) i uruchom `tools/check.sh`. Gdy coś nie przechodzi, nie wypychaj.
7. **Nigdy nie rób force push na `main`.** Skasowałby cudze zajęcia zadań.
