# Shop and items

A player spends SP on attack power and items, and RP on a one hour health potion.

## Sub-features

- `shop-atk` buys ATK +1% for 1 SP, from the menu or with `/upgrade`.
- `shop-potion` buys the potion: +100 HP, once an hour.
- `shop-items` buys an item from the extra items menu.
- `shop-armor` buys AGH999 for 10 SP: 999 AP.
- `shop-poor` refuses a purchase without enough SP.

## How to get to it (user POV)

- Type `/shop`, `/upgrade`, `/potion`, `/items` or `/armor` in chat.
- Press `M` and choose 2 for the items.

## Driving it with tig

Preconditions: player 1 is alive and human, with 3 SP or more. For `shop-armor` start the run with `--admin ttadmin`.

- **Open the shop.** Run `$T rcon tt_cmd 1 say /shop`. Seven items, number 7 is `ATK +1%` for 1 SP.
- **Buy ATK in the menu.** Run `$T rcon tt_pick 1 zp50_sp_exp shop_pick 7`. `sp` drops by 1 and the menu closes.
- **Buy ATK in chat.** Run `$T rcon tt_cmd 1 say /upgrade`. `sp` drops by 1 again.
- **Potion.** Run `$T rcon tt_cmd 1 say /potion`. `hp` goes up by 100 and `sp` stays. Open `/shop` again: item 5 now reads `尚餘時間: 60分鐘`. A second `/potion` changes nothing.
- **Item.** Run `$T rcon tt_cmd 1 say /items`, then `$T rcon tt_pick 1 zp50_items menu_extraitems 1` (AP 100, 3 SP). `ap` goes up by 100 and `sp` drops by 3.
- **Too poor.** With less than 10 SP run `$T rcon tt_cmd 1 say /armor`. `ap` and `sp` stay the same.
- **Armor.** Give player 1 100 SP the way an admin does, see [Admin menu](./admin-and-maps.md). Run `/armor` again: `ap=999` and `sp` drops by 10.

## Gotchas

- `\d` in front of an item means grey: the player cannot pick it. `tt_pick` can, so do not use it on those.
- A bot may buy something on its own between two commands. Compare the output of the command itself, not an older state.
- A bot can be shot or infected in between. Stay in the human phase, see the README.
- The ATK percent and RP are only on the HUD, so the driver sees the price paid but not the new ATK.
- Shop items 1 to 4 and 6 are grey on purpose.
