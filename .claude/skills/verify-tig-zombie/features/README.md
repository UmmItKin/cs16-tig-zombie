# TIG Zombie verification map

The maintained source for checking what a player can do on the server. Read this first, then the file of the feature.

## Baseline preconditions

- `T=.claude/skills/verify-tig-zombie/scripts/tig`, run from the repo root.
- A run you started yourself with `$T up`, and `$T doctor` exits 0.
- Fresh run: `zm_toxic_house`, 10 bots (11 players with `--admin`), nobody has saved progress, 5 SP each. Bots spend SP on their own, so most show 3 or 4.
- Player numbers are the `#` in `tt_state`. They stay the same until a map change.

## Driving conventions

- Take a `tt_state` before and after every action and compare. Do not expect fixed numbers.
- A new run picks a random mode about 10 s after the first round starts. To choose the mode, or to stay in the human phase, use the three commands under "To control the mode yourself" in `SKILL.md`.
- Mode numbers for `zp_start_game_mode`: 0 Multiple Infection, 1 Nemesis, 2 G-Monster, 3 NG.
- Pick a player who is alive, and human where the feature is for humans.

## Proof and skip reporting

- Name the feature ID and the run in the report. The transcript has the rest.
- An empty `errors.log` is part of every proof. `SKILL.md` names the one line that may be there.
- A path you could not drive is reported as not verified, with the reason. Never count another path for it.

## Feature entry contract

An H1, one paragraph, then four H2s in this order: `Sub-features`, `How to get to it (user POV)`, `Driving it with tig`, `Gotchas`. Commands are literal. Only user paths and observable results, no implementation details.

## Features

- [Join and download](./join-and-download.md): server browser entry, custom file download.
- [Round start](./round-start.md): countdown, zombies appear, four leaders are drawn, long guns can be bought.
- [Shop and items](./shop-and-items.md): `/shop`, `/upgrade`, `/potion`, `/items`, `/armor`.
- [Bosses](./bosses.md): Nemesis, G-Monster and NG rounds, and their stages.
- [Admin menu and map change](./admin-and-maps.md): `/adminmenu`, `amx_map`, `rtv`.

Not mapped yet:

- Chat: `/skill`, `/unstuck`, `/vip`, `/buy` and `/guns`, `/zclass`.
- Zombies: class choice, Hunter leap (`Ctrl` + jump, bots leap when they crouch) and wall climb, Nemesis rockets (`E`, the first one is free) and berserk (`G`), G-Monster grenade, Morpheus, Combiner and Boomber, respawn after 3 s.
- Humans: night vision, grenades, poison, knife push, free guns for leaders, combo and herb rewards, levels, walking through your own side.
- Look and sound only, needs a real client: round banner, status HUD, chat tips, boss music, map lights, bullet lights, voices.
