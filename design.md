# design.md — System Projektowy (Design System)

Ten dokument jest jedynym źródłem prawdy (Single Source of Truth) dla wyglądu, kolorów, typografii, komponentów i mikrointerakcji aplikacji. Subagent **`ui-designer`** weryfikuje każdy ukończony feature pod kątem pełnej zgodności z poniższymi wytycznymi.

---

## 1. Wizja wizualna i motyw

- **Styl:** Nowoczesny, gamingowy interfejs na macOS — połączenie natywnej jakości Apple HIG z cyberpunkowo-gamingowym akcentem kolorystycznym.
- **Tryb kolorystyczny:** **Dark Mode only** (wymuszony ciemny motyw `.preferredColorScheme(.dark)` w całej aplikacji, oknie głównym, popoverze Menu Bar oraz nakładce Notch).
- **Charakter:** Ciemne, głębokie tła i półprzezroczyste szkło macOS (`ultraThinMaterial` / `regularMaterial`) z **subtelnym fioletowo-niebieskim gradientem** oraz delikatną poświatą (*glow*) na aktywnych elementach, wykresach i paskach zużycia zasobów.
- **Zasada powściągliwości:** Efekty glow i gradienty służą podkreśleniu kluczowych danych (wykresy, aktywne zakładki, paski postępu, KPI) — nigdy nie mogą obniżać czytelności tekstu ani tworzyć wizualnego chaosu.

---

## 2. Paleta kolorów (Color Tokens)

### Tła i powierzchnie (Dark Obsidian + Glass)

| Token | Hex | Zastosowanie |
| :--- | :--- | :--- |
| `bg.canvas` | `#0B0D14` | Główne tło okna (głęboki granatowo-obsydianowy) |
| `bg.elevated` | `#121624` | Karty, panele boczne, tło tabel |
| `bg.surfaceHover` | `#1A2035` | Stan hover wierszy listy i elementów interaktywnych |
| `bg.glassOverlay` | `ultraThinMaterial` + `#121624` (60%) | Półprzezroczyste karty macOS z lekkim chłodnym tintem |
| `border.subtle` | `#FFFFFF` (8% opacity) | Subtelne obramowanie kart i separatorów |
| `border.accent` | `#8B5CF6` (35% opacity) | Obramowanie aktywnej/wybranej karty lub focus ring |

### Główny gradient gamingowy (Purple → Blue)

| Token | Hex | Zastosowanie |
| :--- | :--- | :--- |
| `accent.purple` | `#8B5CF6` | Początek gradientu (żywy fiolet) |
| `accent.indigo` | `#6366F1` | Środek gradientu (indygo — płynne przejście) |
| `accent.blue` | `#3B82F6` | Koniec gradientu (elektryzujący niebieski) |
| `accent.cyan` | `#22D3EE` | Opcjonalny highlight dla szczytów wykresów / aktywności sieci |

- **Primary Gradient (`gradient.brand`):** `LinearGradient(colors: [#8B5CF6, #6366F1, #3B82F6], startPoint: .topLeading, endPoint: .bottomTrailing)`
- **Subtle Glow (`shadow.brandGlow`):** cień w kolorze `#7C3AED` lub `#3B82F6` z opacity `0.25–0.35`, `radius: 12–16` — stosowany wyłącznie na aktywnych kartach KPI, głównych przyciskach CTA i liniach wykresów.

### Kolory semantyczne (obciążenie zasobów)

| Stan | Hex | Zastosowanie |
| :--- | :--- | :--- |
| `status.optimal` | `#22D3EE` / `#34D399` | Niskie obciążenie (< 50%), normalna praca |
| `status.elevated` | `#F59E0B` | Podwyższone obciążenie (50–80%), ostrzeżenie |
| `status.critical` | `#F43F5E` | Krytyczne obciążenie (> 80%), bardzo duże pliki, akcje destrukcyjne |

### Tekst (kontrast min. WCAG AA)

| Token | Hex | Zastosowanie |
| :--- | :--- | :--- |
| `text.primary` | `#F8FAFC` | Główne nagłówki, wartości KPI, nazwy procesów |
| `text.secondary` | `#94A3B8` | Etykiety, ścieżki plików, pomocnicze opisy |
| `text.tertiary` | `#64748B` | Jednostki, metadane drugorzędne, placeholder |

---

## 3. Typografia

- **Font interfejsu:** Natywny systemowy **SF Pro** (`.system(.body)` / `.title2` / `.headline`).
- **Liczby i metryki w czasie rzeczywistym:** **OBOWIĄZKOWO `.monospacedDigit()`** (lub `.system(.body, design: .monospaced)`) dla wszystkich zmieniających się wartości: % CPU, GB RAM, MB/s dysku i sieci, rozmiary plików. Zapobiega to „skakaniu” tekstu podczas odświeżania.
- **Hierarchia:**
  - Wartość KPI na karcie: `28–32 pt`, `.bold`, `.monospacedDigit()`
  - Tytuł sekcji / ekranu: `20–22 pt`, `.semibold`
  - Nagłówek karty: `13 pt`, `.semibold`, `text.secondary` (opcjonalnie uppercase z lekkim trackingiem `+0.5`)
  - Wiersz tabeli procesów / plików: `13 pt`, `.regular` (nazwa `.medium`, metryki `.monospacedDigit()`)
  - Ścieżki plików i podtytuły: `11–12 pt`, `text.secondary`, `.truncationMode(.middle)` dla długich ścieżek

