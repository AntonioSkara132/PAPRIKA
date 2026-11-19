class_name NpcEncyclopedia
extends RefCounted

const CATEGORIES := ["Allies", "Cauliflower Confederation", "Engineeria", "Sea of Propuh", "Republic forces", "Julius Organization", "Other hostiles", "Wildlife"]

const HOSTILES := [
	["wolf", "Wildlife", "Paprika", "art/concepts/source/wolf.png", "A great wolf prowling beyond the village paths."],
	["zombie", "Other hostiles", "Paprika", "assets/art/zombie.png", "An undead wanderer found outside the settled fields."],
	["zombie_bear", "Wildlife", "Paprika", "assets/art/zombie_bear.png", "A large bear that still roams after death."],
	["armed_zombie", "Other hostiles", "Paprika", "assets/art/river_planet/armed_zombie.png", "A zombie carrying a weapon."],
	["armored_zombie", "Other hostiles", "Paprika", "assets/art/river_planet/armored_zombie.png", "A zombie whose armor absorbs part of a hit."],
	["bandit_spear", "Other hostiles", "Paprika / Brudet", "assets/art/bandit.png", "A bandit who keeps opponents at spear length."],
	["bandit_bow", "Other hostiles", "Paprika / Brudet", "assets/art/bandit.png", "A bandit who attacks from a distance with a bow."],
	["bandit_sword", "Other hostiles", "Paprika / Brudet", "assets/art/bandit.png", "A bandit who closes in with a sword."],
	["hacker", "Other hostiles", "Paprika / Chvarak", "assets/art/hacker.png", "A dangerous fighter capable of far more than ordinary combat. Fires a light bolt at anyone within range every second or so, and strikes up close with almost no warning."],
	["phase_hacker", "Other hostiles", "Brudet / Chvarak", "assets/art/hacker.png", "A hacker who fires light bolts like the others and also jumps across the fight: a pink mark appears on the ground, and half a second later he reappears on it. He can jump every six seconds."],
	["finling", "Wildlife", "Brudet", "assets/art/river_planet/finling.png", "A small creature found near Brudet's water."],
	["lake_maw", "Wildlife", "Brudet", "assets/art/river_planet/lake_maw.png", "A heavy predator of the lakeside."],
	["river_serpent", "Wildlife", "Brudet", "assets/art/river_planet/river_serpent.png", "A river predator that can strike from a distance."],
	["collector", "Julius Organization", "Pomidor", "assets/art/pomidor/collector_0.png", "An enforcer sent to collect debts."],
	["yard_scavenger_sword", "Other hostiles", "Otpornik", "assets/art/iskra/npcs/punk_leather.png", "A scrap thief who strips old hulls in Otpornik's yards and fights with a sword when caught."],
	["yard_scavenger_spear", "Other hostiles", "Otpornik", "assets/art/iskra/npcs/punk_denim.png", "A scrap thief armed with a spear, who keeps yard guards at a distance."],
	["yard_scavenger_bow", "Other hostiles", "Otpornik", "assets/art/iskra/npcs/punk_crust.png", "A scrap thief who covers the others with a bow from behind the cargo."],
	["forest_beast", "Wildlife", "Engineeria", "assets/art/engineeria/forest_beast.png", "A fast predator in Engineeria's forest."],
	["sea_creature", "Wildlife", "Skoljka", "assets/art/skoljka/sea_creature.png", "A hostile creature in the waters around Skoljka."],
	["company_crew", "Republic forces", "Skoljka", "assets/art/skoljka/company_crew.png", "An armed company worker guarding its operations."],
	["company_assassin", "Republic forces", "Skoljka", "assets/art/skoljka/company_crew_tool.png", "An attacker encountered during Skoljka's troubles."],
	["republic_archer", "Republic forces", "Artichoke / Smokva", "assets/art/artichoke/objects/republic_soldier.png", "A Republic soldier who fires from range."],
	["republic_spearman", "Republic forces", "Artichoke / Smokva", "assets/art/artichoke/objects/republic_soldier_2.png", "A Republic soldier armed with a spear."],
	["republic_swordsman", "Republic forces", "Artichoke / Smokva", "assets/art/artichoke/objects/republic_soldier_3.png", "A Republic soldier who fights with a sword."],
	["republic_guardsman", "Republic forces", "Artichoke / Smokva", "assets/art/artichoke/objects/republic_guardsman.png", "A heavily armored Republic defender."],
	["republic_tvrdium_guard", "Republic forces", "Bavarin", "assets/art/bavarin/tvrdium_guard.png", "One of Martin's own guards at the Bavarin base, in Tvrdium armor that turns most blows and sends a quarter of every sword or spear hit back to the one who struck it. Arrows are not sent back."],
	["admin_zvonko", "Republic forces", "Smokva, on the Kizaru ship", "assets/art/kizaru/zvonko.png", "One of Dvornik's two Admins, a showman who talks like a sports announcer. He throws his clubs Mirko and Slavko along a red line; they bounce once off a wall and come back to his hand. After a club hits someone he stops to bow to the crowd and can be hit freely. When Mladen's seal lands, he throws both clubs at the sealed one."],
	["admin_mladen", "Republic forces", "Smokva, on the Kizaru ship", "assets/art/kizaru/mladen.png", "Dvornik's other Admin, who quotes regulations. A navy and gold ring shows under a target; whoever still stands in it is sealed and cannot use powers for a while. When someone uses a power near him he stops to look up the rule and shout the article, open to blows while he reads."],
	["dvornik", "Republic forces", "Smokva", "assets/art/dvornik/dvornik.png", "One of the Republic's three Kizaru: a vain, mean aristocrat in polished gold parade armor who cannot stand dirt. He throws barrels and tables, dashes along gold lines, and fires exploding, Banishing and turning crossbow bolts. His plate turns most blows outside his openings; a puddle makes him stop and wipe his armor, and a Phase Strike goes straight through. Gold plates crack off at each quarter of his health."],
	["void_hacker", "Other hostiles", "R-7", "assets/art/rock/hacker.png", "A hacker in pyjamas. He and a partner caught Veki in the Sea of Propuh and came to R-7 for the treasure Veki promised them in the cave. Fires light bolts and jumps across the fight like a phase hacker: a pink mark shows where he will reappear."],
	["hacker_trooper", "Other hostiles", "R-7", "assets/art/rock/hacker_trooper.png", "A hacker in a jumpsuit who came to R-7 with Veki's captors. He has no bolts and does not jump; he closes in with a sword, and his heavier armor takes more off every hit."],
	["parrot_puffa", "Julius Organization", "Smokva", "assets/art/smokva/hackers/parrot_puffa.png", "A Purple Parrot in a puffer jacket zipped up to his nose. He puffs up, a line shows where he will dash, then he charges along it; if he hits a wall he is dazed. Below half health he dashes twice."],
	["parrot_ruff", "Julius Organization", "Smokva", "assets/art/smokva/hackers/parrot_ruff.png", "A Purple Parrot in a fur ruff with a red nose and three chains. At half health he vanishes in smoke and comes back as two; the copy without the purple feather pops after one hit."],
	["parrot_luster", "Julius Organization", "Smokva", "assets/art/smokva/hackers/parrot_luster.png", "The leader of the Purple Parrots, with a chandelier on his head. When its candles glow he lets out a ring of eight light bolts that spirals outward; walls and furniture stop them. Julius wants the player, and Luster came to bring them."],
	["kiwi_scoot", "Sea of Propuh", "Skamp", "assets/art/skamp/kiwi_scoot.png", "The Bordeu Kiwis' hype man, with two short swords and sunglasses. He whistles while a lime-green ring grows round him; Kiwis inside the ring move and attack 25% faster. A hit knocks his sunglasses off: the ring ends and he goes to pick them up."],
	["kiwi_snoot", "Sea of Propuh", "Skamp", "assets/art/skamp/kiwi_snoot.png", "The Kiwi who sings, with a spear and a ring in his beak. A red cone opens in front of him and fills with a dot on each beat of his song; then he pecks into it 8 times, 9 damage each. Stepping out of the cone dodges it."],
	["kiwi_burrow", "Sea of Propuh", "Skamp", "assets/art/skamp/kiwi_burrow.png", "The grumpy Kiwi with a club and a pom-pom. He dives into the ground, and a dirt mound comes after his target; nothing can hit him down there. Red cracks open round the mound and he bursts up, 34 damage to everyone near it."],
	["kiwi_flaps", "Sea of Propuh", "Skamp", "assets/art/skamp/kiwi_flaps.png", "The leader of the Bordeu Kiwis, with a cane and a feather coat. He glides over the fight faster than he walks, and only arrows reach him up there. He lobs gold eggs onto red circles, 18 damage and a puddle of yolk that slows. With his glitch meter he dodges blows and drops a line of 5 eggs, from 14 damage for the first to 22 for the last."],
	["turtle_pumpoo", "Sea of Propuh", "The Lasta, flying from Skamp", "assets/art/turtles/pumpoo.png", "The leader of the Snow Turtles, with a water tank on his back. A red strip shows where his jet goes, then the water hits whoever stays on it for 20, pushes them along, and freezes into ice that everyone slides on, Turtles too. Between jets he fights with his fists. His tank holds three jets; then he walks to the standpipe on his roof and pumps, open to every blow. He calls who of the Turtles goes in next."],
	["turtle_sandro", "Sea of Propuh", "The Lasta, flying from Skamp", "assets/art/turtles/sandro.png", "The Snow Turtles' painter. A teal ring shows under a companion, Opto first if he is near; a hit on Sandro breaks it off, otherwise the companion fights the party for 5 seconds. Then Sandro paints himself to look like Davor and nobody's attack looks for him. Afterwards he is confused and splashes paint that slows on whoever is nearest, a Turtle as likely as anyone."],
	["turtle_fidger", "Sea of Propuh", "The Lasta, flying from Skamp", "assets/art/turtles/fidger.png", "A Snow Turtle who cannot stand still. A red circle shows round him, then he spins at his target for 3 seconds, 10 damage every 0.4 seconds to everyone close, and throws up snow clouds that hide whoever is inside, the party too. He can be hit while he spins, and afterwards he falls over, dizzy."],
	["turtle_carrotnose", "Sea of Propuh", "The Lasta, flying from Skamp", "assets/art/turtles/carrotnose.png", "A Snow Turtle with a carrot nose. He raises up to two snowmen, each costing him 30 health and leaving him shivering and slow, and throws volleys of three snowballs along red lines. Snowballs push without hurting, Turtles included; while Fidger spins he throws from behind whoever is next to the spin, to push them into it."],
	["turtle_shelly", "Sea of Propuh", "The Lasta, flying from Skamp", "assets/art/turtles/shelly.png", "The fastest of the Snow Turtles, and the first woman among the hacker groups. A red ring shows round her target, then she runs round it and hits everyone still inside for 30; she runs at anyone standing on Pumpoo's ice. Afterwards she is out of breath, slower than anyone for 5 seconds."],
	["turtle_snowman", "Sea of Propuh", "The Lasta, flying from Skamp", "assets/art/turtles/snowman.png", "A snowman Mr. CarrotNose raises. It stands where he raised it and throws a snowball at the nearest of the party every few seconds; the snowball pushes without hurting. It melts when he is beaten and can be knocked down like anyone else."],
]

