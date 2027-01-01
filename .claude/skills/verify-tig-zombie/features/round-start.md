# Round start

Everybody starts as a Classic Human with a pistol and grenades, can move at once and cannot hurt anybody. After a 10 second countdown the zombies appear, four humans become leaders, and long guns can be bought.

## Sub-features

- `start-human` makes everybody a Classic Human who can only buy a pistol.
- `start-count` starts a mode by itself after 10 seconds.
- `start-leaders` draws one Leon, Claire, Ada and 免疫者 Leader among the humans.
- `start-guns` lets the remaining humans buy long guns. Leaders get an AK-47.

## How to get to it (user POV)

- Be on the server when a round starts.

## Driving it with tig

Preconditions: at least 6 players, `zp_gamemode_delay` is 10 (`$T rcon zp_gamemode_delay`).

- **New round.** Run `$T rcon sv_restart 1`, wait 3 s, then `$T wait 'mode=none'`. Every living player shows `zombie=0 class=Classic Human`, and `long=-`.
- **Zombies appear.** Run `$T wait 'mode=(?!none)' --timeout 20`. A mode is named and at least one player shows `zombie=1`.
- **Leaders.** In the same output `RPD Leon Kennedy`, `Claire Redfield`, `Ada Wong` and `免疫者 Leader` each appear exactly once.
- **Long guns.** Run `$T rcon tt_state` 3 s later. Every living human has a `long` gun, the four leaders `long=weapon_ak47`.
- **Timing.** Run `$T events`. `mode start` comes about 11 s after the `mode end` that `sv_restart 1` caused.

## Gotchas

- **Known gap in the game, seen live 2027-01-01.** After a round that ends by itself, the survivors keep their long guns into the next countdown. Only `sv_restart` takes them away. To see it, set `mp_roundtime 1`, run `$T wait 'mode=none' --timeout 75`, wait 7 s and run `$T rcon tt_state`: Classic Humans show `long=weapon_ak47` while `mode=none`. Do not count this as proof of `start-human`, and remove this note once it is fixed.
- The mode is random. In an infection round several players are zombies at once.
- A leader who dies or is infected is not replaced, so look right after the mode starts.
- The countdown numbers on the screen are not visible to the driver.
