# GEMINI.md — Monitor zasobów i skaner dysku dla macOS

Ten plik stanowi główny kontekst projektu dla agentów AI oraz dewelopera. Opisuje wizję aplikacji, aktualny stan repozytorium, system projektowy, subagentów, zasady testowania oraz listę zainstalowanych skilli w projekcie.

---

## 1. Cel projektu — co budujemy

Budujemy **natywną aplikację na macOS** (Swift / SwiftUI + AppKit), która daje pełny, czytelny podgląd zużycia zasobów MacBooka w czasie rzeczywistym oraz pozwala szybko odzyskać miejsce na dysku.

### Główne założenia i funkcje

1. **Podgląd ogólnych parametrów MacBooka (Dashboard)**
   - Zużycie **CPU** (ogólne, podział na rdzenie / User vs System, historia w czasie).
   - Zużycie **RAM** (pamięć używana, wolna, skompresowana, pressure, swap).
   - Zużycie **Dysku** (zajęte/wolne miejsce, aktywność odczytu/zapisu I/O).
   - Zużycie **Sieci / Internetu** (bieżący download/upload, łączny transfer).
   - Dodatkowe parametry sprzętowe (np. bateria, temperatura / stan termiczny, uptime — do rozbudowy w kolejnych etapach).

2. **Szczegółowy monitor procesów i aplikacji (Per-App / Per-Process)**
   - Dokładna lista działających programów i procesów z możliwością sortowania i filtrowania.
   - Podgląd ile dokładnie konkretny program zużywa:
     - **RAM** (pamięć fizyczna / footprint),
     - **CPU** (% obciążenia),
     - **Dysku** (operacje odczytu/zapisu I/O),
     - **Internetu / Sieci** (pobieranie i wysyłanie danych przez proces).
   - Możliwość szybkiego zidentyfikowania „zjadaczy zasobów” (oraz opcjonalnie bezpiecznego zakończenia procesu / podejrzenia go w Finderze).

3. **Skaner dużych plików (Disk Cleaner / Large Files Scanner)**
   - Skanowanie wskazanego katalogu lub całego dysku użytkownika w poszukiwaniu największych plików i folderów zapychających pamięć.
   - Przejrzysta lista wyników posortowana od największych plików (z filtrowaniem po typie/rozmiarze i ścieżce).
   - Bezpieczne akcje na plikach: podgląd w Finderze, Quick Look, przeniesienie do Kosza.

4. **Natywne doświadczenie macOS i gamingowy styl UI**
   - Płynny, dopracowany interfejs w duchu Apple Human Interface Guidelines, utrzymany w **ciemnym, gamingowym stylu** (półprzezroczyste szkło macOS + subtelny fioletowo-niebieski gradient i glow).
   - Pełna specyfikacja wizualna znajduje się w pliku [`design.md`](./design.md).
   - Opcjonalna integracja z **Menu Bar** oraz/lub **Notch UI (Dynamic Island dla MacBooka)** dla szybkiego podglądu kluczowych metryk bez otwierania głównego okna.

---

## 2. Aktualny stan repozytorium

Repozytorium jest na etapie **inicjalnym (przed utworzeniem projektu Xcode)**:
- Brak jeszcze plików źródłowych Swift / projektu `.xcodeproj` ani repozytorium Git.
- Skonfigurowane jest środowisko skilli AI w katalogu `.agents/skills/` (z dowiązaniami symbolicznymi w `.claude/skills/` oraz plikiem blokady `skills-lock.json`).
- Zdefiniowano system projektowy w `design.md` oraz rolę subagentów `explorer` i `ui-designer`.

```text
macos-app/
├── GEMINI.md               # Ten plik — opis projektu, zasady pracy i subagenci
├── design.md               # System projektowy (Dark Mode, fioletowo-niebieski gradient, komponenty)
├── skills-lock.json        # Rejestr zainstalowanych skilli i ich wersji
├── .agents/skills/         # Źródłowe definicje skilli (SKILL.md + zasoby)
└── .claude/skills/         # Symlinki do .agents/skills/
```

---

## 3. Subagenci projektu (Obowiązkowy workflow)

W projekcie korzystamy z dwóch wyspecjalizowanych subagentów. Jeśli w nowej sesji nie są jeszcze zdefiniowani, główny agent **musi** ich najpierw utworzyć przez `define_subagent` zgodnie z poniższą specyfikacją:

