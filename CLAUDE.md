# Claude Code — zasady pracy w Mythbounds/CubeForge

Zanim zmienisz jakikolwiek plik, przeczytaj:

1. `AI_COLLABORATION.md`
2. `docs/HANDOFF_DLA_CLAUDE.md` — aktualny stan projektu i kolejny bezpieczny krok
3. `docs/HANDOFF_2026_07_20.md` — starszy kontekst historyczny
4. jeśli pracujesz przez bridge: `docs/AI_BRIDGE.md`

Najważniejsze zasady:

- Jedynym źródłem prawdy jest to repo: `C:\Users\Lenovo\Desktop\CubeForge\03_Source_Code\CubeForge`.
- Nie kopiuj całych drzew plików z innych katalogów.
- Przed zmianą wykonaj `git status --short` i `git log --oneline -5`.
- Jeśli repo jest brudne, nie nadpisuj pracy innej sesji.
- Rób małe commity po zamkniętej zmianie.
- `godot/game/scripts/game.gd` jest fasadą po refaktorze — nie wklejaj starej monolitycznej wersji.
- Dwie kopie `kostka_database.gd` muszą pozostać w parytecie.

Jeśli zadanie przyszło z bridge’a, odpisz krótko do `work-ai-bridge/outbox/claude/` albo upewnij się, że stdout z `claude -p` zawiera jasny raport: co zmieniono, jak testowano, jaki commit powstał i co wymaga decyzji człowieka/Codexa.
