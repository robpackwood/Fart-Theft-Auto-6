extends RefCounted

# A transcript stays in the phone after a call. Each lead links to the job
# it introduces, so returning to an old message never rewinds the story.
const NOTES := {
	"forecast":["GAS CITY 6","A note from the weather desk","",
		"It’s the weather desk. We got your tape. Next time, please stand downwind of the microphone."],
	"pest":["FLO","Your first five-star review","",
		"Aunt Bev says the house is spotless. The roaches left you a review too. ‘Fast service. Terrible atmosphere. Would never come back.’"],
	"watt":["DOT","Your first electric bill","",
		"The electric company sent you a check. Then they sent me a bill for the beans. We’re officially a family business."],
	"heist":["FLO","They described you to the cops","",
		"They told the police they never saw your face. Then they both leaned over and did impressions. The sketch artist quit."],
	"stunt":["LEN","First reviews","",
		"Standing ovation, Marty! Apparently it came through the speakers and nobody wanted to sit in it."],
	"riot":["DOT","Your trophy","",
		"The engraving says Best Chili. We’ll fix it next year. Apparently there’s a little picture of a butt on the keyboard and nobody told me."],
	"alibi":["BARRY","Charges dropped","",
		"The judge said I was free to go. I asked for my belt back. He said he’d had it dry cleaned. Marty, it was leather."],
	"brown":["BARRY","Replacement bus service","",
		"Three filters in the bin. They’ve sent a bus to pick everyone up. You are specifically asked not to get on it."],
	"open":["FLO","A vacancy at The Draft","buns",
		"Marty! It’s Flo at The Draft. Can you cover a sick day? Our sound guy’s on a juice cleanse. He can’t trust a fart and we go live in ten."],
	"buns":["FLO","Did your butt get a bill?","copies",
		"You won! Then PU Pay billed every listener $39.99 for your fart. I was in a soundproof booth. Check the meter on Puff Street. I want pictures."],
	"copies":["LEN","A serial number, twice","express",
		"Two meters. One serial number. The printer keeps a copy, but you’ll have to beat the other couriers to get it. I parked your car. Check the seat. It’s still airing out."],
	"express":["DOT","Three signatures","shift",
		"Dot here, Dutch Oven. I know all three signatures on your invoice. Come run the stove. I’ll give you their orders, and the tongs with the long handles."],
	"shift":["DOT","Two will do","fondue",
		"We need two leads to find that van. Barry’s got a key, the deli knows the driver and the harbour master knows the pier. Take the orders you want. Leave the tongs."],
	"fondue":["BARRY","A sharp cheddar","club",
		"Cheers for the fondue. Got your note. Yeah, I have a van key. Meet me on the roof. Lift takes six people or one of me after dairy."],
	"club":["BARRY","A spare key","deli",
		"The key’s yours. The little button opens the back. The big one starts the fan. For the love of God, press the big one first."],
	"deli":["FLO","Your number’s up","dash",
		"Silent But Deli sponsors the sprint. They print the bibs on yesterday’s sandwich orders. Finish the race and I’ll get a close-up of the van driver’s usual."],
	"dash":["FLO","Signed for by Sid","chili",
		"Sid P. Honk, PU Pay collections. Six inches of salami and a note to leave it in the van. I owe the replay guy an apology for making him zoom in on your shorts."],
	"chili":["LEN","A long way round","coast",
		"That blanket’s still hovering. The harbour master tucked the dock number inside his lap timer. Says it opens when you get the car all the way around the island."],
	"coast":["LEN","Pier number nine","fondue",
		"Pier nine! Same pier where they filmed the sea breeze ad. Turns out that noise was a walrus with a dietary restriction."],
	"van":["FLO","We found the van","dock",
		"We’ve got enough to go to the port. Want a head start? Get all three leads and I’ll have the guys top off your boost tank. Your call."],
	"dock":["LEN","A charge for thin air","tax",
		"The next invoice is for a fart you’re scheduled to do on Thursday. They’re using a tape. Grab the original and get it to the transmitter."],
	"tax":["FLO","They cut the power","final",
		"The refunds went through. PU Pay pulled the plug on the station. Get to the studio before their repo crew. Len’s keeping the generator warm by sitting on it."],
	"final":["LEN","The red light’s on","signal",
		"Power’s back. We’ve got a second of tape, two turntables and one very small chair. Come to the desk. You’re producing your own single."],
	"signal":["FLO","Your first single","",
		"People rolled down their windows and sang along. Mostly with their mouths. Drop in any time. We’ll keep your calls on file."],
	"end1":["LEN","The people’s station","",
		"Dot put speakers on the Dutch Oven. Honk out front to hear your solo and get a refill. The mayor cut the ribbon. A fourth grader cut the cheese."],
	"end2":["DOT","The golden record","",
		"Your royalties paid for two new extractor fans. Honk out front for a free refill. We tested it at breakfast and now there’s a fried egg on the moon."],
	"wedding":["JULES","You made the playlist","",
		"Dev and I put your song on at the reception. Gran thought it was Grandpa. He stood up and took a bow. We’re letting him have this one."],
	"tank":["LEN","The first public loo","",
		"They named the new toilet after you, Marty. The plaque says you gave a crap. The mayor cried. He was downwind."],
	"froth":["FLO","Your first coffee review","spin",
		"Five stars for the foam. One for the aroma. The reviewer said it had a strong finish. He meant he finished it outside."],
	"spin":["DOT","A matching pair","froth",
		"The socks are back. One’s clean. The other’s got a little tattoo of a dryer with a line through it. I’m hanging them outside from now on."],
	"pickle":["BARRY","The sound of silence","",
		"We won! They gave us a trophy shaped like an ear. I just held it up to mine and I can still hear that last one."],
	"board":["LEN","A seat on the board","",
		"All three chairs made it downstairs. One caught the bus on its own. It’s the first time anyone from management’s given up a seat."],
	"classic":["DOT","Weather report","",
		"The inspector’s survey says a single bowl of my chili can cause a localised gust. I’m putting that on the menu. Thanks, Marty."]
}

static func note(key:String)->Array:
	return NOTES.get(key,["THE DRAFT","Archived call","","No transcript available."])

static func link(key:String,logbook:RefCounted)->String:
	var id:String=note(key)[2]
	if key in ["club","dash","coast","shift"]:
		if logbook.tracked!="":return logbook.tracked
		return preload("res://scripts/episodes.gd").recommend(logbook.done)
	return id
