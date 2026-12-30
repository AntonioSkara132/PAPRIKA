class_name DijkhavenJobs
extends Node

## Part 2 of the Dijkhaven chapter (docs/story/after_the_flagship.md, "The chapter plan"): the
## city's five jobs, done in any order once the party is through the West Gate. DijkhavenWorld
## hands its talks, spots, the party's targets, the knockout rule and the player's body (in the
## clog boat) to this node first.
##
## - Mill Lane: the miller's sails are stuck; locusts have got into the mill. Two waves come out
##   of the door into the lane. The gears are packed with dead locusts. Then the sails turn.
## - The harbour: two of BugBeard's men, passing for sailors, take a "deck fee" from the dockers.
##   Talk them down (one bluff works), beat one at darts, or fight them and their locusts.
## - The Wet Duck's duck: row after Mevrouw in the clog boat (the boat floats on
##   maps/dijkhaven_canals.json) to the sea locks, where she quacks at a Krizman's shimmer.
## - The chapel: Griet lays flowers for the Senators, Sander kicks them into the canal. Opto,
##   a Senator's son, settles it. No fight.
## - Captain Kroon: the Krizmani have told her to find the smuggler of engine parts, who is
##   Joost. The Krizmani are the Republic's agents and outrank her police, so handing them to her
##   is not a choice. Give Joost up (he gets out through the tavern's window and hides in the
##   Lasta's hold with Veki), plant the winding Joost gives on BugBeard's men, or take her up the
##   town hall tower to the Krizmani's lookout, where she reads what they wrote about her.
##
## Any three jobs (after Joost) open the engine works: WORKS_FLAG. Each job also sets a flag for
## how it makes the night of the coil easier (NIGHT_FLAGS; Kroon's depends on the way chosen).
## Fights are not saved: a load, or a knockout in the mill, starts them again from the door; a
## knockout in the harbour leaves the sailors on the deck and the job open.

const JOBS := ["mill", "harbour", "duck", "chapel", "kroon"]
const JOB_NAMES := {"mill": "Mill Lane", "harbour": "the harbour", "duck": "the Wet Duck's duck", "chapel": "the chapel", "kroon": "Captain Kroon"}
const JOBS_FOR_WORKS := 3
const WORKS_FLAG := "dijkhaven_works_open"
const COIL_TAKEN_FLAG := "dijkhaven_coil_taken"
const COIL_INSTALLED_FLAG := "dijkhaven_coil_installed"
const BLOCKADE_FLAG := "dijkhaven_navy_blockade"
## How a job helps on the night of the coil (part 3 reads these).
## smoke: the miller's smoke pots against BugBeard's swarm. crane: the dockers lift the party over
## the works wall. duck: Mevrouw quacks where a Krizman is. rounds: Sander knows the works
## guards' rounds and the coal door that sticks. pass: Kroon's pass opens the works gate.
## police: Kroon's men walk the dyke all night, so the Krizmani move round them.
const NIGHT_FLAGS := {"mill": "dijkhaven_night_smoke", "harbour": "dijkhaven_night_crane", "duck": "dijkhaven_night_duck",
	"chapel": "dijkhaven_night_rounds", "kroon_joost": "dijkhaven_night_pass", "kroon_framed": "dijkhaven_night_pass",
	"kroon_krizmani": "dijkhaven_night_police"}
const MILL_ASKED := "dijkhaven_mill_asked"
const HARBOUR_ASKED := "dijkhaven_harbour_asked"
const DUCK_ASKED := "dijkhaven_duck_asked"
const DUCK_FOUND := "dijkhaven_duck_found"
const GRIET_HEARD := "dijkhaven_chapel_griet"
const SANDER_HEARD := "dijkhaven_chapel_sander"
const KROON_ASKED := "dijkhaven_kroon_asked"
const WINDING := "dijkhaven_kroon_winding"
const PLANTED := "dijkhaven_kroon_planted"
const JOOST_HIDING := "dijkhaven_joost_hiding"
## After the works open: Joost (or Kroon, when Joost hides at the Lasta) says men in grey coats
## have been asking about four foreigners. The Krizmani know the squad is in the city.
const WARNED_FLAG := "dijkhaven_foreigners_asked"
const JOBS_ART := "res://assets/art/dijkhaven/jobs/%s.png"
const CANALS := "res://maps/dijkhaven_canals.json"
const SHIMMER_ART := "res://assets/art/krizmani/blade_unseen.png"

## The locusts that come out of the mill door, a wave at a time.
const MILL_WAVES := [7, 5]
const HARBOUR_FOES := [["bugbeard_blade", "pirate_blade", "dijk_sailor_1_at"], ["bugbeard_harpoon", "pirate_hat", "dijk_sailor_2_at"],
	["bugbeard_hook", "pirate_hook", "dijk_sailor_3_at"]]
const HARBOUR_LOCUSTS := 3
const BOAT_SPEED := 70.0
const DUCK_SPEED := 46.0
## Farther than this from Mevrouw for LOSE_SECONDS and she is gone.
const LOSE_DISTANCE := 190.0
const LOSE_SECONDS := 1.5
const SAIL_FPS := 7.0
## Where the shimmer climbs the lock tower, in the city's pixels.
const SHIMMER_FROM := Vector2(1066, 150)
const SHIMMER_TO := Vector2(1066, 74)

# ---------- the lines ----------

const MILL_ASK := [
	["Miller", "Don't stand under the sails. They haven't turned for three days, and when they do, they'll do it all at once."],
	["Miller", "Something's got into my mill. Hear it? Ticking. Hundreds of them. I opened the door this morning and a locust the size of my cat was sitting on the flour sacks, looking at me."],
	["Opto", "What did you do?"],
	["Miller", "I shut the door and said sorry. If you're going in, take a broom. If you come out again, there's flour in it for you."],
	["Donat", "We'll go in. Keep the cat away."],
]
const MILL_OPEN := [
	["", "The door opens an inch. The ticking stops. Then the whole mill comes out at you."],
]
const MILL_WAVE := [
	["", "The door bangs open again. There are more of them."],
]
const MILL_LOST := [
	["", "You come round on the flour sacks with the miller fanning you with his cap. The locusts have gone back inside to wait."],
	["Donat", "Again. Slower this time."],
]
const MILL_WON := [
	["", "The last locust goes down in a puff of flour. Inside, the great gears are packed solid with dead ones, crushed between the teeth."],
	["Miller", "They ate the grease. Then they got into the gears to eat the rest, and the gears ate them. Nobody won."],
	["", "Donat picks one of the dead locusts out of the teeth, turns it over, and puts it in his pocket. He says nothing."],
	["Opto", "Donat?"],
	["Donat", "Nothing. Get the gears clean."],
	["", "Half an hour later the sails creak, shiver, and begin to turn. All of Mill Lane comes out to look."],
	["Miller", "Here. Smoke pots. I light them when the bees get ideas. If those things come back, they'll hate smoke more than they hate millers."],
]
const MILL_AFTER := [
	["", "The sails go round, slow and steady. Every time one passes the door, the miller waves at it."],
]
const MILLER_TALKS := [
	[["Miller", "Listen to her. That's the sound of bread."]],
	[["Miller", "Two more in the flour this morning. Dead, thank goodness. Where do they come from? Locusts can't swim."]],
]
const MILLER_WAITING := [["Miller", "Mind the door. They're listening."]]

