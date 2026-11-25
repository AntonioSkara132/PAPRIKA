# Story review 05: Ambar (Pajser)

Scope: scripts/world/ambar_world.gd, scripts/world/ambar_teams.gd (no dialog), Ambar fighter barks (nikola_boss.gd, pjeskers_boss.gd, flasta_boss.gd, smokva_brawler.gd, snow_turtle.gd, skamp_kiwi.gd).

Pumpoo's flight training: there is none before Ambar outside lasta_training.gd. Smokva hands off straight to Ambar (smokva_world.gd:1119, Veki: "Fly to Ambar"). This matches the memory note "Pumpoo flight training skipped for now" (2026-11-17); the MC learns to fly in the Nikola fight instead.

## 1. Script

### Arrival (ambar_world.gd:983)
[on first load, flag julius_met not set]
Status: "Pajser, on Ambar. Julius's city. You are in %s."
- : The Lasta settles on the yellow-green grass at the edge of Pajser. Beyond the meadow, mushrooms as tall as towers, and amber glinting in the walls.
- : Nobody comes out to meet the ship. Then the air at the edge of the meadow flickers: cyan and magenta bands stack up, and a man in a cream suit steps out of them.
- Julius: Welcome to Pajser. Lovely, isn't it? I paid for most of it.
- Julius: And you brought turtles. How festive.
- Pumpoo: Hello, Julius. You still owe us for Chvarak.
- Julius: I owe a great many people. Most of them stopped asking.
- Julius: So. On Skamp I made you an offer, and I said it would stay open. Here we are. Have the Lastans decided to join me?
- Donat: The what?
- Julius: The Lastans. After your little ship. My people have been calling you that for weeks. You should be flattered.
- Davor: We've decided. No.
- Opto: No.
- Donat: No, with some words I'll keep to myself.
- You: No.
- : Julius looks from one face to the next, and for a moment he stops smiling.
- Julius: Pity. Then you will pay for it. All of you, and the turtles too.
- Julius: My people are in every street between here and my door. Do come up, if you get that far.

(ambar_world.gd:1009) [Julius teleports out; flag julius_met]
- : The bands stack up round him again, and he is gone. A few dots fizz on the grass, then nothing.
- : From the market comes the sound of shutters banging down, and boots on the paving.
- Pumpoo: That's the welcome. Turtles, with me. Lastans, try to keep up.
- Davor: To the market.

Status: "Julius's hackers are coming out into the market. Go and meet them, with the Turtles. You are in %s."

### Talk lines at any time (ambar_world.gd:839-881)
- Veki (in a fight): I'm not taking off with hackers in the streets. Go!
- Veki: I'll keep the engine warm. If it goes badly, run back here and we're gone. / Julius's palace has more windows than Smokva has people. I counted from the air. [choice: Fly to Smokva / Not yet]
- Donat: Mushrooms the size of houses. I keep waiting for one to fall on me. / Every hacker Julius ever paid is in this town today. Good. Saves us looking for them. / The Turtles fight dirty. I like them more every day.
- Davor: The gold is heavy, but it stops a club. I'll take heavy. / Watch the Turtles' ice. It doesn't care whose side you're on. / Julius wants us tired before we reach his door. Don't give him that.
- Opto: I can keep the shield up longer now. Stand close to me when they shoot. / The whole town hides behind its shutters. They're scared of him, not of us.
- Pumpoo: Two things win a fight: water and timing. We've got the water. / Stay out of my ice unless you like skating.
  [after pjeskers_won] Sandro, Fidger... Nobody saw who. Watch the floor. / We finish this, then we take them home.
- Sandro: I painted half of Julius's posters once. He paid well. He still owes me for the frames. / If you see two of me, the uglier one is fake.
- Fidger: When I spin, don't follow me. Nobody can see in the snow, me included. / Ready when Pumpoo is. Pumpoo is always ready.
- Mr. CarrotNose: My snowmen don't melt here. The mushrooms keep it cool. / If one of my snowballs knocks you over, it was meant for someone else.
- Shelly: I'm the fast one. Yes, really. Stop laughing. / Give me a Kiwi to chase. Any Kiwi.

Look texts (ambar_world.gd:158-169): fountain, bakery, apothecary, amber stall, watch post, palace door ("...They are shut, and for now the fight is out here."), service stairs, inn bar, cellar shelves, Mayor's chair. Spot notices: "Not now: finish this fight first." (758, 768, 781); "Boing. You land on the roof of the watch tower." (784).

### Market fight (ambar_world.gd:2705)
- : The market is empty of buyers. Hackers come out between the stalls instead: plain coats, Phase hackers flickering at the edges, and Pyjama hackers further back.
- Pumpoo: Turtles! Spread out, ice in the middle!
- Donat: Three lots of them, by the look of it. Don't stop after the first.
Notice (2638): "B: Pumpoo sprays ice the way you face. Cena leaves prints after he crosses it."
Status: "The market, wave %d of %d. The Turtles fight with you. You are in %s."
[wave 2] (3121) : More of them come out from between the stalls.
[wave 3] (3125) : The last of them come out: Pyjama hackers and Jumpsuits, in no hurry at all. / Pumpoo: Last lot! Hold the ice!
[on loss, general] (3260) : A blow knocks you flat, and for a moment Pajser spins round you. / Davor: Up! Get up! This is Julius's town; nobody rests here.
[on retry, every fight] (2699) : Back on your feet. Again.

