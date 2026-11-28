# Roadmap

The game is built in phases. Each phase ends at a gate: one concrete question that must
be answered yes before the next phase begins. The order puts the risk first: the body
model is new and the rest of the game depends on it.

## Phase 0: Skeleton

A game folder on Minetest Game's world. All Minetest Game crafting recipes cleared;
tree trunks cannot be dug by hand; Exile's crafting mod in place of the crafting grid,
with a crafting spot and a few recipes (grass to cord, flint to flake). Day length 40
minutes (`time_speed = 36`). The repo is linked into the Luanti snap's `games` folder
if Luanti follows the link, otherwise copied by a sync script.

*Gate:* in a new world you cannot punch a tree, and you can make cord and a flake knife.

*Status: built; the gate's play test is the user's.* `tools/check_game.sh` checks the
rules in a headless Luanti server (13 checks; breaking the trunk rule or the flake's
need for a rock makes them fail). Luanti follows the link from the snap's `games`
folder, so no sync script is needed. Three choices beyond the plan:
- Minetest Game's mods are copied into `mods/mtg` unchanged (19 of them); those that
  only add things made at the grid, or that break survival (TNT, carts, sethome,
  dungeon loot), are left out.
- Knapping needs a rock, kept, as principle 2 says ("a rock hammers and knaps"). The
  crafting mod used up everything in a recipe, so it gained `tools`: needed but not
  used up. Rocks come from gravel, where flint already does.
- Recipes cite FM 21-76: cordage p. 127 (grass passes its test; inner bark and sinew are
  its first choices), the flake pp. 122-123. Amounts are game choices.

After the user's first play (2026-11-27): rocks and flint lie loose, as in Exile, and
gravel gives only gravel; boulders break into rocks; sticks from leaves, bush stems and
dead shrubs; a stick is a digging stick; Exile's scratcher and its symbols; one flake
per flint (tools do not stack); Survive's icon; author Dan McNeill.

## Phase 1: The body model, outside the game

**1a. Port (done in 0.0.1).** The two-node model of Gagge et al. (1986), in pure Lua,
checked against pythermalcomfort.

**1b. Survival extensions.** What the comfort model leaves out:
- wet clothing: insulation lost, and heat taken by evaporation from the clothes;
- immersion: water's much larger heat transfer coefficient, for the part of the body
  that is in it;
- ground contact when lying or sitting, through whatever bedding there is;
- rain wetting clothing; drying by wind and fire;
- a limit on shivering (the comfort model's term is unbounded);
- steps shorter than a minute where heat flows are large (water), for stability;
- body water and energy accounts from the same flows.

Each extension cites its source. Validation uses published figures not used to set
any parameter: cold-water survival times, the onset of thirst at about 2% dehydration
(FM 21-76, p. 17), and the orders of magnitude of the "rule of threes". Where a
parameter has to be fitted, it is fitted to one data set and checked on another.

*Status: done, to the standard the game needs.* The user (2026-11-27): "a fairly
simple, playable model ... a 'reasonable' model that took account of cold water as
opposed to cold air ... and wet skin/clothes ... it doesn't have to be perfect."

Gagge's comfort model failed in cold water (the core held), and so did JOS-3; both
put shivering heat straight into the deep core. The model is two segments that store
heat, core (head, neck, trunk) and limbs, each with a skin that stores none, heat
leaving each skin through resistances to air, water or ground, and clothing as
insulation per segment. Anatomy and tissue values are JOS-3's, added up by
`tools/derive_params.py`; trunk muscle heat is split between core and skin by JOS-3's
own layer conductances (75% outward); skin blood flow, sweating and shivering follow
Gagge. End points: limbs fail (muscle below 28 °C) and blackout (core below 30 °C).

One value was chosen against the checks: clothing under water keeps 15% of its
insulation (wet clothing in air keeps 20%); of 0.2, 0.15, 0.1 and 0.05, only 0.15
met them all. Results (`tools/validate_body.py`):
- core falls 2.5, 3.5 and 3.8 °C in 1, 2 and 6 h at 5, 10 and 15 °C (target about
  2-3 °C); limbs fail at 1.4, 2.4 and 7.1 h (accident times 1, 2 and 6 h);
- water is worse than air: soaked at 10 °C, limbs fail after 2.4 h in water and 2.6 h
  in a 5 m/s wind; much later in calm air;
- energy balance to 1e-11 W; shivering within 4.9 x resting; wet, wind and less
  clothing each make things worse.

Accepted differences: in cool air the skin is warmer and the core cools faster than
in Gagge's model (`tools/test_body.py` reports them); shivering never tires (needs
the energy stock, Phase 2); there is no hands node, so no numb-hands end point.

