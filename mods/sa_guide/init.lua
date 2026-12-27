-- Stay Alive: the field guide (the user, 2026-11-28: "a kind of manual ...
-- describing, to some extent, the recipes and effects/uses of the various
-- tools ... at least for the prepared character ... part of the purpose of the
-- game is to teach"). The prepared carry one (mods/sa_start).
--
-- Each chapter is a few entries: what a thing is for and how it works, in the
-- game and in life, and the source. Under each entry, how it is made, read from
-- the recipes themselves (mods/crafting) when the guide is opened, so the guide
-- cannot fall out of step with the game. Texture: Minetest Game's written book
-- (CC BY-SA 3.0).

local CHAPTERS = {
	{title = "Keeping warm", entries = {
		{title = "Heat in and out", text = [[Your body makes heat, more when you work, and loses it to the air, to wind, to water and to the ground you lie on. The display at the top right says how you feel. Numb hands and feet come before stiff ones, and stiff ones before arms and legs that will not obey; a cold core blacks you out, and alone in the cold that kills. Do not trust warmth that comes after hard shivering: if you were very cold, have done nothing to get warm, and now feel warm and drowsy, you are close to death. Keep your clothes on and get to a fire.]],
			source = [["When the core temperature reaches 35 to 32 degrees C ... sluggish thinking, irrational reasoning, and a false feeling of warmth may occur" (FM 3-05.70, 2002, 15-25)]]},
		{title = "Stamina and pace", text = [[Hard work takes your stamina: climbing, running, swimming fast, chopping, digging earth, breaking rock or ice, prying boulders, grinding. Gathering leaves and grass, and picking up stones, do not. A minute or two of rest gives it back; without it you cannot jump, and a hard dig does nothing. All work draws on your reserve, which lying down restores best. Hold the Special key (E) with a direction key to run, or to swim fast: you get there sooner, for more of your reserve, and either takes your stamina within a minute; out of breath you cannot hurry. The sneak key creeps, which is light work. Backward you go at little more than half your speed, sideways slower still.]]},
		{title = "Keep clothing dry", text = [[Wet clothing keeps out far less cold. Rain soaks you in the open, more in wind, and water soaks whatever it covers; in the air clothes dry, slowly. Rain gear sheds most rain: the prepared wear a poncho.]],
			source = [["D - Keep clothing dry" (FM 21-76, 1992, p. 148)]]},
		{title = "What you wear", text = [[The inventory's Character tab shows what you wear. Move a garment to a slot there to put it on, and out to take it off: one of each kind at a time. Dress for what you are doing: less when you walk or work, more when you stop, and everything for the night. Soaked clothes stay soaked while you wear them, but for what your body dries. Taken off, or up from the ground, they are wrung out, to wet and no drier: after rain or a swim, take them off and put them on again. A wet garment stays wet in your pack; it dries on you, or laid on the ground (the place key), sooner by a fire. Leave a clear square between: touching the fire, clothes catch once they are almost dry. Point at them to see how wet they are: soaked, wet, damp, or nothing said when dry. Wrung out, thin clothes dry in a few hours, a down jacket in most of a day by the fire. Before you swim, leave your clothes and your lighter on the bank.]],
			source = [["Wear your clothing loose and in layers"; "Adjust your clothing so that you do not sweat" (FM 3-05.70, 2002, p. 15-5)]]},
		{title = "Too hot", text = [[Working or walking in warm clothes, you sweat, which costs water, and then overheat. Take off a layer at the first sweat, before you are hot. Weak and dizzy, stop at once: clothes off, shade, or water to stand in, and drink. Go on, and heatstroke kills you.]],
			source = [["The breakdown of the body's heat regulatory system (body temperature more than 40.5 degrees C [105 degrees F]) causes a heatstroke" (FM 3-05.70, 4-106)]]},
		{title = "Out of the wind", text = [[Wind carries heat away. Walls keep it off: with walls of leaves, or of any blocks, on three sides, three quarters of the wind stays out, and a roof keeps off the rain.]],
			source = [["place the lean-to's backside into the wind" (FM 21-76, p. 46)]]},
		{title = "In the water", text = [[Water draws heat far faster than air, and cold water soon numbs the limbs. Out of your depth, push up with the jump key to keep your head up; each push costs what a jump does, and keeping still between pushes costs little. Swimming, or wading waist deep, is slow work: at an easy pace you can keep it up, but swimming fast (hold the Special key, E) soon takes your stamina; neither warms you. Without stamina, or with limbs failing from the cold, you cannot keep your head up, and you go under. Do not swim very cold water if you can go round it.]],
			source = [["Floating on your back takes the least energy" (FM 21-76, p. 164); "You must not try to swim or wade across a stream or river when the water is at very low temperatures. This swim could be fatal." (p. 186)]]},
		{item = "sa_shelter:bedding", text = [[Lying on bare ground, the ground draws heat through your clothes, pressed flat under you. A mat of leaves, pine needles or grass keeps most of it in. Lie down with the place key and an empty hand, on the mat or on the ground; move to get up. Only lying down rests you fully. Keep fires a square away: a mat is dry, and burns.]],
			source = [["Place straw, leaves, pine needles, or grass inside the shelter for bedding" (FM 21-76, p. 46)]]},
		{item = "sa_start:tarp", text = [[The prepared carry a tarp. Stand facing where you want it and place it on the ground: it is pitched as a lean-to over the square you point at and the one to its right, open towards you, and runs down to the ground a square behind them. Under it no rain falls, and the wind from behind is kept off; leaves or blocks at the two ends keep off more. Lie along it, a fire in front. Dig any part to take it down.]],
			source = [["Ensure that the back of your lean-to will be into the wind" (FM 21-76, pp. 39-40, the poncho lean-to)]]},
		{item = "sa_start:sleeping_pad", text = [[The prepared carry a foam pad. Place it as a mat of leaves is placed, and lie on it: it keeps out the ground's cold a little better than leaves, and it is there at once, wet weather or dry.]],
			source = [["When at rest, you lose as much as 80 percent of your body heat to the ground" (FM 21-76, p. 40)]]},
	}},
	{title = "Fire", entries = {
		{item = "sa_fire:fire_stack", items = {"sa_fire:fire_stack", "sa_fire:shavings"}, text = [[Tinder catches a spark or an ember, and the sticks over it carry the flame to the wood. Place the stack where you want the fire. Tinder must be dry: dead grass, a dead shrub, shavings carved from a stick, or banknotes. Green grass will not do. Dead grass and dead shrubs also light where they grow, but tinder alone burns out in seconds: feed it sticks at once, and mind the grass around it.]],
			source = [["The tinder must be absolutely dry" (FM 21-76, p. 66); "dead grass ... fine wood shavings" (FM 3-05.70, 2002, fig. 7-4)]]},
		{item = "sa_fire:flint_and_steel", text = [[Punch a fire stack, or dry tinder where it grows, to strike. About one strike in three throws a spark that catches, for little effort.]],
			source = [["The flint and steel method is the most reliable of the direct spark methods" (FM 21-76, p. 69)]]},
		{item = "sa_start:lighter", text = [[Everyone starts with a lighter. Punch a fire stack, or dry tinder where it grows, to light it: nine times in ten it catches. It lights some 200 fires. Carried in a pocket it is kept from the cold, but in water over your head it gets wet, and will not light again for some six hours. Leave it on the bank (the place key) before you swim.]],
			source = [["The rule of thumb for a lighter or other open-flame device is five seconds to ignite tinder"; "If for some reason the lighter gets wet, it will not light until it is dry again" (Canterbury, Bushcraft 101, 2014, "Lighters")]]},
		{item = "sa_fire:bow_drill", text = [[Punch a fire stack, or dry tinder where it grows, to drill. Each try heats the notch, and the smoke grows; tries close together make an ember, but stopping lets the notch cool, two thirds of its heat in a minute. It is hard work: out of breath, rest and try again. A drill wears out after some 120 tries.]],
			source = [["you must exert much effort and be persistent to produce a fire" (FM 3-05.70, para. 7-29)]]},
		{item = "sa_fire:hand_drill", text = [[A thin spindle spun between the palms on a baseboard: it needs no cord, but it is harder and more tiring than the bow. Practice makes either drill easier, a little with every try, until one try brings an ember.]],
			source = [["I practiced for weeks before being able to start a fire on the first try"; "a bow drill is a good alternative if you find it difficult to start a fire with a hand drill" (Plant, Primitive Technology, 2019, "Fire Sticks" and "Bow Drill")]]},
		{item = "sa_fire:fire", title = "Feeding and putting out", text = [[Feed a fire with the place key: sticks, logs, or a fire put out. A log keeps it going most of a game night, and its heat warms you if nothing stands between. Put it out by striking it with earth or sand: it keeps its unburnt wood, to dig up, carry and light again. Nothing else puts it out, and a bare hand is burned. Burnt out, a fire leaves ash, and so do burning clothes, even put out.]]},
		{title = "A wall behind the fire", text = [[Rock, earth and wood take a fire's heat and, once warm, give about half of it back. A block against the far side of the fire, a wall or a bank at your back, a roof over you, walls at your head and feet: each gives back some of it, and all together, lying a square from the fire, about half as much again. Keep your bed a square from the fire, or it will catch. Wood beside a fire catches too, so build the walls of rock or earth.]],
			source = [["building a fire reflector wall" (FM 21-76, p. 46); "The heat is reflected to the rock or bank and back onto you while you sleep. You have heat from two sides." (Fears, The Scouting Guide to Survival, 2018)]]},
		{title = "Fire spreads; wet does not burn", text = [[A fire acts on what touches its square, across a face most readily, across an edge less, across a corner least. Dry grass, shavings, a fire stack and charred wood catch at once, at any touch; dead wood (a fallen or cut log, planks) and dry clothes in about a minute; pine in a few minutes; green leaves and grass, a mat made of them, and living broadleaf trees slowly. Flames climb, so what is above catches sooner; nothing two squares away catches, so clear the squares around a fire. Water touching a fire puts it out at once; snow and ice melt and put it out, so clear the snow from around a fire, or build it on a platform. Rock and dry earth do nothing; wet earth (earth that touched water, dug or not) puts a fire out in a few minutes, and a fire will not light on it. Wet things do not catch, and wet tinder will not light: anything beside water, or open to the sky in rain and for six game hours after. In rain, light the fire under a roof. Rain costs an open fire wood and puts out a small one; that wood stays wet as long, and fed to a smaller fire it puts it out.]],
			source = [["Clear a circle at least 1 meter in diameter so there is little chance of the fire spreading" (FM 21-76, p. 64); "make a platform on which to build the fire so that melting snow will not extinguish it" (p. 201)]]},
	}},
	{title = "Stone, wood and cord", entries = {
		{item = "sa_craft:crafting_spot", text = [[Most things are made sitting at a crafting spot. Make one from nothing in your own crafting page, place it, and use it with the place key: it lists what you can make from what you carry. A tool a recipe names is kept, not used up.]]},
		{item = "sa_craft:grinding_spot", text = [[A flat rock to grind on with sand. It is free, like the crafting spot, but it can only be placed on stone, a boulder or sandstone. Stone axe heads and sharpening stones are ground here.]],
			source = [["Use the grinding stone and water to grind and polish the cutting edge" (Plant, "Celt Axe")]]},
		{item = "sa_craft:rock", items = {"sa_craft:rock", "sa_craft:desert_rock"}, text = [[Rocks lie loose on gravel, beaches, bare stone and cave floors, and now and then on soil, and flint nodules among them; pick them up by hand. A rock is a hammerstone: it breaks a boulder into rocks, strikes blades from flint and knaps hand axes. Only grey rock and flint make an axe.]],
			source = [["choose a stone that is at least as strong as the stone you are shaping" (Plant, "Hammer Stone")]]},
		{item = "sa_craft:flake", text = [[A sharp piece struck from a flint nodule with a hammerstone: it cuts grass and carves wood, shavings, hafts, drills and digging sticks.]],
			source = [["Some stones such as chert or flint can have very fine edges" (FM 21-76, p. 123); stone blades are "for fine cutting and carving work or as knives, scrapers, and awls" (Plant, "Stone Blades")]]},
		{item = "sa_craft:hand_axe", text = [[A grey rock or a flint nodule knapped to an edge on both faces with a hammerstone, and held in the hand. It cuts the stems of bushes into sticks in a second, where a bare hand takes three, but it cannot fell a tree. It is knapped, not ground, and not honed: when it wears out, knap another.]],
			source = [["best used for light woodcutting tasks rather than large-scale logging" (Plant, "Hand Axe")]]},
		{item = "sa_craft:cord", items = {"sa_craft:cord", "sa_start:cord", "sa_start:shoelace"}, text = [[Grass twisted into cord: two strands, each twisted one way, twisted together the other way, so that they hold. Cord strings a bow drill and lashes a stone axe head to its haft; the prepared carry nylon cord, which does the same, and anyone's shoelaces will serve.]],
			source = [[Test a fibre by pulling, twisting and tying an overhand knot in it (FM 21-76, p. 127); Plant, "Cordage"]]},
		{item = "default:stick", text = [[Sticks come from bushes and dead shrubs, now and then from leaves, and eight to a log split with an axe, or with a sheath knife driven by a stick as a baton (the baton is kept). A folding knife will not take batoning. A stick in the hand helps a little with whatever the hand does, digging, pulling grass, breaking brush, prising a boulder loose; any tool helps more.]],
			source = [[Hillcourt, Official Boy Scout Handbook, 1986, p. 85; "you use a baton, or stick, to strike the spine of your knife" (Canterbury, Bushcraft 101, 2014, ch. 2)]]},
		{item = "sa_craft:scratcher", text = [[A flake retouched to a point. Choose a sign with the place key, then punch stone, wood or earth to scratch it, to leave marks for yourself; punch a mark to rub it out.]]},
		{title = "Felling a tree", text = [[Cut through a tree's trunk and the tree above it falls, away from you, and lies on the ground as you saw it from the stump: the trunk as a line of logs, the branches beside it, the leaves at the far end, where you can gather them for bedding or a shelter. Where the crown piles up, the leaves it cannot hold drop loose, and so does what they held. A rise or a wall in the way stops the tree, and what would have lain beyond drops as logs. Stand on the side you cut from, and fell it where it has room. A jungle tree stands on buttress roots: cut the trunk above them. A freshly felled log is green wood, slow to burn, and stays green when you carry it: fed to a small fire, it puts it out. Dead wood, a log that has lain fallen, burns readily.]]},
	}},
	{title = "Edges and tools", entries = {
		{item = "default:axe_steel", items = {"default:axe_steel", "sa_craft:axe_steel_nicked", "sa_craft:haft"}, text = [[Fells trees and splits logs. Its edge (the wear bar) dulls with use, and a blunt axe cuts three times as slowly: hone it on a sharpening stone at a crafting spot. Soil, sand and gravel blunt it fast; rock, ice or a boulder nicks it, and it cuts wood at half speed until the nicks are ground out with sand on the stone. A slip or two costs nothing, and loose stones you pick up with your free hand. It breaks stone, slowly, if you are ever trapped. Now and then the haft breaks: carve a new one from a stick and fit the head, which keeps its edge.]],
			source = [["To keep your ax sharp, hone it regularly with a sharpening stone" (Hillcourt, p. 83); "Always replace broken or split handles on tools" (BSA, Home Repairs merit badge, 2012, p. 14)]]},
		{item = "sa_craft:sharpening_stone", text = [[Three rocks ground flat against each other with sand between, at a grinding spot. It hones axes and knives, and with sand grinds out nicks; honing does not wear it.]],
			source = [["Most whetstones are made from granite and other materials harder than knife metal" (Birkby, The Boy Scout Handbook, 1990, p. 67)]]},
		{item = "sa_craft:axe_stone", items = {"sa_craft:axe_blank_stone", "sa_craft:axe_head_stone", "sa_craft:axe_stone"}, text = [[A grey rock pecked into shape with another rock at a grinding spot is a blank. Grind it there with sand, holding the dig key on the spot with the blank in hand: a few minutes of hard work, which leaves you out of breath now and then, and which you can do a little at a time, since the blank keeps what is done. Fitted to a haft and lashed with cord, the head is a stone axe. It chops at a third of the steel axe's speed, dulls sooner, and cannot break rock; its lashing gives way now and then.]],
			source = [[Stone "will not hold a fine edge" but is "a good chopping tool" (FM 3-05.70, para. 12-11); "basalt, granite, or limestone" for the head (Plant, "Celt Axe")]]},
		{item = "sa_start:knife", items = {"sa_start:knife", "sa_start:pocket_knife"}, text = [[Knives cut and carve: shavings, hafts, drills and digging sticks. Hone them as the axe. Digging soil with a blade or an axe blunts it in a dozen or so digs. A sheath knife's full tang can be batoned to split wood; a pocket knife's blade cannot.]]},
		{item = "sa_craft:digging_stick", text = [[A stick shaved to a point: it digs soil and gravel faster than the hand, and wears.]],
			source = [["shave one end to a point. If possible, fire-harden the point" (FM 3-05.70, para. 12-18)]]},
		{item = "sa_animals:spear", text = [[A long stick shaved to a point, for fish and other animals. It reaches further than your arm: punch to thrust. The place key throws it, but only its point can hit, and it seldom does. Stone and ice soon spoil a thrown spear.]],
			source = [["You can make a spear to kill small game and to fish. Jab with the spear--do not throw it" (The Official U.S. Army Survival Handbook, Larsen ed., 2017, ch. 8)]]},
		{item = "sa_animals:throwing_stick", text = [[A stout stick shaved flat, for rabbits. The place key throws it: aim a little high, the more so the further off. It flies sideways, so a near thing is a hit. Go and pick it up again. Stone and ice soon break it.]],
			source = [["It is best thrown so that it flies sideways, increasing the chance of hitting the target" (The Official U.S. Army Survival Handbook, Larsen ed., 2017, ch. 8)]]},
		{item = "sa_craft:lever", items = {"sa_craft:lever", "sa_world:slope_dirt"}, text = [[Prises blocks round: punch to turn a block, the place key to tip it over. A block of soft ground as dug (dirt, dry dirt, permafrost, sand, gravel, snow) can be shaped into a slope at a crafting spot. Place it and turn it with the lever, to walk up a step instead of jumping, which tires you.]]},
	}},
	{title = "Water", entries = {
		{title = "Drinking", text = [[You lose water all the time: in your breath, through the skin, as sweat (more when you work or the air is hot) and as urine. At rest in mild air a day costs some two litres; hard work in the heat, many times that. By the time you feel thirsty you are already short. Short of a twentieth of your body's water you grow weak and slow; a tenth, and you can barely walk; much more, and you die. Drink a little and often, thirsty or not: with an empty hand, the place key at water drinks a sip, and you can drink about a litre at a time. In this version all water is fresh. In life the sea is salt, and drinking it leaves you thirstier.]],
			source = [["You are already 2 percent dehydrated by the time you crave fluids"; "Most people cannot comfortably drink more than 1 liter of water at a time ... even when not thirsty, drink small amounts of water at regular intervals" (FM 21-76, p. 17); "Do not drink seawater" (p. 176)]]},
		{item = "vessels:steel_bottle", items = {"vessels:steel_bottle", "sa_start:plastic_bottle"}, text = [[A litre bottle, full when you set out. The use key drinks a sip from it; the place key at water fills it. The place key at a burning fire sets a steel bottle on top of it to boil, part full or full; a plastic one would melt.]]},
		{title = "Safe water", text = [[Water from the land, still or running, can make you ill: you find out about a day after you drink it. Still water is worse than a stream's, and water by a muddy edge worse than by sand or stone. Boiled, it is safe: the place key at a burning fire sets the steel bottle on top of it. Point at the bottle to see how it is doing: heating, boiling (it steams), boiled. A litre takes some minutes to come to the boil, and must then boil a minute. Left on, it boils away, a litre in a few minutes more. Punch the bottle to take it off; you need not touch the fire. The water you set out with is safe.]],
			source = [["Rainwater collected in clean containers or in plants is usually safe for drinking. However, purify water from lakes, ponds, swamps, springs, or streams"; "Boiling water for 1 minute at sea level"; "If the water you find is also muddy, stagnant, and foul smelling, you can clear the water" (FM 21-76, p. 61)]]},
		{title = "Springs", text = [[Springs rise on hillsides. Their streams run downhill, fill hollows to make ponds, and run on to rivers, lakes or the sea. Follow a stream uphill to its spring.]],
			source = [["Water from springs, wells, or other underground sources that undergo natural filtration will be your safest source" (FM 21-76, p. 227); "Running water in streams, rivers, and bubbling springs is usually fresh" (p. 157)]]},
	}},
	{title = "Food", entries = {
		{title = "Eating", text = [[Food is the energy of all you do. Hard work and shivering burn your reserve, which rest restores from your body's fat; even at rest the body burns some 2,000 kcal a day. Without food the fat lasts some five or six game days, and with it gone you live on the reserve until that is gone too. The use key eats food. It shares the stomach with water, about a litre, and passes on slowly, some 150 kcal an hour, filling the reserve first and then the fat. An apple is about 100 kcal; a day at rest needs some twenty. Few trees bear fruit, and what you pick does not grow back.]],
			source = [["Although you can live several weeks without food ... Without food your mental and physical capabilities will deteriorate rapidly and you will become weak"; "The average person needs 2,000 calories per day to function at a minimum level" (The Official U.S. Army Survival Handbook, Larsen ed., 2017, ch. 4)]]},
		{title = "Cooking", text = [[Fish and meat eaten raw, and the rhizomes of plants that grow in water, can make you ill, about a day later. Roast them: the place key at a burning fire sets one on top of it. It steams once it is nearly done, and looks browned when it is done; point at it to see. A fish takes the least time (a couple of minutes), then a rhizome, a piece of bird, a piece of rabbit. Punch it to take it off. Leave it on three times as long and it burns black, and is no longer food. Roasted, they are as filling, and safe. Grubs roast quickly. Worms you eat as they are, at a small risk; fruit and dandelions are safe as they are.]],
			source = [["The most effective way to prevent intestinal parasites is to avoid uncooked meat" (FM 21-76, p. 37); "Cook all freshwater fish to kill parasites"; "You can impale a whole fish on a stick and cook it over an open fire" (p. 75); "To avoid parasites, always cook aquatic plants" (app. B, p. 462)]]},
		{title = "Food that goes off", text = [[Fish and meat go off, raw or roasted, and so do whole rabbits and birds until you cut them up, and grubs and worms: quickly in warm air, slowly in the cold, not at all when it freezes. On a warm day a fish may be spoiled by the next; meat keeps about twice as long, roasted food half as long again. Its name says when it is going off or spoiled, and it looks it. A stack goes off all together. Roasting does not make it fresh again, and spoiled food roasted is still spoiled.]],
			source = [["Fish spoils quickly after death, especially on a hot day"; "Cooking does not ensure that spoiled fish will be edible" (FM 21-76, p. 95); "Food spoils rapidly in tropical conditions" (p. 144)]]},
		{title = "Falling ill", text = [[Water from the land and raw food can carry an infection, which shows about a day later: stomach cramps, diarrhoea, a fever, for about a day. The diarrhoea costs you water, about half as much again as a day costs you well, and only half of what you eat does you any good. The fever has your body hold a warmer mark: in mild weather you run hot; in the cold you cannot reach it, and only shiver somewhat more for trying. Food that has gone off can poison you, and that comes within hours: nausea and cramps, and you vomit, losing what was in your stomach, again now and then over half a day, with diarrhoea. Drink safe water, eat, keep warm and rest, and it passes. When it begins you are told what it seems to have been.]],
			source = [["Dysentery. Severe, prolonged diarrhea with bloody stools, fever, and weakness" (FM 21-76, p. 61); "Eating spoiled or rotten fish may cause diarrhea, nausea, cramps, vomiting, itching, paralysis, or a metallic taste in the mouth. These symptoms appear suddenly, one to six hours after eating" (p. 95)]]},
		{item = "sa_food:grubs", items = {"sa_food:grubs", "sa_food:worms"}, text = [[Rotting logs lying on the ground hide grubs, and the earth under them worms and grubs, unless the ground is cold. Dig the log, then the earth it lay on. A handful is little food, but it is food. Raw, now and then a handful makes you ill; grubs you can roast on a fire, worms you eat as they are. Leave mushrooms alone: they are hard to tell apart, and some kill.]],
			source = [["Rotting logs lying on the ground are excellent places to look for a variety of insects including ants, termites, beetles, and grubs"; worms: "Dig for them in damp humus soil" (The Official U.S. Army Survival Handbook, Larsen ed., 2017, ch. 8)]]},
		{item = "sa_food:cattail_root", items = {"sa_food:cattail", "sa_food:cattail_root"}, text = [[Cattails stand in shallow water at the edges of lakes, ponds, streams and the sea, in stands: one pond may be ringed with them, the next have none. Dig one for its rhizome, rich in starch (roast it, then chew it and spit out the fibre, some 60 kcal), its leaves, a fibre for cord, and the fluff of its head, a tinder. A stand of them is a store of food.]],
			source = [["Look for them in full sun areas at the margins of lakes, streams, canals, rivers, and brackish water"; "The rhizome is often very tough but is a rich source of starch"; "The dried leaves are an excellent source of weaving material"; "The fluff makes excellent tinder" (FM 21-76, app. B, p. 390)]]},
		{item = "sa_food:water_lily_root", items = {"sa_food:water_lily_root", "flowers:dandelion_yellow"}, text = [[Some wild plants feed you. Water lilies float on quiet water a square or two deep, in patches, where broadleaf forest, savanna or rainforest meets the water. Its thick rhizome lies in the mud under it: get into the water and dig it out, hard work, quicker with a digging stick; peeled, it is some 240 kcal. From the bank you only tear off the pad. Kelp, the seaweed of the sea floor, is some 86 kcal a plant. Dandelions, on open grassy ground, are eaten whole, leaves and root, but a plant is worth only some 20 kcal: greens fill you, they do not feed you. Know a plant before you eat it.]],
			source = [[Water lily: "The flowers, seeds, and rhizomes are edible raw or cooked. To prepare rhizomes for eating, peel off the corky rind"; "Dig it out of the mud, peel off the outside" (yellow water lily, p. 446); dandelion: "All parts are edible" (FM 21-76, app. B, pp. 461, 400); "One plant you should never overlook is seaweed"; "if you have the slightest doubt about a plant's edibility, apply the Universal Edibility Test" (The Official U.S. Army Survival Handbook, Larsen ed., 2017, ch. 9)]]},
		{item = "sa_animals:fish", items = {"sa_animals:fish", "sa_animals:fish_gutted", "sa_animals:offal"}, text = [[Fish live in deep, still water, a few here and there, and are quick to take fright: walk up and they are gone. Creep (the sneak key) to within reach. A spear reaches furthest, and takes one fish in two at rest; a stick such as the digging stick, struck at the water to stun it, one in four, and you must be in the water to reach; by hand it can be done, rarely. Fleeing, few are taken. A fish out of water soon dies. Water you fish out stays poor for days, and fills again over weeks. Gut a fish before you eat or roast it: at a crafting spot, a blade makes a gutted fish and offal. Offal is no food, but fish take it as bait, as they take a piece of rabbit or bird.]],
			source = [["Place the spear point into the water and slowly move it toward the fish. Then, with a sudden push, impale the fish on the stream bottom" (The Official U.S. Army Survival Handbook, Larsen ed., 2017, ch. 8); "Gut fish that is more than 10 centimeters long" (FM 21-76, p. 95)]]},
		{item = "sa_animals:rabbit_meat", items = {"sa_animals:rabbit", "sa_animals:rabbit_meat"}, text = [[Rabbits live on open ground, most where grass grows, here and there. One that sees you far off freezes, and bolts when you come nearer, too fast to catch: creep (the sneak key), and it lets you closer. Then throw a throwing stick, before it runs. One that gets away comes back near its home in time. At a crafting spot, a blade makes four pieces of meat of a rabbit, and offal.]],
			source = [[The rabbit stick "is very effective against small game that stops and freezes as a defense" (The Official U.S. Army Survival Handbook, Larsen ed., 2017, ch. 8)]]},
		{item = "sa_animals:bird_meat", items = {"sa_animals:pigeon", "sa_animals:quail", "sa_animals:duck", "sa_animals:bird_meat"}, text = [[Birds. Pigeons feed on the ground by day near the trees they roost in, and fly up into the trees when you come near. Quail sit tight in open grass until you are almost on them, then burst up and fly low a short way. Ducks swim on still water by the bank and are the warier, off over the water long before you are near. A thrown stick may take a bird on the ground or on the water. Birds go in pairs and flocks, and a flock goes up together. At night they roost, pigeons in the treetops, quail on the ground, ducks on the water, and pigeons and quail roost in heavy rain too: creep up quietly (the sneak key) and you can take one by hand. At a crafting spot, a blade plucks and cuts a bird into pieces of meat, one from a quail, two from a pigeon, three from a duck, and offal.]],
			source = [["You can take pigeons, as well as some other species, from their roost at night by hand"; "Roosting sites and waterholes are some of the most promising areas for trapping or snaring" (FM 21-76, p. 115)]]},
		{item = "sa_animals:snare", text = [[A noose of cord on a stake, set on the ground. A rabbit that runs into it is caught, now and then, not every time. Rabbits keep about a home: watch where one goes back to, and set snares there; it catches nothing where no rabbit comes. Fruit or trail food on it draws the rabbits that live near. Come back to it: a noose of cord loosens, and a rabbit left in it long may slip free. The place key with an empty hand takes the catch.]],
			source = [["Success with an unbaited trap depends on its placement in a good location. A baited trap can actually draw animals to it"; "If you use cordage, it may loosen enough to slip off the animal's neck" (FM 21-76, pp. 79-80)]]},
		{item = "sa_animals:fish_trap", text = [[A funnel of sticks lashed with cord. Set it on the bottom of still water, pointing through the water. Fish swim in, and with bait (worms, grubs, offal, meat) most of them do not find their way out; unbaited, few go in at all. A fish shut in with the bait mostly eats it. Set it where fish gather.]],
			source = [["When catching fish, you must bait nearly all the devices" (FM 21-76, p. 79); "lashing several sticks together with vines into a funnel shape. You close the top, leaving a hole large enough for the fish to swim through" (p. 91)]]},
		{item = "sa_animals:fishing_line", items = {"sa_animals:fishing_line", "sa_animals:gorge", "sa_start:fish_hook"}, text = [[A line with a hook, tied to a stick pushed into the bank, its float on the water. Set it on still water from the bank, pointing at the surface. Unbaited it catches nothing; baited (worms, grubs, offal, meat), it draws the fish that live near. A fish that takes the bait swallows the hook, and the float goes under; one that gets away has had the bait. Fish shy from you: stand back, or leave the line and come back. The prepared carry steel hooks; anyone can whittle gorges from a stick with a blade.]],
			source = [["You can make field-expedient fishhooks from pins, needles, wire, small nails, or any piece of metal. You can also use wood, bone, coconut shell, thorns, flint, seashell, or tortoise shell"; "A gorge is a small shaft of wood, bone, metal, or other material. It is sharp on both ends and notched in the middle where you tie cordage. Bait the gorge by placing a piece of bait on it lengthwise. When the fish swallows the bait, it also swallows the gorge" (FM 21-76, p. 89)]]},
		{item = "sa_start:trail_food", text = [[The prepared carry a day's food, four packets of nuts and dried fruit, 500 kcal each: small for its worth, and it keeps.]]},
	}},
	{title = "Light", entries = {
		{item = "sa_start:phone", title = "Phone", text = [[Everyone carries a phone. There is no signal, but held in your hand it lights the way, until the battery runs flat: some eight game hours from full. The bar under it shows the charge. Put it away to save the battery. The use key shows the time and how much charge is left.]]},
		{item = "sa_start:lantern", title = "Lantern", text = [[The prepared carry a battery lantern. Held, it lights the way; placed on the ground, it lights the camp. Its battery gives some 24 game hours of light; dig it to take it up.]],
			source = [["A small LED high-quality flashlight can be used for signaling and is a must for doing camp chores in the dark" (Fears, The Scouting Guide to Survival, 2018, sec. 4)]]},
	}},
}

-- How a recipe's ingredients and tools read. A group is named in words, with
-- its members when there are few enough to list.
local PLACES = {inv = "In your crafting page", crafting_spot = "At a crafting spot",
	grinding_spot = "At a grinding spot"}
local GROUPS = {blade = "a blade", hammer = "a hammerstone", sand = "sand", tinder = "tinder", fibre = "grass",
	tree = "a log", axe = "an axe", split = "a full-tang knife", rock = "rocks", bedding = "leaves or grass",
	cord = "cord"}

local function first_line(s)  -- of a description, without its translation markers
	return minetest.get_translated_string("en", s or ""):match("^[^\n]*")
end

local function members(group)
	local seen, list = {}, {}
	for _, def in pairs(minetest.registered_items) do
		local g = def.groups or {}
		local d = first_line(def.description)
		if (g[group] or 0) > 0 and (g.not_in_creative_inventory or 0) == 0 and (g.natural_slope or 0) == 0
				and d ~= "" and not seen[d] then
			seen[d], list[#list + 1] = true, d
		end
	end
	table.sort(list)
	return list
end

local function thing(spec)
	local stack = ItemStack(spec)
	local name, count = stack:get_name(), stack:get_count()
	local words
	local group = name:match("^group:(.+)$")
	if group then
		local list = members(group)
		words = GROUPS[group] or group
		if #list > 0 and #list <= 4 then
			words = ("%s (%s)"):format(words, table.concat(list, ", "))
		end
	else
		local def = minetest.registered_items[name]
		words = def and first_line(def.description) or name
	end
	return count > 1 and ("%d × %s"):format(count, words) or words
end

local function list(specs)
	local out = {}
	for i, spec in ipairs(specs or {}) do
		out[i] = thing(spec)
	end
	return table.concat(out, ", ")
end

local function made(name)
	local lines = {}
	for _, kind in ipairs({"inv", "crafting_spot", "grinding_spot"}) do
		for _, r in ipairs(crafting.recipes[kind] or {}) do
			local out = ItemStack(r.output)
			if out:get_name() == name then
				local line = ("<b>%s:</b> %s"):format(PLACES[kind], #(r.items or {}) > 0 and list(r.items) or "nothing")
				if r.tools and #r.tools > 0 then
					line = line .. "; kept: " .. list(r.tools)
				end
				if out:get_count() > 1 then
					line = line .. (" (makes %d)"):format(out:get_count())
				end
				lines[#lines + 1] = line .. "."
			end
		end
	end
	return lines
end

-- Hypertext markup takes "<" and "\" only escaped.
local function esc(s)
	return (s:gsub("\\", "\\\\"):gsub("<", "\\<"))
end

local function page(i)
	local c = CHAPTERS[i]
	local out = {"<global margin=10 size=16>", "<big><b>", esc(c.title), "</b></big>\n"}
	for _, e in ipairs(c.entries) do
		out[#out + 1] = "\n"
		if e.item then
			out[#out + 1] = ("<item name=%s width=48 height=48 float=left>"):format(e.item)
		end
		out[#out + 1] = "<b>" .. esc(e.title or first_line(minetest.registered_items[e.item].description))
			.. "</b>\n" .. esc(e.text) .. "\n"
		if e.source then
			out[#out + 1] = "<i>" .. esc(e.source) .. "</i>\n"
		end
		for _, name in ipairs(e.items or {e.item}) do
			for _, line in ipairs(made(name)) do
				out[#out + 1] = esc(line):gsub("\\<(/?b)>", "<%1>") .. "\n"
			end
		end
	end
	return table.concat(out)
end

local FORM = "sa_guide:guide"

local function open(player)
	if not player or not player:is_player() then
		return
	end
	local meta = player:get_meta()
	local i = math.min(math.max(meta:get_int("sa_guide:chapter"), 1), #CHAPTERS)
	local titles = {}
	for n, c in ipairs(CHAPTERS) do
		titles[n] = minetest.formspec_escape(c.title)
	end
	minetest.show_formspec(player:get_player_name(), FORM, table.concat({
		"formspec_version[6]", "size[17,10.5]",
		"textlist[0.3,0.3;3.8,9.9;chapter;", table.concat(titles, ","), ";", i, ";false]",
		"hypertext[4.4,0.3;12.3,9.9;page;", minetest.formspec_escape(page(i)), "]",
	}))
end

minetest.register_on_player_receive_fields(function(player, formname, fields)
	if formname ~= FORM or not fields.chapter then
		return
	end
	local event = minetest.explode_textlist_event(fields.chapter)
	if event.type == "CHG" then
		player:get_meta():set_int("sa_guide:chapter", event.index)
		open(player)
	end
	return true
end)

minetest.register_craftitem("sa_guide:field_guide", {
	description = "Field Guide\n(punch or use to read)",
	inventory_image = "default_book_written.png",
	stack_max = 1,
	on_use = function(itemstack, user)
		open(user)
	end,
	on_secondary_use = function(itemstack, user)
		open(user)
	end,
	on_place = function(itemstack, placer, pointed_thing)
		return sa_craft.node_action(itemstack, placer, pointed_thing) or open(placer)
	end,
})

sa_guide = {chapters = CHAPTERS, page = page}
