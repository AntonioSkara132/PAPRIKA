class_name TouchWorld
extends GameWorld

## Touch, a grain planet of the New Republic that BugBeard besieges, asking for the Lastans; the
## birth planet of both Davor and Donat (docs/story/after_the_flagship.md, "Touch"). Map and art:
## tools/build_touch_world.py; areas "touch" (outdoors), "hall" and "gallery" (the fencing
## school), "inn", "donat_home", "davor_home", "tunnels" (the grain tunnels), "roof" (of the
## great silo), "quay" (the harbour, with BugBeard's ship awake) and "top" (the roof after the
## ship has run into it).
##
## 1. The stolen escort lands south-west of the wheat (LAND_LINES), LANDED_FLAG. Veki stays there.
## 2. The wheat, taller than people: lanes and clearings, and locusts in one (WHEAT_FLAG).
## 3. The west gate: the soldiers see the Lastans and run, and the locusts come down on them; the
##    party fights the swarm (GATE_FLAG). The sergeant comes back afterwards.
## 4. The square: fireworks over the school, a boy from the duck pond, green smoke over the farm.
##    BugBeard has split them on purpose, and they split up (SPLIT_FLAG). From here each of them
##    fights alone (PartyFight with `solo`); the others are away (set_away):
## 5. Donat walks from the square to the fencing school. The wounded Fencing Master lies in the
##    hall (HALL_SEEN_FLAG), and Hank shoots fireworks from the gallery. Donat goes up the stairs;
##    Hank sidesteps his blows (HankBoss), and a rocket knocks him through the gallery rail into
##    the hall (HANK_ROUND_FLAG). The Master saw him fight and is the only one in the game who
##    recognizes Davor's way of fighting; he sends him to Davor's book under the table
##    (BOOK_FLAG), which teaches Donat Davor's Cut (DonatFighter.davor_cut). Hank comes down the
##    stairs after him, and Donat beats him in the hall (SCHOOL_FLAG); the smith and the carter
##    carry the Master to the tunnels (MASTER_FLAG).
## 6. The MC alone against Raja at the duck pond (RAJA_FLAG), RajaTiger in its Touch mode.
## 7. Opto alone against Žeravica at the burning farm (ZERAVICA_FLAG), ZeravicaBoss.
## 8. The MC and Opto meet again at the well (WELL_LINES, REGROUP_FLAG). Donat is not back, and from
##    here on he is away (donat_away). The smith asks them to take the last townspeople to the
##    barges through the grain tunnels: GrainTunnels, area "tunnels", with its own flags. It ends
##    with Žeravica's fire and the last barge (GrainTunnels.OUT_FLAG), and the MC and Opto come up
##    on the quay. Between the groups Donat is on the roof of the great silo with BugBeard
##    (SiloRoof): first he keeps him talking, then they fight.
## 9. The quay: BugBeard has the ship started by radio, and the MC and Opto break its knees until it
##    falls into the silo (ShipQuay, area "quay").
## 10. The last battle: all three of them against BugBeard on the broken roof, up to his end and the
##    evening in the square (LastBattle, area "top"). After LastBattle.DONE_FLAG the party walks
##    about the town, and the people have other things to say (LastBattle.AFTER_TALKS).
## The duels and the tunnels assume Opto is with the party. Without him
## (CruiserBrig.OPTO_JOINED_FLAG) his duel is skipped, all of them meet at the well
## (REGROUP_LINES), and the story stops there for now.
## The story runs from the flags (_continue), so a save opens where it was left.
## Saves belong to Phoenix, as Dijkhaven's do; the place is GameState.touch_position.

signal oliver_requested

const OLIVER_FLAG := "oliver_flight"
const MAP := "res://maps/touch.tmj"
const PEOPLE := "res://assets/art/touch/people/%s.png"
const PROPS := "res://assets/art/touch/props/%s.png"
const SOLDIER := "res://assets/art/artichoke/objects/republic_soldier%s.png"
const PIRATE := "res://assets/art/dijkhaven/people/%s.png"
const FLAG_PREFIX := PhoenixWorld.FLAG_PREFIX
const JOURNEY_FLAG := "touch_journey"
const LANDED_FLAG := "touch_landed"
const WHEAT_FLAG := "touch_wheat"
const GATE_FLAG := "touch_gate"
const SCHOOL_FLAG := "touch_school"
const MASTER_FLAG := "touch_master"
const BOOK_FLAG := "touch_book"
## Where the locusts in the wheat start, from the clearing's middle.
const WHEAT_SWARM: Array[Vector2] = [Vector2(-150, -40), Vector2(-128, -70), Vector2(150, -30), Vector2(170, 10),
	Vector2(20, -140), Vector2(-20, 130), Vector2(110, 120)]
## Where the locusts at the gate start, from the gate.
const GATE_SWARM: Array[Vector2] = [Vector2(60, -20), Vector2(70, 24), Vector2(120, -50), Vector2(140, 0),
	Vector2(130, 50), Vector2(190, -30), Vector2(200, 30), Vector2(240, -10), Vector2(250, 40)]
const SPLIT_FLAG := "touch_split"
const HALL_SEEN_FLAG := "touch_hall_seen"
const HANK_ROUND_FLAG := "touch_hank_round"
const RAJA_FLAG := "touch_raja"
const ZERAVICA_FLAG := "touch_zeravica"
const REGROUP_FLAG := "touch_regroup"
const CREW := "res://assets/art/bugbeard/%s.png"
## Hank has had his fun when he has sidestepped this many of Donat's blows.
const HANK_DODGES := 6
## The map is this many times as large as the concept, whose coordinates CLOSED uses.
const K := 1.4

