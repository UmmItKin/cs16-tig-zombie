# TIG — CS 1.6 Zombie Biohazard Restoration Project

> A **100% restoration** of the classic **[TiGservers.com] CS 1.6 server series: #11 Zombie Field (喪屍場, ZM|biohazard)**.

Reference server (from the trailer [Rtwg6HNA-qw](https://www.youtube.com/watch?v=Rtwg6HNA-qw)): `ZM|biohazard` at `hk1.tig.hk:27021`, map `zm_toxic_house`, music "biohazard".

This repo exists to recreate the memories of playing the CS 1.6 Zombie Field server at TiG. The goal is to **copy 100%** of the original gameplay, modes, models, sounds and every detail.

**Important: the project is still under planning.** Most gameplay is not finished yet. See [TODO.md](./TODO.md).

## Usage

Test environment: **AMXX 1.9.0** + **Zombie Plague 5.0 (patched build)**.

1. Install **HLDS**, **Metamod**, **AMXX** and **Zombie Plague 5.0 patched** first.
2. Clone this repo, then copy its **`cstrike`** folder over your server's **`cstrike`** directory.
3. Compile all `.sma` files and put the resulting `.amxx` files in `cstrike/addons/amxmodx/plugins/`.
4. Start the server.

```shell
./hlds_run -game cstrike +map de_dust2 +maxplayers 32 -insecure
```

## Mode Introduction

The server plays three modes only: **Multiple Infection** (the default), **Nemesis** and **G-Monster**. The other Zombie Plague modes are commented out in `plugins-zp50_ammopacks.ini`.

Two modes are designed so far, named after the original **Resident Evil** settings.

> ⚠️ Difference from the original TiG: TiG used **NG MODE** (Nemesis and G mixed together). But if you have played RE, you know **Nemesis is from RE3 and the G-Virus (William Birkin) is from RE2**, so this project splits them into two modes to match the source games.

- **Resident Evil 2** (G line: William / G-Monster)
- **Resident Evil 3** (N line: Nemesis)

### Resident Evil 2

Each round picks three Leaders:

- **RPD Leon Kennedy**
- **Claire Redfield**
- **Ada Wong**

A fourth player becomes the trailer's **免疫者 Leader** (Immune Leader).

#### RE2 mode settings

When RPD Leon Kennedy is within 1 metre of Ada, Leon's ATK rises by 30%. This recreates the story beat in the original game where Ada needs Leon to hurry and rescue her.

#### Leader settings

The three Leaders get different pistols and rifles, each with its own stats and model:

**RPD Leon Kennedy:**
- USP pistol (Matilda)
- Shotgun
- Three special ammo types: frost, fire, and flash

**Claire Redfield:**
- USP pistol (SLS 60)
- Shotgun
- Three special ammo types: frost, fire, and flash

## Project Structure

```
cstrike/
├── addons/amxmodx/
│   ├── configs/              # zombieplague.cfg / .ini config files
│   └── scripting/           # .sma source code (compile it yourself)
│       ├── WeaponDynamicLight.sma      # Muzzle flash light (own addition, not TiG)
│       ├── zp50_grenade_fire.sma       # Fire grenade (Dynamic Light)
│       ├── zp50_grenade_frost.sma      # Frost grenade (Dynamic Light)
│       ├── zp50_item_armor.sma         # Armor AP 100 (green screen fade)
│       ├── zp50_item_healthkit.sma     # Health kit HP 100 / HP 300 (blue screen fade)
│       ├── zp50_item_infection_bomb.sma # Infection bomb (zombie hits drain armor)
│       ├── zp50_zombie_stages.sma      # N-1/N-2 and G-1/G-2/G-3 rules
│       ├── zp50_map_lights.sma         # Colored light areas from the trailer
│       ├── zp50_nemesis_moves.sma      # N line: RPG (R), berserk (G), hit sounds
│       ├── zp50_gvirus_monster.sma     # G line: models, hurt sound, poison grenade
│       ├── zp50_sp_exp.sma             # SP, levels, /shop
│       └── zp50_server_list.sma        # Chat broadcast of other servers
├── models/
│   ├── player/              # Leader Leon / Claire, Admin, N1 player models
│   └── zombie_plague/TIG_MODEL/  # Zombie hand models (v_n2, v_human_knife)
└── sound/zombie_plague/TIG_SOUND/  # TiG-specific sounds
```

> For full feature progress (what is written and what is not), see [TODO.md](./TODO.md).

## Reference

- Resident Evil weapon data: https://residentevil.fandom.com/wiki/Weapons_(RE2_remake)
