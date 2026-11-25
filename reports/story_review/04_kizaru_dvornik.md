# Story review 04: the Kizaru chapter on Smokva

Stretch: the Kizaru news at Krešo's bar, Donat's Repeat lesson on the flight from Skamp, the Kizaru ship air battle, boarding, the obstacles and soldiers, the bridge fight with Zvonko and Mladen (Krešo held hostage), the trapdoor and brig, the landing on the pad, the MC-alone duel with Dvornik and Phase Strike, Dvornik leaving, the Elite Armor going to Davor, and the departure to Ambar.

Files: `scripts/world/smokva_world.gd` (SW), `scripts/world/kizaru_obstacles.gd` (KO), `scripts/world/kizaru_soldiers.gd` (KS), `scripts/actors/kizaru_admin.gd` (KA), `scripts/actors/dvornik.gd` (DV), `scripts/world/lasta_training.gd` (LT), `scripts/ship_battle/ship_battle.gd` with `GameData.SHIPS` (`scripts/data/game_data.gd`, GD).

The Snow Turtles' fight and their warning scene are left out. Another reviewer has them.

---

## Part 1: Script

### 1. The Kizaru news (back from Bavarin, first talk to Krešo)

Status before it (SW:576): "Back on Smokva. Krešo waves you over to the bar: he has news."

