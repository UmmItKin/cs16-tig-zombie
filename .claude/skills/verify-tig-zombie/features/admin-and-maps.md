# Admin menu and map change

An admin gives SP, starts modes and changes the map from a menu. Everybody else can ask for a new map with `rtv`.

## Sub-features

- `admin-sp` gives a player 100 SP.
- `admin-mode` starts a chosen mode.
- `admin-map` changes the map.
- `admin-denied` refuses all of it to a normal player. The menu opens for everybody, but its items are grey.
- `map-rtv` holds a vote and changes to the winner.

## How to get to it (user POV)

- Join with the name in `ADMIN_NAME`, then type `/adminmenu`, or press `M` and choose 9.
- Type `amx_map <map>` in the console.
- Type `rtv` or `/rtv` in chat.

## Driving it with tig

Preconditions: a run started with `$T up --admin ttadmin`. Its number is in `$T rcon tt_state`, 11 on a fresh run. For `admin-mode`, stop the countdown as in `SKILL.md`.

- **Open.** Run `$T rcon tt_cmd 11 say /adminmenu`. A menu is open. Through `M`: `$T rcon tt_cmd 11 chooseteam`, then `$T rcon tt_pick 11 zp50_main_menu menu_main 9`.
- **Give SP.** Run `$T rcon tt_pick 11 zp50_admin_menu menu_admin 8`, then `$T rcon tt_pick 11 zp50_admin_menu menu_player_list 1`. The first player's `sp` in `tt_state` is 100 higher.
- **Start a mode.** Open again, then `$T rcon tt_pick 11 zp50_admin_menu menu_admin 5` and `$T rcon tt_pick 11 zp50_admin_menu menu_game_mode_list 3`. `$T wait 'mode=G-Monster'` matches.
- **Denied.** Run `$T rcon tt_cmd 1 say /adminmenu` and `$T rcon tt_pick 1 zp50_admin_menu menu_admin 8`. No player list opens. `$T rcon tt_cmd 1 amx_map zm_brambor` does not change the map.
- **Change the map.** Run `$T rcon tt_cmd 11 amx_map zm_brambor`, then `$T wait 'map=zm_brambor .*players=10' --timeout 40`.
- **Vote.** Run `$T rcon tt_cmd 2 say rtv`. The choices are four random maps of `maps.ini` without the current one. Let players 1 to 4 choose the second with `$T rcon tt_pick 1 adminvote voteCount 2`, and so on, and players 5 and 6 the first. About 14 s after `rtv`, `$T wait 'map=(?!<old map> )' --timeout 60` shows the second choice, so the votes decide and not the order. The choices are in the `Vote:` lines of the AMXX log.

## Gotchas

- The numbers in the admin player list count the players present, so they shift against `#` once somebody has left. Read the names.
- Items 6, 7 and 9 of the admin menu tell the game client to open a stock menu. A bot ignores that. Drive 6 with `tt_cmd 11 amx_mapmenu`, which must open a menu.
- The admin bot is gone after a map change. Do the map change last.
- Bots do not count for `rtv`, so with no human on the server one bot starts the vote. The 60% rule needs real players.
- Items 1 to 4 and 7 of the admin menu (infect, N boss, G boss, respawn, map vote) have no recipe yet.
- Vote right after `rtv`. A second vote within 10 s of the last one is refused without a word. The vote menu only shows as `text not readable`.
