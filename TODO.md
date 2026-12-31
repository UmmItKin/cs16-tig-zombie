# TODO

## Implemented

- [x] Fire grenade: red flash for half a second, then a red glow for 20 s without flames (trailer 1:29)
- [x] Frost grenade: cyan flash and glow (trailer 0:53)
- [x] HP 120 for 5 SP (blue screen fade), up to 200 HP or the class's full HP (the 200 is a guess)
- [x] AP 100, AP 300, AGH999 (green screen fade)
- [x] Buy list and SP prices from the TiG notes (`configs/zp_extraitems.ini`); one flare per round
- [x] Infection bomb: zombie hits drain armor

## Gameplay

Ticked items are coded and loaded. Numbers marked "guess" in the `.sma` files still need tuning.
Models and sounds come from `tig-zombie-mod-remake-oo` and the owner's old TiG collection. "Stand-in" marks the ones neither had.

### Human

- [x] Fall damage sound
- [x] Right-click knife knocks back zombies, +1 SP on a normal zombie
- [x] Reload plays a RELOADING sound (male and female voices from the old collection)
- [x] No AP left: a claw takes HP and poisons (purple pulsing screen, purple glow, a hurt sound and a stumble every second, 3 HP/s, a guess); HP at 0 turns into a zombie. It never wears off, only AGH999 cures it (the owner). Nemesis does not poison (the owner)
- [x] Skills (`/skill`): jump, speed, push; with all three, hits push invulnerable zombies and bosses, and body or endurance opens (+5 HP or AP every 3 s from 500 to 600). One point per level and all strengths are guesses
- [x] All three skills give +1% ATK ("提升槍械基本傷害 100" in the notes)
- [x] Leaders and Supporters pay no SP for guns, ammo and ice bombs
- [x] No classes before the zombies appear, only pistols and no guns in the shop (the owner)

### Male Leader: Leon

- [x] Pistol kills a zombie in one shot
- [x] Default full HP is 600
- [x] Default full armor is 500 AP
- [x] Hurt sound (male), falls included
- [x] Revolver model
- [x] Gives fire, frost and flash grenades (flash = ZP flare)
- [x] Frost grenade can freeze Nemesis and G-Monster; nobody else's can (text said "fire"; coded as frost, confirm)
- [x] Right-click knife knocks back any zombie

### Female Leader: Claire

- [x] Pistol kills a zombie in one shot
- [x] Default full HP is 500
- [x] Default full armor is 600 AP
- [x] CSO female hands: revolver, AK-47, knife and grenades (Ada too)
- [x] Hurt sound (female), falls included
- [x] Gives fire, frost and flash grenades (flash = ZP flare)
- [x] Frost grenade can freeze Nemesis and G-Monster; nobody else's can (text said "fire"; coded as frost, confirm)
- [x] Right-click knocks back any zombie

### N-1

- [x] Disable the E key for the RPG (R fires it)
- [x] Below 1000 HP becomes N-2, with full HP again
- [x] Claws take HP only, AP does not protect (the owner)
- [x] Chance of a one-hit kill, AP or not (10%, a guess)
- [x] RPG ammo must be bought (extra item, 5 SP); 15 s reload, 550 damage at the center
- [x] Left click is the same as right click
- [x] Hitting a player or a wall sounds like a heavy punch, air has its own sound (the owner)
- [x] 1000 AP lets it go berserk (HP lost becomes AP; G key; 7 seconds, 1.3x speed)

### N-2

- [x] Claws take HP and as much AP (the owner)
- [x] Chance of a one-hit kill, AP or not (10%, a guess)
- [x] Left and right click both attack
- [x] Hitting a player or a wall sounds like a heavy punch, air has its own sound (the owner)
- [x] 1000 AP lets it go berserk (HP lost becomes AP; G key; 7 seconds, 1.3x speed), no damage and no knockback meanwhile
- [x] Own body model

### G-1

- [x] Big chance of a one-hit kill (the owner; 50% is a guess), AP blocks it once
- [x] Hitting a player drains AP first
- [x] Below 1000 HP becomes G-2
- [x] Hand model and body model (William Birkin)
- [x] Hurt sound
- [x] Gives special G-virus zombie grenades, one more every 25 s (drains 100 AP; deadly poison kills below 30 HP)

### G-2

- [x] AP drain is 3x that of other zombies
- [x] Hitting a player drains AP only
- [x] Below 1000 HP becomes G-3 (the trailer shows HP refilled at every stage)
- [x] Hand model and body model (William Birkin)
- [x] Hurt sound
- [x] When a human has no AP left, one more hit turns them into a zombie
- [x] Gives special G-virus zombie grenades, one more every 25 s (drains 100 AP; deadly poison kills below 30 HP)