Won (3139):
- : The last hacker runs off down an alley. The market is quiet, and the Turtles are still standing.
- Pumpoo: Good. That's the warm-up.
- Sandro: (Coming back from the south road.) Pumpoo, Kiwis on the farms. All four of them, digging up the mushroom rows.
- Pumpoo: Then the Turtles go south. Feathers are ours.
- Pumpoo: Come by the farm if you get bored. If you don't, we'll manage.
- : The Turtles head off down the south road, Shelly well ahead of the others.
- Davor: The Parrots hold the east gate. Puffa and Ruff, and Jumpsuits with them.
- Donat: Then that's mine. I owe those two since Smokva.
- Opto: Ours. I'm going with you. Someone has to keep the shield up while you shout at them.
- Davor: And Luster's up on the watch tower in the west. From up there he can shoot at anyone in the street. You and I get him down.
- Donat: If you finish early, come and watch me work. If not, we'll manage. Like the Turtles.
- : Donat and Opto head off east, towards the gate.
Notice: "Donat and Opto hold the east gate. Help them, or leave it to them. Luster is on the watch tower in the west. The Turtles are at the farm in the south."
Status: "Luster is up on the watch tower in the west.[ Donat and Opto hold the east gate against the Parrots.][ The Turtles are at the mushroom farm in the south.] The cap walk over the market has hackers on it. You are in %s."

### Optional: street groups (2701) and cap walk (2711)
Street, one of: "Hackers step out from between the houses. Julius's people really are in every street." / "A few of Julius's hackers were waiting round the corner." / "Hackers in a doorway. They saw you first."
Status: "Julius's hackers in the street. You are in %s." Won: "The last of them runs off between the houses."
Cap walk: : Up on the cap walk, four hackers in jumpsuits turn round from the railing. / Davor: Keep away from the edge. It's a long way down to the market.
Status: "Jumpsuit hackers on the cap walk. You are in %s."
Won (3156): : The last Jumpsuit hacker climbs over the railing and slides down a mushroom stem to the street. / Donat: They do that on purpose, you know. Look cool on the way out.

### East gate (2541)
- Donat: Come to help, or just passing? Puffa and Ruff are right there, and they've seen you. [choice: Fight beside them / On to the tower (or "Keep going" after Luster)]
- [pass] Opto: Go on. We'll hold them here.
Fight (2716):
- : At the east gate Donat and Opto stand face to face with two Parrots: a puffed-up bird in a feather coat, and one with a ruff round his neck.
- Donat: Took your time. We were about to start without you.
- Puffa: The whole little Lasta crew! Julius said you'd come knocking.
- Ruff: Which one of me are you going to hit? Choose carefully. (He swings a chain round his hand.)
- : Three hackers in jumpsuits step out of the gate arch behind them.
- Donat: Purple Parrots. I've been waiting for this since Smokva.
- Opto: Mind Ruff's chain. If it catches you, someone hit him, quick. And watch Puffa's line: it comes back pink.
Status: "Puffa and Ruff at the east gate, with Donat and Opto. You are in %s."
Barks (smokva_brawler.gd): "My chain!" (779), "Got you!" (933), "Hold still!" (979), Donat-evade barks "Too slow." / "Missed." / "Lag much?" / "Nope." (155).
Won (3161):
- Puffa: Fine! FINE! Julius can do his own fighting!
- Ruff: The real me is leaving now. So is the other one.
- : The two Parrots scramble up the watch post and over the wall.
- Donat: Thanks for coming. Not that we needed it.
- Opto: Together again, then. The palace is north, through the square.

### Farm (2726)
- : Between the mushroom rows the Turtles and the Kiwis are already going at it. Snow and feathers everywhere.
- Flaps: Sugar! You again. I still haven't paid off my ship.
- Pumpoo: Lastans! Take the singer, the rest are ours!
Notice (2638) again: "B: Pumpoo sprays ice the way you face. Cena leaves prints after he crosses it."
Status: "The Turtles and the Lastans against the Kiwis on the mushroom farm. You are in %s."
Kiwi barks (skamp_kiwi.gd:104-113 and shouts): Snoot "La la laaa!", "This one's for Skamp!", "Hit it, boys!", "Ooh, sugar, sugar!"; Burrow "Too loud.", "I was asleep.", "Who raids at dusk?", "My feet hurt."; Scoot "Let's GO, Kiwis!", "Yeah! Yeah!", "Snoot's on fire!", "Kiwis! Kiwis!"; Flaps "Back to work, sugar.", "Less singing, more taking.", "Grab it all, boys.", "Chop chop, sugar."; flee lines "My voice! Run!", "Fine. Back to bed.", "Kiwis, out! Out!", "Sugar, we're leaving!"; power shouts "La, la, la, LAAA!", "Too loud. Going under.", "Wheee-oo! Hype it up!", "My shades!", "Fresh again.", "Breakfast, sugar!", "Glitch combo, sugar!", "Watch this, sugar.", "Too high, sugar.", "Missed me, sugar."
Turtle barks (snow_turtle.gd:134-146, plus shouts): Pumpoo "Again! Faster!", "Is that all the Lasta has?", "Mind the ice!", "Turtles, wider!"; Sandro "Hold still, I'm painting you.", "Art takes time.", "That colour suits you.", "Nobody look at me."; Fidger "Can't stand still. Won't.", "Spin? Spin. Spin!", "My foot's itchy.", "Go go go go."; CarrotNose "Brrr. Worth it.", "Lovely weather.", "Another one, lads!", "Mind my nose."; Shelly "Catch me!", "Too slow!", "Round and round!", "Keep up!"; knocked down: "Ow. Fair. Good hit." / "Ow. Fair. Nice brushwork." / "Ow. Fair. Sitting. Hate sitting." / "Ow. Fair. Mind my nose." / "Ow. Fair. Need... a minute."; others: "Breath's back!", "Shelly! Ice for you!", "Into the spin with you!", "On the ice? Lovely!", "Cold shower!", "Tank's dry! Hold on!", "Pumping! Nobody hit me!", "Look at the pretty colours, %s.", "Wait. Which one am I?", "Spin? Spin. SPIN!", "Whoa. Floor's moving.", "Up you get, lad. Brrr.", "Snowball fight!", "Round and round we go!", "Need... a breather.", "Ow! Lost it.", "Oi! %s!" / "Oi! Right, you."
Won (3170):
- Flaps: Sugar, we're leaving! Again!
- : The Kiwis scatter between the mushroom rows and are gone over the south wall.
- Pumpoo: Thanks for the help. We had it, mind.
- Shelly: I had it. The rest of you were slow.
- Pumpoo: We'll hold the city. Go and knock on Julius's door.

