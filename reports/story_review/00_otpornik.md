# Story review 00: start of the Martin arc (Iskra lead-in and Otpornik)

Files covered: `scripts/world/iskra_investigation.gd` (Martin's letter, Board, Veki, passenger dock, status text), `scripts/world/iskra_chapter.gd:105-108` (objective text), `scripts/world/otpornik_world.gd` (whole file), the radio and banner text that `scripts/ship_battle/ship_battle.gd` and `GameData.SHIPS` show in the scrap thieves' battle. `scripts/world/lasta_training.gd` has nothing that plays on Otpornik (its drills run on the flights from Bavarin and Skamp). R-7 lines are quoted only where Otpornik has to agree with them.

---

## Part 1: Script

### Iskra, room 13: Martin's letter
`iskra_investigation.gd:654` (search_neighbor; only after Mara confesses, only once)

Abandoned luggage: A room receipt lists two guests under different names. Folded inside a coat is a letter.
Letter: One man from Cauliflower and a Special Party arrive today. Watch them. If they stay at a hotel, rent the room beside theirs. When the right moment comes, be ready to terminate both targets. Keep an eye on the Old Man; he could prove problematic.
— M.
Davor: M. That is Martin's hand. The Admin himself sent them.
You: The man from Cauliflower is me. The Special Party?
Davor: Me. Martin knows what I used to be. The Old Man I cannot place. Keep the letter; it proves who ordered the attack. The Board needs to see it.

[item martin_letter added]
Notice: Martin's letter proves he ordered the attack. Rest in room 12; the Board will send word in the morning.
Status (`iskra_investigation.gd:1029`): Martin ordered the attack. Rest in room 12; the Board will send word.

### Iskra, room 12: the morning summons
`iskra_investigation.gd:672` (rest_in_room; once)

(narration): You bolt the door and sleep badly. Davor sits by the window until the lamps outside go pale.
Tower Messenger: Captain? The Engineering Board will see you and Davor at the Tower this morning. A guest from the Confederation has arrived as well.

[health restored]
Status (`:1027`): The Engineering Board is waiting for you at the Tower.

### Tower guard
`iskra_investigation.gd:685` (board_menu)

Tower Guard: The Engineering Board is waiting for you at the top of the Tower.
[choice: Take the lift to the Board chamber / Come back later]
(after the meeting) Tower Guard: The Board has made its decision. Your credentials will get you a hearing on Breece, but the Tower will not provide a ship.

### Board chamber: the meeting
`iskra_investigation.gd:718` (attend_board; once; camera zooms out)

(narration): The lift opens into the top chamber of the Tower, under the great copper dome that sends YellowSand current across the city. Seven Heads sit on raised seats around a copper horseshoe table, above a brass model of Engineeria's five planets. Behind a curved glass wall, the City Computer's consoles glow.
Head of Nation Zvonimir Dom: Captain, Davor. Stand at the open end of the table. The Board has read the Council's letters. This is the Confederation's Secretary of Diplomacy, Iva Most, who arrived last night after your embassy stopped answering.
Secretary of Diplomacy Iva Most: I came to find our envoys. Instead I find their captain, and a report that someone tried to murder you in your hotel.
You: Someone did. This was in the room next to ours.
(narration): You lay Martin's letter on the table. It passes from seat to seat.
Head of Technology Nikola Struja: The City Computer has no record of those two guests anywhere but Kinova. They used false names and left the city the same night.
Head of Defense Branko Stit: An Admin of the Republic ordering killings in our capital. That is a reason to guard our own doors, not to join a war.
Head of Navy Kresimir Sidro: Our ships carry freight and passengers. Against Republic warships they would not last one battle.
Head of Finance Dubravka Riznic: Our only open trade is with the Confederation. What reaches the Republic and Breece goes through independent smugglers, and a war would close those routes and empty the treasury in a season.
Head of Nation Zvonimir Dom: The Board will not risk war with the Republic. The request for military help is refused.
Secretary of Diplomacy Iva Most: Then the Confederation stands alone.
Davor: Before you close the matter, the Board should know who I was. Martin calls me the Special Party because he knows me. I was a Republic agent before I came to Engineeria.
Head of Defense Branko Stit: And you want us to trust a former Republic agent?
Davor: Trust the letter. Martin wants me dead as well. I know how the Republic works. It does not stop at a border because a board voted to stay out. It will come to your door sooner or later.
Davor: Breece holds seven planets against the Republic and is still fighting. Send us there. Learn how Breece does it, and whether an alliance is possible, before the Republic reaches Iskra.
Head of Demographics Ljerka Popis: Every person in Iskra is in my census, and almost none of them has held a sword. If the Republic comes, they will look to this table.
Head of Architecture Vedrana Luk: Breece builds its cities to be defended. If we ever have to do the same, I would rather learn it from them than from a siege.
(narration): The Heads speak quietly among themselves.
Head of Nation Zvonimir Dom: No soldiers and no ships. But the Board authorizes a visit to Breece, to learn how they fight and whether they would talk of an alliance. These credentials will get you a hearing.
Head of Navy Kresimir Sidro: The Tower will not send a ship toward a war. You will have to hire a pilot yourselves.
Secretary of Diplomacy Iva Most: I will go back to Cauliflower and report everything to the Council: the embassy, Martin's letter, and Breece.
Secretary of Diplomacy Iva Most: The Council cannot send ships either, but it can pay for the journey. Here are 2000 gold from the embassy's budget. Spend them on getting to Breece. Good luck, Captain.

[item board_credentials, +2000 gold]
Notice: Iva Most gave you 2000 gold for the journey. Engineeria approved a visit to Breece: find a pilot willing to fly there.
Status (`:1025`): Breece: find a pilot willing to fly there.
Objective (`iskra_chapter.gd:108`): The Board refused military help but approved a visit to Breece.

### Board chamber: talking to the Heads afterwards
`iskra_investigation.gd:759` (BOARD_REMARKS; before the meeting every Head except Nation says "Speak to the Head of Nation first. The Board will hear you together.", `:878`)

Head of Nation: The Board's answer stands. Bring back what Breece knows, and this table will listen.
Head of Technology: Breece runs its defenses without a city computer like ours. I would like to know how. Bring back anything written down.
Head of Architecture: Look at Breece's walls and harbors. A city that has held out this long was built for it.
Head of Navy: Find a pilot who knows the long routes. The Republic watches the short ones.
Head of Demographics: Count how many of Breece's people fight and how many keep the cities running. That number matters more than ships.
Head of Finance: An alliance costs money. Find out what Breece would want from us, and what it would give.
Head of Defense: I still do not trust your companion. But if Breece can hold the Republic back, I want to know how.
Secretary of Diplomacy Iva Most: My transport leaves tonight. The Council will hear everything, Captain. Come home with good news from Breece.
Diplomatic Secretary: Your credentials are registered in the Tower's records. Breece will be able to confirm them.

### Veki
`iskra_investigation.gd:780` (ask_veki; choice "Ask Veki to fly to Breece" in Veki's menu)

You: The Engineering Board approved a visit to Breece, but it will not send a ship. We need a pilot.
Veki: Breece. Past the Republic's patrols, into a war that has lasted longer than I have been flying. Every sensible pilot in Iskra will say no.
Davor: The Board's own Head of Navy said as much.
Veki: Then it is crazy. ...Crazy enough. I will fly you.
Veki: My price is 1000 gold now, and 1000 more when you get me back to Cauliflower alive.
[choice: Pay Veki 1000 gold / Not yet]
[not enough gold] Veki: Come back with 1000 gold. I do not fly on promises.

`iskra_investigation.gd:798` (hire_veki)
Veki: Good. Now the bad news. My ship is a city hopper. It has no drive for a jump between planets, and its hull would not survive the first one. You need a real Inter Planetary Travel Ship.
You: Where do we buy one?
Veki: Not on Iskra. Here the yards sell to the Tower and the big freight lines, at prices your Council has never seen. The best place is Otpornik. Its yards build most of Engineeria's ships, and the older ones sell cheap.
Davor: Otpornik. Where the engineers from Blockovia settled after the war.
Veki: We take the passenger line there and fly the new ship to Breece. What you have left will not buy much of a hull, but there is always paid work on Otpornik for people who can fight.
Veki: I am coming with you now. Let's go to the passenger dock.

Notice: Veki joined you: 1000 gold paid, 1000 more owed after you return to Cauliflower. Go to the passenger dock.
Veki's greeting from now on (`:778`): Otpornik first. We take the passenger line there, buy a real ship at the yards and fly it to Breece. You still owe me 1000 gold when we get back to Cauliflower.
Status (`:1023`): Breece: go to the passenger dock with Veki for the line to Otpornik.
Objective (`iskra_chapter.gd:106`): Veki will fly you to Breece.
Take the passenger line to Otpornik and buy an interplanetary ship there.

### Iskra passenger dock
`iskra_investigation.gd:837` (dock_menu)

[Veki not near] Dock Officer: Passes for Otpornik? Bring your whole party. I issue them to the people standing in front of me.
You: Three passes on the next line to Otpornik.
Dock Officer: The Captain, Davor and Veki. Board credentials, I see. Then the Tower covers your fares.
Veki: The passenger line is the easy part. The hard part is finding a ship on Otpornik that will survive the trip to Breece.
Davor: Then we start looking as soon as we land.
Dock Officer: Berth four. Your passes are ready whenever you are.
Notice: Passes to Otpornik issued. Talk to the Dock Officer again to board the line.
Status (`:1021`): Otpornik: your passes are ready. Board the line at the passenger dock.
Dock Officer: Berth four, the Otpornik line. Your passes are ready whenever you are.
[choice: Board the line to Otpornik / Not yet]
[Veki not near] Dock Officer: Three passes, three passengers. Bring Veki to the berth and you can board.

### Otpornik: arrival
`otpornik_world.gd:375` (_arrival_scene; once)

(narration): The passenger line sets down on Otpornik in the morning. Past the terminal, the town climbs toward two copper towers.
Davor: Those towers with the lightning between them. Is that the school?
Veki: The university. Engineeria's best minds, and it keeps its gates shut to people like us. We are here for the yards.
Veki: The Ship Broker's office is the one with the yellow sign, by the control tower. Let's see what your Council's gold buys.
Notice: Find the Ship Broker by the control tower.

Status (`otpornik_world.gd:156`): Buy an interplanetary ship at the Ship Broker: the Lasta costs 2000 gold.
[if gold < 2000] Earn the rest from the Yard Foreman at the construction bay (N/5 jobs).
[during a job] Yard job: drive the scavengers out of the construction bay (N left).

### Otpornik: people (any time before leaving)
`otpornik_world.gd:40` (residents, one line each)
Otpornik Resident: Half the town studied at the university, and the other half fixes what the students break.
Otpornik Resident: The copper towers hum before a storm. The High-Voltage Lab says it is an experiment; we say it is the weather.
Otpornik Resident: The engineers from Blockovia came with nothing. Now their grandchildren run the yards.
Otpornik Resident: Cafe Ohm burns its coffee on purpose. Students drink it before exams.
Otpornik Resident: The beach is nice, but do not walk past the cliff. There is nothing under it but space.
Otpornik Resident: Scrap thieves come over the yard fence at night. The foreman pays anyone who can chase them off.
Otpornik Resident: Every ship in Engineeria passed through these yards at least once, for building or for mending.
Otpornik Resident: The university keeps its gates shut to visitors this term. Exams, they say.

`otpornik_world.gd:395`
University Porter: The university is closed to visitors this term. Lectures, exams and the High-Voltage Lab are for enrolled students only. The town and the yards are open to everyone.

`otpornik_world.gd:404` (before R-7)
Line Clerk: The passenger line to Iskra leaves from here. Your Tower passes cover the return as well.
[choice: Take the line back to Iskra / Stay on Otpornik]

### Ship Broker
`otpornik_world.gd:413` (first visit)
Ship Broker: Looking for a ship that can jump between planets? Then you are in the right office.
Ship Broker: The one on pad 3 is nearly new: twelve thousand. The one in the repair gantry needs a new drive, so six thousand, and you pay for the drive.
Ship Broker: And the old girl on pad 1, the Lasta. Fifty years in service, rebuilt more times than anyone counted. The drive is sound. 2000 gold, not a coin less.
Veki: The Lasta. Patched hull, and someone panelled her inside with wood. But if the drive is sound, she will get us to Breece.
[later visits] Ship Broker: The Lasta is still on pad 1. 2000 gold and she is yours.
[choice: Buy the Lasta — 2000 gold / Not yet]

`otpornik_world.gd:431` (not enough gold)
Ship Broker: You have N gold. The Lasta costs 2000. Come back when you have it all.
Veki: The Yard Foreman at the construction bay pays fighters to chase scrap thieves out of the yards. That is where the rest of the money is.

`otpornik_world.gd:512` (pad 1 before buying)
(narration): An old ship on pad 1, her hull patched with plates of every color. LASTA is painted on the side in faded letters. A card in the airlock window reads: FOR SALE, ASK AT THE SHIP BROKER.

### Yard job (repeatable, up to 5 times, only before buying)
`otpornik_world.gd:460`
Yard Foreman: Scrap thieves. They come over the fence and strip the plates off the hulls in the construction bay.
Yard Foreman: Drive them out and I pay 250 gold. They come back every few hours, so there is more work after that.
[choice: Clear the construction bay / Not now]
Notice: N scrap thieves are stripping hulls in the construction bay.
[fight: 3-5 yard scavengers (sword, spear, bow); no barks]
Yard Foreman (job running): They are still in the construction bay. N of them. Get them out and I will pay you.
Notice: The construction bay is clear. Collect your pay from the Yard Foreman.
Yard Foreman: That is the last of them for today. Here are 250 gold.
Notice: The Yard Foreman paid you 250 gold.
[after 5 jobs] Yard Foreman: The thieves have learned to stay away from my yard. I have no more work for you.
[after buying] Yard Foreman: You bought the Lasta? Then you are a ship owner now, not my hired help. Good luck out there.

### Buying the Lasta
`otpornik_world.gd:438`
Ship Broker: Two thousand. Here are her papers and the keys to the airlock. The Lasta is yours.
Davor: Our own ship. Martin will not like that.
Veki: Let's go aboard. I want to see that drive before I fly her anywhere.
Notice: You bought the Lasta. Board her on pad 1.
Status (`:155`): The Lasta is yours. Talk to Veki at the helm when you are ready to fly.
Ship Broker (afterwards, `:411`): The Lasta's papers are in your name now. She has flown longer than I have been selling ships. Treat her kindly.

### On the Lasta
`otpornik_world.gd:508`
(pad 1) (narration): The Lasta's ramp is down, and a ladder runs up her side to the top deck. [choice: Go inside / Climb to the top deck / Stay on the pad]
(mast) (narration): A beacon and a bundle of antenna wire on an iron mast. A sign on the hatch says SEAL BEFORE LAUNCH: the deck is only open while the Lasta stands on the ground.
(drive) (narration): Four square cylinders pump on a bed of flagstones. Under them, behind a brass window, the star drive glows.
Veki: Old, but someone kept it oiled. Hear that? Even beat. This drive has made more jumps than both of us together.
(star chart) (narration): A star chart is pinned to the map table with a knife. Someone has marked Otpornik, Iskra and Skoljka, and drawn a long dashed line out toward Breece.
(posters) (narration): Faded posters hang between the viewports: a woman in a red swimsuit leaning back on a ringed planet, another waving from a deck chair.
Davor: The last crew had taste.
Veki: The last crew had fifty years of long flights. They stay.
(bunk) (narration): You rest for a while in a bunk that smells of old wool and engine oil. You feel fully rested.
(captain's bed) (narration): A narrow bed in the bow behind a red curtain, with a sea chest at its foot. The captain's place, and the captain is you now.
(store) (narration): Crates, barrels and a shelf of jars. Most of it is spare plates, bolts and lamp oil. Someone left a sack of dried beans.
(lockers) [opens the Lasta storage screen]
Party orders (`:233`) notices: "Davor and Veki: following you." / ": holding this position." / ": attacking nearby enemies." (just "Veki" after R-7)

### The helm, before R-7
`otpornik_world.gd:560`
Veki: She will fly. The console is older than I am, but every gauge works.
Veki: Fill your pack and rest in the bunks below. When you are ready, Breece is a long way out.
Davor: Before Breece, set a course for R-7. A rock off the old survey lanes. I left something there a long time ago.
Veki: R-7? There is nothing out there.
Davor: That is why I left it there.
[choice: Fly to R-7 / Not yet]

### Take-off and the scrap thieves' battle
`otpornik_world.gd:579` (fly_to_rock; skipped once the battle is won)
(narration): The Lasta lifts off pad 1. Otpornik's copper towers drop away below.
Davor: Something is following us. It looks like a heap of hull plates welded together.
Veki: The scrap thieves from the yard. They want the Lasta's plates, and they'll tear them off in flight if they can.
Veki: Good. You have never flown a fight. I'll talk you through it on the way.

[ship battle: Lasta vs Scrap Thieves; radio, `otpornik_world.gd:53`]
- start: Veki: You've fired ship launchers before? Good. Same keys here.
- start: Veki: Q fires left, E fires right, Space the side facing them.
- start: Veki: The Lasta has three launchers a side. Make them count.
- start: Thief: Nice plates on that old tub. We'll take them, thanks!
- side open (repeats): Veki: They're off our left (Q) / right (E). Fire!
- Lasta at 70% hull: Veki: That claw tore a plate off! Don't let them touch us. / Davor: They're slow. Turn away and give them a side.
- Lasta at 35%: Veki: She can't take much more of this!
- won: Veki: Their engine's dead. They're not going anywhere.
- lost: Veki: Too many holes. I'm turning back to Otpornik!
- HUD: "Q fire left   E fire right   SHOT: TNT"; enemy panel "SCRAP THIEVES", then "ENGINE DEAD"; banners "THEIR ENGINE IS DEAD" (won, `game_data.gd:403`) and "THE LASTA CAN'T TAKE MORE" (lost, `game_data.gd:395`); "Paused. Esc to go on." (`ship_battle.gd:1471`)

`otpornik_world.gd:592` (won)
(narration): The thieves' ship turns slowly in the dark, its engine dead and smoking.
Thief: (On the radio.) Our engine! You owe us an engine!
Veki: I'll call the port patrol. They'll tow you home, and then they'll ask where all those plates came from.
Davor: Not bad for a first fight. On to R-7.
[travel to R-7; another reviewer]

`otpornik_world.gd:599` (lost; back on pad 1)
Veki: That's enough. I'm turning her round. We are limping back to pad 1.
Davor: They've got half our plates and a smile on their faces.
Veki: Remember: TNT only leaves the sides. Turn a side to them and keep away from that claw. Talk to me at the helm when you want to try again.

### Otpornik after R-7 (only if the player picks "Fly back to Otpornik" at `space_rock_world.gd:417`; Davor is not in the party)
Status (`otpornik_world.gd:153`): Martin took Davor on R-7. Find out where his ship went.

`otpornik_world.gd:399`
Line Clerk: The passenger line to Iskra leaves from here.
Veki: Iskra can wait. Martin has Davor, and every day we lose, he takes him further away.

`otpornik_world.gd:550` (helm)
Veki: Martin's ship went off into the Sea of Propuh. Krešo's bar on Smokva is where the hackers and smugglers drink. Somebody there saw something.
Veki: Fill your pack and rest in the bunks first. Once we are out in the Sea, the Republic will be watching this port. We will not come back.
[choice: Set course for Smokva / Not yet] (Smokva sets the flag that closes Otpornik)

For comparison, R-7's departure (`space_rock_world.gd:411`): "Martin's ship went off into the Sea of Propuh. We will not find it by flying around blind." / "Krešo keeps a bar on a rock called Smokva. Hackers and smugglers drink there, and somebody always saw something." / "Or we go back to Otpornik first. But once we are out in the Sea, the Republic will be watching that port. We will not go back." and Martin at `:542-544`: "Martin. You followed us from Otpornik." / "You bought a ship with Council gold. Brokers keep books, and the Republic reads them."

---

## Part 2: Findings

### 1. CONTINUITY: Veki says the MC has never fought from a ship
`otpornik_world.gd:583`
> Veki: Good. You have never flown a fight. I'll talk you through it on the way.

The MC already fought the hackers' ship from the Council's diplomatic ship, with Klara explaining the controls (`chvarak_world.gd:61-78`). The battle's own first radio line says the opposite: "You've fired ship launchers before? Good. Same keys here." (`otpornik_world.gd:54`), and the comment above it (`:50-52`) says the player learned the controls from Klara. So the scene and the radio contradict each other within seconds. The "Good." that opens the line also reads oddly right after "they'll tear them off in flight".
Fix: "Then we fight them. You fought from the Council's ship on the way here, didn't you? Same keys on the Lasta. I'll remind you as we go."

### 2. UNCLEAR: "That claw tore a plate off!" plays for any damage
`otpornik_world.gd:59`, triggered at `ship_battle.gd:582-583`
> Veki: That claw tore a plate off! Don't let them touch us.

The "hit" event fires once the Lasta drops to 70% hull, whatever caused it. The scrap ship also fires a scrap spray at range (`game_data.gd:402`), so the line often plays after a spray hit while the thieves are nowhere near touching the Lasta.
Fix: a line that fits both causes, e.g. "They're tearing plates off us! Keep out of reach of that claw."

### 3. UNCLEAR: the "Old Man" in Martin's letter is Davor's own label
`iskra_investigation.gd:651`, `:662`
> Keep an eye on the Old Man; he could prove problematic.
> Davor: Me. Martin knows what I used to be. The Old Man I cannot place.

Davor's speaker name and level tag are "Old Man" until he tells his name (`engineeria_world.gd:279-281`, `:452`). The player has known him as the Old Man, so reading that phrase in the letter and then hearing Davor say he cannot place it is confusing. Nothing later in the game names the Old Man (grep finds no other use), so it reads as a hook that is never followed up.
Fix, if it is not a planned hook: drop the sentence from the letter and Davor's "The Old Man I cannot place." If it is planned, have the MC react to it: "You: The Old Man? That's what I called you in the forest." / "Davor: Martin never saw you call me that. Someone else, then."

### 4. CONTINUITY: Veki's warning makes no sense from Otpornik after R-7
`otpornik_world.gd:552`
> Veki: Fill your pack and rest in the bunks first. Once we are out in the Sea, the Republic will be watching this port. We will not come back.

The party has just come back from R-7, which lies in the Sea of Propuh (memory note paprika-space-rock-chapter: every planet and rock of this arc is there), and Martin already found them through the broker's books. "Once we are out in the Sea" says they have not been out yet. The same wording is in R-7's own line (`space_rock_world.gd:414`), which is another reviewer's stretch.
Fix: "Fill your pack and rest in the bunks first. Martin knows this port now. Once we fly to Smokva, we are not coming back here."

### 5. UNCLEAR: status after R-7 doesn't say where to go
`otpornik_world.gd:153`
> Martin took Davor on R-7. Find out where his ship went.

On Otpornik the only way forward is Veki at the Lasta's helm, and the player can't find out anything on Otpornik itself. The text could send him to look around town.
Fix: "Martin took Davor on R-7. Talk to Veki at the Lasta's helm and fly to Smokva to ask where his ship went."

### 6. UNCLEAR: two people with almost the same title in the Board chamber
`iskra_investigation.gd:30-31`, `:768`
> "cauliflower_secretary": ["Iva Most", "Secretary of Diplomacy"],
> "diplomatic_secretary": ["Diplomatic Secretary", ""],

After the meeting the player can talk to "Secretary of Diplomacy Iva Most" and to a "Diplomatic Secretary" in the same room. The second is Engineeria's official (`npc_encyclopedia.gd:90`), but nothing on screen says so, and the two titles are easy to mix up.
Fix: show the Engineerian as "Tower Secretary" (or "Diplomatic Secretary of the Tower") in speaker names and the service label at `:92`.

### 7. CONTINUITY: Iva Most "goes back to Cauliflower"
`iskra_investigation.gd:747`
> I will go back to Cauliflower and report everything to the Council

Cauliflower is the name of the Confederation (six planets), not a planet; the Council meets on Pomidor (memory note paprika-confederation-lore, `planet_atlas.gd:24`). Veki's "get me back to Cauliflower" works as a pilot's loose talk, but the Secretary of Diplomacy reporting to the Council would name the place.
Fix: "I will go back to Pomidor and report everything to the Council: ..."

### 8. STYLE: Davor asks a naive question about a place he just explained
`otpornik_world.gd:381`
> Davor: Those towers with the lightning between them. Is that the school?

On Iskra Davor was the one who knew Otpornik's history ("Otpornik. Where the engineers from Blockovia settled after the war.", `iskra_investigation.gd:803`). The question would suit the MC better, or Davor could state it.
Fix: give the line to "You", or have Davor say "Those towers with the lightning between them. The school the Blockovia engineers built up after the war."

### 9. STYLE: the battle loss is announced twice in a row
`otpornik_world.gd:63` and `:600`
> Veki: Too many holes. I'm turning back to Otpornik!
> Veki: That's enough. I'm turning her round. We are limping back to pad 1.

The radio line and the scene that follows both say Veki is turning back.
Fix: start the scene with "Veki: Back on pad 1, and barely. We were lucky."

### 10. UNCLEAR: "the last of them for today", then more work at once
`otpornik_world.gd:490`
> Yard Foreman: That is the last of them for today. Here are 250 gold.

The foreman offers the next job straight away (`:457-466`) and said thieves come back "every few hours".
Fix: "That is the last of this lot. Here are 250 gold."

### 11. STYLE: "a hearing on Breece"
`iskra_investigation.gd:688`
> Your credentials will get you a hearing on Breece, but the Tower will not provide a ship.

Breece is a nation of seven planets, not one planet; everywhere else the lines say "to Breece" or "in Breece".
Fix: "a hearing in Breece".

### 12. STYLE: the broker's price is written twice, once as a number in the text
`otpornik_world.gd:439`
> Ship Broker: Two thousand. Here are her papers and the keys to the airlock.

Every other line uses LASTA_PRICE; this one has it spelled out, so a price change would leave it wrong.
Fix: "%d gold. Here are her papers..." % LASTA_PRICE, or "That's the lot." without a number.

### 13. STYLE: Davor calls himself a "Republic agent"
`iskra_investigation.gd:737-738`
> Davor: ... I was a Republic agent before I came to Engineeria.
> Head of Defense Branko Stit: And you want us to trust a former Republic agent?

Davor was an Admin, and Martin calls him "the best of the Admins" on R-7 (`space_rock_world.gd:541`). "Agent" may be Davor deliberately keeping it vague in front of the Board (the memory note keeps his past mostly hidden), in which case this is fine. If not, "I served the Republic as an Admin" says it plainly.
No change needed if the vagueness is intended; noting so the user can decide.

### Memory notes checked
- The scrap thieves' battle on the Otpornik → R-7 flight, the yard foreman, the broker and Veki staying with the Lasta match paprika-ship-battles and paprika-space-rock-chapter.
- paprika-space-rock-chapter says in one place that after the hacker fight the party "does not go back to Otpornik", and later (same day) that Otpornik stays reachable until Smokva. The game follows the later rule (`space_rock_world.gd:408-425`, `otpornik_world.gd:549-558`), so the earlier sentence in the note is out of date, not the code.
- paprika-confederation-lore (2026-10-09) says Martin is hunting the MC, not Davor. The letter targets both and R-7 has Martin take Davor; the R-7 plan (2026-11-06) is newer, so the code follows the user's later decision.
- Krešo is spelled with š in Veki's lines (`otpornik_world.gd:551`), matching paprika-kreso.