### G-3

- [x] HP drain is 3x that of other zombies
- [x] Hitting a player drains HP only, and the player dies instead of turning (the owner; the notes say HP and AP)
- [x] Hand model and body model (William Birkin)
- [x] Hurt sound
- [x] Dies when HP runs out
- [x] Gives special G-virus zombie grenades, one more every 25 s (drains 100 AP; deadly poison kills below 30 HP)

### Zombie classes (from the TiG notes)

- [x] Infected: Half-Life 2 fast zombie, 400 HP, very fast
- [x] Horde: Half-Life 2 zombie with a headcrab, 800 HP, slow
- [x] Scarer: Half-Life 2 zombie without a headcrab, 600 HP (the owner's 2021 remake shows 1200, read as the first zombie's double HP), little knockback
- [x] Hunter: Left 4 Dead Hunter, 400 HP, jumps high and climbs walls, leap sound
- [x] Yellow hands for Infected, Horde and Scarer
- [x] The first zombies start with a free infection bomb
- [x] A killed zombie with less than 100 SP gets 1 SP until 3:24 is left
- [x] Yellow zombie HUD: `HP | Class | SP` and `Level | Exp | Combo`
- [ ] Speed and knockback numbers are guesses

### Screens and sounds (from old screenshots and the TiG notes)

- [x] M menu `TiG 喪屍場遊戲列表`; `/unstuck` replaces the old item
- [x] Countdown `喪屍在 N 秒後出現`
- [x] Green HUD with `Combo(E)` for normal humans, salmon with `Combo` for leaders
- [x] Combo and morale lines every 5 kills (one screenshot shows 15 kills = level 4; the 5 is a guess)
- [x] Music for N-1, N-2, G-1, G-2 and G-3
- [x] Green `Survivor Win`, `Resident evil !!!` before a Nemesis or G round, `Nemesis Detected`
- [x] Nightvision lights everything in view: yellow for zombies, red for Nemesis, purple for the G-Monster
- [x] Players walk through their own side
- [x] Dark map (`zp_lighting "b"`) and fog
- [x] `rtv` map vote; 60% of the players is a guess
- [x] TIG maps only: toxic_house, toxic_house_mirr, handsome_wing_v2, comp_mp5, brambor. `sprites/fire2.spr` is a stand-in (stock `xfire2.spr`)
- [x] Admin menu: G-Monster, map change, map vote, 100 SP (a guess), kick and ban
- [ ] `camper-zone` countdown
- [ ] iGamers BAC anti-cheat announcement: this server has no such anti-cheat
- [x] NG mode: a Nemesis and a G-Monster against everybody else (how often is a guess)
- [x] CB (Combiner), M (Morpheus) and Boomber: appear during an infection round. Chance, speeds and the blast are guesses
- [ ] Models for Combiner, Morpheus and Boomber: normal zombie bodies stand in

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
- [x] Turning into N-2, G-2 or G-3: 1.3x speed (a guess) and no damage for 3 s (G-3: 5 s), and the klaxon from the old collection (the owner)
- [x] Messages about Nemesis are red, about the G-Monster purple (the owner)
- [x] Infection scream: `Zombie_Infect2` is in the trailer (1:22); Claire and Ada have their own
- [x] "Morpheus Detected" and "Combiner Detected"
- [x] G-virus grenade: magenta glow, trail and ring, sound of the stock infection bomb. A human with no AP turns at once (the owner)
- [x] G-Monster HP: 650 per player (16250 with 25 players)
- [x] Mall (`/shop`) as in the old screenshot: 體力藥水 costs 80 RP for 1 hour and cannot be bought again while it runs. New players start with 205 RP (TiG notes)
- [x] The four chat tips, the shop line (體力藥水, 1小時) and the two-line server broadcast
- [x] ZP chat lines in Chinese with the green 遊戲提示 prefix (wording is a guess); bots say no "Fire in the hole!", players still do
- [x] Green name of the player under the crosshair
- [x] TIG logo while spectating
- [x] Map `zm_toxic_house`, named in the credits
- [x] Colored light areas on a dark map (positions are guesses)
- [x] Class names in red: the video editor added these as captions, here they are HUD text

### Not copied

- [ ] `/hats`: only typed in chat, no hat is visible
- [ ] Mall items that are listed but grey, because nobody knows yet what they do: 槍械經驗轉移工具, 槍械雙經, 彈藥改造, 士氣之證, 火焰覺醒
- [ ] The AK-47 with blue stripes: no such model in any resource pack

## Custom features (not TiG)

- [x] Weapon Dynamic Light (muzzle flash)
