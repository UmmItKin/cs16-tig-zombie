# Admin menu and map change

An admin gives SP, starts modes and changes the map from a menu. Everybody else can ask for a new map with `rtv`.

## Sub-features

- `admin-sp` gives a player 100 SP.
- `admin-mode` starts a chosen mode.
- `admin-map` changes the map.
- `admin-denied` refuses all of it to a normal player.
- `map-rtv` holds a vote and changes to the winner.

## How to get to it (user POV)

- Join with the name in `ADMIN_NAME`, then type `/adminmenu`, or press `M` and choose 9.
- Type `amx_map <map>` in the console.
- Type `rtv` in chat.

## Driving it with tig

Preconditions: a run started with `$T up --admin ttadmin`. Its number is in `$T rcon tt_state`, 11 on a fresh run. For `admin-mode`, stop the countdown as in `SKILL.md`.

- **Open.** Run `$T rcon tt_cmd 11 say /adminmenu`. A menu is open.
- **Give SP.** Run `$T rcon tt_pick 11 zp50_admin_menu menu_admin 8`, then `$T rcon tt_pick 11 zp50_admin_menu menu_player_list 1`. The first player's `sp` in `tt_state` is 100 higher.
- **Start a mode.** Open again, then `$T rcon tt_pick 11 zp50_admin_menu menu_admin 5` and `$T rcon tt_pick 11 zp50_admin_menu menu_game_mode_list 3`. `$T wait 'mode=G-Monster'` matches.
- **Denied.** Run `$T rcon tt_cmd 1 say /adminmenu` and `$T rcon tt_pick 1 zp50_admin_menu menu_admin 8`. No player list opens. `$T rcon tt_cmd 1 amx_map zm_brambor` does not change the map.
- **Change the map.** Run `$T rcon tt_cmd 11 amx_map zm_brambor`, then `$T wait 'map=zm_brambor .*players=10' --timeout 40`.
- **Vote.** Run `$T rcon tt_cmd 2 say rtv`. Let players 1 to 6 vote: `$T rcon tt_pick 1 adminvote voteCount 1`, and so on. The vote ends after about 10 s. `$T wait 'map=(?!<old map> )' --timeout 60` shows the first other map in `maps.ini`.

## Gotchas

- The numbers in the admin player list count the players present, so they shift against `#` once somebody has left. Read the names.
- Items 6, 7 and 9 of the admin menu tell the game client to open a stock menu. A bot ignores that. Drive 6 with `tt_cmd 11 amx_mapmenu`, which must open a menu.
- The admin bot is gone after a map change. Do the map change last.
- Bots do not count for `rtv`, so one bot is enough to start the vote. The 60% rule needs real players.
- Vote right after `rtv`. The vote menu only shows as `text not readable`.