**1c. Balance sheet.** From the model: how long a person lasts doing nothing, by
season, weather and starting condition. These are the first balance targets. A
first table is in `tools/validate_body.py` (part E): standing still at 5 °C, soaked,
in a 5 m/s wind, the limbs fail after 1.2 h in a single layer (0.5 clo) and 1.8 h in
1.0 clo. For that to last about 12 game hours, the heat clock would run at about 0.1
to 0.15 body minutes per game minute.

*Gate:* the model reproduces the validation figures within stated tolerances, and the
do-nothing times differ between starting conditions by plausible margins.

## Time: one physics, one clock per stock

The body model runs in real-world (body) time. Game time is compressed (a 40-minute
day), and the stocks need different compressions to be playable, so each stock adds
up its rates on its own clock. Rates within a stock keep their physical proportions.
The user's targets (2026-11-27):

| Stock | Real world | In the game | Body time per game minute |
|---|---|---|---|
| Heat (harsh exposure) | about 3 h | about 12 game hours | about 0.25 |
| Water | about 3 days | about 2 game days | about 1.5 |
| Food | about 3 weeks | about 1 game week | about 3 |
| Air | about 3 minutes | 1-2 real minutes | Luanti's own breath |

The real-world column is the "rule of threes", a rule of thumb; once the model is
validated, the heat clock is set from the model's own time to incapacitation in the
reference harsh condition, so that it maps to about 12 game hours.

## Phase 2: The body in the game

