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
- [x] No AP left: a claw takes HP and poisons (purple pulsing screen, purple glow, 3 HP/s for 10 s, both guesses); HP at 0 turns into a zombie. AGH999 cures it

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
- [x] RPG ammo must be bought (extra item, 5 SP)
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
- [x] Below 1000 HP becomes G-3 (the trailer shows HP refilled at every stage)
- [x] Hand model and body model (stand-in: Boomer)
- [x] Hurt sound
- [x] When a human has no AP left, one more hit turns them into a zombie
- [x] Gives special G-virus zombie grenades (drains 100 AP and poisons)

### G-3

- [x] HP drain is 3x that of other zombies
- [x] Hitting a player drains HP and AP at the same time
- [x] Hand model and body model (stand-in: Boomer with the `v_n2` claws; the trailer's winged body is not in the resource pack)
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

### Blood zombie (not loaded: only Classic, Fat, Fast and Hunter are in use)

- [x] Lots of HP
- [x] 800 HP

## From the reference video

Source: [Rtwg6HNA-qw](https://www.youtube.com/watch?v=Rtwg6HNA-qw), the ZM|biohazard trailer (`hk1.tig.hk:27021`), sampled every few seconds from start to end.

### Copied

- [x] Leader HUD: `HP | SP | RP | ATK` and `Level | EXP | Combo`; ATK reads 無限 with the Desert Eagle, which has 7 rounds and no spare ones
- [x] Spectator HUD: SP, level and EXP of the watched player
- [x] Kills: +3 RP, +1 combo, "+ N EXP" (32 to 224); 300 damage gives 1 SP, 280 for VIP
- [x] Zombies: +1 SP and +8 EXP per human
- [x] Herb rewards in chat: 紅色草藥 and 金色草藥 (chance and effects are guesses)
- [x] "G-virus Monster Detected", "G-2 Detected !!!", "G-3 Detected !!!"
- [x] "G-1 使用致命一擊" and "G-1 的致命一擊被擋住" (that AP is what blocks it is a guess)
- [x] New G stage: full HP, 5 SP less, magenta glow and no damage for a few seconds
- [x] G-Monster HP: 650 per player (16250 with 25 players)
- [x] The four chat tips, the shop line (體力藥水, 1小時) and the two-line server broadcast
- [x] Green name of the player under the crosshair
- [x] TIG logo while spectating
- [x] Colored light areas on a dark map (positions are guesses)
- [x] Class names in red: the video editor added these as captions, here they are HUD text

### Not copied

- [ ] "Morpheus Detected" and "Combiner Detected": special zombies the trailer never explains. Hunter uses the same alert for now
- [ ] `/hats` and what RP buys: only typed in chat, no hat is visible
- [ ] G-1, G-2 and G-3 bodies, the AK-47 with blue stripes and the revolver: no such models in the resource pack
- [ ] Map `zm_toxic_house`, named in the credits

## Custom features (not TiG)

- [x] Weapon Dynamic Light (muzzle flash)
