class_name MasnicaLines
extends RefCounted

## What is said in Mašnica's game (MasnicaGame). She never says anything that is not so: the
## player may take every word of hers as a clue.

const NIGHT_ASK := [["", "Outside the round window the lamps are being lit. The coil is on the third bench tonight. Whatever you haven't done in the city by now will stay undone."]]
const NIGHT := [
	["", "You sit down at the middle table. The jug goes round, and the regulars get through the whole Senate twice."],
	["Opto", "Third bench. The engineer looks at the ceiling. We take the coil and go. I've been practising walking quietly."],
	["Donat", "(He stands up, and the bench is glad of it.) Five minutes. I need some air before I steal something."],
	["Donat", "Nobody touches my beer."],
	["*gone", "Five minutes go by. Then ten. Then half an hour. The beer goes flat."],
	["Opto", "Donat doesn't let beer go flat."],
	["", "There's a card by the door that wasn't there before. A red ribbon is tied to it, and the ribbon runs out under the door."],
	["", "\"BORROWED: one big one. Come and get him. Bring your head. M.\""],
]
const INTRO := [
	["", "The ribbon goes in under the shop's counter, through a door you'd have taken for a cupboard, and down four steps."],
	["Mašnica", "(She sits on the biggest present in the room and swings her feet.) You followed the ribbon! Nobody ever follows the ribbon. They always cut it."],
	["Opto", "Where's Donat?"],
	["Mašnica", "The big one? Wrapped. He was very good about it. He hardly bit anybody."],
	["Mašnica", "I was going to send him off tonight. But it's so dull when nobody tries."],
	["Opto", "Can't we just hit her?"],
	["Mašnica", "You can. And then you can open four hundred presents by yourselves. Some of them open you."],
]
const RULES := [
	["Mašnica", "So here's my game. I hide him, you look for him. Find him three times and he's yours."],
	["Mašnica", "Open a wrong one and you get a bow. Three bows, and you're a present."],
	["Mašnica", "And I never lie. I don't need to. Ask me anything you like."],
]
const FIRST_TAG := [["Opto", "I'm writing these down. If you lose count, ask me for my notes."]]
const BACK := [["Mašnica", "Back again! I've moved him while you were out. It seemed only fair to me."]]
const NUMBERS := ["None", "Exactly one", "Exactly two", "Exactly three", "Exactly four", "Exactly five"]
const ROUND_1 := [
	["Mašnica", "Five presents. He's in one of them, and every one has a tag."],
	["*count", ""],
]
const AGAIN_1 := [["Mašnica", "New tags! He's in one of the five."], ["*count", ""]]
const ROUND_2 := [
	["Mašnica", "Six this time. Gold ribbons and silver ribbons."],
	["Mašnica", "One colour always tells the truth. The other colour always lies. I'm not going to say which."],
	["Mašnica", "The tags won't get you all the way. I checked. So you may ask one of them one question. One knock is yes, two knocks is no, and a liar knocks like a liar."],
	["Mašnica", "One question, one present. After that they've all gone deaf."],
]
const AGAIN_2 := [["Mašnica", "New tags, new ribbons, one new question. One colour always tells the truth and the other always lies."]]
const ROUND_3 := [
	["Mašnica", "No tags now. Tags are for people who like reading."],
	["*peek", "Seven purple presents. She lifts the lid of the middle one, and there he is, with a bow on his head."],
	["Donat", "Don't. Say. Anything."],
	["Opto", "It suits you."],
	["Mašnica", "I've made air holes in all seven. He complains so much."],
	["Mašnica", "He'll be in a present, and the present will be in this room. All you have to do is watch."],
]
const AGAIN_3 := [["*peek", "She lifts the lid of one of them. Donat looks at you, and then at the lid coming down again."], ["Mašnica", "In a present, in this room. Watch!"]]
const SHUFFLED := [["Mašnica", "There! Where is he?"]]
const BUSY := "She holds up a finger. Watch the presents."

