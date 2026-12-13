## Co nowego w MacPulse v1.1.0

### Czujniki temperatur, wentylatory (RPM), Memory Pressure i Energy Impact per-app
- **Czujniki SMC i chłodzenie:** Natywny odczyt temperatur (CPU, GPU, SSD/NAND, Bateria, Obudowa) oraz obrotów wentylatorów (RPM, zakres min–max, % prędkości) bez uprawnień root (IOKit `AppleSMC`) + nowa karta **Czujniki temperatur i wentylatory** na Dashboardzie (z obsługą MacBooków z chłodzeniem pasywnym).
- **Unified Memory Pressure:** Odczyt natywnej presji pamięci macOS (`kern.memorystatus_vm_pressure_level`) z kolorowym wskaźnikiem na karcie struktury RAM.
- **Energy Impact per-app:** Obliczanie zużycia energii na proces i grupę aplikacji (CPU + package idle wakeups + dysk I/O + sieć z `rusage_info_v4`), nowa sortowalna kolumna **Energia** oraz karta **Najwyższa energia** w Monitorze Procesów.

### Inteligentny Dynamic Island (Notch UI) z alertami i poprawką Menu Bar
- **Samoczynne alerty w Notchu:** Powiadomienia przy CPU > 90% przez 15 s, niskim miejscu na dysku, baterii ≤ 15% oraz zawieszonych aplikacjach (*Not Responding*), z trybem pływającej kapsuły dla monitorów bez notcha.
- **Zwarty pasek Menu Bar:** Wszystkie włączone wskaźniki (CPU, RAM, Dysk, Sieć) renderowane w jednym kompaktowym slocie z równym spacingiem (`8 pt`), z mikro-wykresami (*sparklines*) i szybkim popoverem — ikony nie rozpychają się już pod Dynamic Island, a systemowe ikony nie wcinają się między metryki MacPulse.
- **Węższy kompaktowy Notch:** Zacieśnione uszy notcha dające dodatkowy luz dla ikon paska menu.

### Oś czasu, Monitor Sieci i In-App Updater
- **Oś czasu („Co zjadło zasoby?”):** Bufor kołowy 1h / 24h z wykrywaniem skoków obciążenia i przypisaniem winnych procesów.
- **Aktywne połączenia sieciowe i Wi-Fi:** Podgląd hostów/portów per proces (`lsof`) oraz status Wi-Fi (RSSI, prędkość linku, lokalne/publiczne IP).
- **Wbudowane aktualizacje z GitHub Releases:** Automatyczne sprawdzanie nowych wersji, pobieranie `.dmg` z paskiem postępu i otwieranie instalatora jednym kliknięciem.
