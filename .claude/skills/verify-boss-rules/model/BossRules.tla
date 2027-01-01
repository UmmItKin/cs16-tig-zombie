----------------------------- MODULE BossRules ------------------------------
(* One human and what can hurt them: claws of a zombie, N-1, N-2, G-1, G-2 and
   G-3, the rocket of N-1, the G-virus grenade and poison. See ../SKILL.md.

   AMXX runs one hook at a time and finishes a claw hit before anything else
   happens. So a hit is a walk through the damage hooks in plugin load order
   (Order), one TLA+ step per hook, and no other event can start before it ends.

   Files: stages = zp50_zombie_stages.sma, poison = zp50_poison.sma,
   monster = zp50_gvirus_monster.sma, nemesis = zp50_nemesis_moves.sma.
   Stock, in vendor/zp_plugin_50_patched.zip: armor = zp50_human_armor.sma,
   gamemodes = zp50_gamemodes.sma, core = zp50_core.sma.                      *)
EXTENDS Integers, Sequences

CONSTANTS Order,  \* plugins with a damage hook on humans, in load order
          Broken  \* "nothing", or one deliberate mistake, to show a rule can fail

\* Load order in cstrike/addons/amxmodx/configs/plugins-zp50_ammopacks.ini. scripts/check compares them.
LoadOrder == <<"stages", "poison", "armor", "gamemodes">>

\* Small numbers with the same relations as the real ones
MaxHP == 4
MaxAP == 4
Strike == 9        \* stages: 9999.0, more than any HP
GrenadeDrain == 2  \* monster: GRENADE_AP_DRAIN, less than full AP
DeadlyHP == 2      \* poison: DEADLY_HP

VARIABLES
  side, hp, ap,    \* the human: "human", "zombie" or "dead"
  poison, from,    \* poison task: "no", "plain", "deadly"; whose claw: "G3" or "other"
  mode, allow,     \* gamemodes: g_CurrentGameMode, g_AllowInfection
  others,          \* 1 when another human is alive, else 0
  g, n,            \* boss stages in play, 0 = none
  nade,            \* a G-virus grenade is in the air
  hit,             \* the claw hit being handled: where it is, who, damage, blocked
  claw,            \* poison: g_claw_victim, g_claw_hp
  pierced,         \* stages: g_pierced, _ap, _hp, g_drain_ap, g_no_infect
  before, fate     \* only for the rules: state before the hit, and how the human ended

vars == <<side, hp, ap, poison, from, mode, allow, others, g, n, nade, hit, claw, pierced, before, fate>>
human == <<side, hp, ap, poison, from, fate>>
round == <<mode, allow, others>>
world == <<g, n, nade>>

Max(a, b) == IF a > b THEN a ELSE b
Min(a, b) == IF a < b THEN a ELSE b

Idle == hit.at = "idle"
NoHit == [at |-> "idle", i |-> 0, who |-> "Z", dmg |-> 0, blocked |-> FALSE]
NoClaw == [on |-> FALSE, hp |-> 0]
NoPierce == [on |-> FALSE, ap |-> 0, hp |-> 0, drain |-> FALSE, off |-> FALSE]
Alive == [what |-> "alive", by |-> "-", mode |-> "-"]
Snap == [hp |-> hp, ap |-> ap, mode |-> mode, others |-> others, poison |-> poison]
Nobody == [hp |-> 0, ap |-> 0, mode |-> "none", others |-> 0, poison |-> "no"]
Nemesis == hit.who \in {"N1", "N2"}  \* its claws. "RPG" is a rocket, which is its own inflictor

Init ==
  /\ side = "human" /\ hp = MaxHP /\ ap = 0 /\ poison = "no" /\ from = "other"
  /\ mode = "none" /\ allow = FALSE /\ others = 1
  /\ g = 0 /\ n = 0 /\ nade = FALSE
  /\ hit = NoHit /\ claw = NoClaw /\ pierced = NoPierce
  /\ before = Nobody /\ fate = Alive

---------------------------------------------------------------------------
(* What ends the human. Both cure the poison: poison, zp_fw_core_infect and fw_Killed_Post *)

