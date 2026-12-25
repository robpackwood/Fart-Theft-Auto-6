extends RefCounted

# A clean finish can always be earned on a later playthrough. Only activities
# that report a loss or a concrete objective contribute to the career result.
const NO_LOSS:=["express","dock","final","shift","brown","alibi","riot","stunt","heist","froth","spin","pickle","board"]
const OBJECTIVES:={
	"club":"Beat Barry without getting hit",
	"fondue":"Earn a gold delivery",
	"deli":"Earn a gold delivery",
	"chili":"Earn a gold delivery",
	"dash":"Hit all seven seats",
	"coast":"Earn silver or gold"
}
const LOCAL:=65
const LEGEND:=88
const TIERS:=["AFTER MIDNIGHT","PRIME TIME","CITY LEGEND"]
# Two front pages per performance level. The public release puts speakers
# over the diner. The paid release installs Dot's new extractor fans.
const STORIES:=[
	[
		["The Night Shift","Three listeners save The Draft",
		"At 3 a.m. the station takes its last call. A nurse, a cabbie and a guy cleaning the tunnel have pooled their refunds to buy you one more night.",
		"Flo gives them the keys. For the first time in years, all three hear somebody say good morning."],
		["The Breakfast Club","One booth keeps the lights on",
		"Your royalties buy Dot two fans and eleven minutes of electricity. She saves both for the breakfast rush. A trucker hears the rattling vents and orders an encore.",
		"Every Friday he brings the whole depot. Your first sold-out show seats six."]
	],[
		["Rush Hour","City gives traffic jams a theme song",
		"The Draft gets the drive home. You give the song to the listeners. At five sharp, bus drivers answer the speakers above Dot’s with a chorus of horns.",
		"PU Pay tries to bill the traffic. The jury takes eleven seconds to find that the city was just passing through."],
		["The Second Wind","Diner takes over the airwaves",
		"Dot turns the old billing office into a second Dutch Oven. The first week’s takings keep The Draft on air for a year. Len finally gets a chair with a cushion.",
		"PU Pay’s last meter is mounted by the till. It dispenses mints."]
	],[
		["Free Air","Gas City buys its station back",
		"Your single goes nationwide. Every listener chips in one cent of their refund to buy The Draft. The city tears down the last meter and makes its brass into a key.",
		"The mayor hands you the key to Gas City. You hand it to the guy who locks the public toilets at six."],
		["Solid Gold","Chili pays off the city’s debt",
		"Your record goes platinum. Dot buys PU Pay and puts its engineers to work on the extractor fans. By winter, the Dutch Oven is heating every home on the island.",
		"The first utility bill arrives. Amount due, zero. Under fuel source it just says ‘Barry’."]
	]
]

static func goal(id:String)->String:
	return "Finish without a loss" if id in NO_LOSS else OBJECTIVES.get(id,"")

static func valid(marks:Variant,edition:Variant,done:Dictionary)->bool:
	if not marks is Dictionary or not edition is Dictionary:return false
	for id in marks:
		if not id is String or not done.has(id) or goal(id)=="" or not marks[id] is bool:return false
	if edition.is_empty():return true
	var cleared:Variant=edition.get("clean")
	var total:Variant=edition.get("rated")
	if not done.has("signal") or not cleared is int or not total is int:return false
	return cleared>=0 and cleared<=total and total<=marks.size() and cleared<=marks.values().count(true)

static func freeze(marks:Dictionary)->Dictionary:
	return {"clean":marks.values().count(true),"rated":marks.size()}

static func score(master:Dictionary,edition:Dictionary)->int:
	# Old profiles have no loss history. Use just the saved session when
	# there are no measured jobs. Assist changes timing, never the grade.
	var notes:=float(preload("res://scripts/single_chart.gd").COUNT)
	var live:float=(.7*master.hits+.3*master.perfect)/notes
	var rated:int=edition.get("rated",0)
	if rated==0:return roundi(live*100.)
	return roundi(60.*live+40.*edition.clean/rated)

static func tier(points:int)->int:
	return 2 if points>=LEGEND else 1 if points>=LOCAL else 0

static func story(points:int,side:int)->Array:
	return STORIES[tier(points)][side-1]