const PEOPLE := [
	["villager", "Resident", "Cauliflower Confederation", "Paprika / Brudet", "art/concepts/source/villager1.png", "Residents tend fields, trade, and follow their daily routes.", "Health 12  ·  Walking speed 30"],
	["rabbit", "Rabbit", "Wildlife", "Paprika", "art/concepts/source/rabbit.png", "A quick animal that can be caught or hunted.", "Walking speed 24  ·  Fleeing speed 42"],
	["chvarak_farmer", "Mountain farmer", "Cauliflower Confederation", "Chvarak", "assets/art/chvarak/farmer_0.png", "Farmers work Chvarak's mountain fields and pastures.", "Combat stats not defined"],
	["cow", "Cow", "Wildlife", "Chvarak", "assets/art/chvarak/cow_0.png", "Cattle graze in the mountain pastures.", "Combat stats not defined"],
	["pig", "Pig", "Wildlife", "Chvarak", "assets/art/chvarak/pig_0.png", "Pigs live around Chvarak's farms.", "Combat stats not defined"],
	["chvarak_guard", "Port guard", "Cauliflower Confederation", "Chvarak", "assets/art/chvarak/chvarak_guard.png", "A guard stationed near the mountain port.", "Combat stats not defined"],
	["ship_guard", "Ship guard", "Cauliflower Confederation", "Chvarak", "assets/art/chvarak/ship_guard_0.png", "A guard protecting a ship's crew.", "Stats vary by encounter"],
	["klara_rog", "Klara Rog", "Cauliflower Confederation", "Chvarak", "assets/art/chvarak/klara_rog.png", "The pilot Iva Most hired for the Council's white diplomatic ship. She has flown to Engineeria a dozen times. When a hackers' ship attacked after Chvarak, she gave the Captain the ship's TNT launchers and talked them through the fight.", "Pilot of the diplomatic ship  ·  Combat stats not defined"],
	["councillor", "Councillor", "Cauliflower Confederation", "Pomidor", "assets/art/pomidor/councillor_pomidor_0.png", "One of the delegates serving on the Confederation's council.", "Combat stats not defined"],
	["secretary", "Secretary", "Cauliflower Confederation", "Pomidor", "assets/art/pomidor/secretary_economy.png", "A council-appointed official responsible for an area of government.", "Combat stats not defined"],
	["council_guard", "Council guard", "Cauliflower Confederation", "Pomidor", "assets/art/pomidor/council_guard.png", "A guard at the council buildings.", "Combat stats not defined"],
	["engineer", "Engineer", "Engineeria", "Engineeria", "assets/art/engineeria/davor.png", "An Engineeria resident working among the city's workshops.", "Combat stats not defined"],
	["skoljka_citizen", "Skoljka resident", "Engineeria", "Skoljka", "assets/art/skoljka/person_citizen_0.png", "A resident living in Skoljka's underwater city.", "Combat stats not defined"],
	["skoljka_worker", "Pump worker", "Engineeria", "Skoljka", "assets/art/skoljka/person_worker_0.png", "A worker keeping the city's machinery running.", "Combat stats not defined"],
	["skoljka_staff", "City staff", "Engineeria", "Skoljka", "assets/art/skoljka/person_port_officer.png", "Port and service staff help the city operate.", "Combat stats not defined"],
	["recruit", "Military recruit", "Cauliflower Confederation", "Training station", "assets/art/space_military_base/station_recruit_elia.png", "A recruit training alongside the player.", "Stats vary by training exercise"],
	["station_staff", "Station staff", "Cauliflower Confederation", "Training station", "assets/art/space_military_base/confederation_officer.png", "Officers and staff oversee training at the station.", "Combat stats not defined"],
	["confederation_soldier", "Confederation soldier", "Cauliflower Confederation", "Artichoke", "assets/art/artichoke/objects/front_soldier.png", "A soldier serving at the Artichoke front.", "Combat stats not defined for stationary troops"],
	["squad_soldier", "Squad soldier", "Cauliflower Confederation", "Artichoke", "assets/art/artichoke/objects/front_soldier_2.png", "A squad member who follows orders and fights alongside the player.", "Base health 30  ·  Movement speed 74  ·  Equipment and damage vary"],
	["davor", "Davor", "Allies", "Engineeria", "assets/art/engineeria/davor.png", "An old man who saved the player's life on Rudnik and travels with them. Martin calls him the Special Party; he was once a Republic agent.", "Health 260  ·  Sword and bow  ·  Can leap at enemies  ·  When knocked down, food revives him; if left behind, he is carried back to the arrival point"],
	["veki", "Veki", "Allies", "Iskra", "assets/art/iskra/npcs/veki.png", "A hired pilot who flies people and cargo around Iskra. Crazy enough to fly the party to Breece.", "Health 140  ·  Sword  ·  Paid 1000 gold, 1000 more owed after the return to Cauliflower"],
	["mara", "Mara", "Engineeria", "Iskra", "assets/art/iskra/npcs/library_archivist.png", "The receptionist at Hotel Kinova. She took a bribe to tell two strangers when the player would return to room 12.", "Combat stats not defined"],
	["iskra_resident", "Iskra resident", "Engineeria", "Iskra", "assets/art/iskra/npcs/canal_worker.png", "Workers, couriers and punks walk Iskra's streets between the canals, markets and parks.", "Combat stats not defined"],
	["iskra_police", "Police clerk", "Engineeria", "Iskra", "assets/art/iskra/npcs/police_clerk.png", "Clerks at the police post register visitors; the quartermaster keeps the uniform issue register.", "Combat stats not defined"],
	["toma", "Toma", "Engineeria", "Iskra", "assets/art/iskra/npcs/punk_crust.png", "The Green Squirrels' recruiter, who hands out jobs and can arrange a meeting with the boss.", "Combat stats not defined"],
	["ves", "Ves", "Julius Organization", "Iskra", "assets/art/iskra/npcs/punk_braces.png", "The Red Pelicans' recruiter. The Pelicans handle Julius's business on Iskra.", "Combat stats not defined"],
	["sena", "Sena", "Engineeria", "Iskra", "assets/art/iskra/investigation/npcs/squirrel_boss.png", "The Green Squirrel boss, who protects the gang's members and trades favours for information.", "Health 55  ·  Damage 6  ·  Armor 1"],
	["vlado", "Vlado", "Julius Organization", "Iskra", "assets/art/iskra/investigation/npcs/pelican_boss.png", "The Red Pelican boss.", "Combat stats not defined"],
	["jaro", "Jaro", "Engineeria", "Iskra", "assets/art/iskra/investigation/npcs/contract_handler.png", "The Green Squirrel who privately arranged the assassination contract.", "Combat stats not defined"],
	["borin", "Borin", "Engineeria", "Iskra", "assets/art/iskra/investigation/npcs/uniform_owner.png", "The owner of the police uniform used in the attack at Hotel Kinova.", "Combat stats not defined"],
	["false_police", "False police officer", "Other hostiles", "Iskra", "assets/art/iskra/investigation/npcs/police_attacker.png", "A hired attacker in a borrowed police uniform who came to room 12.", "Health 70  ·  Damage 7  ·  Speed 82"],
	["squirrel_guard", "Green Squirrel guard", "Engineeria", "Iskra", "assets/art/iskra/investigation/npcs/squirrel_guard.png", "A guard at the Green Squirrels' office. Every Squirrel guard wears armor: two tvrdium, two iron, two bronze.", "Health 38  ·  Damage 8  ·  Armor 2 (bronze) or 3 (iron)"],
	["pelican_guard", "Red Pelican guard", "Julius Organization", "Iskra", "assets/art/iskra/investigation/npcs/pelican_guard.png", "A guard at the Red Pelicans' office. Half of them wear iron armor.", "Health 38  ·  Damage 8  ·  Armor 1, or 3 in iron"],
	["tvrdium_guard", "Tvrdium guard", "Engineeria", "Iskra", "assets/art/iskra/investigation/npcs/squirrel_tv_guard.png", "A Squirrel guard armed with a tvrdium blade. Two wear tvrdium armor, which sends a quarter of every melee hit back to the attacker, and one wears iron.", "Health 38  ·  Damage 14  ·  Armor 5 (tvrdium) or 3 (iron)  ·  Longer reach"],
	["roko", "Roko", "Julius Organization", "Iskra", "assets/art/iskra/investigation/npcs/pelican_hacker.png", "The Red Pelicans' hacker, far stronger than the hackers of Paprika and Brudet. He fires light bolts and jumps like a phase hacker, and jumps away when two fighters close in on him. Anyone who comes near gets a red ring as warning before he looses sixteen arrows in every direction. He leaves tar puddles where he walks, which halve the speed of anyone standing in them. A ward stops Banishing Arrows until he has taken 120 damage, and he jumps aside from a Banishing Arrow aimed at him.", "Level 10  ·  Health 480  ·  Damage 30  ·  Speed 76  ·  Armor 3"],
	["iva_most", "Iva Most", "Cauliflower Confederation", "Iskra", "assets/art/iskra/investigation/npcs/cauliflower_secretary.png", "The Confederation's Secretary of Diplomacy, who came to Iskra to find the lost embassy and left 2000 gold for the journey to Breece.", "Combat stats not defined"],
	["diplomatic_secretary", "Diplomatic Secretary", "Engineeria", "Iskra", "assets/art/iskra/investigation/npcs/diplomatic_secretary.png", "Engineeria's Diplomatic Secretary, who received the embassy's letters at the Tower.", "Combat stats not defined"],
	["board_nation", "Zvonimir Dom", "Engineeria", "Iskra", "assets/art/iskra/investigation/npcs/board_nation.png", "Head of Nation. Coordinates the work of the other Heads and leads the Board.", "Combat stats not defined"],
	["board_technology", "Nikola Struja", "Engineeria", "Iskra", "assets/art/iskra/investigation/npcs/board_technology.png", "Head of Technology. Keeps the City Computer's records.", "Combat stats not defined"],
	["board_architecture", "Vedrana Luk", "Engineeria", "Iskra", "assets/art/iskra/investigation/npcs/board_architecture.png", "Head of Architecture. Wants to learn how Breece builds defended cities.", "Combat stats not defined"],
	["board_navy", "Kresimir Sidro", "Engineeria", "Iskra", "assets/art/iskra/investigation/npcs/board_navy.png", "Head of Navy. Engineeria's ships carry freight and passengers, not war.", "Combat stats not defined"],
	["board_demographics", "Ljerka Popis", "Engineeria", "Iskra", "assets/art/iskra/investigation/npcs/board_demographics.png", "Head of Demographics. Keeps the census of every person in Iskra.", "Combat stats not defined"],
	["board_finance", "Dubravka Riznic", "Engineeria", "Iskra", "assets/art/iskra/investigation/npcs/board_finance.png", "Head of Finance. Guards the treasury and Engineeria's trade with the Confederation.", "Combat stats not defined"],
	["board_defense", "Branko Stit", "Engineeria", "Iskra", "assets/art/iskra/investigation/npcs/board_defense.png", "Head of Defense. Does not trust Davor.", "Combat stats not defined"],
	["otpornik_line_clerk", "Line Clerk", "Engineeria", "Otpornik", "assets/art/iskra/npcs/board_officer.png", "Runs the passenger line between Otpornik and Iskra. The Tower passes cover the return trip.", "Combat stats not defined"],
	["otpornik_broker", "Ship Broker", "Engineeria", "Otpornik", "assets/art/iskra/npcs/civic_engineer.png", "Sold the Lasta to the player for 2000 gold. Brokers keep books, and Martin read them.", "Combat stats not defined"],
	["otpornik_foreman", "Yard Foreman", "Engineeria", "Otpornik", "assets/art/iskra/npcs/dock_mechanic.png", "Pays anyone who chases the scrap thieves out of his yard, until the player owns a ship of their own.", "Combat stats not defined  ·  Pays 250 gold a job"],
	["otpornik_porter", "University Porter", "Engineeria", "Otpornik", "assets/art/iskra/npcs/library_archivist.png", "Keeps visitors out of the university. Lectures, exams and the High-Voltage Lab are for enrolled students only.", "Combat stats not defined"],
	["martin", "Martin", "Republic forces", "R-7", "assets/art/rock/martin.png", "A Republic Admin who followed the party from Otpornik to R-7, struck the player down and took Davor. He calls Davor the best of the Admins. He holds Davor at his base on Bavarin. He fights with a Banishing Sword and Banishing Arrows, which are meant to finish anyone in one hit, and he jumps on anyone who keeps their distance. Banishing does nothing to a Brine.", "Level 11  ·  700 health  ·  Fought at Bavarin"],
	["voice_in_the_dark", "Voice in the Dark", "Allies", "R-7", "assets/art/rock/voice.png", "A voice beside a grave in R-7's cave. It merged with the player, who became a Brine, and sent them to find Davor.", "The merge: +52 max health, attacks ×1.5  ·  A Brine sees in the dark and can push heavy rocks"],
	["donat", "Donat", "Allies", "Smokva", "assets/art/smokva/donat.png", "A grumpy young rank 12 hacker from Krešo's bar. He wanted no part of the Purple Parrots' fight until he and the player switched bodies by accident. After his duel with the player he came along, not because he likes them.", "Health 320  ·  Sword slash 28  ·  Armor 3  ·  When knocked down, food revives him; if left behind, he is carried back to the arrival point\nIn the duel: level 12, health 600, armor 5"],
	["bavarin_villager", "Bavarin villager", "Sea of Propuh", "Bavarin", "assets/art/iskra/npcs/market_keeper.png", "Settlers of the oasis village on Bavarin, a Republic desert planet. Most came because the land was cheap. They grow dates, and one of them sells date wine.", "Combat stats not defined"],
	["opto", "Opto", "Allies", "Skamp", "assets/art/skamp/opto.png", "A 21-year-old net mender who sells langoustines on Skamp's square and fed the party when they landed. In the Kiwi raid he ran out of the house he was told to stay in and showed powers nobody knew he had: a yellow bubble that keeps everyone inside it from harm, and a ring of light that throws enemies back. The power runs in his family. His foster father Dalibor sent him away with the party, because people will hunt him now. In his body Space is the ring and Shift the shield. On the flight from Skamp to Smokva Davor trained him on the Lasta's top deck. Since then Space is a Small Ring, X the Large Ring, Shift a shield that moves with him (he walks slower while it is up), and C Golden Armor. The shield and the Golden Armor are never up together.", "Health 120, 60 while controlled  ·  Boat hook  ·  Large Ring 34 damage, 5 s cooldown  ·  Small Ring 14 damage, 1.2 s cooldown  ·  Shield 4 s where he raises it, 5 s moving with him after the training, 12 s cooldown  ·  Golden Armor: armor 10 for 6 s, 18 s cooldown  ·  When knocked down, food revives him; if left behind, he is carried back to the arrival point"],
	["dalibor", "Dalibor", "Sea of Propuh", "Skamp", "assets/art/skamp/dalibor.png", "Opto's foster father, a quiet fisherman with a pipe and a netting needle. He was an official of the Old Republic and has hidden on Skamp ever since it fell. Davor knew his face from the government hall on Blockovia.", "Combat stats not defined"],
	["skamp_villager", "Skamp villager", "Sea of Propuh", "Skamp", "assets/art/iskra/npcs/dock_mechanic.png", "Fishers, net menders, a stall keeper, a sweeper, the bell ringer and the tavern regulars of an independent village that belongs to neither the Republic nor the Confederation.", "Combat stats not defined"],
	["julius", "Julius", "Julius Organization", "Skamp", "assets/art/julius/julius.png", "The Hacker Lord, the boss the Purple Parrots, the Red Pelicans and the Bordeu Kiwis work for. A practical man in a cream suit who arrives and leaves in stacked cyan and magenta bands, finds most things amusing and bribes people for fun. On Skamp he called the Kiwis cheap, gave Donat a purse of 200 gold, and offered to make the party's Republic posters go away if they worked for him. They said no; he says the offer stays open.", "Combat stats not defined"],
	["kreso", "Krešo", "Sea of Propuh", "Smokva", "assets/art/smokva/kreso.png", "The barman at Smokva: greedy, cheap and funny, fond of beer and a little paranoid. He sells Beer, Pelinkovac and Cedevita and plays darts and table soccer for gold.", "Combat stats not defined"],
	["fishbowl", "Fishbowl", "Sea of Propuh", "Smokva", "assets/art/smokva/hackers/aquarium.png", "A hacker with a fishbowl on his head. The fish, Server, is his backup.", "Combat stats not defined"],
	["floppy", "Floppy", "Sea of Propuh", "Smokva", "assets/art/smokva/hackers/grills.png", "A hacker with a floppy disk on his chest and a hat over his eyes. Says hacking is all done by feel.", "Combat stats not defined"],
	["fivecap", "Fivecap", "Sea of Propuh", "Smokva", "assets/art/smokva/hackers/cap_stack.png", "A hacker in five caps, one for each project. None of the projects is done yet.", "Combat stats not defined"],
	["plug", "Plug", "Sea of Propuh", "Smokva", "assets/art/smokva/hackers/cable_durag.png", "A hacker with cables in his durag and a grinning monitor called Ekran.", "Combat stats not defined"],
	["bonbon", "Bonbon", "Sea of Propuh", "Smokva", "assets/art/smokva/hackers/rainbow_clown.png", "A rainbow clown hacker whose headphones play the same song as the jukebox. Honks hello.", "Combat stats not defined"],
]