const LAND_LINES := [
	["", "The escort drops out of the cloud over yellow. Fields, hedges, more fields. The wheat stands higher than the ramp."],
	["Veki", "Touch. Half the Republic eats from here. Look at the east side, though."],
	["", "In the east the yellow stops. The ground there is grey, and over the harbour hangs something like smoke that keeps changing its mind."],
	["Donat", "That's not smoke."],
	["You", "Locusts."],
	["Donat", "(He takes a long time over his belt.) I was born here. There's a house by the brook, on the south side. I haven't seen it since I was fifteen."],
]
const LAND_OPTO := [
	["Opto", "You're from a planet called Touch, and you never said?"],
	["Donat", "Davor was from here too. Other end of town. The only thing we ever agreed on was the bread."],
]
const LAND_NO_OPTO := [
	["Veki", "You never said."],
	["Donat", "Davor was from here too. Other end of town. The only thing we ever agreed on was the bread."],
]
const LAND_END := [
	["Veki", "I'll keep her warm. If that cloud comes this way, I'm lifting, and you'd better be holding on to something."],
	["Donat", "The west gate's on the other side of the wheat. Stay in the lanes. You can lose a cow in there. We did, once."],
]
const WHEAT_LINES := [
	["", "The wheat stops rustling. All of it, at once."],
	["Donat", "Down. No. Swords. Swords!"],
]
const WHEAT_WON := [
	["Donat", "Those were just the hungry ones, sent out to look. He'll know somebody's here now."],
	["You", "Does he know it's you?"],
	["Donat", "He's asking for me by name. He knows."],
]
const GATE_LINES := [
	["", "Two carts lie across the road. Behind them stand five people in navy and gold, in uniforms they have clearly slept in."],
	["Sergeant", "Halt! Hands where I... (She looks at Donat. She looks at the poster on the cart. She looks at Donat.)"],
	["Soldier", "That's them. The terrorists. The ones he's asking for."],
	["Sergeant", "Three hundred of us went down to the harbour yesterday. There are five of us left. Nobody pays me to... Run! Back to the square! Run!"],
	["", "They run. Over the carts, up the road, swords and all. Halfway to the square the sky over them goes dark and starts to hum."],
	["Donat", "They've brought it down on themselves. Come on! Not on them, on the swarm!"],
]
const GATE_WON := [
	["", "The swarm lifts and rolls back east, over the grey fields, to the harbour. On the road lie three helmets and a lot of grain."],
	["Sergeant", "(She comes out from under a cart, on her elbows.) You... stayed. You're terrorists, and you stayed."],
	["You", "Where are the others?"],
	["Sergeant", "Still running, if they've got any sense. I'd be with them, but my knee's gone."],
	["Sergeant", "He came up out of the harbour yesterday morning and took it in an hour. The quay, the silos, the lot. Now he sits on the big silo and sends that thing out to eat the town a street at a time. And he shouts a name."],
	["Donat", "(Very quietly.) Mine."],
]
const GATE_LOST := [["Donat", "Up. Up, Captain. They're only bugs. Very, very many bugs."]]
const WHEAT_LOST := [["Donat", "(He pulls you up by the collar.) Not here. Not to the small ones. Again."]]
const SPLIT_LINES := [
	["", "The square is empty. Doors are barred, shutters are down, and someone has drawn a chalk circle round the well and written INSIDE across it."],
	["", "Then three things happen, one after the other."],
	["", "Over the north road, over the fencing school, fireworks go up. Red, gold, blue. In broad daylight."],
	["Boy", "(He comes running from the south, out of breath.) There's a tiger at the duck pond! A tiger in trousers! The little ones are hiding in the reeds and he's walking round and round!"],
	["", "And in the south-east, over the farm by the bridge, the smoke turns green."],
	["Opto", "Three at once. That's not an accident."],
	["Donat", "No. That's him. He splits you up first. He did it to the fleet at Gorica, he did it to a whole town once. You run to one fire and the other two go up."],
	["You", "Then we don't run to one. We run to all three."],
	["Donat", "(He looks at the fireworks for a long time.) The school's mine. I used to stand under its windows when I was small and watch them train. They never let me in."],
	["You", "The pond, then. If it's Raja, I owe him from the cruiser."],
	["Opto", "Which leaves me the green smoke. Of course it does."],
	["Donat", "Don't be heroes. Be quick. Back here, at the well, after."],
]
const HALL_LINES := [
	["", "Wheat has poured in through the windows and lies in the hall in heaps. Fencers lie among the dummies, in their white shirts. Burnt paper floats down from above."],
	["", "On the floor by the short table sits a man with two sabres across his knees, and a hole in his side."],
	["Fencing Master", "(Without looking up. His breath rattles.) ...Not finished. He's... not finished."],
	["", "A rocket comes down through the opening in the gallery floor, bounces off a dummy and bursts in a heap of wheat. Somebody upstairs laughs."],
	["Hank", "(From above.) Master! I'm bored! Get up and teach me something!"],
	["Donat", "Who's that?"],
	["Fencing Master", "Clown. Rockets. He got... the others."],
	["Donat", "Not any more. Stay down."],
	["", "The Fencing Master looks at him for the first time, and nearly smiles."],
]
const GALLERY_LINES := [
	["", "The gallery smells of powder. Rockets stand in rows along the rail, in buckets, in boots."],
	["Hank", "Oh, he's come upstairs! Look at you. Donat! THE Donat! The captain's going to be so pleased with me."],
	["Hank", "Come on then. Show me the famous sword. I've got all day. Well. Until the captain wants me."],
]
const HANK_ROUND := [
	["Hank", "Ole! Ole! Missed again! You start every swing with your whole body, Donat. I can see it coming from Breecia!"],
	["", "A rocket catches Donat full in the chest. He goes back against the rail, the rail goes, and Donat goes with it."],
	["", "He lands in the wheat, on the hall floor, next to the Fencing Master."],
]
## The one time in the game that somebody recognizes how a Lastan fights: he watched Donat's
## blows from the floor of the hall, through the opening.
const MASTER_LINES := [
	["Fencing Master", "(A whisper.) That cut. I've seen one man do that. I taught here twenty years... never could."],
	["Donat", "He's dead."],
	["", "The Fencing Master closes his eyes for a moment, the way people do for somebody they have been angry at for a long time."],
	["Fencing Master", "...Under the table. Never... any use to me."],
	["", "His hand points, and drops."],
]
const MASTER_AGAIN := [["", "The Fencing Master's eyes go to the table, and close again."]]
const BOOK_LINES := [
	["", "One leg of the table is short. A small red book has been pushed under it, and the table has stood straight on it for years. Donat pulls it out, and the table falls on its knee."],
	["", "THE SWORD. Under that there was a name. Somebody has scratched it out, with some feeling."],
	["", "\"If he can see you getting ready, you are not ready.\""],
	["", "\"Do not shout. He knows you are there.\""],
	["", "\"Most fights are won by the man who had breakfast.\""],
	["", "In the margin of the last page, in pencil: \"The kid drops his left shoulder. Tell him. Again.\" And under it one letter: D."],
	["Donat", "(For a while he says nothing.) ...I never did fix that shoulder."],
	["", "He reads the first page once more. Then he puts his hand on his sword, and it is already out."],
	["", "Donat has learned Davor's Cut. While you play Donat, press K: one stroke straight ahead, with no warning, through everyone in front of him. Hank can't sidestep it. Then it needs a few seconds before the next one."],
]
const BOOK_AGAIN := [
	["", "\"If he can see you getting ready, you are not ready.\" \"Do not shout. He knows you are there.\" \"Most fights are won by the man who had breakfast.\""],
	["", "\"The kid drops his left shoulder. Tell him. Again. D.\""],
]
const HANK_AGAIN := [
	["", "Somebody comes down the stairs, slowly, one step at a time, whistling. A rocket under each arm."],
	["Hank", "Donaaat! You didn't come back up. I got bored. I don't like being bored."],
	["Hank", "Oh, look at you, reading. Same again? I'll stand still this time, I promise. I won't."],
]
const HANK_WON := [
	["", "Hank sits down among his own rockets and looks at the cut in his sleeve, then at Donat, as if somebody has cheated at cards."],
	["Hank", "I didn't see that. I see everything. I didn't see that."],
	["", "He tips over into a bucket of rockets and stays there."],
]
const HANK_LOST := [["Fencing Master", "(From the floor, barely.) ...Up."]]
const MASTER_CARRIED := [
	["", "The smith and the carter come in from the yard, look at the hall, and take off their caps."],
	["Smith", "We saw the rockets stop. Master. Come on. It's dry down there, and there's soup."],
	["", "They lift him. He makes no sound, but his hand stays closed round the sabres."],
	["Fencing Master", "(To Donat, as they carry him past.) ...The window. One winter. I should have... let you in."],
	["Donat", "Someone else did."],
	["Smith", "And him upstairs, the clown? We'll tie him to the bell. He can watch the rest from there."],
]
const RAJA_LINES := [
	["", "The duck pond lies quiet, flat as a plate. The ducks stand in the middle of it, all together, very still."],
	["", "On the bank a tiger in trousers is walking round and round, and every time he comes near the water he steps back."],
	["Raja", "(Without stopping.) The little ones went into the reeds. Into the WATER. Who does that?"],
	["Raja", "...You. From the cruiser. With the sprinklers. You did the sprinklers."],
	["You", "Žeravica did the sprinklers."],
	["Raja", "You were THERE. Rrrr. The captain said bring him the Lastans in pieces. He didn't say which pieces."],
]
const RAJA_WON := [
	["", "Raja goes down on the bank, one paw in the water. He pulls it out at once, even now, and lies there with it held up, dripping."],
	["", "Out of the reeds, one after another, come six children and eleven ducks."],
	["Boy", "Is he dead?"],
	["You", "He's asleep. Don't splash him."],
]
const RAJA_LOST := [["", "You get up out of the mud. On the far bank Raja is walking round again, looking at the reeds."]]
const ZERAVICA_LINES := [
	["", "The farm is burning, and it burns wrong. The flames are green, and some of them stand still in the air, and some of them jump from one roof to the next without crossing the yard."],
	["", "In the middle of the yard a girl with a torch in each hand is dancing."],
	["Žeravica", "Ooh. A big one. Are you a soldier? Soldiers burn so nicely, they're all buttons."],
	["Opto", "I'm the one who puts it out."],
	["Žeravica", "(She laughs.) Nobody puts it out. That's the whole point of it."],
]
const ZERAVICA_FIRE_GIRL := [
	["", "Žeravica stops dancing. All the fire in the yard runs to her, along the ground, like water down a drain."],
	["Žeravica", "Hot. Hot. HOT."],
	["", "Her hair goes up in green flame, and the air round her starts to shake."],
]
const ZERAVICA_WON := [
	["", "The green goes out of the fire all at once. The flames in the yard are ordinary flames again, and Opto beats them out one by one."],
	["", "Žeravica lies in the mud of the yard, steaming. Her torches have gone out. She is looking at them as if she has lost a pet."],
	["Opto", "Told you. I put it out."],
]
const ZERAVICA_LOST := [["Opto", "(He gets up, smoking a little.) All right. All right. Again."]]
const WELL_LINES := [
	["", "The well. The chalk circle. You come up from the pond with mud to the knee. Opto comes up from the bridge, black with soot. Nobody comes down the school road."],
	["Opto", "Raja?"],
	["You", "Asleep by the ducks. Žeravica?"],
	["Opto", "Sitting in a puddle. She's not happy. I put out every torch she had. I think."],
	["You", "Where's Donat?"],
	["", "The fireworks over the school have stopped. The bell up there swings once, slowly, as if something heavy is tied to it."],
	["Opto", "He won. So why isn't he here?"],
	["", "From the east, from the top of the great silo, comes a long slow sound, like someone clapping, alone, in a big empty hall."],
	["Smith", "(From the well, out of the dark.) Psst. Lastans. Down here."],
	["Smith", "He helped us with the Master, and then he went. He didn't say where. I've got three barges, the last thirteen people of this town, and one tunnel to get them through, and the bugs have found it."],
	["Smith", "You two hit things for a living. Please."],
	["You", "Donat knows where the well is. He'll find us."],
	["Opto", "(He looks at the silo a moment longer.) After you, Captain."],
]
const QUAY_LINES := [
	["", "The steps come up between two silos, behind a stack of crates. The air hums so low that you feel it in your teeth."],
	["Opto", "They're out. All of them. I counted the cat."],
	["You", "Then it's only us left. And him."],
	["", "High over the quay, on the roof of the great silo, somebody very small is standing in front of somebody very large."],
	["Opto", "...That's Donat."],
]
const REGROUP_LINES := [
	["", "The well. The chalk circle. One after another they come back: Donat with a red book in his belt, you with mud to the knee, Opto black with soot."],
	["Opto", "Is everybody... all of everybody?"],
	["Donat", "Hank's on the bell rope. The Master's in the tunnels."],
	["You", "Raja's asleep by the ducks."],
	["Opto", "Žeravica's sitting in a puddle. She's not happy."],
	["", "From the east, from the top of the great silo, comes a long slow sound, like someone clapping, alone, in a big empty hall."],
	["Donat", "(He doesn't turn round.) He was watching. He always watches."],
	["Smith", "(From the well, out of the dark.) Psst. Lastans. The tunnels. We're nearly through to the harbour. Give us a little time."],
]
const HOME_LINES := [
	["", "The oven is warm. There is bread on the table, two beds are made, and a woman you have never seen is holding a poker like a spear."],
	["Neighbour", "There's no more grain! You've had all the... (The poker comes down slowly.) You've got your mother's ears."],
	["Donat", "Mrs. Jela?"],
	["Neighbour", "I live across the brook. Lived. When your people were gone, somebody had to keep the oven going. An oven that goes cold cracks."],
	["Donat", "That's... that's thirty years, Mrs. Jela."],
	["Neighbour", "It's a good oven. Sit. No, not there, that's still your chair, it wobbles."],
	["", "Donat sits down on it. It wobbles. He does not say anything for some time."],
	["Neighbour", "Is it true he wants you? That one, with the beard?"],
	["Donat", "Yes."],
	["Neighbour", "Then eat first."],
]
const CLOSED_LINES := {
	"harbour": [["", "The road ahead is grey and moving. On the quay, between the silos, the whole crew of BugBeard's ship is at work, and the swarm goes round and round above them."],
		["Donat", "Not that way. Not in the open. I've seen what happens in the open."]],
	"barns": [["", "Straw flies over the hedge, a whole bale of it, and something behind the barns laughs."],
		["Donat", "That's Hank. When he's laughing, you leave him alone. Later. When there's a plan."]],
	"farm": [["", "Across the bridge the farm is burning, and it burns much too neatly. The heat reaches you from here."],
		["Donat", "Žeravica. She likes a view. Back, before she sees us."]],
	"landing": [["Donat", "Not round the back. If they catch us climbing in, we really are what the poster says. The gate."]],
}
const SPOTS := {
	"school": ["Go into the fencing school", "touch_school_at"],
	"inn": ["Go into the inn", "touch_inn_at"],
	"donat_home": ["Go into the house by the brook", "touch_donat_home_at"],
	"davor_home": ["Go into the empty house", "touch_davor_home_at"],
	"bakery": ["Go to the bakery", "touch_bakery_at"],
	"hall_door": ["Go out", "hall_door_at"], "hall_stairs": ["Go up to the gallery", "hall_stairs_at"], "gallery_stairs": ["Go down to the hall", "gallery_stairs_at"],
	"inn_door": ["Go out", "inn_door_at"], "donat_door": ["Go out", "donat_home_door_at"], "davor_door": ["Go out", "davor_home_door_at"],
	"master": ["Talk to the Fencing Master", "hall_master_at"], "table": ["Look under the table", "hall_table_at"],
}
## spot: [area, the marker the party arrives at]
const DOORS := {
	"inn": ["inn", "inn_mc_at"], "donat_home": ["donat_home", "donat_home_mc_at"], "davor_home": ["davor_home", "davor_home_mc_at"],
	"hall_door": ["touch", "touch_school_at"], "hall_stairs": ["gallery", "gallery_mc_at"], "gallery_stairs": ["hall", "hall_stairs_at"],
	"inn_door": ["touch", "touch_inn_at"], "donat_door": ["touch", "touch_donat_home_at"], "davor_door": ["touch", "touch_davor_home_at"],
}
const LOOKS := {
	"touch_tax": ["Look at the tax office", [["", "THE REPUBLIC TAKES ONE SHEAF IN THREE. Somebody has added with a thumb and mud: AND BUGBEARD THE OTHER TWO."]]],
	"touch_well": ["Look into the well", [["", "Far down, where there should be water, there is a light, and somebody saying shh to somebody else."]]],
	"touch_star": ["Look at the star over the door", [["", "The star of the Old Republic, with the Republic's triangle painted over it. The paint is peeling. The star isn't."]]],
	"touch_hatch": ["Try the cellar hatch", [["", "Barred from below. You knock. After a while something knocks back, once, which seems to mean no."]]],
	"touch_soldier_look": ["Look at the soldiers", [["", "They went out in a line, and they lie in a line. Their swords are still in good order. The locusts don't eat iron."], ["Donat", "Three hundred people, and nobody told them you can't stab a cloud."]]],
	"touch_pond": ["Look at the pond", [["", "Ducks. At the far side a wet footprint, as big as a plate, with claws. It stops exactly where the water starts."], ["Donat", "Raja. He likes ducks. He's never once got one."]]],
	"touch_mill": ["Look at the mill", [["", "The wheel turns and the stones grind nothing. The miller won't stop it. She says the quiet would be worse."]]],
	"hall_racks": ["Look at the swords", [["", "Practice swords, every one with a name on a tape. Half the hooks are empty."]]],
	"hall_strip": ["Look at the fencing strip", [["", "Twenty years of the same two steps, forward and back, have worn two hollows into the boards."]]],
	"gallery_roll": ["Read the roll of pupils", [["", "A long list, in many hands. Near the top one name has been scratched out so hard that the paper is torn. Next to it, small: \"Left after one winter. Argued.\""]]],
	"gallery_desk": ["Look at the desk", [["", "Reports on pupils. \"Good feet.\" \"Good wrist.\" \"Thinks it is a dance.\" On the last one the ink is still wet at the end of a line, where somebody got up in a hurry."]]],
	"gallery_bunks": ["Look at the beds", [["", "Eight beds, made square. Under one of them, a slipper, a jar of jam and a spoon."]]],
	"gallery_rail": ["Look over the rail", [["", "From up here the pupils watched the bouts. The rail is carved with their bets."]]],
	"inn_oven": ["Warm your hands", [["", "A whole pot of soup, and a cloth over the chimney so nothing can fly down into it."]]],
	"donat_home_beds": ["Look at the beds", [["", "Two beds. One is slept in. The other is only made, every morning, by the look of it."]]],
	"donat_home_oven": ["Look at the oven", [["", "On the brick, at the height of a child's hand, somebody has scratched a very fat horse. \"It's a dog,\" Donat says."]]],
	"donat_home_bread": ["Look at the bread", [["", "Round, dark, with two cuts across. You've seen Donat cut bread this way for as long as you've known him."]]],
	"davor_home_hook": ["Look at the hook", [["", "Bare stone. The locusts took the door, the roof, the table and the bed. They left the iron: a stove, a frame, and one hook in the wall at the height of a man's shoulder."], ["Donat", "One. He had one sword and he hung it up. That's the whole man, right there."]]],
	"davor_home_stove": ["Look at the stove", [["", "Cold for years. Inside there is a tin plate, washed."]]],
	"davor_home_post": ["Look at the marks on the wall", [["", "A row of notches, for somebody growing. They stop at the height of a boy of ten. Beside the last one, scratched deep: WINTER SCHOOL."]]],
}
## [name, sprite, tool, the markers they walk between, what they say]
const FOLK := {
	"miller": ["Miller", "miller", "", ["miller_2"], [
		[["Miller", "I've ground flour for the Republic for forty years. They write down every sack. Yesterday I asked who writes down us."]],
		[["Miller", "A tiger drank from my trough last night. I say a tiger. He said excuse me."]]]],
	"smith": ["Smith", "smith", "hammer", ["smith"], [
		[["Smith", "They eat wood, straw, cloth and leather. Not iron. So I'm making shutters. Everybody wants shutters. Ask me for a sword and I'll cry."]],
		[["Smith", "The fencers walked out to the harbour in their white shirts, in step. I shod the Master's boots myself. Go and look, will you? I can't."]]]],
	"widow": ["Widow", "widow", "", ["widow"], [
		[["Widow", "My mother told me about the Senate's tax men, and I told my girl about the Republic's. This one at least doesn't leave a receipt."]],
		[["Widow", "He stood on the quay and shouted a name. Donat, Donat. Like calling in a dog. Who is this Donat? What did he do?"], ["Donat", "(He looks at his boots.) He left."]]]],
	"boy": ["Boy", "boy", "", ["boy", "boy_2", "boy_3"], [
		[["Boy", "I caught one! It's in the jar. It's eaten the lid."]],
		[["Boy", "Bet you can't walk past the harbour. My brother did. He came back with no trousers."]]]],
	"baker": ["Baker", "baker", "basket", ["baker"], [
		[["Baker", "They won't come near the oven. So I bake. Day and night. If I stop, I'll have to think."]],
		[["Baker", "There used to be a boy from the brook who stole one roll every morning. I baked one extra for eleven years."], ["Donat", "(Very quietly.) Eleven?"]]]],
	"clerk": ["Tax clerk", "clerk", "", ["clerk"], [
		[["Tax clerk", "Form nine covers hail. Form ten covers flood. For locusts with a captain I've got nothing. I've drawn one up myself."]],
		[["Tax clerk", "Are you the Lastans? Don't tell me. If you tell me, I'll have to file it."]]]],
	"old_man": ["Old man", "old_man", "", ["old_man"], [
		[["Old man", "The house in the grey field, out east? A boy lived there with nobody. Went up to the school one winter, had an argument, and walked to the port. Came back once, grown, to give the Master a book. They argued about that, too."], ["Donat", "(To you.) He told me it was his idea to leave. It was always his idea."]],
		[["Old man", "It's called Touch from the fencing. You know, when you're hit, you put your hand up and say it. Touch. We're a polite planet."]]]],
	"carter": ["Carter", "carter", "", ["carter", "carter_2"], [
		[["Carter", "Under the threshing floors it's all tunnels. For the grain, so it stays cool. Now it's us down there. We stay cool too."]],
		[["Carter", "Those two carts at the gate are mine. If she asks: I lent them. She didn't."]]]],
	"sergeant": ["Sergeant", "sergeant", "", ["sergeant"], [
		[["Sergeant", "I never saw you. I'm not seeing you now. Your boot's untied."]],
		[["Sergeant", "They want a report. \"One cloud,\" I wrote. They asked how many soldiers the cloud had."]]]],
	"guard_1": ["Soldier", "", "", ["guard_1"], [[["Soldier", "(He is holding a wet cloth to his head.) No hard feelings. Actually, some."]]]],
	"guard_2": ["Soldier", "", "", ["guard_2"], [[["Soldier", "On the poster you're taller."]]]],
}
const INN_FOLK := {
	"keeper": ["Innkeeper", "innkeeper", "cloth", ["keeper"], []],
	"guest_1": ["Guest", "guest", "", ["guest_1"], [
		[["Guest", "I came for one night. To buy oats."]],
		[["Guest", "There's one of them in the burning farm who sorts the fires by colour. I watched for an hour. I'm not proud of it."]]]],
	"guest_2": ["Farmer", "carter", "", ["guest_2"], [
		[["Farmer", "That's my farm. The one on fire. Everybody says sorry. I say it's all right, now I know where it is."]]]],
	"guest_3": ["Old lady", "widow", "", ["guest_3"], [
		[["Old lady", "If you lot are staying, wipe your feet. There's a siege on, but there's also a floor."]]]],
}
const TITLES := {"hall": "FENCING SCHOOL", "gallery": "FENCING SCHOOL", "inn": "THE LAST SHEAF", "donat_home": "HOUSE BY THE BROOK", "davor_home": "EMPTY HOUSE", "tunnels": "THE GRAIN TUNNELS", "roof": "THE GREAT SILO", "quay": "THE HARBOUR QUAY", "top": "THE GREAT SILO"}