const HARBOUR_ASK := [
	["Dock foreman", "Cheese buyers? Then buy your cheese and go. The harbour's bad for business this week."],
	["You", "Why?"],
	["Dock foreman", "Those two. Sailors, they say. No ship. They sit on my deck, and every docker who walks past pays them a coin to go on walking. The ones who didn't pay went in the canal."],
	["Dock foreman", "Captain Kroon? She'd come. They'd smile at her, and the next day they'd be back, and less friendly."],
	["Opto", "We could talk to them."],
	["Dock foreman", "Talk to them, throw darts with them, throw them in the water. I don't mind which, as long as they go. Do that and my crane owes you one."],
]
const FOREMAN_WAITING := [["Dock foreman", "They're still on my deck. I can see them from here. They can see me."]]
const FOREMAN_TALKS := [
	[["Dock foreman", "The crane's oiled and the dockers are back. Any wall you like."]],
	[["Dock foreman", "Those sailors never paid for their beer at the Duck either. Ask the innkeeper. There's a list."]],
]
const SAILOR_FEE := [["Sailor", "Cheese buyers. Everybody who stands on this deck pays the deck fee. It's new. We invented it."]]
const SAILOR_AGAIN := [["Sailor", "Well? The deck fee won't pay itself."]]
const TALK_DOWN := [
	["You", "You're not sailors."],
	["Sailor", "We sail. On land, mostly. What's it to you?"],
]
## The bluffs: [button, lines, whether it works].
const BLUFFS := [
	["\"Captain Kroon is watching this deck.\"", [["You", "Captain Kroon is watching this deck."], ["Sailor", "Kroon counts cheeses. Let her count us. (They both laugh.)"]], false],
	["\"Your captain sent us. He wants you back.\"", [["You", "Your captain sent us. He wants you back on board."], ["Sailor", "The captain doesn't send people. He comes himself. (He looks at the sky, then quickly away from it.) Nice try."]], false],
	["\"Your quick friend was asking about you.\"", [
		["You", "That quick friend you're looking for. He was at the West Gate this morning, with friends of his. Asking about two sailors."],
		["", "The two of them look at each other. A locust climbs out of a collar and nobody puts it back."],
		["Sailor", "Asking what?"],
		["Donat", "Where you sleep."],
		["Sailor", "We've been meaning to see the countryside. Lovely, the countryside. Very flat."]], true],
]
const DARTS_OFFER := [
	["You", "Darts. If I win, you leave the harbour."],
	["Sailor", "And if I win, you pay the deck fee for a year. In cheese."],
]
const DARTS_QUIPS := {"win": "The board's wet. Sea air. Fine, a deal's a deal.", "lose": "Sea legs, steady hand. That's a year of cheese, cheese buyer.",
	"draw": "A draw. Nobody leaves, nobody pays."}
const DARTS_WON := [["Sailor", "We were leaving anyway. This whole harbour smells of cheese."]]
const DARTS_LOST := [
	["Sailor", "Come back when you've practised. Bring the cheese."],
	["Donat", "(Quietly.) We're not paying anybody in cheese."],
]
const DARTS_LEFT := [["Sailor", "Running off? The fee's doubled."]]
const FIGHT_OFFER := [
	["You", "Get off the deck."],
	["Sailor", "(He opens a jar. Something inside it ticks.) Make us."],
]
const HARBOUR_FOUGHT := [
	["", "The last of them goes off the end of the pier and swims for it, with a locust riding on his head."],
	["Dock foreman", "(From behind a barrel.) I'd have helped. My back."],
]
const HARBOUR_LOST := [
	["", "You wake up on the deck with a wet rope under your head. The sailors are back on their crates, counting coins."],
	["Sailor", "Deck fee's gone up."],
]
const HARBOUR_DONE := [
	["Dock foreman", "Gone! The dockers will sing tonight. Badly, but they'll sing."],
	["Dock foreman", "I said my crane owes you one. She'll lift a cart of cheese over a house. Or a cart of anything over a wall, if somebody asks nicely at night. (He winks. It takes his whole face.)"],
	["Donat", "We might ask nicely."],
]

const DUCK_ASK := [
	["Innkeeper", "You've got a kind face. Kinder than his. (Donat.) Our duck's gone. Mevrouw. Brown and white, very proud, crusts at seven every evening on the deck. Since Tuesday, nothing."],
	["Innkeeper", "The barge people say they've seen her, swimming up the canals towards the sea, very fast. Like a duck with an appointment."],
	["Innkeeper", "Take the clog boat at the end of the deck. Bring her back and your beer's on the house. Not his. (Donat.) Yours."],
	["Donat", "I'm not getting into a shoe."],
	["Opto", "I'll hold your beer."],
]
const DUCK_WAITING := [["Innkeeper", "The clog boat's at the end of the deck. She'll be somewhere wet. She always is."]]
const BOARD_LINES := [
	["", "The clog boat rocks, takes your weight, and thinks about it. Donat and Opto stay on the deck."],
	["Opto", "There! By the steps. She's going!"],
]
const BOAT_HINT := "Row after Mevrouw with the arrow keys. Don't let her out of sight."
const DUCK_LOST := [
	["", "Mevrouw turns a corner, and when you get there she's gone. You row back to the tavern feeling foolish."],
	["Donat", "Was the duck faster than you, or the shoe?"],
]
const DUCK_LOCKS := [
	["", "At the foot of the sea locks Mevrouw stops, flaps up onto a beam and starts quacking at the lock tower, loud and furious."],
	["", "Something on the tower wall moves. Not a man: the shape of a man, cut out of the air, sliding up over the stones like heat over a road."],
	["", "It reaches the top and is gone. Mevrouw stops quacking, smooths her feathers, and lets you pick her up as if nothing has happened."],
]
const DUCK_BACK := [
	["Opto", "(When you've told them.) She can smell them. The duck can smell a Krizman."],
	["Donat", "Then she's the best soldier in this city. Take her to the innkeeper."],
]
const DUCK_HOME := [
	["Innkeeper", "Mevrouw! (The duck allows herself to be kissed.) Where was she?"],
	["You", "At the sea locks. Shouting at a wall."],
	["Innkeeper", "She does that. Last winter she shouted at the tax collector for an hour. Good judge of character, my duck."],
	["Innkeeper", "Your beer's on the house. And if she starts shouting at something one night, I'll send the boy round to tell you where."],
]
const MEVROUW_LOOK := [["", "Mevrouw sits on the deck with her crusts and keeps one eye on the lock towers."]]

