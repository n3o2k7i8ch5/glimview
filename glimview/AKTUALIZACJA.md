# GlimView: skąd się bierze kod i jak go aktualizować

GlimView to [LumaView](https://github.com/ixiehao/LumaView) z naszymi zmianami. Zmiany są tylko w folderze `glimview/`. Resztę repo tworzy skrypt: bierze czyste pliki LumaView i nakłada na nie nasze.

**Nie poprawiaj ręcznie niczego poza `glimview/`.** Następna aktualizacja by to skasowała, dlatego skrypt przerywa, gdy znajdzie takie zmiany.

## Po nowej wersji LumaView

1. **Pobierz ją:** `./glimview/sync-upstream.sh`. Nowy kod jest przygotowany w gicie, ale niezapisany. Skrypt wypisuje, co nowego w LumaView.
2. **Jeśli skrypt się zatrzymał,** żaden plik nie został zmieniony. Popraw to, co wskazał (tabela niżej), i uruchom go ponownie.
3. **Sprawdź pliki zastąpione w całości,** jeśli skrypt je wymienił. LumaView coś w nich zmieniło, a my mamy własne wersje. Przenieś do `glimview/`, co potrzebne.
4. **Sprawdź całość:** `./Scripts/validate-project.sh` (testy i budowanie) oraz `git diff --cached`.
5. **Zapisz:** `git commit`. To commit scalający, dzięki niemu skrypt wie, od której wersji LumaView zacząć następnym razem.
6. **Wydaj** (niżej), jeśli zmiany mają trafić do ludzi.

Wycofanie się przed zapisaniem: `git merge --abort`. Nie rób tego z niezapisanymi zmianami w `glimview/`.

## Gdy skrypt się zatrzyma

| Komunikat | Co to znaczy | Co zrobić |
|---|---|---|
| `expected 1, found 0` i fragment kodu | LumaView zmieniło miejsce, które podmieniamy | Znajdź je w nowym kodzie (`git show upstream/main:<plik>`) i popraw fragment w `rebrand.py`. Jeśli zniknęło, bo LumaView z niego zrezygnowało, usuń podmianę |
| `expected 1, found 2` | Ten sam fragment jest teraz w dwóch miejscach | Podmień oba albo wydłuż fragment, żeby wskazywał jedno |
| `the file is gone` | Plik usunięto albo przeniesiono | Popraw ścieżkę w `rebrand.py` |
| `texts still name LumaView` | Doszedł tekst z nazwą lub adresem LumaView | Widzi go użytkownik: dopisz podmianę. Nie widzi: dopisz wyjątek w `check_names` |
| `no tests of the update checker found` | LumaView przebudowało testy swoich aktualizacji | Sprawdź, czy ich testy jeszcze pasują, i popraw `remove_update_tests` |
| Błąd kompilacji przy `UpdateChecker` | LumaView używa aktualizacji w nowym miejscu | Dopasuj je do naszego `UpdateChecker.swift` w sekcji `updates` |

## Co zmieniamy i dlaczego

Każda pozycja to osobna funkcja w `rebrand.py`.

| Co | Dlaczego |
|---|---|
| **Pliki zastąpione w całości** (`own_files`): README, PRIVACY, SECURITY, `UpdateChecker.swift`, ikony | Opisują naszą aplikację, nasze adresy i nasze aktualizacje |
| **Pliki usunięte** (`own_files`): README po chińsku i japońsku, publikacja strony LumaView | Prowadziły do pobierania LumaView. Naszą stronę wdrażamy z `glimview/site` |
| **Nazwa** (`app_name`): teksty w kodzie i w 7 językach | Użytkownik widzi GlimView. Nazwy plików i klas zostają, żeby kod pasował do LumaView |
| **Aktualizacje** (`updates`): Sparkle zamiast pytania GitHuba, menu Pomoc, Ustawienia, klucze `SU…` w `Info.plist` | LumaView tylko otwiera stronę pobierania. Sparkle sam instaluje nową wersję |
| **Licencje** (`licenses`): Sparkle w oknie O aplikacji | Wymaga tego licencja Sparkle |
| **Projekt Xcode** (`project`): bundle ID, wersja, numer builda, pakiet Sparkle, nasz plik z testami | Bundle ID nie może się zmienić, inaczej aktualizacje przestaną działać |
| **Testy** (`tests`): nasza nazwa i adresy, bez testów aktualizacji LumaView | Testy LumaView oczekują jego nazwy. Test statusu PDF działa tylko w jasnym wyglądzie, więc go wymuszamy |
| **GitHub** (`repository_files`): linki do pobierania i zgłaszania luk | Prowadziły do autora LumaView |

## Zmiana w samym GlimView

Popraw pliki w `glimview/` i uruchom `./glimview/sync-upstream.sh --current`. Buduje kod od nowa z tej samej wersji LumaView. Potem punkty 4 i 5.

## Wersje

- Wersja GlimView jest niezależna od wersji LumaView. Ustawiasz ją w `config.env` (`VERSION`, `BUILD_NUMBER`), nie w Xcode.
- Tagi `v…` w tym repo to wydania GlimView. LumaView ma tagi o tych samych nazwach, dlatego skrypt ich nie pobiera. Nie rób `git fetch upstream --tags`.

## Wydanie

1. `config.env`: podnieś `VERSION` i `BUILD_NUMBER`. Opis zmian po angielsku w `release-notes/<wersja>.md`.
2. `./glimview/sync-upstream.sh --current`, `./Scripts/validate-project.sh`, commit i push.
3. `./glimview/release.sh`: podpisany i notaryzowany DMG w `dist/`.
4. GitHub Release `v<wersja>` w tym repo: DMG i `.sha256`.
5. Wersja i link do DMG w `glimview/site/public/index.html`.
6. `./glimview/make-appcast.sh`: ogłasza wersję zainstalowanym aplikacjom. macOS może zapytać o hasło do Maca.
7. Commit, push i `firebase deploy --only hosting` w `glimview/site`. Na końcu, inaczej aplikacje dostaną link do pliku, którego jeszcze nie ma.

Commity w tym repo są publiczne: `git config user.email daniwan.apps@gmail.com`.