## Subgroup inside each entry's category. Entries listed in ALSO_IN appear
## in a second category as well, under the same subgroup.
const SUBGROUPS := {
	"davor": "Companions",
	"veki": "Companions",
	"donat": "Companions",
	"opto": "Companions",
	"dalibor": "Skamp",
	"bavarin_villager": "Bavarin",
	"skamp_villager": "Skamp",
	"voice_in_the_dark": "R-7",
	"otpornik_line_clerk": "Otpornik",
	"otpornik_broker": "Otpornik",
	"otpornik_foreman": "Otpornik",
	"otpornik_porter": "Otpornik",
	"kreso": "Smokva",
	"fishbowl": "Smokva",
	"floppy": "Smokva",
	"fivecap": "Smokva",
	"plug": "Smokva",
	"bonbon": "Smokva",
	"parrot_puffa": "Purple Parrots",
	"parrot_ruff": "Purple Parrots",
	"parrot_luster": "Purple Parrots",
	"kiwi_scoot": "Bordeu Kiwis",
	"kiwi_snoot": "Bordeu Kiwis",
	"kiwi_burrow": "Bordeu Kiwis",
	"kiwi_flaps": "Bordeu Kiwis",
	"turtle_pumpoo": "Snow Turtles",
	"turtle_sandro": "Snow Turtles",
	"turtle_fidger": "Snow Turtles",
	"turtle_carrotnose": "Snow Turtles",
	"turtle_shelly": "Snow Turtles",
	"turtle_snowman": "Snow Turtles",
	"martin": "Martin's men",
	"void_hacker": "Hackers",
	"hacker_trooper": "Hackers",
	"villager": "Paprika & Brudet",
	"chvarak_farmer": "Chvarak",
	"chvarak_guard": "Chvarak",
	"ship_guard": "Chvarak",
	"klara_rog": "Chvarak",
	"councillor": "Pomidor Council",
	"secretary": "Pomidor Council",
	"council_guard": "Pomidor Council",
	"iva_most": "Pomidor Council",
	"recruit": "Army",
	"station_staff": "Army",
	"confederation_soldier": "Army",
	"squad_soldier": "Army",
	"diplomatic_secretary": "Engineering Board",
	"iskra_resident": "Iskra",
	"iskra_police": "Iskra",
	"mara": "Iskra",
	"borin": "Iskra",
	"toma": "Green Squirrels",
	"sena": "Green Squirrels",
	"jaro": "Green Squirrels",
	"squirrel_guard": "Green Squirrels",
	"tvrdium_guard": "Green Squirrels",
	"julius": "Julius",
	"ves": "Red Pelicans",
	"vlado": "Red Pelicans",
	"roko": "Red Pelicans",
	"pelican_guard": "Red Pelicans",
	"engineer": "Skoljka",
	"skoljka_citizen": "Skoljka",
	"skoljka_worker": "Skoljka",
	"skoljka_staff": "Skoljka",
	"republic_archer": "Republic army",
	"republic_spearman": "Republic army",
	"republic_swordsman": "Republic army",
	"republic_guardsman": "Republic army",
	"martin_spy": "Martin's men",
	"republic_tvrdium_guard": "Martin's men",
	"admin_zvonko": "Kizaru Dvornik",
	"admin_mladen": "Kizaru Dvornik",
	"dvornik": "Kizaru Dvornik",
	"company_crew": "Martin's men",
	"company_assassin": "Martin's men",
	"collector": "Debt collectors",
	"hacker": "Hackers",
	"phase_hacker": "Hackers",
	"bandit_spear": "Bandits",
	"bandit_bow": "Bandits",
	"bandit_sword": "Bandits",
	"zombie": "Undead",
	"armed_zombie": "Undead",
	"armored_zombie": "Undead",
	"false_police": "Hired attackers",
	"wolf": "Paprika",
	"rabbit": "Paprika",
	"zombie_bear": "Paprika",
	"finling": "Brudet",
	"lake_maw": "Brudet",
	"river_serpent": "Brudet",
	"cow": "Chvarak",
	"pig": "Chvarak",
	"forest_beast": "Engineeria",
	"sea_creature": "Skoljka",
	"board_nation": "Engineering Board",
	"board_technology": "Engineering Board",
	"board_architecture": "Engineering Board",
	"board_navy": "Engineering Board",
	"board_demographics": "Engineering Board",
	"board_finance": "Engineering Board",
	"board_defense": "Engineering Board",
}

