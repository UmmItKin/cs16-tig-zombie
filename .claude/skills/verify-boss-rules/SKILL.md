---
name: verify-boss-rules
description: Check what Nemesis (N-1, N-2), the G-Monster (G-1, G-2, G-3), their grenade, rocket and poison may do to a human, in every order of events. Use before finishing any change to zp50_zombie_stages, zp50_poison, zp50_gvirus_monster or zp50_nemesis_moves, to armor, infection, the last human or the end of a round, to the plugin load order, or when adding a plugin that hooks damage.
---

# Verify the boss rules

**The promise.** A boss hurts a human only in the way its stage allows, and only while a round is running.

**The harm.** When it breaks, a human dies or turns although their AP should have saved them, or nobody can be infected for the rest of the round.

One claw hit runs through four plugins in load order, and each may change HP, AP or the infection switch. Tests rarely hit the bad mix of stage, AP, last human and round end. So there are two checks:

| | What it covers | Time |
|---|---|---|
| `scripts/check` | A TLA+ model of the plugins, every order of events. It does not read the Pawn code. | 10 s |
| `scripts/replay` | The real plugins on private servers, random hits. Needs Docker. | about 1.5 min |

Run both from the repo root:

```sh
.claude/skills/verify-boss-rules/scripts/check
.claude/skills/verify-boss-rules/scripts/replay
```

Exit 0 means everything is as this file says, including the known findings below. Exit 2 from `check` means the model passes, but covered code changed since the sync commit, so the pass says nothing about your change yet. `check` needs Java and TLC 1.7.4, and prints where to get TLC when it is missing. `replay` uses `verify-tig-zombie` and never touches the owner's server.

## Does my change touch this?

Sync commit: `4a9b22e`

At that commit the model described the code. `check` prints a `READ` line for every covered file that changed since, also uncommitted. It fails when the load order differs or a TIG plugin with an unknown damage hook appears.

| Covered code | In the model |
|---|---|
| `zp50_zombie_stages.sma`: `fw_TakeDamage_Pre`, `pierce`, `fw_TakeDamage_Post`, `set_stage` | `StagesPre`, `Pierce`, `StagesPost`, `Evolve` |
| `zp50_poison.sma`: both damage hooks, `zp_fw_core_infect_pre`, `poison`, `poison_tick`, `cure_poison` | `PoisonPre`, `PoisonPost`, `Infect`, `PoisonTick` |
| `zp50_gvirus_monster.sma`: `explode`, `blast`, `native_make` | `GrenadeExplodes`, `BossAppears` |
| `zp50_nemesis_moves.sma`: `fire_rocket`, `rocket_touch` | `Hit` with `"RPG"` |
| `zp50_item_armor.sma`, `zp50_leader_weapons.sma` | `Shop`, `NewRound` |
| `zp50_gamemode_gmonster.sma`, `zp50_gamemode_ng.sma`, `zp50_admin_menu.sma` (`make_gmonster`) | `ModeStarts`, `BossAppears` |
| stock `zp50_human_armor`, `zp50_gamemodes`, `zp50_core` in `vendor/zp_plugin_50_patched.zip` | `ArmorPre`, `GamemodesPre`, `RoundEnds`, `Turn`, `Die` |
| `configs/plugins-zp50_ammopacks.ini` | `LoadOrder` |

## The rules

| Rule | In plain words | Written in |
|---|---|---|
| `N1Rule` | N-1 takes HP only, whatever the AP. It never infects or poisons, and has no deadly strike. | `TODO.md` N-1, line on 中毒 |
| `N2Rule` | N-2 takes as much AP as HP. It never infects or poisons. | `TODO.md` N-2 |
| `G1Rule` | AP protects against G-1, the deadly strike included, and is used up by it. | `TODO.md` G-1 |
| `G2Rule` | G-2 takes AP only. Without AP the human turns at once, except the last human. | `TODO.md` G-2, `zp50_zombie_stages.sma` |
| `G3Rule` | G-3 takes HP only, and its claw kills instead of turning. | `TODO.md` G-3 |
| `ZombieRule` | AP protects against a normal zombie. | `zp50_poison.sma` header |
| `NoClawOutsideRound` | No claw works before the zombies appear or after the round. | `zp50_gamemodes.sma`, `fw_TraceAttack` |
| `SwitchRestored` | After a hit, infection is on or off as the mode set it. | `pierce` comment |
| `NothingLeftOver` | No hit leaves anything behind for the next one. | `g_pierced`, `g_claw_victim` |

