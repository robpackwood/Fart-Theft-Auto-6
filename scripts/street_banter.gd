extends RefCounted

# The six regular portraits keep a recognizable voice. Residents with the
# same haircut still get their own name, even when they share a block.
const VOICES := ["coach", "aunt", "musician", "scientist", "cook", "reporter"]
const NAMES := [
	["Coach Cal", "Rocky", "Big Mo", "Ace", "Flo", "Skip", "Sprints", "Lou", "Wheels", "Champ", "Biff", "Kitty", "Pip"],
	["Aunt Pearl", "Miss Bev", "Nana May", "Lola", "Dottie", "June", "Flo Jo", "Mabel", "Ruth", "Fay", "Gail", "Gladys", "Elsie"],
	["DJ Dizzy", "Jazz", "Cleo", "Otis", "Echo", "Ringo", "Bop", "Walt", "Tess", "Kaz", "Melody", "Toots"],
	["Dr. Watts", "Prof. Poe", "Doc", "Newton", "Iris", "Bert", "Earl", "Dr. Chu", "Percy", "Lin", "Hank", "Dr. Ray"],
	["Chef Lou", "Pepper", "Beanie", "Cookie", "Al", "Basil", "Sal", "Rita", "Tater", "Gus", "Sunny", "Frank"],
	["Vic Live", "Val", "Cass", "Reese", "Mick", "Buck", "Elle", "Jo", "Fern", "Rex", "Lois", "Mike"],
]