const GRIET_LINES := [
	["Griet", "Mind the flowers. (She is laying them out again, one by one, on the chapel step.) White tulips for the Senators. Every Thursday since the Fall."],
	["Griet", "My Willem was in the Senate Guard. He went to the capital the day it fell and he didn't come back. Somebody has to say thank you, so I do."],
	["Griet", "And every Friday they're in the canal. I know who does it. He knows I know."],
]
const SANDER_LINES := [
	["Sander", "(He doesn't move from the lamp post.) She's told you, has she. Yes, I kick them in the canal."],
	["Sander", "The Senate came for my grandfather when he was sixteen. A war in Breecia nobody here had heard of. They sent back his boots. My gran kept them under the bed for fifty years."],
	["Sander", "So every Thursday she says thank you, and every Friday I say the rest."],
]
const GRIET_WAITING := [["Griet", "Ask him. The one at the lamp post. He likes to talk, when it isn't to me."]]
const SANDER_WAITING := [["Sander", "Ask her why she does it. Then ask me again."]]
const CHAPEL_SETTLE := [
	["", "Opto has been quiet all this while. Now he goes and stands between the step and the lamp post."],
	["Opto", "My father was a Senator."],
	["Griet", "Which one?"],
	["Opto", "It doesn't matter which. He'd have known your Willem's name. He'd have signed the paper that took your grandfather. Both."],
	["Opto", "Put the names on the step. Not the Senators. Willem, and your grandfather, and whoever else there was. Cut them in the stone, if the chapel lets you."],
	["Sander", "...His name was Bas."],
	["", "Griet takes a white tulip out of her basket and holds it out to Sander. After a while, he takes it."],
	["Donat", "(Low, to Opto, as you walk away.) Don't tell people whose son you are. Not in this city. Not this week."],
	["Opto", "I didn't say which one."],
	["Sander", "(He catches you up.) I stoke the furnaces at the engine works, nights. The guards go round every quarter of an hour, and the back door by the coal sticks. A good kick and it opens. I'm only telling you because I like kicking things."],
]
const GRIET_AFTER := [[["Griet", "Willem and Bas. The stonecutter comes on Monday. He says two names is cheap and I should think of more."]]]
const SANDER_AFTER := [[["Sander", "Quarter of an hour, and the coal door. I never told you."]]]
const CHAPEL_LOOK := [["", "White tulips on the step, and next to them, chalked for the stonecutter: WILLEM. BAS."]]

const KROON_ASK := [
	["Kroon", "Ah. My cheese buyers. Walk with me. (She takes you three steps away from her guards.)"],
	["Kroon", "Engine parts are leaving my city. Windings, valves, once a whole coil, a little at a time. The grey gentlemen say it's a smuggler, and they've told me to find him by the end of the week."],
	["Kroon", "Told me. In my own city. They didn't sign my book, and now they give me orders."],
	["Kroon", "You're buyers. You go into back rooms my uniforms never see. If you hear who it is, tell me first. Before they hear it."],
	["Donat", "(When she has gone back to her gate.) She means Joost."],
	["Opto", "She doesn't know it's Joost."],
	["Donat", "Not yet."],
]
const KROON_WAITING := [["Kroon", "Anything? The grey gentlemen ask me every morning, very politely. I'd rather they shouted."]]
const JOOST_HUNTED := [
	["You", "Captain Kroon is looking for a smuggler. Engine parts."],
	["Joost", "(He doesn't stop smiling. He does stop chewing.) Is she. And who asked her to?"],
	["Opto", "The grey gentlemen."],
	["Joost", "Then it isn't Kroon who'll come for me. Kroon would arrest me and feed me. The other ones don't feed anybody."],
	["Joost", "(He takes a copper winding out of a cheese and puts it on the table.) The last of it. Do what you like with it. Give it to her with my name, or with somebody else's. I won't ask which."],
	["Donat", "Those sailors in the harbour keep a rowing boat under the pier, with no name on it. A winding could be in a boat like that."],
	["Opto", "Or we show Kroon the hooded statue on the town hall roof. Let her see who's really in her city."],
	["Joost", "Or you give her me. She'd give you a pass to anywhere. (He laughs. Not all of him laughs.)"],
]
const PLANT_LINES := [
	["", "Under the pier, tied to a post where nobody on the deck can see it, there's a rowing boat with no name. You push the copper winding under a coil of rope in the bottom."],
	["Donat", "Not too far under. Kroon has to find it."],
]
const KROON_WHO := [["Kroon", "Well? Who is my smuggler?"]]
const KROON_JOOST := [
	["You", "Joost. The cheese man at the Wet Duck."],
	["Kroon", "(She looks at you for a long time.) Joost. Who gives every child on the quay a cheese rind on Sundays."],
	["Kroon", "Very well. Thank you. I'll write it down."],
	["", "Kroon's men go into the Wet Duck at a run. They find Joost's chair still warm, a cheese with a slice out of it, and the round window wide open over the canal."],
	["Kroon", "(Back at the gate.) Out through the window. Somebody warned him, or he's quicker than he looks. Either way he's out of my hands now. The grey gentlemen can fish for him."],
	["Kroon", "Here. (A brass pass, stamped.) It opens any door the police keep. You earned it, I suppose."],
]
const KROON_FRAMED := [
	["You", "Look in the sailors' rowing boat, under the harbour pier."],
	["", "Kroon goes herself. She comes back with the copper winding wrapped in her handkerchief, and sand on her knees."],
	["Kroon", "A boat with no name, sailors with no ship. (She turns the winding over.) They say they've never seen it. They would say that."],
	["Kroon", "It will do for the grey gentlemen. It will have to. The hunt is closed. (She writes it down.)"],
	["Kroon", "And this. (A brass pass, stamped.) It opens any door the police keep. Use it kindly."],
]
const KROON_TOWER := [
	["You", "Come up the town hall tower with us. There's something you should see."],
	["", "The tower stairs are narrow, and Kroon climbs them faster than Donat. At the top, where the town guard saw a hooded statue, there is no statue."],
	["", "There's a mat, a spyglass on a stand pointed at the West Gate, and a folder under a stone. Inside: a copy of Kroon's own gate book, page by page, in another hand."],
	["Kroon", "(She turns the pages.) My book. Every name. Copied. (She turns another.) And this."],
	["", "A note, in a neat grey hand: KROON. Loyal to the old Republic. Sentimental. Use her to find the smuggler; after that she is not needed."],
	["", "For a while Kroon says nothing at all."],
	["Kroon", "I can't arrest them. Nobody can. They carry papers from higher up than anybody I've ever met. But this is still my city."],
	["Kroon", "The smuggler has left Dijkhaven. That's what I'll tell them. I'm quite sure of it. (She puts the folder back exactly where it was, under the stone.)"],
	["Kroon", "And from tonight my men walk the dyke all night, every night. If anybody grey wants to move about after dark, he'll have to do it round my police."],
	["Donat", "(On the stairs down.) Good woman. Shame about the side she's on."],
	["Opto", "Which side is that?"],
	["Donat", "Ask me next week."],
]
const JOOST_LASTA_TALKS := [
	[["Joost", "(He is sitting in the Lasta's hold, wet to the waist, eating his own cheese.) Don't. I know. Veki says I stay here till you leave, and then I leave with you. I'm going where she goes. Not where you go."]],
	[["Joost", "Fifty-two years old, and wet socks. Because of cheese buyers."]],
	[["Joost", "Get your coil. I'll sit here and not be grateful."]],
]
const VEKI_JOOST := [["Veki", "He came over the dyke wet through and swearing. I've put him in the hold. Don't look at him; he's sulking."]]
const WORKS_OPEN_LINES := [
	["", "Word goes round Dijkhaven the way water does, under doors. By evening everybody knows the cheese buyers, and half of them owe you something."],
	["Engineer", "(Out of the engine works, wiping oil off both hands.) Half the city says you're all right. I don't care what the poster says; I care what the miller says."],
	["Engineer", "Come round tomorrow night. The coil that fits your ship is on the third bench, and I'll be looking the other way."],
	["Donat", "Tomorrow night, then."],
	["Opto", "Do we get hats now?"],
]
const JOOST_WARNING := [
	["Joost", "(He waves you over, and for once he isn't smiling.) Sit. Not there. Here, with your back to the wall."],
	["Joost", "Two men were in here at noon. Grey coats, good boots, nobody's cousin. They bought one beer between them and didn't drink it."],
	["Joost", "They asked about four foreigners. A big man who doesn't like being looked at. A young one with good manners. A woman with a ship that's lost an engine. And a fourth one they couldn't describe at all. That's the one they wanted most."],
	["Joost", "The innkeeper said she hadn't seen anybody. She lies well, for a woman who cries at weddings."],
]
const JOOST_WARNING_DUCK := ["Joost", "And Mevrouw stood on the deck and shouted at them the whole time. The innkeeper says she's never done that to a customer."]
const JOOST_WARNING_END := [
	["Donat", "Grey coats. (He looks at Opto, not at Joost.)"],
	["Opto", "They couldn't describe the fourth one. (To you.) That's you."],
	["Joost", "Get your coil tomorrow night and go. I've liked having you here, and I'd like to go on having a tavern."],
]
const KROON_WARNING := [
	["Kroon", "(She waits until her guards can't hear.) Two men came through my gate this morning. Grey coats. They read my gate book without asking, and showed me papers I'm not allowed to read."],
	["Kroon", "Then they asked my guards about four foreigners. A big man, a boy, a woman with a broken ship, and a fourth they had no description for."],
	["Kroon", "My book says cheese buyers and a pilot. My guards told them so. (She looks at you.) I'd like to know why my cheese buyers are in somebody's report."],
	["Donat", "We buy a lot of cheese."],
	["Kroon", "Whatever you are, be it quickly. Those men don't ask about people they mean to leave alone."],
]
const ENGINEER_AFTER := [[["Engineer", "Third bench. Tomorrow night. I'll be looking at the ceiling."]]]
const WORKS_LOOK := [["", "The big doors are still shut. But the works guard nods at you now, the way people nod at a neighbour."]]
const COIL_GET_LINES := [
	["Engineer", "Third bench. There. Take it quickly. It weighs more than it looks."],
	["You", "We have it. Back to the Lasta."],
	["Donat", "Nobody carries a Navy coil through a city. Wrap it and move."],
]
const COIL_INSTALL_LINES := [
	["Veki", "Put it here. No, hold the light. The old coil comes out, the new one goes in."],
	["Veki", "There. She's got power again. Tell me when you're ready to leave."],
]
const COIL_DEPART_LINES := [
	["You", "We're ready. Take us out of here."],
	["Veki", "Hold on. I'm starting the port engine."],
	["", "The Coil gives one small, bright click."],
	["", "White light bursts from the Lasta’s engine room. The ship drops back onto the quay, and the port engine goes quiet."],
	["Donat", "Everybody alive? Say it. Now."],
	["Opto", "Alive. My ears aren't, but I'm alive."],
	["Donat", "Alive."],
	["You", "Alive."],
	["", "Nobody answers from the engine room. Smoke pours out of its hatch."],
	["Donat", "Veki!"],
	["", "Donat goes in through the smoke and carries Veki out. She is badly burned, and she doesn't wake up."],
	["Opto", "She's breathing. Only just. Somebody help her!"],
	["Greblo", "Lastans! Listen carefully. The Republican Navy surrounds Dijkhaven. Every ship in the city has been disabled. If you do not surrender, the Navy will bombard the whole city."],
	["Greblo", "My medics will take the engineer. She'll live, if she reaches a hospital tonight."],
	["", "Two Krizmani lift Veki onto a stretcher and carry her away into the dark."],
	["Donat", "The Krizmani did this. They put the bomb in the Coil and cut every way out."],
]
## Who gives the jobs: [name, sprite, tool, the marker they stand at].
const GIVERS := {
	"miller": ["Miller", "miller", "", "miller"],
	"foreman": ["Dock foreman", "foreman", "", "foreman"],
	"griet": ["Griet", "griet", "basket", "griet"],
	"sander": ["Sander", "sander", "", "sander"],
	"joost_lasta": ["Joost", "joost", "", "joost_hide"],
}

