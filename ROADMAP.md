# Roadmap

The game is built in phases. Each phase ends at a gate: one concrete question that must
be answered yes before the next phase begins. The order puts the risk first: the body
model is new and the rest of the game depends on it.

Trade-offs (the user, 2026-12-02): nearly everything should cost something besides the
slot it takes. Large or bulky things are tiring to carry; a heavy pack costs energy and
raises the risk of a fall (2b, Phase 5), which the walking stick lowers; shoelaces used
as cord loosen the shoes (Phase 5, loose shoes). The user (2026-12-02): the trade-off
should come in play rather than from a limit on what you may pick: carrying heavy,
bulky things should cost energy, walking and above all climbing (load carriage: the
cost grows with the mass moved, body and load; the items would need masses), and they
should not stack. Built 2026-12-04 (the user: "heavy/bulky items don't stack", as in
Exile; then "stack sizes of just 1, 8 and 16"): blocks of earth, sand, clay, gravel,
snow, ice and rock, logs, planks and mats are one to a slot; leaves, a layer of snow,
other things set down as nodes (plants, saplings, rocks, apples), sticks, hafts, flint,
sharpening stones and lumps of ore 8 (the user's list; lumps of clay with them, my
choice); the rest 16 (`mods/sa_world/stacks.lua`). Tried first the same day: 1, 24 and
99, with leaves 6 and a layer of snow 4; the user found 24 too many for hafts, stones
and flint.

## Next (2026-12-21)

After two reviews (Codex; DeepSeek) and the user's answer: "let's modify the plan to
build removable clothing and overheating next".

1. **Removable clothing** (built 2026-12-22; the user: "use the character style tab from
   'inventory' similar to Exile"): `mods/sa_clothing`. Slots and a picture of the
   character, as in Exile; garments one of a kind. Each garment's insulation, on each of
   JOS-3's seventeen parts, is the difference between two measured ensembles, and the
   kits' garments add up to their ensembles (core and limbs within 5%, the whole within
   10%); that layers simply add is a simplification. The clothes' water stays one stock,
   divided by how much cloth each garment is. Pictures drawn by `tools/draw_clothing.py`
   on Minetest Game's character. A life saved before is dressed in the kit it began with.
   Not yet: sweat soaking the clothes, the hood up or
   down, shoes off (cold feet, cuts), clothes made in the wild.
2. **Overheating** (built 2026-12-22): from the core's temperature, overheating at 38.5
   C, heat exhaustion at 39.5, heatstroke at 40.5 (FM 3-05.70, 4-106), which kills as
   blacking out from cold does; full speed up to 39 C, half at 40.5. Walking at 20 C in
   the winter kit: overheating after 6.3 game hours, heatstroke after 13.5; at 10 C,
   overheating after 10.9 and no heatstroke in a day; standing at 20 C, never. Without
   the jacket and gloves, never at 20 C; at 30 C, after 10.6.
3. **The heat of work** (built 2026-12-22): climbing, running and hard work with the arms
   had put their whole heat into the body on the heat clock, where walking puts 0.21 of
   its, and so warmed some five times as much for the same fuel. Now by game time, as
   the reserve burns it; a check that heat and fuel agree.