# Each row is a complete gag on its own, followed by two possible tags.
# Column 1 answers a fart. Column 2 answers a horn. The player picks the tag.
const BITS := {
	"coach": [
		["Eight out of ten. Weak finish.", "TEN! My whistle blew itself!", "Hey! No arguing with the judges!"],
		["You’re holding back. I can tell.", "Okay! Put it back!", "That’s a foul. Use your own wind."],
		["Breathe in through the nose… OH NO.", "Forget breathing. RUN!", "That’s the bell! Switch cheeks!"],
		["Good distance. Work on your aim.", "Right in my mouth. Perfect.", "Save that for the victory lap!"],
		["I felt that in the cheap seats!", "There go the expensive seats!", "And the crowd goes WILD!"],
	],
	"aunt": [
		["Oh, honey. Was that a cry for help?", "Hang on. I’ll get the good towels.", "I’ll call your mother."],
		["I know that fart. We’re related!", "Yep. Same little squeak as your dad.", "Tell your mother I said toot toot!"],
		["Oh, that takes me back.", "All the way to the car. Good night.", "That’s my ride. Thank heavens."],
		["Somebody’s been at my casserole.", "You ate the whole pan?!", "You want the recipe?"],
		["Sweetie, we say excuse me.", "With our MOUTHS.", "Close enough, dear."],
	],
	"musician": [
		["That’s my ringtone!", "Hang on, it’s going to voicemail.", "Ma? Can I call you back?"],
		["I paid forty bucks to hear that live.", "Encore! From over there!", "Still better than the opening act."],
		["Hold that note. I’ll get my bass.", "Whoa. You brought your own bass.", "Nice! Now we’ve got brass."],
		["I’m putting that fart on my record.", "Perfect. That’s side B.", "Easy, diva. One solo at a time."],
		["Want to join my band?", "Great! One gig. Outdoor venue.", "You play BOTH instruments?!"],
	],
	"scientist": [
		["Fascinating. My glasses just fogged up.", "I’m not wearing glasses.", "Good, I can still hear."],
		["Quick! Somebody get me a jar!", "Bigger jar! BIGGER JAR!", "Yes, a trunk will do!"],
		["That fart has a heartbeat.", "It’s twins!", "It’s responding to sound!"],
		["I need a control group.", "Found one. They’ve lost control.", "Good. Get them in the van."],
		["I’ve discovered a new gas!", "I’m calling it Rearium.", "Quiet! I’m trying to smell."],
	],
	"cook": [
		["Garlic. Cumin. Little bit of…", "There it is! Cilantro!", "Let me finish tasting!"],
		["Who boiled an egg in my mouth?!", "I only ordered ONE!", "Order up! One egg, over wheezy!"],
		["That’s yesterday’s special!", "And there’s the soup.", "Drive-through’s around back!"],
		["Needs salt.", "I take it back. WAY too salty.", "Chef’s kiss to you too!"],
		["Did you have our chili?", "Oh, good. That batch was missing.", "Don’t move. We’re doing a recall."],
	],
	"reporter": [
		["We’re live. Did you mean to do that?", "There you have it. Premeditooted.", "We’ll take that as a yes."],
		["Back to you in the studio. PLEASE.", "Oh God. They’re replaying it.", "Turn off my mic!"],
		["I’m standing at the source of the leak.", "I’m leaving the source of the leak.", "A word from the other end?"],
		["We’ve got a statement from the mayor.", "That was it. Back to you.", "He says it was the chair."],
		["Breaking wind! More at eleven.", "Or right now. We go live.", "That’s our cue for traffic!"],
	],
	"horn": [
		["Play the one with the fart in it!", "THAT’S THE ONE!", "No, the OTHER horn!"],
		["One beep for yes. Two for chili.", "Ah. You’ve had the chili.", "Two! Get the big pot!"],
		["I can do that with my armpit.", "Okay, you win.", "I’m warming up!"],
		["Bless you!", "And the horse you rode in on!", "Both nostrils. Impressive."],
		["You call that a toot?", "THAT’S a toot.", "Your cheeks are on the wrong end."],
		["That’s a very polite little toot.", "I withdraw the compliment.", "And such lovely manners!"],
	],
	"driver": [
		["I’m going as fast as the smell allows!", "", "You pass me. I’ll hold my breath."],
		["I can’t honk the light green either.", "", "The air, though? Definitely green."],
		["Baby on board! Just fell asleep!", "", "He’s up. Where do you live?"],
		["My horn’s broken. Can I burp instead?", "", "BUUURP! Happy now?"],
		["Use your blinker, stinker!", "", "That’s still the horn."],
	],
	"jump": [
		["Did that butt just clear the crosswalk?!", "It’s got a second stage!", "Clear the runway!"],
		["Look! A hot air buffoon!", "There goes the pilot light!", "Tower to Toot One. You’re clear."],
		["Where are you gonna land?!", "Oh, good. You bounce.", "Incoming!"],
		["I can see your whole breakfast!", "And last night’s dinner!", "Landing gear down!"],
		["My kid wants a jetpack. What’d you eat?", "Never mind. We’ll get him a bike.", "How much for the deluxe model?"],
	],
	"combo": [
		["Hold hands! It can’t get ALL of us!", "It can. It can get all of us.", "Everybody in the car!"],
		["Quick! Make a human windbreak!", "WHO BROKE MORE WIND?", "Back up! We need a bigger car!"],
		["One fart. So many little screams.", "That high one was me.", "That one was you!"],
		["Last one out buys air freshener!", "I’ll get the big pine tree.", "Shotgun!"],
	],
	"car": [
		["Your tailpipe’s in the wrong seat!", "Oh, you’ve got dual exhaust.", "At least the horn’s up front."],
		["Did you just shift into turd gear?", "Fourth! There’s a fourth!", "Try reverse!"],
		["Somebody roll that car’s windows up!", "On second thought, let them breathe.", "Don’t make me come over there!"],
		["I could smell you two lights back.", "Three if you count this one.", "Your horn’s quieter."],
	],
	"rain": [
		["Please tell me that drop was rain.", "THAT ONE WENT UP!", "One beep means rain, right?"],
		["I bought a breathable jacket. Big mistake.", "Now it’s holding its breath.", "Honk if you’ve got a spare!"],
		["Who put bubbles in that puddle?", "That’s a jacuzzi now.", "No diving!"],
		["I was just getting used to the thunder.", "Lightning usually comes first!", "And there’s the storm warning."],
	],
	"night": [
		["You woke the twins. They’re yours now.", "Congratulations. Triplets.", "They like that song."],
		["That fart’s glowing in the dark.", "They’re multiplying!", "Put your high beams on it!"],
		["I sleep with the windows open.", "Slept. Past tense.", "You’re worse than my alarm."],
	],
	"market": [
		["Free samples? Of WHAT?!", "I said a SAMPLE!", "Cash or card, hon?"],
		["You just hard-boiled my eggs!", "With the shells on!", "That’ll be six bucks."],
		["Quick! Cover the potato salad!", "Too late. It’s deviled.", "You want that to go?"],
	],
	"garden": [
		["Shhh! You’ll scare the ducks!", "Oh no. They think you’re Mom.", "Now they think you’re Dad."],
		["I wished for a breeze. My mistake.", "I only threw in ONE penny!", "I wish for a ride home."],
		["I just watered those flowers!", "They’re holding their little noses!", "Even the bees are honking back."],
	],
	"ranger": [
		["Quiet Park! Put that thing on silent!", "I can still hear the smell!", "No brass bands either!"],
		["I’m giving you a noise warning.", "And one for each cheek.", "That’s another warning!"],
	],
	"freight": [
		["Whoa! Back that thing up to the loading bay.", "Easy! I’ve only got one forklift!", "Beep. Beep. Keep coming!"],
		["Did the egg truck tip over again?", "Forget the truck. We lost the whole farm!", "Get the tow truck!"],
		["That fart needs a WIDE LOAD sign.", "And a little car in front.", "Good. You can be the little car."],
	],
	"office": [
		["Greg, I’m putting you on mute.", "Oh, sorry, Greg. It’s happening here.", "Greg? Are you driving?"],
		["My boss heard that through my headset!", "He wants you in the sales meeting.", "He thinks I’m stuck in traffic!"],
		["Our whole floor just got sent home.", "Keep going. We want Friday off too!", "Honk if you hate Mondays!"],
	],
}

