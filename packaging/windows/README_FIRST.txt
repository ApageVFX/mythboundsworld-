MYTHBOUNDS TESTER 0.39
======================

The easiest start:
1. Extract the whole ZIP. Do not run the game from inside the archive.
2. Run START_MYTHBOUNDS.cmd or double-click Mythbounds.exe to open the Main Menu.
3. Choose NEW JOURNEY for solo play or CO-OP for Host / Join by IP.
4. Both players must use this exact same package.

LAN: guest enters the host's IPv4 address from ipconfig, usually 192.168.x.x.
Hamachi/VPN: both players join the same virtual network and the guest enters
the host's virtual IPv4 (Hamachi addresses are commonly 25.x.x.x). Do not use
127.0.0.1: localhost only reaches another copy on the same computer.
Internet: guest enters the host's public IPv4 address. The host may need to:
- allow Godot/Mythbounds in Windows Firewall;
- forward UDP port 7777 in the router to the host PC.

This is an early two-player preview of the networking layer. Movement, rotation, names and presence are
synchronized. The host owns interactions and saves. Shared quests, enemies,
loot, combat and inventory are intentionally not enabled for the guest yet.

Controls: WASD move, mouse camera, Space jump, Shift sprint, MMB dodge/roll,
Ctrl + movement toward a wall climb, E interact, I equipment, P adventure menu.
Warrior: LMB builds Rage on a confirmed hit, hold/release RMB for a 25-100
Rage Weapon Finisher, and keys 1-4 use the four active Weapon Master abilities.
Shaman: LMB builds Spirit on a confirmed hit, hold/release RMB for a 25-100
Spirit Totemic Burst, and keys 1-4 use the four assigned specialization abilities.

If the connection fails, first test both copies on the same Wi-Fi/LAN.
Full Polish instructions are in Documentation/README_WYSYLKA_I_POLACZENIE.md.
