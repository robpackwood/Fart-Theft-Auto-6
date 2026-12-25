extends RefCounted

# Stable keys are used in the save, dialogue, race sheets and world markers.
# Dead Air is the studio finale. The Last Blast (final) is a standalone race.
const ACTS := ["OPEN MIC", "THE PAPER TRAIL", "LUNCH RUSH", "THE TAPE", "DEAD AIR", "SIDE STORIES", "AFTER DARK"]
const ORDER := [
	"buns", "copies", "express", "shift", "fondue", "club", "deli", "dash",
	"chili", "coast", "dock", "tax", "final", "wedding", "classic", "tank",
	"froth", "spin", "pickle", "board", "brown", "alibi", "riot", "stunt",
	"heist", "watt", "pest", "forecast", "signal"
]
const INDOOR := {"froth":"coffee","spin":"laundry","pickle":"deli","board":"tower"}
const TIPS := ["club", "dash", "coast"]
const JOBS := ["fondue", "deli", "chili"]
const RACES := ["express", "dock", "final"]
# These use the player's current tank throughout the job.
const PREP := {
	"forecast":"Longer live cue", "heist":"Slower pressure", "pest":"Faster recharge",
	"fondue":"Steadier aim", "deli":"Steadier aim", "chili":"Steadier aim",
	"express":"More gate fuel", "dock":"More gate fuel", "final":"More gate fuel"
}
const RIDES := ["express", "coast", "dock", "final", "dash"]
const ENDINGS := ["", "THE PEOPLE’S STATION", "THE GOLDEN RECORD"]
const PHOTOS := ["Fart at meter 14 and photograph the bill", "Drive the loan car to Silent But Deli", "Honk by the deli and photograph the bill"]
const SEATS := ["Key to the van", "The driver’s name", "The dock number"]
const FINALE := "signal"
const INFO := {
	"forecast": {
		"act":5, "name":"Wind Advisory", "from":"GAS CITY 6", "place":"North Pier Weather Cam", "type":"LIVE WEATHER",
		"text":"Sneak into the live shot at North Pier. Wait for the forecaster to say “wind advisory,” then fart into the mic. We only get one take. Probably.",
		"steps":["Step into the live shot","Fart on the wind advisory"], "pay":600
	},
	"pest": {
		"act":5, "name":"Pest in Peace", "from":"FLO", "place":"2875 Breezy Pines", "type":"PEST CONTROL",
		"text":"My aunt just saw six roaches carry a waffle up the hall. Fart near each swarm to chase them outside. Save a little gas for the big one.",
		"steps":["Fumigate a room","Clear a second room","Flush out the last swarm","Find the queen in the study","Follow her to the bedroom","Drive her out of the hall"], "pay":650
	},
	"watt": {
		"act":5, "name":"Critical Ass", "from":"DOT", "place":"Gas City Nuclear", "type":"POWER TRIP",
		"text":"City’s gone dark. The electric ferry’s down to two percent. Swim out to Gas City Nuclear and get on the emergency seat. It’s a wind turbine. You’re the wind.",
		"steps":["Swim past the launch","Cross the ferry lane","Climb the yellow ladder","Light Silent But Deli","Restart the streetlights","Light up downtown"], "pay":1200
	},
	"heist": {
		"act":5, "name":"Breaking Wind & Entering", "from":"FLO", "place":"3195 Breezy Pines", "type":"HOUSE HEIST",
		"text":"That couple at 3195 stole the tip jar from Silent But Deli. Steal it back. Get their cash and their gold cuckoo clock while you’re in there. You did skip the bean dip, right?",
		"steps":["Steal the deli tip jar","Lift the cash roll","Swipe the gold cuckoo clock","Slip out the front door"], "pay":815
	},
	"stunt": {
		"act":6, "name":"Best Supporting Gas", "from":"LEN", "place":"Passing Wind Pictures", "type":"MOVIE STUNT",
		"text":"We built a copy of PU Pay for the movie. You’re the stunt double for a volcano. Grab the prop gas can, hit your marks and burn down the set with three perfectly timed farts.",
		"steps":["Pick up the purple gas can","Get it past the moving camera","Fart on the can on three green cues","Dodge the giant coin and run to the line"], "pay":760
	},
	"riot": {
		"act":6, "name":"Wurst Case Scenario", "from":"DOT", "place":"Riverfront fair", "type":"FOOD FIGHT",
		"text":"You’re judging the chili cook-off. Every stall gets a vote. Last year a judge farted and all six thought he was booing. We’re still finding corn in the Ferris wheel.",
		"steps":["Try the samples, then fart at the fair","Outbox Sir Loin","Beat the Double Dip","Win the Golden Wiener"], "pay":720
	},
	"alibi": {
		"act":6, "name":"Whoever Smelt It", "from":"BARRY", "place":"Holding Cells", "type":"GETAWAY",
		"text":"I got arrested for your fart! I’m in the back of car 01. Steal this thing and hotbox it. If the nose on the dash recognizes your butt, I’m free.",
		"steps":["Distract the guard and steal car 01","Hotbox the cruiser on the move","Lose the police and get Barry to The Dutch Oven"], "pay":680
	},
	"brown": {
		"act":6, "name":"The Brown Line", "from":"BARRY", "place":"Buns Square", "type":"METRO",
		"text":"A three-car train. Three brand-new air filters. They’ve asked for a stress test and I’ve told them about your chili. Ride the Windward line and fart when each fan stops.",
		"steps":["Hotbox the first car","Double up in car two","Give the last car a triple"], "pay":540
	},
	"froth": {
		"act":6, "name":"Flatulatte", "from":"FLO", "place":"Fartisan Coffee", "type":"TIMING",
		"text":"The milk frother’s busted. Two things in town can make hot foam at that pressure. The other one’s a volcano. Go see the barista.",
		"steps":["Froth and serve a Short & Windy","Serve a double butt espresso","Finish the triple foam order"], "pay":280
	},
	"spin": {
		"act":6, "name":"Sock It to Me", "from":"DOT", "place":"Stink & Spin", "type":"MEMORY",
		"text":"A pair of socks went in. One came out. Now the dryers are tapping out a ransom note. Fart back in the same order. I need both socks for work.",
		"steps":["Copy two dryer lights","Repeat three beats","Play the four-fart ransom"], "pay":360
	},
	"pickle": {
		"act":6, "name":"The Silent Treatment", "from":"BARRY", "place":"Silent But Deli", "type":"STEALTH",
		"text":"There’s a prize for the quietest lunch shift. I ate your prize. Sorry. Deliver three subs and hide your farts under the noise of the slicer.",
		"steps":["Deliver the six-inch quietly","Deliver the footlong","Sneak over the party sub"], "pay":425
	},
	"board": {
		"act":6, "name":"Chair Pressure", "from":"LEN", "place":"Rear Estate", "type":"SKY LOUNGE",
		"text":"The board voted to replace its staff with swivel chairs. They swivel. They don’t go home. Give each chair a fart and roll it into the lift.",
		"steps":["Send a chair to the lift","Bank one past the planter","Move the chairman’s throne"], "pay":550
	},
	"buns": {
		"act":0, "name":"Battle of the Buns", "from":"FLO", "place":"Gust Avenue", "type":"LIVE SHOW",
		"text":"Our opening act pulled a cheek. Take the mic, give us a good fart and see if you can win a record deal on 97.3 The Draft.",
		"steps":["Audition at the mic","Take the blue car","Boost through three gates","Park at the stage","Play the jingle","Inflate Barry the Bean"]
	},
	"copies": {
		"act":1, "name":"Carbon Copies", "from":"FLO", "place":"Puff Street", "type":"CAMERA",
		"text":"PU Pay billed every listener $39.99 for your winning fart. I got a bill too. I was in a soundproof booth. Get pictures of two meters.",
		"steps": PHOTOS, "pay":240
	},
	"express": {
		"act":1, "name":"Beat the Press", "from":"LEN", "place":"Riverside", "type":"STREET RACE",
		"text":"Same receipt number. Same two squeaks. The print shop sends a carbon copy to the fastest courier in town. You’re a courier now.",
		"steps":["Win the courier race"], "pay":450
	},
	"shift": {
		"act":2, "name":"Pass the Gas", "from":"DOT", "place":"The Dutch Oven", "type":"KITCHEN",
		"text":"Three of my regulars signed that invoice. Cover the stove and I’ll put their orders in your name. One of those lids is load-bearing.",
		"steps":["Cover breakfast","Serve lunch","Finish dinner"]
	},
	"fondue": {
		"act":2, "name":"Fondue or Die", "from":"DOT", "place":"The Dutch Oven", "type":"DELIVERY",
		"text":"Barry’s got a spare key to the PU Pay van. His fondue needs bottom heat. One little toot adds 38. Serve it between 50 and 100.",
		"steps":["Take hot fondue to Cut the Cheese"]
	},
	"club": {
		"act":2, "name":"Fart Club", "from":"BARRY", "place":"The Dutch Oven roof", "type":"ROOFTOP",
		"text":"You want my van key? Knock the wind out of me. Two good punches, then use the other end. Stay for the title if you’ve still got gas.",
		"steps":["Beat Barry Beans"], "pay":275
	},
	"deli": {
		"act":2, "name":"Hush Puppies", "from":"DOT", "place":"The Dutch Oven", "type":"DELIVERY",
		"text":"The deli knows who drives the van. The baby carrots are asleep. Below 19 mph for the last 46 yards. No horn. No boost.",
		"steps":["Sneak up to Silent But Deli"]
	},
	"dash": {
		"act":2, "name":"Gas Dash", "from":"FLO", "place":"Gust Avenue", "type":"109 YD SPRINT",
		"text":"The deli puts the driver’s lunch order on the back of every race number. Cross the finish line. I’ll read yours on the slow-motion replay.",
		"steps":["Finish the 109-yard Gas Dash"], "pay":275
	},
	"chili": {
		"act":2, "name":"The Comforter", "from":"DOT", "place":"The Dutch Oven", "type":"GETAWAY",
		"text":"The harbour master ordered chili for two and one blanket. Honk to file a noise complaint, lose the patrols and launch lunch at the inn.",
		"steps":["Deliver chili to The Windy Inn"]
	},
	"coast": {
		"act":2, "name":"Island Drive", "from":"LEN", "place":"East coast", "type":"TIME TRIAL",
		"text":"The harbour master put the dock number on the back of a lap ticket. Keep the sea on your right. You get a refill every quarter lap.",
		"steps":["Complete one 5,195-yard lap"]
	},
	"dock": {
		"act":3, "name":"Pier Pressure", "from":"FLO", "place":"Port Puff", "type":"STREET RACE",
		"text":"The van’s leaving the docks. Beat the collection crew to the depot. We need the address on the next bill before the paper goes through the shredder.",
		"steps":["Beat the depot drivers"], "pay":650
	},
	"tax": {
		"act":3, "name":"Gas Tax", "from":"LEN", "place":"PU Pay meter", "type":"TAPE HEIST",
		"text":"They’ve been charging the whole island for a recording. Find the original tape, get it past the patrols and play it on the air.",
		"steps":["Test the meter","Trace three tolls","Get past The Belch","Escape with the tape","Tune three relays","Put the tape on air"]
	},
	"final": {
		"act":4, "name":"The Last Blast", "from":"FLO", "place":"Port Puff", "type":"SUNSET RACE",
		"text":"Everyone got a refund. PU Pay pulled our power. Race their repo crew to the studio before they take the emergency generator too.",
		"steps":["Win the run back to the studio"], "pay":950
	},
	"signal": {
		"act":4, "name":"Dead Air", "from":"LEN", "place":"The Draft studio", "type":"LIVE FINALE",
		"text":"The generator’s running. Put our jingle back together at the mixing desk, then decide who gets the rights to your very first single.",
		"steps":["Mix the station jingle","Choose who gets the record"], "pay":1200
	},
	"wedding": {
		"act":5, "name":"Till Death Do Us Fart", "from":"JULES", "place":"Puff Street", "type":"FAMILY",
		"text":"PU Pay sponsored my wedding. I want Dev, not a live commercial. Get those cameras off us and I’ll get your song into the reception.",
		"steps":["Clear the aisle","Get in your car","Shake the patrol","Pick up Dev","Play the tune","Fog the cameras","Save the cake","Catch the bouquet","Race to the garage","Choose an ending"]
	},
	"tank": {
		"act":5, "name":"Tanks for Nothing", "from":"LEN", "place":"North Pier", "type":"DEMOLITION",
		"text":"PU Pay moved out of the old invoice mill. The city needs the site for a public toilet. Drive my septic tank and jump-fart the empty building flat.",
		"steps":["Roll through three cans of beans","Jump-fart on the empty invoice mill"], "pay":720
	},
	"classic": {
		"act":5, "name":"Classic Run", "from":"DOT", "place":"Central Gas City", "type":"UNDERCOVER",
		"text":"The air inspectors are hiring. Go undercover, get the survey out of their garage and tell me who decided my cooking counts as weather.",
		"steps":["Fart near three people","Get in your blue car","Pick up a passenger and hot box on the move","Crave Crate Express","Freight run","Get three samples","Crosstown delivery","Survey the gardens","Night Shift","Park in the garage"]
	}
}