var world: DijkhavenWorld
## "", "mill", "harbour", or one of MasnicaGame's ("masnica_trap", "masnica").
var fight := ""
var foes: Array[Enemy] = []
var riding := false
var sails: Sprite2D
var mevrouw: Sprite2D
var moored_boat: Sprite2D
var boat: Sprite2D
var shimmer: Sprite2D

var _sail_frames: Array[Texture2D] = []
var _sail_time := 0.0
var _wave := 0
var _spawned := 0
var _fight_held := false
var _fight_ending := false
var _saved_bodies: Dictionary = {}
var _origin := Vector2.ZERO
var _cell := 4
var _water: Array = []
var _bridges: Array[Rect2] = []
var _route := PackedVector2Array()
var _boat_start := Vector2.ZERO
var _duck_next := 0
var _lost_for := 0.0
var _ride_over := false
var _veki_told := false
var _game_layer: CanvasLayer

func setup(owner_world: DijkhavenWorld) -> void:
	world = owner_world
	name = "Jobs"
	process_physics_priority = ArenaTeams.SLOT_START - 50
	_origin = world.marker("dijk_rect_origin")
	_load_canals()
	for id: String in GIVERS:
		var info: Array = GIVERS[id]
		world._spawn_townsman(id, [info[0], info[1], info[2], [info[3]], []], "dijk_%s_at")
	world._spot("boat", "Get into the clog boat", "dijk_boat_at")
	world._spot("plant", "Hide the winding in the rowing boat", "dijk_plant_at")
	world._spot("mevrouw", "Say hello to Mevrouw", "dijk_duck_home_at")
	for k in 12:
		_sail_frames.append(load(JOBS_ART % ("mill_sails_%02d" % k)))
	# Over Mill Lane's mill (prop dijk_prop_15, drawn without sails), one step in front of it.
	sails = _figure(_sail_frames[0], _origin + Vector2(426, 143), 100 + int(_origin.y) + 284 + 1, false)
	moored_boat = _figure(load(JOBS_ART % "clog_boat"), _boat_start + Vector2(-17, -14), 0, false)
	mevrouw = _figure(load(JOBS_ART % "mevrouw"), Vector2.ZERO, 0, true)
	boat = Sprite2D.new()
	boat.name = "ClogBoat"
	boat.texture = moored_boat.texture
	boat.centered = false
	boat.z_index = 1
	boat.visible = false
	shimmer = _figure(load(SHIMMER_ART), Vector2.ZERO, 100 + int(_origin.y) + 200, true)
	shimmer.visible = false
	_game_layer = CanvasLayer.new()
	_game_layer.name = "BarGames"
	_game_layer.layer = 1001
	add_child(_game_layer)
	GameState.health_changed.connect(_on_health_changed)
	world.party.everyone_down.connect(_on_everyone_down)
	sync()

func _figure(texture: Texture2D, at: Vector2, z: int, feet: bool) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.centered = false
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if feet:
		sprite.offset = Vector2(-texture.get_width() / 2.0, -texture.get_height())
	sprite.position = at
	sprite.z_index = z if z != 0 else 100 + int(at.y + texture.get_height())
	world.actors_root.add_child(sprite)
	return sprite

func _load_canals() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CANALS))
	_cell = int(data["cell"])
	_water = data["water"]
	for rect: Array in data["bridges"]:
		_bridges.append(Rect2(_origin + Vector2(rect[0], rect[1]), Vector2(rect[2], rect[3])))
	for point: Array in data["route"]:
		_route.append(_origin + Vector2(point[0], point[1]))
	_boat_start = _origin + Vector2(data["start"][0], data["start"][1])

func has(id: String) -> bool:
	return world.has_flag(id)

func job_flag(job: String) -> String:
	return "dijkhaven_job_" + job

func done(job: String) -> bool:
	return has(job_flag(job))

func done_count() -> int:
	return JOBS.filter(func(job: String) -> bool: return done(job)).size()