## False: Touch is only a map to walk around, with its doors open, nobody there and no events.
static var story := true

var markers: Dictionary = {}
var area := "touch"
var area_rect := Rect2()
var teams: AmbarTeams
var party: TravelParty
var party_donat: DonatFighter
var party_opto: OptoFighter          # null when he stayed with Sevina
var folk: Dictionary = {}            # id -> DijkhavenWorld.Townsman
var spots: Dictionary = {}           # id -> DijkhavenWorld.Spot
var fight: PartyFight
var tunnels: GrainTunnels
var silo: SiloRoof
var quay: ShipQuay
var top: LastBattle
var book: Sprite2D
var helpers: Array[DijkhavenWorld.Townsman] = []
var _boss_picture: Node2D

var _phoenix_position := Vector2.ZERO
var _scene_on := false
var _talks: Dictionary = {}
## Two places the party was at a little while ago, both open; it is put back on the older one.
var _way_back: Array[Vector2] = []
var _shade: ColorRect

func _ready() -> void:
	add_to_group("game_world")
	_phoenix_position = GameState.player_position
	actors_root = Node2D.new()
	actors_root.name = "Actors"
	add_child(actors_root)
	tiled_loader = TiledLoader.new()
	tiled_loader.name = "TiledWorld"
	add_child(tiled_loader)
	if not tiled_loader.load_map(MAP):
		push_error("The map of Touch could not be loaded.")
		return
	move_child(tiled_loader, 0)
	var dark := ColorRect.new()
	dark.color = Color("1c1730")
	dark.position = Vector2(-640, -360)
	dark.size = tiled_loader.map_size + Vector2(1280, 720)
	dark.z_index = -20
	add_child(dark)
	move_child(dark, 0)
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(MAP))
	for layer: Dictionary in data["layers"]:
		if layer["name"] == "Markers":
			for point: Dictionary in layer["objects"]:
				markers[point["name"]] = Vector2(point["x"], point["y"])
	teams = AmbarTeams.new(self)
	add_child(teams)
	_spawn_player(marker("touch_mc_at"), "res://art/concepts/source/player.png")
	player.respawn_position = marker("touch_mc_at")
	player.respawn_location_name = "the escort"
	teams.mc = player
	_make_party()
	fight = PartyFight.new()
	add_child(fight)
	fight.setup(self)
	fight.won.connect(_fight_won)
	fight.lost.connect(_fight_lost)
	_spawn_people()
	_spawn_spots()
	tunnels = GrainTunnels.new()
	add_child(tunnels)
	tunnels.setup(self)
	silo = SiloRoof.new()
	add_child(silo)
	silo.setup(self)
	quay = ShipQuay.new()
	add_child(quay)
	quay.setup(self)
	top = LastBattle.new()
	add_child(top)
	top.setup(self)
	var sky := SiegeSky.new()
	sky.world = self
	sky.z_index = 3000
	add_child(sky)
	var layer := CanvasLayer.new()
	layer.layer = 2
	_shade = ColorRect.new()
	_shade.color = Color(0.05, 0.04, 0.09, 0.0)
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_shade)
	add_child(layer)
	_use_area("touch")
	# Main calls apply_loaded_state.