### 1. `explorer` (Wyszukiwanie i przeglądanie plików)
- **Kiedy uruchamiać:** **ZAWSZE**, gdy chcesz przeszukać repozytorium, znaleźć potrzebne pliki, sprawdzić strukturę projektu lub przejrzeć istniejący kod przed wprowadzeniem zmian.
- **Model docelowy:** `gemini hydrogen low` → mapowany w `invoke_subagent` na **`Model: "flash_lite"`**.
- **Uprawnienia:** Tylko do odczytu (`EnableWriteTools: false`).
- **Zadanie:** Szybko zlokalizować odpowiednie pliki, typy, symbole i zależności w repozytorium oraz zwrócić zwięzłe podsumowanie ścieżek (z numerami linii) potrzebnych głównemu agentowi.

### 2. `ui-designer` (Audyt zgodności z `design.md`)
- **Kiedy uruchamiać:** **ZAWSZE po zakończeniu każdego feature'a** (przed zgłoszeniem zadania jako ukończonego użytkownikowi).
- **Model docelowy:** `gemini hydrogen medium` → mapowany w `invoke_subagent` na **`Model: "flash"`**.
- **Uprawnienia:** Tylko do odczytu (`EnableWriteTools: false`).
- **Zadanie:** Przejrzeć zmienione/nowe widoki i komponenty UI oraz porównać je rygorystycznie z [`design.md`](./design.md).
- **Wymagany format wyniku:**
  - Na samej górze raportu jawna flaga: **`STATUS: PASS`** lub **`STATUS: FAIL`**.
  - Lista konkretnych powodów (plik, linia/komponent, które wymaganie z `design.md` zostało spełnione lub naruszone oraz jak naprawić ewentualne niezgodności).
- **Postępowanie przy `FAIL`:** Główny agent poprawia zgłoszone uwagi i ponownie uruchamia `ui-designer`, aż uzyska **`PASS`**.

---

## 4. Testowanie

- Dla każdego nowego feature'a **pisz testy jednostkowe w Swift Testing** (weryfikujące logikę zbierania i przeliczania metryk CPU/RAM/Dysku/Sieci, parsowanie i sortowanie procesów, logikę skanera dużych plików oraz ViewModele).
- Korzystaj ze skilla `swift-testing-pro` (jeśli dostępny w środowisku), aby testy były zgodne z nowoczesnymi praktykami Swift Testing (`@Test`, `#expect`, parametryzacja, brak niepotrzebnych sleepów).
- Przed zakończeniem zadania uruchamiaj kompilację i testy, aby potwierdzić, że wszystko przechodzi bez błędów.

---

## 5. Skille zainstalowane w projekcie

Projekt zawiera **7 skilli** w `.agents/skills/` wspierających tworzenie natywnej aplikacji macOS, kodowanie w SwiftUI oraz dopracowanie interfejsu i animacji. Przed przystąpieniem do prac z danego obszaru agent powinien wczytać odpowiedni plik `SKILL.md`.

### Natywny macOS i SwiftUI

| Skill | Ścieżka | Źródło | Zastosowanie |
| :--- | :--- | :--- | :--- |
| **`macos-patterns`** | `.agents/skills/macos-patterns/SKILL.md` | `fayazara/macos-app-skills` | Kluczowe wzorce natywnego macOS (Menu Bar / `MenuBarExtra` / `NSStatusItem`, panele pływające, poziomy okien, skróty klawiszowe, Quick Look, schowek, launch at login, focus/activation policy). Używać proaktywnie przy każdym komponencie specyficznym dla macOS. |
| **`macos-build`** | `.agents/skills/macos-build/SKILL.md` | `fayazara/macos-app-skills` | Budowanie i weryfikacja kompilacji natywnej aplikacji macOS z linii poleceń za pomocą `xcodebuild`, wykrywanie schematów oraz diagnozowanie błędów kompilacji. |
| **`macos-notch-ui`** | `.agents/skills/macos-notch-ui/SKILL.md` | `fayazara/macos-app-skills` | Tworzenie nakładki w stylu Dynamic Island wysuwającej się z notcha MacBooka (`NotchWindow` na bazie `NSPanel`, `NotchShape` z wklęsłymi krzywymi Beziera, matematyka pozycjonowania na `NSScreen.frame`, animacje sprężynowe). Zawiera gotowe pliki referencyjne w `references/`. |
| **`swiftui-pro`** | `.agents/skills/swiftui-pro/SKILL.md` | `twostraws/SwiftUI-Agent-Skill` | Przegląd i pisanie kodu Swift/SwiftUI zgodnie z nowoczesnymi praktykami (brak przestarzałych API, wydajność widoków, poprawny data flow, nawigacja, dostępność, lokalizacja, higiena kodu). Zawiera rozbudowany zestaw reguł w `references/`. |

