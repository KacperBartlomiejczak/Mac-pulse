# MacPulse

Natywny monitor zasobów MacBooka (CPU, RAM, dysk, sieć), lista procesów, skaner dużych plików i wskaźniki w Menu Bar. Działa w tle.

## Instalacja

1. Pobierz najnowszy `MacPulse-x.y.z.dmg` z zakładki [Releases](../../releases/latest).
2. Otwórz plik i przeciągnij **MacPulse** do folderu **Applications**.
3. Pierwsze uruchomienie: aplikacja nie jest podpisana certyfikatem Apple Developer, więc macOS może ją zablokować.
   Kliknij prawym przyciskiem **MacPulse → Otwórz → Otwórz**.
   Jeśli to nie pomoże: **Ustawienia systemowe → Prywatność i ochrona → „Otwórz mimo to"**
   albo w Terminalu: `xattr -dr com.apple.quarantine /Applications/MacPulse.app`

Wymagania: macOS 15 lub nowszy.

## Budowanie ze źródeł

```bash
scripts/build-dmg.sh 1.0.0   # wynik: build/MacPulse-1.0.0.dmg
```

## Wydanie nowej wersji

```bash
git tag v1.0.0
git push origin v1.0.0
```

GitHub Actions zbuduje DMG i opublikuje go w Releases.
