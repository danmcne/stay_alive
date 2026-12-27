# Changelog

All notable changes to this project are recorded here. The format follows
[Keep a Changelog](https://keepachangelog.com/).

## [Unreleased]

### Added

- Clothes and the lighter can be laid on the ground, with the place key or by dropping
  them. They stay for good; clothes dry there, faster by a fire, and rain wets them.
  Pointed at, clothes say whether they are soaked, wet or damp. Touching a fire they
  catch, but only once almost dry; put out, they leave ash.
- Soaked clothes are wrung out when you take them off or pick them up: they come to wet,
  never drier. What you keep on stays as it is.
- A false feeling of warmth when the core is below 33 C, close to blackout.
- Clothes come off and go on: a Character tab in the inventory, with slots for what you
  wear, its warmth, how you are, and a picture of you wearing it. Each garment has its own
  measured insulation.
- Overheating: signs (sweating, overheating, heat exhaustion, which slows you) and, above
  40.5 C, heatstroke, which kills.
- Food goes off: fish and meat, raw or roasted, whole rabbits and birds, and grubs and
  worms, in three stages (fresh, going off, spoiled) that the name and picture show, fast
  in warm air, slowly in the cold, not at all frozen; a stack goes off as one.
- Raw grubs and worms carry a small risk of illness, one handful in 20. Grubs can be
  roasted on a fire; worms cannot.
- Gutting: a fish must be gutted, with a blade at a crafting spot, before it is eaten
  or roasted, giving a gutted fish and offal; cutting up a rabbit or bird gives offal
  beside the meat. Offal is fish bait, not food, and goes off fastest. A whole fish is
  no longer bait.
- Thirst kills before hunger: with neither, in comfortable air and walking four hours a
  day, in some 2.5 game days against 5.5. The body has less water in hand (what it loses
  and drinks is unchanged) and more fat, some 12,800 kcal.

### Changed

- The display says what you feel, in words, instead of numbers; `/numbers` shows them.
  Mild thirst comes first, at 1% of the body's water. Numbness warns before cold limbs
  slow you.
- The lighter has its own wetness: water over your head wets it, whatever you wear, and it
  dries in some six game hours. It used to follow the wetness of the clothes you had on.
- Climbing, running and hard work warm the body as much as walking does for the same
  energy; they had warmed it some five times as much.

### Fixed

- A thing left on a fire that no longer cooks (a whole fish, from before gutting) is
  let go of, rather than stopping the game when its time came. Roasting does not freshen it. Eaten going off or
  spoiled it may bring food poisoning within hours: vomiting, which empties the stomach,
  and diarrhoea, for half a day.

- Illness from untreated water and raw food. Whether it will make you ill is settled
  when you swallow it; it shows about a game day later and lasts about a day. It costs
  water, brings a fever and wastes half of what you eat. Still water is riskier than a
  stream's, and a muddy edge riskier than sand or stone; raw fish, meat and the rhizomes
  of water plants carry a risk that cooking takes away. When it begins you are told what
  it seems to have been.
- Boiling and cooking on a fire: the place key sets a steel water bottle, a fish, a
  piece of meat or a rhizome on top of a burning fire, one at a time; punching it, or the
  place key on it, takes it off without touching the fire. Pointed at, it says how it is
  doing (heating, boiling, boiled, boiled dry; cooking, nearly done, done, burnt); water
  steams while it boils, food from when it is nearly done until it burns, and is browned
  when done. Water must come to the
  boil and then boil a minute; left on, it boils away. Food left on to three times its
  time burns black and is no longer food. A bottle part full will boil, an empty one and
  a plastic one are refused. Roasted food feeds as the raw food
  does, without the risk. A fire that burns out or is put out lets go of what was over
  it.

### Changed

- Bird meat baits fish traps. One trap to a square of water: a fish trap is not set
  under a fishing line's float, nor a line over a fish trap in water one deep.
- Cattails no longer grow at the shores of the deserts, hot or cold, only at their
  springs; in the cold desert they now grow at springs.
- Water lilies are rooted in the bottom, their stems rising through the water to the
  pad, as cattails are. The rhizome is dug, by the pad or the foot, standing in the
  water (wading or swimming), and digs as earth does: some 3 s by hand, 1.2 with a
  digging stick, and hard work. From the bank you only tear off the pad; the stalk
  stays, to be dug from the water.
- Soil under standing water is bare as the map is made (no grass, litter or snow on a
  pond's or the sea's floor), and so is the floor of the springs' water.
- Food items no longer show their calories, nor cattail leaves and fluff their uses:
  the guide and the README give them (eating still says what it was worth). Bottles
  show how much water is in them, to a tenth of a litre, on their picture too.
- Fish swim at a depth chosen each leg (fleeing, the bottom), rising where the water
  ahead is shallower, so they go into water one deep too (they are still put where it
  is two deep).
- An animal caught in a baited trap has mostly eaten the bait: nine times in ten in a
  fish trap, one in two at a snare.
- A rabbit stuck in water for 20 s is taken away and made again elsewhere, out of
  sight (its place's number unchanged).
- Rabbits at water: of two ways round it they try first the side they already face (they
  ran up and down banks); cornered, a fleeing rabbit swims, slowly, and in water any
  rabbit swims for land within 8 m, else home.
- Running takes stamina: each metre run on land costs about 1 kcal per kg per km
  besides the run's rate, so on the level you are out of breath in some 50 seconds,
  as walking up a slope of one in five or six; a slope's climb or descent adds to it.
- Rest refills the reserve from the body's fat, not from nothing; work with an empty
  reserve draws on fat.

- Felling takes half as long again: a steel axe about a second a trunk (Minetest
  Game's 0.7 s times 1.5), a stone axe still a third of its speed (its times now
  follow the steel axe's).
- Rocks, boulders and flint are half as many; on soil or sand rocks and boulders
  lie mostly beside bare stone or gravel (as at the foot of a rock step), and only
  now and then on open beaches and level ground.
- A stone axe head is ground a bit at a time: the grinding spot pecks a rock into a
  blank, which is ground by holding the dig key on the spot with it in hand, a step
  every five seconds, 36 steps (some five real minutes in play); the blank keeps its progress (its wear
  bar) and, ground through, becomes a head with a keen edge. Each step is hard work,
  as chopping is: some two minutes of it leave you out of breath.
- The night sky: cloud cover from Minetest Game's clouds (clear about three hours
  in five, overcast when it rains; the clouds drawn match), and by night under open
  sky the body radiates to a sky colder than the air (Lienhard and Lienhard, eq.
  10.59), shown on the HUD. A roof no longer keeps the daily mean air temperature;
  the daily swing reaches wherever the outside air does, less into enclosed spaces.
- Out of breath, the Special key no longer runs or swims fast (it ran on uphill at
  no stamina).
- Hard work with the arms takes stamina: chopping, digging earth, sand or snow,
  breaking rock or ice, prying boulders and grinding cost, besides digging's 4 METs,
  the excess of the fastest axe work measured (17.5 METs) for as long as the dig
  takes; about two minutes of it leave you out of breath, and then a hard dig does
  nothing until you rest. Gathering leaves and grass, and picking up loose stones,
  cost nothing besides.
- What a strike does to an edge depends on what it strikes: wood, leaves, grass and
  snow are clean cuts (a haft some 500 cuts for a steel axe, 200 for a stone one;
  snow costs no edge); soil, sand and gravel blunt; rock, ice, permafrost and boulders
  blunt, nick an axe and break a haft one strike in ten; loose stones and flint, and
  the things the game makes (mats, tarp, fire stack, fire put out, ash, the crafting
  and grinding spots), cost nothing (the free hand). The first two
  strikes on soil or rock in a row cost nothing (a misclick). Knives, flint blades
  and hand axes alike.
- A recipe that takes any cord uses grass cord first, then nylon cord, and shoelaces
  last, whatever slots they are in (fitting a stone axe took a shoelace with nylon
  cord at hand).
- On land, moving backward is slower than forward (0.6) and sideways slower still
  (0.4), running or sneaking.
- Fire spread by flammability, -1 to 1 (`sa_fire.flammability`, replacing
  `catch_chance`): above 0 a thing catches, across a face in a minute times (1 - f)/f
  on average (tinder, fire stacks and fire put out at 1: at once, at any touch; dead
  wood 1/2; pine 1/4; green plants 1/20); below 0 it puts the fire out, wet, by the
  same rule (water -1, at once); snow (-1/2) melts away and ice (-1/6) melts to water
  as they do it (FM 21-76, p. 201); 0 does nothing. Across an edge it takes twice as
  long, across a corner four times, above half as long. A mat of leaves and grass
  burns as they do (slowly), not as dead wood.
- Swimming (in water to the neck) is about half as fast as walking. Moving in water
  to the waist or deeper costs effort by the metre, as climbing does by the block
  (`E.swim`: a clothed crawl, 12.5 METs at 0.76 m/s, less walking): at the game's
  swimming speed about what climbing a block every 1.3 seconds costs, so stamina runs
  out in under a minute. Rising in water (the jump key, to keep your head up) costs as
  climbing does. Both are effort only: their heat goes into the water (the body model
  sees floating). Keeping still costs little.
- The heat clock runs at 0.21 body minutes per game minute (was 0.15): blackout in the
  harsh reference at about 9.5 game hours (16 real minutes), from a log scale through
  air and water (ROADMAP, "Time"). Fires burn and clothes dry 1.4 times as fast in
  game time; a log keeps a fire about seven game hours.
- The HUD's heat from a fire is what the body's radiation exchange takes in (the
  model's new `q_radiant`), not f_p E over the whole skin: lying down, about two
  thirds of the old figure.
- The stone axe chops at a third of the steel axe's speed, as its descriptions say; it
  was a sixth, since the engine halves the steel axe's times on wood (two levels
  below the most it can cut).
- The body model is now two segments, core (head, neck, trunk) and limbs, each a
  node that stores heat, with skins that store none. Heat leaves each skin through
  resistances to air (convection, radiation, sweat, evaporation from wet clothing),
  water and ground; clothing is insulation per segment. Shivering is capped
  (Eyolfson et al. 2001) and fades out below a core of 33-32 °C; trunk muscle heat
  splits between core and skin by JOS-3's layer conductances.
- End points: limbs fail (muscle below 28 °C; Heus et al. 1995) and blackout (core
  below 30 °C; Tikuisis 1995), the two the game needs. Hypothermia stages (Swiss
  staging) reported.
- Clothing under water keeps 15% of its insulation, less than wet clothing in air
  (20%): chosen as the one value of four that met all the checks.
- `tools/test_body.py` now compares the model with pythermalcomfort's Gagge model in
  mild conditions. The Lua port of Gagge's model is removed; pythermalcomfort is the
  reference.

### Added

- Fishing lines: a line with a hook, tied to a stick at the bank, set from the bank on
  still water. Baited (worms, grubs or meat), it draws the fish that live near and takes
  one in two that come to it, the bait with it; unbaited it takes nothing. Its float goes
  under while it holds a fish. Gorges are whittled from a stick with a blade, four at a
  time; the prepared carry four steel fish hooks.
- Birds, of three kinds: pigeons in woodland, which fly up into the trees when you come
  near; quail in open grass, which sit tight and fly low a short way; ducks on still
  water, the warier, off over the water. At night they roost, and one who creeps up may
  take a bird by hand. One, two or three pieces of meat. They go in pairs and flocks,
  and a flock goes up together. Ducks are held afloat.
- In heavy rain rabbits go home and keep still, and pigeons and quail roost; ducks and
  fish carry on.
- Wild plants as food: a water lily, dug, gives its rhizome (some 240 kcal, eaten
  raw, peeled); a dandelion is eaten whole (some 22 kcal); kelp, 86 kcal. Cattails, a
  new plant, stand in water a square deep, rooted in the bottom, and give a rhizome (60
  kcal, chewed raw), leaves (fibre for cord) and fluff (tinder). Cattails and water
  lilies grow in patches, in the sea's shallows and the springs' water alike; water
  lilies, which Minetest Game's own placing never put in these worlds, now grow on
  water a square or two deep in the broadleaf forest, savanna and rainforest. The guide
  has them.
- Food and fat: the body has some 10,000 kcal of fat, burnt for metabolism up to
  resting and refilling the reserve; fasting at rest, fat and reserve last 5.4 game
  days, and with both gone you die of hunger. The use key eats apples, blueberries,
  brown mushrooms and the kit's trail food, with their real energy (USDA); food shares
  the stomach's litre with water and passes on at 2.5 kcal a minute, into the reserve
  first and then fat. The display shows fat and what is digesting. Eating no longer
  heals.
- Fish: few, along the banks of deep still water, in numbers that vary about what each
  place can carry and come back over weeks where it has been fished out; shy (they flee a player
  who does not creep up) and fast; caught with a stick struck at them (the digging stick) or,
  rarely, by hand; about 200 kcal each; called just "fish" in play; only in water
  open to the sky, not in caves. A miss says so. The setting
  `stay_alive_test_hunting` (for testing) makes ten times the fish and rabbits, less shy. mobkit (TheTermos, MIT) vendored unchanged.
- The spear, with a longer reach, for fish and other animals; the throwing stick, thrown
  with the place key, and worn more by stone and ice. Rabbits, which freeze and then
  bolt; their meat. The animals of a place keep about one home.
- With the reserve empty, the body shivers as hard, on fat (it was held to a third, so
  a cold body with an empty reserve could neither warm nor refill); shivering has an
  endurance instead: hours when hard, a day and more when moderate, then it fades. A
  night standing unprepared in snow country now kills by morning.
- Clothes dry on game time, some five times as fast; a fire stack or fire taken up wet
  stays wet; wet things dry six times as fast beside a burning fire.
- Snares and fish traps, which take only animals that come to them, by chance; bait
  draws animals from near about.
- Grubs and worms: digging a rotting log, or the earth under one (or where one lay),
  finds them now and then where the ground is not cold; eaten raw.
- Mushrooms are not eaten (they are hard to tell apart).
- Wild fruit is rare: one tree in ten keeps its apples as the map is made (and in
  older worlds as each part is next loaded); picked apples no longer grow back.
- Flint and steel, the lighter and the drills light dry grass and dry shrubs where
  they grow; tinder alone burns out in some ten seconds unless fed.
- A message says how much you drank.
- Things fall when what holds them up is dug away: earth (soil, sand, clay, snow,
  and their slopes), sawn wood, logs not part of a standing tree, and a burning
  fire, which burns on where it lands; a fire put out in the air drops. Rock, frozen
  ground, standing trees, leaves a player places and the tarp stay up.
- Wet earth: earth touching water, or under it, digs as wet earth, which stays wet;
  it puts out a fire it touches (in some five minutes), a fire stack on it will not
  light, and a fire smothered with it is left wet.
- Green wood as an item: a log from a felled or living tree stays green wood in the
  inventory and when set down again; fed to a smaller fire, it smothers it.
- Stack sizes by bulk, as in Exile (`mods/sa_world/stacks.lua`): blocks of earth,
  sand, clay, gravel, snow, ice and rock, logs and planks (and their slopes) and mats
  take a slot each; leaves, a layer of snow, plants, saplings, rocks, apples, sticks,
  hafts, flint, sharpening stones and lumps of clay or ore stack to 8; small things
  to 16.
- A tree falls, as a cut one does, which way chance decides, as soon as a block of
  its trunk catches fire.
- The crafting page's trash slot is on the search row, left of the search box, not
  in the player's inventory.
- A fire stack takes banknotes for tinder only when there is no other tinder at hand
  (as grass cord before nylon and shoelaces).
- Treading: what falls also falls when stepped on with nothing under it, so an
  overhang the map made (over a cave, a bank) gives way under you.
- Springs, laid as the map is made: on soil slopes above the sea, each one's stream
  runs down the steepest way, fills hollows into ponds up to their rim (never above
  the spring; a hollow with no way out lower than that stays a lake) and runs on,
  across map chunks, until it meets other water, sinks into a hole or reaches its
  size limit. River water, which does not spread far. Rare for now (about one in a
  square 500 m a side; the setting `stay_alive_springs`).
- Kit: everyone has a phone (charged for the prepared, 60% for the partly prepared,
  25% for the unprepared), with no signal; held, its flashlight lights the way for
  some eight game hours from full, and the use key shows the time and battery.
  Everyone has three banknotes, which are tinder, and a lighter (nine tries in ten
  light a stack, some 200 fires; not while your clothes are wet). The prepared also
  carry a battery lantern (24 game hours; held, or set down to light a camp). A
  lamp's charge shows as the bar under it.

- Water (Phase 4 begun). The body loses water through sweat, skin and breath (the
  heat model's figures) and urine, on the reserve's clock, some two litres a game day
  at rest in mild air; thirsty at 2% of the body's fluids, weak and slower from 5%, a
  crawl at 10%, dead at 15% (FM 21-76). Drink by hand at water, a sip at a time and a
  litre at most until it passes on, or from the kit's bottles, which start full (and
  say so) and fill at water. All water is fresh for now. A Water chapter in the
  field guide.

- Felling: cut through a tree's trunk and the tree above falls, away from you, and
  lies on the ground as seen from the stump (a block h up and b to the side lands h
  out and b to the side): green logs, branches beside them, its leaves at the crown
  end as leaf blocks to gather, piled two high, the rest dropped as leaves. A
  neighbouring tree, a jungle tree's buttress roots and placed wood stay standing;
  a leaf goes with the nearest trunk, and a stump holds none. Fallen leaves fall
  when what holds them up is taken away (leaves on standing trees do not), and do not
  decay. Snow on the tree falls and marks scratched on it go. Felled logs burn as
  green wood. A field guide entry.
- Reflectors: blocks give back part of a fire's heat. Every face of a block around the
  fire or around you that is open to the air, lit by the fire and in your sight (not
  faces looking up: the ground) takes what falls on it and, once warm, gives back half,
  spread from its face (Lienhard, Table 10.1: wood, rock and earth reflect little but
  warm and radiate; FM 21-76, p. 46; Fears, sec. 54). Lying a square from a fire, a
  block behind it adds about a fifth of its heat, a wall along your back a seventh, a
  roof two squares up a tenth, walls at head and feet a little; all together, half.
  The heat reaching a lying body is now reckoned just above where it lies, not at a
  standing body's middle.
- Paces: the Special key (E) runs on land, 1.6 times as fast as walking, at 6.0 METs
  against 3.0 (more reserve for the distance, no stamina), and swims fast; without it
  you swim at half that pace, at a quarter of the cost a metre and an eighth of
  swimming's rate above floating (water's drag), which you can keep up; sneaking creeps
  at 2.0 METs.
- Drowning: out of your depth (water over the head, or at the neck with nothing
  underfoot), without stamina or with failing limbs you cannot keep your head up and
  sink; Luanti's breath and drowning do the rest.
- Shoelaces: everyone starts with two, from their shoes; they serve as cord ("ropes,
  vines, bootlaces, or comparable material", FM 21-76, p. 189).
- The hand axe (`sa_craft:hand_axe`, after Plant, "Hand Axe"): grey rock or flint
  knapped with a hammerstone at a crafting spot, not ground; it cuts bush stems (new
  group `brush`) in 1 s where the hand takes 3.5 s, and cannot fell trees; some 180
  stems.
- The prepared carry a tarp, a sleeping pad and nylon cord. The tarp is pitched as a
  lean-to (FM 21-76, pp. 39-40, the poncho lean-to) over two squares, from 2 m at the
  front to the ground a square behind; nothing beneath it is under open sky, and it
  keeps off the wind from behind; dug, it comes down whole. The pad is a mat like the
  bedding, 0.35 m2 K/W. Nylon cord is cord (group `cord`), as grass cord is: recipes
  now take any cord. Mats are registered by `sa_shelter.register_mat`; the body's sky
  test is `sa_body.open_sky`.
- A tool in the hand is a better hand (`sa_craft.better_hand`): whatever the bare hand
  gathers (soil, gravel, grass, leaves, bush stems, a boulder), any tool gathers in
  0.8 of the hand's time and a stick in 0.9, or faster where the tool has a time of
  its own; a blunt edge is never slower than that. A water bottle is no tool. Digging
  soil wears a tool: some 15 digs blunt an edge or use up a flint blade or hand axe.
  The stone axe cuts brush in 0.8 s.
- Wet things carried: a fire stack or fire put out that got wet where it lay keeps
  its wetness when picked up, and set down again does not light or catch. What you
  carry does not get wet from your clothes (it did, briefly: after a swim no fire
  could be made).
- The field guide (`mods/sa_guide`), carried by the prepared: four chapters (keeping
  warm; fire; stone, wood and cord; edges and tools), each entry what a thing is for
  and how it works, with its source, and how it is made, read from the recipes when
  opened. A check fails if anything that can be made is missing from it.
- Practice with friction drills (after Plant, Primitive Technology, 2019, "Fire
  Sticks"): each try with a drill is practice with that kind, and an ember takes
  strokes/(1 + tries/50): half after 50 tries, one try at last.
- Rain and snow from Minetest Game's cloud noise (`mods/sa_body/weather.lua`, wrapping
  `weather.get`): rain wets clothing in the open by the body's top and wind-driven
  side, not under a roof; the sky darkens and particles fall. The prepared wear a
  poncho (keeps out nine tenths). The display names the rain.
- Reach limited to the eight squares around the one you stand on (the ground at their
  middles, 2.04 m from the eyes); no item reaches further than the hand.
- Putting fires out, as in Exile: struck with earth (Minetest Game's crumbly nodes) a
  fire goes out and keeps its unburnt wood; it is relit by any fire-lighter and can be
  dug and carried with its wood. Nothing else puts it out (no tool digs it); a bare
  hand is burned. A fire that burns out leaves wood ash (Birkby 1990, p. 93).
- Fire drills wear only in tries at a fire stack (or a fire put out), 120 tries each:
  some ten fires by hand, twenty with the bow.
- The flint flake is now the Flint Blade, drawn as Minetest Game's knapped point (the
  same picture as Exile's stone knife); flint itself is the Flint Nodule, drawn as a
  rounded stone. Item names are unchanged.
- Reach: also the floor of a hole one deep in the eight squares around (2.85 m from the
  eyes; it was 2.04 m, and the user could not place into a hole beside them).
- Slopes are made only from blocks dug as themselves (not grass, litter, snow or moss
  on soil, nor clay); moss permafrost digs as permafrost, stony permafrost as
  permafrost and a rock (Minetest Game drops both as they are). The lever and the
  slopes come last in the crafting list.
- Lying, fire anywhere under the body (not only under its anchor) burns you awake.
- Fire spread and wet/dry (`mods/sa_fire`): a fire lights flammable things around it
  by kind (tinder, dead wood, pine, green), upward twice as readily; wood placed is cut,
  dead wood; wet things (beside water, or in the open in rain and six game hours
  after) do not catch, and wet tinder cannot be lit; rain costs an open fire wood
  (0.14 kg/h per mm/h) and puts out a small one, wet; wet wood smothers a smaller
  fire. Burnt out in the air, a fire leaves nothing. Rain is known at players
  (`sa_body.rain_near`).
- Grinding spot (free, on rock only, as Exile's): stone axe heads (a hard rock, sand,
  another rock as hammerstone) and sharpening stones are ground there; the stone axe
  is fitted at the crafting spot (no longer made there in one step).
- Loose stones and boulders halved (new land only).
- Edged tools (`mods/sa_craft/edges.lua`; the user's design): the wear bar is the
  edge; dull tools cut slower and steel never breaks; a sharpening stone (three rocks
  and sand) hones axes and knives; rock nicks the steel axe, which becomes a nicked
  axe (half speed on wood) until its nicks are ground out with sand; hafts break now
  and then (an axe head, kept edge; a haft from a stick with a blade); a stone axe
  (rock, haft, cord; another rock kept as hammerstone). Knives now dull (they never
  did). The prepared carry a sharpening stone.
- The crafting mod: a tool may also match an ingredient (then one more is needed);
  recipes can carry state from what they use up (`after_craft`).
- Digging stick (a stick shaved to a point, with a blade): digs soil and gravel
  faster than the hand; a plain stick no longer digs.
- Lever (two sticks; wears), as Exile's: punch turns a block, the place key tips it
  over, after a node's own action; bedding cannot be turned. Uses Minetest Game's
  screwdriver rotation (the mod is now vendored; the screwdriver cannot be made).
- Slopes by hand: a block of soft ground is shaped into a straight slope at the
  crafting spot, one for one. Not rock (rock slopes existed briefly; any placed are
  aliased to their rock).
- The axe breaks rock (stone, cobble, sandstone), in 6 s a block, a tenth of its life
  each: a way out for the trapped, not a way to mine.
- The display's heat line starts with the net heat balance, signed.
- Leaves and bushes drop no saplings.
- Bedding is a mat two squares long (Exile's sleeping mat: shape and textures), laid
  away from the placer; either half goes with the other.
- Shelter and rest (`mods/sa_shelter`): lying down (empty hand on the ground, or on
  bedding of leaves and grass) with ground contact through bedding; the reserve
  refills fully only lying down (standing, at a quarter of the rate). Wind depends on
  the walls around the body (`sa_body.exposure`) instead of the sky above.
- Plan notes (the user): fire that spreads by kinds of wood; drill woods; walking stick
  and spear; light; darker nights, overcast and moon phases.
- Fire (`mods/sa_fire`): tinder (dead grass; wood shavings carved with a blade), fire
  stacks of tinder and kindling, flint and steel that lights only a fire stack, a fire
  that burns its fuel on the heat clock and radiates heat, which raises the body's mean
  radiant temperature (`sa_body.irradiance`, `situation.mean_radiant`). The flint and
  steel moved from the starting kit's mod to `sa_fire` (its old name is an alias, so
  kits in existing worlds keep it). Hand drill and bow drill, whose tries cost stamina
  (`sa_body.exert`). Logs split into sticks with an axe or sheath knife and a baton.

- Slopes on soft ground: naturalslopeslib (Karamel, LGPL 2.1+), unchanged from Exile,
  with slopes for Minetest Game's soils, sands, gravel, snow and clay, made when the
  map is generated (`mods/sa_world`). The checks now also generate land (fixed seed)
  and look for slopes and loose stones in it.
- Plan notes (the user): fire stacks and things from sticks; sticks from logs with an
  axe or sheath knife; knives by what they do (the pocket knife for durable fine
  work); salt and fresh water; fewer apple trees.
- Stamina (first called wind) and reserve (`mods/sa_body/effort.lua`, ROADMAP 2b). Stamina is the work above
  critical power: climbing and jumping take it, a couple of minutes' rest gives it
  back, and without it you cannot jump. The reserve, about 2,000 kcal, is drawn on by
  all work above rest, shivering included, and refills during light activity, but not
  while you are cold, shivering or hypothermic (the user found it rising in the cold);
  below a
  quarter you are tired, slower, and shiver less, so a dry cold night now wears you
  down. Climbing and descending cost by height (Margaria 1968). The display shows
  both. The body model takes `shiver_cap`, the share of the shivering limit available.
- Fire and things made from sticks in the plan (Phase 3), from the user's notes.
- Starting conditions (`mods/sa_start`): at the start of each life you choose to be
  prepared, partly prepared or unprepared, which sets your clothes (measured
  insulation, Lee, Zhang and Arens 2013, combined for core and limbs by
  `tools/derive_clothing.py`) and your kit: steel axe, sheath knife, flint and steel,
  steel bottle and food; pocket knife and plastic bottle; nothing. The body runs only
  once a life has begun. `tools/validate_body.py` reports do-nothing times by
  starting condition.
- The body in the game (`mods/sa_body/situation.lua`, `player.lua`): the model runs
  per player on the heat clock (0.15), with a first climate, immersion by depth,
  clothes that soak and dry, activity levels, a display of temperatures and heat by
  cause, slowing as the limbs cool and death at blackout.
- Rocks, flint nodules and boulders on the ground (Exile's meshes); boulders break
  into rocks; sticks from leaves, bush stems and dead shrubs; the stick as a digging
  stick; Exile's scratcher and symbols (`mods/grafitti`, `mods/sa_craft/marks.lua`).
- Menu icon (from Survive); author in `game.conf`.
- The game: `game.conf` (damage always on, creative mode off), a 40-minute day
  (`minetest.conf`).
- `mods/mtg`: 19 mods of Minetest Game, unchanged, for the world.
- `mods/sa_world`: no crafting-grid recipes; tree trunks cannot be broken by hand.
- `mods/crafting`: Exile's copy of rubenwardy's crafting mod, with `tools`, items a
  recipe needs but does not use up.
- `mods/sa_craft`: crafting spot; grass is fibre; grass cord (4 grasses); a flint
  flake (flint, with a rock as tool). Sources in the code. Gravel gives only gravel.
- `mods/sa_body/init.lua`: the body model loads in the game (not yet run per player).
- `mods/sa_check` and `tools/check_game.sh`: the rules checked in a headless server.
- `tools/derive_params.py` and `mods/sa_body/params.lua`: two-segment anatomy and
  tissue values added up from JOS-3.
- `tools/validate_body.py`: checks against Transport Canada TP 13822 (2003), energy
  balance, the shivering cap and ordering in air; prints the first balance sheet.
- `tools/body.py`: loads the Lua model into LuaJIT for the tools.
- Roadmap: one clock per stock (heat, water, food), from the user's targets.

### Accepted differences

- The model is meant to be reasonable and playable, not exact (user). In cool air it
  loses heat faster than Gagge's model; in the model alone shivering never tires (in
  the game the reserve tires it); there is no hands node.
  `tools/test_body.py` reports the comparison with Gagge instead of failing on it.

### Fixed

- Shivering, skin blood flow and sweating flipped between two values from one real
  second to the next in moderate cold (shivering between about 50 and 420 W): they
  were taken from the last step's skin temperature, and the skins hold no heat. Now
  controls and skins are solved together. On average the flip had cost up to half a
  degree of core temperature and a third more of the reserve.
- Climbing speed on anything climbable was slowed twice by cold limbs and tiredness: the
  engine multiplies `speed_climb` by `speed`, and both were set.
- The field guide still said that what you carry is as wet as your clothes; carried
  things have stayed dry since that rule was dropped.
- Stamina recovered while swimming, and a swimmer was cooled as a wader: holding the
  jump key, Luanti floats a swimmer with the feet near the surface, bobbing above it,
  so the body's water samples read knee deep or dry. Out of your depth is now the
  water two nodes deep or more at the feet or just under them, and there the body is in
  the water to the neck.
- Splitting a log needed a stick as a baton even with an axe, so a prepared player
  without sticks could not split wood; an axe now splits alone (a sheath knife still
  needs a baton).
- Fire drills lit by a flat chance per try (1 in 6, 1 in 12), with no sign of progress,
  so a dozen tries often failed; each try now builds heat in the notch, which cools
  when the work stops, with smoke showing how near the ember is (FM 3-05.70, para.
  7-29): some five tries with the bow, nine by hand.
- A burning half of a sleeping mat took the other half with it (so a mat burnt as one
  square); the other half is now left to burn on its own.
- The desert sand slope had lost its slope groups: Minetest Game's farming changes
  desert sand after the slopes were made, and the slope library passes such changes
  on by replacing the slope's groups. Slopes are now made after farming loads.
- Leaving the game while lying down logged a warning (getting up a player already
  gone); lying now simply ends with the player.
- The empty hand's place action (lying on bare ground) took the place of every
  node's own action: the crafting spot could not be opened with an empty hand, and
  bedding laid you on top of its square, about a metre up, facing where you looked.
  The pointed node's own action now comes first, as in the engine's default.
- Lying down: the body turned with the camera; it is now attached to an unseen spot
  and stays put. The spot was first an invisible sprite, which gave the body nothing
  to hang from and no turn, so the body lay where and as it stood; it is now an
  upright sprite with a clear texture, as Exile's, so the body lies along the mat,
  centred on it.
- A dry shrub gave only a stick; it now gives itself (tinder) and a stick.
- A carried fire put out could not be fed to a fire; it now gives its wood.
- Fire-lighters took a try, with its work and wear, at anything, a lit fire included;
  now only at what they can light.
- Streaked textures on dirt slopes: their side tiles were clamped at the edge
  (Minetest Game's `tileable_vertical = false`); on slopes they now tile.

## [0.0.1] — 2026-11-27

### Added

- README, roadmap and GPLv3 licence.
- `mods/sa_body/model.lua`: the two-node model of human temperature regulation
  (Gagge, Fobelets and Berglund 1986), ported from pythermalcomfort 4.8.1 to pure Lua.
  One-minute steps; reports core and skin temperatures, heat flows in watts (with the
  sensible loss split into convection and radiation), water loss and energy spent.
- `tools/test_body.py`: checks the port against pythermalcomfort over 2,016 conditions;
  all agree exactly. A copy of the model with one constant changed fails the test, so
  the test can detect a faulty port.