Turn(by) ==
  /\ side' = "zombie" /\ poison' = "no" /\ from' = "other"
  /\ fate' = [what |-> "turned", by |-> by, mode |-> mode]
  /\ UNCHANGED <<hp, ap>>

\* The last human dying ends the round inside the kill: gamemodes, logevent_round_end
Die(by) ==
  /\ side' = "dead" /\ hp' = 0 /\ poison' = "no" /\ from' = "other"
  /\ fate' = [what |-> "died", by |-> by, mode |-> mode]
  /\ IF others = 0 THEN mode' = "none" /\ allow' = FALSE ELSE UNCHANGED <<mode, allow>>
  /\ UNCHANGED <<ap, others>>

\* core, InfectPlayer. poison, zp_fw_core_infect_pre: during its own claw hit it takes HP instead
Infect(by) ==
  IF claw.on /\ claw.hp - hit.dmg > 0
    THEN hp' = claw.hp - hit.dmg /\ UNCHANGED <<side, ap, poison, from, fate>>
    ELSE Turn(by)

---------------------------------------------------------------------------
(* Ham_TakeDamage, pre hooks. A blocked hit still runs the hooks after it. *)

Next_(h) == hit' = [h EXCEPT !.i = @ + 1]

\* stages, pierce()
Pierce(dmg, drain) ==
  /\ pierced' = [on |-> TRUE, ap |-> ap, hp |-> hp, drain |-> drain, off |-> allow]
  /\ ap' = 0
  /\ allow' = IF Broken = "pierce keeps infection on" THEN allow ELSE FALSE
  /\ Next_([hit EXCEPT !.dmg = dmg])
  /\ UNCHANGED <<side, hp, poison, from, fate, mode, others, claw>>

\* stages, fw_TakeDamage_Pre
StagesPre ==
  LET pass(dmg) == Next_([hit EXCEPT !.dmg = dmg]) /\ UNCHANGED <<human, round, claw, pierced>>
      block == [hit EXCEPT !.blocked = TRUE]
  IN IF hit.who \in {"Z", "RPG"} \/ mode = "none" \/ side # "human" THEN pass(hit.dmg)
     ELSE
       \/ /\ hit.who \in {"N2", "G1"} \/ (hit.who = "N1" /\ Broken = "N-1 strikes") \* the strike came up
          /\ IF hit.who = "G1" /\ ap > 0 /\ Broken # "G-1 strike ignores AP"
               THEN ap' = 0 /\ Next_(block) /\ UNCHANGED <<side, hp, poison, from, fate, round, claw, pierced>>
               ELSE Pierce(Strike, hit.who = "N2")
       \/ /\ Nemesis
          /\ Pierce(hit.dmg, hit.who = "N2")
       \/ /\ hit.who = "G1"
          /\ pass(hit.dmg)
       \/ /\ hit.who = "G2"
          /\ IF ap <= 0 /\ (others > 0 \/ Broken = "G-2 turns the last human") /\ Broken # "G-2 never infects"
               THEN Infect("claw") /\ Next_(block) /\ UNCHANGED <<round, claw, pierced>>
               ELSE pass(IF ap > 0 THEN hit.dmg * 3 ELSE hit.dmg)
       \/ /\ hit.who = "G3"
          /\ Pierce(hit.dmg * 3, FALSE)

\* poison, fw_TakeDamage_Pre
PoisonPre ==
  /\ claw' = IF side # "human" \/ hit.who = "RPG" \/ (Nemesis /\ Broken # "Nemesis poisons") THEN NoClaw ELSE [on |-> TRUE, hp |-> hp]
  /\ Next_(hit) /\ UNCHANGED <<human, round, pierced>>

\* armor, fw_TakeDamage
ArmorPre ==
  /\ IF side = "human" /\ ap > 0
       THEN ap' = Max(ap - hit.dmg, 0) /\ Next_([hit EXCEPT !.blocked = TRUE])
       ELSE UNCHANGED ap /\ Next_(hit)
  /\ UNCHANGED <<side, hp, poison, from, fate, round, claw, pierced>>