func marker(id: String) -> Vector2:
	return Vector2(markers.get(id, Vector2(320, 240)))

## Puts the player and the party somewhere else. The physics server sweeps a moved kinematic body
## over everything between the old place and the new one, which here can be most of the map's walls
## (up to 18 seconds); a body that is static while it moves is only put down.
func move_player(to: Vector2) -> void:
	var bodies: Array = [player, party_donat, party_opto].filter(func(body: Variant) -> bool: return is_instance_valid(body))
	for body: CharacterBody2D in bodies:
		PhysicsServer2D.body_set_mode(body.get_rid(), PhysicsServer2D.BODY_MODE_STATIC)
	party.move_all(to)
	for body: CharacterBody2D in bodies:
		body.force_update_transform()
		PhysicsServer2D.body_set_mode(body.get_rid(), PhysicsServer2D.BODY_MODE_KINEMATIC)
	refresh_camera()

func _walkable(at: Vector2) -> Vector2:
	var spot := tiled_loader.nearest_walkable_position(at)
	return spot if spot.is_finite() else at

func has_flag(id: String) -> bool:
	return GameState.defeated_persistent_enemies.has(FLAG_PREFIX + id)

func set_flag(id: String) -> void:
	if not has_flag(id):
		GameState.defeated_persistent_enemies.append(FLAG_PREFIX + id)
		GameState.military_changed.emit()

func with_opto() -> bool:
	return party_opto != null

# ---------- the party ----------

func _make_party() -> void:
	party = TravelParty.new(self)
	add_child(party)
	party_donat = DonatFighter.new()
	party_donat.name = "PartyDonat"
	party_donat.configure("donat", "Donat", "res://assets/art/smokva/donat.png", _walkable(marker("touch_donat_at")), "sword", 0, self)
	party_donat.max_health = 320
	party_donat.health = 320
	party_donat.armor = 3
	party_donat.speed = 92.0
	party_donat.strike_damage = int(GameData.enemy("donat_duel").get("damage", 28))
	party_donat.apply_ledomat_reward()
	party_donat.strike_cooldown = 1.1
	actors_root.add_child(party_donat)
	party_donat._refresh_health_bar()
	if story:
		party_donat.set_talk(_donat_talks)
	party.add_companion(party_donat)
	if not has_flag(CruiserBrig.OPTO_JOINED_FLAG):
		party_opto = OptoFighter.create(self, _walkable(marker("touch_opto_at")), 1)
		actors_root.add_child(party_opto)
		party_opto._refresh_health_bar()
		if story:
			party_opto.set_talk(_opto_talks)
		GameState.apply_opto_health(party_opto)
		party_opto.return_point = marker("touch_mc_at")
		party.add_companion(party_opto)
	GameState.apply_companion_health("donat", party_donat)
	party.select(0)
	party.player_order = "follow"