# Match the sound in the air. Only use these on the initial blast, since
# older clouds can reach a pedestrian long after the player has moved on.
const SOUNDS := {
	"PFFFRRT!": ["Oh, it had a baby.", "Twins. Congratulations.", "That’s a lot of diapers."],
	"BWOMP!": ["Who sat on the tuba?", "Get up. The band’s leaving.", "Take a bow, maestro."],
	"FWEEEP!": ["Going up?", "Ladies’ wear. Housewares. Beans.", "I’ll take the stairs."],
	"P-P-PFFT!": ["Your butt has hiccups.", "BOO! Did that work?", "You’re welcome."],
	"PWEET!": ["A pigeon just winked at you.", "He’s coming over!", "He wants your number."],
	"BRRRAAP!": ["I felt that in a tooth I had pulled.", "It’s growing back!", "Great. Now it’s ringing."],
	"BLORP!": ["That one needs a lifeguard.", "I see bubbles!", "Stay out of the deep end."],
	"ZZZIP!": ["Your fly’s open.", "Oh. Wrong end.", "Carry on."],
	"PRRRT?": ["Was that a question?", "My answer is still no.", "Ask me again upwind."],
	"KREEEAK!": ["Sure. Blame the chair.", "We’re standing up.", "Take it up with furniture."],
	"PT. PT. PRAAAP!": ["Takes a few tries on a cold morning.", "You flooded it!", "Let it idle."],
	"GLUG!": ["That one came with a straw.", "Free refills?", "Keep the change."],
	"AHEM!": ["Did your butt just clear its throat?", "Let it speak.", "The floor is yours."],
	"FWEEEE...": ["My balloon did that at the dentist.", "There goes the other one.", "Grab the string!"],
	"TRRRRR...": ["And the winner is…", "Your dry cleaner!", "Big night for pants."],
	"HRRRNK!": ["Aw. Your cheeks fell asleep.", "Roll over. You’re snoring.", "Night, cheeks."],
	"OM PAH!": ["I know this one!", "My grandma farted it at my wedding.", "I miss her."],
	"PRRT...?": ["Even the echo backed away.", "It’s getting fainter.", "Hello?"],
	"pip.": ["That was a sample size.", "Where’s the rest?", "I’ll take a dozen."],
	"pff...": ["Down to the fumes, huh?", "Try shaking it.", "Careful with the cap."],
}

const CABIN := [
	["I hung six pine trees in here.", "That one took out the whole forest!", "Look! They’re turning green again!"],
	["Is my seat vibrating?", "Oh. That’s my skeleton.", "My teeth stopped rattling!"],
	["Hey, my ears just popped.", "There goes the sunroof!", "Thanks. I can hear colors again."],
	["I can taste the seat belt.", "Now I can taste the last passenger.", "Thank you. It was starting to chew back."],
	["I’ll give you five stars. Just let me out.", "Six. I’ll draw you a sixth.", "Keep that window open. Seven stars."],
	["I’m sticking my head out like a dog.", "You have to OPEN the window first!", "Oh, this is great. SQUIRREL!"],
]
const WINDOWS := [
	"The wind just blew it right back in!",
	"I owe that cyclist an apology.",
	"Stick your butt out the window. I’ll steer.",
	"You made the guy in the convertible put his roof up!",
]