## Each extra listing is [category, subgroup]. Every hacker is also listed
## under Other hostiles, Hackers.
const ALSO_IN := {
	"ves": [["Engineeria", "Red Pelicans"]],
	"vlado": [["Engineeria", "Red Pelicans"]],
	"pelican_guard": [["Engineeria", "Red Pelicans"]],
	"roko": [["Engineeria", "Red Pelicans"], ["Other hostiles", "Hackers"]],
	"parrot_puffa": [["Sea of Propuh", "Purple Parrots"], ["Other hostiles", "Hackers"]],
	"parrot_ruff": [["Sea of Propuh", "Purple Parrots"], ["Other hostiles", "Hackers"]],
	"parrot_luster": [["Sea of Propuh", "Purple Parrots"], ["Other hostiles", "Hackers"]],
	"kiwi_scoot": [["Other hostiles", "Hackers"]],
	"kiwi_snoot": [["Other hostiles", "Hackers"]],
	"kiwi_burrow": [["Other hostiles", "Hackers"]],
	"kiwi_flaps": [["Other hostiles", "Hackers"]],
	"turtle_pumpoo": [["Other hostiles", "Hackers"]],
	"turtle_sandro": [["Other hostiles", "Hackers"]],
	"turtle_fidger": [["Other hostiles", "Hackers"]],
	"turtle_carrotnose": [["Other hostiles", "Hackers"]],
	"turtle_shelly": [["Other hostiles", "Hackers"]],
	"donat": [["Other hostiles", "Hackers"]],
	"julius": [["Other hostiles", "Hackers"]],
	"fishbowl": [["Other hostiles", "Hackers"]],
	"floppy": [["Other hostiles", "Hackers"]],
	"fivecap": [["Other hostiles", "Hackers"]],
	"plug": [["Other hostiles", "Hackers"]],
	"bonbon": [["Other hostiles", "Hackers"]],
}

