# Roadmap & Pomysły na funkcje

Lista rekomendowanych funkcji do rozbudowy aplikacji (poza bazowym zakresem z [`GEMINI.md`](./GEMINI.md)).

## Priorytet 1 — Największy efekt (po MVP)

- [x] **Inteligentny Notch (Dynamic Island) z alertami**
  - Dyskretny podgląd metryk wysuwany z notcha MacBooka.
  - Samoczynne alerty przy krytycznym obciążeniu (CPU > 90% przez 15 s, mało miejsca na dysku, bateria ≤ 15%, aplikacja *Not Responding*).
  - Fallback dla monitorów bez notcha (pływająca kapsuła poniżej paska menu).
- [x] **Konfigurowalny Menu Bar**
  - Mikro-wykresy (*sparklines*) lub kompaktowe liczniki CPU/RAM/Net na pasku menu.
  - Szybki popover z metrykami bez otwierania głównego okna.
- [x] **Developer & System Cache Cleaner**
  - Skanowanie i bezpieczne czyszczenie `Xcode DerivedData`, symulatorów iOS, `node_modules`, cache Homebrew/npm/pip/Cargo, starych `.dmg` w Pobranych i logów systemowych.
- [x] **Wizualna mapa dysku (Treemap / Sunburst)**
  - Interaktywna graficzna mapa rozmiarów folderów (w stylu DaisyDisk) z możliwością wchodzenia wgłąb katalogów.
- [x] **Bateria (Waty / kondycja) + GPU & Thermal State**
  - Liczba cykli, maksymalna pojemność (%), bieżący pobór/ładowanie w watach (W), Energy Impact per-app.
  - Obciążenie GPU i *Unified Memory Pressure* na Apple Silicon.
  - Stan termiczny (`thermalState`), temperatury czujników i obroty wentylatorów (RPM).

## Priorytet 2 — Sieć, procesy i historia

- [x] **Oś czasu „Co zjadło zasoby?” (Timeline / History)**
  - Lekki bufor kołowy (1h / 24h) pozwalający sprawdzić na wykresie, który proces wywołał nagły skok CPU, RAM lub drenaż baterii — nawet jeśli już się zamknął.
- [x] **Podgląd aktywnych połączeń sieciowych procesu**
  - Domeny/IP i porty, z którymi łączy się dany proces.
  - Status Wi-Fi (siła sygnału RSSI, prędkość linku, lokalne/publiczne IP).
- [x] **Statystyki dzienne/miesięczne transferu**
  - Podsumowanie zużycia GB per-app (przydatne przy tetheringu).
- [x] **Menedżer autostartu (Login Items & LaunchAgents)**
  - Lista aplikacji i agentów uruchamianych przy starcie systemu z możliwością ich wyłączenia.

## Priorytet 3 — Czyszczenie zaawansowane i dodatki Power-User

- [x] **App Uninstaller (usuwanie resztek)**
  - Wykrywanie powiązanych plików w `~/Library/Application Support`, `Caches` i `Preferences` przy usuwaniu aplikacji.
- [x] **Wyszukiwarka duplikatów i starych nieużywanych plików**
  - Wykrywanie identycznych plików (rozmiar + hash) oraz dużych plików nieotwieranych np. > 6 miesięcy.
- [ ] **Tryb „Boost / Game Mode”**
  - Profil użytkownika zamykający wybrane ciężkie aplikacje w tle jednym kliknięciem (np. Docker, Slack, przeglądarki).
- [x] **Widgety na biurko (WidgetKit)**
  - Natywne widgety macOS w ciemnym, fioletowo-niebieskim stylu z [`design.md`](./design.md).
- [x] **Aktualizacje z GitHuba w aplikacji (In-App Updater)**
  - Automatyczne sprawdzanie wydań w GitHub Releases (`KacperBartlomiejczak/Mac-pulse`), bezpośrednie pobieranie `.dmg` z paskiem postępu i otwieranie instalatora jednym kliknięciem.
