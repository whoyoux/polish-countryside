# Etapy i zadania

**Etap** to większy kawałek gry, który kończy się czymś, co da się uruchomić i sprawdzić. **Zadanie** to część etapu, którą jedna osoba albo jeden agent robi od początku do końca.

Źródłem prawdy jest gałąź `main` na GitHubie. To, co widać lokalnie, może być nieaktualne.

## Układ plików

```
etapy/
  E01/
    ETAP.md      opis etapu
    E01-01.md    zadanie
    E01-02.md    zadanie
  E02/
    ...
```

- Nazwa pliku to sam numer, bez tytułu. Dzięki temu, gdy dwie osoby naraz dodadzą zadanie o tym samym numerze, git zgłosi konflikt.
- Numer to identyfikator, a nie kolejność. Raz nadanego nie zmieniamy. Kolejność wynika z pola `depends_on`.
- Nie prowadzimy zbiorczej listy zadań, bo szybko by się zdezaktualizowała. Listę daje polecenie z następnego punktu.

## Statusy

| Status | Znaczenie |
|---|---|
| `todo` | Wolne, można brać |
| `in-progress` | Zajęte przez osobę z pola `owner`, także gdy czeka już pull request |
| `blocked` | Stoi, powód jest w pliku zadania |
| `done` | Skończone i scalone do `main` |

Co jest wolne, a co kto robi:

```bash
git fetch origin
git grep -l '^status: todo' origin/main -- 'etapy/E*'
git grep -hE '^(id|title|status|owner):' origin/main -- 'etapy/E*'
```

## Zajęcie zadania

Weź zadanie ze statusem `todo`, którego wszystkie zadania z `depends_on` są `done`. Potem, **zanim napiszesz kod**:

1. Utwórz gałąź zadania z aktualnego `main`:

   ```bash
   git fetch origin
   git switch --no-track -c zadanie/E01-02 origin/main
   ```

   Komunikat `already exists` oznacza, że na tym komputerze ktoś już zaczął to zadanie, na przykład drugi agent. Wybierz inne.

2. W pliku `etapy/E01/E01-02.md` ustaw `status: in-progress` i wypełnij `owner` (login z GitHuba), `started` (wynik `date -u +%Y-%m-%dT%H:%M:%SZ`) oraz `branch`.

3. Wypchnij samą tę zmianę na `main`:

   ```bash
   git commit -m "chore(etapy): start E01-02" -- etapy/E01/E01-02.md
   git push origin HEAD:main
   ```

**Push przeszedł:** zadanie jest twoje, możesz pisać kod na tej gałęzi.

**Push odrzucony (`rejected`, `fetch first` albo `non-fast-forward`):** ktoś w międzyczasie zmienił `main`. Pobierz zmiany:

```bash
git fetch origin
git rebase origin/main
```

- **Konflikt w pliku zadania:** ktoś zajął je przed tobą. Zrób `git rebase --abort`, usuń swoją gałąź (`git switch --detach origin/main`, potem `git branch -D zadanie/E01-02`) i wybierz inne zadanie. Nie rozwiązuj tego konfliktu na swoją korzyść.
- **Bez konfliktu:** ktoś zmienił coś innego. Ponów `git push origin HEAD:main`.
- **Push odpowiada `Everything up-to-date`:** twoje zajęcie nie trafiło na `main`. Traktuj zadanie jako zajęte przez kogoś innego.

## Praca i zakończenie

1. Pisz kod na gałęzi zadania i wypychaj ją na GitHuba: `git push -u origin HEAD`.
2. Gdy warunki z „Gotowe, gdy” są spełnione, ustaw w pliku zadania `status: done` **na tej samej gałęzi**.
3. Otwórz pull request do `main` z numerem zadania w tytule. Po scaleniu status `done` trafia na `main` razem z kodem.

## Zmiana planu: nowe zadania, etapy, zwalnianie

Zadania i etapy można dodawać w każdej chwili. Te zmiany też idą prosto na `main`, ale zawsze z czystego `main`, żeby nie wypchnąć przy okazji niedokończonego kodu:

```bash
git fetch origin
git switch --detach origin/main
# zmiany w etapy/
git add etapy
git commit -m "chore(etapy): add E01-05"
git diff --name-only origin/main HEAD    # mają tu być tylko pliki z etapy/
git push origin HEAD:main
```

- **Nowe zadanie:** kolejny wolny numer w etapie, plik według szablonu poniżej.
- **Nowy etap:** kolejny wolny numer, folder z plikiem `ETAP.md`.
- **Nowe zadanie, które robisz od razu:** dodaj je i zajmij w jednym commicie, czyli od razu ze statusem `in-progress`. Gałąź zadania utwórz jak przy zajmowaniu.
- **Zwolnienie zadania:** ustaw `status: todo`, wyczyść `owner`, `started` i `branch`, a w „Notatkach” napisz, co już jest zrobione i na której gałęzi.
- **Blokada:** ustaw `status: blocked` i napisz w „Notatkach”, na co zadanie czeka.

Gdy push zostanie odrzucony, zrób `git fetch origin` i `git rebase origin/main`. Konflikt przy nowym pliku oznacza, że ktoś zajął ten numer: weź następny.

## Szablon zadania

```markdown
---
id: E01-02
title: Krótki tytuł
status: todo
owner:
started:
branch:
depends_on: [E01-01]
---

## Cel

Co ma powstać i po co.

## Gotowe, gdy

- Warunek, który da się sprawdzić.

## Pliki

Które części projektu zadanie zmienia. Dwa zadania ruszające te same pliki lepiej robić po kolei.

## Notatki
```

## Szablon etapu (`ETAP.md`)

```markdown
---
id: E01
title: Nazwa etapu
---

## Cel

Co da się zrobić w grze po tym etapie.

## Gotowe, gdy

- Warunek, który da się sprawdzić.
```

Etap nie ma własnego statusu: jest skończony, gdy wszystkie jego zadania są `done` i spełnia swoje „Gotowe, gdy”.
