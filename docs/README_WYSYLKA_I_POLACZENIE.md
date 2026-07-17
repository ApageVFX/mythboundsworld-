# Jak wysłać Mythbounds i zagrać we dwoje

## Najpierw test w jednym domu / tej samej sieci Wi-Fi

1. Wyślij koledze cały plik `Mythbounds_Tester_0.38_Windows.zip`.
2. Oboje rozpakujcie ZIP do zwykłego folderu. Nie uruchamiajcie gry bezpośrednio z archiwum.
3. Po rozpakowaniu host otwiera `START_MYTHBOUNDS.cmd`, wybiera `CO-OP`, wpisuje nazwę i wybiera `HOST CO-OP`. `NEW JOURNEY` uruchamia tryb single player.
4. Host uruchamia `ipconfig` w Terminalu Windows i odczytuje `IPv4 Address` aktywnej karty, np. `192.168.1.25`.
5. Gość otwiera `START_MYTHBOUNDS.cmd`, wpisuje nazwę, adres hosta i wybiera `JOIN BY IP`.
6. Gdy Windows zapyta o zaporę, host zezwala grze w sieci prywatnej.

Można też użyć skrótów `HOST_COOP.cmd` i `JOIN_COOP.cmd`. Do testu dwóch kopii na jednym komputerze jako IP podaj `127.0.0.1`.

## Hamachi albo inny VPN — rekomendowany pierwszy test przez Internet

1. Oboje dołączcie do tej samej prywatnej sieci Hamachi/VPN.
2. Host uruchamia `HOST CO-OP`.
3. Gość wpisuje wirtualny IPv4 hosta widoczny w Hamachi, często zaczynający się od `25.`.
4. Jeżeli zapora pyta o dostęp, host zezwala aplikacji dla profilu sieci używanego przez VPN.

W tym wariancie zwykle nie trzeba przekierowywać portu na routerze, ponieważ obie osoby zachowują się jak w jednej sieci LAN. `127.0.0.1` i słowo `localhost` są poprawne tylko wtedy, gdy host i klient działają na tym samym komputerze — dziewczyna musi wpisać Twój adres Hamachi/VPN, nie localhost.

## Gra przez Internet

Gość wpisuje publiczny adres IPv4 hosta, a nie adres `192.168.x.x`. Router hosta może wymagać przekierowania portu:

- protokół: `UDP`;
- port zewnętrzny i wewnętrzny: `7777`;
- docelowy komputer: lokalny IPv4 hosta.

Panel każdego routera wygląda inaczej. Po skończeniu gry można wyłączyć regułę przekierowania. Nie udostępniaj publicznie adresu IP ani paczki z prywatnymi zapisami.

Jeżeli operator używa CGNAT, zwykłe przekierowanie portu może nie zadziałać. Najpierw potwierdźcie działanie w LAN. Późniejszym bezpiecznym ulepszeniem projektu będzie połączenie przez kod sesji/relay albo opcjonalną sieć prywatną; nie jest to częścią 0.36.

## Diagnostyka

- `Connection failed`: sprawdź literówkę w IP, tę samą wersję ZIP, zaporę i UDP 7777.
- `Different game version`: obie osoby muszą rozpakować ten sam ZIP.
- Postać drugiej osoby skacze: sprawdź opóźnienia Wi-Fi; snapshoty są interpolowane, ale 0.36 nie ma jeszcze predykcji.
- Brak wspólnych questów/walki: to znane ograniczenie tej wersji, nie błąd połączenia.
- Po rozłączeniu zamknij obie gry i uruchom najpierw hosta, potem gościa.

## Co wysłać w raporcie błędu

Napisz: host/guest, LAN/Internet, IP bez ostatniego oktetu (np. `192.168.1.xxx`), moment rozłączenia, komunikat z ekranu, FPS oraz czy druga postać była widoczna. Nie publikuj pełnego publicznego IP.