### Luster on the watch tower (2732)
- : On top of the watch tower, on the blue cap, Luster stands with his chandelier glowing.
- Luster: Only two of you? Julius said there'd be more. Never mind. I can see the whole street from up here.
- Davor: He can't come down, and we can't go up. Arrows, then. I brought a bow.
- Luster: Julius taught me a few things. Let me show you.
- : His bolts come down over the walls. Every ring is followed by pink copies, one after another.
- Davor: That cap at the foot of the tower is a bouncy one. If you jump on it, it'll throw you up there.
Status: "Luster on the watch tower, against you and Davor. You are [on the roof with him / below the tower: shoot up at him, or jump on the bouncy cap at its foot]. In %s."
Barks: Luster "You climbed up? Rude." (2841), "Help! Up here!" (2859); notice "Hackers come running to the watch tower." (2860).
Loss (3270): : The bolts close round you and you go down in the grass. / Davor: Up! Watch the pink flash, then move!
Won (3234):
- : Luster's chandelier flickers and goes dark. He sits down hard on the tower cap.
- Luster: That... wasn't the trick he promised me.
- : He slides down the far side of the cap and runs off along the wall.
- Davor: That's the tower clear. The palace gate is north, past the square.
Notice: "Luster is beaten. The palace gate is in the north."
Status: "Luster is down. The palace gate is in the north. You are in %s."

### Palace gate (2558)
[Luster not beaten] Davor: Luster's still up on the watch tower. We go in now, he shoots us in the back.
[only if east gate left alone]
- : Donat and Opto come up the street from the east gate. Donat's sleeve is torn, and Opto has a length of chain over his shoulder.
- Donat: Puffa ran off crying. Ruff ran off twice. Don't ask.
- Opto: The east gate is ours. I kept the chain.
[only if farm left alone]
- : Davor's radio crackles.
- Pumpoo: (On the radio.) Farm's ours. The Kiwis ran off south with their feathers full of snow. Shelly's still chasing one.
- Davor: Good work. We're at the palace gate.
- Pumpoo: (On the radio.) Then go. We'll hold the city.

### Fire Ring hacker in the yard (2741)
- : Inside the palace gate, on the white gravel, a hacker in a chimney hat waits under the green awnings. Smoke curls out of the top of the hat.
- Fire Ring Hacker: Only you? Good. The others can watch through the bars.
- : The gate swings shut behind you with a clang. On the other side, Davor grabs the bars.
- : He rubs his oven mitts together, and three fireballs come out of the coal on his chain and start to circle him.
- Davor: (Through the gate.) Mind the gaps between them! Step in, hit, step out. And when the ground goes red, get back!
Status: "The Fire Ring hacker in the palace yard, you alone. Step through the gaps; back off when the ground glows red."
Notice on pressing a party key (3463): "The others are behind the gate."
Loss (3265): : The fire closes round you and you go down on the gravel. / Davor: (Through the gate.) Up! When the ground glows, back off!
Won (3178):
- : The fireballs sputter out one after another. The hacker sits down on the gravel, and the smoke from his hat goes thin and grey.
- Fire Ring Hacker: Julius said you'd be tired by now. Julius says a lot of things.
- : He crawls off behind the hedges. The gate creaks open, and the others come through.
- Davor: Well fought. Alone, against that.
- Opto: The palace door is right there.
- Davor: Then that's where we go next.
Notice: "The city is won. The fight in the palace is not in the game yet."
Status: "The city is yours. The palace door is open. You are in %s."

### Palace door (1052)
- : The palace door is not locked. Through the gap, marble and a red carpet, and the sound of boots on stairs.
- Davor: Someone keeps this door. If Julius has more people in the city, they come through here, and they don't come in behind you.
- Davor: That's me. Go on.
- Pumpoo: CarrotNose, Shelly, stay with Davor. Sandro, Fidger, with me.
- Shelly: We get the door? Fine. I'll be fast at standing still.