const FOUND_1 := [
	["*found", "The lid comes off, and Donat sits up."],
	["Donat", "You took your time."],
	["Mašnica", "(She claps.) One!"],
	["*drop", "She pulls a ribbon. The bottom of the present opens, and Donat goes away downwards, swearing."],
]
const FOUND_2 := [
	["*found", "The lid comes off. Donat has two bows on him now."],
	["Donat", "If she puts another bow on me, I'm going to..."],
	["*drop", "Ribbon. Bottom. Swearing."],
	["Mašnica", "Two! You're good at this. The last ones never got past the tags."],
]
const FOUND_3 := [
	["You", "Open the one you're sitting on."],
	["", "Her feet stop swinging."],
	["Mašnica", "Oh. (And then, very pleased.) Oh, you were watching me."],
	["*seat", "She hops down, and lifts the lid of her own seat."],
	["Donat", "She sat on me. She sat on me and she hummed."],
	["Opto", "That's three. He's ours."],
	["Mašnica", "A deal's a deal. He's yours. (She takes out her scissors.) I never said you weren't mine."],
]
## Before the last fight, also after coming back to it.
const FINALE := [
	["*tie", "One pull on a ribbon, and Donat hangs on the wall, tied up to the chin. Paper runs round her like water, up to the bow in her hair."],
	["Donat", "Hit the paper. No. Don't hit the paper, it's no use. I tried."],
	["Opto", "Her paper's tied to something. There's a ribbon. It goes under the floor, and it comes up again in one of those presents."],
	["Mašnica", "Six of them. Which one?"],
	["Opto", "She can't keep still. Watch who can't keep still when she can't."],
]
const FINALE_BACK := [["Mašnica", "There you are. I've kept my paper on."]]
const FINALE_LOST := [["Mašnica", "(She unwraps you again, quite gently.) No, no. That was much too quick. Once more."]]
const PEELED_2 := [
	["Mašnica", "(Half her paper hangs off her in ribbons.) That was my good paper!"],
	["", "She stamps her foot, and all six presents jump at once."],
	["Opto", "Now they all do it."],
	["Mašnica", "Hit me as much as you like. I don't feel a thing in here."],
	["Opto", "Somebody must."],
]
const PEELED_3 := [
	["Donat", "(The wall behind him makes a noise like a tree.) I have had. Enough. Of ribbon."],
	["*loose", "The ribbon gives, and so does some of the wall."],
	["Mašnica", "Oh, now it's crowded. Then I'm going in myself."],
	["Mašnica", "You know this one. Watch the present."],
]
const WON := [
	["", "She sits down in the middle of her own paper. It folds itself over her once, twice, and the ribbon ties itself. It's a very good bow."],
	["*down", "She's out cold. She's smiling."],
	["Opto", "Is she all right?"],
	["Donat", "She's wrapped. That's how she likes people."],
	["", "Pinned to her sleeve are a purse and a card with curly letters: \"To Captain BugBeard. One Donat. Handle with care. Your M.\""],
	["Opto", "Who's Captain BugBeard?"],
	["Donat", "Later."],
	["", "He folds the card twice and puts it in the pocket where he keeps the dead locust."],
	["Opto", "You said \"five minutes\"."],
	["Donat", "It was a long five minutes. Let's get your coil."],
]
const AFTER_DOOR := [["", "The shutters are down. Behind them somebody is snoring, very neatly."]]

const WHERE := {
	1: [["Mašnica", "In one of the five. Didn't I say? The tags know more, if you know which of them to listen to."]],
	2: [["Mašnica", "In one of the six. Ask them, not me. They're much worse at keeping quiet."]],
	3: [["Mašnica", "In a present, and the present is in this room. I've said it twice now, and I choose my words."]],
}
const SEAT_ASK := {
	1: [["Mašnica", "This one? Paper, party hats and a cheese sandwich. It's a very good seat."]],
	2: [["Mašnica", "Still paper and party hats. I've eaten the sandwich."]],
	3: [["Mašnica", "(She smooths her skirt.) I'm not going to answer that one."]],
}
const SEAT_WRONG := [
	["Mašnica", "If you like! (She hops down and lifts the lid.) Paper. Party hats. I did tell you."],
	["Mašnica", "That's a wrong present. One bow!"],
]
const SEAT_FIRST := [["Mašnica", "I'm sitting on it. Ask me again when we're playing."]]

## The wrong present: [what comes out, what she says] for every bow.
const WRONG := [
	[["", "The lid flies off. It isn't Donat. It's a great deal of ribbon, and something with teeth."], ["Mašnica", "Wrong! One bow. It suits you."]],
	[["", "Something in there has been waiting. The ribbon goes past you and takes Opto."], ["Opto", "Mmmf."], ["Mašnica", "Wrong! Two bows. One more and you're finished, and I mean the ribbon."]],
]
const CUT_LOOSE := [["Opto", "(Picking ribbon out of his mouth.) It tastes of strawberries. I don't want to talk about it."]]
const WRAPPED := [
	["*black", "Paper, a great deal of it. Then ribbon. Then dark, and a voice humming."],
	["Opto", "(From somewhere to the left.) Are you a present too?"],
	["You", "Yes."],
	["*light", "After a while the lid comes off."],
	["Mašnica", "I can't sell you. I haven't got a customer for you yet. So up you get, and we'll do that one again."],
]
const STEPS := [
	["*steps", ""],
]
const KNOCKS := [
	"You knock. Something inside knocks back, one more time than you did.",
	"You knock. It sounds like a present.",
	"You knock. Somebody very small says, \"Occupied.\"",
	"You knock. The tag swings round and hits you on the hand.",
	"You knock. It giggles.",
	"You knock. Nothing. Then, when you've turned round, a knock.",
]
const DEAF := [["Opto", "They've all gone deaf. She said one question."]]
const YES := "One knock."
const NO := "Two knocks."

