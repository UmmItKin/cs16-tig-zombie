---
name: verify-tig-zombie
description: Launch, drive and check the TIG Zombie server (Counter-Strike 1.6, AMXX, Zombie Plague, Docker) in a private container. Use after changing a plugin, config, map, model, sound, the Dockerfile or the entrypoint, or when asked to prove that a game feature, menu, item, boss, map vote or the file download works on a real server.
---

# Verify TIG Zombie

The surface is a game server. Players touch it through chat commands (`/shop`), menus, the console, and by playing. There is also an nginx server for file downloads.

`scripts/tig` builds the checkout, starts a private server with 10 bots, and drives it over RCON. A small driver plugin, added only to the test image, lets you act as one of the bots. Run everything from the repo root:

```sh
T=.claude/skills/verify-tig-zombie/scripts/tig
```

Needs Docker, Python 3 and nothing else. Read [features/README.md](features/README.md) before driving, then the file of the feature you changed.

## Launch

```sh
$T up                      # 10 bots that stand still but do shoot
$T up --admin ttadmin      # plus one bot with full admin rights
$T up --play               # bots walk and fight
$T up --web                # plus the file download server
$T up --map zm_brambor     # another map
```

It is ready when it prints `ready in ...`: RCON answers, the driver answers, and 10 bots are alive. That takes about 10 s with a warm Docker cache. The first build on a machine downloads the game from Steam and takes minutes.

Each run starts with an empty save folder, has its own name `tig-verify-<run>`, and listens on a free port on 127.0.0.1. Runs do not share anything, so several can be up at once: put `TIG_RUN=<run>` in front of a command to pick one. Without it, the newest run is used. Two or three at a time is plenty.

**Never drive, restart or stop `tig-cs16` and `tig-fastdl`.** Those are the owner's live server. `tig` cannot reach them, and you should not use `docker compose` for verification either: it rebuilds and restarts them.

## Doctor

```sh
$T doctor
```

Read-only. Exit 0 means the container belongs to this run, it was built from the files as they are now, RCON and the driver answer, every plugin loaded, and AMXX has no error log. Run it after `up` and whenever something looks off. If it says the files changed, run `$T down` and `$T up`.

## Drive

| Command | What it does |
|---|---|
| `$T rcon tt_state` | map, mode and every player: class, stage, HP, AP, SP, level, `weapon` in hand, `long` gun carried, position |
| `$T rcon tt_cmd 1 say /shop` | player 1 types `/shop` in chat. Any client command works: `tt_cmd 1 nightvision` |
| `$T rcon tt_menu 1` | the menu player 1 has open |
| `$T rcon tt_pick 1 zp50_sp_exp shop_pick 7` | player 1 picks number 7 |
| `$T rcon <command>` | any server console command or cvar |
| `$T wait 'mode=Nemesis' --timeout 30` | repeat `tt_state` until a line matches. Exit 1 on timeout |
| `$T events` | timeline of modes, infections and boss stages |
| `$T info` | what the game's server browser shows |
| `$T web-check` | download every custom file and compare it (`--web` runs only) |

`tt_pick` needs the plugin and the handler function of the menu:

| Menu | Plugin and handler |
|---|---|
| `/shop` | `zp50_sp_exp shop_pick` |
| `/items` | `zp50_items menu_extraitems` |
| `/skill` | `zp50_skills skill_pick` |
| `/adminmenu` | `zp50_admin_menu menu_admin` |
| its player list | `zp50_admin_menu menu_player_list` |
| its mode list | `zp50_admin_menu menu_game_mode_list` |
| map vote | `adminvote voteCount` |

What the driver cannot do:

- **Menu keys.** `tt_pick` calls the menu's handler, because a bot has no connection to send a key over. AMXX's check for greyed-out items is skipped. The plugins check most purchases again, but look at the item text first.
- **Screen and sound.** HUD text, chat lines sent by plugins, colors, models and sounds are not visible to it. For a change like that, prove the state behind it here, then report that the look still needs a real game client. Do not start the game on the owner's desktop without asking.
- **Saved progress.** Bots are never saved. SP and level across a reconnect need a real client.

To control the mode yourself, stop the countdown from picking one first:

```sh
$T rcon zp_gamemode_delay 300
$T rcon sv_restart 1
sleep 3    # until then the old round still answers
$T wait 'mode=none'
```

## Evidence

Everything lands in `local/verify/<run>/` (gitignored, survives `down`):

- `transcript.log`: every `rcon`, `wait`, `info` and `web-check` with its output and time
- `server.log`: server console including the `TT` timeline, written by `down`
- `errors.log`: AMXX errors, written by `down`. It must be empty, with one exception: a single `Default game mode can't be started` when players left during the countdown, for example at a map change. Stock Zombie Plague logs that, and it harms nothing
- `build.log`: the Docker output, also of a failed build
- `run.json`

A proof shows the state before, the player's action, and the state after, all from `tt_state`. Use the player's own path (`tt_cmd`, `tt_pick`, or bots playing). Cvars and admin commands may set the scene, but may not produce the result you claim. Never add a driver command that sets game state. Say which entry points you did not drive.

## Cleanup

```sh
$T down
```

Saves the logs, then stops only the containers this run started. Run it after a failed `up` too. Running it twice is safe. It leaves the stopped containers in place. Removing them is the owner's call; give them this command:

```sh
docker container prune --filter label=tig-verify
```
