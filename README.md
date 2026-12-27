# Stay Alive

A wilderness survival game for [Luanti](https://www.luanti.org/) (formerly Minetest),
built from survival manuals.

> **Status:** unreleased, playable for testing. You choose how prepared you are; keep
> warm with clothes, fire and shelter (the body model runs for each player, and the
> display says how you feel); find water; gather plants, dig for grubs and
> worms, and hunt and trap fish, rabbits and birds; make tools from sticks, stone and
> flint, and fell trees; boil water and cook over a fire, or risk illness from what
> you swallow. Not yet: injuries, and sound. See
> [`ROADMAP.md`](./ROADMAP.md) for the plan and [`CHANGELOG.md`](./CHANGELOG.md) for
> what changed.

## The idea

You are alone in the woods with whatever you happened to bring. You stay alive by
doing what the manuals say: shelter, fire, water and food, in the order the weather
demands. The rules of the game come from a physical model of the body and from the
manuals, not from arbitrary meters, so what keeps you alive in the game is what would
keep you alive outside it. You can lose easily; you can also learn not to.

## Design principles

1. **One body model.** A heat and water balance of a person: a core (head and trunk)
   and limbs, each with a skin, built from JOS-3 and Gagge, Fobelets and Berglund
   (1986). Every gain and loss of heat is labelled with
   its cause: activity and shivering, air and wind, radiation to the sky or from a
   fire, wet clothing, the ground you lie on, the water you are in, sweat. Cold water,
   wind chill, wet clothes, cold ground and sweating in the cold all follow from the
   physics, not from separate rules, and the game shows you the budget.
2. **Things have properties.** A stick probes, and shaped it digs or levers; a rock
   hammers and knaps; a flint flake cuts. Recipes exist only for real changes of
   material: twisting fibre into cord, knapping, lashing, a bow drill, drying, cooking.
   Better tools make work faster; they do not unlock it.
3. **Sources.** Every rule, recipe and number cites a manual and page, or is marked as
   a game choice.
4. **Easy to lose, possible to learn.** Balance is a table of numeric targets (how long
   you last doing nothing, by season and starting condition; how far to water; how
   much foraging buys a day's food) checked by script and adjusted by playtesting.

## Starting conditions

You choose at the start of each life.

| Condition | What you wear | What you carry |
|---|---|---|
| Prepared | Turtleneck, hooded down jacket, ski trousers, gloves, hiking shoes (3.4 clo), poncho | Steel axe, sheath knife, sharpening stone, flint and steel, lighter, tarp, sleeping pad, nylon cord, fish hooks, lantern, steel water bottle, a day's food, field guide, phone (charged), banknotes, shoelaces |
| Partly prepared | T-shirt, long-sleeved shirt, jumper, jeans, trainers (1.0 clo) | Pocket knife, lighter, plastic water bottle, phone (60%), banknotes, shoelaces |
| Unprepared | T-shirt, jeans, trainers (0.5 clo) | Lighter, phone (25%), banknotes, shoelaces |

The clothing is insulation measured on a thermal manikin, part by part (Lee, Zhang
and Arens, as tabulated in pythermalcomfort). `tools/derive_clothing.py` splits the
measured outfits into garments, which add up to them again.

## What works now

- `mods/sa_body/model.lua`: the body model, two segments (core and limbs) that store
  heat, with skins that lose it to air, water or ground through clothing. It reports
  core, limb and skin temperatures, each heat flow in watts by cause, water and
  energy spent, and two end points: limbs that fail, and blackout.
- `tools/validate_body.py`: checks against published cold-water figures (core
  cooling, and the time until the limbs fail), that water is worse than air and wet
  worse than dry, energy balance and the shivering limit. All pass.
- `tools/test_body.py`: reports how the model differs from Gagge's two-node model in
  mild conditions (in cool air its skin is warmer and its core cools faster).

The model aims to be reasonable and playable, not exact; ROADMAP.md, Phase 1b, lists
what it leaves out.

In the game:

- Minetest Game's world, with all its crafting-grid recipes removed; tree trunks cannot
  be broken by hand (`mods/sa_world`).
- Exile's crafting mod in place of the grid, extended so a recipe can need a tool that
  it does not use up (even one that is also an ingredient: a rock pecked with another
  rock), and can carry state from what it uses up (`mods/crafting`).
- Edged tools (`mods/sa_craft/edges.lua`): the wear bar is the edge. Axes and knives
  dull with use and cut more slowly (a blunt edge three times as slowly), but steel
  does not break; a sharpening stone (three rocks ground flat with sand at a grinding
  spot; the prepared carry one) hones them at a crafting spot. An axe used on rock becomes a nicked axe,
  slow on wood until the nicks are ground out with sand on the stone. Wood, leaves,
  grass and snow are clean cuts (snow costs no edge); soil, sand and gravel blunt an
  edge; rock, ice, frozen ground and boulders blunt and nick it; loose stones and
  flint, and the things the game makes (mats, a tarp, a fire stack or one put out,
  ash, the crafting and grinding spots), come up in the free hand, costing nothing;
  and the first two strikes on soil or rock in a row cost nothing either (a
  misclick). Now and then a haft breaks (some 500 cuts a steel axe, 200 a stone one;
  one strike in ten on rock), leaving the head: carve a haft from a stick with a blade and fit it; the
  head keeps its edge. A stone axe: its head a hard (grey) rock pecked with another
  rock at a grinding spot (free, placed only on stone, a boulder or sandstone, as
  Exile's) into a blank, which you grind there with sand by holding the dig key on
  the spot with the blank in hand, a few minutes, a bit at a time if you like
  (the blank keeps its progress); it is hard work for the arms, and some two minutes
  of it leave you out of breath; fitted with a haft and cord; a third of the steel axe's
  speed, and it cannot break rock. Felling takes half as long again as in Minetest
  Game (a steel axe about a second a trunk). Cut through a trunk and the tree above
  falls, away from you, and lies on the ground as seen from the stump: logs, branches
  beside them, leaves at the crown end to gather (`mods/sa_world/felling.lua`); fresh
  logs burn as green wood. A tree also falls, which way chance decides, as soon as a
  block of its trunk catches fire.
- Carrying (`mods/sa_world/stacks.lua`): stack sizes by bulk, as in Exile. Heavy,
  bulky things do not stack: a block of earth, sand, clay, gravel, snow, ice or rock,
  a log, a plank or a mat takes a slot of its own. Leaves, snowballs (a layer of
  snow), plants, saplings, rocks, apples, sticks, hafts, flint, sharpening stones and
  lumps of clay or ore stack to 8; small things (banknotes, cord, shavings, berries)
  to 16. The crafting page's trash slot is on the search row,
  left of the search box.
- Materials (`mods/sa_craft`): rocks and boulders lie on gravel, bare stone and cave
  floors, and on soil or sand mostly beside bare rock, as at the foot of a rock step,
  only now and then elsewhere; flint nodules on gravel and beaches, and rarely on
  soil (Exile's meshes); rocks and flint
  are picked up by hand. Leaves sometimes give a stick, and bush stems and dead shrubs
  break into sticks. A digging stick (a stick shaved to a point) digs soil and gravel
  faster than the hand. Any tool in the hand gathers what the hand does (soil,
  gravel, grass, leaves, bush stems, boulders) somewhat faster, a stick only just;
  digging soil blunts an edge. A lever (two sticks) turns blocks: punch to turn, place key to
  tip over. A block of soft ground as it is dug (dirt, dry dirt, permafrost, sand,
  gravel, snow) can be shaped into a slope, to walk up a step without jumping; the
  lever and slopes come last in the crafting list. Only the steel axe breaks rock,
  slowly, and it is nicked doing it. Grasses and cattail leaves are
  fibre.
- At a crafting spot: grass cord (4 grasses), a flint blade (flint, struck with a rock,
  which you keep), a hand axe (grey rock or flint knapped with a rock; it cuts bush
  stems into sticks in a second, not trees), rocks from a boulder (struck with a
  rock), and a scratcher (a blade retouched with a rock) that scratches Exile's
  symbols on surfaces. Flint nodules are drawn as rounded stones, the blade as the
  knapped point.
- The body (`mods/sa_body`): every real second each player's body is advanced on the
  heat clock (0.21 body minutes per game minute), in air whose temperature comes from
  the biome, height and time of day, with wind in the open and water near freezing in
  snow country. On clear nights under open sky the body also radiates to a sky colder
  than the air; clouds, a roof or trees keep that off, and most nights are clear. Water up to the knees, waist or neck soaks the clothes below it, and
  wet clothes dry in the air, from the body's heat, in some hours of game time, faster by a fire. Swimming fast (the Special key, E) is about half as fast
  as walking and hard work: moving in water to the waist or deeper costs about what
  walking uphill does, so it runs your stamina out in under a minute, and does not keep
  you warm. Without the key you swim at half that pace, which you can keep up. Out of your
  depth the jump key keeps your head up, each push costing what a jump does on land;
  without stamina, or with failing limbs, you sink and drown. Keeping still costs no
  more than standing, so you can rest between pushes. The
  display, top right, says what you feel and no numbers: always how warm (cool, cold,
  shivering hard, warm, sweating), and, when there is any, numbness, thirst, hunger,
  short breath, tiredness and illness. Each sign comes before the effect it warns of. One
  is false: below a core of 33 °C you feel warm. `/numbers` in the chat shows the
  temperatures, heat, energy and water behind it, for testing, or hides them again. Limbs below 32 °C slow you down; at 28 °C they fail; a core
  below 30 °C is a blackout, and alone in the cold that kills you.
- Clothes (`mods/sa_clothing`). The inventory's Character tab, after Exile's, has slots
  for what you wear beside a picture of you wearing it: move a garment there to put it
  on, out to take it off (shift-click does either). One of each kind is worn: undershirt,
  shirt, jumper, jacket, trousers, gloves, shoes, poncho. The tab says how warmly you
  are dressed and how you are. Taken off, a wet garment keeps its share
  of the water, wrung out if it was soaked, and brings it back; it does not dry while carried. Clothes come off into
  the inventory; from there the place key (or dropping) lays them on the ground, where
  they stay, dry in the air, faster by a fire, and get wet in the rain. The lighter can
  be laid down too.
- Too hot: the display and the tab say when you sweat, and when you sweat hard; from a
  core of 38.5 C you are overheating, from 39.5 weak and dizzy with heat exhaustion, and
  slower from 39; above 40.5 C, heatstroke (FM 3-05.70, 2002, 4-106), you collapse, and
  alone that kills you. A message says so at each step. Walking on in the winter kit at
  20 C, you overheat after some six game hours and collapse after thirteen or so; with
  the jacket off, never. Not yet: sweat soaking the clothes; the sun's heat.
- Fire (`mods/sa_fire`): tinder (dead grass, cattail fluff, shavings carved from a stick, banknotes,
  which a fire stack takes only when the rest has run out),
  a fire stack of tinder and kindling, lit only by flint and steel, a lighter (which
  gets wet out of your depth, or lying in the rain, and will not light for some six
  game hours) or a hand or bow drill (hard work, which
  takes stamina); these also light dry grass and shrubs where they grow, but tinder
  alone burns out in seconds unless fed sticks; the fire burns the wood it
  is fed and warms anyone near it, and `/numbers` shows by how much. Blocks around
  the fire and around you (behind the fire, at your back, a roof) give back part of
  its heat. Earth (soil,
  sand, gravel, snow) puts it out and it keeps its unburnt wood, to be relit or carried;
  nothing else puts it out, and a bare hand is burned. A fire that burns out leaves ash.
  Everything touching a fire has a flammability from -1 to 1. Above 0 it catches, most
  readily across a face of the fire's square, less across an edge, least across a
  corner, upward faster: tinder, a fire stack and charred wood (1) at once at any
  touch, dead wood (fallen or cut logs, planks) in about a minute, pine in minutes,
  green plants, bedding made of them and live broadleaf trees only slowly. Below 0 it
  puts the fire out: water at once at any touch; snow and ice melt as they do it
  (snow melts away, ice to water), so clear the snow from around a fire. Rock and
  earth (0) do nothing. Wet things do not catch: anything beside
  water, or open to the sky while it rains and for six game hours after. Wet tinder
  cannot be lit, so in rain make fire under cover; rain costs an open fire wood and
  puts out a small one, which stays wet as long, and wet wood fed to a smaller fire
  smothers it. What you carry stays dry, whatever your clothes; a fire put out wet,
  or a stack or fire taken up wet, stays wet, carried or not, and dries six times as fast beside a burning fire. Practice makes
  friction drills easier: every try counts, until one
  try brings an ember (Plant, Primitive Technology).
  Logs split into sticks with an axe, or a sheath knife and a stick as a baton.
- Rain (`mods/sa_body/weather.lua`): it rains when Minetest Game's clouds are thick,
  about one hour in ten; rain wets your clothes in the open, more in wind, and a roof
  keeps it off. The prepared have a poncho. Below freezing it snows.
- Reach: standing on a square, you reach the eight around it, and the floor of a hole
  one deep in any of them (2.85 m from the eyes, where Luanti measures it; so on the
  level, the ground two squares away).
- Shelter and rest (`mods/sa_shelter`): lying down to rest, on the bare ground or on
  bedding of leaves and grass; the reserve refills fully only lying down. Walls cut
  the wind. The prepared carry a tarp, pitched as a lean-to over two squares (no rain
  beneath, no wind from behind; FM 21-76's poncho lean-to), a foam sleeping pad and
  nylon cord.
- Slopes on soft ground (`mods/sa_world`, with Exile's `mods/naturalslopeslib`): the
  bare edges of soil, sand and gravel are half-block steps, so you walk up gentle
  ground without jumping.
- Stamina and reserve (`mods/sa_body/effort.lua`), shown under the temperatures. Climbing
  and jumping take your stamina (about 35 blocks of steady climbing empties it); a couple
  of minutes' rest brings it back, and without it you cannot jump. Hard work with the
  arms (chopping, digging earth, sand or snow, breaking rock or ice, prying boulders,
  grinding) takes it too: about two minutes of it leave you out of breath, and then a
  dig does nothing until you rest. Gathering leaves and grass takes none, and loose
  stones and flint come up for nothing. A day's walking,
  and shivering through a cold night, use up the reserve; below a quarter you are
  tired and slower; the body shivers on, as hard, burning fat, until shivering itself is
  spent (in hours when hard, a day and more when moderate) and fades. Rest refills it from the body's fat, most of the way in a night, but not while you are cold (shivering,
  or hypothermic). The Special key (E), held with a direction key, runs, for more of
  the reserve over the distance, and takes your stamina as walking uphill does (out of
  breath in some 50 seconds on the level; a slope's climb adds to it); out of breath
  you only walk. The sneak key
  creeps, which is light work. Backward you go at 0.6 of your forward speed, sideways
  at 0.4.
- Things fall (`mods/sa_world/falling.lua`): earth (soil, sand, clay, snow and their
  slopes), sawn wood, logs not part of a standing tree, and a burning fire fall when
  what holds them up is dug away, as sand does in Minetest Game, or when they are
  stepped on with nothing under them (an overhang over a cave); rock, frozen ground,
  standing trees, leaves you place and the tarp stay up (leaves and the tarp stand
  for brush over a frame of poles). Earth touching water is wet, and dug it stays
  wet (`mods/sa_world/wet.lua`): it puts out a fire it touches, and a fire will not
  light on it. A log from a felled or living tree stays green wood when carried.
- Water (`mods/sa_body/fluids.lua`, `mods/sa_water`). The body loses water in breath,
  through the skin and as sweat (the heat model's figures, more with work and heat)
  and as urine, on the reserve's clock: some two litres a game day at rest in mild
  air (FM 21-76, 1992: 2 to 3 litres a day at 20 C, p. 16). Thirsty at 2% of the body's
  fluids, weak and slower from 5%, a crawl at 10%, dead at 15% (pp. 16-17); with nothing
  to drink, in comfortable air, some two and a half game days with four hours' walking a
  day, about four standing and sleeping (the body's store of water, like its fat, is less
  than a man's, a game choice; what it loses and drinks is not). Drink by hand (the place key at water, a
  quarter litre a sip, thirsty or not, a litre at a time, as the stomach passes it on
  at a litre an hour) or from a bottle (the kit's, a litre, full at the start: the use
  key drinks, the place key at water fills it); each sip says how much, and the bottle shows
  about how much is left, to a tenth of a litre. All water is fresh for now. Untreated
  water can make you ill (below): one sip in 50 of still water, one in 200 of a stream's,
  twice that at a muddy edge (game choices). Boiled, it is safe: set the steel bottle
  on top of a burning fire with the place key (punch it to take it off; pointed at it
  says heating, boiling or boiled, and it steams while it boils), which takes some five
  minutes a litre to come to the boil and then a minute (FM 21-76, p. 61); left on, it
  boils away, a litre in about four real minutes; a plastic bottle would melt. What you set out with is safe. Not yet:
  salt seas, rain caught, snow and ice melted, purification tablets. Springs
  (`mods/sa_water/springs.lua`) rise on soil slopes above the sea as the map is made:
  each one's stream runs down the steepest way, fills hollows into ponds up to the
  rim (no higher than the spring) and runs on, across map chunks, until it meets
  other water, sinks into a hole or reaches a size limit. Rare for now: about one in
  a square 500 m a side (the setting `stay_alive_springs`).
- Food and fat (`mods/sa_body/effort.lua`, `mods/sa_food`). Metabolism up to resting
  draws on the body's fat (some 12,800 kcal; even at rest a day costs some 2,250), work
  above it on the reserve, which rest refills from fat. Fasting at rest, fat and reserve
  last 6.6 game days, some five and a half with four hours' walking a day; with both gone you die of hunger. The use key eats: food shares
  the stomach's litre with water and passes on at 2.5 kcal a minute, filling the reserve
  first, then fat. Foods carry their real energy, which the guide and this file give, not
  the items: an apple 95 kcal, a handful of blueberries 57, a packet of the kit's trail
  food 500; a handful of grubs 37, of worms 13; a water lily's rhizome, peeled, 240, a
  cattail's, chewed, 60; a dandelion, leaves and root, 22; kelp 86. Digging a rotting log,
  or the earth under one, finds grubs and worms now and then where the ground is not cold;
  raw, one handful in 20 makes you ill (game choice; "you should, if possible, thoroughly
  cook all food sources whenever possible to avoid illness", Larsen ed., 2017, ch. 8);
  grubs can be roasted on a fire, worms not.
  Cattails stand in water a square deep and water lilies float on water a square or two
  deep, each in patches (a pond ringed with them, the next bare); cattails not in the
  cold, nor at the shores of the deserts, only at their springs; a cattail dug gives its
  rhizome, leaves (fibre) and fluff (tinder); a lily's rhizome is dug standing in the
  water, as earth is (hard work, quicker with a digging stick). Mushrooms are not eaten. `/numbers` shows
  fat and what is digesting. Wild fruit is rare: one tree in ten bears apples, and picked
  fruit does not grow back. Raw fish and meat (one portion in ten) and the rhizomes of
  water plants (one in 20) can make you ill (game choices; FM 21-76, pp. 37, 75, app. B
  p. 462); roast them on top of a fire (they steam once nearly done and brown when done),
  which costs them nothing in food value; left on to three times their time they burn
  black and are no longer food. Not yet:
  hunger as a sign, soup, smoking and drying.
- Illness (`mods/sa_body/illness.lua`). Whether something you swallow makes you ill is
  settled as you swallow it. Two kinds, one of each at a time, both at once if it comes
  to that. An infection, from untreated water and raw food, shows 18 to 30 body hours
  later, about a game day, and lasts 20 to 28 (game choices; dysentery takes 1 to 2 days
  to show and lasts 5 to 7, Oxford Handbook of Clinical Medicine, 10th ed., 2017, p.
  431): diarrhoea and fever. Food poisoning, from food gone off, shows 1 to 6 body hours
  after eating (FM 21-76, p. 95) and lasts 8 to 16 (game choice): vomiting as it begins
  and about every three body hours after, which empties the stomach of its water and
  food, and diarrhoea, no fever. Both act through the body, not as a penalty laid on
  top: diarrhoea costs 1.5 L of water a game day besides the usual, half of the food that
  leaves the stomach is wasted, and the infection's fever raises the core's set point
  1.5 C, so in mild air the body runs hot (38.3 C) while in the cold it cannot reach that
  and only shivers somewhat more. The weakness the manuals describe follows from the
  water lost. Every illness keeps its cause, and the message when it begins names it.
  Not yet: wounds and their infections, mushrooms eaten at a risk, the metabolic cost of
  a fever.
- Food that goes off (`mods/sa_food/spoil.lua`). Fish and meat, raw or roasted, and whole
  rabbits and birds, and grubs and worms, go off in three stages, fresh, going off,
  spoiled, which the name and the picture show. A stack moves on a stage by chance, at a
  rate the air where it is carried sets, rather than by its age, so like stages stack.
  A whole stack goes off as one, all the fish in a slot together, in the slot where it
  lies, so a full inventory never needs room for it (my choice, which the user accepted,
  2026-12-19: one at a time would need a free slot, or a rule for when there is none).
  On average each fish keeps as long as it would alone; splitting or joining stacks
  changes only whether they go together or scattered. Game choices, for want of
  a source to hand: at 20 C a raw fish is spoiled in about a game day, raw meat and whole
  animals, grubs and worms in about two, roasted food in half as long again; a fifth as
  fast near 0 C;
  not at all at 0 C or below. Roasting and cutting up keep the stage ("Cooking does not
  ensure that spoiled fish will be edible", FM 21-76, p. 95). Eaten going off, one in
  four poisons you; spoiled, three in four (game choices). Food spoils only in your
  inventory: not on the ground (Luanti removes dropped things after 15 real minutes),
  not in a trap, not on the fire. Not yet: smoking and drying to keep it ("Two days of
  continuous smoking will preserve the meat for 2 to 4 weeks", FM 21-76, p. 97).
- Fish (`mods/sa_animals`, on `mods/mobkit`): a few along the banks of still water two
  or more deep, the sea's included, not in caves (some 8 to 42 in a 480 m square of
  Carpathian land). Each place keeps a number (`numbers.lua`), which varies about what
  it can carry; fished out, it stays poor for days and fills again over weeks of game
  time as others move in. Fish are made from that number near a player, out of sight.
  A fish takes fright at a player
  within 6 m, or within 1.5 m of one creeping (the sneak key), and darts off. A
  spear takes a fish at rest one time in two, a fleeing one in eight; a stick struck at
  it (the digging stick) half as often; the hand one in twenty. Reach is short, so from
  the bank most fish are out of it without a spear. A fish must be gutted before it is
  eaten or roasted ("Gut fish that is more than 10 centimeters long", FM 21-76, p. 95;
  the user, 2026-12-19: "Since our fish are big, force gutting"): at a crafting spot
  with a blade, into a gutted fish, some 200 kcal raw or roasted, and offal. Offal is
  not food (game choice: the manuals keep heart and liver, left out by the user's
  choice, "just consider meat and offal"), but is bait for fish, and goes off fastest,
  in half a game day at 20 C. A whole fish is not bait ("why would I use a fish as bait
  to catch a fish"). The crafting mod gained `byproducts` for this (its README).
  For testing, the setting `stay_alive_test_hunting` makes ten times as many fish and
  rabbits, much less shy, counted apart from the game's own.
- Rabbits (`mods/sa_animals`): on open ground, about two to a hectare of grass, fewer
  among conifers, in snow and in deserts, in numbers kept as the fish's are. One freezes at a player within 28 m and bolts within 14, or 7 if you
  creep, faster than you run: away, then at a right angle, and so on, and now and then the wrong
  way. At ease, the rabbits or fish of a place keep about one home, and come back to it when chased off. Cut up at a crafting spot with a blade: four pieces of
  meat, some 170 kcal each, raw or roasted, and offal. The model is a simple one of our own.
- Birds (`mods/sa_animals/bird.lua`), three kinds on one body, each standing in for
  the birds of a kind of place, as the rabbit does for hares: the pigeon of woodland
  (pigeons, doves, grouse), roosting in treetops, about two to a hectare of woodland;
  the quail of open grass (quail, partridges), two to a hectare; the duck of still
  water and its shores (water and shore birds), one to some 100 squares of bank, a
  quarter as many in the deserts, none on the ice. They go in pairs and flocks: a kind
  holds a quarter of the land, in patches 64 m across, four times as thick there, and a
  frightened bird puts up those of its kind within 10 m. By day pigeons feed on the
  ground and fly up into the trees from a player within 12 m (6 creeping), coming down
  again when the fright passes; quail sit tight until you are within 3 m (1.5
  creeping), then fly low a short way; ducks swim by the bank, held afloat, and fly off
  over the water from 20 m (12 creeping), out of sight if no water is in reach. A bird
  flies up steeply, level, and down at the end. At night, and in heavy rain but for
  ducks, they roost (treetop, ground, water) and fly off only from one within 2 m who
  does not creep: creep up, and a bird is taken by hand one try in two. Plucked and cut
  up at a crafting spot with a blade: pieces of meat of some 125 g, 170 kcal each, one
  from a quail, two from a pigeon, three from a duck, raw or roasted, and offal. Their wings
  beat in flight. The model is our own, of boxes. In heavy rain rabbits go home and keep
  still; fish are unaffected.
- The spear (two sticks and a blade) reaches 1.2 m further than the hand, and its punch
  thrusts. The throwing stick (a stick and a blade) is thrown with the place key, and
  kills what it sweeps past on its way; so is the spear, whose point alone hits, and
  which stands in soft ground or wood until you pull it out. Aim decides. Thrown against
  stone or ice, either wears five times as fast.
- Traps (`mods/sa_animals/traps.lua`): a snare (cord and a stick) set on the ground, a
  fish trap (six sticks and two cord) set on the bottom of still water, and a fishing
  line (a stick, cord and a hook: a gorge, four whittled from a stick with a blade, or one
  of the prepared's four steel hooks) set from the bank on still water, its float on the
  surface. A trap takes only an animal that comes into its square, and then by chance: a
  snare one rabbit in four, a fish trap one fish in twenty, each one in two with bait; a
  line nothing unbaited, one fish in two baited, the bait with it, its float under while
  it holds one. One trap to a square. Near you, that is a
  rabbit or fish there in the world; away from you, it is worked out when you come back,
  from the animals about and how far their home is. Bait (fruit or trail food for
  rabbits; worms, grubs, offal or meat for fish) draws the animals whose home is within 16 m,
  and is eaten by one that comes and is not caught. A rabbit left in a cord snare may
  slip free (half within a game day). The place key takes the catch or baits the trap;
  digging takes it up.
- Light (`mods/sa_light`): a phone or a lantern lights the square at your head while
  you hold it, and a lantern set down lights the camp, until the battery runs flat
  (the phone some eight game hours, the lantern 24); the bar under the item shows
  the charge.
- The field guide (`mods/sa_guide`): chapters on keeping warm, fire, stone, wood and
  cord, edged tools, water and light; what each thing is for and how it works, with its source, and
  how it is made, read from the recipes themselves, so it stays in step with them.
  Punch or use it to read.
- Starting conditions (`mods/sa_start`): at the start of each life you choose how
  prepared you are, which sets your clothes, as the body model sees them, and your kit.
  The axe fells trees and the knives cut; the food is carried but has no use until
  food exists. The prepared carry a field guide.
- A 40-minute day; damage always on, creative mode off.
- `tools/check_game.sh` starts a headless server on a fresh world and checks these
  rules in Luanti itself (127 checks, including the per-player loop and the choice of
  starting condition with a stand-in player).

## Playing

Luanti looks for games in its `games` folder. For the snap, link the repository there
once:

```bash
ln -s ~/Projects/stay_alive ~/snap/minetest/current/games/stay_alive
```

Then start Luanti, choose Stay Alive and create a new world, and choose how prepared
you are. To make things, open the
inventory, click the crafting spot to make one, place it, and right-click it. The
place key does the same as a right-click, and can be set in Settings, Controls. With
the scratcher, the place key opens the symbols; punching a surface scratches the
chosen one. To make a fire: carve wood shavings from a stick with a blade, or pick dead
(dry) grass; at the crafting spot make a fire stack from two tinder and four sticks;
place it, and strike it with the flint and steel (punch) until it catches; feed it
sticks or logs with the place key. To put it out, strike it with a block of earth or
sand (punch); relight it the same way as a stack, or dig it to carry it with its wood,
then place it and light it, or feed it to another fire like wood. A dry shrub gives
itself (tinder) and a stick. Without flint and steel, make a hand drill (two
sticks, with a blade) or a bow drill (four sticks and a cord, with a blade) and use it
the same way: each try is hard work and takes stamina, and builds heat in the notch
(more smoke as it nears an ember: about five tries with the bow, nine by hand);
keep going, since the notch cools within a minute if you stop. To rest, lie down: the place
key with an empty hand on the ground, or on bedding (eight leaves or grasses at the
crafting spot; it is laid two squares long, away from you, and needs level ground);
move or jump to get up. A tarp is placed on the ground facing you: a lean-to over the
square pointed at and the one to its right, open towards you. Rest lying down refills your reserve, if you are not cold (shivering or hypothermic); bare
ground draws your heat, bedding keeps it. Walls of leaves or other blocks keep the
wind off; a roof keeps off the night sky. A log splits into sticks at the crafting spot with
an axe, or a sheath knife and a stick as a baton. To make a ramp, shape a block into a
slope at the crafting spot, place it, and turn it with a lever. The heat line of `/numbers`
starts with the net: plus, you are warming; minus, cooling. To try things out without gathering,
grant yourself creative in a test
world: `/grant singleplayer creative`.

## Running the tests

In Luanti (needs the game installed, as above):

```bash
tools/check_game.sh
```

The body model, outside Luanti:

```bash
python3 -m venv .venv
.venv/bin/pip install pythermalcomfort lupa
cd tools
../.venv/bin/python derive_params.py    # writes mods/sa_body/params.lua
../.venv/bin/python derive_clothing.py  # writes mods/sa_clothing/garments.lua
../.venv/bin/python validate_body.py    # cold-water figures and other checks
../.venv/bin/python test_body.py        # comparison with Gagge in mild conditions
```

`lupa` runs the Lua module in LuaJIT, the Lua that Luanti uses, so no separate Lua
installation is needed.

## Built on

- **Minetest Game** for the world, plants and basic nodes: 19 of its mods, unchanged,
  in `mods/mtg` (code LGPL 2.1+, media CC BY-SA 3.0; `mods/mtg/README.md` lists what is
  taken and what is left out).
- **naturalslopeslib** 1.5 by Karamel (LGPL 2.1+; models CC0, rough models by DanRPI),
  unchanged, from Exile, in `mods/naturalslopeslib`.
- **spears** by Echoes91, as shipped with Exile: its throwing and hitting sounds (CC BY
  3.0), in `mods/sa_animals` as `sa_animals_throw.ogg` and `sa_animals_hit.ogg`; how a
  thrown spear flies and sticks follows it (the code, LGPL 2.1, is not used).
- **mobkit** by TheTermos (MIT), unchanged, as shipped with Exile, in `mods/mobkit`.
  The fish's model and texture are Exile's gundu (Jan Wielkiewicz, CC BY-SA 4.0), in
  `mods/sa_animals` as `sa_animals_fish.b3d` and `sa_animals_fish.png`, a stand-in.
- **Exile** (GPLv3): the crafting mod by rubenwardy (LGPL 2.1+), in `mods/crafting`,
  with the change noted in its README; the grafitti API (AspireMint, adapted by Dokimi),
  in `mods/grafitti`; in `mods/sa_craft`, the crafting spot and its texture, the
  scratcher's symbols (Dokimi, CC BY-SA 3.0) and the rock and boulder meshes (Dokimi
  and Jan Wielkiewicz, CC BY-SA 3.0); in `mods/sa_fire`, the fire stack's texture
  (Dokimi, CC BY-SA 3.0); in `mods/sa_shelter`, the bedding's shape and its textures,
  from the sleeping mat (Dokimi, CC BY-SA 3.0), and the way of lying a body on an
  unseen spot, from `bed_rest`; in `mods/sa_fire`, the extinguished fire's texture
  (Dokimi, CC BY-SA 3.0) and the ash's (cx384, WTFPL); in `mods/sa_craft`, the grinding
  spot and its texture (Dokimi, CC BY-SA 3.0); in `mods/sa_craft`, the lever and its texture (Dokimi, CC BY-SA 3.0). The fire's flame and the flint and steel use Minetest Game's
  fire textures, and the field guide its written book's. The menu icon is from Survive, Dan McNeill's
  Exile fork. Planned: the temperature field, the illness
  framework, the shelter check and the rest of the animal ecosystem (breeding),
  credited file by file when copied.

## Sources

The manuals the game draws on, all in the author's library:

- U.S. Department of the Army, *Survival* (FM 21-76), 1992
- Bradford Angier, *How to Stay Alive in the Woods*, 1956
- Dave Canterbury, *Bushcraft 101*, 2014
- J. Wayne Fears, *The Scouting Guide to Survival*, 2018
- Boy Scouts of America, *Fieldbook*, 4th ed., 2004

For the body model: A. P. Gagge, A. P. Fobelets and L. G. Berglund, "A standard
predictive index of human response to the thermal environment", *ASHRAE Transactions*
92 (1986); ASHRAE Standard 55-2020; pythermalcomfort (Tartarini and Schiavon, MIT
licence). For the starting clothing: J. Lee, H. Zhang and E. Arens, "Typical clothing
ensemble insulation levels for sixteen body parts", CLIMA 2013. For wind and the
reserve: R. Margaria (1968), efficiencies of positive and negative work in walking;
Poole et al. (2016) and Skiba et al. (2015) on critical power and W'; the FRIEND
registry (Kaminsky et al. 2015) for VO2max; Ainsworth et al. (2011), the Compendium
of Physical Activities.

## Licence

GPLv3 (see `LICENSE`), including Stay Alive's own textures. The pictures in
`mods/sa_clothing`, drawn on Minetest Game's character (Jordach), are CC BY-SA 3.0, as it is. Copied mods and media keep
their own licences, given above and in their folders.
