# AI Bridge — Codex + Claude Code

AI Bridge to prosty, bezpieczny most plikowy dla pracy Codexa i Claude Code nad Mythbounds/CubeForge.

Nie próbuje robić “magicznego merge’a” między agentami. Zamiast tego tworzy wspólną kolejkę zadań, prompty, outboxy, lock i raporty. Dzięki temu agenci mogą się wymieniać zadaniami bez kopiowania całych katalogów i bez nadpisywania cudzych zmian.

## Najważniejsza zasada

Źródłem prawdy nadal jest Git w:

`C:\Users\Lenovo\Desktop\CubeForge\03_Source_Code\CubeForge`

Każdy agent przed zmianą czyta `AI_COLLABORATION.md` i sprawdza `git status`.

## Folder runtime

Skrypt tworzy folder:

`work-ai-bridge/`

Ten folder jest ignorowany przez Git. Trafiają tam:

- `tasks/pending` — zadania do wzięcia;
- `tasks/in_progress` — zadania zabrane przez bridge;
- `tasks/done` — zadania zakończone;
- `prompts/claude` — gotowe prompty dla Claude Code;
- `outbox/claude` — odpowiedzi Claude’a;
- `outbox/codex` — notatki Codexa;
- `logs` — raporty przebiegów;
- `locks` — blokada przed dwoma równoległymi przebiegami.

## Szybki start

W PowerShellu w katalogu repo:

```powershell
.\scripts\ai_bridge.ps1 -Mode Init
.\scripts\ai_bridge.ps1 -Mode Status
```

Dodanie zadania:

```powershell
.\scripts\ai_bridge.ps1 -Mode AddTask -Title "Zaprojektuj nowy ekran Asset Studio" -Body "Przejrzyj screeny i zaproponuj układ UI bez zmiany danych gry."
```

Przygotowanie prompta dla Claude’a bez automatycznego uruchamiania:

```powershell
.\scripts\ai_bridge.ps1 -Mode RunOnce
```

Prompt pojawi się w:

`work-ai-bridge/prompts/claude/`

Jeśli Claude Code jest zainstalowany i działa jako `claude`, można odpalić automatyczny przebieg:

```powershell
.\scripts\ai_bridge.ps1 -Mode RunOnce -RunClaude
```

Albo watcher co 15 minut:

```powershell
.\scripts\ai_bridge.ps1 -Mode Watch -RunClaude -IntervalMinutes 15
```

Jeśli komenda Claude’a ma inną nazwę/ścieżkę:

```powershell
.\scripts\ai_bridge.ps1 -Mode RunOnce -RunClaude -ClaudeCommand "C:\ścieżka\do\claude.exe"
```

## Jak współpracują agenci

1. Codex albo człowiek dodaje task przez `AddTask`.
2. `RunOnce` generuje prompt dla Claude’a, zawierający stan Git i zasady repo.
3. Claude Code może odpisać raportem albo wykonać zmianę i commit.
4. Codex czyta outbox/prompt/commit i tworzy kolejne zadanie albo robi review.
5. Jeśli repo jest brudne, bridge zatrzymuje się, żeby nie mieszać prac.

## Bezpieczeństwo

Bridge domyślnie nie uruchamia Claude’a. Bez `-RunClaude` tylko przygotowuje prompt.

Bridge nie robi automatycznego `git reset`, nie kopiuje całych drzew plików i nie commituje cudzych zmian. Jeśli wykryje brudne repo, przerywa przebieg, chyba że jawnie użyjesz `-AllowDirty`.

## Źródła

Claude Code wspiera tryb headless przez `claude -p` / `claude --print`, opisany w oficjalnych dokumentach Anthropic: https://code.claude.com/docs/en/headless
