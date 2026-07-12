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

Wewnętrzny `applicationId` oraz identyfikatory starszego formatu zachowują dawną wartość wyłącznie dla kompatybilności zapisów. Widoczna nazwa produktu to CubeForge.