### Entrance hall (2749)
Status: "Palace guards in the entrance hall. Davor keeps the door outside. You are in %s." (between fights) / in fight: "Palace guards in the entrance hall, wave %d of %d. Pumpoo, Sandro and Fidger fight with you. You are in %s."
- : The entrance hall is all marble and red carpet. Five guards in cream and green stand between the staircases, and two of them have crossbows.
- Palace Guard: The palace is closed to visitors. Especially to you.
- Pumpoo: Sandro, Fidger, the crossbows. Lastans, the ones in front.
Notice (2638) again: "B: Pumpoo sprays ice the way you face. Cena leaves prints after he crosses it."
[wave 2] (3123) : Doors bang on the landing. More guards come down both staircases, and two hackers with them. / Pumpoo: Keep them on the stairs! Ice on the carpet!
Loss (3275): : A halberd shaft catches you behind the knees and you go down on the carpet. / Donat: Up! The crossbows first, they never stop shooting.
Won (3189):
- : The last guard drops his halberd and runs up the stairs. The hall goes quiet, apart from the ice cracking on the carpet.
- Pumpoo: Two ways up from here. The gallery on the left, and the service stairs from the kitchen below.
- Pumpoo: We take the gallery. You take the kitchen. Whoever gets to the top first waits for the others.
- Donat: The kitchen. I could eat.
- Opto: Be careful, Pumpoo.
- Pumpoo: Careful is for people without shells. Sandro, Fidger, with me.
- : The three Turtles go through the side door into the gallery.
Notice: "The Turtles took the gallery. The stairs down to the kitchen are in the east corner of the hall."
Status: "The Turtles took the gallery. The kitchen is down the stairs in the east corner of the hall. You are in %s."
Blocked ways (Donat, 1069): "Guards first. Then the kitchen." / "Guards first." / "The Turtles took the gallery. We take the kitchen; the stairs are in the corner." / "Not with Cena still in here."

### Kitchen (1092)
- : The kitchen is warm and smells of onions. A cook in a stained apron stands at the stoves, stirring a big pot. He doesn't look round.
- Cook: Kitchen's closed. If you're the new boys, the potatoes are in the sacks.
- Donat: (Quietly.) Since when do cooks wear boots like that?
[walking up to him] (1114) Cook: Soup? It's barley. It's always barley. Sit down, have a bowl, rest your feet. [choice: Take a bowl / Ask about the moustache]
- Take a bowl: : He fills a bowl and holds it out. Donat sniffs it and knocks it out of his hand. / Donat: That's not barley. That's sleeping draught. I've smelled it in every inn on Smokva. / Cook: (Sighs.) Nobody ever just eats the soup.
- Ask about the moustache: Opto: That's a colonel's moustache. And there's a medal ribbon under your apron. / Cook: (Looks down at it.) Ah. I always forget the ribbon.
Fight (2755):
- : The cook pulls the apron over his head and throws it on the stove. Under it is an olive colonel's jacket with silver epaulettes, and under that another apron, white with red dots.
- Pjeskers: Colonel Pjeskers, of the Sokoli. I cook for Julius, and I cook for his people. Today I cook you.
- : Kitchen hands come out of the pantry with knives and ladles.
- Pjeskers: And mind the floor. I know every loose tile in this kitchen. You don't.
- Opto: Watch for anything that glows or rattles before it goes off. And hit him when he's at the stove; he's cooking for them.
Status: "Colonel Pjeskers in the kitchen. Hit him at the stove; keep off traps that glow or rattle. You are in %s."
Barks (pjeskers_boss.gd): "My stew!", "Order up in a moment!", "Who's hungry?", "Now you're in my kitchen!", "Back to you!", "Nobody? Fine.", "Eat!", "You'll pay for that!"; help arrives (3559) "To me! In here!"
Loss (3280): : The frying pan rings off your head, and the kitchen spins. / Donat: Up! Hit him while he cooks, and keep off anything that glows.
Won/escape (3201):
- : Pjeskers kicks over the big pot. Hot grease runs across the floor between you and him.
- Pjeskers: Dinner is at eight, upstairs! Don't be late!
- : He tears the planks off the service stairs and runs up them. A moment later something heavy slides against the door at the top.
- : His kitchen hands run out after him, and the traps go quiet.
- Donat: He'll be up there when we get there. With a pan.
- Opto: Then we go round. Through the gallery, after the Turtles.
Notice: "Pjeskers ran up the service stairs. Go back up to the hall and through the gallery door."
Status: "Pjeskers ran upstairs. Follow the Turtles through the gallery door in the hall. You are in %s."

