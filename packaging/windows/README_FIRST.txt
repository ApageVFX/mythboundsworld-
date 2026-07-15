MYTHBOUNDS CO-OP ALPHA 0.36
============================

The easiest start:
1. Run START_MYTHBOUNDS.cmd.
2. Host chooses HOST CO-OP. Guest chooses JOIN BY IP.
3. Both players must use this exact same package.

LAN: guest enters the host's IPv4 address from ipconfig, usually 192.168.x.x.
Hamachi/VPN: both players join the same virtual network and the guest enters
the host's virtual IPv4 (Hamachi addresses are commonly 25.x.x.x). Do not use
127.0.0.1: localhost only reaches another copy on the same computer.
Internet: guest enters the host's public IPv4 address. The host may need to:
- allow Godot/Mythbounds in Windows Firewall;
- forward UDP port 7777 in the router to the host PC.

This is an early two-player preview. Movement, rotation, names and presence are
synchronized. The host owns interactions and saves. Shared quests, enemies,
loot, combat and inventory are intentionally not enabled for the guest yet.

If the connection fails, first test both copies on the same Wi-Fi/LAN.
Full Polish instructions are in Documentation/README_WYSYLKA_I_POLACZENIE.md.
