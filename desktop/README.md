# Desktop build

CubeForge Desktop używa Neutralinojs i systemowego Microsoft Edge WebView2. Nie bundluje pełnego Chromium, dlatego jest znacznie mniejszy od aplikacji Electron.

## Wymagania builda

- Windows x64;
- Node.js;
- `@neutralinojs/neu` 11.7.2 lub nowszy kompatybilny;
- framework Neutralino 6.8.0;
- WebView2 Runtime do uruchomienia aplikacji.

## Build

Z katalogu repo uruchom:

```powershell
./scripts/build_desktop.ps1
```

Skrypt oczekuje polecenia `neu` dostępnego w PATH. Kopiuje aktualne centrum i modeler, a następnie buduje pojedynczy plik Windows z osadzonymi zasobami.

## Zapis

Aplikacja używa stałego lokalnego portu `59321`, dzięki czemu localStorage ma stabilne pochodzenie pomiędzy uruchomieniami. Jednocześnie można uruchomić tylko jedną instancję korzystającą z tego portu.

Eksport JSON/OBJ nadal jest zalecaną kopią zapasową.

Wersja 0.28 dodaje Animation Studio. Klipy są częścią zwykłego eksportu projektu, a pojedynczy zestaw można dodatkowo pobrać jako `*.cubeforge-animation.json`.

Wersja 0.28.2 ulepsza Modeler o widoczny tryb **Zastąp w 3D**: wybrany kolor można nałożyć kliknięciem na pojedynczą kostkę albo całą połączoną ściankę, z podświetleniem celu, współrzędnymi, obsługą undo i blokady warstw.

Wersja 0.28.3 dodaje edycję skoordynowanego patrolu: profil taktyczny, role klasowe, loadouty umiejętności, zasięg wspólnego celu oraz warunki grupowego odwrotu. Walidator sprawdza spójność tych danych przed eksportem do Mythbounds.

Wersja 0.29.0 dodaje pełny kontrakt questów wielu NPC: rozdziały, kolejność, giver/turn-in, dziewięć typów zdarzeń gameplayu, cztery teksty dialogowe, nagrody i podsumowanie pięcioetapowego przepływu First Hearth. Walidator wykrywa również cykle oraz niespójne połączenia `next/prerequisite`.

Wewnętrzny `applicationId` oraz identyfikatory starszego formatu zachowują dawną wartość wyłącznie dla kompatybilności zapisów. Widoczna nazwa produktu to CubeForge.