const SUBGROUP_ORDER := ["Companions", "R-7", "Paprika & Brudet", "Paprika", "Brudet", "Chvarak", "Pomidor Council", "Army", "Engineering Board", "Iskra", "Green Squirrels", "Julius", "Red Pelicans", "Engineeria", "Skoljka", "Otpornik", "Smokva", "Bavarin", "Skamp", "Purple Parrots", "Bordeu Kiwis", "Snow Turtles", "Republic army", "Martin's men", "Kizaru Dvornik", "Debt collectors", "Hackers", "Bandits", "Undead", "Hired attackers"]

static func entries() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for row in HOSTILES:
		var enemy_id: String = row[0]
		if GameData.enemy(enemy_id).is_empty():
			continue
		result.append({"id": enemy_id, "name": GameData.enemy(enemy_id).get("name", enemy_id), "category": row[1], "location": row[2], "image": "res://" + row[3], "intro": row[4], "enemy_id": enemy_id})
	result.append({"id": "martin_spy", "name": "Martin's Spy", "category": "Republic forces", "location": "Skoljka", "image": "res://assets/art/skoljka/company_crew.png", "intro": "A spy sent by Martin to guard the pump chambers.", "enemy_id": "company_crew"})
	for row in PEOPLE:
		result.append({"id": row[0], "name": row[1], "category": row[2], "location": row[3], "image": "res://" + row[4], "intro": row[5], "facts": row[6]})
	for entry in result.duplicate():
		entry["subgroup"] = SUBGROUPS.get(entry["id"], "Other")
		for listing: Array in ALSO_IN.get(entry["id"], []):
			var copy: Dictionary = entry.duplicate()
			copy["category"] = listing[0]
			copy["subgroup"] = listing[1]
			result.append(copy)
	return result