func _donat_talks() -> void:
	if area == "donat_home":
		_say_next("donat_home", [[["Donat", "It's smaller. Everything's smaller. Except the oven."]], [["Donat", "Don't tell anyone I sat on the wobbly chair."]]])
	elif area == "davor_home":
		_say_next("davor_home", [[["Donat", "He never told me it was empty. I said I had a house and he said, me too."]]])
	elif not has_flag(GATE_FLAG):
		_say_next("donat_wheat", [[["Donat", "East, through the wheat. I could do it with my eyes shut. I'm not going to."]], [["Donat", "When I was small I thought the whole universe was yellow."]]])
	else:
		_say_next("donat", [
			[["Donat", "That was the shoemaker's. That was the other shoemaker's. They hated each other. I hope they're both in the tunnel."]],
			[["Donat", "He eats a place from the outside in. Leaves the middle for last, so everybody can watch."]],
			[["Donat", "My hands are fine. Look. No, don't look."]]])

func _opto_talks() -> void:
	if area == "tunnels":
		_say_next("opto_tunnels", [
			[["Opto", "You do the walls, I do the roof. Between us we're nearly a house."]],
			[["Opto", "Dalibor used to say the quiet ones are the ones to count twice. I'm counting."]],
			[["Opto", "He'd have come back to the well if he could. You know that. I know that."]]])
		return
	_say_next("opto", [
		[["Opto", "Two of the best swords I ever met, and both of them from the bread planet. Is it the bread?"]],
		[["Opto", "I've been thinking. A shield's got no holes. A swarm needs holes. I'm only saying."]],
		[["Opto", "He's been scared all day, and he hasn't slowed down once. I didn't know you could do both."]]])

func controlled_actor() -> CharacterBody2D:
	return party.controlled_actor() if party != null else super.controlled_actor()

func party_leader() -> Node2D:
	return party.controlled_actor() if party != null else player

func attack_as(actor: CharacterBody2D) -> void:
	if party == null or not party.attack_as(actor):
		super.attack_as(actor)

func drive_player_body(body: Player, delta: float) -> bool:
	return party != null and party.drive_player_body(body, delta)

func _unhandled_input(event: InputEvent) -> void:
	if party != null and player != null and not player.ui_is_open() and not get_tree().paused and party.handle_input(event):
		get_viewport().set_input_as_handled()
		tunnels.ordered(event)
		_refresh_status()
		return
	super._unhandled_input(event)

func nearest_hostile(origin: Vector2, radius: float) -> Enemy:
	return fight.nearest_hostile(origin, radius) if fight != null else null

func fight_blocks_reload() -> bool:
	return fight != null and (fight.running() or tunnels.running())

func ground_wall_shape(middle: Vector2, facing: Vector2) -> Dictionary:
	if area == "tunnels":
		return tunnels.wall_shape(middle, facing)
	return {"cells": int(GameData.GLITCH.wall_cells), "seconds": float(GameData.GLITCH.wall_seconds)}

# ---------- place, camera, saves ----------

func _use_area(id: String) -> void:
	area = id
	area_rect = Rect2(marker(id + "_rect_origin"), marker(id + "_rect_end") - marker(id + "_rect_origin"))
	if id == "touch" and top != null and top.done():
		area_rect.end.x = marker("touch_rect_origin").x + LastBattle.Aftermath.VIEW_END * K
	_way_back.clear()
	refresh_camera()

func _camera_on(body: Node2D) -> void:
	if _camera != null and _camera.get_parent() != body:
		_camera.reparent(body, false)
		_camera.make_current()
		refresh_camera()

func refresh_camera() -> void:
	if _camera == null:
		return
	var view := get_viewport_rect().size / _camera.zoom
	var grow := Vector2(maxf(0.0, view.x - area_rect.size.x), maxf(0.0, view.y - area_rect.size.y)) / 2.0
	_camera.limit_left = int(area_rect.position.x - grow.x)
	_camera.limit_right = int(area_rect.end.x + grow.x)
	_camera.limit_top = int(area_rect.position.y - grow.y)
	_camera.limit_bottom = int(area_rect.end.y + grow.y)
	_camera.reset_smoothing()

func enter(id: String, at: String) -> void:
	_use_area(id)
	move_player(_walkable(marker(at)))
	_refresh_status()

func location_title() -> String:
	return TITLES.get(area, "TOUCH")

func story_status_text() -> String:
	if not story:
		return "Touch, a grain planet. Walk around and look at the map."
	if not has_flag(GATE_FLAG):
		return "Touch, a grain planet. Go through the tall wheat, east, to the town's west gate."
	if not has_flag(SPLIT_FLAG):
		return "BugBeard holds the harbour of Touch. Go to the well in the town square."
	if not has_flag(HANK_ROUND_FLAG):
		return "Donat, alone: go up the north road to the fencing school. Hank is on its gallery."
	if has_flag(BOOK_FLAG) and not has_flag(SCHOOL_FLAG):
		return "Donat, alone: Hank has come down to the hall."
	if not has_flag(BOOK_FLAG):
		return "Donat, alone: talk to the wounded Fencing Master and look under the table."
	if not has_flag(MASTER_FLAG):
		return "Donat, alone: the Fencing Master is carried out."
	if not has_flag(RAJA_FLAG):
		return "You, alone: Raja is at the duck pond."
	if not has_flag(ZERAVICA_FLAG) and with_opto():
		return "Opto, alone: Žeravica is burning the farm by the bridge."
	if not has_flag(REGROUP_FLAG):
		return "Back to the well in the square."
	if top.done():
		return "Touch is free. Find Veki at the escort southwest of the wheat to fly to Engineeria."
	if top.active:
		return top.status()
	if quay.active:
		return quay.status()
	if with_opto():
		return silo.status() if silo.active != "" else tunnels.status()
	return "The townspeople are clearing the grain tunnels to the harbour. (To be continued.)"

func capture_player_position() -> void:
	GameState.player_position = _phoenix_position
	var leader := party_leader() if party != null else player
	if leader != null:
		GameState.touch_position = [leader.global_position.x, leader.global_position.y]
	for id: String in GameState.COMPANIONS:
		GameState.capture_companion_health(id)

func apply_loaded_state() -> void:
	var at := marker("touch_mc_at")
	var saved: Array = GameState.touch_position
	if (has_flag(LANDED_FLAG) or not story) and saved.size() == 2:
		at = Vector2(float(saved[0]), float(saved[1]))
	fight.end()
	tunnels.clear()
	silo.clear()
	quay.clear()
	top.clear()
	var place := "touch"
	for id: String in TITLES:
		if Rect2(marker(id + "_rect_origin"), marker(id + "_rect_end") - marker(id + "_rect_origin")).has_point(at):
			place = id
	_use_area(place)
	move_player(_walkable(at))
	sync()
	# Main cancels any scene after this call when it switches worlds.
	_open.call_deferred()

func _open() -> void:
	_scene_on = false
	_refresh_status()
	if not story:
		return
	if not has_flag(LANDED_FLAG):
		_play(LAND_LINES + (LAND_OPTO if with_opto() else LAND_NO_OPTO) + LAND_END, _step.bind(LANDED_FLAG))
	elif has_flag(SPLIT_FLAG) and not has_flag(REGROUP_FLAG):
		_continue()
	elif top.due():
		top.begin()
	elif donat_away() and tunnels.stage() > 0:
		sync_party()
		tunnels.begin()
	elif quay.due():
		quay.begin()
	else:
		sync_party()

func _save() -> void:
	capture_player_position()
	GameState.save_game(false)
	_refresh_status()

func _step(flag: String) -> void:
	set_flag(flag)
	sync()
	_save()
	GameState.notify(story_status_text())

# ---------- the people ----------

func _spawn_people() -> void:
	for id: String in FOLK:
		_townsman(id, FOLK[id], "touch_%s_at")
	for id: String in INN_FOLK:
		_townsman(id, INN_FOLK[id], "inn_%s_at")
	_townsman("veki", ["Veki", "veki", "wrench", ["veki"], [
		[["Veki", "She's not a Lasta. But she starts when I ask, and she doesn't ask why. I'm starting to respect her."]],
		[["Veki", "The cloud hasn't moved in an hour. I don't like it when a cloud waits."]]]], "touch_%s_at")
	_townsman("neighbour", ["Neighbour", "neighbour", "", ["neighbour"], [
		[["Neighbour", "There are two loaves. One is for the road. That's not a question."]],
		[["Neighbour", "He was the worst-behaved child on the brook, and the only one who said good morning."]]]], "donat_home_%s_at")
	for i in 2:
		var helper := _townsman("helper_%d" % (i + 1), [["Smith", "Carter"][i], ["smith", "carter"][i], "", ["helper_%d" % (i + 1)], []], "hall_%s_at")
		helper.remove_from_group("interactable")
		helpers.append(helper)
	_townsman("master", ["Fencing Master", "master", "", ["master"], []], "hall_%s_at").remove_from_group("interactable")
	book = Sprite2D.new()
	book.texture = load(PROPS % "book")
	book.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	book.position = marker("hall_table_at") + Vector2(-19, -12)
	book.z_index = 100 + int(book.position.y) + 4
	actors_root.add_child(book)