[only once: back_from_bavarin, not in flight, flag `kizaru_news` not set. It plays instead of Krešo's normal greeting.]

**SW:937** `kizaru_news`
- Krešo: You. Here. Quiet. Don't look at the window, they can read lips. I read that somewhere.
- (narration): Krešo slaps three folded posters on the counter, each under the navy and gold seal of the Republic. The first is a drawing of your face, not a kind one.
- (narration): WANTED BY THE REPUBLIC, for the raid on Bavarin and the attack on Admin Martin. Bring alive. Reward: 10,000 gold. Signed: Dvornik, Kizaru of the Republic.
- (narration): The second is Donat, red hair and all. WANTED: the hacker who helped him. Reward: 8,000 gold.
- (narration): The third is Davor. WANTED: Davor, the old soldier. Reward: 20,000 gold.
- Krešo: A trader brought them this morning. Fifty of each, all over the Sea. Very big rewards. I am not tempted. Very much.
- Donat: Eight thousand? I'm worth less than the new kid?
- Donat: And twenty for HIM? He's old! What did you do, old man?
- Davor: Twenty. Hah. It used to be forty.
- Donat: ...What?
- Davor: (He laughs and doesn't explain.)
- Donat: Dvornik. Of course. Martin cries, and the Republic sends a Kizaru.
- Krešo: The Kizaru are the three best the Republic has. Elite Armor. Weapons nobody else gets. They don't send them for pickpockets.
- Krešo: The last place a Kizaru visited, they had to rename. There was nothing left to call it.
- Davor: Dvornik. I know the name.
- Donat: And?
- Davor: And nothing. Not here.
- Krešo: Not here is right. Drink something, pay for it, and if anyone asks, I never saw you. That costs extra, by the way.

[continues straight into Davor's story, SW:967 `DAVOR_STORY_LINES`]
- Donat: Forty thousand. You owe us a story, old man.
- Davor: (He sighs and sits down.) Fine. Krešo, three beers. On my tab.
- Krešo: Your tab is older than him. (He points at Donat.)
- Davor: Before the split there was one Republic. Its heart was Block, the Command Block on Blockovia. All of the Republic's power came from it.
- Davor: I was an Admin then. The best of them, they said.
- Davor: Then came the Velvet Pups. A hacker organisation. Terrorists. They hit the capital itself, and in that fight Block was destroyed. That much you can read in any library.
- Donat: And the part you can't?
- Davor: Every child knows Karlo founded the Republic. He found Block, and the years are counted from that day.
- Davor: Older stories told of a Creator, from before the Republic. Nobody had seen him in a hundred years. We thought he was dead, or just a story.
- Davor: Then, in the middle of that fight, he walked out. Alive.
- Davor: He'd been ruling all along, from the shadows. None of us knew. Not even the Admins.
- Davor: He'd seen his Republic burning, and came to stop it himself.
- Davor: Some would say he kept the Republic standing. Others, that he played god with it. I only saw him that once. I don't know which is true.
- Davor: My apprentice stood against him. A Brine. (He looks at your eyes.) Like you.
- Davor: The Creator died. My apprentice lost his body.
- Davor: I buried him on a rock nobody remembers. R-7.
- (narration): (You think of the voice in the cave.)
- Davor: After that I didn't want to be an Admin anymore. I left and wandered. I thought the Republic would govern itself.
- Donat: So how does a wanderer get to forty thousand?
- Davor: The New Republic wanted me back. I said no. Then a few Admins went to burn a planet that wouldn't join them. I stopped them.
- Davor: That's where the forty came from. It's dropped since. Age, I suppose.
- Donat: And the Creator, who was he really?
- Davor: That's all I know.
- (narration): (Donat glances at the photo on the wall. "D. and the kid.")

[Krešo's menu choices follow: Play darts / Play table soccer / Buy a drink / Order food / (Ask about the photo, if seen) / Not now]

Status afterwards (SW:579-581): "Back on Smokva with Davor. Veki can fly you to Skamp. 1, 2, 3: your body, Donat's, Davor's. Q, R, T: the others follow, hold or attack. You are in %s."

[Skamp, Opto joining and the start of the flight from Skamp belong to other reviewers. Play continues on the flight from Skamp below.]

### 2. Donat teaches Repeat (flight from Skamp, after Davor's three drills for Opto)

[In play order this comes before the Snow Turtles; Veki won't go on until all drills are done.]

Flight status (SW:2232ff): "On the Lasta, flying to Smokva from Skamp. Train with Donat (Repeat) on the top deck." (Before Davor's drills are done: "Train with Davor (Opto's powers) on the top deck.")

Donat before Davor's drills are done (SW:2336-2339, one per talk):
- Donat: Davor's turn. I'm just here to shoot at the pilot.
- Donat: The kid glows when he's angry. Like a lamp. A very upset lamp.

**SW:2325** [first talk to Donat after Davor's drills, flag `repeat_offered`]
- Donat: The old man's finished with the kid? Good. My turn, and this one's for you.
- Donat: Glitching isn't only slipping through things. You can copy things. A swing, for instance.
- Donat: Hit something, press Z straight after, and walk off. A copy of you stays and does it again half a second later. Same arrow, too, and it doesn't come out of your pack.
- Davor: Two of him. The Republic has my sympathy.
- Donat: Straw man's on the top deck. Three clean ones and it's yours.

**SW:2401** [drill menu]
- Donat: Three clean ones, copy doing the work. Ready?
- [choice: Repeat / Repeat (done) / Not now]

Drill bark (SW:2433): Donat: Hit the dummy, Z, then walk off. Let the copy land it.
Drill status (LT:239): "Donat's drill: hit the dummy, press Z, step away, and let the copy's blow land (%d/%d)."
Drill barks (LT:396-408):
- Donat: The copy hit air. Hit the dummy first, then Z.
- Donat: You're still standing there. Walk off and let the copy work.
- Donat: See? You're not even there. / Again. Further this time. / Two of you. Lord help us.
Stopping (SW:2391): Donat: Stopping? Rest, then. We go again when you're ready. [choice: Stop the drill / Keep going]

**SW:2478** [drill finished]
- Donat: That's Repeat. Hit, Z, walk away. It's rude and it works.
- Davor: Don't let him teach you anything else today. One of him is plenty.
- Notice: "You learned Repeat (Z): right after an attack, a copy of you makes it again 0.5 s later. Costs 35 glitch."

[Snow Turtles battle, roof fight, alliance and warning: skipped, another reviewer. Their last notice: "The Snow Turtles are allies now, and the Lasta has their hook: R in ship battles. Dvornik's ship is on Smokva."]

Flight status (SW:2241): "On the Lasta, flying to Smokva. The Snow Turtles say Dvornik's ship is on Smokva. Talk to Veki at the helm."

### 3. The Kizaru ship lifts off (talk to Veki)

**SW:1210** `kizaru_spotted`
- Veki: Smokva's on the scope. And that ship on the pad isn't staying on the pad.
- (narration): Below, by Krešo's bar, a long navy and gold ship lifts off and turns its nose up towards you. It is twice the Lasta's length, and its gold catches the sun.
- Donat: That's not a ship. That's a crossbow somebody gave an engine.
- Opto: There's nobody in gold on the bridge. He's still standing on the pad.
- Davor: He's sending his ship to do it for him. Everyone to the guns.

### 4. Air battle with the Kizaru ship (radio lines, SW:312 `KIZARU_BATTLE_LINES`, played by ship_battle.gd `_say`)

[battle: one escort, then two escorts, then the Kizaru ship itself. Won only by catching it with the Lasta's hook (R).]
- start:
  - Dvornik: (On the radio, from the ground.) Lasta. Is that a ship or a soup pot? I don't go up there; space is dusty. Zvonko, Mladen: clean them out of my sky.
  - Zvonko: Ladies and gentlemen, round one! An escort warms up the soup pot. The gold waits for the main event!
  - Veki: Escorts first. Keep out of the red lanes; those are chain shots.
- side_open (repeats): Veki: They're off our {side}. Fire! ({side} = "left (Q)" / "right (E)")
- escort_down (each time): Donat: One less. Who's next?
- escort_wave_2: Zvonko: Round two! Two escorts, one from each side. Pick a favourite!
- main_ship:
  - Mladen: Article 4: when the escorts fall, the commander's ship engages. Zvonko, engage.
  - Veki: Here comes the gold one. Hook it with R and we go across. Keep out of its red strip; if its hook gets us first, we're done.
- hit: Zvonko: A hit, a point! Who's counting? I am!
- low: Veki: She can't take much more of this!
- enemy_hit: Zvonko: Ten points to the soup pot! Don't get used to it.
- enemy_low: Mladen: Zvonko, Article 9: the commander's ship is not to be scratched. It is being scratched!
- harpoon: Veki: Red strip off their nose! That's a hook. Get out of it! [never plays, see finding 1]
- harpoon_miss: Zvonko: Missed! Reel it in, again! [never plays]
- harpoon_hit: Zvonko: Hooked! The soup pot is on the line! [never plays]
- hook_caught (each time): Veki: Got one! Hit it while it's on the chain!
- hook_missed (each time): Opto: Missed! Get closer and wait for the reload.
- hook_free (each time): Veki: It's off the chain!
- boarded: Davor: The hook's in. Across the chain, all of you! Krešo's on that ship.
- lost: Veki: I'm cutting us loose and pulling out. We'll come back at them.
- End banner on boarding: "BOARDING" (GD:427).

**SW:1232** [lost]
- Veki: (Breathing hard.) We're out of his range. She'll hold. Tell me when you want another go at him.

**SW:1238** [boarded, flag `skamp_flight_kizaru_ship_beaten`]
- (narration): The chain pulls tight. The Kizaru ship hangs off the Lasta's side, its engines straining against the hook.
- Zvonko: (On the radio.) A hook! Oh, that's dirty. Two points off for style.
- Mladen: There is nothing in the regulations about hooks. Nothing. I've checked twice.
- Krešo: (Somewhere behind them, faintly.) Is that the Lasta? Tell her I'm not paying for the scratches!
- Davor: Krešo's alive. Across the chain, and mind the gold. It's slippery.

### 5. Across the chain

**SW:1326** `cross_to_kizaru` [first time]
- (narration): Hand over hand along the chain, with the sky under your boots, and in through the hole the hook tore in the Kizaru ship's side.
- (narration): A coat room. Navy coats on gold hooks, every one brushed. The floor is so clean it squeaks.
- Donat: We're tracking mud on it. Good.
- Davor: Zvonko and Mladen will have Krešo on the bridge, at the front. Stay together.

Status aboard (SW:2238): "Aboard Dvornik's Kizaru ship. Find the bridge: Zvonko and Mladen have Krešo there. The hole in the coat room leads back up the chain to the Lasta."
Status back on the Lasta (SW:2240): "On the Lasta, over Smokva, with Dvornik's ship on the hook's chain. Krešo is aboard it. Talk to Veki to cross the chain."
Veki on the Lasta (SW:2283): Veki: I've got them on the chain. Go across when you're ready; I'm not letting go. [choice: Cross the chain / Not yet]

### 6. Inside the Kizaru ship: things to look at (SW:1290 `KZ_LOOKS`, SW:1498 `_on_kizaru_spot`)

[Opto's lines are dropped if Opto is not in the party.]
- Boot sign: (narration) A brass sign over a rack of white slippers: WIPE YOUR FEET. THEN WIPE THEM AGAIN. - D. / Donat: I wiped them. On his carpet.
- Cupboard: (narration) Mops, buckets, tins of polish, and a soldier in navy and gold squeezed in among the mops. / Soldier: I'm not here. I'm a mop. / Davor: Then stay a mop.
- Gallery: (narration) Dvornik twelve times in gold frames: Dvornik with a mop, Dvornik with a medal, Dvornik frowning at a speck. The carpet is white, and now it has your footprints on it.
- Mirrors: (narration) Mirrors all round the room and a spiral stair up the middle. A hundred of you look back, all of them muddy.
- Bath: (narration) A bath with gold taps, full to the brim, and a gold duck floating in it. / Opto: Can I keep the duck? / Davor: No.
- Laundry: (narration) White shirts on a line, all the same shirt. A hatch in the wall says LAUNDRY. DOWN ONLY.
- Armoury: (narration) Racks of crossbow bolts, and in a locked glass case three bolts with white heads, labelled BANISHING. The key isn't here. / Davor: Leave them. Whatever they banish, I don't want them pointed at us.
- Trophies: (narration) Polished boots on plinths, gold cups for CLEANEST SHIP three years running, and a gold bust of Dvornik. Its nose has been polished flat.
- Desk: (narration) Mladen's desk, empty. A stamp, an ink pad and a form half filled in: REQUEST TO ARREST A BARMAN, IN THREE COPIES. / Opto: He's gone to the bridge. He took the other two copies.
- Servants' table: (narration) A long table set for twelve, with nobody at it. Every fork points the same way.
- Piano: (narration) A white piano. One key is missing, and a complaint about it is pinned to the lid.
- Bed: (narration) A four-poster bed with gold posts and a mirror over it. The sheets are so tight a coin would bounce off them.
- Microphone: (narration) Zvonko's microphone on a gold stand, still warm. A card beside it, in his handwriting: LASTA 2, KIZARU 9. The 9 is crossed out.
- Scoreboard: (narration) A board of every fight Zvonko has commentated, with marks out of ten for style. Nobody has more than six.
- Hat boxes: (narration) Hat boxes stacked to the ceiling. Every hat in them is navy.
- Cards: (narration) A card game left half played. Someone was cheating: there are five aces on the table. / Donat: Not me. I wasn't even here.
- Galley: (narration) A pot of soup still warm on the stove. It smells of polish.
- Engine: (narration) The engine core turns in polished brass, scorched now where the Lasta's shots came through.
- Buckets: (narration) Every bucket of mop water on the ship ends up here. Dvornik has never been down. It shows.
- Brig: (narration) An empty cell, a chair and an empty tin of mints. On the lid, scratched with a fork: I.O.U. MINTS. K. / Davor: He was here. They've taken him up.
- Anchor: (narration) A gold anchor on a gold chain, polished, never used.
- Springs: (narration) The springs of the nose crossbows, wound tight. A sign says DO NOT TOUCH. / Donat: I wasn't going to.
- Bunks: (narration) You lie down on a soldier's bunk. The sheets are ironed into points, but it's a bed. You feel rested.
- Laundry chute up: (narration) The chute goes up into the dark, steep and polished. Nobody is climbing that.
- Laundry chute down: (narration) You slide down the chute in a rush of warm air and land in a pile of towels.
- Hole: (narration) You climb back out through the hole and up the chain onto the Lasta's top deck.
- Shortcut, Trophy Room side: (narration) The door to the gallery is bolted on this side. You slide the bolt back: a quicker way to the coat room and the chain. / later: The door to the gallery, unbolted.
- Shortcut, gallery side: (narration) Bolted from the other side. Through the keyhole: gold cups and boots on plinths. / later: The door to the Trophy Room, unbolted.

### 7. Soldiers (KS:44-80; the line shows when a group rushes the party)

[fight with each group of 1-3 Republic soldiers]
- Boot Room: Two soldiers pulling on white slippers in the Boot Room jump up. The cupboard door bangs open behind you. [the cupboard soldier rushes too, no line of his own]
- Gallery: A soldier dusting Dvornik's portraits drops his duster; an archer behind the velvet rope nocks an arrow.
- Mirrors: Two soldiers practising salutes in the mirrors turn round, swords out.
- Armoury: Two soldiers cleaning the racks in the Armoury grab what they were cleaning.
- Trophy Room: A sergeant polishing Dvornik's cups shouts, and the soldier holding the polish tin runs at you.
- Records Office: A clerk with a spear looks up from the files; an archer climbs onto a cabinet.
- Servants' hall: Two soldiers in aprons push back from the servants' table.
- Tea room: The sergeant puts down his tea. The soldier at the piano stops playing.
- Promenade: Two archers on watch at the rail turn their bows on you.
- Radio Room: Zvonko's crew at the microphone desk: "Boarders in the studio!"
- Card room: Three soldiers drop their cards. Five aces fall on the floor.
- Galley: The cook comes at you with a sword in one hand and a ladle in the other.
- Bunks: Three soldiers roll out of their bunks, half asleep and angry.
- Engine: Two stokers by the engine core come round it at you.
- Polish vats: Two soldiers stirring the polish vats come at you, dripping gold.

### 8. Teamwork obstacles (KO)

[Each line plays the first time the party comes near.]
- Radio Room lever, KO:218: Davor: A lever on the wall, a rod off it through the floor, and no floor in front of it. That's the Lasta's shot; I was proud of it until now. I can jump that, knees permitting. Put me in front (%s) and I'll go over with Shift.
- Lever pulled, KO:172: Davor: Pulled. Something went clunk a deck down. And here's a loose plank off the wall for the rest of you, so nobody else has to jump. My knees did that so yours wouldn't.
- Armoury cage hint, KO:222: Donat: A locked cage with a bolt inside. Adorable. Put me in front (%s), face the bars and press Shift. A Glitch Dash doesn't care about bars.
- Cage look, KO:178: (narration) A weapon cage, locked, painted gold. Inside, by the back wall, a big bolt on a rod that runs along the ceiling towards the bridge. The key isn't anywhere.
- Cage bolt drawn, KO:176: Donat: Bolt's back. And the cage opens from the inside, look. Locked in, I'm a genius; locked out, they're idiots.
- Bridge door, KO:224: (narration) The bridge door is held by two big gold bolts. Their rods run off through the wall: one up through the ceiling, one along it towards the Armoury.
- Notice, KO:186: "Both bolts on the bridge door are drawn."
- Bolt thrower, KO:228: Opto: That's a bolt thrower. I could try the shield? It moves with me now. I think. Mostly. Put me in front (%s), Shift, and everyone stay very close to me.
- Notice, KO:131: "The bolt thrower falls over with a twang and a cloud of gold polish. The way to the bridge door is clear."

### 9. The bridge: Zvonko, Mladen and Krešo

**SW:1597** `start_kizaru_fight` [first time]
- (narration): The bridge: gold consoles, a chart table, a captain's chair nobody has sat in. In the middle, chained to the ship's wheel, Krešo.
- Krešo: Finally! Do you know what they give you to drink up here? Nothing. Not even water. I've been licking the polish.
- Zvonko: And here they come, folks! Muddy boots, no style, four against two. The crowd is on its feet!
- Mladen: Regulation four, paragraph nine: visitors to the bridge must be announced. You were not announced.
- (narration): Mladen presses a gold seal to the bridge door. It shuts behind you with a clang.
- Mladen: Paragraph ten: a wanted person found aboard is to be held below until collected. The Brine is wanted. Dvornik signed the poster himself.
- (narration): His hand rests on a gold lever by the chart table. Under your boots, the floor has a square seam in it.

**SW:1607** [after a loss]
- Zvonko: Back for the rematch! Folks, I love a comeback. Mirko, Slavko, say hello.
- (narration): Mladen seals the bridge door again and puts his hand on the lever.
- Mladen: Paragraph ten still applies. The Brine goes below.

**SW:1641** `_kizaru_trapdoor`
- (narration): Mladen pulls the lever. The floor drops open under you, and you fall through into the dark. The trapdoor snaps shut.
- Zvonko: And the Brine is OUT of the ring! Three against two, folks, and the three are the ones nobody bet on!
- Donat: Nobody bets on me? Write that down, Mladen. In three copies.
- Davor: Opto, stay behind me. Donat, don't do anything I wouldn't do. Which leaves you very little.
- Opto: My shield stops their powers? Or do their powers stop my shield? I'll find out, I suppose.
- You: (From below, faintly.) The brig. Somebody ate all the mints. [first time only]
- Notice [first time]: "You are in Donat's body; 2, 3 and 4 switch between Donat, Davor and Opto. Zvonko's clubs show their way in red first, and he bows after a hit. Mladen's ring seals powers, and he stops to read his rule book. A club that hits Krešo stops them both."

Status (SW:569-571): "Fight Zvonko and Mladen on the bridge. You fell into the brig; Donat, Davor and Opto fight on (2, 3 and 4 switch between them). Mind Krešo at the wheel. You are in %s."

[fight: Donat, Davor and Opto against Zvonko and Mladen]
In-fight barks (KA):
- Zvonko banter: Folks, it's a double-header! / Mirko's warming up! / What a crowd tonight! / Slavko never misses. Mostly.
- Mladen banter: Article 9: boarders are to wipe their feet. / This is all going in the report. / Article 14: hostages at arm's length. / Form 7B, in triplicate.
- Zvonko scoring, in turn: %s scores! Ten points! / Ten points! That's %d on the board! / %s, right on the money! / And the crowd goes wild!
- Zvonko combo: Sealed and delivered! Mirko, Slavko, go! / Sealed and delivered!
- Zvonko covering Mladen: Hands off the referee!
- Mladen covering Zvonko: Article 7: no hitting a man while he bows!
- Zvonko blocked by Krešo: Can't hit the hostage, folks! House rules.
- Zvonko solo throw: Solo show! Both of them!
- Zvonko hits Krešo: It bounced! Bounces don't count! (Mladen up) / Sorry, Krešo! Nothing personal! (alone)
- Mladen hits Krešo reply: Article 12: the hostage stays undamaged! I'm writing you up, Zvonko.
- Mladen seal: Emergency regulations! Two at a time! / Hold still for the seal. / Hey! You can't glitch out of a stamp! / Sealed. Stamped. Filed.
- Mladen rule book: Article 31: no glitching indoors! / Article 32: one blow per person per turn! / Article 33: no running on the bridge! / Article 40: rings are for fingers! / Article 40b: small rings too! / Article 41: no bubbles without a permit! / Article 42: gold is for officers only! / Article 18: feet stay on the floor! / Article 99: that is not allowed!
- Partner down: Zvonko: Solo show, folks! Both clubs! / Mladen: Emergency regulations! Article 1 is suspended!
- Beaten: Zvonko: And the crowd goes... quiet. Fair. / Mladen: I'll file a complaint. From down here.
- Krešo when hit: Ow! I'm the hostage, not the target! / Watch it! That's my good side! / I'm chained to a wheel, not a dartboard! / Put it on Dvornik's tab! / Somebody aim! Anybody!

**SW:1721** [Donat, Davor and Opto all down]
- (narration): Up on the bridge, three thumps, one after another. Then Zvonko, counting to ten.
- Zvonko: And DOWN they go! Ten points each! Mladen, get them up, the show isn't over.
- Mladen: Regulation twelve: an unfinished fight is started again from the beginning.
[fight restarts with the "rematch" lines]

**SW:1732** `_kizaru_won` [flag `skamp_flight_kizaru_admins_beaten`]
- Zvonko: (Flat on his back.) And that's... that's the match, folks. I'd like to thank Mirko. And Slavko.
- Mladen: This is highly irregular. I will be writing all of you up. In three copies.
- (narration): The trapdoor bangs open from below, and you climb up out of the brig, cross and dusty.
- (narration): Davor knocks the chain off the wheel with the hilt of his sword. Krešo rubs his wrists.
- Krešo: About time. Who's paying for the days the bar was shut? Not me. I was kidnapped.
- Opto: We brought figs.
- Krešo: Figs. I'm rescued by a fig delivery.
- Davor: Dvornik's still on the pad. He sent these two up so he wouldn't get dust on his coat.
- Veki: (Down the chain, shouting.) Their engine's dying! I'll lower her onto the pad on the chain, nice and slow. Hold on to something gold.

### 10. Landing on the pad

**SW:1154** `land_kizaru_ship` [flags `skamp_flight_done`, `kizaru_landed`]
- (narration): Veki lets the chain out a link at a time. The Kizaru ship sinks onto Smokva's pad with a long groan, smoke rolling from its stern and gold plates hanging loose.
- (narration): The chain drops free. The Lasta stays in the air over the pad, her drive humming, her ramp hanging down.
- Veki: I'm not landing next to that. If it goes up, I want to be up here.
- Davor: Dvornik is in the yard. He'll want you alone; that's how the Kizaru fight. Go on. We'll be watching.
- Donat: If you lose, I'm telling everyone.
- Opto: I'll keep a ring ready. Up here. Where it's no use at all.
- Krešo: Mind my tables! Each one is worth more than your ship!
- (narration): You jump from the ramp and land on the rock beside the wrecked ship. Across the bridge, in the middle of Krešo's yard, a man in gold armor is wiping a crossbow bolt with a white cloth.
- Dvornik: (Without looking up.) Just you? How economical.
- Notice: "Cross the bridge into the yard. Dvornik is waiting there, and you fight him alone."

Status (SW:567): "Dvornik waits in Krešo's yard. Cross the bridge; you fight him alone. The others watch from the Lasta."
Spots while he waits: Lasta (SW:798) "Dvornik's Kizaru ship sits on the pad, smoking. The Lasta hangs in the air above it; Donat waves you on towards the yard." / Ramp (SW:803) "The Lasta's ramp hangs far out of reach. Veki won't land until Dvornik is dealt with." / Bar (SW:843) "Nobody is behind the counter. Krešo is up on the Lasta, watching the yard."

### 11. The duel with Dvornik in the yard

**SW:3323** `start_dvornik_duel` [first time, flag `dvornik_met`]
- (narration): Republic soldiers stand round the yard by the fence, spears grounded. None of them moves to help him, and none of them moves to stop you.
- Dvornik: Dvornik, Kizaru of the Republic. You've met my Admins. I apologise for them. For Zvonko especially.
- Dvornik: And look at you. Brine eyes and a tunic somebody's grandmother was buried in.
- Dvornik: Krešo calls this yard a terrace. I'd call it a reason to wash.
- (narration): He loads the bolt, holds it up to the light, and wipes it once more.
- Dvornik: My husband Ivo expects me home on Blockovia by the end of the week. Let's not keep him waiting.
- Notice: "Each of Dvornik's powers shows a warning: a red ring where a barrel, a table or an exploding bolt lands, a gold line before his dash, five faint lines before a volley, a dotted line for the bolt that turns. Beer and mud make him stop to wipe his armor."

**SW:3333** [restart]
- Dvornik: Up again? Good. I hate an unfinished job.
- (narration): He rests the crossbow on his shoulder and flicks a speck of dust off his gauntlet.

Status (SW:565): "Duel with Dvornik (%d/%d). Red rings, a gold line and dotted lines show what comes; beer and mud make him stop to wipe his armor."

[fight: MC alone against Dvornik]
In-fight barks (DV):
- Banter (DV:132): Is that a tunic or a cry for help? / Krešo calls this a tavern. I've seen cleaner stables. / Your old man Davor. Does he still remember which end of a sword is which? / Ivo would hate this yard. Ivo has taste. / Those boots have never met polish. / I've seen better tailoring on a sack of figs. / When this is over I'm writing to Ivo. On clean paper. / The Brine eyes, the cheap cloth. You're a set. / Davor taught you? That explains the footwork. He learned it before the Confederation. / Krešo's beer. I can smell it from here, and I'm upwind.
- Throw (DV:405): Catch! / Krešo won't miss one table.
- After dashes (DV:460): (Panting.) Enough.
- Volley (DV:552): Five Banishing bolts. Let's see what you are.
- Turning bolt (DV:582): Hide behind the table. Go on.
- Beer (DV:144): Beer! On the gold! / Krešo's beer. On me. Unbelievable. / That will stain. That will STAIN.
- Mud (DV:145): Mud! Mud on a Kizaru! / Do you know how long this takes to polish? / Disgusting. Hold still. No. Not you.
- After wiping (DV:633): Better.
- Cracks (DV:147): My plate! Do you know what that plate cost? / That was hand-polished! / Fine. Lighter is faster.
- Beaten (DV:148): Not. The. Face.

**SW:3378** `_phase_strike_scene` [the first blow through his plate after 3 turned blows]
- (narration): The blade blurs cyan for a moment and goes through the gold plate as if it weren't there.
- Donat: (from the Lasta's rail) You went through it! Do that again!
- Dvornik: That... was polished this morning.
- Donat: G! Glitch the blade before the blow. It eats meter, so pick your moment!
- Notice: "You learned Phase Strike (G): the next blow in %.1f s goes through armor and shields. Glitching II complete."

**SW:3399** [knockout]
- (narration): The yard tips over and the gravel comes up to meet you.
- Dvornik: Down. Naturally. (He steps back so nothing gets on his boots.) Somebody pick it up. I'm not touching it.
- (narration): Two soldiers haul you to your feet and walk you back into the yard.
[duel restarts]

### 12. Dvornik beaten and leaving

**SW:3412** `_dvornik_won` [flag `dvornik_beaten`]
- Notice (if Opto is in the party): "Opto: +%d health, and his shields last longer."
- (narration): Dvornik sits down hard in the gravel. A last gold plate slides off his shoulder and rings on the stones.
- Dvornik: Not the face. ...You've scratched every plate I own.
- (narration): The soldiers by the fence look at each other, then at the sky. None of them moves.
- You: The armor. Take it off.
- Dvornik: It was made for me. Fitted. It will hang off you like a tent.
- (narration): He unbuckles it plate by plate, without hurrying, and lays each piece on a clean cloth. Underneath he wears navy underclothes. He keeps his white gloves on.
- Dvornik: Polish it. Weekly. If Ivo hears I lost it to someone who doesn't polish, I'll never hear the end of it.
- Notice: "You took Dvornik's Elite Armor. Equip it from your pack."

Status (SW:557): "Smokva is free, and Dvornik's Elite Armor is yours."

**SW:3444** `_dvornik_leaves`
- Dvornik: (He straightens his collar and walks out of the yard.) Soldiers. We're leaving.
- (narration): A small Republic launch drops out of the dust and settles on the rock past the bridge. The soldiers file out after him.
- Dvornik: (From the hatch.) This isn't over, Brine. Next time I'll bring a bigger cloth.

**SW:3475** `_lasta_lands`
- Veki: (Over the yard, from the Lasta.) Is he gone? Good. Hold on, I'm clearing my pad.
- (narration): Veki hooks the wrecked Kizaru ship again and drags it off the edge of the pad. It slides away into the dust current, trailing smoke.
- (narration): The Lasta settles onto the pad in her usual place, and her ramp comes down.
- Krešo: My yard! Look at my yard! Who's paying for the tables? He threw my tables!
- Davor: Alone against a Kizaru. Well fought. He had a lot to say about my age. He's not wrong, but he's not getting the last word.
- Donat: Lucky. ...Fine. Not lucky.
- Opto: Can I polish the armor? I'd like to see my face in it.

### 13. The Elite Armor goes to Davor

**SW:3509** `_give_davor_armor` [flag `davor_armored`]
- (narration): You carry the folded gold plates over to Davor and set them down at his feet.
- You: This is yours.
- Davor: Mine? You beat him. You took it off him. Wear it.
- You: You leapt that hole when nobody else could, and that opened the bridge. You held the Admins while I was stuck in the brig. You deserve it more than I do.
- Davor: I'm an old man. Gold on an old man is a waste of gold. Give it to Donat, he'd at least enjoy being looked at.
- Donat: I would. But he's right, it's yours.
- You: I'm not taking it back. Put it on.
- (narration): Davor looks at the plates for a long time. Then he picks up the breastplate and turns it over in his hands.
- Davor: ...Fine. Over my own clothes, though. I'm not dressing up like him.
- (narration): He buckles the breastplate on over his shirt, then the shoulder plates, the knee guards and the boots. The gold catches the light from the yard.
- Davor: Heavier than a plank. I'll get used to it.
- Notice: "Davor wears the Elite Armor: 6 armor, +200 health, +15 attack."
- Notice: "Smokva is free. Talk to Veki to fly to Ambar."
- [fallback notice, if Davor is missing or already armored, SW:3511: "Smokva is free. What comes after Dvornik is not in the game yet."]

Status (SW:556): "Smokva is free, and Davor wears Dvornik's Elite Armor. Veki on the pad flies the party to Ambar, where Julius lives."

### 14. Departure

**SW:1118** Veki [after `davor_armored`]
- Veki: My pad, my ship, no Kizaru. The Turtles say Julius sits in Pajser, on Ambar, in a palace the size of a planet. I can land on the meadow west of the town. Shall we?
- [choice: Fly to Ambar / Not yet]

**SW:1124** Veki [after `dvornik_beaten`, before `davor_armored`]
- Veki: My pad, my ship, no Kizaru. Give Davor his gold first, then we'll talk about where we go.

Idle talk that still plays on Smokva after the chapter:
- Davor (SW:2519): Martin will lick his wounds and come back. Let him. We'll be here. / Krešo still has that photo up? He never could throw anything away. / Thank you for coming for me. I mean it. Don't make it a habit, though.
- Donat (SW:2566): Your friend Davor snores. Did you know that? The whole flight. / Martin's ships are scrap and his face was worth the trip. Now leave me alone with my drink.
- Opto (SW:2556): So this is Krešo's bar. Dad said never to drink anything here that's blue. / Everything is purple here. Even the floor. Is that the Parrots' doing? / I promised Dad I'd write. Does Smokva have a post office? Does anywhere?
- Krešo (SW:262): the general lines, starting with "Welcome to Smokva. Beer is six gold. Water is seven; water has to be shipped in."

[Pumpoo's flight training is not in the game. That matches the note from 2026-11-17 ("Pumpoo flight training skipped for now"; the MC learns to fly in the Nikola fight). The departure goes straight to Ambar.]

---

## Part 2: Findings

### 1. ERROR: Veki warns about a hook the Kizaru ship doesn't have
SW:319: `"Here comes the gold one. Hook it with R and we go across. Keep out of its red strip; if its hook gets us first, we're done."` and SW:325-327 (`harpoon`, `harpoon_miss`, `harpoon_hit`).
The `kizaru_ship` entry (GD:419-427) has no `harpoon_speed`, and its comment says "It has no hook of its own". ship_battle.gd only fires a harpoon when `harpoon_speed` is set (ship_battle.gd:871), so no red strip ever shows and the three harpoon lines never play. Veki tells the player to dodge something that never comes. The `lost` line, "I'm cutting us loose", also assumes a hook. The SW header comment (SW:84-85, "or its hook catching her") is out of date for the same reason.
Fix: change Veki's line to something like "Here comes the gold one. Hook it with R and we go across. Keep off its nose; those bolts hurt." Delete the three harpoon entries, or give the ship a hook if that was the plan. Make `lost` "I'm pulling us out. We'll come back at them."

### 2. CONTINUITY: Davor knows Krešo is on the ship before anyone hears him
SW:331 (radio `boarded`): `"The hook's in. Across the chain, all of you! Krešo's on that ship."`
This plays when the battle ends. The scene right after (SW:1241-1243) is where Krešo is first heard ("Somewhere behind them, faintly") and Davor says "Krešo's alive." Until then the party only knew the bar was dark and Krešo was "hiding or not free" (Turtles' warning, SW:1914), so the radio line comes too early.
Fix: radio line "The hook's in. Across the chain, all of you!", and keep "Krešo's alive" in the scene.

### 3. CONTINUITY: Mladen numbers his rules inconsistently
- SW:320: "Article 4: when the escorts fall, the commander's ship engages."
- SW:1601: "Regulation four, paragraph nine: visitors to the bridge must be announced."
- SW:323: "Article 9: the commander's ship is not to be scratched."
- KA:126: "Article 9: boarders are to wipe their feet."
- KA:717: "Article 12: the hostage stays undamaged!"
- SW:1728: "Regulation twelve: an unfinished fight is started again from the beginning."

Mladen is the one who quotes the rules exactly. Two different Article 9s, plus "Article 12" and "Regulation twelve" meaning different rules, read like a mistake, not a joke.
Fix: use one system ("Article N") and give each rule its own number. For example, make the boarders rule "Article 19: boarders are to wipe their feet" and the restart rule "Article 50: an unfinished fight is started again from the beginning." Keep "paragraph" only as a sub-part of an article ("Article 4, paragraph 9").

### 4. CONTINUITY: The cupboard soldier is still "a mop" after he attacks
SW:1292: `"kz_main_cupboard": [["", "Mops, buckets, tins of polish, and a soldier in navy and gold squeezed in among the mops."], ["Soldier", "I'm not here. I'm a mop."], ["Davor", "Then stay a mop."]]`
The cupboard group (KS:47, rooms [3, 2]) rushes the party when it enters the Boot Room ("The cupboard door bangs open behind you"). After that, looking in the cupboard still shows him hiding there and agreeing to stay put, even when he has been beaten.
Fix: make the look depend on the soldier flag (`kz_soldier_cupboard...`). After he is beaten: "Mops, buckets, tins of polish, and a soldier-shaped gap among the mops." Or move the joke soldier somewhere that doesn't rush.

### 5. ERROR: The fallback notice says nothing comes after Dvornik
SW:3511: `"Smokva is free. What comes after Dvornik is not in the game yet."`
Ambar is in the game. If this fallback runs (Davor is not a valid node), the player is also stuck: Veki only says "Give Davor his gold first" (SW:1124), and nothing else lets the player hand over the armor.
Fix: give the text the same wording as the real ending ("Smokva is free. Talk to Veki to fly to Ambar."), and in that case set `davor_armored` or let Veki offer Ambar anyway.

### 6. CONTINUITY: Davor's idle lines are out of date after Dvornik
SW:2520-2522: `"Martin will lick his wounds and come back. Let him. We'll be here."` and `"Thank you for coming for me. I mean it. Don't make it a habit, though."`
These still play after Smokva is freed and Davor wears the Elite Armor. Martin hasn't been the threat for two chapters. Donat's (SW:2567-2568) and Krešo's general lines also take no notice that Krešo was just kidnapped and freed. Krešo opening with "Welcome to Smokva" right after the rescue reads oddly.
Fix: add a post-`dvornik_beaten` set. For example, Davor: "This gold pinches at the knees. Don't tell Donat." / "Dvornik will be back. Kizaru don't lose twice quietly." Krešo: "Free drinks for my rescuers. One each. Small ones."

### 7. UNCLEAR: Davor thanks the MC for his leap, but the bridge needed all three
SW:3518: `"You leapt that hole when nobody else could, and that opened the bridge. You held the Admins while I was stuck in the brig."`
The bridge door needed two bolts and the thrower (KO:4-21): Davor's lever, Donat's dash through the cage, and Opto's shield. Davor's leap opened one bolt. Saying it "opened the bridge" sells Donat and Opto short, and Donat is standing right there.
Fix: "You leapt that hole, and you held the Admins while I was stuck in the brig. You deserve it more than I do."

### 8. UNCLEAR: "he's right" points at the wrong man
SW:3520: `Donat: "I would. But he's right, it's yours."`
The line before is Davor's, so "he" reads as Davor. Davor just said "give it to Donat", which is the opposite of "it's yours".
Fix: "I would. But the kid's right, it's yours."

### 9. UNCLEAR: Why the MC fights Dvornik alone
SW:3179: `Davor: "Dvornik is in the yard. He'll want you alone; that's how the Kizaru fight."` then `Dvornik: "(Without looking up.) Just you? How economical."`
Davor's reason doesn't match what the player has just seen: this Kizaru sent escorts, two Admins and a ship full of soldiers. Dvornik never asks for a one-on-one, and his "Just you?" sounds as if he didn't expect it. The real reason in the scene is that Veki won't land. The note (2026-11-09) only says the user switched to an MC-alone duel; no reason was given in the story.
Fix: give one clear reason. For example, Davor: "Look at the fence. Soldiers all round it. If we all go down, they all join in. One of us, and they watch. He wants to beat the Brine himself." Or Dvornik on the radio: "Only the Brine. Bring the rest and my soldiers join in."

### 10. CONTINUITY: "Before the Confederation" is the wrong time marker for Davor
DV:140: `"Davor taught you? That explains the footwork. He learned it before the Confederation."`
Davor was an Admin of the Old Republic. The Confederation is a different nation, founded in year 83 (confederation lore note), and has nothing to do with Davor's training. A Republic officer would count from the Republic's own history; Davor himself says "Before the split".
Fix: "He learned it before the split." or "He learned it when Block still stood."

### 11. UNCLEAR: Davor's remark about his age depends on a random line he couldn't hear
SW:3498: `Davor: "Alone against a Kizaru. Well fought. He had a lot to say about my age."`
Dvornik only mentions Davor in 2 of 10 random banter lines (DV:134, DV:140), so many duels never mention him. Davor is also up on the hovering Lasta, across the bridge. The kizaru_news scene (SW:952) sets up "Dvornik. I know the name." and nothing ever follows it up.
Fix: put one Davor line in Dvornik's fixed opening (SW:3326ff), e.g. "And the old man up there. Davor. I saw your poster. Twenty thousand. You used to be worth twice that." That also follows up "I know the name". Or change Davor's line to "I heard what he said about me from up there."

### 12. UNCLEAR: Dvornik fires Banishing bolts at someone his poster says to bring alive
DV:552: `"Five Banishing bolts. Let's see what you are."`
The poster (SW:942) says "Bring alive", and Mladen (SW:1603) says Dvornik signed it for "the Brine". Banishing kills for good (lore note), and only a Brine is safe from it. "Let's see what you are" works if Dvornik is testing whether the MC really is a Brine, but nothing says so.
Fix: "Five Banishing bolts. If you're really a Brine, you'll live. If not, the poster was wrong."

### 13. CONTINUITY: Davor talks about Banishing as if it were new to him
SW:1296: `Davor: "Leave them. Whatever they banish, I don't want them pointed at us."`
Davor was an Admin, and Admins carry Banishing swords and bows; he hid his own (lore note). "Whatever they banish" makes him sound as if he doesn't know.
Fix: "Leave them. I carried those once. I know what they do, and I don't want them pointed at us."

### 14. UNCLEAR: The "Equip it from your pack" notice comes seconds before the armor is given away
SW:3437: `"You took Dvornik's Elite Armor. Equip it from your pack."`
In the same chain of scenes the MC gives the armor to Davor (SW:3509ff), and the code takes it off the MC if he had already put it on.
Fix: "You took Dvornik's Elite Armor." Leave out the equip hint.

### 15. STYLE: Mladen's banter mentions holding the hostage, which he doesn't do
KA:126: `"Article 14: hostages at arm's length."`
In this version Krešo is chained to the wheel (option B), not held on Mladen's chain as in the older note. The line fits the old staging. Small, but easy to fix.
Fix: "Article 14: hostages stay chained to the wheel."

### 16. UNCLEAR: Donat's "In three copies" joke comes before Mladen has said it
SW:1644: `Donat: "Nobody bets on me? Write that down, Mladen. In three copies."`
"Three copies" only appears on Mladen's desk (an optional look, SW:1299) and in Mladen's own line after the fight (SW:1744). A player who skipped the desk hears Donat quote a joke that hasn't been told.
Fix: "Nobody bets on me? Write that down, Mladen. In your little book."

### 17. STYLE: Donat's drill offer is too clipped
SW:2401: `"Three clean ones, copy doing the work. Ready?"`
It reads like shorthand, not speech.
Fix: "Three clean hits where the copy does the work. Ready?"

### 18. STYLE: Donat's cage line doesn't make sense
KO:176: `"Bolt's back. And the cage opens from the inside, look. Locked in, I'm a genius; locked out, they're idiots."`
The second sentence doesn't say anything clear.
Fix: "Bolt's back. And the cage opens from the inside, look. They locked the key out and the latch in. Geniuses."

### 19. STYLE: "Heavier than a plank" is an odd comparison
SW:3525: `Davor: "Heavier than a plank. I'll get used to it."`
A plank isn't heavy, and nothing about planks has come up.
Fix: "Heavier than it looks. I'll get used to it." or "Heavier than my old armor. I'll get used to it."

### 20. STYLE: The ending status text is stiff
SW:556: `"Smokva is free, and Davor wears Dvornik's Elite Armor. Veki on the pad flies the party to Ambar, where Julius lives."`
"Veki on the pad flies the party" isn't an instruction and reads awkwardly.
Fix: "Smokva is free, and Davor wears Dvornik's Elite Armor. Talk to Veki on the pad to fly to Ambar, where Julius lives."

### 21. CONTINUITY: Veki repeats something the Turtles never said on screen
SW:1119: `"The Turtles say Julius sits in Pajser, on Ambar, in a palace the size of a planet."`
In the Turtles' scenes Pumpoo only says "we know his house" and "Send word when you're ready for Julius" (SW:1920). Nobody sends word, yet the Turtles are at Ambar when the party lands. It is an acceptable shortcut, but a short line would close the gap.
Fix: "The Turtles left me their charts: Julius sits in Pajser, on Ambar... I've sent word to Pumpoo. Shall we?"

### 22. STYLE: Small inconsistencies in how lines are written
- SW:3385: `"(from the Lasta's rail)"` is lower case. Every other stage note is capitalised ("(On the radio.)", "(From below, faintly.)"). Fix: "(From the Lasta's rail.)".
- SW:3390: when Glitching II is not complete, the Phase Strike notice ends with a trailing space. Also, the player is never told that Repeat and Phase Strike together make "Glitching II": Donat never names it, so "Glitching II complete." comes out of nowhere. Fix: in Donat's Repeat lesson (SW:2329), say "Glitching II starts here. You can copy things."
- SW:942-943: the poster "WANTED: the hacker who helped him." uses "him" with nothing for it to refer to on that poster. Fix: "WANTED: the hacker who helped the Brine."

### 23. STYLE: Dvornik's beaten shout and the scene's first line repeat each other
DV:148 `"Not. The. Face."` is shouted at 0 health, and the scene opens at once with SW:3431 `"Not the face. ...You've scratched every plate I own."`.
Fix: keep the bark, and start the scene line at "...You've scratched every plate I own."

### 24. UNCLEAR: Opto gets a power-up from a duel he only watched
SW:3416-3418: notice "Opto: +%d health, and his shields last longer." shows as soon as Dvornik is beaten, before any dialog. Opto watched from the Lasta, and nothing in the scene explains the boost.
Fix: show the notice after the armor scene, with a line from Opto or Davor, for example Davor: "And you, Opto. You held that shield on the bridge longer than I've seen anyone hold one." Or tie it to the bridge fight he actually took part in.

### 25. UNCLEAR, unused text: the old Skamp-flight landing scene can't be reached and contradicts the chapter
SW:2304-2313: `"The Lasta settles on Smokva's pad. Krešo is in the bar door before the ramp is down."` / `Krešo: "You're back! Did you bring my langoustine? And who's the new one?..."`
`_talk_to_veki_in_flight` now always goes through the Turtles, the Kizaru battle or `land_kizaru_ship` on the Skamp flight, so this branch of `land_on_smokva` never runs. It shows Krešo greeting the party freely, which no longer matches the story. Remove it so nobody brings it back by mistake.

### Outside my stretch, noticed in passing
- SW:2430 (Davor's Opto drill bark on the same flight): `"Take Veki to the far ring; Donat will be shooting at her."` Veki is male everywhere else (Krešo, SW:267: "He looked at my fridge"; "his ship" in other worlds). Fix: "at him". LT has the same in a comment ("Donat's bolts must not touch her").

### Checked against the memory notes
- The note says Dvornik is level 15 and Zvonko and Mladen are level 11 with 700 health (GD:350-357). This matches. The older "level 14" in step 4 of the arc order was replaced on 2026-11-09.
- Elite Armor: 6 armor, +200 health, +15 attack, worn over Davor's own clothes, and Davor refuses first. This matches paprika-davor-elite-armor.
- Zvonko does the radio and Dvornik speaks once from the ground; Krešo is chained to the wheel on the bridge (option B); the trapdoor drops the MC into the brig; Davor, Donat and Opto each pass an obstacle; Phase Strike is found in the duel; Dvornik leaves humiliated and promises to return. All of this matches the 2026-11-12 rework. The note's "Dvornik walks off with his cape spotless" is older and was replaced by the underclothes ending. The code is newer here.
- The air battle has escorts before the hook, matching the planned revision of 2026-11-10.
- The note says the Kizaru ship has "three attacks", and so does the code. The radio still has hook lines from an earlier design (finding 1).