var _next := 0.0
var _last_actor := 0
var _crowd_position := Vector3.INF
var _follow_until := 0.0
var _follow: Array = []
var _cursor: Dictionary[String, int] = {}
var _context_until: Dictionary[String, float] = {}
var _cabin_bit: Array = []
var _cabin_until := 0.0
var _cabin_car := 0

func speaker(person: Node3D) -> String:
	if person.name == "QuietParkRanger":
		return "Ranger Lou"
	if not person.has_meta("index"):
		return "Driver"
	var id := int(person.get_meta("index"))
	var roster: Array = NAMES[id % VOICES.size()]
	return roster[(id / VOICES.size()) % roster.size()]

func _draw(key: String, options: Array) -> Variant:
	var index := int(_cursor.get(key, 0))
	_cursor[key] = (index + 1) % options.size()
	return options[index]

func _topic(game: Node3D, person: Node3D, action: String, now: float) -> String:
	if action != "fart":
		return action
	if game.jump_time > 0.0:
		return "jump"
	if person.name == "QuietParkRanger":
		return "ranger"
	if person.has_meta("garden_route"):
		return "garden"
	if game.city.breeze_market.global_position.distance_squared_to(person.position) < 49.0:
		return "market"
	# Situational jokes get the first word. Then let the locals have a turn.
	if game.combo >= 3 and now >= _context_until.get("combo", 0.0):
		return "combo"
	if game.city.wet and now >= _context_until.get("rain", 0.0):
		return "rain"
	if game.city.night and now >= _context_until.get("night", 0.0):
		return "night"
	if game.current_car != null and now >= _context_until.get("car", 0.0):
		return "car"
	var clothing := person.get_meta("clothing") as ShaderMaterial if person.has_meta("clothing") else null
	if clothing != null:
		if clothing.get_shader_parameter("freight_worker") and now >= _context_until.get("freight", 0.0):
			return "freight"
		if clothing.get_shader_parameter("office_badge") and now >= _context_until.get("office", 0.0):
			return "office"
	if game.fart_cooldown > 0.35 and now >= _context_until.get("sound", 0.0) and SOUNDS.has(game.sound.fart_caption):
		return "sound"
	return VOICES[int(person.get_meta("index")) % VOICES.size()]

func reply(game: Node3D, person: Node3D, action: String) -> String:
	var now: float = game.game_time
	if now < _next:
		return ""
	var actor := person.get_instance_id()
	var line: String
	# In a combo a second nearby bystander can finish the first one's gag.
	var same_crowd: bool = action == "fart" and game.combo >= 3 and person.position.distance_squared_to(_crowd_position) < 144.0
	if now < _follow_until and (actor == _last_actor or same_crowd):
		line = _follow[1 if action == "fart" else 2]
		_follow_until = 0.0
	else:
		var topic := _topic(game, person, action, now)
		_follow = SOUNDS[game.sound.fart_caption] if topic == "sound" else _draw(topic, BITS[topic])
		_last_actor = actor
		_crowd_position = person.position if topic == "combo" else Vector3.INF
		_follow_until = now + 10.0
		_context_until[topic] = now + 14.0
		line = _follow[0]
	# One readable response even when a cloud sweeps across a whole group.
	_next = now + clampf(line.length() / 20.0, 1.8, 2.8)
	return line

func listen(now:float, seconds:float)->void:
	_next=maxf(_next,now+seconds+.35)

func passenger(game: Node3D) -> String:
	var now: float = game.game_time
	if now < _next or game.cabin >= 100.0:
		return ""
	_next = now + 2.3
	var car: int = game.current_car.get_instance_id()
	if car == _cabin_car and now < _cabin_until:
		_cabin_until = 0.0
		return _cabin_bit[2 if game.windows_open else 1]
	if game.windows_open:
		return _draw("windows", WINDOWS)
	_cabin_bit = _draw("seat", CABIN)
	_cabin_car = car
	_cabin_until = now + 12.0
	return _cabin_bit[0]