\* gamemodes, fw_TakeDamage
GamemodesPre ==
  LET block == [hit EXCEPT !.blocked = TRUE]
  IN /\ IF mode = "none" \/ side # "human" THEN Next_(block) /\ UNCHANGED human
        ELSE IF allow /\ ~Nemesis /\ hit.who # "RPG" /\ others > 0 /\ ~hit.blocked THEN Infect("claw") /\ Next_(block)
        ELSE Next_(hit) /\ UNCHANGED human
     /\ UNCHANGED <<round, claw, pierced>>

Pre ==
  /\ hit.at = "pre"
  /\ IF hit.i > Len(Order)
       THEN hit' = [hit EXCEPT !.at = "game"] /\ UNCHANGED <<human, round, claw, pierced>>
       ELSE CASE Order[hit.i] = "stages" -> StagesPre
              [] Order[hit.i] = "poison" -> PoisonPre
              [] Order[hit.i] = "armor" -> ArmorPre
              [] Order[hit.i] = "gamemodes" -> GamemodesPre
  /\ UNCHANGED <<world, before>>

\* The game takes the HP, unless a hook blocked it. The kill runs inside it.
Game ==
  /\ hit.at = "game"
  /\ hit' = [hit EXCEPT !.at = "post", !.i = 1]
  /\ IF hit.blocked \/ side # "human" THEN UNCHANGED <<human, round>>
     ELSE IF hp - hit.dmg <= 0 THEN Die("claw")
     ELSE hp' = hp - hit.dmg /\ UNCHANGED <<side, ap, poison, from, fate, round>>
  /\ UNCHANGED <<world, claw, pierced, before>>

---------------------------------------------------------------------------
(* Ham_TakeDamage, post hooks, same order. They always run, also for a blocked hit. *)