---

## 4. Layout, odstępy i komponenty

- **Siatka odstępów:** Wielokrotności `4 pt` (`4, 8, 12, 16, 20, 24`).
- **Zaokrąglenia (Corner Radius):**
  - Karty metryk: `14–16 pt` (z `.clipShape(.rect(cornerRadius: 14, style: .continuous))`)
  - Wiersze aktywne / przyciski / inputy: `8–10 pt`
  - Paski postępu / badge'e: `.capsule`
- **Karty Dashboardu (Glass Cards):**
  - Tło: `bg.elevated` lub `ultraThinMaterial` z nakładką `bg.elevated.opacity(0.65)`
  - Obramowanie: `1 pt` stroke w kolorze `border.subtle` (lub `gradient.brand` z niską przezroczystością dla karty aktywnej/wybranej)
  - Wewnętrzny padding: `16 pt`
  - Wykresy (Swift Charts): linia w `gradient.brand` (`lineWidth: 2`) + wypełnienie pod wykresem (area gradient od `accent.purple.opacity(0.28)` do `.clear`).
- **Tabela procesów (Per-App / Per-Process):**
  - Czytelna, sortowalna tabela z ikoną aplikacji, nazwą, zużyciem **CPU**, **RAM**, **Dysk I/O**, **Sieć (↓ / ↑)**.
  - Pasek wyszukiwania i filtry w górnym pasku.
  - Wyraźny stan hover (`bg.surfaceHover`) oraz akcje kontekstowe (Pokaż w Finderze, Zakończ proces — z potwierdzeniem dla akcji destrukcyjnych).
- **Skaner dużych plików (Disk Cleaner):**
  - Wybór katalogu / dysku + pasek postępu skanowania w `gradient.brand`.
  - Lista posortowana malejąco po rozmiarze z wizualnym paskiem proporcji rozmiaru pliku.
  - Bezpieczne akcje: Quick Look, Pokaż w Finderze, Przenieś do Kosza (nigdy permanentne usuwanie bez ostrzeżenia).
- **Notch UI / Menu Bar (opcjonalne moduły):**
  - Notch UI: czysta czerń (`#000000`) płynnie łącząca się ze sprzętowym notchem + akcenty tekstowe/wykresy w `gradient.brand`.
  - Menu Bar: ikona template lub subtelny tekst metryk w `.monospacedDigit()`, popover w tym samym ciemnym motywie.

---

## 5. Animacje i mikrointerakcje

Zgodnie ze skillami `apple-design`, `emil-design-eng` oraz `animate`:
- **Brak opóźnień (Zero Latency):** Przyciski reagują natychmiast na kliknięcie (subtelne `scaleEffect(0.97)` przy wciśnięciu, szybkie `easeOut` ~`120–180 ms`).
- **Nie animuj częstych odświeżeń bez potrzeby:** Aktualizacje liczb i tabel procesów co 1–2s nie powinny migotać ani stosować ciężkich animacji układu — animuj płynnie jedynie paski postępu / wykresy tam, gdzie poprawia to czytelność.
- **Przejścia i sprężyny:** Do rozwijania paneli, kart i Notch UI używaj natywnych sprężyn SwiftUI (`.spring(duration: 0.3, bounce: 0.15)`).
- **Reduce Motion:** Zawsze respektuj `@Environment(\.accessibilityReduceMotion)` — wyłączaj animacje ruchu i zastępuj je natychmiastową zmianą lub delikatnym crossfade.

---

## 6. Kryteria akceptacji dla subagenta `ui-designer`

Subagent **`ui-designer`** po każdym ukończonym feature'rze sprawdza poniższe punkty i zwraca **`PASS`** albo **`FAIL`** wraz z listą powodów:

1. **Dark Mode only:** Czy widoki wymuszają / są w pełni przystosowane do ciemnego motywu (brak jasnych teł, nieczytelnych domyślnych kolorów)?
2. **Paleta i gradient:** Czy użyto zdefiniowanych tokenów (`bg.canvas`, `bg.elevated`, `gradient.brand` fiolet→niebieski, `status.*`) bez przypadkowych, niespójnych kolorów?
3. **Subtelność glow i szkła:** Czy efekty glow/gradient nie pogarszają kontrastu tekstu (WCAG AA) i nie wyglądają agresywnie?
4. **Typografia metryk:** Czy wszystkie dynamiczne liczby (CPU, RAM, Dysk, Sieć, rozmiary plików) używają `.monospacedDigit()`?
5. **Spójność układu:** Czy zachowano siatkę `4 pt`, ciągłe zaokrąglenia (`.continuous`) i natywne wzorce macOS (HIG, brak przestarzałych API SwiftUI)?
6. **Mikrointerakcje i Reduce Motion:** Czy respektowane jest `accessibilityReduceMotion` oraz brak zbędnych, męczących animacji?