func _townsman(id: String, info: Array, pattern: String) -> DijkhavenWorld.Townsman:
	var man := DijkhavenWorld.Townsman.new()
	man.name = "Folk_" + id
	var stops: Array[Vector2] = []
	for stop: String in info[3]:
		stops.append(marker(pattern % stop))
	var art: String = PEOPLE % info[1]
	if id == "veki":
		art = DijkhavenWorld.VEKI_ART
	elif String(info[1]).is_empty():
		art = SOLDIER % ("_3" if id == "guard_1" else "_4")
	man.configure("touch:" + id, String(info[0]), art, stops[0])
	man.setup(self, String(info[2]), stops, float(folk.size() % 5))
	man.set_meta("talks", info[4])
	actors_root.add_child(man)
	man.service_requested.connect(func(_id: String, _title: String) -> void: talk_to(id))
	folk[id] = man
	return man

## Who and what is there now, from the flags.
func sync() -> void:
	if not story:
		for id: String in folk:
			_present(folk[id], false, false)
		for id: String in spots:
			_present(spots[id], DOORS.has(id) or id == "school", true)
		book.visible = false
		return
	# The soldiers stand at the carts until they run; afterwards only the sergeant, with her bad
	# knee, is left there.
	var waiting := not has_flag(GATE_FLAG) and fight.fight != "gate"
	_present(folk["sergeant"], waiting or has_flag(GATE_FLAG), has_flag(GATE_FLAG))
	for id: String in ["guard_1", "guard_2"]:
		_present(folk[id], waiting, false)
		folk[id].modulate = Color.WHITE
	_present(folk["master"], not has_flag(MASTER_FLAG) or top != null and top.done(), top != null and top.done())
	if top != null and top.done():
		# The smith and the carter have carried him out to the well.
		folk["master"].global_position = _walkable(marker("touch_well_at") + Vector2(44, 26))
		folk["master"].z_index = 100 + int(folk["master"].global_position.y)
	for helper in helpers:
		_present(helper, false, false)
	var down := has_flag(HANK_ROUND_FLAG) and not fight.running()
	_present(spots["master"], down and not has_flag(MASTER_FLAG), true)
	_present(spots["table"], down and not has_flag(MASTER_FLAG), true)
	spots["table"].text = "Read Davor's book again" if has_flag(BOOK_FLAG) else "Look under the table"
	book.visible = not has_flag(BOOK_FLAG)

## Shows or hides a figure or a spot; a hidden one cannot be used.
func _present(node: Node2D, on: bool, usable: bool) -> void:
	node.visible = on
	if on and usable:
		node.add_to_group("interactable")
	elif node.is_in_group("interactable"):
		node.remove_from_group("interactable")

func talk_to(id: String) -> void:
	if _scene_on or fight.running():
		return
	match id:
		"veki" when story and top.done():
			_play([["Veki", "Donat's brought enough bread for the trip to Engineeria. And the trip back. Ready?"]], Callable(), [
				{"label": "Fly to Engineeria", "action": func() -> void: oliver_requested.emit()},
				{"label": "Stay on Touch", "action": Callable()},
			])
		"keeper":
			_service("touch_inn", "The Last Sheaf")
		"sergeant", "guard_1", "guard_2" when not has_flag(GATE_FLAG):
			gate()
		"smith" when GameState.owns_lasta():
			_say_next(id, _talks_of(id), [
				{"label": "Cut plates for the Lasta", "action": func() -> void: _service("shipyard_touch", String(GameData.LASTA_YARDS["touch"]["title"]))},
				{"label": "Not now", "action": Callable()},
			])
		_:
			_say_next(id, _talks_of(id))

## What `id` says now: something else once the siege is over.
func _talks_of(id: String) -> Array:
	return LastBattle.AFTER_TALKS[id] if top.done() and LastBattle.AFTER_TALKS.has(id) else folk[id].get_meta("talks")

func _service(id: String, title: String) -> void:
	var ui := _ui()
	if ui != null:
		ui.open_service(id, title)

# ---------- the way through ----------

func concept(at: Vector2) -> Vector2:
	return (at - marker("touch_rect_origin")) / K

## The closed part of Touch `at` lies in, or "".
func closed(at: Vector2) -> String:
	var p := concept(at)
	if top.done():
		return "harbour" if p.x > LastBattle.Aftermath.SHUT or p.x > 930.0 and p.y > 395.0 and p.y < 640.0 else ""
	if not has_flag(GATE_FLAG):
		return "landing" if p.y < 436.0 and p.x < 396.0 else ""
	if p.x > 905.0 and p.y > 650.0 or p.x > 870.0 and p.y > 690.0:
		return "farm"
	if p.x > 925.0 and p.y < 205.0 or p.x > 980.0 and p.y < 290.0:
		return "barns"
	if p.x > 976.0 or p.x > 930.0 and p.y > 395.0 and p.y < 640.0:
		return "harbour"
	return ""

func _physics_process(_delta: float) -> void:
	if fight.fight == "hank_round" and not _scene_on:
		var hank := _hank()
		if hank != null and hank.dodges >= HANK_DODGES:
			_fight_won("hank_round")
			return
	if not story or player == null or _scene_on or area != "touch" or fight.running() or get_tree().paused or not has_flag(LANDED_FLAG):
		return
	var at := party_leader().global_position
	if not has_flag(GATE_FLAG) and concept(at).x > 390.0:
		gate()
		return
	if has_flag(SPLIT_FLAG) and not top.done():
		if not has_flag(REGROUP_FLAG) and duelist() == null:
			_continue()
		return
	if has_flag(GATE_FLAG) and not top.done() and at.distance_to(marker("touch_well_at")) < 70.0:
		split()
		return
	var shut := closed(at)
	if not shut.is_empty():
		party.select(0)
		move_player(_walkable(_way_back[0] if not _way_back.is_empty() else marker("touch_well_at")))
		_play(LastBattle.HARBOUR_LINES if top.done() else CLOSED_LINES[shut])
		return
	if _way_back.is_empty() or _way_back[-1].distance_to(at) > 18.0:
		_way_back.append(at)
		if _way_back.size() > 2:
			_way_back.pop_front()
	if not has_flag(WHEAT_FLAG) and at.distance_to(marker("touch_wheat_at")) < 62.0:
		_wheat()

func _wheat() -> void:
	_play(WHEAT_LINES, _start_wheat)

func _start_wheat() -> void:
	fight.begin("wheat", _walkable(marker("touch_wheat_at")))
	# Scattered through the wheat in small groups, so that they come at the party a few at a
	# time from different sides rather than all at once.
	for offset: Vector2 in WHEAT_SWARM:
		fight.add_foe("dijk_locust", PartyFight.LOCUST, marker("touch_wheat_at") + offset)
	_refresh_status()

## The soldiers run up the road towards the square and are gone under the swarm.
func _soldiers_run() -> void:
	for id: String in ["sergeant", "guard_1", "guard_2"]:
		var man: Node2D = folk[id]
		if not man.visible:
			continue
		var art: Sprite2D = null
		for child in man.get_children():
			if child is Sprite2D:
				art = child
				break
		if art == null:
			continue
		var ghost := art.duplicate() as Sprite2D
		actors_root.add_child(ghost)
		ghost.global_position = art.global_position
		var tween := ghost.create_tween()
		tween.tween_property(ghost, "global_position", ghost.global_position + Vector2(110, randf_range(-14, 14)), 1.1)
		tween.parallel().tween_property(ghost, "modulate:a", 0.0, 1.1).set_delay(0.5)
		tween.tween_callback(ghost.queue_free)

## The soldiers at the west gate, who run, and the swarm that comes down on them.
func gate() -> void:
	if _scene_on or fight.running():
		return
	party.select(0)
	move_player(_walkable(marker("touch_gate_at")))
	_play(GATE_LINES, _start_gate)

func _start_gate() -> void:
	set_flag(GATE_FLAG + "_seen")
	_soldiers_run()
	fight.begin("gate", _walkable(marker("touch_gate_at")))
	sync()
	# Most of the swarm is up the road, on the soldiers; a few turn back to the gate.
	for offset: Vector2 in GATE_SWARM:
		fight.add_foe("dijk_locust", PartyFight.LOCUST, marker("touch_gate_at") + offset)
	_refresh_status()

# ---------- one at a time ----------

## Takes `nodes` out of the world or brings them back.
func set_away(node: Node2D, away: bool) -> void:
	node.visible = not away
	var body := node as CollisionObject2D
	if away:
		if not node.has_meta("away_layer"):
			node.set_meta("away_layer", body.collision_layer)
		body.collision_layer = 0
		node.remove_from_group("party_target")
		if node != player:
			node.set_physics_process(false)
	else:
		if node.has_meta("away_layer"):
			body.collision_layer = int(node.get_meta("away_layer"))
			node.remove_meta("away_layer")
		node.add_to_group("party_target")
		node.set_physics_process(true)