The model running per player on game time, with a HUD that shows the heat budget by
cause ("losing 180 W: wind 90, wet shirt 60, ground 30; fire +120"). Air temperature,
wind, rain and water temperature from a climate field (Exile's, rewritten for
Minetest Game's nodes and biomes). The three starting conditions, with their clothing
and kit.

*Status: begun (2026-11-27), at the user's request after the first play.* Done: the
model runs per player on the heat clock; a first climate (air from the biome's heat,
height and time of day; wind in the open; water at the mean air temperature, at least
0.5 °C); immersion by depth and clothes that soak and dry; activity from movement and
digging (Compendium of Physical Activities), and 1 met in water whether swimming or
floating (the user: no difference needed); the display; failing limbs slow you,
blackout kills. Not yet: the starting conditions (everyone wears 0.61 clo), Exile's
climate (seasons, weather, rain), and an energy stock, without which shivering never
tires and dry cold never disables.

**2b. Energy and stamina** (the user, 2026-11-28; design, not yet built). At least two
reserves, on different time scales, because a single one fails as Exile's did: once it
ran down, you could not rest a little and walk on.
- *Wind* (fast fibres; the work that cannot be sustained): drains when work goes above
  what the body can keep up (the critical power model, Monod and Scherrer 1965; its
  W' balance, Skiba et al. 2012) and comes back after a short rest, in real minutes.
  Jumping and climbing draw on it most: lifting the body one block is about
  74 kg x 9.81 m/s2 x 1 m, some 0.7 kJ of work and about 3 kJ of metabolism at 25%
  efficiency, every jump.
- *Glycogen* (muscle and liver, about 2,000 kcal): drains with all work above rest,
  shivering included, and is refilled by food. When it runs low you are tired: slower,
  weaker, and shivering fades, so a cold night finally wears you down. Balance target
  (the user): walking on flat ground through the daylight half of a game day makes you
  tired. Walking uphill or downhill tires you sooner (energy cost of walking by grade,
  Pandolf et al. 1977; a correction for downhill to be sourced).
- *Fat (and muscle)*: the food stock, on the food clock (about a game week).
Health (hit points) stays for injury (Phase 5).

**2c. Movement.** Exile's half-blocks (naturalslopeslib, LGPL 2.1+): terrain edges
become slopes, so that you walk up gentle ground instead of jumping all the time;
jumping costs wind (2b), another reason to avoid it.

*Gate (the fun test):* one cold, wet night. Prepared, you get through it with little
effort; partly prepared, only with shelter or fire; unprepared, only with skill and
some luck. In every case the HUD tells you why you are cold.

## Phase 3: Fire and shelter

Fire by flint and steel and by bow drill; tinder, kindling and fuel that can be wet or
dry; the fire's radiant heat into the body model. Debris shelters and lean-tos as
structures the shelter check recognises; bedding as insulation from the ground.

*Gate:* a fire and a shelter each change the night's heat budget by amounts the
sources support.

## Phase 4: Water, food and animals

Water sources that differ in risk (flowing, stagnant, rain) and ways to make it safe
(boiling, in a pot or with hot stones in a bark or hide container, if the manuals
support it). Foraging from Minetest Game's plants with properties from the manuals.
Animals on Exile's ecosystem (populations spawn once and must breed to recover) with
real species, catchable the ways the manuals describe: snares on runs, birds at roost,
fish in shallow traps. Cooking.

*Gate:* a player who forages and traps sensibly can feed themselves; one who doesn't,
can't.

## Phase 5: Injury and illness

Sprains from falls and from moving fast over rough ground or in the dark; cuts from
knapping and from animals, which may be infected unless cleaned and dressed. Illness
with causes: untreated water, raw or spoiled meat, infected wounds, each with onset,
course and treatment. Rates from the sources where they exist; game choices marked as
such where they don't.

*Gate:* every illness a player suffers can be traced to something they did.

## Phase 6: Breadth

The rest of the materials and their uses: bones, feathers, sinew, hide, bark; snares,
spears, containers; clothing with insulation values. Clay and pots are kept but are not
central.

Inventory as in Exile (the user, 2026-11-28): a small main inventory; stack sizes by
bulk, so that big, heavy things (soil, boulders) do not stack and small things stack
far (Exile: bulky 2, medium 24, light 288); a belt pouch, a fanny pack or a backpack
adds some room.

## Phase 7: Balance and release

Playtesting against the balance sheet; a README for players; release on GitHub and
ContentDB.

## Deferred

- **Rain and seasons.** Later (the user, 2026-11-28), with Exile's climate.
- **Biome layout.** Minetest Game's biomes sit side by side with little regard for how
  climates grade into each other; the layout may be adjusted later.

- **Direction finding.** The user, 2026-11-27: it is easier to stay oriented in the
  game than in the real world, so it is not a priority.
- **Celestial navigation.** A separate project, if any.

## Open questions

- **Time compression.** With a 40-minute day, an eight-hour night lasts about 13 real minutes
  and travel feels slow against the clock. To be judged in Phase 2.
- **Density of materials.** How far apart water, stone, fibre and fuel should be, so
  that the game is hard without being a chore.
- **Animal models.** Exile's creatures are invented; bodies for real species must come
  from compatibly licensed mods, checked file by file.
- **Hands and feet.** Frostbite needs local skin temperatures. pythermalcomfort's
  JOS-3 (a multi-segment model) can serve as a reference for a simple extremity index.

## Settled

- **Name:** Stay Alive.
- **Licence:** GPLv3 (copying Exile's code requires it).
- **Base:** Minetest Game's world with Exile's systems, not an Exile fork. Minetest
  Game's plants are real species; Exile's are invented.
- **Day length:** 40 minutes.
- **Repo:** `~/Projects/stay_alive`, linked or copied into the snap's `games` folder.
- **Tools:** defined by properties, not by a tech tree.