static func required()->int:
	return ORDER.size()-1

static func cleared(done:Dictionary)->int:
	var count:=0
	for id in ORDER:
		if id!=FINALE and done.has(id):count+=1
	return count

static func unlocked(id:String,done:Dictionary)->bool:
	return INFO.has(id) and (id!=FINALE or cleared(done)==required())

static func evidence(done:Dictionary)->int:
	var n:=0
	for key in TIPS:
		if done.has(key):n+=1
	return n

static func reason(id:String,done:Dictionary)->String:
	if id!=FINALE or unlocked(id,done):return ""
	return "Finish every other job     %d / %d"%[cleared(done),required()]

static func recommend(done:Dictionary)->String:
	for key in ORDER:
		if not done.has(key) and unlocked(key,done):return key
	return ""

static func finished(done:Dictionary)->bool:
	return done.has(FINALE) and unlocked(FINALE,done)

static func completion_heading(done:Dictionary)->String:
	if not finished(done):return ""
	return "GAME COMPLETE     /     %d OF %d JOBS"%[ORDER.size(),ORDER.size()]

static func completion_text(done:Dictionary)->String:
	if not finished(done):return ""
	return "All %d jobs are complete. Replay any job or keep exploring Gas City."%ORDER.size()

static func title(id:String)->String:
	return INFO[id].name if INFO.has(id) else "Free Roam"
