# Bosses

One player becomes Nemesis or the G-Monster, or one of each in NG, and the humans fight them. A hurt boss moves to its next stage with full HP.

## Sub-features

- `boss-nemesis` starts a round with one Nemesis at stage 1.
- `boss-g` starts a round with one G-Virus Monster at stage 1.
- `boss-ng` starts a round with one of each.
- `boss-n2` turns N-1 into N-2 when its HP falls below 1000, or below half of a smaller maximum.
- `boss-g23` does the same for G-1, G-2 and G-3.

## How to get to it (user POV)

- Play until the server picks the mode.
- An admin starts it from `/adminmenu`, 5, or with `zp_start_game_mode <number>` in the console.

## Driving it with tig

Preconditions: a run started with `$T up --play`, then the countdown stopped as in `SKILL.md`.

- **Start.** Run `$T rcon zp_start_game_mode 1` (2 for G, 3 for NG), then `$T wait 'stage=1'`. Exactly one player has `class=Nemesis stage=1`, or `class=G-Virus Monster stage=1`, or in NG one of each.
- **Stage N-2.** Before the round run `$T rcon yb_camping_allowed 0` and `$T rcon zp_nemesis_health 400`, then `$T rcon sv_restart 1` and start mode 1. The bots shoot it down. Run `$T wait 'class=Nemesis stage=2' --timeout 60`. The same player number is now stage 2 with more HP than its old maximum.
- **Timeline.** Run `$T events`. `mode start`, then `stage 1` and `stage 2` for the same number.

- **Stages G-2 and G-3. Not proven here yet.** There is no cvar for the health of the G-Monster, and it grows with the number of players. In 4 minutes 7 bots took it from about 5000 HP to 4354, so no stage change was seen. Try `$T wait 'class=G-Virus Monster stage=[23]' --timeout 300` in a mode 2 round, and report `boss-g23` as not verified if it times out.

## Gotchas

- With `zp_nemesis_health 1200` the change comes at 600 HP, not 1000. That is the rule for small bosses, not a bug.
- `zp_start_game_mode` does nothing while a mode is running. Check `mode=none` first.
- How fast the bots find the boss is luck. In two of four 60 to 75 s rounds nobody shot at it and it stayed at full HP. That is not a failure: start two runs at once and repeat. A boss that loses HP below the limit and stays at stage 1 is one.
- A stage 2 Nemesis with 1000 HP is one that had less than 1000 at the start.