## Who is with whom, from the flags: everyone together, or only the one whose duel it is.
func sync_party() -> void:
	var alone := duelist()
	for member: Node2D in [player, party_donat, party_opto]:
		if member != null:
			set_away(member, alone != null and member != alone or member == party_donat and donat_away())
	party.player_playable = alone == null or alone == player
	party.set_playable(party_donat, alone == null and not donat_away() or alone == party_donat)
	if party_opto != null:
		party.set_playable(party_opto, alone == null or alone == party_opto)
	party.select(0 if alone == null or alone == player else (1 if alone == party_donat else 2))

## Donat did not come back to the well: from the tunnels on he is up on the silo, and only with us
## in the scenes there (SiloRoof), until we come up ourselves (LastBattle).
func donat_away() -> bool:
	return with_opto() and has_flag(REGROUP_FLAG) and silo.active == "" and not has_flag(LastBattle.UP_FLAG)

## The one who fights alone now, or null when the party is together.
func duelist() -> Node2D:
	if silo.active != "":
		return party_donat
	if not has_flag(SPLIT_FLAG) or has_flag(REGROUP_FLAG):
		return null
	if not has_flag(MASTER_FLAG):
		return party_donat
	if not has_flag(RAJA_FLAG):
		return player
	if not has_flag(ZERAVICA_FLAG) and with_opto():
		return party_opto
	return null

## Plays the next part of the story the flags call for.
func _continue() -> void:
	sync()
	sync_party()
	_refresh_status()
	if not story or not has_flag(SPLIT_FLAG) or has_flag(REGROUP_FLAG):
		return
	if not has_flag(HANK_ROUND_FLAG):
		# Donat walks to the school himself: the door, the hall, the stairs (use_spot). A save
		# made during the first round opens on the gallery, and the round starts again.
		if area == "gallery":
			_stand_in(CREW % "hank", _hank_spot(true))
			_play(GALLERY_LINES, _start_hank.bind("hank_round"))
	elif not has_flag(BOOK_FLAG):
		if area != "hall":
			enter("hall", "hall_mc_at")
			party_donat.global_position = _walkable(marker("hall_master_at") + Vector2(24, 8))
	elif not has_flag(SCHOOL_FLAG):
		if area != "hall":
			enter("hall", "hall_mc_at")
		_stand_in(CREW % "hank", _hank_spot(false))
		_play(HANK_AGAIN, _start_hank.bind("hank"))
	elif not has_flag(MASTER_FLAG):
		enter("hall", "hall_mc_at")
		party_donat.global_position = _walkable(marker("hall_master_at") + Vector2(24, 8))
		_cut(_show_helpers, _play.bind(MASTER_CARRIED, func() -> void: _cut(sync_carried, _master_carried)))
	elif not has_flag(RAJA_FLAG):
		enter("touch", "touch_pond_at")
		player.global_position = _walkable(marker("touch_pond_at") + Vector2(-30, -10))
		refresh_camera()
		_stand_in(CREW % "raja_tiger", _raja_spot())
		_play(RAJA_LINES, _start_raja)
	elif not has_flag(ZERAVICA_FLAG) and with_opto():
		enter("touch", "touch_well_at")
		party_opto.global_position = _farm(Vector2(-40, 0))
		refresh_camera()
		_stand_in(CREW % "zeravica", _farm(Vector2(30, -10)))
		_play(ZERAVICA_LINES, _start_zeravica)
	elif with_opto():
		enter("touch", "touch_well_at")
		set_away(party_donat, true)
		_play(WELL_LINES, func() -> void: _cut(func() -> void:
			set_flag(REGROUP_FLAG)
			sync_party()
			enter("tunnels", "tunnels_mc_at"), func() -> void:
			_play(GrainTunnels.DOWN_LINES, tunnels.begin)))
	else:
		enter("touch", "touch_well_at")
		_play(REGROUP_LINES, _step.bind(REGROUP_FLAG))

## A place in the yard of the burning farm, `offset` from its middle.
func _farm(offset: Vector2) -> Vector2:
	return _walkable(marker("touch_rect_origin") + Vector2(985, 770) * K + offset)

func split() -> void:
	_play(SPLIT_LINES, func() -> void: _cut(func() -> void: set_flag(SPLIT_FLAG), func() -> void:
		_save()
		_continue()))

func _hank_spot(upstairs: bool) -> Vector2:
	return _walkable(marker("gallery_desk_at") + Vector2(-40, 0) if upstairs else marker("hall_stairs_at") + Vector2(0, 30))

func _raja_spot() -> Vector2:
	return _walkable(marker("touch_pond_at") + Vector2(30, -26))

## A still picture of a boss where the fight will start, for the scene before it: the boss
## itself only exists once the fight begins (PartyFight.begin clears every enemy).
func _stand_in(art: String, at: Vector2) -> void:
	_clear_stand_in()
	_boss_picture = Node2D.new()
	_boss_picture.position = at
	_boss_picture.z_index = 100 + int(at.y)
	var picture := Sprite2D.new()
	picture.texture = load(art) as Texture2D
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	picture.centered = false
	picture.position = Vector2(-picture.texture.get_width() * 0.5, -picture.texture.get_height() + 2)
	_boss_picture.add_child(picture)
	actors_root.add_child(_boss_picture)

func _clear_stand_in() -> void:
	if is_instance_valid(_boss_picture):
		_boss_picture.queue_free()
	_boss_picture = null

## The first round is on the gallery; the second in the hall, where Hank comes down the stairs.
func _start_hank(id: String) -> void:
	var upstairs := id == "hank_round"
	fight.begin(id, _walkable(marker("gallery_mc_at")) if upstairs else party_donat.global_position, party_donat)
	party.select(1)
	var hank := HankBoss.new()
	hank.configure("touch_hank", CREW % "hank", _hank_spot(upstairs), "touch_hank")
	hank.slip_enabled = not upstairs
	_add_boss(hank)
	_refresh_status()

func _start_raja() -> void:
	fight.begin("raja", player.global_position, player)
	var raja := RajaTiger.new()
	raja.configure("touch_raja", CREW % "raja_tiger", _raja_spot(), "touch_raja")
	raja.set("touch", true)
	raja.escape_share = 0.0
	# The pond is drawn with wall tiles; Raja is told where its water is.
	raja.water_area = Rect2(marker("touch_pond_at") + Vector2(-110, 4), Vector2(220, 80))
	_add_boss(raja)
	_refresh_status()

func _start_zeravica() -> void:
	fight.begin("zeravica", party_opto.global_position, party_opto)
	party.select(2)
	var script: GDScript = load("res://scripts/actors/zeravica_boss.gd")
	var her: Enemy = script.new()
	her.configure("touch_zeravica", CREW % "zeravica", _farm(Vector2(30, -10)), "touch_zeravica")
	if her.has_signal("fire_girl"):
		her.connect("fire_girl", func() -> void: _play(ZERAVICA_FIRE_GIRL))
	_add_boss(her)
	_refresh_status()

func _add_boss(boss: Enemy) -> void:
	_clear_stand_in()
	teams.register(boss, 1, true, String(boss.definition.get("name", "")), boss.enemy_id)
	actors_root.add_child(boss)
	fight.foes.append(boss)

func _hank() -> HankBoss:
	for foe in fight.foes:
		if foe is HankBoss and is_instance_valid(foe):
			return foe
	return null

func _hank_round_over() -> void:
	fight.hold(true)
	_play(HANK_ROUND, func() -> void:
		fight.end()
		_cut(func() -> void:
			set_flag(HANK_ROUND_FLAG)
			_continue(), func() -> void:
			_save()
			_master_talk()))

# ---------- the school ----------

func _master_talk() -> void:
	_play(MASTER_LINES if not has_flag(BOOK_FLAG) and not _talks.has("master") else MASTER_AGAIN)
	_talks["master"] = 1

func _show_helpers() -> void:
	for helper in helpers:
		_present(helper, true, false)

func _master_carried() -> void:
	_step(MASTER_FLAG)
	_continue()

func sync_carried() -> void:
	folk["master"].visible = false
	for helper in helpers:
		helper.visible = false

func _read_book() -> void:
	if has_flag(BOOK_FLAG):
		_play(BOOK_AGAIN)
		return
	_play(BOOK_LINES, func() -> void:
		set_flag(BOOK_FLAG)
		_save()
		GameState.notify("Davor's Cut: K, while you play Donat.")
		_continue())

# ---------- how the fights end ----------

func _fight_won(id: String) -> void:
	match id:
		"wheat":
			_play(WHEAT_WON, _end_fight.bind(WHEAT_FLAG))
		"gate":
			fight.end()
			_play(GATE_WON, _end_fight.bind(GATE_FLAG))
		"hank_round":
			_hank_round_over()
		"hank":
			_play(HANK_WON, _end_duel.bind(SCHOOL_FLAG))
		"raja":
			_play(RAJA_WON, _end_duel.bind(RAJA_FLAG))
		"zeravica":
			_play(ZERAVICA_WON, _end_duel.bind(ZERAVICA_FLAG))
		"bugbeard":
			silo.finish(true)
		"ship":
			quay.finish()

