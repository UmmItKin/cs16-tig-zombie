# Shop and items

A player spends SP on attack power and items, and RP on a one hour health potion.

## Sub-features

- `shop-atk` buys ATK +1% for 1 SP, from the menu or with `/upgrade`.
- `shop-potion` buys the potion for 80 RP: +100 HP, once an hour.
- `shop-items` buys an item from the extra items menu.
- `shop-armor` buys AGH999 for 10 SP: 999 AP.
- `shop-poor` refuses a purchase without enough SP.

## How to get to it (user POV)

- Type `/shop`, `/upgrade`, `/potion`, `/items` or `/armor` in chat.
- Press `M` and choose 2 for the items. The driver does that with `tt_cmd 1 chooseteam` and `tt_pick 1 zp50_main_menu menu_main 2`.

## Driving it with tig

Preconditions: player 1 is alive and human, in the human phase. Start the run with `--admin ttadmin` and give player 1 100 SP first, see [Admin menu](./admin-and-maps.md). A bot's own 3 or 4 SP do not last for every step.

- **Open the shop.** Run `$T rcon tt_cmd 1 say /shop`. Seven items, number 7 is `ATK +1%` for 1 SP.
- **Buy ATK in the menu.** Run `$T rcon tt_pick 1 zp50_sp_exp shop_pick 7`. `sp` drops by 1 and the menu closes.
- **Buy ATK in chat.** Run `$T rcon tt_cmd 1 say /upgrade`. `sp` drops by 1 again.
- **Potion.** Run `$T rcon tt_cmd 1 say /potion`. `hp` goes up by 100 and `sp` stays. Open `/shop` again: item 5 now reads `尚餘時間: 60分鐘`. A second `/potion` changes nothing.
- **Item.** Run `$T rcon tt_cmd 1 say /items`, find the number of `AP 100` in the list, then `$T rcon tt_pick 1 zp50_items menu_extraitems <number>`. `ap` goes up by 100 and `sp` drops by 3.
- **Too poor.** Take a player with less than 10 SP, for example 2. Run `$T rcon tt_cmd 2 say /armor`. `ap` and `sp` stay the same.
- **Armor.** Run `$T rcon tt_cmd 1 say /armor`. `ap=999` and `sp` drops by 10.

## Gotchas

- `\d` in front of an item means grey: the player cannot pick it. Do not use `tt_pick` on those.
- Item numbers depend on the player. Bots own night vision, so `AP 100` is number 1 for them. A human without it sees Nightvision first.
- A bot may buy something on its own between two commands. Compare the output of the command itself, not an older state.
- A bot can be shot or infected in between. Stay in the human phase, see the README.
- Dead players and zombies can use `/shop`, `/upgrade` and `/potion` too, and pay. `/armor` is for living humans.
- The ATK percent and RP are only on the HUD, so the driver sees the price paid but not the new ATK.
- Shop items 1 to 4 and 6 are grey on purpose.