func _folk(id: String) -> Node2D:
	return world.folk.get(id)

## Who and what is where, from the flags.
func sync() -> void:
	if world.presents != null and world.presents.done():
		world.spots["works"].text = "Take the coil from the engine works" if not has(COIL_TAKEN_FLAG) else "Look at the engine works"
	var calm := fight == "" and not riding
	for id in ["sailor_1", "sailor_2"]:
		if _folk(id) != null:
			_folk(id).visible = not done("harbour") and fight != "harbour"
	if _folk("joost") != null:
		_folk("joost").visible = not has(JOOST_HIDING)
	_folk("joost_lasta").visible = has(JOOST_HIDING)
	var mill_spot: DijkhavenWorld.Spot = world.spots["mill"]
	mill_spot.text = "Open the mill door" if has(MILL_ASKED) and not done("mill") else "Look at the mill"
	world.spots["boat"].visible = calm and has(DUCK_ASKED) and not has(DUCK_FOUND)
	world.spots["plant"].visible = has(WINDING) and not has(PLANTED) and not done("kroon")
	world.spots["mevrouw"].visible = calm and has(DUCK_FOUND)
	moored_boat.visible = not riding
	if not riding:
		mevrouw.visible = has(DUCK_FOUND)
		mevrouw.position = world.marker("dijk_duck_home_at")
		mevrouw.flip_h = false
		mevrouw.modulate.a = 1.0
		mevrouw.z_index = 100 + int(mevrouw.position.y)
	if not done("mill"):
		sails.texture = _sail_frames[0]
	if world.presents != null:
		world.presents.sync()

## Everything back to rest after a load: no fight, no boat.
func reset() -> void:
	_end_fight()
	_end_ride(false)
	sync()

func _process(delta: float) -> void:
	if sails == null:
		return
	_sail_time += delta
	if done("mill"):
		sails.texture = _sail_frames[int(_sail_time * SAIL_FPS) % _sail_frames.size()]
	else:
		# The stuck sails shiver in the wind: now and then a step back and forth.
		var beat := fmod(_sail_time, 4.0)
		sails.texture = _sail_frames[11 if beat > 3.7 and beat < 3.85 else (1 if beat >= 3.85 else 0)]

# ---------- status ----------

func status_text() -> String:
	var hints: Array[String] = []
	for job: String in JOBS:
		if not done(job):
			hints.append(_hint(job))
	if has(WORKS_FLAG):
		var text := "The engine works are open to you: the coil is on the third bench, at night."
		if not has(WARNED_FLAG):
			text += " Captain Kroon at the West Gate wants a word." if has(JOOST_HIDING) else " Joost wants a word at the Wet Duck."
		else:
			text += " Men in grey coats have been asking about four foreigners. When you're ready, wait for the night at the middle table of De Natte Eend."
		if not hints.is_empty():
			text += " Jobs still open: " + "; ".join(hints) + "."
		return text
	var text := "; ".join(hints)
	return "Help the city: any three jobs open the engine works (%d done). %s." % [done_count(), text.substr(0, 1).to_upper() + text.substr(1)]

func _hint(job: String) -> String:
	match job:
		"mill":
			return "clear the locusts out of the mill in Mill Lane" if has(MILL_ASKED) else "the miller in Mill Lane is worried"
		"harbour":
			return "get the sailors off the harbour deck" if has(HARBOUR_ASKED) else "the dock foreman by the harbour crane has trouble"
		"duck":
			if has(DUCK_FOUND):
				return "bring Mevrouw home to the innkeeper"
			return "follow Mevrouw in the clog boat at the end of the tavern's deck" if has(DUCK_ASKED) else "the Wet Duck has lost its duck"
		"chapel":
			return "somebody keeps kicking the chapel's flowers into the canal"
		_:
			if has(WINDING):
				return "tell Captain Kroon who her smuggler is"
			return "ask Joost about Kroon's smuggler" if has(KROON_ASKED) else "Captain Kroon at the West Gate wants a word"

# ---------- talks and spots, before DijkhavenWorld's own ----------

## True when the talk was a job's (or nothing may be said now).
func talk_to(id: String) -> bool:
	if riding or fight != "":
		return true
	match id:
		"miller":
			if done("mill"):
				world._say_next(id, MILLER_TALKS)
			elif has(MILL_ASKED):
				_play(MILLER_WAITING, Callable(), [], id)
			else:
				_play(MILL_ASK, func() -> void: _step(MILL_ASKED), [], id)
			return true
		"foreman":
			if done("harbour"):
				world._say_next(id, FOREMAN_TALKS)
			elif has(HARBOUR_ASKED):
				_play(FOREMAN_WAITING, Callable(), [], id)
			else:
				_play(HARBOUR_ASK, func() -> void: _step(HARBOUR_ASKED), [], id)
			return true
		"sailor_1", "sailor_2":
			if has(HARBOUR_ASKED) and not done("harbour"):
				harbour_menu(true)
				return true
		"innkeeper":
			if done("duck"):
				return false
			if has(DUCK_FOUND):
				_play(DUCK_HOME, func() -> void: _finish("duck", NIGHT_FLAGS["duck"]), [], id)
			elif has(DUCK_ASKED):
				_play(DUCK_WAITING, Callable(), [], id)
			else:
				_play(DUCK_ASK, func() -> void: _step(DUCK_ASKED), [], id)
			return true
		"griet", "sander":
			chapel(id)
			return true
		"kroon":
			if has(WORKS_FLAG) and not has(WARNED_FLAG) and has(JOOST_HIDING):
				_play(KROON_WARNING, func() -> void: _step(WARNED_FLAG), [], id)
				return true
			if not has(DijkhavenWorld.JOOST_FLAG) or done("kroon"):
				return false
			if not has(KROON_ASKED):
				_play(KROON_ASK, func() -> void: _step(KROON_ASKED), [], id)
			elif has(WINDING):
				kroon_choices()
			else:
				_play(KROON_WAITING, Callable(), [], id)
			return true
		"joost":
			if has(WORKS_FLAG) and not has(WARNED_FLAG):
				_play(joost_warning(), func() -> void: _step(WARNED_FLAG), [], id)
				return true
			if has(KROON_ASKED) and not has(WINDING) and not done("kroon"):
				_play(JOOST_HUNTED, func() -> void: _step(WINDING), [], id)
				return true
		"joost_lasta":
			world._say_next(id, JOOST_LASTA_TALKS)
			return true
		"veki":
			if has(JOOST_HIDING) and not _veki_told:
				_veki_told = true
				_play(VEKI_JOOST, Callable(), [], id)
				return true
		"engineer":
			if has(WORKS_FLAG):
				world.talk_to_engineer(ENGINEER_AFTER)
				return true
	return false

var _coil_departure_status := ""

## Veki keeps the coil handoff separate from the departure attempt.
func talk_coil_to_veki() -> bool:
	if not world.presents.done() or not has(COIL_TAKEN_FLAG) or fight != "" or riding:
		return false
	if has(BLOCKADE_FLAG):
		return false
	elif not has(COIL_INSTALLED_FLAG):
		_play(COIL_INSTALL_LINES, func() -> void: _step(COIL_INSTALLED_FLAG))
	else:
		world.prepare_coil_greblo()
		var lines := COIL_DEPART_LINES.duplicate(true)
		lines[1].append(func() -> void:
			world.lift_lasta()
			_set_coil_departure_status("The Lasta is lifting off."))
		lines[3].append(func() -> void:
			world.blast_lasta()
			_set_coil_departure_status("The port engine has blown. The Lasta cannot fly."))
		lines[12].append(world.show_coil_greblo)
		lines[14].append(func() -> void: world.veki.visible = false)
		_set_coil_departure_status("Veki is preparing to depart.")
		_play(lines, func() -> void:
			world.settle_lasta()
			_coil_departure_status = ""
			_step(BLOCKADE_FLAG)
			world.brig.ultimatum())
	return true