func _end_fight(flag: String) -> void:
	fight.end()
	_step(flag)

func _end_duel(flag: String) -> void:
	_clear_fires()
	fight.end()
	_cut(func() -> void: set_flag(flag), func() -> void:
		_save()
		_continue())

func _clear_fires() -> void:
	for node in get_tree().get_nodes_in_group("hammer_puts_out"):
		node.queue_free()

func _fight_lost(id: String) -> void:
	if fight.solo == null or fight.solo == player:
		GameState.restore_health()
	match id:
		"wheat": _play(WHEAT_LOST, _start_wheat)
		"gate": _play(GATE_LOST, _start_gate)
		"hank_round": _hank_round_over()
		"hank": _play(HANK_LOST, func() -> void: _clear_fires(); _start_hank("hank"))
		"raja": _play(RAJA_LOST, _start_raja)
		"zeravica":
			_clear_fires()
			_play(ZERAVICA_LOST, _start_zeravica)
		"bugbeard":
			silo.finish(false)
		"ship":
			quay.lost()
		"last":
			top.lost()

# ---------- doors and looks ----------

func _spawn_spots() -> void:
	for id: String in SPOTS:
		_spot(id, SPOTS[id][0], SPOTS[id][1])
	for id: String in LOOKS:
		_spot(id, LOOKS[id][0], id + "_at")

func _spot(id: String, text: String, at: String) -> void:
	var spot := DijkhavenWorld.Spot.new()
	spot.name = "Spot_" + id
	spot.spot_id = id
	spot.text = text
	spot.global_position = marker(at)
	spot.add_to_group("interactable")
	spot.used.connect(use_spot)
	actors_root.add_child(spot)
	spots[id] = spot

func use_spot(id: String) -> void:
	if _scene_on or fight.running():
		return
	if LOOKS.has(id):
		_play(LOOKS[id][1])
	elif id == "school":
		if story and (not has_flag(SPLIT_FLAG) or duelist() != null and duelist() != party_donat):
			_play([["", "The school door is barred from the inside. Somewhere upstairs, somebody is laughing."]])
		else:
			enter("hall", "hall_mc_at")
			if story and has_flag(SPLIT_FLAG) and not has_flag(HALL_SEEN_FLAG):
				_play(HALL_LINES, func() -> void:
					set_flag(HALL_SEEN_FLAG)
					_save())
	elif id == "ship_back":
		quay.run_up()
	elif id == "bakery":
		_service("touch_bakery", "Bakery")
	elif id == "master":
		_master_talk()
	elif id == "table":
		_read_book()
	elif id == "hall_stairs" and story and has_flag(SPLIT_FLAG) and not has_flag(HANK_ROUND_FLAG):
		enter("gallery", "gallery_mc_at")
		_stand_in(CREW % "hank", _hank_spot(true))
		_play(GALLERY_LINES, _start_hank.bind("hank_round"))
	elif id == "hall_stairs" and story and has_flag(HANK_ROUND_FLAG) and not has_flag(SCHOOL_FLAG):
		_play([["", "The Fencing Master lifts a finger and shakes his head. Wait. He'll come down."]])
	elif DOORS.has(id):
		enter(DOORS[id][0], DOORS[id][1])
		if story and id == "donat_home" and not has_flag("touch_donat_home"):
			_play(HOME_LINES, func() -> void:
				set_flag("touch_donat_home")
				_save())

# ---------- scenes ----------

func _ui() -> GameUI:
	return get_tree().get_first_node_in_group("game_ui") as GameUI

func _refresh_status() -> void:
	var ui := _ui()
	if ui != null:
		ui.refresh_location()

func _say_next(who: String, talks: Array, choices: Array = []) -> void:
	var count: int = _talks.get(who, 0)
	_talks[who] = count + 1
	_play(talks[count % talks.size()], Callable(), choices, folk.get(who))

func _speaker(who: String) -> Node2D:
	var below := tunnels.speaker(who) if area == "tunnels" else null
	if below != null:
		return below
	if area == "quay" and quay.speaker(who) != null:
		return quay.speaker(who)
	match who:
		"You", "Voice": return player
		"Donat": return party_donat
		"Opto": return party_opto
		"Fencing Master": return folk["master"]
		"Pirate": return fight.foes[0] if not fight.foes.is_empty() and is_instance_valid(fight.foes[0]) else null
		"Smith" when area == "hall": return helpers[0]
		"Hank", "Raja", "Žeravica", "BugBeard":
			for foe in fight.foes:
				if is_instance_valid(foe) and String(foe.enemy_id).ends_with(who.to_lower().replace("ž", "z")):
					return foe
			return _boss_picture if is_instance_valid(_boss_picture) else null
	return folk.get(who.to_lower())

## Plays [speaker, text] pairs; `talker` is who a name shared by several stands for.
func _play(pairs: Array, finished: Callable = Callable(), choices: Array = [], talker: Node2D = null) -> void:
	var ui := _ui()
	if ui == null:
		if finished.is_valid():
			finished.call()
		return
	_scene_on = true
	var lines: Array = pairs.map(func(pair: Array) -> Dictionary:
		var focus := _speaker(String(pair[0]))
		if talker is DijkhavenWorld.Townsman and (talker as DijkhavenWorld.Townsman).display_name == String(pair[0]):
			focus = talker
		return {"speaker": pair[0], "text": pair[1], "focus": focus})
	ui.play_scene(lines, func() -> void:
		_scene_on = false
		if finished.is_valid():
			finished.call(), choices)

## Fades to dark, calls `change`, fades back and calls `then`.
func _cut(change: Callable, then: Callable) -> void:
	_scene_on = true
	var tween := create_tween()
	tween.tween_property(_shade, "color:a", 1.0, 0.35)
	tween.tween_callback(change)
	tween.tween_interval(0.25)
	tween.tween_property(_shade, "color:a", 0.0, 0.35)
	tween.tween_callback(func() -> void:
		_scene_on = false
		then.call())

## Until BugBeard is beaten: the swarm over the harbour, stray locusts over the grey fields, and the smoke of the farm.
class SiegeSky extends Node2D:
	const FARM := [Vector2(952, 752), Vector2(1046, 724), Vector2(1010, 814)]
	var world: TouchWorld
	var t := 0.0
	var _shown := Rect2()

	func _process(delta: float) -> void:
		t += delta
		visible = world.area == "touch" and not world.top.done()
		if visible:
			queue_redraw()

	func _at(concept_at: Vector2) -> Vector2:
		return world.marker("touch_rect_origin") + concept_at * TouchWorld.K

	func _draw() -> void:
		if world._camera == null:
			return
		var view := get_viewport_rect().size / world._camera.zoom
		_shown = Rect2(world._camera.get_screen_center_position() - view / 2.0, view).grow(60.0)
		_swarm(_at(Vector2(1070, 400)), Vector2(210, 90), 420, 1.0)
		_swarm(_at(Vector2(930, 380)), Vector2(130, 170), 50, 2.7)
		for i in FARM.size():
			_smoke(_at(FARM[i]), i)

	## Each locust flies its own closed curve round `middle`.
	func _swarm(middle: Vector2, spread: Vector2, count: int, seed_at: float) -> void:
		if not _shown.intersects(Rect2(middle - spread, spread * 2.0)):
			return
		for i in count:
			var a := i * 2.39996 + seed_at
			var far := sqrt(float(i) / count)
			var at := middle + Vector2(cos(a + t * (0.5 + 0.2 * sin(i))) * spread.x * far, sin(a * 1.3 + t * (0.7 + 0.2 * cos(i))) * spread.y * far) + Vector2(sin(t * 3.0 + i), cos(t * 4.0 + i)) * 4.0
			if not _shown.has_point(at):
				continue
			at = at.round()
			draw_rect(Rect2(at, Vector2(2, 1)), Color("2a2430"))
			if int(t * 16.0 + i) % 2:
				draw_rect(Rect2(at + Vector2(0, -1), Vector2(2, 1)), Color(0.75, 0.86, 0.5, 0.8))

	func _smoke(at: Vector2, which: int) -> void:
		if not _shown.intersects(Rect2(at - Vector2(60, 170), Vector2(160, 190))):
			return
		for i in 11:
			var age := fmod(t * 0.22 + i / 11.0 + which * 0.31, 1.0)
			var puff := (at + Vector2(age * 46.0 + sin(age * 7.0 + i) * 5.0, -age * 150.0)).round()
			draw_circle(puff, roundf(4.0 + age * 15.0), Color(0.24, 0.2, 0.26, 0.42 * (1.0 - age)))
		for i in 5:
			var age := fmod(t * 0.9 + i * 0.2, 1.0)
			draw_rect(Rect2((at + Vector2(-14 + i * 7 + sin(t * 5.0 + i) * 2.0, 10.0 - age * 34.0)).round(), Vector2(2, 2)), Color(1.0, 0.75 - age * 0.4, 0.25, 1.0 - age))