## Known findings

The code breaks these today. They are in `model/Findings.cfg`. `check` prints `still breaks`, `replay` prints `seen`.

| Rule | What happens |
|---|---|
| `NoGrenadeAfterRound` | The G-Monster throws its grenade and dies. The humans win. The grenade explodes, and a human without AP turns into a zombie. `infection_explode` in `zp50_item_infection_bomb.sma` removes its bomb in this case, `explode` in `zp50_gvirus_monster.sma` does not. |
| `NoPoisonDeathAfterRound` | A human has the deadly poison. The round is won. The next tick below 30 HP still kills them (`poison_tick`). |
| `NoRocketAfterRound` | Time runs out while N-1 lives. Its rocket still takes AP, because `zp50_human_armor` does not ask for a running mode. HP is safe. |
| `G3PoisonNeverTurns` | Only in Multiple Infection, with a G-Monster made by an admin: G-3 claws a human without AP, the claw poisons, and the poison turns the human. Two written rules disagree here, G-3 only kills, poison turns at 0 HP. |

`GONE` from `replay` tells you one was fixed. Then: change the model the same way, move the rule from `Findings.cfg` to `BossRules.cfg`, add a break for it to `BREAKS` in `scripts/check`, and turn its `finding(...)` in `scripts/replay` into a check that fails when it is seen.

## When you changed covered code

1. Run `check`. Read `git diff` of every file it names, next to the operator in the table above.
2. If a step, condition or order changed, change `model/BossRules.tla` from the code, before you look at any result. One hook stays one step.
3. Run `check` again, then `replay`. `check` alone proves nothing about code the model does not describe yet.
4. If you added a check to the code, add its removal to `BREAKS`, so the rule is seen failing.
5. Run `check` with your change committed, then set the sync commit above to that commit. Do this only when you read every diff and the model describes it.

Change a rule only when the owner changed the promise. Update the plain words and the source in the table too.

## Reading a failure

- **`check`: a rule is broken.** The output ends with the counterexample. For a shorter report run `/statechart` on `model/BossRules.tla` with the config that holds the rule. Then follow the path in the Pawn code, one step at a time. If the code cannot do a step, the model is wrong: fix the model. The first draft had this: it let a claw reach `Ham_TakeDamage` outside a round, but `fw_TraceAttack` blocks it earlier. If the code can do every step, it is a bug: tell the owner, and do not weaken the rule.
- **`check`: a rule does not notice a break.** The model lost its teeth there. Find out why before you trust its pass.
- **`replay`: FAIL with hits.** Each line is one real hit, `before>after`. `end` is how the human ended, `allow` the infection switch, `others` the other humans alive. The real code breaks the rule, whatever the model says. If `check` passes at the same time, the model is out of date.
- **`replay`: FAIL without hits.** The scene could not be set, for example no grenade flew. Nothing was proven. Run that part again: `scripts/replay infection`, `nemesis` or `gmonster`. One case is good news: if N-1 may no longer fire outside a round, `br_rocket: nothing was thrown` is what the fix looks like.
- **`GONE`.** The grenade, rocket or poison was there, but the known finding did not happen. It was probably fixed.

## Limits

- The model has one human, one other human, at most one boss of each kind, HP and AP from 0 to 4, damage 1 or 2. It checks every state of that, not the real numbers. `replay` uses real numbers, but only samples.
- AP is a whole number. In the game a fraction can be left, and `pierce` drops it.
- The 120 hits per claw in `replay` go in through `Ham_TakeDamage`, so aiming, reach and `Ham_TraceAttack` are not in it. Spawn protection is off.
- `replay` ends the round of the rocket test with `sv_restart`, not by waiting for the clock. Both run `logevent_round_end`.
- Not covered: boss HP, when a boss evolves, the safe seconds, berserk, frost, fire, Morpheus, Combiner, Boomber, the normal infection bomb, Survivor, the antidote, rockets already flying when N-1 dies, and anything on the screen.

Stopped test containers stay. Removing them is the owner's call: `docker container prune --filter label=tig-verify`.
