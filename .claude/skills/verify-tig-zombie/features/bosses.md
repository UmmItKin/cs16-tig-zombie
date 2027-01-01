# Bosses

One player becomes Nemesis or the G-Monster, or one of each in NG, and the humans fight them. A hurt boss moves to its next stage with full HP.

## Sub-features

- `boss-nemesis` starts a round with one Nemesis at stage 1.
- `boss-g` starts a round with one G-Virus Monster at stage 1.
- `boss-ng` starts a round with one of each.
- `boss-n2` turns N-1 into N-2 when its HP falls below 1000, or below half of a smaller maximum.
- `boss-g23` does the same for G-1, G-2 and G-3. A deadly hit on G-1 or G-2 also moves it on. Only G-3 dies.

## How to get to it (user POV)

- Play until the server picks the mode.
- An admin starts it from `/adminmenu`, 5, or with `zp_start_game_mode <number>` in the console.

## Driving it with tig

Preconditions: a run started with `$T up --play --map zm_comp_mp5`, where the bots meet the boss within seconds. Then set the scene:

```sh
$T rcon zp_gamemode_delay 300
$T rcon yb_camping_allowed 0
$T rcon sv_restart 1
sleep 3    # until then the old round still answers
$T wait 'mode=none'
```

- **Start.** Run `$T rcon zp_start_game_mode 1` (2 for G, 3 for NG), then `$T wait 'stage=1'`. Exactly one player has `class=Nemesis stage=1`, or `class=G-Virus Monster stage=1`, or in NG one of each.
- **Stage N-2.** Before `sv_restart 1` also run `$T rcon zp_nemesis_health 400`. Start mode 1 and run `$T wait 'class=Nemesis stage=2' --timeout 60`. The same player number is now stage 2 with 1000 HP.
- **Stages G-2 and G-3.** Before `sv_restart 1` also run `$T rcon zp_zombie_defense 3`, so bullets hurt zombies 4 times as much as the normal 0.75. Start mode 2 and run `$T rcon tt_state` every 4 s for a minute. The HP falls, jumps back to full with `stage=2`, falls again and jumps with `stage=3`. Then the boss dies and the round ends. Say in the report that the damage was raised.
- **Timeline.** Run `$T events`. `mode start`, then the stages in order for the same number.

## Gotchas

- With `zp_nemesis_health 1200` the change comes at 600 HP, not 1000. That is the rule for small bosses, not a bug.
- A new stage starts with the old maximum, or 1000 HP if that was less. A G-Monster can show a little more, it gains HP for every human it infects.
- `zp_start_game_mode` does nothing while a mode is running. Check `mode=none` first.
- How fast the bots find the boss is luck, and `zm_toxic_house` is bad for it: nobody shot at the boss for a minute in two of four rounds. That is not a failure, use `zm_comp_mp5` or `zm_brambor`. A boss that loses HP below the limit and stays at its stage is one.
- Fewer bots do not help. The G-Monster has 650 HP per player, but 3 players never met in 2 minutes.
- The siren, the glow and the seconds without damage after a change are not visible to the driver.