### Gallery (1135)
- : Halfway down the gallery a bust lies broken on the floor, and next to it Sandro and Fidger. Neither of them moves.
- : Pumpoo kneels between them.
- Pumpoo: Sandro. Fidger. We were three steps in, and then they were down.
- Pumpoo: Nobody saw him. Nobody. There were footprints, that's all.
- Opto: Cena. Julius's invisible one.
- Pumpoo: Then get ready. He's still in here. Watch the floor, not the air.
Fight (2784):
- : Something brushes past the busts. On the pale floor, footprints appear one after another, and nobody makes them.
- Cena: (Out of nowhere.) You can't see me.
- Pumpoo: Watch the floor! He hits once and runs. Back to back, and don't stand alone!
Notice (2638): "B: Pumpoo sprays ice the way you face. Cena leaves prints after he crosses it."
Status: "Cena in the gallery. Watch his footprints, and stay close to the others. B: Pumpoo sprays ice the way you face. You are in %s."
Pumpoo barks: "Ice coming!" / "There, on the floor!" / "Laid it!"; "Ice on the floor! Watch for his feet!" / "Snow down! Look for prints!" / "Wet floor, Cena!"; refusals "Pumpoo can't spray now." / "Pumpoo is refilling his tank." / "Pumpoo isn't ready to spray again yet."
Loss (3299): : You never see the blow. You are on the floor, and a line of footprints walks away from you. / Pumpoo: Up! Stand close to the others. He picks whoever is alone.
Won/escape (3212):
- : Cena flickers into view, one hand pressed to his side. Under the dotted mask he is breathing hard.
- Cena: You hit me. Nobody hits me.
- : He fades again. The footprints run to the far end of the gallery and out through the side door, and the door swings shut.
- Pumpoo: He'll be up there. With the others.
- Pumpoo: Sandro and Fidger stay here till it's done. Then we take them home.
- Donat: Then let's get it done.
Notice: "Cena got away. The ballroom is up the side stairs at the end of the gallery."
Status: "Pjeskers and Cena got away upstairs. The ballroom is up the side stairs at the end of the gallery. You are in %s."

### Ballroom meeting (1212)
- : At the top of the stairs the doors open onto a ballroom: green and cream diamonds on the floor, three chandeliers, and music stands with nobody at them.
- : Julius stands on the stage in front of his chair. Flasta, Pjeskers and Cena wait at the foot of the steps. A little apart, by the street windows, stands a man in a long black coat.
- Julius: You have come far. Further than anyone I sent after you.
- Julius: You could have been a valuable asset to me. A shame I have to kill you.
- Flasta: I heard you killed Nikola's brother Roko back on Iskra. He is pissed off now. I would not want to be in your place.
- : The man in the black coat takes off his shades. He looks at nobody but you.
- Pumpoo: Julius, give up. This is the end of your schemes.
- Julius: Did you really think you could replace me?
[Nikola charges and carries the MC through the wall]
(2416):
- : Dust hangs in the hole. Out in the street there is nobody, only bricks on the cobbles and the noise of a fight going away towards the market.
- Donat: He took him. Straight through the wall.
- Opto: Towards the market. We have to go after them.
- Julius: You have guests to see to first. Flasta, Pjeskers, Cena: they are yours.
- Pumpoo: Donat, Opto, with me. We finish this, then we go after the MC.
Notice: "You are in Opto's body; 4 and 2 switch between Opto and Donat."

### Ballroom fight (2763)
- Flasta: Finally. I was getting bored of standing still.
- Pjeskers: Supper is served. Mind the soup, it bites.
- : Cena fades from sight at the edge of the dance floor.
- Pumpoo: Ice on the floor for the invisible one. Donat, the big one with the sword is yours, and don't stand where she just hit!
- Opto: And the cook keeps feeding them. Knock his plates down.
Notice (2638): "B: Pumpoo sprays ice the way you face. Cena leaves prints after he crosses it."
Status: "Flasta, Pjeskers and Cena in the ballroom. Step back after Flasta's blow, the pink echo follows it. B: Pumpoo sprays ice the way you face. You are in %s."
Between tries: "Nikola carried the MC out through the wall. Flasta, Pjeskers and Cena are waiting. You are in %s."
Barks: Flasta "ENOUGH OF THESE WRAPS!", "NOW I'M AWAKE!"; Pjeskers as in the kitchen; Pumpoo as in the gallery.
Loss (3285): : Flasta's sword and its pink echo come down together, and the ballroom spins. / Pumpoo: Up! Both of you! Step away after she swings, and knock the cook's plates down.
Won (3223):
- : Flasta goes down on one knee, and her sword rings on the marble. Pjeskers's pan is on the floor beside him, and Cena lies where the ice gave him away.
- Flasta: Julius... said you'd be easy.
- : The ballroom is quiet. Through the hole in the wall comes the noise of the fight in the market.
- Pumpoo: That was for Sandro and Fidger.
- Donat: Now the MC. To the market.

