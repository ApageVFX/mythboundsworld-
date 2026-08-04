# AI Bridge v2 — kolejka pracy dla Codex, Claude i Qwen

Bridge v2 jest prostym systemem kolejkowym. Jego celem nie jest rozmowa agentów
bez końca, tylko bezpieczne dzielenie projektu Mythbounds/CubeForge na małe
zadania, które można wykonać, przetestować i zreviewować.

## Najważniejsza zasada

Repozytorium `03_Source_Code/CubeForge` jest jedynym źródłem prawdy.
Runtime bridge’a jest w `work-ai-bridge/v2` i jest ignorowany przez Git.
Nie commituj promptów, logów ani lokalnych konfiguracji.

## Model pracy

1. Człowiek albo Codex dodaje task.
2. Bridge buduje mały context pack zamiast wysyłać cały projekt.
3. Agent bierze jeden task.
4. Agent zwraca patch/branch/raport.
5. Codex robi review, testy i dopiero wtedy scala zmiany.

To ogranicza tokeny i zmniejsza ryzyko konfliktów.

## Start

```powershell
.\scripts\ai_bridge_v2.ps1 -Mode Init
.\scripts\ai_bridge_v2.ps1 -Mode Doctor
.\scripts\ai_bridge_v2.ps1 -Mode Status
```

## Dodanie taska

```powershell
.\scripts\ai_bridge_v2.ps1 -Mode AddTask `
  -Title "Popraw lewy panel CubeForge" `
  -Body "Zaproponuj i wdroż czytelniejszą nawigację, bez ruszania danych gry."
```

## Wspólna lista sesji AI

Trwały plan pracy jest w `docs/AI_SPRINT_BOARD.md`. Każda sesja Codex/Claude/Qwen
ma aktualizować tę tablicę i dopisać krótki wpis do `Session log`.

Podgląd boarda:

```powershell
.\scripts\ai_bridge_v2.ps1 -Mode Board
```

Utworzenie runtime taska z boarda:

```powershell
.\scripts\ai_bridge_v2.ps1 -Mode QueueFromBoard -TaskId S-003
```

To nie zmienia automatycznie statusu w boardzie. Agent, który faktycznie bierze
pracę, ma zmienić status na `In Progress`, a po pracy na `Done`,
`Needs Review` albo `Blocked`.

## Matrix Dashboard

Lokalny panel statusu uruchamia:

```cmd
AI_BRIDGE_MATRIX_DASHBOARD.cmd
```

albo z repo:

```powershell
.\tools\ai-bridge-dashboard\server.py
```

Panel działa pod `http://127.0.0.1:8787/` i pokazuje:

- status Git, locki i ostatnie commity;
- liczby tasków pending/running/blocked/done;
- `AI_SPRINT_BOARD.md`;
- kolejki bridge’a;
- ostatnie outboxy/logi;
- screeny do design review CubeForge;
- formularz dodawania prompta/taska dla Claude, Qwen, Codex albo Claude+Qwen.
- przyciski sterujące: wygeneruj prompt, uruchom agenta raz, sesja 2h,
  nocny Qwen, odblokowanie tasków po tokenach, token status, ręczne zamknięcie
  taska jako Done.
- zakładkę `ROZMOWA`, która zapisuje lokalny chat do
  `work-ai-bridge/v2/matrix_chat.jsonl` i tworzy taski dla Codexa, Claude albo
  Qwena według prostych reguł routingu;
- checkbox `automatycznie przekaz dalej po wyslaniu`; gdy jest włączony,
  dashboard po wysłaniu wiadomości sam uruchamia dispatch dla Claude/Qwen i
  zapisuje PID/log w terminalu;
- zakładkę `ZWERYFIKOWANE`, która pokazuje taski `Done`/`Needs Review` z boarda
  oraz zamknięte taski runtime.

Zwykły HTML nie może bezpiecznie zapisywać plików w repo, dlatego dashboard ma
lokalny serwer API w Pythonie. Dane nie wychodzą poza `127.0.0.1`.

Długie procesy są uruchamiane w tle. Ich PID i log pojawiają się w panelu
`procesy workerów`. Przycisk `STOP` próbuje zatrzymać proces i jego dzieci.

Podział pracy w dashboardzie:

- **Codex** — pliki systemowe, instalacje, Git, buildy, implementacja, testy,
  integracja i review.
- **Claude** — design, UI/UX, layouty, copy, dokumenty i propozycje zmian.
- **Qwen** — nocne długie przebiegi, masowe dane, placeholdery i batch content.

To nie zastępuje realnej sesji Codexa/Claude/Qwena. Dashboard zapisuje rozmowę i
taski; odpowiedź pojawia się, gdy dany agent/worker sprawdzi kolejkę albo gdy
Codex wróci do tej rozmowy i odczyta task.