\* stages, fw_TakeDamage_Post
StagesPost ==
  /\ IF ~pierced.on THEN UNCHANGED <<ap, allow, pierced>>
     ELSE
       /\ pierced' = NoPierce
       /\ allow' = IF pierced.off /\ (mode # "none" \/ Broken = "infection comes back after the round")
                        /\ Broken # "infection stays off" THEN TRUE ELSE allow
       /\ ap' = IF side # "human" \/ Broken = "AP is not given back" THEN ap
                ELSE Max(pierced.ap - (IF pierced.drain /\ Broken # "N-2 takes no AP" THEN pierced.hp - hp ELSE 0), 0)
  /\ Next_(hit)
  /\ UNCHANGED <<side, hp, poison, from, fate, mode, others, claw>>

\* poison, fw_TakeDamage_Post
PoisonPost ==
  /\ claw' = IF Broken = "poison keeps its victim" THEN claw ELSE NoClaw
  /\ IF claw.on /\ side = "human" /\ ap <= 0 /\ hp < claw.hp
       THEN /\ poison' = IF poison = "deadly" THEN "deadly" ELSE "plain"
            /\ from' = IF hit.who = "G3" THEN "G3" ELSE "other"
       ELSE UNCHANGED <<poison, from>>
  /\ Next_(hit)
  /\ UNCHANGED <<side, hp, ap, fate, round, pierced>>

Post ==
  /\ hit.at = "post"
  /\ IF hit.i > Len(Order)
       THEN hit' = [hit EXCEPT !.at = "done"] /\ UNCHANGED <<human, round, claw, pierced>>
       ELSE CASE Order[hit.i] = "stages" -> StagesPost
              [] Order[hit.i] = "poison" -> PoisonPost
              [] OTHER -> Next_(hit) /\ UNCHANGED <<human, round, claw, pierced>>
  /\ UNCHANGED <<world, before>>

\* The claw rules below look at the "done" state
Done ==
  /\ hit.at = "done" /\ hit' = NoHit /\ before' = Nobody
  /\ UNCHANGED <<human, round, world, claw, pierced>>

Claws == {"Z"} \cup (IF g = 0 THEN {} ELSE {<<"G1", "G2", "G3">>[g]})
               \cup (IF n = 0 THEN {} ELSE {<<"N1", "N2">>[n]})

\* A claw goes through Ham_TraceAttack first, where gamemodes, fw_TraceAttack blocks it
\* while no mode runs. A rocket calls Ham_TakeDamage itself: nemesis, rocket_touch.
Hit ==
  /\ Idle /\ side = "human"
  /\ \E who \in (IF mode # "none" \/ Broken = "claws work outside the round" THEN Claws ELSE {})
                \cup (IF n = 1 THEN {"RPG"} ELSE {}), dmg \in 1..2 :
       hit' = [at |-> "pre", i |-> 1, who |-> who, dmg |-> dmg, blocked |-> FALSE]
  /\ before' = Snap
  /\ UNCHANGED <<human, round, world, claw, pierced>>

---------------------------------------------------------------------------
(* Everything that can happen between two claw hits *)

Quiet == UNCHANGED <<hit, claw, pierced, before>>

\* poison, poison_tick, once a second
PoisonTick ==
  /\ Idle /\ side = "human" /\ poison # "no"
  /\ LET left == hp - 1
         by == IF from = "G3" THEN "G-3 poison" ELSE "poison"
     IN IF poison = "deadly" /\ left < DeadlyHP THEN Die(by)
        ELSE IF left <= 0 /\ allow /\ others > 0 THEN Infect(by) /\ UNCHANGED round
        ELSE hp' = Max(left, 1) /\ UNCHANGED <<side, ap, poison, from, fate, round>>
  /\ UNCHANGED world /\ Quiet

\* The game's own hegrenade. A G-Monster that is still alive can throw after the round too.
ThrowGrenade == /\ Idle /\ g > 0 /\ ~nade /\ nade' = TRUE
                /\ UNCHANGED <<human, round, g, n>> /\ Quiet

\* monster, explode() and blast(). \E near: the human may be out of range
GrenadeExplodes ==
  /\ Idle /\ nade /\ nade' = FALSE /\ UNCHANGED <<g, n>> /\ Quiet
  /\ \E near \in BOOLEAN :
       IF ~near \/ side # "human" THEN UNCHANGED <<human, round>>
       ELSE IF ap <= 0 THEN IF others = 0 THEN Die("grenade") ELSE Infect("grenade") /\ UNCHANGED round
       ELSE /\ ap' = Max(ap - GrenadeDrain, 0) /\ poison' = "deadly" /\ from' = "other"
            /\ UNCHANGED <<side, hp, fate, round>>

\* stages, set_stage
Evolve == /\ Idle /\ UNCHANGED <<human, round, nade>> /\ Quiet
          /\ \/ g \in 1..2 /\ g' = g + 1 /\ UNCHANGED n
             \/ n = 1 /\ n' = 2 /\ UNCHANGED g

\* A mode starts with its boss, or an admin makes one in any running mode (zp50_admin_menu)
BossAppears == /\ Idle /\ mode # "none" /\ UNCHANGED <<human, round, nade>> /\ Quiet
               /\ \/ g = 0 /\ g' = 1 /\ UNCHANGED n
                  \/ n = 0 /\ n' = 1 /\ UNCHANGED g

\* A grenade of a dead boss stays in the air
BossDies == /\ Idle /\ UNCHANGED <<human, round, nade>> /\ Quiet
            /\ \/ g > 0 /\ g' = 0 /\ UNCHANGED n
               \/ n > 0 /\ n' = 0 /\ UNCHANGED g

OtherHumansGone == /\ Idle /\ others = 1 /\ others' = 0
                   /\ UNCHANGED <<human, mode, allow, world>> /\ Quiet

\* AP or HP from the shop, a herb or a skill. AGH999 also cures (zp50_item_armor).
Shop == /\ Idle /\ side = "human" /\ UNCHANGED <<side, fate, round, world>> /\ Quiet
        /\ \/ ap < MaxAP /\ ap' = Min(ap + 1, MaxAP) /\ UNCHANGED <<hp, poison, from>>
           \/ hp < MaxHP /\ hp' = Min(hp + 1, MaxHP) /\ UNCHANGED <<ap, poison, from>>
           \/ ap' = MaxAP /\ poison' = "no" /\ from' = "other" /\ UNCHANGED hp

\* Time is up, the zombies are dead, or a restart: gamemodes, logevent_round_end
RoundEnds == /\ Idle /\ mode # "none" /\ mode' = "none" /\ allow' = FALSE
             /\ UNCHANGED <<human, others, world>> /\ Quiet

\* Everybody spawns as a human, which cures. The game removes grenades.
\* A survivor keeps the AP, zp50_leader_weapons may reset it.
NewRound == /\ Idle /\ mode = "none"
            /\ side' = "human" /\ hp' = MaxHP /\ ap' \in {0, ap} /\ poison' = "no" /\ from' = "other"
            /\ fate' = Alive /\ others' = 1 /\ g' = 0 /\ n' = 0 /\ nade' = FALSE
            /\ UNCHANGED <<mode, allow>> /\ Quiet

\* Only Multiple Infection turns infection on. Nemesis, G-Monster and NG leave it off.
ModeStarts == /\ Idle /\ mode = "none" /\ g = 0 /\ n = 0 /\ ~nade
              /\ mode' \in {"multi", "boss"} /\ allow' = (mode' = "multi")
              /\ UNCHANGED <<human, others, world>> /\ Quiet

Next == \/ Hit \/ Pre \/ Game \/ Post \/ Done
        \/ PoisonTick \/ ThrowGrenade \/ GrenadeExplodes \/ Evolve \/ BossAppears \/ BossDies
        \/ OtherHumansGone \/ Shop \/ RoundEnds \/ NewRound \/ ModeStarts

Spec == Init /\ [][Next]_vars

---------------------------------------------------------------------------
(* The rules. Each one is quoted in ../SKILL.md. *)

After(who) == hit.at = "done" /\ hit.who = who /\ before.mode # "none"
LostHP == side = "dead" \/ hp < before.hp
Untouched == side = "human" /\ hp = before.hp

\* N-1 takes HP only, whatever the AP. It never infects or poisons, and never kills at once: a claw does 1 or 2.
N1Rule == After("N1") => side # "zombie" /\ LostHP /\ (before.hp > 2 => side = "human") /\ (side = "human" => ap = before.ap /\ poison = before.poison)
\* N-2 takes as much AP as HP. It never infects or poisons.
N2Rule == After("N2") => side # "zombie" /\ LostHP
            /\ (side = "human" => ap = Max(before.ap - (before.hp - hp), 0) /\ poison = before.poison)
\* AP protects against G-1, the strike included, and is used up by it.
G1Rule == After("G1") /\ before.ap > 0 => Untouched /\ ap < before.ap
\* G-2 takes AP only. Without AP the human turns at once, but the last one never does.
G2Rule == After("G2") => IF before.ap > 0 THEN Untouched /\ ap < before.ap
                         ELSE IF before.others > 0 THEN side = "zombie" ELSE side # "zombie"
\* G-3 takes HP only, and the human dies instead of turning.
G3Rule == After("G3") => side # "zombie" /\ LostHP /\ (side = "human" => ap = before.ap)
\* AP protects against a normal zombie.
ZombieRule == After("Z") /\ before.ap > 0 => Untouched /\ ap < before.ap
\* No claw does anything before the zombies appear or after the round.
NoClawOutsideRound == hit.at = "done" /\ hit.who # "RPG" /\ before.mode = "none" => Untouched /\ ap = before.ap
\* After a hit the infection switch is what the mode set.
SwitchRestored == Idle => allow = (mode = "multi")
\* No hit leaves anything behind for the next one.
NothingLeftOver == Idle => claw = NoClaw /\ pierced = NoPierce

\* After the round nobody gets hurt, turns or dies any more.
NoRocketAfterRound == hit.at = "done" /\ hit.who = "RPG" /\ before.mode = "none" => Untouched /\ ap = before.ap
NoGrenadeAfterRound == fate.by = "grenade" => fate.mode # "none"
NoPoisonDeathAfterRound == fate.by \in {"poison", "G-3 poison"} => fate.mode # "none"
\* Who G-3 clawed never turns, also not later from the poison of that claw.
G3PoisonNeverTurns == ~(fate.what = "turned" /\ fate.by = "G-3 poison")
=============================================================================