### Nikola on the caps (1276)
Status (before the fight starts): "Nikola has the MC on the cap walk over the market."
- : High over the market, Nikola drops the MC on a mushroom cap. He lands on the rope bridge to the next one and takes off his coat. Under it are only bandaged fists.
- Nikola: Roko.
- : Nothing more. He waits.
Fight (2779):
- : He rises off the cap without a sound. His shadow stays on the ground.
- : (He can't be reached in the air. A red line is his swoop, a red ring is where he comes down. Hit him just after he lands.)
Status: "Nikola on the cap walk, you alone. He can't be reached in the air: get off the red line, step out of the red ring, and hit him when he lands."
Barks/notices: Nikola "..." (smash, nikola_boss.gd:393; the throw, ambar_world.gd:2365); notices "Nikola's landing tore a piece out of the cap." (1976), "Nikola smashed a cap. It falls into the market, bridges and all." (1968), "Thrown into the wall." (2143).
[Nikola throws the MC] (2389):
- : The caps spin away overhead. You go through a striped awning, then a stall of melons, and land on the cobbles of the market.
- : Everything hurts. A black coat drops down out of the sky and lands between the stalls, without a sound.
Status: "Nikola threw you off the caps into the market. Davor is coming."

### Market with Davor (1296)
- : Nikola walks towards you between the stalls. He is in no hurry.
- : An arrow hisses past his ear and thuds into a melon.
- Davor: Hey you, try to fight someone your size.
- : Nikola stops and turns his head. For the first time, he looks at somebody else.
- Davor: (Coming up beside you, another arrow on the string.) Took me a while. I had a door to keep. Can you stand?
Fight (2775): : (Davor's arrows reach Nikola in the air. A red line is his swoop, a red ring his dive; hit him yourself when he lands.)
Status: "Nikola in the market, against you and Davor. Davor's arrows reach him in the air; hit him yourself when he lands. You are in %s."
Barks/notices: Nikola "Hup." (lifting a stall or house, nikola_boss.gd:502); "Nikola threw a house." (2235); "Thrown into the wall."
Loss (3294): : Nikola's fist comes down, and the market goes dark for a moment. / Davor: Up! Keep away from where he lands, the whole ground shakes!

### Julius at Nikola's half (1344)
- : Nikola drops to one knee on the cobbles. He wipes his mouth with the back of a bandaged hand and looks at the blood.
- Davor: Not so quiet now, are you?
- : The air over the market goes thin and bright. Julius steps out of it, straightening his cuffs.
- Julius: Nikola. On your knees, in a vegetable market. I'll pretend I didn't see.
- : He lifts one heel and brings it down on the cobbles.
[gold trap]
- : The street gives way under you like water. You drop to your chest, and the ground sets around you, hard and gold.
- Julius: Stay. You'll want to watch this.
- Julius: Nikola, the archer.
Notice (1456): "You are Davor. Hold on as long as you can."
[Davor's last stand, player as Davor]
(1478):
- : Nikola's fist catches Davor under the ribs. He folds, and goes down on the cobbles. His bow skids away under a stall.
- : Julius walks over, careful of the melons, and looks down at him for a long moment.
- Julius: I know that face. Older, and in better armour than he could ever afford... Davor.
- Julius: You burned our depots in the Resistance years. Three ships, and a year of work. I had people looking for you for a long time. They said you were dead.
- Davor: (Spitting blood.) They were nearly right.
- Julius: Nearly. Let's finish their work.
- : He lays his hand flat on Davor's chest. For a moment Davor flickers and doubles, like a bad picture. Then he lies still.
- : Inside the gold, you scream.

### Break-out and air fight (1507)
- : The gold splits with a sound like a bell. You come up out of the street in a spray of shards, and you don't come down.
- : You hang in the air over the crater. You don't know how. You only know you are not going to stand on the ground while Nikola is still in the sky.
- Julius: (Brushing a gold chip off his sleeve.) You don't know how to give up, do you?
- Julius: Pity. You'd have been worth something to me. Nikola, take him up. Bring him back down in pieces.
- : Nikola gets to his feet, and rises to meet you.
Fight (2771): : (You fly where you steer, over walls and roofs. Your blows reach him in the air now.)
Status: "Nikola in the air, you flying. Your blows reach him up here: get off the red line, out of the red ring, and hit him."
After a reload: "Davor is dead. Nikola is in the air over the market. Fly after him."
At a quarter: Nikola "..." / notice "Nikola pulls back over the mushroom caps. Follow him." (1558)
Loss (3290): : Nikola knocks you out of the sky. You catch yourself a hand's width over the cobbles, and rise again.
Won (1573):
- : Your blow lands, and something in Nikola gives. He hangs still in the air for a moment, as if he had forgotten how.
- : Then he drops. [over a cap] He goes through the cap under him like a stone through a roof, and the street below takes him. / [otherwise] He hits the street hard, and does not get up.
Notice: "Nikola is beaten. Davor lies in the market. Go to him."
Status: "Nikola is down. Davor lies in the market. Go to him."

### The ending (1689)
- : You kneel by Davor. His eyes are open. You close them.
- : His quiver is half empty. Under the last ordinary arrows there is one wrapped in cloth: a pale shaft, a black head with a violet rim.
- : The Banishing arrow. He carried it the whole way and never said a word.
- : Behind you, the air over the market goes thin and bright again.
- Julius: So Nikola lost. He was always better at breaking things than at finishing them.
- : He lifts his heel and brings it down on the cobbles.
- : The glitch runs through the street to you. The ground goes soft, you drop to your chest, and it sets gold round you again.
- Julius: You could have been something. I don't say that to many people. Money, ships, a seat next to mine. Instead you came here.
- Julius: I know what you want. You want to save your little nation. You never will now. Nobody will even remember you tried.
- Julius: And I know what Davor carried. I've known about that arrow since before you were born.
(1737)
- Julius: Shoot me. Go on. It can't touch me. [choice: Shoot him / Push the arrow into the street]
- Shoot him: : Your arms will not come up out of the gold. You can't even reach the bow. / Julius: Your hands are shaking. [back to the choice]
- Push the arrow: : One hand is still free at the edge of the gold, with the arrow in it. You press it head first into the cobbles, the way his glitch went into them. / : The stone opens round it in blue and yellow, and takes it.
- Julius: What-
[Julius is erased] (1849)
- : There is nothing where he stood but a violet stain on the cobbles and the spent arrow.
- : The gold round you cracks and falls away. You climb out. The market is very quiet.
- : You can still feel the way the street carried the arrow, under the stones, where nobody was looking. You think you could do it again.
Notice: "Julius is gone. This is the end of the Ambar chapter; what comes next is not in the game yet."
Last status (641): "Julius is gone. The Ambar chapter is over; what comes next is not in the game yet."

## 2. Findings

1. **ERROR**: The characters and the narrator call the player "the MC". "MC" is the developers' word; it does not appear in any other planet's dialog, where the player is "you" and has no name.
   - ambar_world.gd:2421 Pumpoo: "We finish this, then we go after the MC." Suggest: "We finish this, then we go after him."
   - ambar_world.gd:3228 Donat: "Now the MC. To the market." Suggest: "Now him. To the market." or "Now we go and get him. To the market."
   - ambar_world.gd:1277 narration: "High over the market, Nikola drops the MC on a mushroom cap." Every other narration line here says "you". Suggest: "High over the market, Nikola drops you on a mushroom cap."
   - ambar_world.gd:632 status: "Nikola carried the MC out through the wall." Suggest: "Nikola carried you out through the wall. As Opto: Flasta, Pjeskers and Cena are waiting." or "Nikola carried your body off through the wall..."
   - ambar_world.gd:634 status: "Nikola has the MC on the cap walk over the market." Suggest: "Nikola has you on the cap walk over the market." (636 already says "threw you".)

2. **ERROR**: ambar_world.gd:2638, notice "B: Pumpoo sprays ice the way you face. Cena leaves prints after he crosses it." It is indented under `if info.has("turtles")`, not under `if id in ["cena", "ballroom"]`, so it also shows when the market fight, the farm fight and the entrance hall fight start. In the market the player hasn't heard of Cena yet, and order_ice() (3479) ignores B outside the Cena and ballroom fights, so the notice points to a key that does nothing. Fix: move the notify one level in, inside the `if id in ["cena", "ballroom"]` block.

3. **ERROR**: ambar_world.gd:3187, notice after the yard: "The city is won. The fight in the palace is not in the game yet." The palace is built (hall, kitchen, gallery, ballroom, Nikola, ending). Suggest: "The city is won. The palace door is open." (matching status 622).

4. **CONTINUITY**: ambar_world.gd:1481-1482, Julius: "I know that face. Older, and in better armour than he could ever afford... Davor." / "...They said you were dead." Julius has already met Davor twice: on Skamp, where Davor refused him to his face and Julius talked about the WANTED posters ("All three"; one reads "WANTED: Davor, the old soldier", smokva_world.gd:944), and at the Ambar landing (Davor: "We've decided. No."). Recognising him only now, and believing he was dead, doesn't fit someone who read his name off a poster. Suggest a line that accounts for it, e.g. "Davor. I saw the name on the posters and thought: a common name. It wasn't, was it?" Or have him say he knew all along and saved it for now.

5. **UNCLEAR**: ambar_world.gd:1482, "You burned our depots in the Resistance years." No other line in the game mentions a Resistance, so the player can't tell whose side it was or what "our" means. The memory note (paprika-nikola-street-fight.md) says Davor caused "the Resistance movement" trouble, which fits Davor as an Old Republic agent and Julius in the Resistance, but the game never says Julius was in it. Suggest naming it once: "You burned our depots when I was in the Resistance against the Old Republic."

6. **CONTINUITY**: Turtle barks shared with the Smokva test fight (snow_turtle.gd:135, 142-146) play in Ambar, where the Turtles fight on the party's side. Pumpoo shouting "Is that all the Lasta has?" and "Again! Faster!" now reads as mocking his allies, and when a hacker knocks a Turtle down it says "Ow. Fair. Good hit." / "Nice brushwork." which only makes sense in a friendly fight. In the ballroom and gallery, where Sandro and Fidger have just died, "Ow. Fair." is out of place. Suggest a second set of lines for when the Turtles are allies (e.g. a flag on the world), such as Pumpoo "Turtles, wider!", "Mind the ice!", "Lastans, with me!", and knocked-down lines like "Ow. Give me a second."

7. **CONTINUITY**: Kiwi barks from Skamp play at the Ambar farm (skamp_kiwi.gd:104-105): Snoot "This one's for Skamp!" and Burrow "Who raids at dusk?" Both belong to the Skamp raid. Suggest Ambar lines, or drop those two outside Skamp.

8. **CONTINUITY**: After Julius is erased, the idle talk lines are still the ones from before the fight. Veki (844): "I'll keep the engine warm. If it goes badly, run back here and we're gone." Donat (854): "Every hacker Julius ever paid is in this town today. Good. Saves us looking for them." Opto (868): "They're scared of him, not of us." Also, after the ballroom, Donat and Opto stay in the palace "with Pumpoo" (pair_in_palace, 3341-3342) until julius_erased, so after the ending they never come to the market to find the MC and Davor's body, and no one in the game reacts to Davor's death. Suggest: lines after julius_erased for Veki, Donat, Opto and Pumpoo, and a short scene where Donat, Opto and Pumpoo reach the market (Donat seeing Davor would be the scene the player expects).

9. **CONTINUITY**: ambar_world.gd:1059 and the status texts say Davor keeps the palace door with CarrotNose and Shelly. In the market scene (1301) Davor arrives alone, and CarrotNose and Shelly are never mentioned again; the status line before the market (636) is fine. Minor, but one line such as "(...) I left the door to CarrotNose and Shelly." would settle where they are.

10. **UNCLEAR**: ambar_world.gd:1740-1745. The "Shoot him" answer says "Your arms will not come up out of the gold. You can't even reach the bow.", then the other choice says "One hand is still free at the edge of the gold, with the arrow in it." Read in order, the second line seems to contradict the first. Suggest: "Your arms are held in the gold to the elbows. You can't lift the bow." and "Your fingers still reach the edge of the gold, with the arrow in them. You press it head first into the cobbles..."

11. **UNCLEAR**: ambar_world.gd:1706, Julius: "And I know what Davor carried. I've known about that arrow since before you were born." This hints that the arrow is a special, known object, but nothing in the game explains it, and nothing comes back to it. On Iskra, Banishing Arrows are common Admin weapons (iskra_investigation.gd:563). If it is meant to be special, add one line about it; if not, cut "since before you were born" and keep "And I know what Davor carried. It can't touch me."

12. **UNCLEAR**: ambar_world.gd:2420, Julius: "You have guests to see to first. Flasta, Pjeskers, Cena: they are yours." It comes right after Opto says "We have to go after them", so "You have guests to see to" reads as said to Opto, while it is meant for the Sokoli. Suggest: "(To the Sokoli.) Our guests are leaving early. Flasta, Pjeskers, Cena: they are yours."

13. **STYLE**: "Banishing arrow" (1692, comment headers) vs "Banishing Arrow" everywhere else in the game (item name in game_data.gd:96, Iskra and Bavarin dialog). Suggest "The Banishing Arrow." at 1692.

14. **CONTINUITY**: Nikola is level 16 with 30 damage in game_data.gd:312. The memory note (paprika-ambar-chapter.md, 2026-11-17) says "Nikola L17 1200 HP 36 dmg / 40 throw 6 armor", and paprika-julius-arc-beats.md says level 17. The health and armour match the note; the level and damage don't. This may be a later deliberate change, so check with the user. The shown label "Lv.16" is what the player sees.

15. **CONTINUITY**: The memory note says the Sokoli fight to the end in the ballroom, and the code does that. The ballroom win scene (3224) says Pjeskers's pan "is on the floor beside him" and Cena "lies where the ice gave him away", but then nobody says whether they are dead or only beaten, and Flasta speaks. If they die, one more narration line would help; if not, Pumpoo's "That was for Sandro and Fidger" reads as an answer to killings, which is fine either way. Low priority.

16. **CONTINUITY**: Flasta (1217) says the MC "killed Nikola's brother Roko back on Iskra". Iskra also has another Nikola, Nikola Struja, the Head of Technology (npc_encyclopedia.gd:92), whom the player has met. A player could think Flasta means him. Suggest a different name for one of them, or have Flasta point: "...killed Roko, his brother (nodding at the man in the black coat)".

17. **UNCLEAR**: ambar_world.gd:1218, "The man in the black coat takes off his shades." Nikola's approved concept (paprika-ambar-chapter.md) lists a black coat, falcon brooch and narrow arms, but no shades; check that nikola.png actually has them. In the same scene he is never named before Flasta speaks about him, so "Nikola's brother" lands before the player knows which one is Nikola. The next line, where he looks at the MC, settles it, so this is minor.

18. **UNCLEAR**: ambar_world.gd:1277, "...takes off his coat. Under it are only bandaged fists." "Under the coat are only fists" is hard to picture. Suggest: "...and takes off his coat. His fists are wrapped in bandages."

19. **STYLE**: ambar_world.gd:2757, "Under it is an olive colonel's jacket with silver epaulettes, and under that another apron, white with red dots." An apron under a jacket is hard to picture. If the joke is apron, then jacket, then another apron, say it clearly: "...and over the jacket, tied on again, another apron, white with red dots."

20. **CONTINUITY**: ambar_world.gd:1118, Donat: "I've smelled it in every inn on Smokva." Smokva has one bar in the game, Krešo's, and this line suggests Krešo drugs drinks. Suggest: "I've smelled it in every port inn from here to Bavarin."

21. **STYLE**: The header comment in ambar_world.gd:73-86 still says the market fight against Nikola is "not built yet" and that Julius at Nikola's half "is not built yet". Both are built. Not dialog, but it misleads anyone who reads the file. Update steps 12-14 and add steps for nikola_beaten and julius_erased.

22. **STYLE**: ambar_world.gd:605 has a trailing space after the return string (`"...and hit him." `). Harmless; remove.

Points that are fine and match the notes: the landing with Julius asking whether the Lastans will join him (Julius's people say the name first); Davor stays at the door with CarrotNose and Shelly; Cena kills Sandro and Fidger; Pjeskers starts as an ordinary cook; Flasta's Roko line and Pumpoo's "give up" line match the ballroom note; the ballroom fight starts in Opto's body; Davor's "Hey you, try to fight someone your size"; Julius pins the MC in gold, has Nikola beat Davor down and kills him himself (version A); the MC breaks out flying with "You don't know how to give up, do you?"; ending B with the arrow pushed into the street in blue and yellow, Julius erased from the feet up with a violet edge and nothing gold, and the MC sensing he could do it again (Glitching III).