## While the Lasta tries to leave (the departure scene is playing).
func coil_departing() -> bool:
	return not _coil_departure_status.is_empty()

func _set_coil_departure_status(text: String) -> void:
	_coil_departure_status = text
	world._refresh_status()

func coil_status() -> String:
	if not _coil_departure_status.is_empty():
		return _coil_departure_status
	if has(COIL_INSTALLED_FLAG):
		return "The coil is fitted. Talk to Veki at the Lasta when you’re ready to leave."
	if has(COIL_TAKEN_FLAG):
		return "Carry the coil to Veki at the Lasta’s landing, west of the West Gate."
	return "Go to the engine works and take the coil from the third bench."

func use_spot(id: String) -> bool:
	if riding or fight != "":
		return true
	match id:
		"mill":
			if done("mill"):
				_play(MILL_AFTER)
				return true
			if has(MILL_ASKED):
				start_mill_fight(false)
				return true
		"boat":
			board()
			return true
		"plant":
			_play(PLANT_LINES, func() -> void: _step(PLANTED))
			return true
		"mevrouw":
			_play(MEVROUW_LOOK)
			return true
		"works":
			if world.presents.done() and has(WORKS_FLAG):
				if not has(COIL_TAKEN_FLAG):
					_play(COIL_GET_LINES, func() -> void: _step(COIL_TAKEN_FLAG))
				else:
					_play([["", "The third bench is empty."]])
				return true
			if has(WORKS_FLAG):
				_play(WORKS_LOOK)
				return true
		"chapel":
			if done("chapel"):
				_play(CHAPEL_LOOK)
				return true
	return false

## Plays lines; `who` is the folk id whose name the lines use, so the camera finds them.
func _play(lines: Array, finished: Callable = Callable(), choices: Array = [], who: String = "") -> void:
	world._play(lines, finished, choices, _folk(who) if who != "" else null)

## A step inside a job: a flag, a save, the status.
func _step(flag: String) -> void:
	world.set_flag(flag)
	sync()
	world._save()
	GameState.notify(world.story_status_text())

func _finish(job: String, night_flag: String) -> void:
	world.set_flag(night_flag)
	world.set_flag(job_flag(job))
	sync()
	world._save()
	if not open_works_if_ready():
		GameState.notify(world.story_status_text())

## Joost's news about the men in grey, with Mevrouw's part when the duck is home.
func joost_warning() -> Array:
	var lines: Array = JOOST_WARNING.duplicate()
	if done("duck"):
		lines.append(JOOST_WARNING_DUCK)
	lines.append_array(JOOST_WARNING_END)
	return lines

## Three jobs done and Joost met: the engine works open (WORKS_OPEN_LINES). True when they did.
func open_works_if_ready() -> bool:
	if has(WORKS_FLAG) or done_count() < JOBS_FOR_WORKS or not has(DijkhavenWorld.JOOST_FLAG):
		return false
	_play(WORKS_OPEN_LINES, func() -> void:
		world.set_flag(WORKS_FLAG)
		world._save()
		GameState.notify(world.story_status_text()), [], "engineer")
	return true

# ---------- the harbour ----------

func harbour_menu(first: bool) -> void:
	var choices: Array = [
		{"label": "Talk them down", "action": func() -> void: _talk_down.call_deferred()},
		{"label": "\"Darts. If I win, you leave.\"", "action": func() -> void: _darts_offer.call_deferred()},
		{"label": "Fight them", "action": func() -> void: _fight_offer.call_deferred()},
		{"label": "Leave them be"},
	]
	_play(SAILOR_FEE if first else SAILOR_AGAIN, Callable(), choices, "sailor_1")

func _talk_down() -> void:
	var choices: Array = []
	for bluff: Array in BLUFFS:
		choices.append({"label": bluff[0], "action": func() -> void: _bluff.call_deferred(bluff)})
	_play(TALK_DOWN, Callable(), choices, "sailor_1")

func _bluff(bluff: Array) -> void:
	var worked: bool = bluff[2]
	_play(bluff[1], func() -> void:
		if worked:
			_harbour_cleared("talk")
		else:
			harbour_menu.call_deferred(false), [], "sailor_1")

func _darts_offer() -> void:
	_play(DARTS_OFFER, func() -> void: open_darts(), [], "sailor_1")

func open_darts() -> DartsGame:
	var game := DartsGame.new()
	game.name = "BarGame"
	game.opponent = "Sailor"
	game.quips = DARTS_QUIPS.duplicate()
	_game_layer.add_child(game)
	game.closed.connect(func() -> void: _darts_closed.call_deferred(game.result))
	return game

func _darts_closed(result: String) -> void:
	if result == "win":
		_play(DARTS_WON, func() -> void: _harbour_cleared("darts"), [], "sailor_1")
	elif result == "":
		_play(DARTS_LEFT, Callable(), [], "sailor_1")
	else:
		_play(DARTS_LOST, Callable(), [], "sailor_1")

func _fight_offer() -> void:
	_play(FIGHT_OFFER, func() -> void: start_harbour_fight(), [], "sailor_1")

## The sailors leave the harbour, by `way` ("talk", "darts", "fight"); then the foreman.
func _harbour_cleared(way: String) -> void:
	world.set_flag("dijkhaven_harbour_" + way)
	world.set_flag(job_flag("harbour"))
	sync()
	_play(HARBOUR_DONE, func() -> void: _finish("harbour", NIGHT_FLAGS["harbour"]), [], "foreman")

# ---------- the chapel ----------

func chapel(id: String) -> void:
	if done("chapel"):
		world._say_next(id, GRIET_AFTER if id == "griet" else SANDER_AFTER)
		return
	var mine := GRIET_HEARD if id == "griet" else SANDER_HEARD
	var other := SANDER_HEARD if id == "griet" else GRIET_HEARD
	if has(mine):
		_play(GRIET_WAITING if id == "griet" else SANDER_WAITING, Callable(), [], id)
		return
	_play(GRIET_LINES if id == "griet" else SANDER_LINES, func() -> void:
		world.set_flag(mine)
		if has(other):
			_play.call_deferred(CHAPEL_SETTLE, func() -> void: _finish("chapel", NIGHT_FLAGS["chapel"]))
		else:
			_step(mine), [], id)

# ---------- Captain Kroon ----------

func kroon_choices() -> void:
	var choices: Array = [{"label": "\"Joost. The cheese man at the Wet Duck.\"", "action": func() -> void: kroon_way.call_deferred("joost")}]
	if has(PLANTED):
		choices.append({"label": "\"Look in the sailors' rowing boat.\"", "action": func() -> void: kroon_way.call_deferred("framed")})
	choices.append({"label": "\"Come up the town hall tower with us.\"", "action": func() -> void: kroon_way.call_deferred("krizmani")})
	choices.append({"label": "\"We don't know yet.\""})
	_play(KROON_WHO, Callable(), choices, "kroon")

