# Join and download

A player finds the server in the browser or connects by address, and the game downloads the custom maps, models, sounds and sprites from the file server.

## Sub-features

- `join-info` shows the server name, map and player count.
- `join-url` tells the game where the files are.
- `join-files` serves every custom file unchanged.

## How to get to it (user POV)

- The LAN tab of the server browser.
- `connect 127.0.0.1:27015` in the game console.

## Driving it with tig

Preconditions: a run started with `$T up --web`.

- **Server browser.** Run `$T info`. The name contains `#11 喪屍場`, the map is the one asked for, `players=10/32 bots=10`.
- **Download address.** Run `$T rcon sv_downloadurl`. It is the `files` address `up` printed.
- **Files.** Run `$T web-check`. Exit 0 and `N of N files are served and equal`.

## Gotchas

- This does not prove that a real client gets in. Steam login needs a real game.
- `web-check` covers the files in `cstrike/`. The stock Zombie Plague files from `vendor/zp_resources.zip` are not compared.
