# After the flagship: outline

Built so far: sections 1-3 (PhoenixAftermath, scripts/world/phoenix_aftermath.gd,
tested by tests/phoenix_aftermath_smoke.gd). Not built: the way home and the
return to the Tower.

The author's design for the chapter after the boarding of Sevina's flagship
(FlagshipWorld, the bridge fight). Agreed in conversation on 2026-12-21; open
questions are marked.

## 1. Victory in Phoenix

- Sevina escaped in her pod; her crippled flagship is Breecia's (the bridge
  fight's end). The fleet comes home to Phoenix with it as a prize.
- The Lastans and the Breecians celebrate in Phoenix.
- **The worry** comes from **Olgra and Zuckrov together**: Zuckrov, who planned
  the battle, gives the cold numbers ("this buys us time: a year, two at best,
  and then the Republic's ships come back, a new Second Fleet"); Olgra, as
  President, says what it means.
- Bojko sets about patching the captured flagship at once.

## 2. Dvornik in the cells (optional talk)

Dvornik was beaten in the Brain fighting for Sevina, and she left him on the
floor (the second time, after Krpa). He is now Breecia's prisoner, and the
player can talk to him. What he can reveal:

- **The Admins are dwindling.** The Republic has only **about 50 Admins left**,
  and it **cannot make new ones**: Admins were appointed through the power of
  **the Block**, and the Block was destroyed. Every Admin lost (the eight in
  the Brain) is gone for good.
- **The First Istrator**, commander of **the First Fleet**, is probably **the
  strongest soldier in the world** (level 20). He wields a **Light Sword** that
  can cut a cruiser in two with one swing.
- **He has just conquered the Saint Confederation** and destroyed its army
  **without losing a single ship**.
  (The Saint Confederation is a different country from the Cauliflower
  Confederation, the MC's own council that sent Iva Most's diplomatic ship.)

## 3. The plan

- The Lastans and the Breecians agree: the only chance is to strike the
  Republic **before it rebuilds the Second Fleet**, and they cannot do it alone.
  They will **ally themselves with Engineeria**.
- The Breecians patch their ships (and the captured flagship) as fast as they
  can.
- The Lastans fly back to **Engineeria** on the Lasta to ask for its help
  (Engineeria is where the game began: Rudnik, the mining planet where the
  diplomatic ship came down and Davor joined the MC; Davor has since died).

## Engineeria (already in the game, the Iskra chapter)

Engineeria is ruled by the **Engineering Board**, which meets in **the Tower**
in Iskra, where the embassy's letters were delivered. Its leader is **Zvonimir
Dom, Head of Nation**, who coordinates the other Heads and leads the Board:
Nikola Struja (Technology, the City Computer's records), Vedrana Luk
(Architecture, wants to learn how Breece builds defended cities), Kresimir
Sidro (Navy),
Ljerka Popis (Demographics), Dubravka Riznic (Finance, trade with the
Confederation) and Branko Stit (Defense, who did not trust Davor). The
Republic keeps a War Fleet on Engineeria's border. Iskra is the natural place
for the Lastans to land.

**Engineeria has a strong navy** (the author, 2026-12-21). This contradicts
Sidro's line in the Board scene now says so (changed with the author's
approval): "Our fleet is the strongest this side of the Republic, and it exists
to keep the Republic off our planets, not to start its wars. I will not send it
away from Engineeria on a hope." The Board's refusal stands; the report is
what must win that fleet over.

## 3b. The way home, through Republic territory

The fastest way from Breecia to Engineeria runs through the Republic, and the
Lastans take it. The author's design (2026-12-21): they travel through space
and land on a few Republic planets when the Lasta needs repairs, and on the way
they are attacked by both **Sevina** (escaped from her flagship, now hunting
them) and **the Third Hacker Lord, BugBeard**, **Donat's last captain**. (The game
already has the Hacker Lords: "The Republic calls its three worst hackers Hacker
Lords. One of them, Julius, runs the Organisation", a Pomidor clerk's line in
scripts/actors/villager.gd.) Ideas, not yet decided: travelling disguised as smugglers (the
Board's Finance Head: what reaches the Republic and Breecia "goes through
independent smugglers"); Papus, the old Lenovijan capital the Second Fleet set
out from, its yards already rebuilding the fleet; Republic checkpoints and the
Police Fleet; refugees or a glimpse of the First Fleet from the Saint
Confederation; slipping past the War Fleet on Engineeria's border.

### The journey, as the author sees it (2026-12-21; not final)

The Lastans mean to reach Engineeria without stopping. Ideas so far, in order:
1. They set off straight through Republic space with Olgra's offer.
2. In the air, a new hacker group attacks them; beaten, they let slip that
   BugBeard is after the Lasta and Donat.
3. Damaged, they put down on a rock to repair, and are ambushed there by the
   **Krizmani** (below).
4. They land on a Republic planet looking for something they need, and
   BugBeard, on his way to them, burns the whole city.
(Proposed and not decided: a three-way battle with Sevina near the border; the
final fight with BugBeard at the journey's end; Glitching III as its reward.)

### The air attack: the Dust Coyotes (approved, 2026-12-21)

Beat 2 of the journey. The author wants a rugged crew that is not
pirate-themed (BugBeard's own crew will be the pirates) and chose a **Wild
West outlaw gang**: train robbers who ride down the Lasta like riders chasing a
train. Working name **the Dust Coyotes**: dusters, bandanas over the face,
spurs, one-man **skiffs** instead of one big ship.

**Why they come:** BugBeard has put the word out that whoever brings him Donat
gets a place on his ship. The Coyotes want that place.

**The ship battle, a robbery:** a pack of skiffs (the four named Coyotes and a
few plain riders) rides at the Lasta. A skiff is small, and one or two
broadsides sink it. A skiff that keeps alongside the Lasta for a few seconds
lets its rider jump aboard. **Every rider who gets aboard joins the deck fight**,
so the better the ship battle goes, the easier the deck. The four named
Coyotes always make it aboard in the end, as the Snow Turtles always hook.
Each named Coyote adds a power, with a warning first:
- **Sundown**, the leader: a long duster, a flat hat, two bolt wands (short
  sticks that fire light bolts; the game has no guns). His skiff circles and
  fans six quick bolts, then his wands have to recharge.
- **Lasso**: a loop shows round the Lasta, then tightens. If it catches her,
  she is **pulled towards the pack** (the IceVanillas' cuff only held her).
- **Dolly**, the dynamiter: rides ahead and drops dynamite on the Lasta's course,
  each bundle with a burning fuse.
- **Deadeye**, the sharpshooter, an archer with a longbow: hangs far back. A
  crosshair tracks the Lasta, then he looses one long, heavy arrow. Changing
  course late makes it miss.

**The deck fight** on the Lasta: MC, Donat and Opto against the four and
whoever else boarded. Sundown fans six bolts from his wands and is open while they recharge;
Lasso pulls a fighter to him; Dolly throws dynamite on a visible fuse; Deadeye
shoots arrows along a red sight line.

**After:** beaten, Sundown lets slip why they came: half the crews this side
of the Republic are out hunting Donat for BugBeard. The Lasta is damaged, which
leads to the rock and the Krizmani (beat 3).

**Built (2026-12-21):** CoyotesBattle (the skiff battle), DustCoyote (the four on
deck), CoyoteRaidWorld (maps/coyote_raid.tmj, the Lasta's top deck). After the plan, the
Lasta's door in Phoenix asks to set off (PhoenixAftermath.depart): the farewell,
"phoenix_journey_started" saved, and the raid opens; a Phoenix save with that flag
opens the raid until it is won (tools/godot/play_coyotes.tscn jumps straight there). After the fight Donat tells who
BugBeard is (the author's lines): the Third Hacker Lord, the worst of the hackers,
who raids and kills with no remorse; even the Republic has trouble stopping him: the
last Istrator sent to catch him was found with his head where his stomach should be.

Concept: tools/create_coyotes_concept.py (the four, a plain rider and their
skiffs, hover-bikes with steer horns on the nose).

Levels: riders about 11, the named Coyotes 12 to 13, Sundown 14.

### The Krizmani

The Republic's special unit of assassins (the author, 2026-12-21): soldiers who
**use Banishing weapons** (deadly to hackers: Donat and Opto, unless they are
glitching or under Opto's shield; the MC, a Brine, is safe), **wear Tvrdium
armour** (a quarter of every melee blow goes back to the striker) and **drink
invisibility potions**. They ambush the Lastans on the rock, **7 or 8 of them** (the author). Their
look is approved (tools/create_krizmani_concept.py): dulled Tvrdium armour, a
small dark hood with a mask and violet eye slits, a violet Banishing blade,
crossbow or throwing knives; under the potion only the eyes and weapons show.

**Their leader is Greblo** (the author, 2026-12-21): the only Republic soldier
who is not an Admin and still wears **Istrator armour** (the Elite Armor of the
game: what the MC took from Dvornik, what Bojko wore at Kalafat). The armour is
what makes him about **level 12**; an Admin in it would be level 15 or more. As
the game has it, Istrator armour holds against Banishing, so the leader of a unit
that kills with Banishing cannot be Banished himself, as the MC cannot.
- **Why he has it:** the armour was given to him for his many achievements in
  the army and for showing amazing prospects.
- **What he is like:** a proud soldier.
- **His look:** neutral colours, not the gold of the Istrators, so he can hide
  better (his Istrator armour dulled to match).
- **He drinks the invisibility potions too**, like his men. The game already
has the pieces: Cena's invisibility (scripts/actors/cena_boss.gd), Martin's
Tvrdium guards (republic_tvrdium_guard), and the Banishing knife and bolts
(FlagshipAdmin, Dvornik).

**Built (2026-12-21):** KrizmaniRockWorld (scripts/world/krizmani_rock_world.gd) on
maps/krizmani_rock.tmj (tools/build_krizmani_rock_world.py, in Rock 77's look): after the
raid the Coyotes' skiffs ride off and the Lasta puts down on a bare Republic rock. While Veki
patches her, the three sit round a fire by her pad and talk (Opto's drawing, Štipki's coat,
what each will do in Engineeria, Davor), and the Krizmani creep in from the boulders as a
faint shimmer, the narrator catching them three times. Then a Banishing bolt at Donat (he
glitches), Greblo steps out and names the order: the hackers banished, the Brine brought
home. The fight: Greblo and seven Krizmani (Krizman, scripts/actors/krizman.gd): under the
potion they show at a fifth of their opacity and Donat and Opto do not pick them until a
hit shows them; Banishing as FlagshipAdmin.try_banish has it; Tvrdium armour. Greblo
withdraws at a quarter of his health and his men go with him. After: the beacon on the rim
that gave them away, and Veki's cracked engine coil: Veki has a friend in Dijkhaven (part 4,
not built). Saves on the journey open the raid until it is won and the rock from then on.

**The memorial (2026-12-23):** north of the pad the Senate's Way, a cracked flagstone road,
climbs between statues to a plaza of columns round the Senate's Flame, a great stone brazier
(cold, stacked with fresh wood: the trap; the Lastans' camp is its benches). It is the Old
Republic's monument to the Senate's last stand at the Fall (year 75).

Lore it fixes: the New Republic cherishes the Old Republic and calls itself its heir. The
Senators are not traitors but contested: to some in the Republic the great leaders of a great
nation, while many now know of their crimes and their totalitarian rule. So the Republic keeps
the monument (the old star whole, the gold triangle under it, "HONOUR TO THE SENATE", its own
stone Krizmani as an honour guard), and others have answered it: ASK BREECIA HOW GREAT in red
on the stele, TYRANT under Kristof among dried flowers, Ivo pulled down with a rope and NEVER
AGAIN painted on his plinth, Mira's scroll hammered and a ribbon tied over the crack, the page
of Lada's book of the laws chiselled smooth. Opto: "I don't know whose son I am." Donat:
"Probably both. Most of them were."

In it: the stele, with the Old Republic's own words under the new ones ("who stood here so
that others could get away"); the Old Republic's stone star on the tall pedestal over the
flame; Senator Kristof (Opto's father, one Senator among the others, his shield raised) and
Senator Lada either side of it; Senator Mira; Senator Ivo, toppled; and the three stone
Krizmani. After the landing the party looks round; the brazier was laid for them ("We laid the
fire, and you sat down"). All three stone Krizmani are living Krizmani: at the fire one is gone
from his plinth, then another turns his head, and the two left step down at the ambush. Art:
tools/create_rock_monument_concept.py.

### Dijkhaven, the Republic city (map approved 2026-12-23)

The city of part 4: a cheerful, prosperous canal city of the New Republic on
**Nizina**, a flat green planet below its own sea. The approved map is
`art/concepts/dijkhaven_map.png` (tools/create_dijkhaven_map.py);
`dijkhaven_quay.png` is the mood picture. Four islands in a ring canal, ten bridges:

- **West:** the Lasta's landing, the West Gate checkpoint, Mill Lane.
- **Middle:** the market square under the town hall.
- **South-west:** the tavern, **De Natte Eend** (the Wet Duck).
- **East:** the engine works, where Veki's coil comes from, and the harbour.
- **North:** the chapel, the sea dyke and the sea locks.

It is bright on purpose (the author found a muted version depressing). It is not a
level yet.

**Why this city** (the author, 2026-12-24): Veki has a friend here who smuggles ship
parts to Engineeria for the **Green Squirrels**. Veki says so at the end of the rock
(WON_LINES in scripts/world/krizmani_rock_world.gd).

**The gameplay** (the author, 2026-12-24): back to the old city chapters. The squad comes
to a new city, explores it and does tasks for its people until they get the coil, while
dealing with a **Republican officer**, the **Krizmani**, **BugBeard's men** and, in the
end, **BugBeard** himself.

#### The chapter plan (approved 2026-12-24)

The author approved the plan below with these decisions:
- Captain Kroon, the mill, the harbour, the Wet Duck's duck and the night of the coil are in.
  The chapel job was not mentioned either way: still open.
- **BugBeard is not beaten here for now.** He survives this chapter.
- **Veki is she.**
- The city has a food market, a clothes shop (the Republic's navy and gold, and Dijkhaven's own
  tulip yellow) and a forge, as buildings like in the earlier towns.
- In the tavern the regulars argue about the Senators; townsfolk go about their daily work.
- The Republic's propaganda calls the Lastans terrorists who ruin every place they go and who
  beat even Julius, Martin and Dvornik; people hope they never come here, and some say the
  player is the new Hacker Lord.

**Built** (DijkhavenWorld, tools/build_dijkhaven_world.py): the whole city and the inside of the
tavern to walk in, Veki's flight there from the rock, the landing, Kroon's questions and the
cover story at the West Gate, the three shops, the townsfolk and their talk, the argument about
the Senators, BugBeard's men in the harbour and the tavern, and Joost (part 1). The five jobs
(part 2, DijkhavenJobs, tests/dijkhaven_jobs_smoke.gd): the locusts in Mill Lane's mill; the
sailors on the harbour deck, talked down, beaten at darts or fought; Mevrouw followed by clog
boat to the sea locks, where she quacks at a hidden Krizman; Griet and Sander at the chapel,
settled by Opto; and Kroon's smuggler, where the party gives Joost up (he gets out through the
tavern window and hides in the Lasta's hold, and still leaves with the squad), plants the
winding Joost gives them in the sailors' rowing boat, or takes Kroon up the town hall tower to
the Krizmani's lookout, where she reads their note about her. Any three jobs open the engine
works. Each job sets a flag that part 3 can read for the night: the miller's smoke pots, the
dockers' crane over the works wall, Mevrouw quacking where a Krizman is, Sander's knowledge of
the guards' rounds and the coal door, Kroon's pass (Joost or the planted winding) or Kroon's
police on the dyke all night (the tower). **Not built:** the night of the coil and BugBeard's
attack (parts 3 and 4).

**The people**
- **Joost**, Veki's friend: a round, cheerful cheese merchant on the market square whom
  nobody suspects. The Squirrels' parts leave the city inside his cheeses. He knows how the
  player treated the Squirrels in Iskra (K-17, Jana and Zel, Sena's office).
- **Captain Kroon**, the Republican officer: commands the Police Fleet post at the West
  Gate. Honest, sharp and proud of her city; she loves the Old Republic and hates the
  Krizmani, who give her orders and explain nothing. An opponent, not a villain.
- **Greblo's Krizmani**, two or three of them, unseen: a shimmer on a roof, a statue on the
  town hall that was not there yesterday. They watch for Donat.
- **BugBeard's men**: pirates passing as sailors in the harbour, asking after a deserter
  who glitches.

**1. Arrival.** The squad comes in as cheese buyers. Kroon questions them at the gate; the
answers the player gives are the cover story they must keep to. At De Natte Eend Joost says
the works has one coil that fits, locked in the engine works, and nobody gets in without
friends. So: make friends.

**2. The city's jobs**, in any order; three of the five open the works, and each makes the
night easier in its own way:
- *Mill Lane:* the miller's sails have jammed. The gears are packed with dead locusts, the
  first sign of BugBeard. Clear the mill of the live ones.
- *The harbour:* sailors are squeezing the dockers. Talk them down, win it at darts or
  fight: they are BugBeard's. The dockers then lend their crane.
- *The Wet Duck's duck:* the tavern's real duck has gone. Follow her round the canals by
  clog boat. She has been following a shimmer: she can smell a Krizman.
- *The chapel:* somebody lays flowers for the Senators and somebody else smashes them.
  Opto, a Senator's son, has to settle it. No fight.
- *Captain Kroon's job:* she wants the parts smuggler found, and that is Joost. Give him
  up, plant false proof, or give her the Krizmani hiding on her roofs instead.

**3. The night of the coil.** Donat tells at the tavern why he deserted. Then the works:
over the wall by the dockers' crane, through the gate on Kroon's pass, or sneaking past the
guards, by the jobs done. The Krizmani spring their trap at the coil.

**4. BugBeard.** The sky goes dark and it is not a cloud. His men come up out of the
harbour, the city burns, and Krizmani, police and squad stop fighting each other. He comes
for Donat in the market square. The way to save what is left is the sea locks: open them
and the sea puts out the fire and drowns the swarm. Kroon has the key, and it is her city
that will go under. The squad leaves over the last bridge with the coil and Joost.

Open: the chapel job; where the choices about Joost lead.

### The Third Hacker Lord: BugBeard

His name is **BugBeard** (the author's choice, 2026-12-24; before that BuboBrad, from
*buba*, bug, and *brada*, beard, which the file names still use): Blackbeard and his
locust swarm in one word.

The author's design (2026-12-21): a real pirate, **inspired by Blackbeard**
(Edward Teach: the huge black beard with lit slow-match fuses woven into it, so
he went into a fight in smoke like a devil; three braces of pistols across his
chest; ruling by terror and theatre; he once blockaded a harbour and held its
people to ransom). A hacker whose whole life is raiding, stealing, robbing,
killing and fighting; he fears no one, not even the Republic, and believes that
is the true way of hackers. He comes after the Lastans for the challenge, and
to find **Donat, who deserted him**.

**His power: he controls a swarm of locusts** (the author, 2026-12-21): a
plague that strips everything, fitting his plunder. Proposed, not yet decided:
the swarm pours out of his beard like the smoke of Blackbeard's legend (from
afar it looks like smoke; up close it moves); in a fight a stripping cloud
round him that wears down and hides him, a thrown stream of locusts that
follows its target, locusts eating armour (more damage taken for a while), and
hive kegs that burst into swarms; in ship battles the swarm boards first and
chews through hull and crew; in the story, the buzzing that tells the Lastans
he is close, and the swarm that finds Donat anywhere.

**Two powers, and only two** (the author, 2026-12-29): he talks with insects, and his glitch
enlarges objects, which is how his locusts get so big. His beard is made of locusts, and when he
sends them out he loses it. One enlarged grain of wheat ends his last battle.

**Donat's fight on the great silo of Touch, first part** (built 2026-12-29; scripts/world/
silo_roof.gd, scripts/actors/bugbeard_boss.gd, tests/touch_silo_smoke.tscn): Donat keeps him
talking while the MC and Opto empty the tunnels, then fights him until BugBeard is at three
quarters of his health or Donat falls. The story goes on either way.

**BugBeard's ship** (built 2026-12-29; scripts/world/ship_quay.gd, scripts/actors/locust_ship.gd,
scripts/actors/big_locust.gd, tests/touch_ship_smoke.tscn): an iron locust, and a machine (the
author, 2026-12-29). When the tunnels are empty BugBeard calls his deckhands aboard by radio, and
they start it. The MC and Opto fight it on the harbour quay: a Ground Trap on the red ring holds a
foot, the Hammer breaks its knee, three times. The locusts from its hatch are real ones that his
glitch enlarges: a jumper, a shellback and a spitter. The ship falls into the great silo, the
deckhands climb out unhurt, and its back is the way up to the roof.

**The last battle on the broken roof** (built 2026-12-29; scripts/world/last_battle.gd,
scripts/actors/bugbeard_last.gd, tests/touch_last_battle_smoke.tscn): the MC, Opto and Donat against
BugBeard, who starts with the health Donat left him. The MC's Ground Trap holds him so that
everybody can hit him.
- Down to half he plays, with the moves of the duel.
- Down to a fifth he is angry. The Locust Net (the author's idea): small locusts land in random
  places and the lines between them glitch the floor; beating a locust puts out its lines, and he
  can travel along them. The Plague: the whole swarm on the roof, and only Opto's shield is safe.
  Locusts that chew armor. A nail, a coin or a mug that lands as big as a cart. A cutlass that gets
  longer with each stroke. Big locusts from the ship climb over the wall.
- Then the beard is gone for good, and he has only the cutlass.

**His end** (the grain of wheat approved by the author, 2026-12-29): he finds one grain of wheat that
was stuck in his beard and enlarges it to the size of a house. It breaks up through the roof, and his
locusts fly to it and stop listening to him. Alone with Donat he offers him his old place once more.
Donat says no with Davor's Cut, and BugBeard dies. The people come back from the barges, and the town
has bread for years. Žeravica is in the baker's cellar, improving the oven; Hank is on the smith's
bell until there is a garrison to take him; a duck has sat down on Raja, and he won't move. The
sergeant says that a Republic ship is two days away. Flag: touch_bugbeard_beaten.

**He is also a Glitching Master** (the author, 2026-12-21). In the game Donat
teaches the MC Glitching on the Lasta; proposed, not yet decided: this pirate
is where Donat learned it, in his years on the crew, so the master hunts the
pupil who deserted him with everything he was taught, and meets the pupil's own
pupil. Ideas: his glitching outdoes Donat's (moves the Lastans have not learned
yet); the MC learns a new level (Glitching III) from facing him, or from Donat
finally teaching what he held back; he glitches in and out of his locust cloud.

**His look** (concept approved 2026-12-21, tools/create_bubobrad_concept.py,
26 x 38): a bulky pirate captain in a huge battered tricorn, eyepatch, a
shouting mouth with a gold tooth, a black beard in three braids with gold
rings, a cutlass, a giant locust on his shoulder in place of a parrot. Sprite A
is his usual look; sprite B, with locusts pouring off him like smoke and his
green glitch, is what he looks like while he makes a move.

**He has a very large Glitch meter** (the author): far more than Donat's or the
MC's, so he can evade, dash and combo again and again where they must wait for
their meters (GameData.GLITCH["meter_max"] is the usual size).

### BugBeard's crew and the headhunter

The author's design (2026-12-24): BugBeard's own team is **completely loco**:
three strong hackers with him, two at level 15 and one at level 16. Decided so far:
- **An American smoker** who complains about nonsense: about "those damn
  hackers" while he is one himself, or about America being the greatest country
  in the world when it no longer exists.
- **A man who thinks he is a reincarnated tiger**: hates water, wants to eat ducks.
- **A pyromaniac woman.**
- **Mašnica**, the girl who wraps everyone up as presents, is **not** in the
  team: she is a **headhunter** working on her own.

Proposed, not yet decided (names, levels, powers): Hank (16, right hand; smoke
rings, smoke screen, fireworks), Raja (15; tiger claws, pounce, roar, panics
beside water, wants Mevrouw), Žeravica (15, the pyromaniac), and Mašnica after
BugBeard's bounty on Donat, meaning to deliver him gift-wrapped.

**Mašnica** (the author, 2026-12-25): about **level 15**; she comes **before
BugBeard**, probably in the next step (Dijkhaven), either catching the whole team
or one of them off guard, or as an NPC the player can set off at any time.
Beaten, she is left **unconscious** and does not come back (perhaps only in some
special edition).

**Look approved** (the author, 2026-12-25): tools/create_bugbeard_crew_concept.py,
art/concepts/bugbeard_crew_concept.png (Hank, Raja, Žeravica, Mašnica, and Donat
gift-wrapped), sprites in art/concepts/bugbeard_crew/.

**How she comes in** (the author, 2026-12-25): she keeps a **gift-wrapping shop**
in Dijkhaven, which is only foreshadowing; there is no fight there. **The fight is
on the night of the coil:** she catches Donat off guard, and the MC and Opto find
a Donat-shaped present in an alley with Mašnica beside it.

**Built (2026-12-25):** the shop, a canal house tied up like a present with a GIFTS
sign, on the north side of the market square next to the clothes shop
(create_dijkhaven_map.gift_shop). Mašnica stands at its door (DijkhavenWorld FOLK
"masnica": the free paper, Donat's birthday, the cow, measuring Donat, "however much it
wriggles"), and its window (LOOKS "gifts") shows a box as big as a wardrobe with air
holes and a card starting "To Captain B...". No fight there.

### Mašnica's game

Built 2026-12-25 on the author's idea (a battle of wits with presents), for the author to play
blind: how it is solved is only in scripts/world/masnica_game.gd. It starts the night of the
coil: "Wait for the night" at the middle table of De Natte Eend, once the engine works are open
and the warning about the four foreigners is heard. Afterwards the party has a card, "To Captain
BugBeard. One Donat.", and Donat puts off explaining it. The coil and BugBeard's attack come
next. Tests: tests/masnica_smoke.tscn, tests/masnica_puzzles_smoke.gd. How hard the last part is
has not been measured in real runs.

### Sevina and BugBeard

The author's design (2026-12-24): **Sevina tells BugBeard where she thinks the
Lastans will be**, hoping he gets rid of them for her. Sevina and BugBeard each
have plans against the other.

Proposed, not yet decided:
- **How Sevina knows:** the Krizmani's reports. The men in grey coats who ask
  about four foreigners in Dijkhaven (DijkhavenJobs.JOOST_WARNING, KROON_WARNING)
  write it down, and the report reaches her.
- **Her plan against him:** if BugBeard burns a Republic city to get at Donat,
  the Republic has its reason to hunt him with everything it has, and whoever
  is left standing after he meets the Lastans is weaker for her. This could
  lead to the proposed three-way battle near the border.
- **His plan against her:** he takes the tip and knows where it came from. He
  means to use her information, then go for Sevina herself (what is left of
  the Second Fleet, or Sevina in person).
- **How the Lastans find out:** a captured pirate in part 4, or BugBeard
  himself in the market square ("Your Admin friend sends her regards").

### HeeMob

The author's design (2026-12-28), approved and built the same day. **HeeMob** is a headhunter
and an inventor, inspired by Michael Jackson; a woman, in a black sequin jacket and hat. She
meets the Lastans in the stolen escort, on the way from Dijkhaven to Engineeria:

1. **The rescue.** She calls for help from a wreck. She really is in it. The Lastans take her
   aboard, she mends the left engine and asks a lot of questions; Donat doesn't trust her.
2. **The theft.** Veki has had **Olgra's letter** for the Engineering Board the whole time, in
   the lining of her jacket. The lights go out, a song starts, and HeeMob jumps through the
   cockpit window with the letter. Her own ship catches her. The letter is **bait**: she is
   after the Lastans.
3. **The ship battle.** She wants them on her stage, not sunk, so her guns slow the escort down.
   A spotlight runs ahead of it, stops and turns red, and shells fall there. At about a third of
   her hull her engine coughs and the escort's hook (R) holds.
4. **The stage.** The **MC and Donat** go aboard. **Opto stays on the escort with Veki** (if he
   is with them at all). The stage is a giant record whose slices light up yellow, then red; red
   shocks everybody, HeeMob too. Her moves: the Glide, the Lean, the magnet Glove, the Spin and
   the Hat.
5. **The end.** Her ship is dead for real, and she stays on it, with air and food, calling for
   help that nobody believes. Her radio brings the news that BugBeard is ahead, asking for the
   Lastans. The letter goes back to Veki.

The Spin and the Hat, her lines and the BugBeard news on the radio are proposals that were built
without the author having seen them first.

Code: scripts/world/heemob_chapter.gd, heemob_stage.gd, scripts/actors/heemob_boss.gd,
scripts/ship_battle/heemob_battle.gd. Tests: tests/heemob_smoke.tscn (the whole chapter),
tests/heemob_balance.tscn (whole fights played by bots). In real runs on 2026-12-28 a bot that
dodges won 28 of 30 fights on the stage and 20 of 20 ship battles; a bot that never dodges won
0 of 30 and 2 of 20.

## 4. Back to the Tower: the mission's report

The Lastans are not asking strangers for help: they are coming back to report
on the mission the Board itself gave them (scripts/world/iskra_investigation.gd,
the Board's decision). There the Board refused military help (Defense: "a
reason to guard our own doors, not to join a war"; Navy: "our ships carry
freight and passengers"; Finance: a war "would empty the treasury in a
season"), and on Davor's word ("It does not stop at a border because a board
voted to stay out") Zvonimir Dom authorized "a visit to Breece, to learn how
they fight and whether they would talk of an alliance". Iva Most paid for the
journey.

The report answers each objection:
- How Breecia fights: it has just beaten the Second Fleet and taken its flagship.
- Whether they would talk of an alliance: Olgra offers one.
- **The Cauliflower Confederation joins too**, with its small fleet (the author,
  2026-12-21): Iva Most's Council, whose embassy the MC captained. The alliance
  is Breecia, Engineeria and the Cauliflower Confederation.
- The Republic's weakness and its threat, from Dvornik: about fifty Admins
  left and no way to make more since the Block was destroyed, so there is a
  window to strike; and the First Istrator with his Light Sword, so waiting is
  worse.
- Davor: the MC must tell the Board he died on Ambar. Branko Stit, who did not
  trust him, hears that Davor was right.

## Open questions

- Which Republic planets the Lastans land on for repairs (and how they stay
  hidden there).
- Sevina's attack: in what ship, and with whom (what is left of the Second
  Fleet, the escaped Admins)?
- What becomes of BugBeard's crew after Touch;
  exactly why Donat deserted him (proposed: Donat sailed
  with him as a young hacker and deserted when a raid went too far, then hid in
  Krešo's bar on Smokva, which is why he wanted no part of anyone's fight).
- Who is the second Hacker Lord, if Julius is one and this is the third?
- Does Dvornik reveal more on later visits (one mystery per visit)?
- The Board says "Breece" and the later chapters "Breecia": which is right?
