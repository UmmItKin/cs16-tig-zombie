# Round start

Everybody starts as a Classic Human with a pistol and grenades. Long guns from the last round are gone. Everybody can move at once and cannot hurt anybody. After a 10 second countdown the zombies appear, four humans become leaders, half of the others Supporters with an M4A1, and the Classic Humans can choose a long gun.

## Sub-features

- `start-human` makes everybody a Classic Human who can only buy a pistol.
- `start-count` starts a mode by itself after 10 seconds.
- `start-leaders` draws one Leon, Claire, Ada and 免疫者 Leader among the humans.
- `start-guns` lets Classic Humans choose a long gun. Leaders get an AK-47 and Supporters an M4A1, without a menu.

## How to get to it (user POV)

- Be on the server when a round starts.

## Driving it with tig

Preconditions: at least 6 players, `zp_gamemode_delay` is 10 (`$T rcon zp_gamemode_delay`).

- **New round.** Run `$T rcon sv_restart 1`, wait 3 s, then `$T wait 'mode=none'`. Every living player shows `zombie=0 class=Classic Human`, and `long=-`.
- **Zombies appear.** Run `$T wait 'mode=(?!none)' --timeout 20`. A mode is named and at least one player shows `zombie=1`.
- **Leaders.** In the same output `RPD Leon Kennedy`, `Claire Redfield`, `Ada Wong` and `免疫者 Leader` each appear exactly once.
- **Long guns.** Run `$T rcon tt_state` 3 s later. Every living human has a `long` gun, the four leaders `long=weapon_ak47`, every Supporter `long=weapon_m4a1`.
- **Timing.** Run `$T events`. `mode start` comes about 11 s after the `mode end` that `sv_restart 1` caused.

## Gotchas

- **Right after a round.** `mode=none` starts when the round is won, about 5 s before the next one. Survivors still hold their long guns in that time. `long=-` for everybody is expected once the countdown runs, also after a round that ended by itself. `$T rcon yb kill_t` ends one (set `zp_deathmatch 0` first).
- `zm_handsome_wing_v2` has 15 AK-47s on the floor. Use it with `--play` to check that nobody takes one during the countdown.
- The mode is random. In an infection round several players are zombies at once.
- A leader who dies or is infected is not replaced, so look right after the mode starts.
- The countdown numbers on the screen are not visible to the driver.
- Bots pick a gun by themselves, so they never show the menu a real player gets. To see it, build a test image with `is_user_bot(id)` replaced by `false` in `zp50_buy_menus.sma`, then compare the ids `tt_menu` prints. A player who skipped the long guns must get the pistol menu again in the next countdown.
