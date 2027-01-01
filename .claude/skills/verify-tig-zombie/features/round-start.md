# Round start

Everybody starts as a Classic Human with a pistol and grenades. Survivors also keep the long gun from the last round. Everybody can move at once and cannot hurt anybody. After a 10 second countdown the zombies appear, four humans become leaders, and long guns can be bought.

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

- **Survivors keep their long guns, on purpose.** The guns were given to them, so after a round that ends by itself Classic Humans may show `long=weapon_ak47` while `mode=none`. This is not a bug. `long=-` for everybody is only expected after `sv_restart`.
- The mode is random. In an infection round several players are zombies at once.
- A leader who dies or is infected is not replaced, so look right after the mode starts.
- The countdown numbers on the screen are not visible to the driver.
- Bots pick a gun by themselves, so they never show the menu a real player gets. To see it, build a test image with `is_user_bot(id)` replaced by `false` in `zp50_buy_menus.sma`, then compare the ids `tt_menu` prints. A player who skipped the long guns must get the pistol menu again in the next countdown.
