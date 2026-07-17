# Godot MCP w CubeForge

CubeForge używa lokalnej kopii projektu `Coding-Solo/godot-mcp` jako pomocniczego serwera automatyzacji. MCP nie jest silnikiem voxelowym i nie trafia do buildu gry. Pozwala agentowi uruchamiać edytor i projekt, czytać logi, analizować projekt oraz wykonywać proste operacje na scenach.

## Instalacja

- źródło: `https://github.com/Coding-Solo/godot-mcp`;
- przypięty commit: `1209744fad78f3998f98c7394fd0f6ef50da5281`;
- lokalizacja: `C:\Users\Lenovo\Desktop\CubeForge\Tools\godot-mcp`;
- Godot: `C:\Users\Lenovo\Desktop\CubeForge\01_NARZEDZIA\Godot\Godot_v4.7-stable_win64.exe`;
- runtime: przypięty lokalny Node Codexa, bez `npx` pobierającego paczkę przy każdym starcie.

Konfiguracja znajduje się w `C:\Users\Lenovo\.codex\config.toml` pod nazwą `mcp_servers.godot`. Tryb zatwierdzania `writes` zachowuje pytanie o narzędzia modyfikujące projekt. Serwer nie jest oznaczony jako wymagany, więc jego awaria nie blokuje uruchomienia Codexa.

## Weryfikacja

Test protokołu MCP `2024-11-05` wykrył 14 narzędzi i wersję Godota `4.7.stable.official.5b4e0cb0f`. Po zmianie konfiguracji trzeba zrestartować aplikację Codex; dopiero nowa sesja załaduje narzędzia do listy dostępnej agentowi.

Polecenie diagnostyczne:

```powershell
& 'C:\Users\Lenovo\AppData\Local\OpenAI\Codex\bin\3135b80b111fd431\codex.exe' mcp list
```

## Zasady użycia

- operacje zapisujące wykonuj tylko we wskazanym projekcie CubeForge;
- nie włączaj automatycznych zgód dla wszystkich narzędzi;
- traktuj MCP jako automatyzację i diagnostykę, nie zależność runtime gry;
- kod i sceny nadal muszą przechodzić testy headless uruchamiane bez MCP;
- aktualizację serwera wykonuj świadomie po audycie zmian i ponownym przypięciu commita.

## Ocena dodatków voxelowych

Voxel Tools oferuje pełny strumieniowany teren, jaskinie i edycję świata, ale jest cięższą zależnością C++/GDExtension. Dla obecnego płaskiego, kolorowego świata oraz Intel UHD 620 prostszy system chunków, FastNoiseLite i MultiMesh dają mniejsze ryzyko. Decyzję można zmienić po profilu prawdziwego terenu z jaskiniami.