static func subgroups(category: String) -> Array[String]:
	var found: Array[String] = []
	for entry in entries():
		if entry["category"] == category and not found.has(entry["subgroup"]):
			found.append(entry["subgroup"])
	found.sort_custom(func(a: String, b: String) -> bool: return SUBGROUP_ORDER.find(a) < SUBGROUP_ORDER.find(b))
	return found

static func stats(entry: Dictionary) -> String:
	if not entry.has("enemy_id"):
		return String(entry.get("facts", "Combat stats not defined"))
	var definition := GameData.enemy(String(entry["enemy_id"]))
	var reward: int = 0 if entry["id"] == "company_assassin" else int(definition.get("reward", 0))
	var text := "Level %d  ·  Health %d  ·  Damage %d\nSpeed %s  ·  Armor %d  ·  Reward %d gold" % [definition.get("level", 0), definition.get("max_health", 0), definition.get("damage", 0), str(definition.get("speed", 0)), definition.get("armor", 0), reward]
	if definition.has("reach"):
		text += "\nReach %s" % str(definition["reach"])
	if entry["id"] in ["bandit_spear", "bandit_bow", "bandit_sword"]:
		text += "\nCamp bandits use these weapon profiles; rewards depend on encounter."
	if entry["id"] == "hacker":
		text += "\nChvarak encounter: level 7, 150 health, 24 damage."
	elif entry["id"] == "phase_hacker":
		text += "\nChvarak encounter: level 7, 130 health, 18 damage."
	return text