## How Kroon's hunt ends: "joost" (given up; he gets away to the Lasta), "framed" (the winding
## in the sailors' boat) or "krizmani" (the lookout on the town hall tower).
func kroon_way(way: String) -> void:
	var lines: Array = KROON_TOWER
	if way == "joost":
		lines = KROON_JOOST
	elif way == "framed":
		lines = KROON_FRAMED
	_play(lines, func() -> void:
		world.set_flag("dijkhaven_kroon_" + way)
		if way == "joost":
			world.set_flag(JOOST_HIDING)
		_finish("kroon", NIGHT_FLAGS["kroon_" + way]), [], "kroon")

# ---------- the fights ----------

func _companions() -> Array[RaidSoldier]:
	var out: Array[RaidSoldier] = []
	for companion in [world.party_donat, world.party_opto]:
		if is_instance_valid(companion) and not (companion == world.party_donat and world.presents != null and world.presents.donat_away()) \
				and not (world.escape != null and world.escape.sits_out(companion)) \
				and not (world.heemob != null and world.heemob.sits_out(companion)):
			out.append(companion)
	return out

func start_mill_fight(again: bool) -> void:
	_begin_fight("mill", world.marker("dijk_mill_at") + Vector2(0, 46))
	_wave = 1
	foes = _spawn_locusts(MILL_WAVES[0], world.marker("dijk_mill_at") + Vector2(0, 8), 30.0)
	_hold_fight(true)
	_play(MILL_LOST if again else MILL_OPEN, func() -> void:
		_hold_fight(false)
		world._refresh_status())

func start_harbour_fight() -> void:
	_begin_fight("harbour", world.marker("dijk_sailor_1_at") + Vector2(-70, -10))
	sync()
	for entry: Array in HARBOUR_FOES:
		_spawned += 1
		var sailor := Enemy.new()
		sailor.configure(String(entry[0]), DijkhavenWorld.PEOPLE % entry[1], world._walkable(world.marker(String(entry[2]))), "story_dijk_%s_%d" % [entry[0], _spawned])
		sailor.relentless = true
		_add_foe(sailor)
		foes.append(sailor)
	foes.append_array(_spawn_locusts(HARBOUR_LOCUSTS, world.marker("dijk_sailor_2_at"), 18.0))
	_hold_fight(true)
	_play([["", "The jar breaks on the deck. Three locusts climb out of it, and then the sailors come."]], func() -> void:
		_hold_fight(false)
		world._refresh_status())

## `heal` and `move` false: the fight starts where everybody stands, with the health they have.
## `heal`: MC back to full health; `revive_all`: the companions too (otherwise only the downed get up).
func _begin_fight(id: String, party_at: Vector2, heal: bool = true, move: bool = true, revive_all: bool = true) -> void:
	_end_fight()
	fight = id
	_fight_ending = false
	if heal:
		GameState.restore_health()
	var cruiser := id.begins_with(CruiserEscape.FIGHT)
	if not cruiser:
		world.party.select(0)
	if move:
		world.move_player(world._walkable(party_at))
	var teams := world.teams
	teams.mc = null if cruiser else world.player
	teams.mc_beaten = false
	if cruiser:
		for body: CharacterBody2D in [world.player, world.party_donat]:
			_save_body(body)
			body.collision_layer = 0
			body.remove_from_group("party_target")
	else:
		_join_team(world.player)
	for companion in _companions():
		if revive_all or companion.down:
			companion.revive(companion.max_health)
		_join_team(companion)
		companion.set_order("attack")

func _spawn_locusts(count: int, around: Vector2, spread: float) -> Array[Enemy]:
	var out: Array[Enemy] = []
	for i in count:
		_spawned += 1
		var locust := Enemy.new()
		var across := -spread + 2.0 * spread * i / maxf(1.0, count - 1.0)
		var at := world._walkable(around + Vector2(across, 6.0 + 10.0 * (i % 2)))
		locust.configure("dijk_locust", JOBS_ART % "locust", at, "story_dijk_locust_%d" % _spawned)
		locust.relentless = true
		_add_foe(locust)
		out.append(locust)
	return out

func _add_foe(foe: Enemy) -> void:
	world.teams.register(foe, 1, true, String(foe.definition.get("name", foe.enemy_id)), foe.enemy_id)
	world.actors_root.add_child(foe)

func _join_team(body: Node2D) -> void:
	if not is_instance_valid(body) or not world.teams.entry_of(body).is_empty():
		return
	_save_body(body as CollisionObject2D)
	world.teams.register(body, 0, false, String(body.name), String(body.name))

func _save_body(body: CollisionObject2D) -> void:
	_saved_bodies[body.get_instance_id()] = {"node": body, "layer": body.collision_layer, "mask": body.collision_mask, "priority": body.process_physics_priority}

## Stops or starts everyone in the fight while a scene plays.
func _hold_fight(on: bool) -> void:
	_fight_held = on
	var nodes: Array = []
	for entry in world.teams.fighters:
		var node = entry["node"]           # may be freed already
		if is_instance_valid(node) and node != world.player:
			nodes.append(node)
	for node in world.actors_root.get_children():
		if node is Enemy or node is Projectile or node is OptoFighter.OptoShield or node.is_in_group(FlagshipAdmin.FX_GROUP):
			nodes.append(node)
	for node in nodes:
		if is_instance_valid(node):
			node.set_physics_process(not on)
			if node is CharacterBody2D:
				(node as CharacterBody2D).velocity = Vector2.ZERO

## Takes the foes away and puts the party's bodies back as they were.
func _end_fight() -> void:
	if world == null:
		return
	for node in world.actors_root.get_children():
		if node is Enemy or node is Projectile or node is OptoFighter.OptoShield or node is SlashArc or node.is_in_group(FlagshipAdmin.FX_GROUP):
			node.queue_free()
	foes.clear()
	if is_instance_valid(world.party_opto):
		world.party_opto.cancel_cast()
	world.teams.clear()
	world.teams.mc = world.player
	for id: int in _saved_bodies:
		var saved: Dictionary = _saved_bodies[id]
		var body: Node2D = saved["node"]
		if not is_instance_valid(body):
			continue
		var collider := body as CollisionObject2D
		if not (body is RaidSoldier and (body as RaidSoldier).down):
			collider.collision_layer = int(saved["layer"])
		collider.collision_mask = int(saved["mask"])
		body.process_physics_priority = int(saved["priority"])
	_saved_bodies.clear()
	for node in [world.player, world.party_donat, world.party_opto]:
		if is_instance_valid(node) and node.is_in_group("damageable") and not node is Enemy:
			node.remove_from_group("damageable")
	for companion in _companions():
		if companion.down:
			companion.revive(companion.max_health)
		companion.set_physics_process(true)
		if companion.order == "attack":
			companion.set_order("follow")
	for node in [world.player, world.party_donat, world.party_opto]:
		if is_instance_valid(node) and not node.is_in_group("party_target"):
			node.add_to_group("party_target")
	_fight_held = false
	_fight_ending = false
	fight = ""

func _standing() -> int:
	var count := 0
	for foe in foes:
		if is_instance_valid(foe) and not foe.is_queued_for_deletion() and foe.health > 0:
			count += 1
	return count

func _physics_process(delta: float) -> void:
	if world == null or world.player == null or get_tree().paused:
		return
	if riding:
		_step_duck(delta)
	if fight == "":
		return
	world.teams.step_shields(delta)
	if _fight_held or _fight_ending:
		return
	world.teams._drop_freed()
	if _standing() > 0:
		return
	if fight == "mill" and _wave < MILL_WAVES.size():
		_wave += 1
		foes.clear()
		foes = _spawn_locusts(MILL_WAVES[_wave - 1], world.marker("dijk_mill_at") + Vector2(0, 8), 30.0)
		_hold_fight(true)
		_play(MILL_WAVE, func() -> void: _hold_fight(false))
		return
	_fight_ending = true
	_fight_won.call_deferred()

