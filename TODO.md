# TODO

## Implemented

- [x] Fire grenade (Dynamic Light effect)
- [x] Frost grenade (Dynamic Light effect)
- [x] HP 100, HP 300 (blue screen fade), up to the class's full HP
- [x] AP 100, AP 300 (green screen fade)
- [x] Infection bomb: zombie hits drain armor

## Gameplay

Ticked items are coded and loaded. Numbers marked "guess" in the `.sma` files still need tuning.
Models and sounds come from `tig-zombie-mod-remake-oo` where it had them. "Stand-in" marks the ones it did not have.

### Human

- [x] Fall damage sound
- [x] Right-click knife knocks back zombies
- [x] Reload plays a RELOADING sound (stand-in: synthetic male and female voice, not L4D2)

### Male Leader: Leon

- [x] Pistol kills a zombie in one shot
- [x] Default full HP is 600
- [x] Default full armor is 500 AP
- [x] Fall damage sound (male; stand-in: stock CS grunt)
- [x] Gives fire, frost and flash grenades (flash = ZP flare)
- [x] Frost grenade can freeze Nemesis and G-Monster; nobody else's can (text said "fire"; coded as frost, confirm)
- [x] Right-click knife knocks back any zombie

### Female Leader: Claire

- [x] Pistol kills a zombie in one shot
- [x] Default full HP is 500
- [x] Default full armor is 600 AP
- [ ] Hand model is the CSO female hand (no such model in the repo or the resource pack)
- [x] Fall damage sound (female; stand-in: the same grunt pitched up)
- [x] Gives fire, frost and flash grenades (flash = ZP flare)
- [x] Frost grenade can freeze Nemesis and G-Monster; nobody else's can (text said "fire"; coded as frost, confirm)
- [x] Right-click knocks back any zombie

### N-1

- [x] Disable the E key for the RPG (R fires it)
- [x] Below 1000 HP becomes N-2
- [x] RPG ammo must be bought (extra item, 5 ammo packs)
- [x] Left click is the same as right click
- [x] Sounds for hitting a wall, hitting a player, and missing
- [x] 1000 AP lets it go berserk (HP lost becomes AP; G key; 7 seconds, 1.3x speed)

### N-2

- [x] Chance of a one-hit kill
- [x] Left and right click both attack
- [x] Sounds for hitting a wall, hitting a player, and missing
- [x] 1000 AP lets it go berserk (HP lost becomes AP; G key; 7 seconds, 1.3x speed)

### G-1

- [x] Chance of a one-hit kill
- [x] Hitting a player drains AP first
- [x] Below 1000 HP becomes G-2
- [x] Hand model and body model (stand-in: Spitter)
- [x] Hurt sound
- [x] Gives special G-virus zombie grenades (drains 100 AP and poisons)

### G-2

- [x] AP drain is 3x that of other zombies
- [x] Hitting a player drains AP first
- [x] Below 1000 HP becomes G-3 (coded as 500 HP: the same 1000 as G-2 would skip that stage)
- [x] Hand model and body model (stand-in: Boomer)
- [x] Hurt sound
- [x] When a human has no AP left, one more hit turns them into a zombie
- [x] Gives special G-virus zombie grenades (drains 100 AP and poisons)

### G-3

- [x] HP drain is 3x that of other zombies
- [x] Hitting a player drains HP and AP at the same time
- [x] Hand model and body model (stand-in: Boomer with a red glow and the `v_n2` claws)
- [x] Hurt sound
- [x] Dies when HP runs out
- [x] Gives special G-virus zombie grenades (drains 100 AP and poisons)

### Hunter

- [x] Can jump high and climb walls
- [x] 400 HP
- [x] Hand model, body model and leap sound

### Fast zombie (bone)

- [x] Very fast
- [x] 400 HP

### Blood zombie

- [x] Lots of HP
- [x] 800 HP

## From the reference video (not in the repo yet)

Source: [Rtwg6HNA-qw](https://www.youtube.com/watch?v=Rtwg6HNA-qw), the ZM|biohazard trailer (`hk1.tig.hk:27021`). These are seen on screen or in the title card, not confirmed in code.

- [x] Human upgrade plugin (title card)
- [x] Ability point (SP) system (title card)
- [x] SP gain: 300 damage gives 1 SP; VIP needs 280 damage (chat tip)
- [x] Kill popups for "+SP" and "+EXP"; zombie levels seen from 44 to 148
- [x] Human classes shown: "Immune Leader" and "Special Forces Supporter"
- [x] Zombie class shown: "G-virus Monster"; G-1 and G-2 labels shown
- [x] Skill banner: "G-1 uses fatal strike"; alert "G-2 Detected"
- [ ] Alert "Combiner Detected" (unclear what the Combiner is)
- [x] In-game shop with timed items, e.g. strong potion (1 hour): `/shop`, saved across map changes
- [x] `/vip` command for VIP details
- [x] Chat broadcast of other TIG servers' map and player counts (idle until `configs/zp50_server_list.ini` lists servers)
- [x] Broadcast granting 999 AP and removing poison (part of the text is unreadable): `/armor`
- [x] HUD: HP 450 seen on a leader: that is the Immune Leader, Leon stays at 600

## Custom features (not TiG)

- [x] Weapon Dynamic Light (muzzle flash)