const OPTO_THINKS := {
	1: [
		[["Opto", "If one tag says another one lies, then one of the two is right. Not both. That's already something."]],
		[["Opto", "Take a present. Say he's in it. Then count how many tags are true. If the number's wrong, he isn't."]],
	],
	2: [
		[["Opto", "Say the gold ones are honest, and look what comes out. Then say the silver ones are."]],
		[["Opto", "Everybody says they're honest. The liars too. I wouldn't spend the question on that."]],
	],
	3: [
		[["Opto", "Seven the same. I'd have made one of them orange."]],
		[["Opto", "My father used to do this with cups. He said the trick is never where they want you to look."]],
	],
}
## What he adds once a wrong present has been opened in the round.
const OPTO_AFTER_WRONG := {
	1: [["Opto", "She said how many tags tell the truth. Only one present makes that number come out right. The others don't."]],
	2: [["Opto", "The two that are left will both say what suits them. But an honest one tells you about a liar, and a liar lies about an honest one. That comes out the same."]],
	3: [["Opto", "I never took my eyes off the one he was in. And it was empty."]],
}
const OPTO_AFTER_TWO := [["Opto", "It slid. All the others bounced, and his slid, because he's heavy. And then at some point it bounced like the rest."]]

## At night, for everybody who is still about; `true` when Donat is back.
const NIGHT_TALKS := {
	"kroon": [
		[["Kroon", "Late, for cheese. My gate's shut. Nobody has gone out tonight, and nobody has come in who signed."]],
		[["Kroon", "You came with a big man. Where is he? (She waits.) No. Don't tell me. Then I'd have to write it down."]],
	],
	"guard_1": [[["Gate guard", "Captain's rule at night: search first, smile when it gets light."]]],
	"guard_2": [[["Gate guard", "No Lastans yet. I'd know. (The poster is the right way up. He's looking at it in the dark.)"]]],
	"guard_3": [
		[["Town guard", "A small lady came by with a parcel as big as a wardrobe. I held the door for her. It snored."]],
		[["Town guard", "She gave me a bow for my hat. I'm not allowed to wear it on duty."]],
	],
	"guard_4": [[["Works guard", "I'm looking at that wall over there. I'll be looking at it all night. You understand me."]]],
	"lamplighter": [
		[["Lamplighter", "Somebody's tied a ribbon to my lamps. All the way across the city, with bows. I'd be cross, but it's very straight."]],
		[["Lamplighter", "A hundred and twelve lamps and one ribbon."]],
	],
	"angler": [[["Angler", "Shh. (He points at the ribbon with his chin.) It isn't mine."]]],
	"innkeeper": [
		[["Innkeeper", "I've put a saucer on his beer. I didn't see anything. One moment the door was open and the next there was a card on it."]],
		[["Innkeeper", "The card? A small lady. Very clean shoes. She paid for his beer, too. That's what worried me."]],
	],
	"corrie": [[["Corrie", "Your big friend went out for air. There's plenty of it. He should have been back."]]],
	"huib": [[["Huib", "He told Bram the Senate can go and drown. Then he went out. I liked him."]]],
	"bram": [[["Bram", "There was a lady at the window who waved. I waved back. Was that wrong?"]]],
	"fenna": [[["Fenna", "I carry heavy things for a living, and I saw somebody carry a heavier one tonight, half my size. I went back to my drink."]]],
	"joost": [
		[["Joost", "The one with the ribbons? Nobody knows who she is. Nobody asked, either, because the paper was free. Never trust free paper."]],
		[["Joost", "Go and get him. The coil won't walk away. It's the one thing in this city that can't."]],
	],
	"veki": [
		[["Veki", "Tonight's the night, is it? She's ready. I'm ready. Where's Donat?"], ["Opto", "He's been borrowed."], ["Veki", "Then go and get him back! I can't lift a coil."]],
	],
}
const NIGHT_AFTER := {
	"guard_3": [[["Town guard", "Your big friend came by. There was a bow on his back. I didn't say anything."]]],
	"lamplighter": [[["Lamplighter", "The ribbon's gone. Rolled up behind me as I walked. It was company."]]],
	"angler": [[["Angler", "Shh."]]],
	"innkeeper": [[["Innkeeper", "He came back for his beer. He looked at it, and he said sorry to it."]]],
	"corrie": [[["Corrie", "There he is! And we said he'd fallen in a canal."]]],
	"bram": [[["Bram", "I won't wave at anybody any more."]]],
	"fenna": [[["Fenna", "So it was him in there. I thought it was a stove."]]],
	"joost": [[["Joost", "All of you, and in one piece. Now the coil. And then eat something."]]],
	"kroon": [[["Kroon", "There's your big man. Good. I'd left half a line free for him, and I don't like gaps in my book."]]],
	"veki": [[["Veki", "You've got him. Good. Why does he smell of strawberries?"], ["Donat", "Fix the ship."]]],
}
const OPTO_STREET := [
	[["Opto", "It goes on over there. She's put a bow on every corner. I think she likes us."]],
	[["Opto", "\"Bring your head.\" What does she think we do with it?"]],
]
const DONAT_AFTER := [
	[["Donat", "We're not going to talk about it."]],
	[["Donat", "She wrapped me in under a minute. I counted. I had nothing else to do."]],
]
const MILL_LATER := [["Opto", "Not now. Donat first."]]