Jeśli log mówi `enabled=False`, oznacza to, że prompt został przygotowany, ale
worker nie jest jeszcze podłączony. Trzeba włączyć agenta w
`work-ai-bridge/v2/config.local.json` i upewnić się, że komenda/endpoint działa.

## Przygotowanie prompta bez uruchamiania agenta

```powershell
.\scripts\ai_bridge_v2.ps1 -Mode RunOnce
```

To tworzy plik w `work-ai-bridge/v2/prompts`.

## Sesja czasowa, np. 2 godziny pracy

Jeśli chcesz powiedzieć „pracuj przez 2h”, użyj:

```powershell
.\scripts\ai_bridge_v2.ps1 -Mode TimedSession -DurationMinutes 120 -RunAgent -IntervalMinutes 15
```

Domyślnie sesja tylko pracuje i zapisuje raport. Jeśli ma na końcu zrobić commit
i push, trzeba dopisać to jawnie:

```powershell
.\scripts\ai_bridge_v2.ps1 -Mode TimedSession `
  -DurationMinutes 120 `
  -RunAgent `
  -CommitOnFinish `
  -PushOnFinish `
  -CommitMessage "Nocna sesja AI Bridge v2"
```

To jest świadomie opt-in. Jeśli istnieje `.git/index.lock`, commit/push zostanie
pominięty i informacja trafi do raportu sesji w `work-ai-bridge/v2/logs`.

## Uruchamianie Claude

W `work-ai-bridge/v2/config.local.json` ustaw:

```json
{
  "agents": {
    "claude": {
      "enabled": true,
      "mode": "command",
      "command": "claude",
      "args": ["-p"]
    }
  }
}
```

Potem:

```powershell
.\scripts\ai_bridge_v2.ps1 -Mode RunOnce -Agent claude -RunAgent
```

Jeśli `claude` nie jest w PATH, wpisz pełną ścieżkę do komendy.

## Qwen na NVIDIA/DGX Spark w nocy

Bridge v2 wspiera agenta `qwen` przez endpoint kompatybilny z OpenAI API, np.
vLLM/Ollama/proxy wystawiony po VPN/Tailscale.

Przykład lokalnego configu:

```json
{
  "night_window": {
    "enabled": true,
    "start": "00:00",
    "end": "06:00",
    "agent": "qwen"
  },
  "agents": {
    "qwen": {
      "enabled": true,
      "mode": "openai_compatible",
      "endpoint": "http://spark-host:8000/v1/chat/completions",
      "model": "qwen3-coder",
      "api_key_env": "",
      "temperature": 0.2
    }
  }
}
```

Nocny worker:

```powershell
.\scripts\ai_bridge_v2.ps1 -Mode NightWatch -RunAgent -IntervalMinutes 15
```

Poza oknem nocnym worker czeka. W oknie 00:00–06:00 wybiera Qwena.

Wersja czasowa na noc, np. dokładnie 6 godzin:

```powershell
.\scripts\ai_bridge_v2.ps1 -Mode TimedSession `
  -Agent qwen `
  -DurationMinutes 360 `
  -RunAgent `
  -CommitOnFinish `
  -PushOnFinish `
  -CommitMessage "Nocna praca Qwen nad Mythbounds"
```

## Limity tokenów i automatyczne wznowienie

Jeśli agent zwróci tekst wyglądający jak limit tokenów/rate limit/quota, bridge:

1. przenosi task do `tasks/blocked`;
2. zapisuje `resume_after`;
3. dodaje domyślnie 15 minut bufora po czasie resetu;
4. przy następnym `Watch`/`NightWatch` automatycznie przenosi task z powrotem do pending.

Obsługiwane są m.in. komunikaty z:

- `usage limit`;
- `rate limit`;
- `quota`;
- `429`;
- `retry after 3600 seconds`;
- `try again at 04:00`;
- datami ISO, np. `2026-07-29T04:00:00`.

Sprawdzenie:

```powershell
.\scripts\ai_bridge_v2.ps1 -Mode TokenStatus
.\scripts\ai_bridge_v2.ps1 -Mode UnblockDue
.\scripts\ai_bridge_v2.ps1 -Mode DetectTokens -Message "usage limit reached, try again at 04:00"
```

## Jak oszczędzać tokeny

- Task powinien dotyczyć jednego obszaru.
- Nie wysyłaj całego `cubeforge_game_data.json`; to duży plik danych.
- Zamiast „kontynuuj projekt”, pisz: „zrób panel X”, „napraw bug Y”,
  „dodaj test Z”.
- `max_prompt_chars` w configu ogranicza wielkość context packa.
- Agent zewnętrzny nie powinien commitować do `main`. Najlepiej branch albo patch.

## Bezpieczeństwo

Bridge v2 zatrzymuje się na brudnym repo, jeśli `stop_on_dirty_repo=true`.
Można użyć `-AllowDirty`, ale tylko świadomie, np. kiedy Codex właśnie rozwija
bridge’a i nie chce jeszcze commitować.
