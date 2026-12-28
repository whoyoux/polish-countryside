# Muzyka i dźwięki

Muzyka i większość odgłosów są nasze: liczą je skrypty Pythona, bez nagrań i bez cudzych próbek. Kroki, uderzenia i kliknięcia przycisków są z paczek Kenneya ([licencje.md](licencje.md)).

| Plik | Co jest w środku |
|---|---|
| `tools/audio/synth.py` | Instrumenty, perkusja i efekty |
| `tools/audio/songs.py` | Utwory: melodie zapisane nutami, akordy i aranżacje |
| `tools/audio/sounds.py` | Odgłosy: puszki, picie, kasa, zwierzęta, dzwon, pogoda |
| `tools/audio/levels.sh` | Tabela głośności wszystkich plików (`levels.py`) |
| `scripts/core/music.gd` | Odtwarza jeden utwór naraz i dżingle (`Music.play`, `Music.jingle`) |
| `scripts/core/game_sound.gd` | Odtwarza dźwięk w miejscu zdarzenia (`GameSound.play`) |
| `scripts/gameplay/life_music.gd` | Decyduje, co gra we wsi: radio, kolumna w remizie, spacer, pościg |
| `scripts/gameplay/radio.gd` | Ramówka Radia Błotnica: piosenki z wykonawcami, reklamy, komunikaty i wiadomości o zdarzeniu dnia. Wynika z numeru dnia, więc wszyscy słyszą to samo |
| `scripts/gameplay/life_sounds.gd` | Podpina odgłosy do tego, co robią gracze i postacie |
| `scripts/gameplay/babble.gd` | Głosy mieszkańców: bełkot z sylab `assets/sounds/voice`, gdy ktoś coś mówi. Głos i tempo każdej postaci są w `VOICES` |
| `scripts/gameplay/ambience.gd` | Tło: wiatr, ptaki, świerszcze, żaby, dzwon |

## Budowanie

```bash
tools/audio/build.sh                 # wszystko
tools/audio/build.sh menu can_pick   # tylko wybrane
```

Skrypt sam zakłada środowisko w `tools/audio/.venv`. Gotowe pliki `.ogg` są w repo, więc do samej gry nie trzeba niczego budować.

## Nowy odgłos

1. Funkcja w `sounds.py` i wpis w `SOUNDS` (ile wersji, jak głośno).
2. Rodzaj w `GameSound.Kind`, `FILES` i `LEVELS_DB`. Decybele dobierz tabelą z `tools/audio/levels.sh <nazwa>`.
3. Wywołanie. Gdy dźwięk wynika ze stanu gracza albo z wiadomości, dopisz go w `life_sounds.gd`, a nie w kodzie zasad. Wtedy słyszą go wszyscy.

## Nowy utwór

Melodia to napis, na przykład `"E5/.75 r/.25 C5/1"`: nuta i czas w uderzeniach. Akordy to lista nazw, po jednym na takt. Wzorem jest najkrótszy utwór, `reward()`. Melodie muszą być nasze: nie przepisujemy znanych piosenek.

## Nowa piosenka, reklama albo komunikat w radiu

Piosenka: utwór w `SONGS` w `songs.py` i wpis w `Radio.SONGS` (tempo, wykonawca, tytuł). Reklama i komunikat to dwa krótkie zdania w `Radio.ADS` albo `Radio.NEWS`, a wiadomość o zdarzeniu dnia jest w `Radio.EVENT_NEWS`. Firmy i zespoły są zmyślone. Tłumaczenia trafiają do `translations/en.po`.

## Głośność

- Utwory mają podobną średnią głośność (`SONGS`), a gra dodatkowo je ścisza (`Music.play(utwór, decybele)`).
- Częste dźwięki są ciche, a rzadkie i ważne głośne. `tools/audio/levels.sh` mierzy pliki i dodaje decybele z `LEVELS_DB`. W kolumnie „w grze” kroki i drobiazgi mają około -35 do -25 LUFS, zwykłe odgłosy -25 do -18, a ważne sygnały najwyżej około -15.
- Dźwięk bliżej niż `unit_size` gra do 3 dB głośniej, więc trzeba uważać na to, co gracz ma przy sobie albo pod sobą: silnik, gitarę, kozę.
- Gdy słychać innego gracza, muzyka cichnie o 10 dB, a tło i silniki o 6 dB (`Music.update_ducking`). Dżingiel ścisza tylko muzykę.
- Ściszają się całe szyny z `SettingsOptions.DUCKED`. Nowy głośnik z muzyką dostaje `BUS_TUNES`, a tło i pętle `BUS_AMBIENT`, inaczej zagłuszy rozmowę. Zwykłe odgłosy idą na `BUS_SFX`.
- Dwie melodie naraz to hałas: przy radiu, remizie i gitarze nie włącza się utwór na spacer, a podczas pościgu muzyka ze wsi cichnie (`LifeMusic.aside_db`).
- Dźwięk, który się powtarza, potrzebuje przerw albo losowego odstępu. Wysokość losuje już `GameSound`.
