# TODO

## Implemented

- [x] Fire grenade (Dynamic Light effect)
- [x] Frost grenade (Dynamic Light effect)
- [x] HP 100, HP 300 (blue screen fade)
- [x] AP 100 (green screen fade)
- [x] Infection bomb: zombie hits drain armor

## Gameplay

Ticked items are coded and loaded. Numbers marked "guess" in the `.sma` files still need tuning.

### Human

- [x] Fall damage sound
- [x] Right-click knife knocks back zombies
- [ ] Reload plays a RELOADING sound (L4D2?)

### Male Leader: Leon

- [x] Pistol kills a zombie in one shot
- [x] Default full HP is 600
- [x] Default full armor is 500 AP
- [ ] Fall damage sound (male)
- [ ] Gives fire, frost and flash grenades
- [ ] Fire grenade can freeze Nemesis and G-Monster (text says "fire"; probably meant "frost", confirm)
- [x] Right-click knife knocks back any zombie

### Female Leader: Claire

- [x] Pistol kills a zombie in one shot
- [x] Default full HP is 500
- [x] Default full armor is 600 AP
- [ ] Hand model is the CSO female hand
- [ ] Fall damage sound (female)
- [ ] Gives fire, frost and flash grenades
- [ ] Fire grenade can freeze Nemesis and G-Monster (text says "fire"; probably meant "frost", confirm)
- [x] Right-click knocks back any zombie

### N-1

- [ ] Disable the E key for the RPG
- [x] Below 1000 HP becomes N-2
- [ ] RPG ammo must be bought
- [ ] Left click is the same as right click
- [ ] Sounds for hitting a wall, hitting a player, and missing
- [ ] 1000 AP lets it go berserk

### N-2

- [x] Chance of a one-hit kill
- [ ] Left and right click both attack
- [ ] Sounds for hitting a wall, hitting a player, and missing
- [ ] 1000 AP lets it go berserk

### G-1

- [x] Chance of a one-hit kill
- [x] Hitting a player drains AP first
- [x] Below 1000 HP becomes G-2
- [ ] Hand model and body model
- [ ] Hurt sound
- [ ] Gives special G-virus zombie grenades

### G-2

- [x] AP drain is 3x that of other zombies
- [x] Hitting a player drains AP first
- [x] Below 1000 HP becomes G-3 (coded as 500 HP: the same 1000 as G-2 would skip that stage)
- [ ] Hand model and body model
- [ ] Hurt sound
- [x] When a human has no AP left, one more hit turns them into a zombie
- [ ] Gives special G-virus zombie grenades

### G-3

- [x] HP drain is 3x that of other zombies
- [ ] Hitting a player drains HP and AP at the same time
- [ ] Hand model and body model
- [ ] Hurt sound
- [x] Dies when HP runs out
- [ ] Gives special G-virus zombie grenades

### Hunter

- [x] Can jump high and climb walls
- [x] 400 HP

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
- [ ] Zombie class shown: "G-virus Monster"; G-1 and G-2 labels shown
- [ ] Skill banner: "G-1 uses fatal strike"; alert "G-2 Detected"
- [ ] Alert "Combiner Detected" (unclear what the Combiner is)
- [ ] In-game shop with timed items, e.g. strong potion (1 hour)
- [x] `/vip` command for VIP details
- [ ] Chat broadcast of other TIG servers' map and player counts
- [ ] Broadcast granting 999 AP and removing poison (part of the text is unreadable)
- [ ] HUD: HP 450 seen on a leader (TODO above says Leon starts at 600; check which tuning is right)

## Custom features (not TiG)

- [x] Weapon Dynamic Light (muzzle flash)