func _fight_won() -> void:
	if fight == "":
		return
	_hold_fight(true)
	var which := fight
	if which.begins_with(MasnicaGame.FINALE):
		world.presents.fight_won(which)
	elif which.begins_with(CruiserEscape.FIGHT):
		world.escape.fight_won(which)
	elif which == "mill":
		_play(MILL_WON, func() -> void:
			_end_fight()
			_finish("mill", NIGHT_FLAGS["mill"]), [], "miller")
	else:
		_play(HARBOUR_FOUGHT, func() -> void:
			_end_fight()
			_harbour_cleared("fight"), [], "foreman")

func _on_everyone_down() -> void:
	if not fight.begins_with(CruiserEscape.FIGHT) or _fight_ending:
		return
	_fight_ending = true
	_fight_lost.call_deferred()

func _on_health_changed(health: int, max_health: int) -> void:
	if health > 0 or fight == "" or _fight_ending or fight.begins_with(CruiserEscape.FIGHT):
		return
	GameState.health = 1
	GameState.health_changed.emit.call_deferred(1, max_health)
	_fight_ending = true
	_fight_lost.call_deferred()

func _fight_lost() -> void:
	if fight == "":
		return
	_hold_fight(true)
	if fight.begins_with(MasnicaGame.FINALE):
		world.presents.fight_lost(fight)
		return
	if fight.begins_with(CruiserEscape.FIGHT):
		world.escape.fight_lost(fight)
		return
	if fight == HeemobChapter.FIGHT:
		world.heemob.fight_lost()
		return
	if fight == "mill":
		start_mill_fight(true)
		return
	_end_fight()
	sync()
	GameState.restore_health()
	_play(HARBOUR_LOST, Callable(), [], "sailor_1")

## During a fight a fighter never picks someone of its own team; outside one, nobody.
func nearest_hostile(origin: Vector2, radius: float) -> Enemy:
	if fight == "":
		return null
	var nearest: Enemy
	var best := radius
	for node in get_tree().get_nodes_in_group("damageable"):
		if not node is Enemy or not node.visible or node.is_queued_for_deletion():
			continue
		if world.teams.team_of(node) == 0:
			continue
		var distance := origin.distance_to((node as Node2D).global_position)
		if distance < best:
			nearest = node
			best = distance
	return nearest

# ---------- the clog boat ----------

func wet(at: Vector2) -> bool:
	var local := at - _origin
	var row := int(floorf(local.y / _cell))
	if row < 0 or row >= _water.size():
		return false
	var col := int(floorf(local.x / _cell))
	for span: Array in _water[row]:
		if col >= int(span[0]) and col < int(span[1]):
			return true
	return false

func _under_bridge(at: Vector2) -> bool:
	for rect in _bridges:
		if rect.has_point(at):
			return true
	return false

## Into the clog boat after Mevrouw. Donat and Opto wait on the deck.
func board() -> void:
	if riding or not has(DUCK_ASKED) or has(DUCK_FOUND):
		return
	world.party.select(0)
	world.move_player(world._walkable(world.marker("dijk_boat_at")))
	riding = true
	_ride_over = false
	_duck_next = 1
	_lost_for = 0.0
	for companion in _companions():
		companion.velocity = Vector2.ZERO
		companion.set_physics_process(false)
	var player := world.player
	player.global_position = _boat_start
	player.velocity = Vector2.ZERO
	if boat.get_parent() != player:
		if boat.get_parent() != null:
			boat.get_parent().remove_child(boat)
		player.add_child(boat)
	boat.visible = true
	_face_boat(false)
	mevrouw.position = _route[0] + Vector2(-22, 0)
	mevrouw.visible = true
	sync()
	world._play(BOARD_LINES, func() -> void: GameState.notify(BOAT_HINT))

## The shoe's toe points the way it goes; the player sits in its opening.
func _face_boat(east: bool) -> void:
	boat.flip_h = east
	boat.position = Vector2(-10, -12) if east else Vector2(-24, -12)

## The player's body in the boat: rows on the water, never onto land; dim under the bridges.
func drive(body: Player, delta: float) -> bool:
	if not riding:
		return false
	body.velocity = Vector2.ZERO
	if world._scene_on or body.ui_is_open() or _ride_over:
		return true
	var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var step := input * BOAT_SPEED * delta
	var at := body.global_position
	for candidate: Vector2 in [at + step, at + Vector2(step.x, 0), at + Vector2(0, step.y)]:
		if candidate != at and wet(candidate):
			body.global_position = candidate
			break
	if absf(input.x) > 0.2:
		_face_boat(input.x > 0.0)
	body.modulate.a = 0.45 if _under_bridge(body.global_position) else 1.0
	return true

func _step_duck(delta: float) -> void:
	if world._scene_on or _ride_over or _duck_next >= _route.size():
		return
	var target := _route[_duck_next]
	var gap := target - mevrouw.position
	var move := DUCK_SPEED * delta
	if gap.length() <= move:
		mevrouw.position = target
		_duck_next += 1
		if _duck_next >= _route.size():
			_ride_over = true
			_duck_arrived.call_deferred()
			return
	else:
		mevrouw.position += gap / gap.length() * move
	if absf(gap.x) > 1.0:
		mevrouw.flip_h = gap.x < 0.0
	mevrouw.z_index = 100 + int(mevrouw.position.y)
	mevrouw.modulate.a = 0.45 if _under_bridge(mevrouw.position) else 1.0
	if world.player.global_position.distance_to(mevrouw.position) > LOSE_DISTANCE:
		_lost_for += delta
		if _lost_for >= LOSE_SECONDS:
			_ride_over = true
			_duck_lost.call_deferred()
	else:
		_lost_for = 0.0

func _duck_lost() -> void:
	_end_ride(true)
	_play(DUCK_LOST)

func _duck_arrived() -> void:
	var lines: Array = DUCK_LOCKS.duplicate(true)
	lines[1] = [lines[1][0], lines[1][1], _show_shimmer]
	world._play(lines, func() -> void:
		shimmer.visible = false
		world.set_flag(DUCK_FOUND)
		_end_ride(true)
		world._save()
		_play(DUCK_BACK, func() -> void: GameState.notify(world.story_status_text())))

## A Krizman, hidden, climbs the lock tower: the shimmer the duck was after.
func _show_shimmer() -> void:
	shimmer.position = _origin + SHIMMER_FROM
	shimmer.modulate = Color(1, 1, 1, 0.35)
	shimmer.visible = true
	var tween := shimmer.create_tween()
	tween.tween_property(shimmer, "position", _origin + SHIMMER_TO, 2.4)
	tween.parallel().tween_property(shimmer, "modulate:a", 0.12, 2.4)
	tween.tween_callback(func() -> void: shimmer.visible = false)

## Out of the boat, back on the tavern's deck (`move`), with Donat and Opto.
func _end_ride(move: bool) -> void:
	if not riding:
		return
	riding = false
	_ride_over = false
	boat.visible = false
	world.player.modulate.a = 1.0
	for companion in _companions():
		companion.set_physics_process(true)
	if move:
		world.move_player(world._walkable(world.marker("dijk_boat_at")))
	sync()

## Where a save made in the boat puts the party: on the deck.
func saved_position() -> Vector2:
	return world._walkable(world.marker("dijk_boat_at"))