4. **Wet things and laying them down** (built 2026-12-22; the user: "Deep water should
   wet the lighter"). The lighter had gone by the wetness of the clothes worn, so that dry
   clothes put on after a swim made it work. Now it is wet or dry itself; clothes carried
   stay dry until there is a pack, waterproof or not (the user: "Eventually, we'll make the
   inventory a backpack"). Laid down, things are nodes (`mods/sa_world/laid.lua`) and do
   not vanish. How fast clothes dry there is a wet surface's heat balance (Penman), with
   the body model's coefficients. Measured in the game on 2026-12-27 (9 C, fair weather,
   soaked): jeans dry in 7 game hours a square off a fire, in 3 beside it, where they then
   catch, in some 12 without one; a down jacket, which could hold 6.7 kg of water, would have taken
   some 55 a square off and 95 without a fire (from its first 8 hours). The user's playtest found clothes burning like wood: they leave ash now,
   and no longer catch while wet. The user, the same day: soaked clothes stay soaked while
   worn, and are wrung out to wet, no drier, whenever they come into the inventory. Wrung
   to two fifths of what it can hold (game choice; no figure found), the jacket takes some
   16 game hours a square off and 29 without a fire. Clothes had held water by the warmth of
   the whole outfit, which is not the sum of its garments', so that putting them on one by
   one lost water; now by their cloth, 1.5 kg a clo, about what each kit held before. What a
   garment holds still goes by its insulation, not its material, as the user would rather.
5. **What is felt, not numbers** (built 2026-12-22; `mods/sa_body/felt.lua`). The user:
   mild thirst earlier than the manual's 2%, and no mention of urine; the false feeling of
   warmth. Numbers on request (`/numbers`), to compare in a playtest. Later, perhaps:
   breathing heard rather than read.
6. **Play two starts past the first night** by the signs alone, one by a pond rich in lilies and one with
   little water or food near: do weather, supplies and the local catch still make you
   change plans?
7. Then carrying weight (Trade-offs, above), and after it choosing your own kit at the
   start, with the biome in view (the user, 2026-12-22): while weight costs nothing, the
   best choice is everything.

*The order of needs* (the user, 2026-12-21: "air to breathe, temperature control, water,
food"; then "The water target is 2-3 game days. The fasting target is 5-7 game days").
Built the same day. Even with water back on game time, thirst took 3.5 game days where
hunger took 4.5, and in the cold hunger came first. Losing water faster would have meant
drinking more often, so instead the body's store of water is 0.6 of the real one
(`F.STORE`), as its fat already was a fraction, and the fat is some 12,800 kcal
(`E.FAST_DAYS` 6.6, from 5.4). Litres and kcal lost, drunk and eaten keep their real
values. Game days to death with neither, in jumper and jeans, sleeping eight hours:

| | Thirst | Hunger |
|---|---|---|
| 22 C (comfortable), four hours' walking | 2.5 | 5.5 |
| 22 C, none | 3.9 | 6.9 |
| 22 C, eight hours | 1.8 | 4.6 |
| 8 C, none (shivering) | 3.4 | 3.9 |
| 8 C, eight hours | 3.2 | 3.6 |

The targets are met by the four-hour day; the others are the spread about it. The price:
the stages of thirst come sooner too: on the four-hour day, with nothing to drink, thirsty
after 0.4 of a game day (some 16 real minutes), weak after 0.7 (30), a crawl after 1.6.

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
in Gagge's model (`tools/test_body.py` reports them); in the model alone shivering
never tires (in the game the reserve of 2b tires it); there is no hands node, so no
numb-hands end point.

Controls and skins solved together (2026-12-04). The skins store no heat and are
solved each step, but skin blood flow, sweating and shivering were taken from the
last step's skin temperature. Where that loop's gain exceeds one, the two settled
into a swing from step to step: in moderate cold, shivering flipped between about 50
and 420 W every real second (the user saw the heat flows swing between two values).
It was not harmless on average: standing still on a clear grassland night, partly
prepared, the core ended 0.5 C colder and shivering cost 30% more of the reserve,
and a shivering under 20 W on every other step let the reserve refill. Now the mean
skin temperature that the controls, acting on it, lead to is found each step (regula
falsi), and shivering holds steady. The validation figures above are unchanged; the
comparison with Gagge moves by 0.01 C at most; lying on the ground the loop is damped,
so the user's night on a mat hardly changes. A step costs about six times as much
(under a millisecond).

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

These were the first targets; what is built now is at the end of this section.

| Stock | Real world | In the game | Body time per game minute |
|---|---|---|---|
| Heat (harsh exposure) | about 3 h | about 12 game hours | about 0.25 |
| Water | about 3 days | about 2 game days | about 1.5 |
| Food | about 3 weeks | about 1 game week | about 3 |
| Air | about 3 minutes | 1-2 real minutes | Luanti's own breath |

The real-world column is the "rule of threes", a rule of thumb; once the model is
validated, the heat clock is set from the model's own time to incapacitation in the
reference harsh condition, so that it maps to about 12 game hours.

Rescaled (the user, 2026-12-01: a scale through air and water, the two anchors in
real minutes; the rule of threes is bare survival, and one blacks out or cannot move
before it). A straight line on a logarithmic scale through air (3 minutes, 2 real
minutes) and water (3 days, 2 game days, 80 real minutes) puts 3 hours at 16 real
minutes, 9.6 game hours, and 3 weeks at 5.4 game days; a straight line on an ordinary
scale would give 3.1 game hours and 13.7 game days, far from the food target. For
death in the harsh reference (blackout at 2.0 body hours) to come at 9.6 game hours,
the heat clock would be 0.21 (now 0.15: 13.3 game hours). Cold water should be
quicker still: at 0.21 the model alone gives blackout in 1 C water at 8.4 game hours,
with the limbs failing at 4.7; drowning once the limbs fail in deep water would make
4.7 the end. Built (the user, 2026-12-01: cold water should be quicker than air;
fires burning and clothes drying faster in game time is fine, since logs are easy to
get): the heat clock is 0.21, so a log keeps a fire about seven game hours, and out
of your depth you drown when you cannot keep your head up (end of Phase 2).

Built now (2026-12-21), in body minutes per game minute: heat 0.21; water, the
reserve, fat, digestion and illness 1; wet clothes dry on game time; stamina and breath
run in real time. Heat and fuel agree on game time: over 12 game hours standing in the
cold, the fuel burnt equals the heat made, so the heat clock is the same as a body that
warms and cools 1/0.21 times as slowly.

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
digging (Compendium of Physical Activities); in water, 1 met for the body's heat,
swimming or floating (swimming's effort: below, end of Phase 2); the display; failing limbs slow you,
blackout kills. Not yet: Exile's climate (seasons, weather, rain).

Kit to come (the user, 2026-11-29): the prepared should also carry a lantern, cord, a
tarp or small tent for a lean-to, bedding (a sleeping pad or bag) and a walking stick;
the poncho is there (rain). Built (2026-11-30): cord, the tarp (a lean-to, after FM
21-76's poncho lean-to, pp. 39-40) and a foam sleeping pad; the lantern
(2026-12-03, below, "Light"); the walking stick waits for falls. Also to come (the user, 2026-12-02): a map
and compass, which can be Minetest Game's mapping kit (the minimap while it is carried,
`mods/mtg/map`), and a backpack (Phase 6, inventory); a watch (the time of day while
it is carried), and something to make water safe besides the steel bottle they can boil
it in: a filter or tablets ("a personal water filter such as Sawyer Mini filter or a
small bottle of Potable Aqua tablets", Fears, The Scouting Guide to Survival, 2018,
sec. 17; Phase 4). Fears carries foil in the same kit, for "a reflector for a fire"
among other uses (same section). Fish hooks, once there are fish (Phase 4; built 2026-12-12, four). Reach: about 1.4 m from the body, the eight squares
around the one you stand on (the user); Luanti measures from the eyes, so the hand
reaches the ground at their middles, 2.04 m from the eyes (`mods/sa_world`).

Starting conditions (2026-11-28): chosen at the start of each life (`mods/sa_start`).
The clothing is measured insulation, part by part on a manikin (Lee, Zhang and Arens,
CLIMA 2013), combined for the core and the limbs by `tools/derive_clothing.py`, which
checks that the same combination gives back each ensemble's measured whole-body value
(within 5%). Prepared: turtleneck, hooded down jacket, ski trousers, gloves (3.27 clo;
core 5.94, limbs 2.60). Partly prepared: T-shirt, long-sleeved shirt, jumper, jeans
(1.07; 1.58, 0.83). Unprepared: T-shirt and jeans (0.57; 0.76, 0.44). The plan's "a
single layer" for the partly prepared became a jumper over a shirt, so that the middle
condition differs from the last in clothing as well as in kit. Kit: steel axe, sheath
knife, flint and steel, steel bottle and 2,000 kcal of food; pocket knife and plastic
bottle; nothing. The fire steel, bottles and food have no use until fire (Phase 3),
water (Phase 4) and the energy stock (2b). Clothes cannot yet be taken off: in a warm
biome the prepared sweat in their down jacket (clothing becomes items in Phase 6).
Later, perhaps (the user, 2026-12-02): a list of things to pick from at the start,
instead of three fixed conditions, so that one can try different kinds of
preparedness. A limit on what may be picked (by weight or bulk) would keep each kit a
choice; the user (2026-12-02) would rather the cost came in play, from carrying
(Trade-offs, at the top).

Do-nothing times (`tools/validate_body.py`), soaked in 5 °C air with a 5 m/s wind: the
limbs fail after about 9 game hours unprepared and 13 partly prepared, never prepared;
in calm air, after 18 and 32 (from fresh, before the reserve of 2b runs down). Dry
cold now wears you down too (2b). The gate below cannot be judged until fire and
shelter (Phase 3) exist.

**2b. Energy and stamina** (the user, 2026-11-28; built the same day, `mods/sa_body/effort.lua`).
At least two reserves, on different time scales, because a single one fails as Exile's
did: once it ran down, you could not rest a little and walk on.
- *Stamina* (called wind at first; renamed, the user, so as not to be confused with
  the weather): the work above critical power (CP), the most the body can keep up. It drains
  above CP and comes back below it, in real time, with the time constant W'/(CP - P)
  (Skiba et al. 2015): about two minutes at rest. CP is 75% of VO2max (70-80% in
  healthy young people, Poole et al. 2016); VO2max 48 mL/kg/min, the median for men
  of 20-29 (FRIEND registry); W' 80 kJ of metabolism (game choice, about 20 kJ of work).
  Climbing a block costs 2.9 kJ (body lift at 25% efficiency, Margaria 1968), so a
  block a second takes your stamina in about 35 seconds. Without it you cannot jump.
- *Reserve* (energy for the day's work, about 2,000 kcal, the size of the body's
  glycogen; BioNumbers: 200-500 g): all metabolism above rest draws on it, shivering
  included, on its own clock of 1 body minute per game minute; it refills during
  light activity (under 3 METs, Ainsworth et al. 2011) while the body is not
  cold: not shivering (more than 20 W, as the HUD shows it), nor hypothermic (core
  below 35 C, where shivering fades as the core cools). A cold body is not resting
  (game choice, after the user found the reserve rising in the cold, 2026-11-30, and
  in icy water once the shivering had faded, 2026-12-01): lying down, nine tenths in
  eight hours; standing, at a quarter of that rate (game choices; the user,
  2026-11-29: rest is lying down). Below a quarter you are tired: slower (down to 0.4 of full speed)
  and your shivering weaker (down to 0.3 of its maximum); game choices, after "hunger
  and exhaustion can further compound the danger" (BSA Fieldbook, 2004, p. 84).
  Walking on the level from 06:00 leaves you tired at about 17:00 (the user's
  target). Climbing and descending are counted by height, once, as events: uphill
  at 25% efficiency and downhill at -120% (Margaria 1968), so a block down costs a
  fifth of a block up; descent steeper than 45 degrees is falling and costs nothing.
- *Fat*: the food stock (built 2026-12-05, Phase 4, "Food"). Metabolism up to resting
  draws on it, and the reserve refills from it.
Health (hit points) stays for injury (Phase 5).

Three departures from the plan, for reasons:
- The grade cost is by height climbed, not by Pandolf's grade term: the game's
  terrain is steps of a block, and its walking speed is about three times a real
  walk, but the energy of lifting the body a metre is the same at any speed.
- Real walking runs mostly on fat, not glycogen, so glycogen alone would not tire a
  walker in a day. The reserve is therefore energy for the day's work, as large as
  the glycogen store, drawn on by all work above rest; it refills with rest (later
  from the food stock), not only with food.
- Downhill: on gentle slopes real walking costs less than on the level (Minetti et
  al. 2002); a block-high step down is steep, and costs, but much less than a step
  up.

In a dry night in snow country (heat 0, -17 C at 03:00), standing, at heat clock 0.21:
unprepared, the reserve is gone by about 03:00, shivering weakens and the limbs fail
at about 04:30; partly prepared, the reserve lasts until about 06:00; prepared, it
keeps three quarters.

Work at a task (digging, chopping, prying a boulder loose) is 4 METs while the dig
key is held (Compendium: digging), so it costs energy by the time it takes, about 2
kcal of reserve a real second: a leaf or a rock very little, a block of tree trunk
(two seconds with a stone axe) about 4 kcal (the user, 2026-12-01: work should cost energy, not only time;
it does). Heavier work by material (chopping, prying) could cost more; not needed yet.

Paces on land (the user, 2026-12-02: sneak, walk and run, the run on E as the fast
swim is). The game's walk stands for a walk at 2.5 mph (3.0 METs); the Special key
runs at 1.6 times its speed, standing for a run at 4 mph (6.0 METs, Compendium); the
sneak key creeps at Luanti's crouch speed, about a third of a walk, standing for a
stroll under 2 mph (2.0 METs). Running costs the reserve 221 kcal a real minute
against walking's 92, 1.5 times as much for the distance, but stays under critical
power, so it does not take stamina; creeping is light activity, under 3 METs. Falls
when running over rough ground or in the dark: Phase 5.
Changed 2026-12-06 (the user: "Running doesn't drain stamina at all or seem to drain
reserve any faster than walking. Have running on flat land simply drain stamina more
or less like walking uphill. Running uphill or downhill will simply be the running
drain, plus the uphill or downhill drain"): besides its rate, each metre run on land
is an event, as a metre climbed is (E.run): about 1 kcal per kg per km, the cost of
running on the level whatever the speed (Margaria et al., "Energy cost of running",
J. Appl. Physiol. 18, 1963, as summarised; not read), what climbing a tenth of a
metre costs. At the run's 6.4 m a second that is about 2 kW, and with the run's rate
you are out of breath in some 48 s on the level (walking up a slope of one in six
takes 59 s, one in four 34 s); a slope's climb or descent adds to it. Then E only
walks until breath comes back (half of it in a minute and a half). A real minute's
running now costs the reserve about 250 kcal, against walking's 92.

**2c. Movement.** Exile's half-blocks (naturalslopeslib, LGPL 2.1+): terrain edges
become slopes, so that you walk up gentle ground instead of jumping all the time;
jumping costs stamina (2b), another reason to avoid it.

*Status: built (2026-11-28).* naturalslopeslib 1.5 (Karamel) is copied unchanged from
Exile into `mods/naturalslopeslib`; `mods/sa_world` gives slopes to Minetest Game's
soils, sands, gravel, snow and clay, with Exile's chance (20) and settings: shapes are
made when the map is generated, only where the ground is bare (air above), and not
later with time or digging. A slope drops what its full block drops. Its step is half
a block, under the player's step height (0.6), so you walk up without jumping; the
height still costs stamina as climbing does. Stone has no slopes, as in Exile. In the
checks' world (seed 1), 3,697 slopes in a 160 x 160 area.

Rain (2026-11-29, `mods/sa_body/weather.lua`; brought forward from the deferred list
to make the gate's wet night fair). It rains when Minetest Game's cloud noise is high,
so rain and clouds agree: about one hour in ten, in spells of some five game hours,
light to heavy (to 10 mm/h; AMS classes), none in dry biomes, snow below 0 C (which
does not wet clothing yet). Rain reaches the clothes on the body's top and, carried by
the wind at the body, on its side (drops fall at about 6.5 m/s, Gunn and Kinzer 1949);
a roof keeps it off. The prepared wear a poncho over their clothes, keeping out nine
tenths of it (game choice). The sky darkens, and rain or snow falls around you.

The gate's night, from the model on the game's clocks (grassland, about 4 C at night,
dry at 18:00, moderate rain all night): prepared, in the open, clothes 3% wet and core
36.7 C at 08:00; partly prepared, in the open, clothes 70% wet, limbs stiff (31.6 C),
core 35.3 C, reserve 28%, and in a lean-to on bedding core 36.2 C, reserve 97%;
unprepared, in the open, core 32.8 C and limbs nearly failing (28.3 C), reserve gone,
and in a lean-to on bedding core 36.0 C. That is the gate's shape; play decides. The
roof's help includes the climate's stand-in (cover keeps the daily mean temperature),
replaced on 2026-12-03 by the night sky (Phase 2, "The night sky", below).

*Gate (the fun test):* one cold, wet night. Prepared, you get through it with little
effort; partly prepared, only with shelter or fire; unprepared, only with skill and
some luck. In every case the HUD tells you why you are cold.

Played (the user, 2026-12-03): the first night is easily survived, even unprepared,
unless you start in the middle of the taiga; even there it can be done, now that
shoelaces serve as cord (there is no grass for cord to lash an axe head). Easier
than the gate asks of the unprepared, though the gate's night is a wet one, and most
first nights are dry. See Open questions, "An easy first night".
Played again (the user, 2026-12-04, after the night sky): unprepared in grassland,
on a grass mat, no fire, air 5-8 C under a clear sky: survived with mild hypothermia
(core 35.2 C), shivering all night, the reserve gone by morning. The user: "I think
that level of survival is fine." It fits the manuals: "a naked man exposed to still
air at or about 0 degrees C (32 degrees F) can maintain a heat balance if he shivers
as hard as he can. However, he can't shiver forever" (The Official U.S. Army Survival
Handbook, Larsen ed., 2017, ch. 15); the model alone, naked at 0 C in still air,
settles at a core of 34.3 C shivering near its limit, and fails in a 0.5 m/s breeze.
From a full reserve the model keeps some 890 kcal of it through the user's night;
the user began it tired, and tiredness caps shivering ("Shivering ... also causes
fatigue that, in turn, leads to a drop in body temperature", same chapter). Without
the mat the limbs reach 27.9 C, failing, by 07:00.

The night sky (built 2026-12-03, the user: "if you can do it"; most nights clear,
though perhaps more rain than in life). Cloud cover from Minetest Game's cloud
noise: clear below 0.6, about three hours in five, thickening to overcast where it
rains, thinner where the biome is dry; the clouds drawn show it. By night, under
open sky, a share of the body's surroundings (half standing, 0.6 lying, from the
view factor (1 + cos phi)/2) is the sky, at Lienhard's clear-sky temperature (A
Heat Transfer Textbook, 6th ed., eq. 10.59, p. 597: from the dew point and the hour;
"usually ... between 5 and 30 K below the ground level air temperature"), clouds
bringing it up to the air's. A roof, a tarp or a forest canopy keeps it off. By
day the sun is left out, and so is the sky. The HUD names the sky ("clear sky",
"some cloud", "overcast") and its loss ("sky N W"). The old stand-in, cover keeping
the daily mean air, is gone: the daily swing reaches wherever the outside air does,
scaled by how open the place is around (a lean-to most of the way, a cave not at
all). Dry grassland night, unprepared, lying on bedding, reserve at 08:00: open
and clear 36%, open and overcast 46% (as the open was before), lean-to 52% (74%
under the old stand-in, which made any roof warm). So the clear sky makes the open
colder, but a lean-to alone is now worth less than before: in still air, a roof
open in front keeps off the sky, the rain and some wind, not the cold air. What
makes a shelter warm, an enclosed space that holds the body's heat and a fire's
(debris hut, closed lean-to), is the closed-space model (Phase 3, "Fire and the
body": the closed space; the user, 2026-12-02: in the plan, not now).

Swimming (the user, 2026-12-01): slower than walking and harder work, using stamina;
the jump key keeps your head up, and not being able to "jump" means sinking and
drowning. Built the same day: in water to the neck you move at about half walking
speed. Out of your depth (water over the head, or at the neck with nothing
underfoot), moving was swimming at 12.5 METs of effort, as a rate.
Rebuilt 2026-12-02, after the user found stamina still recovering while swimming:
holding the jump key, Luanti lifts a swimmer until the feet are near the surface and
lets them bob above it (`src/client/localplayer.cpp`), so the body's water samples read
knee deep or dry, and the swimmer was charged as walking and cooled as a wader. Now
out of your depth means the water where you are is two nodes deep or more (in one
you stand waist deep), looked for at the feet or just under them, and there the body is
in the water to the neck. The user, the same day: moving in water, swimming or wading,
should cost about what walking uphill does, and a push of the jump key to keep your
head up what a jump does on land. So moving in water to the waist or deeper is
charged by the metre, as climbing is by the block: 12.5 METs at a crawl of 0.76 m/s (a
crawl at about 50 yards a minute is 8.3 in a swimsuit, Compendium; clothed swimming
takes about 1.4-1.8 times the energy, from search summaries of a study, not read),
less the walking counted as the activity; at the game's 2 nodes a second, about 2.2
kW above walking, as climbing a block every 1.3 seconds is. Rising in water is charged
as climbing. A fresh swimmer in icy water is out of stamina in about 47 s (climbing a
block a second, 34 s), and a minute's swimming takes about 180 kcal of the reserve
(was about 500), against 92 walking. Keeping still costs little
("Floating on your back takes the least energy", FM 21-76, p. 164); in Luanti you
sink slowly unless you push up, so you rest between pushes.
Without stamina, or with failing limbs, you cannot keep your head up: you sink (drawn
down at a node a second, since Luanti lets a player holding the jump key hover), and
Luanti's breath and drowning do the rest. Floating in 1 °C water, partly prepared,
the limbs fail and you drown at about 4.7 game hours; in harsh air, blackout comes at
about 9.5.

The user's play (2026-12-02): swimming now drains stamina; out into deep water a
clothed swimmer lasts at least 30 seconds and what looks like 50 m, pushing up only
now and then; perhaps more than an expert would need, but the character is clothed
and no expert. Two paces wanted: a fairly fast one for a clothed amateur, about 180
kcal of the reserve a real minute (the cost then), and a slow one at about 90. The
sneak key cannot be the slow pace: in water Luanti makes it a dive
(`src/client/localplayer.cpp`: sneak in liquid sets a downward speed and does not slow
you). Built the same day (the user: the fast pace on E, the key for fast movement):
the Special key (aux1, E by default), which Luanti leaves to the game for a player not
in fast mode, holds the fast pace; without it you swim at half of it (`W.pace`, set as
Luanti's walking speed, which in water is the swimming speed, along and up). Water's
drag rises as the square of speed, so its power as the cube: a metre at half pace
costs a quarter as much (`E.swim`), and swimming's rate above floating, walking's at
the fast pace, an eighth (`W.activity_met`). In icy water a real minute takes 180
kcal of the reserve at the fast pace, 86 at the slow, 73 floating; the fast pace runs
stamina out in 47 s, the slow one can be kept up. In fast mode (the J key) with the
`fast` privilege E is Luanti's own fast move; a single player does not have that
privilege unless granted it.
The user's play (2026-12-03): the slow swim is right (it drains the reserve slowly,
mostly by the pushes up); E works held with a direction key (a run measured at 6.4
nodes a second, 1.6 times the walk). But E ran on with no stamina left, even uphill:
fixed the same day, out of breath (the stamina a block's climb takes, as for a jump)
E neither runs nor swims fast. On the flat a run is below critical power and costs
only the reserve; uphill, the climb spends stamina, and once it is gone you walk
until it comes back. (Since 2026-12-06 a run on the flat takes stamina too: above.)

Heading (the user, 2026-12-03: every direction went at the same speed). Built: on
land, backward at 0.6 of forward and sideways at 0.4 (young adults chose 0.83 m/s
backward against 1.38 forward, an abstract in Innovation in Aging, 2023; 0.575 m/s
sideways, Handford and Srinivasan, Biology Letters, 2014, known from search
summaries), running and sneaking alike; a forward diagonal goes at full speed. The
cost stays by time, so a metre backward or sideways costs more (sideways 2.5 times
forward; the study found over three). In water the heading is not applied.
A float or a raft, perhaps (the user: a maybe).

Swimming's heat goes into the water, not the body (game choice): the body model sees
floating. Charged to the model as work, a swimmer would stay warm in icy water, since
the limbs, one node with the legs, keep the work's heat and the work's blood flow
carries it to the core: the reverse of "Remain still and assume the fetal position to
help you retain body heat" (FM 21-76, p. 165) and of measurements (swimming cools
faster than holding still, Hayward et al. 1975; in cold water the arms fail first,
Tipton et al. 1999; both from memory, to be checked; clothed swimmers in 12 °C water
gave up exhausted before they were hypothermic, Bowes et al. 2016, from search
summaries). The fix in the model would be the arms as a node of their own; declined
(the user, 2026-12-01: the effort system is already near too detailed). Known limit,
on land too: while you work, the model's limbs stay warm and do not fail, as the
legs' work keeps the lumped limbs warm (walking soaked in the harsh reference, the
limbs never fail; blackout comes a little later than standing).

## Phase 3: Fire and shelter

Fire by flint and steel and by bow drill; tinder, kindling and fuel that can be wet or
dry; the fire's radiant heat into the body model. Debris shelters and lean-tos as
structures the shelter check recognises; bedding as insulation from the ground.

Fire is built, not struck into the world (the user, 2026-11-28): a spark or an ember
lights only tinder, never a block of wood. You make a fire stack from grass (tinder)
and sticks (kindling), light it, and feed it fuel; Minetest Game's flint and steel,
which sets any flammable node alight, is not used.

Things made from sticks (the user, 2026-11-28): a sharpened digging stick (any stick
digs now), a hand drill fire kit, and a bow drill (with cord); later spears, snare
parts and shelter frames (Phase 6). Each from the manuals' descriptions.

No saplings (the user, 2026-11-29): leaves and bushes drop none. Gardening, if at
all, later and more like Exile's.

Wet and dry (the user, 2026-11-29, to explore): Exile's mechanic, at least for items.
A fire put out with water leaves wet wood that will not burn, or even puts a fire out;
put out with earth, its wood can be fed to a fire. Exile keeps wetness in nodes (wet
soils and sands, spread from water, drying over time; wet ground and rain put fires
out). The user also found dry grass and a dry shrub beside a fire do not catch: fire
spread is not built yet (below).

Built (2026-11-29, `mods/sa_fire`): fire spreads by kind (tinder, dead wood, pine,
green; upward faster); wetness for places (beside water; in the open in rain and six
game hours after) stops catching and lighting; rain costs an open fire wood and puts
out a small one, leaving it wet; wet wood smothers a smaller fire. Carried things were
as wet as the clothes (2026-11-29) until the user found that after a swim no fire could
be made (2026-12-01): what you carry now stays dry, and a thing is wet by where it is;
a fire put out wet stays wet, carried or not. Later, perhaps: carried things soaked
by going into water with them, not by being picked up afterwards (each stack would
carry its wetness: wet and dry ones would not stack, and crafting would pass wetness
on). Clothes dry slowly, by a fire too: soaked, half dry after 12 to 15
game hours (T-shirt and jeans) or 25 to 33 (partly prepared) under a lean-to at 9 C,
the fire one metre away saving about a fifth (the model, on the heat clock), which the
manual bears out: "drying your clothing may become a major problem ... You may even
be able to dry each item by holding it before an open fire" (FM 21-76, p. 148). Keep
dry. Still to come: things left out in rain as items, drying by a fire,
a waterproof bag for tinder (the prepared kit?), and water poured from a container
(Phase 4). Wet soils, as Exile's, if at all.
Play-test (the user, 2026-12-09): clothes and wet fires "still seem to require quite a
lot of time to dry even when quite close to a fire (and wet clothes should even
eventually dry just from body heat)"; kindling wet in the rain "apparently drys
immediately in inventory". Measured: soaked, standing in mild air, nine tenths dry
after 53 real minutes (unprepared, 1.1 kg of water), 129 (partly, 2.1 kg) and 444
(prepared, 6.5 kg, eleven game days); a fire a metre off saved a third to a half.
Clothing water is now a stock of its own on game time, as body fluids are, not on
the heat clock: some five times as fast, the fire's share unchanged (partly
dressed, more than half dry in six game hours). A fire stack or a fire taken up wet
where it lay (beside water, on wet earth, in rain or after it) keeps its wetness for
the time left; beside a burning fire a wet thing dries six times as fast across a
face, half that across an edge (game choice). The water clothes hold, 2 kg a clo
soaked, is unchanged; wringing them out, and drying them off the body by a fire
("You may even be able to dry each item by holding it before an open fire", FM 21-76,
p. 148), wait for clothes that can be taken off.

Putting fires out (the user, 2026-11-29: "I really like Exile's mechanic"): a fire is
not dug, and a stick or almost anything else does not put it out; struck with earth it
goes out and keeps its unburnt wood, to be relit or carried; burnt out, it leaves ash
("work sand or dirt into the coals", Birkby, The Boy Scout Handbook, 1990, p. 93).
Water puts it out too: flowing water now; poured water with containers (Phase 4).
Later, from Exile: a fire without air smoulders into charcoal; ash for lye and soil.

Fire as danger (the user, 2026-11-29): a fire should catch what is beside it, and
fire should be dangerous as well as useful. Woods differ, though they must be grouped
into a few kinds: dead wood and litter catch easily; a live broadleaf tree takes a lot
of heat; a pine, resinous, may catch even live. A fire beside a dead log should light
it; a fire in a pine wood can run.

Flammability (the user, 2026-12-01; built the same day): one number from -1 to 1 for
whatever touches a burning fire. At 1, any touch, even a corner, catches at once
(tinder, a fire stack, charred wood: a fire put out); between, across a face, in a
minute times (1 - f)/f (dead wood 1/2, pine 1/4, green 1/20); at 0 nothing (rock,
earth, anything wet); below 0 the fire goes out by the same rule, water (-1) at once.
Some things change at a fire's touch: snow (-1/2) melts away and ice (-1/6) melts to
water as they put it out ("make a platform on which to build the fire so that melting
snow will not extinguish it", FM 21-76, p. 201). Earth lying there is 0; heaped on a
fire (struck with it) it smothers it, an act rather than a touch. Fires cannot stand
on water: a fire stack needs solid ground. Not built: sparks setting tinder alight two
squares off (the user asked); the manual's "Clear a circle at least 1 meter in
diameter so there is little chance of the fire spreading" (p. 64) says one cleared
square is enough, so contact stays the rule.

Wood for fire drills (the user, 2026-11-29): FM 3-05.70 (para. 7-29) asks for a
seasoned hardwood drill and a seasoned softwood fire board; Canterbury (ch. 6) says the
spindle and board should generally be of the same wood, soft enough to take a
thumbnail's mark, with a harder handhold. The user: at least one piece softwood,
above all the hearth board, the other the same or somewhat harder; probably not a
difference by species, only soft against hard.

Sticks from logs (the user, 2026-11-28): a log split into sticks and kindling with an
axe, or with a sheath knife struck on the spine with a baton ("batoning"; Canterbury,
*Bushcraft 101*, 2014, ch. 2, "Batoning"), not with a pocket knife.

Knives by what they can do (the user asked what the pocket knife is for):
- *Fine cutting* (flint flake, pocket knife, sheath knife): carving notches, fire-kit
  parts and trap triggers, shaving tinder, cutting cord, cleaning fish and small game.
  The jackknife is the tool "for finer tasks", and for skinning fish and fowl
  (Canterbury, ch. 2, "Jackknives (folders)"). A flake does the same work but wears
  out (40 uses now) and breaks; a pocket knife lasts. That is its purpose: durable
  fine work, the carving every fire kit, trap and tool needs.
- *Splitting* (sheath knife, axe): batoning logs into sticks and kindling, notches in
  larger wood. A belt knife must be full tang to take it (Canterbury, ch. 2); a
  folding knife does not.
- *Felling* (axe; a sheath knife cuts saplings): trunks.

*Status: fire begun (2026-11-28), `mods/sa_fire`.* Tinder is dead grass (Minetest
Game's dry grass) or wood shavings carved from a stick with any blade (FM 3-05.70,
fig. 7-4); green grass is not tinder. At the crafting spot, two tinder and four sticks
make a fire stack (a tepee lay, FM 21-76, p. 66), placed on the ground. Flint and steel
struck at it (punch) lights it one time in three (game choice; "requires ... practice",
p. 69); struck at anything else, nothing. The fire burns 3.4 kg of wood an hour on the
heat clock (a small campfire of 15 kW from wood at 16 MJ/kg; game choices): the stack
lasts about two game hours, a stick fed to it (place key) about twenty minutes, a log
about ten, most of a night. It radiates 30% of its heat (game choice); each fire is a
point source, blocked by solid nodes, and the irradiance raises the body's mean
radiant temperature (projected area factor 0.3, Fanger 1970). The display shows "fire
+N W". A log splits into eight sticks with an axe or sheath knife and a baton (stick,
kept); a pocket knife cannot (Canterbury, ch. 2).

Tinder where it grows (the user, 2026-12-04: "we should be able to use dry grass as
tinder ... perhaps even for a very short lived fire that we have to keep feeding").
Flint and steel, the lighter and the drills light dry grass and dry shrubs where
they grow, as they light a fire stack; tinder alone is 0.05 kg of fuel and burns out
in some ten real seconds, and a stick fed to it (0.2 kg, dead wood) keeps it going.
Since tinder catches at any touch, the grass around goes up too.

One node from the fire, the body takes in about 170 W, about what hard shivering
makes. In the taiga (-6 C at night), unprepared, standing: core 34.4 C at 10:00 with
the fire, 33.6 C without; in snow country (-17 C) the fire alone does not save a
T-shirt. Shelter, bedding and a reflector are still to come.

Friction fire (same day, after the user's play): a hand drill (two sticks, carved with
a blade) and a bow drill (four sticks and a cord), used at a fire stack like the flint
and steel. Each attempt is hard work in a moment, charged to stamina and reserve as
climbing is (`sa_body.exert`), and cannot be made without the stamina for it: the
bow drill 4 kJ and one attempt in six, worn out after 60; the hand drill 6 kJ, one in
twelve, 30 (game choices). Sources: FM 3-05.70, para. 7-29 ("you must exert much
effort and be persistent"); FM 21-76, pp. 69-70; Canterbury, ch. 6; Fears ("require
the use of a lot of energy"). The hand drill is Plant's "fire sticks" (Primitive
Technology, 2019, the user's most trusted source on it: he has posted uncut video of
it): "I practiced for weeks before being able to start a fire on the first try";
built as practice (2026-11-29). Also from Plant, for later: a digging stick's tip
charred in a fire and scraped is "harder and more durable"; digging "is much harder
if the soil is dry"; the celt is ground with "the grinding stone and water", its head "basalt,
granite, or limestone"; a hand axe, a stone knapped to an edge and held in the hand,
"for light woodcutting" (saplings 5 cm thick); a celt hafted through a mortise needs
no lashing.
Not yet: wet tinder and fuel (with rain), ash and embers.

Fire and the body, to come (the user, 2026-12-01): radiant heat reflected by a wall
behind the fire and by one behind the body ("a reflector fire directing heat to a
large rock or dirt bank ... You have heat from two sides", Fears, Scouting Guide to
Survival, 2018, sec. 54); a fire in a small closed space using up the air and
poisoning with its smoke. Reflectors built (2026-12-02, `sa_body.irradiance`): wood,
rock and earth reflect little of a fire's radiation (emittance 0.8-0.95; Lienhard, A
Heat Transfer Textbook, 6th ed., Table 10.1, p. 546), but warm and radiate it again;
once warm, a wall gives back 0.35-0.65 of what falls on it (its extra emission against
convection of 5-10 W/m2 K; game choice one half; the hours a thick wall takes to warm
through are not counted), spread evenly from its face. Every face of a solid block
around the fire or around the body counts that is open to the air, lit by the fire and
in sight of the body, except faces looking up (the ground is everywhere; its share is
taken as part of the fire's own radiation). A block against the fire's side takes a
sixth of its radiation. Standing two squares from a fire, a block behind it adds 21% of
its heat, a wall at your back 19% (the check). The user (2026-12-02): a mat stays a
square from the fire, by design ("we shouldn't teach people to sleep right next to a
fire"); walls may stand behind the fire, at your back, above, at the head and feet, and
the reflection should work to some degree, within the game's limits. Lying a square
from the fire (the check): a block behind the fire +21%, a wall along your back +14%, a
roof two squares up +9%, walls at the head and feet +7%; all of them, +50%. Over a
night it is small: unprepared and dry on a mat 2.1 m from a fire, no wind, the reserve
at 08:00 is 73% (grassland) and 39% (taiga), 76% and 42% with all those walls, against
68% and 32% with no fire. At that distance the fire is a small heater, about 80 W/m2;
the walls cannot make more of it than they are given. The levers left are the fire's
size (a long, all-night log fire against the game's single square) and the distance,
which the user keeps.
FM 21-76's dirt fill, which makes a log wall "more heat reflective" by closing its gaps,
has no counterpart: a block has no gaps. Foil, which does reflect (Fears carries some,
sec. 17), would be the strong reflector. A mat should burn as what it was made of: dead grass and
leaves at once, green ones slowly (now every mat burns as green leaves do).

Convection (the user, 2026-12-02: above the fire should be hotter than below; a first
term is enough). The body now takes the fire's radiation only (30% of its 15 kW); the
rest, about 10 kW, rises as a plume. In the open, Heskestad's plume (Fire Safety Journal
7, 1984, pp. 25-32; the centreline formula as NIST Technical Note 1984 gives it; the
width, 0.12 of the height, from memory, not checked) puts the air directly above the
fire 89 K warmer at 1 m and 32 K at 2 m, but the plume is only about 0.2-0.3 m wide
there, so one node to the side the air is warmer by under 0.01 K. A body beside a fire is
warmed by radiation alone; only things directly above are warmed by convection, and
spread already counts that (twice as fast upward). Wind bends the plume onto whoever is
downwind, but Minetest Game has no wind direction. The term that matters in play is
under a roof: there the plume's heat collects, warmest at the top, and a small
closed shelter or cave with a fire warms ("Construct a shelter no larger than needed.
This will reduce the amount of space to heat ... Always block a shelter's entrance, if
possible, to keep the heat in", FM 21-76, p. 152), as the body's own heat does in a
small shelter ("making the shelter so large that it steals body heat", same page).
Proposed: build it with the closed-space fire above, as the warming of the air in an
enclosed space by the heat put into it (fire and body) against what its walls and openings let
out; ventilation and carbon monoxide (same page) go with it. The user (2026-12-02):
the closed space is what matters; keep it in the plan, not now. It is not the lean-to's
help: with the fire a square outside the roof, the plume rises in front of it (in still
air; wind from behind, as the lean-to is set, bends it away); it is a fire under a roof
(a cave, a hut) and one's own heat in a small closed shelter. Telling a closed space
from an open one: the rays that already measure the wind (exposure) and the sky test
give a first measure, a roof and walls all round being closed and each open side
letting air through, and how far the rays go before a wall gives the space's size. A
flood fill of the air would measure the space exactly, but leaks out through any
doorway into the open, so the rays come first.

Shelter and rest (2026-11-29, `mods/sa_shelter`). Rest is lying down (the user's
choice): the place key with an empty hand lies you on the ground, on bedding it lies
you on the bedding; a move or a jump gets you up. Lying, a quarter of the core's skin
and a fifth of the limbs' lie on the ground (game choices), at the place's mean air
temperature, through flattened clothing and any bedding: 175 W lost to bare ground,
35 W through bedding (partly prepared, taiga night). Bedding is eight leaves or
grasses (FM 21-76, p. 46: "straw, leaves, pine needles, or grass ... for bedding"),
0.3 m2 K/W (about a foam pad; game choice), laid as a mat two squares long (Exile's
sleeping mat); the body lies on its surface, attached to an unseen spot so that it
neither drifts nor turns with the camera. Wind now depends on the walls around the
body, not on the sky above: four directions at the body's two heights, each closed by
a solid node within three nodes; leaves on three sides keep off three quarters of the
wind (FM 21-76, p. 46: the lean-to's back into the wind). Lean-tos and debris huts are
built of leaves and other blocks; no new building nodes.

A soaked night (from 18:00, standing in the open, or lying on bedding in a lean-to,
or that and a fire one node away; the model on the game's
clocks, rerun 2026-11-30 when shivering stopped the reserve's refill): in grassland
(about 4 C), partly prepared, core 33.3 C at 08:00 with the reserve gone in the open,
35.6 C with 25% left in the lean-to, 35.7 C with 51% with the fire too (wet clothes
keep you shivering even by the fire); in the taiga (about -6 C) the limbs fail at
about 04:25 in the open and 06:05 in the lean-to, and only the fire brings the partly
prepared (11% of the reserve left) and the unprepared (none) through. Soaked, the prepared do badly as well: down stays wet all night and loses
most of its insulation. A prepared walker would wear a rain shell, so the gate's wet
night needs rain and waterproof layers to be fair.

The slope textures (the user's screenshots): Minetest Game marks the side textures of
grass, litter and snow on dirt as not tiling vertically, which clamps them at their
edge; on slopes' half-height faces the edge row was smeared into streaks. The slopes'
copies of those tiles now tile.

Tools and ground (the user, 2026-11-29; built): a digging stick, which wears and does
not stack; a lever to turn blocks (Exile's; not a plain stick, which stacks: the
user); slopes shaped by hand from soft ground (not rock: there is no real mining),
for ramps into caves and up ledges without jumping (crafting chosen over shaping blocks as they are dug: simpler
code, and digging stays one step); the axe as an emergency pick, at great cost to its
edge, since there is to be no easy mining.

Edged tools (built 2026-11-29, the user's design, `mods/sa_craft/edges.lua`): the
wear bar is the edge; a tool used badly changes to a nicked version (the user); hafts
break and are refitted; a stone axe. The notes that led to it are item 2 below.

Still to come from the same notes, in the order proposed:
1. Fire spread with wet and dry (above): the user has now found three times that a
   fire does not catch what is beside it (dry grass, a dry shrub, a pine block).
2. (Built, above.) Sharpening: the axe and knives dull with use and are sharpened on a stone, which
   does not shorten their life and may lengthen it, and makes them cut better. The
   prepared carry a sharpening stone; one can be made by rubbing three stones flat
   against each other with sand (as Exile grinds). Proposed: the wear bar becomes the
   edge, not the tool's life (steel dulls rather than breaks); a dull edge cuts slower
   (each stack's own tool capabilities, scaled by its edge); the stone restores it.
   The user (2026-11-29): rock should damage the axe, not just dull it; perhaps the
   head apart from the haft, since hafts break sometimes but are easily replaced; and
   there is no stone axe yet. Sources: honing with a sharpening stone, and filing out
   nicks (Hillcourt, Official Boy Scout Handbook, 1986, p. 83); every sharpening step
   "removes metal from the blade" (Canterbury, Bushcraft 101, sec. 19); replace broken
   handles (BSA Home Repairs, 2012, p. 14); a stone head pecked to take a lashing and
   lashed to a straight hardwood handle; stone "will not hold a fine edge" but is "a
   good chopping tool" (FM 3-05.70, 2002, paras. 12-4 to 12-6, 12-11).
   The user (2026-12-03): the stone axe is too easy to make; grinding should take
   longer, and chopping too, so long as the game stays fun. Built: felling takes half
   as long again (steel axe about 1 s a trunk, stone axe 3 s; the stone axe's times
   follow the steel axe's, at a third of its speed). Grinding (the user, 2026-12-03:
   done a bit at a time, keeping its progress, like dulling in reverse), built: the
   grinding spot pecks a rock into a stone axe blank, which is ground by holding the
   dig key on the spot with it in hand, a step every 5 s, 36 steps (three minutes
   of digging; game choice), its wear bar the grinding still to do; ground through,
   it is a head with a keen edge. The work costs what digging does (4 METs). Any
   item with `_grinds_into` grinds the same way; sharpening stones could, if wanted.
   The user's play (2026-12-03): about five real minutes, "which is fine".

   Cord (the user, 2026-12-03): fitting the stone axe took a shoelace with nylon cord
   at hand, a bug. Fixed: where a recipe takes any cord, grass cord goes first, then
   nylon, shoelaces last, whatever slots they are in (`_spend_order`, read by
   `mods/crafting`). Grass before nylon is a game choice (the user was unsure): grass
   can be made again, nylon cannot. Cord used in anything stays there: nothing is
   taken apart to get its cord back (a broken haft leaves the head, and the lashing
   is lost with it).

   Hafts (the user, 2026-12-03: they break "pretty frequently", without hitting rock;
   at least double the time). Every dig with the axe in hand had a chance to break it,
   gathering leaves, sand and rocks too. First answer: only chopping and rock, a chop
   half as often. The user then: leaves and grass no worse than chops; sand, gravel,
   soil, ice, rock and boulders should hurt; one or two grace strikes on anything for
   misclicks; loose stones and flint come up in the free hand; the same for knives and
   choppers; the rate a cut back to what it was. Built (`sa_craft.strike`): clean
   (wood, leaves, grass: the tool's wear, a haft 1/500 steel, 1/200 stone), gritty
   (soil, sand, gravel, not snow: blunts), hard (rock, ice, boulders: blunts by a
   fifteenth besides, nicks an axe, a haft 1/10), free (loose stones, flint); the first
   two gritty or hard strikes in a row (within 30 s, no clean cut between) cost
   nothing. The flint blade and hand axe wear out by the same rule. The user then:
   snow clean; permafrost and other materials placed as I like; the game's own things
   (mat, tarp, fire put out) mostly free. Built: snow clean and costing no edge (it
   was clean already, but wore an edge as soil does); permafrost hard (frozen ground,
   as ice), clay gritty; the game's things all free (group `free_hand` for the ash and
   grinding spot; the rest broke at a touch already).

   Grinding and stamina (the user, 2026-12-03: stamina rose while grinding; it should
   cost energy as well as time). Holding the key counted as digging, 4 METs, below
   the body's critical power, so stamina came back as it would on a walk. But
   grinding is work for the arms, which tire well below the legs' critical power the
   model has. Each step now costs 5,000 J of hard work through `sa_body.exert`, as a
   fire drill's stroke does: from fresh, some two minutes of steady grinding leave you
   out of breath, and the 36 steps take about 3.6 minutes of work and rest instead of
   3 (simulated on the stamina model; game choice).

   Hard work (the user, the same day: "arm work (digging, chopping, grinding, getting
   boulders, etc)" should count against energy/stamina; gathering grass and leaves
   can cost less, picking up stones and flint almost nothing). Every dig counted as
   digging, 4 METs, on the reserve's game-time clock: it drew the reserve (holding the
   key some eight real minutes empties it) but never stamina. A rate of hard work on
   that clock would empty the reserve in a couple of minutes, since the game makes a
   block of wood or earth in a second or two, faster than anyone works. So the
   intensity is put on stamina's real-time clock: the fastest axe work in the
   Compendium of Physical Activities, 51 blows a minute, 17.5 METs (code 11250,
   Ainsworth et al. 2011, as tabled at pacompendium.com; not read in the paper), and
   hard work costs its excess over digging for as long as the dig takes, as momentary
   work through `sa_body.exert` (`sa_body.dig_work`, wrapping `minetest.node_dig`).
   Hard: wood, earth, sand, gravel, snow, rock, ice, frozen ground, boulders, and
   grinding (now charged the same way, 5,870 J a step). Not: leaves, grass, plants,
   and what comes up at a touch or in the free hand. Steady hard work from fresh: out
   of breath in about two minutes (128 s on the model); a trunk with a steel axe,
   1.2 kJ; the reserve hardly notices the extra. Out of breath, a hard dig does
   nothing ("You are too out of breath. Rest a moment.").
3. A manual, a field guide carried by the prepared: what each tool and material does
   and how it is made, as simplified real life, with the manuals as sources. Teaching
   is part of the game's purpose. Built (2026-11-29, `mods/sa_guide`): entries
   written by hand, recipes read from the game; to grow with each new thing.
4. The walking stick (and spear): its benefits, fewer falls and sprains and less load
   going downhill, need falls and sprains (Phase 5); whether it saves energy is to be
   checked against the research before it is given an effect.

Things fall (the user, 2026-12-03: a fire stayed in the air when the earth under it
was dug, and the fire put out stayed there too; "most things should fall if left
unsupported (at least after player interaction) ... the exception perhaps being
leaves and brush that the player can use as a kind of lean-to shelter ... unless it
would be easier to force the player to make these into some special kind of block").
Built (`mods/sa_world/falling.lua`), with Luanti's own rule (a falling node falls
when something next to it changes, so the land stands as made until dug into) and
Exile's choice of what falls: earth (soil, sand, clay, snow and their slopes; rock
and frozen ground stay), sawn wood, logs that are not part of a standing tree
(felled, lying or placed; a growing trunk stays, or branches would drop), and the
burning fire (which lands and burns on; its timer, lost in the fall, restarts). The
fire stack, the fire put out and ash were already attached to the ground and drop
with it; what went wrong was the fire itself, and a fire put out in place, which was
never checked: now it is, and so is what a fire burnt away held up. Leaves a player
places, and the tarp, stay up: they stand for brush laid over a frame of poles, as
in FM 21-76's lean-tos and debris huts (pp. 39-46), whose frames the game does not
build; special blocks would add a step and teach nothing more. One catch, found by
the checks: naturalslopeslib passes an override of a block on to its slopes as the
block's own fields, so overrides now go to blocks first and then to each slope from
its own definition (`sa_world.override_nodes`). Dug under real ground (v7, Carpathian):
earth drops into the hole, gravel and snow at the water's edge into the water that
flows in. Not yet: a standing tree whose ground is dug away stays standing in the
air (felling could take it as cut at the base).
Treading (the user, the same day: sand and the like should fall "when it is simply
walked on, if it is unsupported"): every quarter second, what each player stands on
(under the middle and the four corners of the body) gets Luanti's check, which also
looks below it and around, so an overhang the map made gives way under a step.

Wet earth (the user, 2026-12-03: sand, dirt, clay and the like in contact with water
should be wet, with "some degree of negative flammability"; after the first answer,
which deferred it all: digging beside or under water gave no wet dirt; only drying is
deferred). Built (`mods/sa_world/wet.lua`): earth a face of which touches water, or
which lies under it, is wet; dug, it gives wet earth ("Wet Dirt", not stacking with
dry), which stays wet when set down and does not dry. To a fire (mods/sa_fire): as
ice, -1/6, a fire it touches across a face is out in some five minutes; a fire stack
on it will not light; a fire smothered with it is left wet.

Green wood as an item (the user, 2026-12-03: "felled logs should remain green in
inventory, not change immediately to seasoned/dead timber"). Built (mods/sa_fire): a
log dug from a felled or a living tree is green wood ("Apple Tree (green wood)", not
stacking with dead), set down again it burns as green wood, and fed to a fire smaller
than itself it smothers it, as wet wood does. A log lying dead, or cut and placed
dry, gives dead wood. Drying deferred.

*Gate:* a fire and a shelter each change the night's heat budget by amounts the
sources support.

## Phase 4: Water, food and animals

*Status: water begun (2026-12-03), at the user's "let's continue with the plan".*
Body fluids (`mods/sa_body/fluids.lua`): a deficit and a stomach, in litres, on the
reserve's clock (on a clock of its own, half of game time, 2026-12-20 to 21: Phase 5,
play-test). Losses: the heat model's water_loss (sweat, skin, breath; 46 g/h at
rest at 20 C, 148 walking) and 1.0 L a day of urine and faeces, falling to FM 21-76's
0.5 L minimum (p. 17) as thirst sets in, so a day of some walking costs about 2.9 L
against FM 21-76's "2 to 3 liters" at 20 C (p. 16). Stages as shares of body fluids,
taken as three quarters of body weight (p. 53): thirst 2%, weakness 5% (slower), an
inability to walk 10% (a crawl, no jumping), death 15% (pp. 16-17; "may result in
death"; here it does). FM 21-76 counts in "body fluids"; physiology tables usually
count in body weight, which would put each stage a third later. Drinking
(`mods/sa_water`): by hand (the hand points at liquids; its place key at water drinks
a quarter litre) or from the kit's bottles (a litre, full at the start; the use key
drinks, the place key at water fills; a bottle is not placed); the stomach holds a
litre (p. 17) and passes it on at a litre an hour (game choice), and you can drink
whenever it has room ("even when not thirsty", p. 17), what the body does not need
going as urine. Not yet: water's risks (Exile: a small chance of illness, worse by
mud; Phase 5's illness), boiling, rain caught, snow and ice melted. A side effect:
with an empty hand you point at water, not through it, so you cannot dig a river bed
by hand.
The user's play (2026-12-03): the bottles did not seem to start full. They did, but
nothing said so, and a sip was refused while the body had lost nothing ("You cannot
drink any more just now"): the first build let you drink only what the body lacked,
my rule, against FM 21-76's "even when not thirsty". Fixed: a bottle says what is in
it from the start, and you drink while the stomach has room.
Salt water (the user, the same day: "maybe we just defer this and make everything
fresh water for now?"). The first build made rivers fresh and the sea salt, a litre
of seawater costing two of body fluids ("Seawater is about 4 percent salt. It takes
about 2 liters of body fluids to rid the body of waste from 1 liter of seawater", FM
3-05.70, 2002, fig. 6-2, p. 6-4; FM 21-76's figure 6-2 says the same). But Minetest
Game's mapgens put little fresh water above sea level: rivers only, an add-on, not in
every world. So all water is fresh for now, and the salt code is gone. To come back
with fresh water to find (lakes, springs, rain caught, snow melted; or, the user's
thought, water connected to a large or deep enough body is salt), and with it a way
to empty a bottle without drinking it.
Fresh water to find (the user, 2026-12-03): springs sprinkled over the land when the
world is made, left to flow for a while before the player comes, making rivers,
ponds and lakes. Recorded that day as a plan only; the user looked for springs in
play, found none, and asked for them "considerably more frequent just for a test".
Built (`mods/sa_water/springs.lua`). Luanti's own water cannot make ponds from one
spring (flow from a source runs a few squares on the level; only two sources side
by side make more), so each spring's course is worked out as its map chunk is made:
down the steepest way; in a hollow, a pond filled up to the lowest point of its rim
(a priority flood, as in depression filling), then on from the spill; across level
ground, the shortest way to the next drop; never above the spring's own height (a
hollow with no way out lower than that stays a lake); ending at other water, a hole
beneath (a cave), or a size limit (300 squares a pond, 1,200 a spring). The water is
river water (fresh, spreading only a square), standing in a channel a square wide
and deep, or in the pond up to its level, and the engine lets it flow. A course that
reaches the chunk's edge goes on in the next chunk, when that is made or at once if it
exists; the ground just beyond is read where that chunk exists, and guessed level
with the edge where it does not. Heads: soil (not snowy) on a slope, at least two
above the sea. Test rate two tries a chunk, about half of which find a place (some
one spring every 80 m); in 480 m squares of v7 and Carpathian, streams of tens of
squares, the longest some 200. Seen on a map of one (v7): a stream stepping down
terraces in small falls, crossing a terrace in a straight run, winding over a flat.
Approximations: a level stretch that crosses a chunk's edge can leave short pieces of
stream along it, since one chunk cannot see where the level ground drains; a course
that reaches a chunk not yet made assumes level ground beyond and can end at a bank
there. Not yet: springs feeding rivers wider than a square; salt seas, with springs
as the fresh water to find. The in-world check finds spring water in the land and
none over a hole, but does not tell the chunk's own springs from the water that
comes in from neighbours. Played (the user, 2026-12-04): streams found, but few
ponds seen; how water works to be revisited later. Until then the rate is very low
(0.05 tries a chunk, about one spring in a square 500 m a side); the checks run at
the test rate. To change, at some point (the user, 2026-12-08): a spring's source
"shouldn't just sprout from bare ground, but should go all the way down to some rock";
and springs "tend to overflow their banks", so "we should carve a deeper trough for
them, not just 1 cube in cross section, but perhaps 2x2 or [an] inverted triangle".
Drinking says how much you drank (the user, 2026-12-04: "There should be a
notification when we drink").

Food (built 2026-12-05, at the user's "go on with the other next steps"). Until
then the reserve refilled from nothing, so energy was free. Now there is a third
stock, fat (`mods/sa_body/effort.lua`), and a stomach for food:
- Metabolism up to resting (1 met) draws on fat; above it, and climbing, on the
  reserve; the reserve refills from fat. Either store makes up what the other lacks
  (an empty reserve leaves you tired, working on fat; gone fat leaves you living on
  the reserve, and starving); with both gone you die of hunger. Energy is conserved
  throughout (checked).
- (Since 2026-12-21, 6.6 game days and some 12,800 kcal: Next, at the top.)
  Fasting from full at rest, both are gone in 5.4 game days: the time plan's three
  weeks on its scale through air and water ("Time"; the table's "about 1 game week"
  is the earlier target). "Although you can live several weeks without food"; "The
  average person needs 2,000 calories per day to function at a minimum level" (The
  Official U.S. Army Survival Handbook, Larsen ed., 2017, ch. 4); the model's resting
  day is some 2,250 kcal. So fat is some 10,100 kcal, an eighth of what a man of the
  model's 74 kg carries at 15% body fat, while food and work keep real values, so a
  game day's food is a day's food (game choice: the compression is in the stock, not
  in the rates; a food clock of 3.9 on a real store would have asked for four days'
  food in a game day).
- Eating (the user asked whether food fills the reserve or the fat): food waits in
  the stomach, sharing its litre with water, and passes on at 2.5 kcal a minute
  ("gastric emptying of liquid nutrient is regulated at approximately 2-3 kcal/min",
  a review known from search summaries, not read; the range given is 1-4), topping
  up the reserve first and then fat, as the body restores glycogen before it stores
  the surplus.
- Foods (`mods/sa_food`, the use key eats one): energy per 100 g from the USDA's
  tables (FoodData Central, SR Legacy, by way of sites that copy them): an apple
  (182 g, 95 kcal), a handful of blueberries (100 g, 57), a few brown mushrooms
  (50 g, 11), the kit's trail food (500 kcal, 108 g). Bread (a 400 g loaf, 265 kcal
  per 100 g from memory) cannot be had for now. Minetest Game's eating healed; here
  food feeds and nothing heals. Mushrooms (2026-12-05) are not eaten at all (the
  user: "we shouldn't encourage eating any kind of mushrooms -- they are difficult
  to identify"); the use key says so.
- The display shows fat in kcal beside the reserve, what is digesting, and
  "starving" once fat is gone. Lives begun before food start with full fat.
Not yet: hunger as a felt sign before starvation (Phase 7's symptoms), cooking,
spoilage, and foods worth finding (below).
Play-test (the user, 2026-12-09): "Once reserve hits 0, it doesn't seem to refill from
fat, even with rest." Found: below a quarter of the reserve shivering was limited, to
0.3 of its maximum when empty (my game choice), and the reserve does not refill while
the body is cold; so a body cold with an empty reserve could neither warm nor refill
(simulated: lying unprepared on bedding in grassland, empty by 04:00, the core falling
to 34.6 C and the reserve at nothing all the next day). The limit is gone: with
glycogen spent, shivering's heat is the same, burnt from fat (Haman and others, by way
of a Physiology News review; effort.lua). Warm (lying in the sun at noon) the reserve
refills from empty to four fifths in six game hours, as before. Cold it still does
not: in that grassland, unprepared, the body shivers 150 to 200 W all the next day,
and needs a fire, shelter or clothes. A cost: shivering on fat at full is dear in the
game's small store of fat (an eighth of a real one); the unprepared standing a night in
snow country burnt some two fifths of it and lived, hypothermic (33 C) by morning, their
limbs at 28 C (with the limit, their limbs failed; neither killed). The user: such a night
"should have a pretty good chance of dying, no?" Indeed: survival models give the nude
2.5 h at -20 C in calm air, two loose layers 15.4 h (Tikuisis, Int. J. Biometeorol. 39,
1995, abstract), and a night here is some 3.4 body hours (heat clock 0.21). What the body
lacked was shivering endurance: "Where a balance occurs, ST is governed by the endurance
time for shivering" (same). Built (effort.lua, the user: "Do the shivering-endurance rule
first"; the reports themselves were out of reach, so from abstracts and a review's
summary): endurance 37 h at 200 W (Wissler's model) and 3 h at 65% of the most (Tikuisis
et al., Eur. J. Appl. Physiol. 87, 2002: shivering at 61% and 69% went on 250 and 199 min,
past their model's endurance in 18 of 24 trials), a power law between (game choice of
form); spent, shivering fades 17% an hour (same, "after the predicted end of shivering
endurance"); not shivering, it comes back, half in two body hours (game choice). Now the
unprepared standing in snow country: shivering fades from about 02:00, the limbs fail at
05:18, shivering stops below 32 C, blackout about 09:40. Shivering at 150 to 200 W (the
grassland night) can go on for a day and more. The heat clock is unchanged; if nights
should be deadlier still, it is the other lever (0.4 would make a night some 6.4 body
hours, and all cold, and fires' burning, twice as fast).

Grubs and worms (built 2026-12-05; the user: "simply collecting dead logs, or digging
the earth under them (assuming the right temperature) should simply give one some
bugs and/or worms with some probability"). A rotting log is a trunk lying on its
side, neither just felled (green) nor cut and set down. Digging one finds grubs one
time in two; digging the earth under one, worms one time in two and grubs one in
four (game choices); only where the ground, at the place's mean air temperature, is
5 C or warmer. The earth a rotting log lay on keeps them once the log is taken (the
user, 2026-12-05, took a log, dug where it had lain and found nothing: the first
build looked only under a log still there; a rotting log dug now marks the earth
under it). A handful is 20 g: grubs about 37 kcal (beetle larvae, 490 kcal per
100 g dry, a review known from a search summary, at some 62% water, from memory),
worms about 13 (no figure found; 65 kcal per 100 g, an estimate). "Rotting logs lying
on the ground are excellent places to look for a variety of insects including ants,
termites, beetles, and grubs"; "You can eat most soft-shelled insects raw"; worms,
purged in clean water for about fifteen minutes, "you can eat them raw" (Army
Survival Handbook, ch. 8). Eaten raw for now; purging, and illness from skipping it,
with Phase 5.

The plan for food (the user, 2026-12-05, after the food stock: "More or less on
track"):
- *Wild plants and animals* are the focus.
- *Nut trees and roots*: oaks, or other nut trees, "at some point"; wild roots. To
  come from the manuals' temperate plant foods (FM 21-76 appendix B and the others),
  in the biomes they belong to, with the preparation they need (acorns, for one, are
  leached of tannin before eating, in the manuals). The user (2026-12-05): acorns,
  needing washing or even lye, may not be very useful; to be decided.
  Built 2026-12-10, from plants Minetest Game already has, each as the manuals' food
  plant it looks like (FM 21-76, 1992, app. B): a water lily dug gives its rhizome,
  some 200 g peeled, about 240 kcal, "edible raw or cooked. To prepare rhizomes for
  eating, peel off the corky rind" (p. 461; about 120 kcal per 100 g from an FAO table's
  Nymphaea lotus root and Purdue's Famine Foods on N. candida, both from search
  summaries); a dandelion is eaten whole, "All parts are edible" (p. 400), some 50 g at
  45 kcal per 100 g (raw greens, USDA, from memory), about 22 kcal. Water lilies grow
  in patches only at shores at sea level (deciduous forest, savanna, rainforest swamp);
  dandelions in grassland and deciduous forest. Not yet, and why:
  - pine seeds: "The seeds of all species are edible" (p. 429), but only nut pines
    (pinyon, stone pine) have seeds worth gathering; a Scots pine's cone holds well
    under a gram. Inner bark of young twigs, "rich in sugar": no figure found.
  - acorns: Minetest Game has no oaks (its broadleaf tree is the apple); a new tree,
    and leaching ("Soak red oak acorns in water for 1 to 2 days", p. 423). The user
    doubted their use (2026-12-05).
  - cattail: built the same day (the user: "Cattail sounds like a good addition"), then
    moved into the water (the user, 2026-12-10: "they tend to grow not so much on the
    shore, but in shallow water", and in stands, "a whole pond will have its shore
    covered by them, another will have none"). A cattail stands in water a square deep:
    a foot rooted in the bottom (plantlike_rooted, as kelp, a leafy stem a square high:
    a rooted plant's texture repeats once a square, so the head could not be drawn on
    it) and a top in the air over the water. Dug, either gives the rhizome (some 100 g,
    chewed raw, the fibre spat out: its starch, 15.4%, Purdue's Famine Foods taken as
    fresh weight, 60 kcal), the leaves (fibre: four make a cord; "The dried leaves are an
    excellent source of weaving material") and the fluff (tinder; "The fluff makes
    excellent tinder", p. 390); the bottom is left bare. In patches by a noise of its own
    (sa_food.water_plants.NOISE: the chance of a plant at each square), the same for the
    map's generator (in the sea) and the springs (in the water they lay); anywhere but
    the ice, tundra and cold desert. Pounding into flour, shoots, pollen: not yet.
  - water lilies, found missing (the user, 2026-12-10, could find none): Minetest Game's
    decoration wants bare dirt a square under the sea's surface, but the sea floor that
    shallow carries the top of the land biome above it (grass, dry grass, litter): in a
    Carpathian world of seed 1, no bare dirt under some 20,000 squares of such water in
    an 800 m square, and no lilies. Now placed as cattails are, by a noise of their own,
    on water a square or two deep over any of those bottoms, in the broadleaf forest,
    savanna and rainforest (where Minetest Game meant them). The same seed's world, made
    again: some 1,000 lilies and 600 cattails within 200 m of spawn, the nearest lily
    16 m off. Land already made keeps none: new land has them.
  - kelp: food, some 200 g a plant at 43 kcal per 100 g (raw kelp, USDA, from memory),
    86 kcal; "One plant you should never overlook is seaweed" (Larsen, ch. 9). It grows
    in the sea, fresh for now.
  - wild rose: hips need seasons (deferred).
- *Mushrooms* (the user, 2026-12-05, a thought: "Maybe we should allow eating
  mushrooms, with the red ones always causing illness (even death), and the brown
  ones having some probability?"). Not eaten for now. The manuals: "avoid--All
  mushrooms. Mushroom identification is very difficult and must be precise ... Some
  mushrooms cause death very quickly. Some mushrooms have no known antidote. Two
  general types of mushroom poisoning are gastrointestinal and central nervous
  system" (Army Survival Handbook, ch. 10). Eating them belongs with illness (Phase
  5): a poisoning has an onset hours after the meal and a course, and Phase 5's gate
  asks that every illness be traced to what the player did. Then: the red always
  poisons (it looks like fly agaric, which acts on the nervous system and seldom
  kills; a deadly one would be a death cap, which looks harmless, and is the real
  danger), the brown with some chance; the guide warns as the manuals do.
- *No regrowth at a noticeable rate*: "we don't want the game to regenerate apples
  and nuts at any noticeable rate (we have no expectation of a person playing for
  in-game years)". Apples no longer regrow (built); nuts, when they come, will not.
- *Cooking*: "a way to cook and boil water, at least in the metal bottle. Some things
  can be roasted and we may allow making a soup in the metal bottle." Boiling makes
  water safe once untreated water carries illness (Phase 5); roasting by a fire;
  soup in the steel bottle (the plastic one would melt).
- *Animals*: "fairly few, not very numerous like they can be in minetest mods",
  smaller animals first; "shy, skitish, flighty and fast, in general, though perhaps
  not all of them". Rabbits, birds and fish matter most. The way (my proposal, the
  user's "more or less on track"): on `mobkit`, with numbers by place ("Numbers over
  time", below; first planned as Exile's breeding ecology), with real species and models checked file by file for licence
  (Open questions, "Animal models"). Order: grubs and worms (built), then fish, then
  rabbits and birds.
- *Snares and nets*: "not only snares, but nets ... these may take quite a while to
  make though": a net from much cord, its making long (a time cost, as grinding is).

Fish (built 2026-12-06; first of the animals, before cooking: until illness comes,
cooking and boiling would change nothing in play, while the gate needs game). Fish
of the brown trout's size, called just "fish" in play (the user, 2026-12-06)
(`mods/sa_animals`), on mobkit (TheTermos, MIT, vendored unchanged from
Exile), with Exile's gundu model as a stand-in (Jan Wielkiewicz, CC BY-SA 4.0); not
Exile's ecology code, which leans on its climate and nodes: a small brain of our own.
- *Few*: one fish to some 60 squares of bank on average, in still water two or more
  deep (game choice); in the 480 m square about the start of three Carpathian worlds,
  that is some 8, 29 and 42 fish, at about 200 kcal each. How the number changes:
  "Numbers over time", below. (As first built, 2026-12-06, they were placed once as the
  map was made, and did not come back.)
- *Shy and fast*: a fish takes fright at a player within 6 m, or within 1.5 m of
  one creeping (the sneak key), and darts away at 4 m/s for four seconds (game
  choices; Luanti's swimmer makes about 2). "Place the spear point into the water and
  slowly move it toward the fish. Then, with a sudden push, impale the fish on the
  stream bottom" (Army Survival Handbook, ch. 8).
- *Caught*: each punch is a try. A stick (group club: the digging stick) struck at
  the water stuns and takes a fish at rest one time in four, a fleeing one in
  sixteen, and wears a hundredth; the hand one in twenty at rest, never fleeing. (Until
  2026-12-06 the digging stick counted as a spear, one in two at rest; the user: "A
  digging stick would work to hit the water and stun a fish, but not really very well
  for spearing one.") A miss frightens it ("You miss."). Out of water a fish dies in some twenty
  seconds.
- *Food*: some 180 g of flesh at about 112 kcal per 100 g (brown trout, raw, UK food
  tables by way of sites that copy them), eaten raw for now ("Cook all freshwater
  fish to kill parasites", ch. 8, with illness and cooking).
Not yet: other fish and the sea's, fish traps and nets, hooks and lines, night and
weather in their habits ("fish tend to feed heavily before a storm", ch. 8), a real
fish model.
- *Play-test, 2026-12-06*: the user found fish "certainly easily spooked, and
  approximately the right amount", and creeping lets one approach; the first thrust
  missed. To test catching apart from approach, the setting `stay_alive_calm_fish`
  (minetest.conf, for testing) makes fish roam slowly and never take fright, a miss
  included; then back to the shy fish.
- *Second play-test, same day*: in the world made before the rename, each saved
  trout became Luanti's "unknown object" cube, which keeps its last speed and passes
  through the ground (the code had no entity of that name any more; only that test
  world has them). In a new world fish were placed (43 saved, none dead), but the
  nearest open water with fish was 80 m from the player, and two groups were right
  below, in flooded caves 65-95 m down: the scan went down each column through rock.
  Now it goes down through air and plants only, and the first thing solid or liquid
  must be the water (open to the sky).
- *Third play-test, same day*: catching works; the digging stick does far better
  than the axe (which counts as the hand). From the bank the fish could not be
  reached: the hand points at water (to drink), and with the stick most fish are
  beyond the reach of 2.85 m from the eyes (2026-11-29), so one must stand in the
  water. Not a bug; a fish spear would reach further. Fish back to shy and fast
  (`stay_alive_calm_fish = false`). They are stand-ins for all small edible fish
  (carp, perch, bass, salmon; the sea's), in any still water deep enough, the sea
  included, whatever the biome. To come (the user): a fish spear, fish traps, pole and
  line, perhaps nets; shellfish (clams, mussels).
- *Numbers over time (the user, 2026-12-06)*: animals should not breed at a rate one
  notices, but a place fished or hunted out should fill again by animals moving in;
  perhaps a predator-prey model in the background, with animals placed near the
  player by the carrying capacity of the land about, not always full. Built 2026-12-08
  (the user: "Go ahead"; `mods/sa_animals/numbers.lua`), for fish, and ready for other
  kinds: each map block (16 squares a side) keeps a number. Animals wander in at random
  at a rate of capacity / 14 a game day, and each one there leaves at 1 / 14 a day
  (game choice). So a place left alone varies about its capacity (some small ponds
  have none), and one fished out gets a fourteenth of it back in a day, about two
  thirds in two weeks. A block is worked out only when a player is near, from the time
  since it last was, which this process allows exactly (the M/M/infinity queue); blocks
  need no link between them, as sums of Poisson numbers are Poisson. The animals are
  made within some 50 m of a player, but 20 m from any (except in a block not seen
  since the game was started), and are not saved with the map: as the player goes the
  engine drops them and the number stays. A catch takes one from it. Fish start at the
  bank and wander from there. Not modelled: that the land around has been hunted out
  too. Why not predator and prey, or breeding: predator-prey cycles take years,
  beyond the game's span, and breeding animals change in number only where a player is.
- *Spears (the user, 2026-12-08)*: "should we make a distinction between fish spear and
  animal spear?"; the spear "should simply have a longer reach ... we may allow
  throwing as well"; then, of one spear for both and a throwing stick, "The spear plan
  sounds good, also the throwing stick. Go ahead". Built 2026-12-08
  (`mods/sa_animals/weapons.lua`). The manual has one spear for both: "You can make a spear
  to kill small game and to fish. Jab with the spear--do not throw it", a shaft of 1.2
  to 1.5 m, pointed, or for fish split at the end into two points (Army Survival
  Handbook, chs. 8 and 12). What it throws is the rabbit stick ("very effective against
  small game that stops and freezes as a defense", ch. 8). The spear reaches 1.2 m
  further than the hand, and takes a fish at rest one time in two. Its punch is only a
  thrust, so that it cannot dig or gather from afar. Either is thrown with the place
  key, at 18 m/s, and kills what it meets; the stick, flying sideways, sweeps 0.35 m to
  each side, the spear only its point, so aim decides (game choices). Not yet: a split
  point for fish; chop fishing (ch. 8: at night, with a light to draw them, fish struck
  with the back of a blade), so that an axe would serve as a stick does.
- *Rabbits (built 2026-12-08, for the throwing stick)*: on open ground lit by day, about
  two to a hectare where grass grows, a third of that on conifer litter and in snow, a
  quarter in deserts, in numbers kept as the fish's are. A rabbit freezes at a player within 28 m, bolts within 14, or
  within 7 of one creeping, and runs at 10 m/s (game choices): some 4, 10 and 14 in the
  480 m square of three Carpathian worlds. A stand-in hunter, creeping, with an aim up
  to 1.7 degrees off, hit 10 of 12 at 8 m, and 3 each at 12 and 16 m. Some 600 g of
  meat, cut up with a blade; 114 kcal per 100 g (wild, raw; USDA, by way of sites that
  copy it). The model is our own, of boxes, without movement of its limbs. Not yet:
  burrows, dawn and dusk, snares, skins, birds.
- *Play-test, 2026-12-08*: rabbits do not seem to pop up from nowhere, but ran straight
  and were too easy to follow (the user: "Perhaps straight away for a bit, then a right
  angle turn?"). Built so, in legs of 8 to 16 m, only straight away with the hunter
  within 8 m; at 8 m/s the turns let a runner gain, so they run at 10. On open ground a
  stand-in running at the player's 6.4 m/s came no nearer than 12 m, and had to swing
  through some 140 degrees in ten seconds, not 4. Two faults found with it: `mobkit.timer`
  keeps only whole seconds, so that rabbits hardly looked about; `mobkit.turn2yaw` turns
  the long way for some headings, so that fleeing animals at times ran at the hunter
  (fish too). The thrown spear flew sideways and fell flat: now it turns along its flight
  and stands in soft ground or wood, as Exile's does. To test whether the weapons work,
  the setting `stay_alive_test_hunting` (minetest.conf) gives ten times the rabbits and
  fish, a quarter as shy, counted apart; to be turned off again.
- *Second play-test, 2026-12-08*: stick and spear both kill rabbits, fish can be speared
  from the bank, and the spear looks right; the test setting is off again. The user:
  "okay if animals flee the wrong way once in a while", with "away" much the most
  probable; "Levy flights, in general, around a 'home base'?"; and hard things to damage
  what is thrown more. Built: each leg of a flight is drawn about the way meant (the
  wrapped Cauchy distribution), some one in thirty going toward the danger. A single
  distribution about "away", in place of the right angles, did not serve: wide enough to
  be as hard to follow, it sends one leg in six at the hunter (simulated; with the right
  angles kept, a runner is let within 3 m in one chase in twenty). At ease, rabbits
  and fish take legs of a Levy flight (from 1 m, their density falling as the square of
  the length, cut at 20) drawn the more surely homeward the further off: seen in a
  Carpathian world, half the time within 5 to 7 m of home, nine tenths within 12 to 15.
  (That real animals take Levy flights is disputed: Edwards et al., Nature 449, 2007,
  found no sign of it in the data first said to show it; here it only looks right.) Fish
  no longer roam by mobkit. A throw against stone or ice wears a tenth, not a fiftieth.
  A home is a place to set a snare by.
- *Snares and fish traps (the user, 2026-12-09)*: not sure to catch, and not filled with
  game that never came near ("we don't have game trails either. A way to bait traps?").
  Built (`mods/sa_animals/traps.lua`). The manual: "Success with an unbaited trap depends
  on its placement in a good location. A baited trap can actually draw animals to it";
  "When catching fish, you must bait nearly all the devices" (FM 21-76, p. 79). So:
  - The animals of a block share one home, one of its places, kept (a warren; where fish
    gather): in place of runs, a player who watches where they go back to knows where to
    set a trap.
  - A trap takes only an animal that comes into its square, by chance: a snare a rabbit
    in four, a fish trap a fish in twenty; with bait, one in two either (game choices).
    Near a player that is a rabbit or fish there in the world. Away from players it is
    worked out when one comes near again, from the numbers about the trap: an animal
    roaming about a home comes into a square d m off at its mean speed times
    (4/pi) e^-((d^2 + 5.5^2)^0.5 - 5.5)/4.9 / 320 m^2 a second (simulated and fitted,
    within an eighth to 26 m; the check simulates it again from the roaming code). Seen
    in a Carpathian world, after a warm-up, 25 real rabbits made 11 visits to snares
    1 to 6 m from home in ten minutes, against 12 by the formula; but more of them near
    home and fewer at 6 m than it says (8 against 4.5 at 1 m, 1 against 3.8 at 6 m), the
    land hemming them in, perhaps; few visits, so not settled. A rabbit jostling at a
    square's edge counted again and again until a step straight back was made no visit.
  - Bait (fruit or trail food for rabbits, "something the animal knows", p. 79; worms,
    grubs or meat for fish) draws the animals whose home is within 16 m: they roam about
    the trap instead; one that comes and is not caught eats it. Five of eight baited
    snares 10 m from a home were visited within some five minutes, where unbaited 0.3
    visits were due in ten. With bait unable to raise the chance, a baited snare near a
    home caught less than a bare one (the bait eaten); so an animal after the bait is
    taken more often.
  - A cord snare holds loosely ("If you use cordage, it may loosen enough to slip off
    the animal's neck", p. 80): half the rabbits left in one slip free in a game day,
    back among their own.
  Not yet: wire, channelization (p. 79), signs to read (tracks, droppings), traps
  that kill, other baits and animals.
- *Fishing lines (built 2026-12-12, at the user's "Let's move on with the roadmap"; the
  user's list for fish, 2026-12-06: "a fish spear, fish traps, pole and line, perhaps
  nets")*: a line with a hook or gorge, tied to a stick at the bank, its float on still
  water; set from the bank (or wading) within the hand's reach, pointing at the surface.
  One more kind of trap: it takes a fish only with bait, one in two of those that come
  (game choice), and the fish has the bait ("When the fish swallows the bait, it also
  swallows the gorge", FM 21-76, p. 89); near players or away, as the other traps. No
  pole: reach is short (2.85 m), but bait draws the fish whose home is within 16 m, so
  the line need not reach them. Fish shy from a player within 6 m (1.5 creeping), so one
  tends a line from further off or leaves it, as the manual allows ("If you are tending
  the fishing line when the fish bites", FM 3-05.70, 2002, para. 8-61). Hooks: gorges,
  four whittled from a stick with a blade (game choice), and four steel hooks in the
  prepared kit (FM 21-76's kit has "Fish and snare line" and "Fishhooks", p. 15). Bird
  meat now baits a fish trap or line. One trap to a square: in water one deep a fish
  trap and a line would take the same square. Not tried in the engine. Not yet: the
  stakeout (p. 89), hooks of bone, thorn or wire, nets.
- *Play-test, 2026-12-09*: a rabbit seen in the water, and coming out of it. A rabbit
  chose a clear way round water, but moved the way it faced while it turned to it: at
  10 m/s, a turn away from a bank carried it a metre or more in. Now it goes the clear way
  at once, turning to face it.
- *Play-test, 2026-12-10*: rabbits "very jumpy" near water. Of two ways round water as
  near, the search took the same side first whatever the rabbit was doing, so at a bank
  each new leg could send it the other way: up and down the bank. A sketch (scratch, not
  kept; 300 chases each, a player walking a rabbit down to a straight bank or a pond of
  10 m): 20 reversals a chase at the bank against 8 on open ground; trying first the side
  it already faces, 10. Swimming whenever fleeing put every chased rabbit at a bank in
  the water; swimming only when cornered (no way on land short of a turn back toward the
  danger), none at a straight bank, a fifth at a pond's curve, for 2 s at most. In water a
  rabbit now swims slowly (1 m/s) for land within 8 m, else home: before, anything was
  clear to it in water, so a rabbit out in a lake could swim on anywhere. The user:
  "rabbits can actually swim a little bit".
- *Birds (built 2026-12-10, at the user's "let's move on")*: the last of the planned
  animals. One kind standing in for pigeons and grouse (FM 21-76, p. 115: "All species
  of birds are edible"; "You can take pigeons, as well as some other species, from
  their roost at night by hand"; roosts and waterholes the best places to trap). Places
  are treetops (leaves under open air, lit), one bird to some 1,500 such squares, about
  one to a hectare of woodland; a bird is made at its roost. By day it flies down to
  feed on the ground about its roost, walking now and then, and flies off from a player
  within 12 m (6 creeping), 20 to 40 m about away, rising 5 m over the higher end; at
  dusk (18:43) it flies back to its roost, and leaves it at dawn (5:17). Roosting, it
  flies off only from one within 2 m who does not creep; taken there by hand, a stick
  or a spear one try in two (game choices). Some 250 g of meat in two pieces (a
  ready-to-cook squab of a pound yields 251 g; 142 kcal per 100 g; USDA 05161, by way of
  sites that copy it). Flight is the entity moving without collision
  from point to point; it lands where ground is found through leaves and trunks, never
  on water. In a new world of seed 5, with ten times the birds for testing, 7 birds near
  woodland: all down to feed within 10 s at noon, all back to roost within 10 s of dusk.
  Of the 36,923 roost squares within 200 m, 23% are within the hand's reach (2.85 m)
  of ground a player can stand on; most are 4 to 8 m up, to be climbed to. A roosting
  bird is taken by a thrown stick as by hand.
  The user's play (2026-12-11): "Why would birds be more rare than rabbits? I did
  find some in the day ... they "flew" away ... though I didn't see them fly into the
  trees"; at night, "almost impossible to find a bird ... but that's fine"; "What about
  shore birds? Grassland birds (quail?). Like fish, we can use the same model, but we
  might have to use different behavior models. Note: rabbits can also stand in for hares
  in the grassland. Much like we don't have every species of conifer, we want animal
  types." So: three kinds on one body (a skin and size each), by kind of place, with
  their habits (`B.KINDS`): the pigeon of woodland, now twice as many (one to some 750
  treetop squares, about two to a hectare of woodland: the UK has some 5 million pairs
  of woodpigeons, about 0.4 pairs to the hectare over the whole country, BTO); it flies
  into the trees when frightened and comes down when the fright passes. The quail of
  open grass (two to the hectare, as rabbits), sitting tight (3 m, 1.5 creeping),
  flying low (12-25 m), roosting on the ground. The duck of still water at the bank
  (one to some 40 squares of it), the warier (20 m, 12 creeping), flying 30-60 m to
  water or, finding none, off out of sight (the numbers make it again elsewhere),
  swimming, sleeping on the water. One meat for all, in pieces of 125 g: quail one,
  pigeon two, duck three (raw, meat only, by 100 g: squab 142 kcal, quail 134, wild duck
  breast 123; some 135). Wings beat in flight (two frames, wings up and down). In seed
  5, within 200 m of the start: 28,833 squares of open grass, about 6 quail (rabbits
  about 10). Watched with ten times the birds: pigeons and ducks down to feed or swim by
  day, back to roost at dusk, no duck sunk.
  Then the user (2026-12-11): "Ducks seem to "bounce" a lot on the water. Let's be
  more careful about biomes. Do cattails belong in dry places, even if there is water?
  What about ducks? (There seem to be a lot of ducks too ... and they don't seem to
  flock, but maybe some ducks travel simply in pairs. Again, "duck" is a stand-in for
  basically all water and shore birds. Maybe there are just a lot in seed 5 because
  it's a very verdant area.) Yes, at least in heavy rain, they should roost or stay home
  ... ducks and fish basically unaffected". So:
  - *Cattails* grow at desert springs and oases (southern cattail in the Gran Desierto
    of Sonora; broadleaf cattail at Diamond Pond in Oregon's semiarid Harney County),
    but their seeds and seedlings are salt-sensitive: in the deserts, hot and cold, now
    only at springs, not at their shores (`W.grows(kind, biome, fresh)`). Minetest
    Game's sea and its lakes at sea level are one water, so cattails still ring the sea
    elsewhere.
  - *Ducks* (water and shore birds): one to some 100 squares of bank (was 40), a
    quarter as many in the deserts (their shores and springs), none on the ice sheet
    (game choices). In seed 5, within 200 m of the start, some 20.
  - *Flocks*: each kind of bird holds a quarter of the land, in patches 64 m across
    (by a hash of the patch, apart for each kind), four times as thick there; the birds
    of a block share a home (numbers.lua); a frightened bird puts up those of its kind
    within 10 m. With ten times the birds, each of 7 ducks about a lake had another
    within 10 m.
  - *Bounce*: two causes looked for. Afloat, a duck was held by mobkit's buoyancy
    alone, which damps little; now it is held at the surface, as a fish keeps its depth.
    Measured each server step for a minute over a lake: without the hold, ducks bobbed a
    few centimetres or sank once by 0.19 m; with it, none moved. That is smaller than
    "a lot", so the likelier cause was the flight: up in a line to a peak midway and
    straight down, a short flight (a duck put up again and again) a bounce. Now a bird
    flies up steeply, level, and down at the end (each slope a quarter of the way, at
    most 4 m along). To be seen in play.
  - *Rain*: in heavy rain (over 7.6 mm/h, sa_body's class) rabbits go home and keep
    still, pigeons and quail roost (and so let one creep close); ducks and fish carry on.
  Not yet: the Ojibwa bird pole (pp. 123-124: a perch on a pole that drops a noose on
  the bird's feet), the noosing wand (p. 124), nests and eggs (seasons), and "Use the
  feathers for insulation, the entrails and feet for bait" (p. 267).
- *Food census, 2026-12-10* (toward the gate; a diagnostic world mod, not kept): food
  within 200 m of the origin in new Carpathian worlds. Seed 5: some 1,150 water lilies
  (276,000 kcal), 400 cattails (24,000), apples, dandelions and logs some 15,000 to
  18,000, 7 fish and 4 rabbits likely (1,450 and 2,700): over 130 days at 2,250 a day.
  Seed 1: some 1,000 lilies. Seed 723 (mountains): 3 fish, a few hours' food. A lily
  from the bank at a click for 240 kcal made food trivial wherever lilies grow, against
  the gate's "one who doesn't, can't". Now the rhizome is dug standing in the water,
  as earth is (hard work, wet, cold). Then the user: the lilies "have neither stem nor
  root". Now a lily is built as a cattail is, a foot rooted in the bottom (its stem a
  square or two high, as deep as the water) under the pad, and digging either takes the
  plant; in a new world of seed 5, all 1,199 pads within 200 m have their foot (562 a
  square deep, 637 two). A pad whose foot a dungeon cut away later (seen in the check
  world) is taken away as the map is made. The user's play: from the shore the pad
  "falls down and disappears ..., which is fine. The stalk and rhizome remain and must
  be dug from the water -- requiring effort and getting wet (later we will be able to
  take off our clothes to avoid getting our clothes wet)". That was the client's guess
  at a refused dig; now it is the rule: from the bank the pad is torn off, nothing
  more. The user: "It's okay if some maps are basically
  unwinnable (especially for the unprepared)". Also seen: in some runs a seed's world
  came out with fewer trees and plants than in others (seed 1: 2,697 or 1,406 upright
  trunks; lilies 93 or about 1,000), seed 5 alike each time; cause not looked for. The
  user: "I'm not too concerned with the trees and plants being perfectly
  deterministic".
- *Play-test, 2026-12-10, evening*: fish change depth smoothly; the cattail stems look
  right. The user: soil a square under water "shouldn't have had any kind of grassy top
  anyway, that was probably the bug, not the waterlily or its placement". Yes: the engine
  gives a column the biome of its water's surface. Now, as the map is made, a top under
  water is made its bare soil (sa_world.BARE, slopes too), and the springs do the same
  for the floor of water they lay. Our lily placing stays: it puts lilies in patches,
  and Minetest Game's own wanted its shore biomes, which such columns never get. A
  cattail grew up through a jungle tree's root: its top had been forced in over what
  was there. Now the top goes only into air, and a foot left without its water and top
  is bare bottom again (not seen in the check world's land, which has no sea cattails).
  What an item is worth or is for (calories, fibre, tinder) is no longer in its name:
  it goes in the guide and the README (the user); the message on eating keeps the
  calories ("this gives the player some indication of how much they've eaten"), and
  the kit's banknotes and shoelaces keep their uses. The bottles show how much is in
  them, to a tenth of a litre, in the name and on the picture. A rabbit in water over
  20 s (its swim for land takes some 8 at most) is taken away, its place's number
  unchanged, so another is made elsewhere out of sight (the user: "kill and disappear
  any rabbits that are in the water too long and replace them somewhere else").
- *Play-test, 2026-12-10, later*: "fish always stay at the same depth?" Each leg a fish
  now takes a depth in the water where it is: fleeing, the bottom; at ease, any square
  (game choices); where the water ahead is shallower it rises to it. Not tried in the
  engine. The user, for later: the unprepared carry only what the 8 hotbar slots hold;
  a backpack gives the whole inventory, and one can make a basket backpack (cattail
  leaves, for one, are weaving material).
- *Play-test, 2026-12-10*: fish would not swim into water one deep, so the player waded
  for them in two (soaking the clothes). A fish was put at the foot of the top square of
  water, its body below the floor of water one deep. Now it is put in the middle of the
  top square; places are still where the water is two deep. Not tried in the engine.
  And a fish taken from a trap baited with grubs came with the grubs: an animal caught
  now has eaten the bait nine times in ten in a fish trap (shut in with it), one in two
  at a snare (the noose takes it on its way). Game choices. The user: when there is
  cooking, offal (of fish, rabbit, birds) may be bait too.
- *Play-test, 2026-12-09*: a night in a cave at 1 C, unprepared, on grass bedding, no
  fire: alive by morning, mildly hypothermic (core 34.7 C, limbs 29.6), the reserve at
  nothing (shivering 267 W all night, so no refill), stamina full; but too slow to jump a
  block out of the cave. The jump was scaled as the speed was (0.4 for the limbs times 0.4
  for the empty reserve: some 3 cm). Now a jump is whole whenever it is allowed: with the
  stamina for it, limbs not failed (28 C, the least for hand function), not too short of
  water to walk; the walk stays slow.
  Then (the user): "decrease the jump height, but only to the point that the character
  can still clamber over 1 meter heights". Luanti's jump rises 1.08 m (6.5 nodes/s against
  twice 9.81, the engine's doubled gravity), and in the air a player steps up 0.2 m, so
  0.8 m is enough; the jump is now 0.92 of Luanti's, rising 0.91 m. Worked from the
  engine's source (5.10), not tried in the client.

Water sources that differ in risk (flowing, stagnant, rain) and ways to make it safe
(boiling, in a pot or with hot stones in a bark or hide container, if the manuals
support it). Foraging from Minetest Game's plants with properties from the manuals.
Animals whose numbers recover slowly by others moving in (built, for fish) with
real species, catchable the ways the manuals describe: snares on runs, birds at roost,
fish in shallow traps. Cooking.

Salt and fresh water (the user, 2026-11-28): Minetest Game already has both nodes:
`default:water_source` fills the seas, and `default:river_water_source` the rivers
that its mapgens carve (v7's ridges, valleys). Sea water is undrinkable ("Seawater is
about 4 percent salt. It takes about 2 liters of body fluids to rid the body of waste
from 1 liter of seawater", FM 21-76, ch. 6; "Do not drink seawater", p. 176) unless
distilled (ch. 6: boil it and wring the steam from a cloth). Fresh water from rivers,
lakes and rain. Its mapgens make no lakes above sea level, so lakes would have to be
added. Sea water stays liquid to about -1.9 C, colder than the 0.5 C floor the climate
now gives all water.

Fewer apple trees (the user, 2026-11-28): in Minetest Game every broadleaf tree of the
deciduous forest is an apple tree (`default:apple_tree`; its trunk is "Apple Tree"),
and each carries apples; a domestic apple does not belong in the wild. Planned: most
broadleaf trees without fruit; wild fruit and nuts (crab apple, wild cherry, hazel,
berries, as the manuals list them) rare, and later seasonal.
Built in part (2026-12-05, `mods/sa_food`): as the map is made, one tree in ten keeps
its apples (game choice), the rest have leaves there, a tree all or none (decided by
its trunk's place, so alike from either map chunk it reaches into); parts of worlds
made before are thinned once, when next loaded. Picked apples no longer grow back
(Minetest Game regrew one in 5 to 25 real minutes, a few game hours). Measured in a
Carpathian world (seed 723), a 160 m square of deciduous forest: 36 apples left,
some 3,400 kcal, a day and a half at rest (before, about ten times as many, growing
back within the day); 37 brown mushrooms (some 400 kcal) and 36 red; no blueberries.
So fruit is now a small help, not a diet. Still to come: the trunk's name ("Apple
Tree"), other wild fruit and nuts, and seasons.

Species (the user, 2026-12-03): animals, plants, fungi, even rocks and minerals, of
the kinds the survival manuals name as useful and as dangerous, each to be found in
its right biome; not only those (a world of nothing but useful and dangerous
things is not a world), and not fine distinctions the manuals do not make (spruce,
fir and pine; white and red oak). Minetest Game already has a good range. The lists
to start from: FM 21-76 (1992), appendices B (edible and medicinal plants), C
(poisonous plants), D (dangerous insects and arachnids), E (poisonous snakes and
lizards) and F (dangerous fish and molluscs), and its chapters' plant foods by
climate (tropical, arctic and subarctic, seashore); the other manuals in the
library for the temperate lands most of the game is. Rocks and minerals with uses
(flint and chert for edges, hard rock for axe heads, Phase 3; others as the
manuals give them) belong with Phase 6's materials.

*Gate:* a player who forages and traps sensibly can feed themselves; one who doesn't,
can't.

## Phase 5: Injury and illness

*Illness from water and raw food (built 2026-12-17, the user's decisions the same day).*
The design: our own, not Exile's (the user: "Make our own, as you suggest"). Exile's
health mod (`health/health_effects.lua`) gives each illness four grades with random
timers and takes set amounts off movement, jumping and recovery, and its illnesses come
on at once, as the water is drunk (`nodes_nature/liquids.lua`: one sip in 200, or 15 in
100 beside mud). Here an illness acts through the body the game already has, as the
README's first principle asks: it costs water, raises the core's set point (a fever)
and wastes half the food. What it does not do: vomiting and the actions and sounds of
diarrhoea (the user: "we need not have actions/sounds for that"); the game has almost
no sound at all yet (Phase 6, "Sound").

- *When it comes*: settled when it is swallowed (the user: "Whether it will or not
  should be calculated upon ingestion, but the effects should not appear for a bit
  (basically as long as 'digestion' takes)"), and it shows 18 to 30 body hours later,
  about a game day with some spread (the user: "one game day is good, though we could
  add a bit of spread to that"), lasting 20 to 28 body hours (the user: it "needs to be
  about a day", not the 5 to 7 days dysentery takes). It runs on the reserve's clock,
  body time as game time, as the body's water does. The real figures, for the record:
  "fever 1-2d after exposure. Lasts ~5-7d" (Shigella), norovirus "12-48h after exposure,
  lasting 24-72h", giardia "Incubation 1-3wks ... Duration of symptoms typically ~2-6wks"
  (Oxford Handbook of Clinical Medicine, 10th ed., 2017, pp. 430-432).
- *What it does*, all game choices: 1.5 L a day of water besides the usual (a day well
  costs about 2.1 L, so half as much again); the core's set point 1.5 C higher; half of
  the food that leaves the stomach wasted. The weakness the manual names follows from
  the water lost ("Dysentery. Severe, prolonged diarrhea with bloody stools, fever, and
  weakness", FM 21-76, 1992, p. 61). One illness at a time: what is swallowed while one
  is coming or under way adds nothing. Every illness carries its cause, and the message
  when it begins names it, for the gate.
- *The fever is weaker than it sounds*, measured after building it (three hours at rest,
  1 clo): at 27.8 C the body holds 38.3 C against a well body's 36.9, as it should; but
  at 3.9 C it reaches only 35.8 against 35.3, and shivers 119 W against 112. The reason
  is in the model, not the illness: at 1 clo in cool air the core already sits about a
  degree below its set point, so raising the set point asks for what the body cannot
  reach, and it only shivers a little more for trying. So in the cold, where most of
  this game is played, the fever is nearly nothing and the illness bites through water
  and food. Raising the set point is how thermal physiology models a fever, and the
  sign is right (a feverish body in the cold does feel colder), so it is kept and the
  guide says what it really does. Not built, for want of a figure in the library: the
  metabolic cost of a fever (textbook figures are about 10-13% more per degree; none of
  the books here gives one), which would make a fever cost food and water of itself.
- *Where the risk is*: untreated water by the sip, raw food by the portion. Water (game
  choices, the user's rates): still water one sip in 50, a stream's one in 200, and
  twice that where the water touches soil or clay (the user: "near soil is worse than
  near sand"; "If the water you find is also muddy, stagnant, and foul smelling", FM
  21-76, p. 61). "Rainwater collected in clean containers or in plants is usually safe
  for drinking. However, purify water from lakes, ponds, swamps, springs, or streams"
  (p. 61): springs do not yet mark where they rise, so their water counts as a stream's.
  Raw food: fish and meat one portion in ten, the rhizomes of water plants one in 20
  ("The most effective way to prevent intestinal parasites is to avoid uncooked meat",
  p. 37; "Cook all freshwater fish to kill parasites", p. 75; "To avoid parasites,
  always cook aquatic plants", app. B, p. 462). Grubs, worms, fruit, dandelions and the
  kit's food carry none. What you set out with is safe.
- *Boiling and cooking* (the user: "We will, of course, need a way to boil water and
  cook food. Perhaps simply placing the steel water bottle (or food) above the fire for
  a time?"). Just that: the place key with the thing in hand sets it on top of a
  burning fire, one at a time. It heats on the fire's own clock (the heat clock), and
  a fire that burns out or is put out lets go of what was on it (it drops). Water: some five minutes a
  litre to come to the boil (game choice), then "1 minute at sea level" (p. 61; the
  manual adds a minute for each 300 m above the sea, left out: the user, 2026-12-17,
  "an overcomplication ... I don't even think the game actually produces elevations
  significantly above sea level"). A plastic bottle would melt and is refused. Food: a fish 15 body minutes, a
  rhizome 20, a piece of bird 25, a piece of rabbit 30 (game choices); roasted it feeds
  exactly as the raw one (game choice) and risks nothing. Not yet: boiling in anything
  but the steel bottle, soup, smoking and drying, water purification tablets (FM 21-76's
  kit, p. 15; Fears sec. 17), rainwater caught, snow and ice melted.
- *Checks*: the illness model (onset, course, one at a time, no cause no illness, and
  the spread of both times), what it does through the body's own water, food and heat,
  the water risks and the bottle carrying and losing them, and cooking in the world.
  Twelve planted bugs, all caught.
- *The user's play, 2026-12-17*: a bottle could not be set on a fire at all. The bottle
  overrides `on_place` (to fill at water), and overriding it takes away the engine's
  dispatch to the node's `on_rightclick`, so the fire never heard the click; the fix is
  the helper written for that very trap (`sa_craft.node_action`, first used for the
  bare hand, 2026-11-29). The check had not caught it because it called the fire's
  `on_rightclick` itself instead of the item's `on_place`, which is what a player
  presses: it now goes the player's way, and catches it. A bottle part full boils (the
  user: "I should be able to put a water bottle that isn't full too, but not an empty
  one"), an empty one is refused, as it was.
- *The user's play, 2026-12-17, later*: the bottle sat in the fire, where it could not
  be reached: punching to take it burned the hand, and the fire had to be put out to
  get it back ("It should go *on top* of the fire ... so should any meat. Is there any
  external way to see if the water is boiled or food cooked?"). The first build drew
  the thing a quarter of a node above the fire's middle, inside the flames, and could
  not be pointed at: it was taken off with the place key and an empty hand at the
  fire, which the user did not find. Now it sits on top of the flames (its middle 0.65
  above the fire's, its foot at the flames' top) as a thing of its own that can be
  pointed at: punching it, or the place key on it, takes it into the hand without
  touching the fire. What it is doing shows three ways: pointed at, it says (water
  heating, boiling, boiled; food cooking, done) and that a punch takes it off; water
  puts up steam once it boils, and food a thin smoke while it roasts, stopping when
  done; roasted food is drawn browned. The bottle's name says boiled in the inventory,
  as before. Times in play, at the game's clocks (a real second some 0.126 body
  minutes): a litre boils in about 50 real seconds at sea level, a fish roasts in 2
  minutes, a piece of rabbit in 4. Seven planted breaks in this, all caught; the check
  now finds the thing on top and punches it, as a player does.
- *The user's play, 2026-12-17, evening*: water boiled (and would not boil again, which
  is fine), a cattail rhizome roasted and eaten, "the color change when it was cooked
  was informative". Then: "I would, however, like the food to burn and be uneatable if
  it stays on the fire too long ... perhaps double or three times its cooking time?
  Similarly, water should boil away if it is left too long." Built: food left on burns
  at three times its cooking time (the forgiving end of the user's range, `BURN` in
  mods/sa_fire, one number), into a burnt twin drawn black that is not food, with a
  thick dark smoke and the words "burnt" when pointed at; between done and burnt there
  is no smoke, the sign to take it off. Water loses itself from the moment it boils at
  the rate the fire's heat gives: the heat that brought a litre to the boil in five
  minutes (some 1.3 kW, from 10 C) turns water to steam at 2.26 MJ a litre, a litre in
  some 30 body minutes, about four real ones; the bottle's litres fall as it boils,
  and once dry it says "boiled dry" and stops steaming. The extra minute of boiling
  for each 300 m of height is gone (above). Not built, the user's other thought:
  "partially boiled or cooked food has less chance of making the character sick, but
  maybe that's an overcomplication". It would be: what is taken off before it is done
  starts again from nothing, so a half-cooked thing never leaves the fire. Six planted
  breaks in the burning and boiling away, all caught.
- *Steam as the sign of nearly ready* (the user, 2026-12-18: "I think we have the water
  bottle steaming when it's boiled/boiled (but there is still water). Why don't we make
  the food steam/smoke when it is cooked/almost cooked and not when it is still heating
  or when it has burned?"). Now one sign for both: steam rises from water while it boils
  and from food from three quarters of its time (game choice, `NEARLY`), when it also
  says "nearly done", until it burns; nothing while food is early in its roasting,
  nothing once burnt (black, and says so), nothing from a bottle boiled dry. The thin
  smoke of roasting and the thick smoke of burning are gone. Three planted breaks,
  all caught.
- *Spoiled food and food poisoning (built 2026-12-19; the user: "That all sounds pretty
  good, and, importantly, doable (I mean the random rate rather than time)").* Exile has
  no spoilage (its foods are raw, cooked or burned, each with fixed odds of poisoning,
  `health/data_food.lua`). FM 21-76 gives only words: "Fish spoils quickly after death,
  especially on a hot day"; "Cooking does not ensure that spoiled fish will be edible"
  (p. 95); "Two days of continuous smoking will preserve the meat for 2 to 4 weeks" (p.
  97).
  Keeping times are in Emery's Encyclopedia of Country Living, whose text is only on the
  USB drive, which was not attached: the rates are game choices until it can be read.
  - *How*: fish and meat, raw or roasted, and whole rabbits, pigeons, quail and ducks
    (`mods/sa_food/spoil.lua`), in three stages, fresh, going off, spoiled. A stack
    moves on a stage by chance at each look (every 10 real seconds), at a rate set by
    the air where it is carried (sa_body.air), not by its age. Each stage is memoryless,
    so all items in a stage are alike whatever their past and may share a stack; only
    the stage is kept (stack meta, a fresh item keeps nothing), never an age, which
    would have kept two fish caught a minute apart from stacking. A stack moves on as
    one. With two steps the time to spoil varies about its mean by some 70%.
  - *How fast* (game choices): at 20 C, a raw fish spoiled in a game day on average,
    raw meat and whole animals in two, roasted food in half as long again; slower by a
    factor of 2.2 for each 10 C colder (a fifth as fast near 0 C); stopped at 0 C or
    below. Roasting and cutting up keep the stage (the crafting mod's after_craft).
  - *Where*: only in a player's inventory (the user asked: "will food in inventory spoil
    as well?" It is the one place it does). Not on the ground, where Luanti removes
    dropped things after 15 real minutes (item_entity_ttl 900); not in a trap, whose
    catch is taken fresh (a fish in a trap is alive; a snared rabbit would in life start
    to go off: a simplification); not on the fire while it cooks.
  - *Food poisoning*: a second kind of illness beside the infection, one of each at a
    time and both at once if it comes to that. It shows 1 to 6 body hours after eating
    (FM 21-76, p. 95: "These symptoms appear suddenly, one to six hours after eating"),
    not the infection's day, since it is the poison already in the food; lasts 8 to 16
    (game choice); vomiting as it begins and about every three body hours after (game
    choice), each emptying the stomach of its water and food; diarrhoea as the infection
    has, no fever. Eaten going off, one in four poisons; spoiled, three in four; raw food
    may also infect, as before. A state saved before there were two kinds loads as an
    infection.
  - *Checks*: the two kinds (onsets, courses, both at once, the vomit as poisoning
    begins and after, old saves); spoiling (rates by temperature, frozen, stages by
    chance, stacking, names and pictures, roasting and cutting keep the stage, what
    eating risks, vomiting empties the stomach). Ten planted breaks, all caught (one
    first missed: the vomit at onset could not be told from one an hour later until the
    check compared the hours). Not checked: the timer that looks at each connected
    player's inventory, four lines around the checked look, since the check server has
    no players.
  - *Not yet*: smoking and drying, salting; plants going off (FM 21-76, p. 100: "do not eat
    any fruit that is starting to spoil"); food spoiling in a trap.
  - *Grubs and worms* (the user, 2026-12-19: "Grubs can't be cooked, I assume worms can't
    either ... maybe grubs one could cook? Maybe not? Can eating raw grubs and worms give
    illness? Do worms and grubs spoil?"). The manuals: "Insects that have a hard outer
    shell such as beetles and grasshoppers will have parasites. Cook them before eating.
    ... You can eat most soft-shelled insects raw" (Larsen ed., 2017, ch. 8): grubs are
    soft beetle larvae, safe raw, so nothing to cook them for; worms, dropped "into clean,
    potable water for about fifteen minutes ... will naturally purge or wash themselves
    out, after which you can eat them raw" (same; FM 21-76, p. 73). So both stay
    uncooked and carry no risk raw; purging is not done in the game, the worms counted
    as purged (game simplification). They did not go off; now they do, as meat, spoiled
    in two game days at 20 C (game choice: gathered, they die in a pocket and rot), and
    going off or spoiled they may poison you as other food does. As bait they serve at
    any stage, and bait set in a trap keeps. Two planted breaks, both caught.
    Then the user: "I'm not sure I agree with 'no risk of eating raw worms and grubs' ...
    let's give some risk, and allow cooking of grubs, if not worms." Larsen's same
    section bears that out: "Some classes of animals and insects may be eaten raw if
    necessary, but you should, if possible, thoroughly cook all food sources whenever
    possible to avoid illness." Now raw grubs and raw worms each make you ill one handful
    in 20 (game choice, as for water plants); grubs roast on a fire in five body minutes
    (game choice), into roasted grubs that carry no risk and go off half as slowly again;
    worms are not cooked. Two more planted breaks, both caught.
- *Gutting and offal* (built 2026-12-19, below; the user, 2026-12-10: when there is cooking,
  "offal (of fish, rabbit, birds) may be bait too"; 2026-12-19: "it seems like it should
  be very soon"). Now a whole rabbit or bird is cut up at a crafting spot with a blade
  into meat alone, and a fish is not gutted at all: it is eaten, roasted and used as
  bait whole. The manuals: "Gut fish that is more than 10 centimeters long" (FM 21-76,
  p. 95; the game's fish, some 180 g of flesh, is well over that); "Remove the entrails
  from smaller game by splitting the body open and pulling them out with the fingers"
  (p. 96); birds, "Use the feathers for insulation, the entrails and feet for bait"
  (p. 178). Proposed: gutting a fish at a crafting spot with a blade gives the fish,
  gutted, and offal; cutting up a rabbit or bird gives its meat and offal; offal is fish
  bait (and goes off, fast), not food (game choice: the manuals keep the heart and liver
  as food, a refinement for later). To settle with the user: whether a whole fish can
  still be eaten or roasted without gutting (with a higher risk, say), or must be gutted
  first; and whether fish keep their place in the bait list whole, beside offal.
  *Built 2026-12-19*, the user having settled both: "why would I use a fish as bait to
  catch a fish ... I might use a *piece* of a rabbit or bird, but never a whole fish.
  Don't worry about craw, heart, liver or feet, just consider meat and offal. Since our
  fish are big, force gutting." A whole fish (as a trap, line or spear takes it) is
  gutted at a crafting spot with a blade into a gutted fish, the food, raw or roasted,
  and offal; a rabbit or bird cut up gives its meat and offal. Both keep how far gone
  the animal was. A whole fish is not food (eating it says to gut it first), not roasted
  (the fire refuses it with the same words), and not bait; offal is bait, not food, and
  goes off in half a game day at 20 C (game choice). The crafting mod's recipes gained
  `byproducts`, a list of other items a craft leaves, each passed through after_craft.
  A fish burnt before this was `sa_animals:fish_burnt`, kept by an alias. A whole fish
  already on a fire in a saved world would have stopped the game when it came due (its
  cooking entry has no `done`); the fire now lets go of anything on it that no longer
  cooks, as it does when it burns out. Nine planted breaks, all caught (the last by the
  game stopping, which is that failure itself).
- *Play-test, 2026-12-19/20* (world `spoilfish`), and what came of it:
  - *Water, too often* ("On longer play, I have to drink water quite a bit ... maybe
    reduce water loss by about half?"). The log has a litre drunk every 11 to 16 real
    minutes (18:25, 18:36, 18:52, 20:07), as the model gives: 2.9 L a day of some
    walking, and more for a player moving most of the time, against a 40-minute day.
    Built: water on its own clock, half of game time (`stay_alive_water_clock`, 0.5),
    as heat has had one (0.21): the sources' litres a day hold per body hour, sweat,
    urine, the stomach and the diarrhoea alike, and a game day costs half a day's
    water. Food and illness keep the reserve's clock, so an infection still shows
    about a game day on. Checked through M.advance; the planted break (water back on
    game time) caught. *Undone 2026-12-21* (the user: "reverse the halving of water
    loss"): most of the thirst came of the winter clothing (below), and at half loss
    water outlasted food by far (Next, at the top). Water is on game time again.
  - *Overdressed*: the save had the player in the prepared kit's winter clothing (3.27
    clo: a turtleneck, a down jacket, ski trousers, gloves, a poncho), which cannot yet
    be taken off. Measured (three body hours, the heat model, a diagnostic since
    removed): moving in it, some 177 g/h of sweat and breath even at 0.5 C, against 66
    in 1 clo, and the core at 37.5 C at 0.5 C air, 38.3 at 6.8, 39.2 at 13.1, 40.3 at
    19.4; still, 25 to 102 g/h. So the clothing tab (Phase 6, "to take off clothes that
    are too warm") matters for water as much as for heat, and should come soon; and the
    game shows no sign of overheating, which it should (FM 21-76's rule for clothing in
    the cold, "O - Avoid overheating", p. 148).
  - *Illness not seen* ("I'm not sure if I was able to induce any sickness ... there
    was no indication of vomiting and the character didn't seem to move more slowly").
    The log has three raw gutted fish eaten at 20:05, unboiled still water drunk at
    20:07, and gutted fish at 12:15 and 12:21 next day, then the game left at 12:22.
    The world has run some 3.5 hours unpaused in all (env_meta game_time 12797 s), so
    it sat paused overnight, and an infection, some 30 to 50 real minutes of play
    after, could not have shown; the save has nothing pending (`ill={}`), so no roll
    took. Fresh, three raw fish miss an infection 73 times in 100; spoiled, two fish
    miss poisoning 1 time in 16. The stage of what was eaten is not recorded (no fish
    were left; the worms read "going off", so spoiling works in play). The wiring was
    read again and found sound; the player loop that sends the messages is the one part
    no check reaches (no players on the check server). Illness does not slow walking:
    its effects are water lost, food wasted, fever and vomiting, and weakness only as
    the water runs out. To settle with the user: a felt sign of illness (slower,
    tiring sooner); a test setting to make every risk certain, for play-testing.
  - *Hooks and gorges* ("Do fishhooks have a higher catch rate than carved gorges?"):
    no, one fish in two either way, and the line does not keep which it has. The
    manuals give no rates, but say a gorge holds only when swallowed deep ("Allow the
    fish to swallow the bait to get the gorge as far down its throat before the gorge
    sets itself", Larsen ed., 2017, ch. 8), where a barbed hook sets on the bite.
    Proposed: a gorge takes fewer, say one in three against a hook's one in two (game
    choice), the line keeping which it has.
  - *Eggs* ("What about bird eggs? Maybe they are only available in certain
    seasons?"). FM 21-76: "Nesting birds present another food source--eggs. Remove all
    but two or three eggs from the clutch, marking the ones that you leave. The bird
    will continue to lay more eggs to fill the clutch" (p. 77). The game has no seasons
    (Exile's climate is not taken), and fruit stood in for its season by being rare
    (sa_food, fewer fruiting trees). Proposed, the same way: nests, rare, where each
    bird lives (quail on the ground in grass, pigeons in trees, ducks by still water),
    a few eggs, refilling slowly if some are left. Not built.
  - *A stack goes off as one* (the user, 2026-12-19, asked what happens to a spoiling
    fish with a full inventory; then: "Your choice to spoil a whole stack is fine, just
    make sure the choice is in the readme"). Nothing is split off, so no room is needed;
    in the README, under food that goes off.
- *Flaky checks, seen 2026-12-17*: in some 15 runs of the checks, two different
  stochastic checks failed once each and passed on rerun: the bait check (also seen
  on 2026-12-10, then put down to neighbouring blocks and fixed) and the fish trap's
  catch rate (0.035 against 0.05 with a tolerance of 0.015, some three standard
  deviations at 2,000 trials). Each check's tolerance makes its false alarm rare, but
  together they fail now and then. To do: set each stochastic check's tolerance from a
  stated false-alarm rate (say one in 10,000 runs) rather than by eye.

Sprains from falls and from moving fast over rough ground or in the dark; cuts from
knapping and from animals, which may be infected unless cleaned and dressed. Illness
with causes: untreated water, raw or spoiled meat, infected wounds, each with onset,
course and treatment. Rates from the sources where they exist; game choices marked as
such where they don't.

Moving backward (the user, 2026-12-03) should raise the risk of a fall or a sprain;
running perhaps not the chance of a trip, but the harm when one comes.

Loose shoes (the user, 2026-12-01): shoes with their laces taken out make trips and
sprains more likely. The laces now start in the inventory (they serve as cord); when
trips come, they start in the shoes, and taking them out is a choice, made once: the
laces come out of the shoes one time (the user, 2026-12-03). The shoes can be laced
again with cord made in the wild, grass cord, and then are laced with grass cord,
which does not turn into shoelaces and cannot be taken out again. The other way
(the user, 2026-12-02): once clothes can be taken off, shoes taken off leave the feet
open to cold, and to cuts and the infections that follow.

Being hurt must show plainly, and keep showing while it lasts, without the detailed
HUD (the user, 2026-12-01: hearts are useful for that, though the user does not like
them). The user (2026-12-05): "I'm kinda okay with the hearts as a simple way to
communicate with the player, but eventually we'll want the character sheet with
more detail of health effects/signs/symptoms": hearts stay as the plain sign; a
character sheet (with the clothing tab, Phase 2) gives the signs and symptoms.

*Gate:* every illness a player suffers can be traced to something they did.

## Phase 6: Breadth

Felling (the user, 2026-12-03: can a whole tree fall when its base is cut, even if
only straight down? Then: "if you can get toppled to work, that would be great").
Built the same day (`mods/sa_world/felling.lua`), toppled, as below, with two
changes after felling real trees of every kind in Carpathian and v7 worlds: the
falling tree is found level by level, each block standing on the cut, on the
falling tree or on no trunk (a block on another trunk belongs to that tree: a
neighbour whose crown touches stays standing, and a jungle tree's buttress roots
stay as stumps, so cut the trunk above them); and the log lands as a falling tree
does, the block k up landing k out, dropping from that height (a low rise or wall
takes it on top; a wall higher than the falling trunk stops it). Felled logs are
green wood (meta `green`, read by sa_fire). Not yet: it hurts nothing it lands on.
To do (the user, 2026-12-19, not to be built now): "if a tree can't fall the direction
it should (away from the player) because of an immediate obstruction there, then it
should fall to one side, or if it can't, it should fall toward the player, injuring
them". Now a tree falls away from the feller along the nearer axis, and something solid
at the trunk's height stops it there, what would lie beyond dropping as items; with an
obstruction right beside the stump, the whole tree drops as items. Planned: try away,
then either side across it, then back toward the feller, who is hurt by it (Phase 5,
injuries); a tree with no way to fall at all stays standing, or drops as now.
The user's play: it mostly works, if the tree is felled where there is room; but
the leaves turned straight into the sticks they drop (the user wanted them, for a
lean-to), there was usually a single block floating near where the top had been
(the branches, dropped as one stack of logs, an item spinning in the air), and the
acacia lay in a straight line: "I would prefer to have the two dimensional
projection of the tree fall on the ground". Rebuilt the same day: the tree turns
about its base, a block h up and b to the side landing h out and b to the side, so
the tree as seen from the stump lies on the ground, branches beside the trunk,
leaves at the crown end as leaf blocks (as if placed: they do not decay), piled two
high, the rest dropped as leaves; apples and the like drop. A block that would rest
on another standing tree drops instead of hanging in it. Felled in Carpathian and
v7 worlds, every kind: nothing left floating over the stump.
The user's next play (2026-12-03): snow on the leaves, and marks scratched on the
trunk, stayed in the air; collecting some leaves first seemed to leave others in the
air (perhaps); not every leaf need be kept ("some of which are already crushed").
Fixed: after the fall Luanti's check for falling runs where the tree was (as after
any dig), so snow falls and the marks, attached to the trunk, go; a leaf goes with
the nearest trunk, and a stump below the cut holds none (before, any other trunk
within three blocks kept a leaf, the stump among them). Felled in ten Carpathian
regions: a snowy pine's 40 snow blocks all came down; nothing left unsupported.
The user then: leaves can still be left hanging, by digging away everything around
them; fallen leaves need to fall when unsupported (leaves on standing trees cannot).
Built: each kind of leaves has a fallen twin (`sa_world.fallen_leaves`), the same
but for falling when nothing holds it up and not decaying; felling lays these, and
gathered they give the leaves.
The user, 2026-12-04: a tree set alight at the base stood on when the base had burnt
away; put out, it left burnt wood under a standing tree. Then: it "should fall as
soon as part of its trunk is completely on fire (not just the edge or side)". Now a
trunk block that catches (becomes a fire) fells the tree above it at once
(`sa_world.fell`, from mods/sa_fire), toppling which way chance decides; a fire
beside the trunk only touches it. A first try felled it only when the base burnt
out, an hour and a half of play for a log, so it was never seen.
The plan before building, kept for its reasons: possible in Luanti, either way. On digging a trunk block of a tree that grew (not
one placed by a player: placed trunks carry `cut` meta, sa_fire), find the trunk
blocks joined to it above (a flood fill over that tree's trunk, capped so that it
stays within one tree). Straight down: each becomes a falling block
(`core.spawn_falling_node`), and they land stacked upright on the stump, a column
of logs. Toppled: the trunk is laid along the ground, away from the feller, as
lying logs (Minetest Game trunks lie by `param2`), through what is soft (leaves,
plants, snow) and stopping at what is solid; branching trunks (acacia) laid as one
straight log. Either way the leaves, left without a trunk, decay as they already do
(Minetest Game's leafdecay). Toppling is about as much work and gives what a felled
tree is, logs on the ground to split where they lie. With it: a falling tree hurts
what it lands on (Phase 5); a freshly felled log is green wood, not dead (sa_fire
now counts any lying or placed trunk as dead, so a felled log needs a mark of its
own, green until it dries; Deferred, "Ageing").

Walking stick (the user, 2026-11-29): carried, it lowers the risk of a fall or a
sprained ankle (Phase 5) and eases walking up and down hill (2b); it can be made into
a spear, itself a walking aid. The effect sizes are to be sourced (studies of
trekking poles).

Light (the user, 2026-11-29): a flashlight or lantern (perhaps in the prepared kit,
with batteries that run down); torches perhaps. The user, 2026-12-03, things one
might have: a lantern, a cell phone "to use as a flashlight/torch", cash ("it might
be used for tinder"), a lighter. Built: `mods/sa_light` (a lamp in hand lights the
square at your head, by an invisible lit node moved with you, as the wielded-light
mods do; a lantern set down shines where it stands; batteries run down on game time
while the lamp shines, the charge kept as the item's wear and shown as its wear bar,
not in its meta: Luanti's client lowers and raises a held item whenever its meta
changes, so the first build, which kept the charge in the meta, shook in the hand;
the user, 2026-12-04) and,
in `mods/sa_start`, the phone (no signal; flashlight, eight game hours from full; the
use key shows the time), the lantern (24 hours), banknotes (tinder, game choice: the
manuals' tinder lists name cotton cloth, charred, not paper) and a lighter (nine
tries in ten, some 200 fires; Canterbury, "Lighters": it will not light below 0 C
unless kept in a pocket, as carried things are, nor wet until dried, here while the
clothes are wet). In the kits: everyone has a phone, three banknotes and a lighter
(the lighter for all, the user, 2026-12-04: with the banknotes, the less prepared
can light a fire the first night without an edge); the phone charged for the
prepared, 60% and 25% for the others, and the lantern for the prepared only (my
choices). The unprepared so carry more than their shoelaces. For the list to pick from (Phase 2, Later), these are among the
things to offer. Not yet: the cold draining batteries in a lamp set down, torches.

Sound (the user, 2026-12-17: "the game totally lacks sound at the moment, sound is
essential and needs to be in the roadmap"). What it has now is Minetest Game's own
(footsteps, digging, placing) and three borrowed sounds: a spear thrown and striking
(Exile's spears mod, CC BY 3.0) and a fire put out. Nothing else speaks: no fire
burning, no water drunk or poured, no animal, no wind or rain, no body (breathing hard,
teeth chattering), no tool at work on stone or wood, no cooking. Sound is also how the
game could tell the player things the HUD now says in words (Phase 7's symptoms), and
how an animal gives itself away before it is seen. To settle: where the sounds come
from, since recording them is not on the cards and freely licensed libraries vary in
quality and licence (CC0 and CC BY are usable; CC BY-SA suits the game's own GPLv3
code). Minetest Game's and Exile's own sounds are a start.

The rest of the materials and their uses: bones, feathers, sinew, hide, bark; snares,
spears, containers; clothing with insulation values. Clay and pots are kept but are not
central.

Inventory as in Exile (the user, 2026-11-28): a small main inventory; stack sizes by
bulk, so that big, heavy things (soil, boulders) do not stack and small things stack
far (Exile: bulky 2, medium 24, light 288; built 2026-12-04 as 1, 8 and 16:
Trade-offs, at the top); a belt pouch, a fanny pack or a backpack
adds some room. The user, 2026-12-02: without a pack, only the eight hotbar slots; a
backpack worn opens the larger inventory (the prepared start with one), at a cost in
energy and falls when it is heavy (Trade-offs, at the top). The trash slot moved from
the inventory up beside the recipe search, as Minetest Game's creative page and
Exile's other pages have it (built 2026-12-04, `mods/crafting/stations.lua`, whose
page replaces the one `mods/crafting/gui.lua` makes, Exile's, left unchanged).
A tab for what you wear, as in Exile, to take off clothes that are too warm (built
2026-12-22, `mods/sa_clothing`: Next, at the top), and perhaps to see where and how you
are hurt (Phase 5).

## Phase 7: Balance and release

Playtesting against the balance sheet; a README for players; release on GitHub and
ContentDB.

The HUD (the user, 2026-12-01): in normal play, only signs and symptoms ("sweating",
"tired", "limbs stiff", "cold", "wet clothes", "stomach pain", "diarrhoea"), with the
details (temperatures, heat flows, stamina and reserve) on request. Until then the
details stay on, for testing.

## Deferred

- **Seasons.** Later (the user, 2026-11-28), with Exile's climate. (Rain was brought
  forward for the gate, 2026-11-29.)
- **Darker nights** (the user, 2026-11-29): nights darker, at least sometimes, with
  overcast skies and the phases of the moon (Luanti can set the night's light,
  `override_day_night_ratio`, and the moon's look). The night sky's radiation is
  built (2026-12-03, Phase 2, "The night sky"); the sun's warmth by day is not.
- **Biome layout.** Minetest Game's biomes sit side by side with little regard for how
  climates grade into each other; the layout may be adjusted later. The user
  (2026-12-03): to talk about later, the biomes' size and distribution, and the caves.

- **Cord from long grass only** (the user, 2026-12-03: "at some point we may want to
  prevent cord from being made with short grass"). Minetest Game's grass grows in five
  heights and every one drops the shortest; the drop would have to follow the height.

- **Ageing of gathered plants** (the user, 2026-12-01: maybe later). Mats, gathered
  leaves and grass, and cut timber dry over time, from green to dead, and burn as
  what they have become. The user (2026-12-03): drying and seasoning take weeks or
  months, longer than the survival the game is about for now: deferred.

- **Home remedies for diarrhoea** (the user, 2026-12-17: "No need for home remedies,
  perhaps put in as deferred"). FM 21-76 lists them and promises nothing: "If you get
  diarrhea, however, and do not have antidiarrheal medicine, one of the following
  treatments may be effective: Limit your intake of fluids for 24 hours. Drink one cup
  of a strong tea solution every 2 hours ... The tannic acid in the tea helps to control
  the diarrhea. Boil the inner bark of a hardwood tree for 2 hours or more to release
  the tannic acid. Make a solution of one handful of ground chalk, charcoal, or dried
  bones and treated water" (p. 36; also tea from blackberry roots, white oak bark,
  cowberry, cranberry or hazel leaves, or white clay and campfire ashes, p. 266). No
  size of effect to build on, so nothing is built; rest and safe water are the cure.

- **Murkier water** (the user, 2026-12-11: "I think the water is too clear. I should
  only be able to see into the water if it's just a few meters from me"). Minetest
  Game's water surface lets a fifth of the light through (its texture's alpha 204), but
  the engine draws only the surface, so a deep lake looks as clear as a shallow one and
  a far one as clear as a near one; under water you see as far as on land, only tinted.
  Luanti 5.10 cannot make the surface murkier with distance or angle. What it can do:
  fog while the head is under water (`set_sky`'s `fog_distance` and `fog_color`, 5.8),
  and send each fish only to players within a few metres (`set_observers`, 5.9). The
  user: on the roadmap; later engines may change this, and the installed one is not the
  latest.

- **Direction finding.** The user, 2026-11-27: it is easier to stay oriented in the
  game than in the real world, so it is not a priority. (The prepared get the game's
  own map, 2026-12-02: Phase 2, kit.)
- **Celestial navigation.** A separate project, if any.

## Open questions

- **A fire beside the bed** (2026-12-01). The user, unprepared and dry on a grass mat
  one square from a fire on a cold, still night, lost about 60 W. A mat cannot lie
  nearer, since fire spreads to all 26 squares around it, so the body's middle is 2.1
  to 2.5 m from the fire: 30-45 W on the old HUD figure (the point-source estimate,
  radiant 4.5 kW over 4 pi d2), and over a night hardly a difference (grassland: 81% of
  the reserve at 08:00 against 76% with no fire). The manuals' arrangement is nearer
  and reflected: "the well-made lean-to with its back to the wind and a reflector fire
  directing heat into the shelter ... a wall of green limbs, rocks, and so on as a
  reflector" (Fears, Scouting Guide to Survival, 2018, sec. 54). Simulated (grassland;
  taiga): beside the fire, alongside it, 90%; 63%; with a reflector doubling it, 99%;
  79%. Options: a bed beside a fire catching only now and then (sparks), not as tinder
  in a pile; a solid block just behind a fire reflecting its heat; the lying body's
  share of the fire by its orientation (end-on it catches far less than alongside).
  The user's answer (2026-12-01): fire passes a face readily, an edge less, a corner
  least, and a mat burns as the leaves and grass it is made of (both built); the
  reflectors are planned (Phase 3, "Fire and the body"). Built (2026-12-02): honest
  reflectors add little (a fifth each at 2 m; all the walls of a lean-to, half; Phase
  3). The mat stays a square from the fire (the user, 2026-12-02). The closed space
  does not help a lean-to with the fire outside it: the fire's hot air rises in front
  of the roof, not under it.

- **Time compression.** With a 40-minute day, an eight-hour night lasts about 13 real minutes
  and travel feels slow against the clock. To be judged in Phase 2.
- **Density of materials.** How far apart water, stone, fibre and fuel should be, so
  that the game is hard without being a chore. The user (2026-12-03): a fairly
  natural distribution of useful things, though playable. Built: rocks, boulders and
  flint halved again; on soil or sand rocks and boulders lie mostly beside bare stone
  or gravel (on Carpathian land about a quarter of the ground), some fifteen times as
  thick there as on open ground or a beach, where they lie only now and then. On
  three Carpathian seeds, surface rocks 460 to 222, cave rocks 655 to 330, flint 96
  to 43, boulders 54 to about 28. Smooth land (seed 4157) has few: one rock in some
  95 m square. The user: perhaps a limit of the terrain, where rock shows only on
  crags and in caves; Minetest Game puts one to three nodes of soil over all land,
  so bare rock shows only on steps steeper than that. To talk about with the biomes
  and caves (Deferred, "Biome layout"). The user (2026-12-03, after play): stones,
  flint and boulders now look hard enough to find.
- **An easy first night** (2026-12-03). The user found the first night easy even
  unprepared, outside the taiga (Phase 2, gate). The night sky is now built (Phase
  2, "The night sky"): nights in the open are colder, most clear; but without the
  old stand-in a lean-to alone is worth less than it was. Played (2026-12-04):
  unprepared on a mat in grassland, mild hypothermia and an empty reserve by
  morning, "that level of survival is fine" (Phase 2, gate). The closed-space model
  is still what would make a closed shelter warm.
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