### Design, interakcje i animacje

| Skill | Ścieżka | Źródło | Zastosowanie |
| :--- | :--- | :--- | :--- |
| **`apple-design`** | `.agents/skills/apple-design/SKILL.md` | `emilkowalski/skills` | Zasady projektowania płynnych, fizycznych interfejsów w stylu Apple (inspirowane WWDC *Designing Fluid Interfaces*): brak opóźnień, animacje sprężynowe i przerywalne, bezpośrednia manipulacja, materiały półprzezroczyste, typografia i Reduce Motion. |
| **`emil-design-eng`** | `.agents/skills/emil-design-eng/SKILL.md` | `emilkowalski/skills` | Filozofia design engineeringu i dopracowania detali UI: stany hover/press, punkty zakotwiczenia popoverów, timing tooltipów, spójność mikrointerakcji i „niewidoczne detale”, które sprawiają, że aplikacja jest przyjemna w użyciu. |
| **`animate`** | `.agents/skills/animate/SKILL.md` | `emilkowalski/skills` | Świadome podejmowanie decyzji o animacjach krok po kroku: czy dany element w ogóle powinien się animować (częstotliwość użycia), jaki jest cel ruchu, dobór krzywej/sprężyny, obsługa przerwań oraz respektowanie Reduce Motion. Zawiera dodatkowo `RECIPES.md`. |

---

## 6. Zasady pracy dla agenta

1. **Nie zgaduj — ZAWSZE pytaj użytkownika** — jeśli wymagania są niejasne, brakuje decyzji projektowej/produktowej lub nie masz pewności co do intencji użytkownika, **zatrzymaj się i zapytaj** zamiast przyjmować własne założenia.
2. **Używaj subagentów zgodnie z workflow** — zawsze wywołuj `explorer` (`flash_lite`) do przeszukiwania i przeglądania plików projektu oraz `ui-designer` (`flash`) po ukończeniu każdego feature'a do audytu zgodności z `design.md` (`PASS` / `FAIL`).
3. **Pisz testy dla każdego feature'a** — pokrywaj logikę biznesową, parsery metryk, skaner dysku i ViewModele testami jednostkowymi w Swift Testing.
4. **Trzymaj się `design.md` i skilli projektu** — przy kodzie macOS/SwiftUI sięgaj po `macos-patterns`, `swiftui-pro` i `macos-build`; przy UI, notchu i animacjach po `design.md`, `macos-notch-ui`, `apple-design`, `emil-design-eng` oraz `animate`.
5. **Natywność i wydajność przede wszystkim** — aplikacja monitorująca zasoby sama musi zużywać minimalną ilość CPU i RAM (odświeżanie metryk w tle w rozsądnych interwałach, asynchroniczne skanowanie dysku bez blokowania wątku głównego).
6. **Brak zbędnych zależności** — nie dodawaj zewnętrznych bibliotek/frameworków bez wcześniejszego uzgodnienia; preferuj natywne API Apple (SwiftUI, AppKit, Foundation, Darwin/libproc/sysctl/IOKit).
7. **Czysta struktura plików** — rozdzielaj osobne typy (`struct`, `class`, `enum`) na osobne pliki Swift i grupuj je według funkcjonalności (np. `Dashboard/`, `Processes/`, `DiskScanner/`, `Notch/`, `Services/`, `DesignSystem/`).
8. **Uprawnienia macOS** — pamiętaj o wymaganiach systemowych przy monitorowaniu procesów i skanowaniu dysku (np. App Sandbox vs Full Disk Access / uprawnienia do katalogów) i projektuj przepływ uprawnień w sposób czytelny dla użytkownika.
9. **Tłumacz każdą decyzję prostym, nietechnicznym językiem (OBOWIĄZKOWO)** — zawsze, gdy podejmujesz decyzję projektową lub wdrożeniową (przed lub po zmianie), **wytłumacz użytkownikowi najprościej jak się da — jak osobie nietechnicznej** (bez żargonu, na prostych porównaniach z życia):
   - **Co wybrałeś i dlaczego** (po co to robimy i jaki daje efekt),
   - **Jakie były alternatywy** (jak inaczej można było to rozwiązać),
   - **Jakie są minusy / kompromisy Twojej decyzji** (co tracimy albo na co trzeba uważać).
