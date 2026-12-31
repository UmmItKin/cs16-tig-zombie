# Round start

Everybody starts as a Classic Human with a pistol and can move at once. After a 10 second countdown the zombies appear, four humans become leaders, and long guns open up.

## Sub-features

- `start-human` makes everybody a Classic Human without long guns.
- `start-count` starts a mode by itself after 10 seconds.
- `start-leaders` draws one Leon, Claire, Ada and 免疫者 Leader among the humans.
- `start-guns` lets the remaining humans carry long guns.

## How to get to it (user POV)

- Be on the server when a round starts.

## Driving it with tig

Preconditions: at least 6 players, `zp_gamemode_delay` is 10 (`$T rcon zp_gamemode_delay`).

- **New round.** Run `$T rcon sv_restart 1`, then `$T wait 'mode=none'`. Every living player shows `zombie=0 class=Classic Human`, and no weapon is a rifle, SMG or shotgun.
- **Zombies appear.** Run `$T wait 'mode=(?!none)' --timeout 20`. A mode is named and at least one player shows `zombie=1`.
- **Leaders.** In the same output `RPD Leon Kennedy`, `Claire Redfield`, `Ada Wong` and `免疫者 Leader` each appear exactly once.
- **Long guns.** Run `$T rcon tt_state` 3 s later. Most humans hold a weapon such as `weapon_ak47` or `weapon_p90`.
- **Timing.** Run `$T events`. The `mode start` line is about 10 s after the round began.

## Gotchas

- The mode is random. In an infection round several players are zombies at once.
- A leader who dies or is infected is not replaced, so look right after the mode starts.
- The countdown numbers on the screen are not visible to the driver.
- `mode=none` can still match the old round in the second after `sv_restart 1`. Wait 3 s if the state shows leaders.
