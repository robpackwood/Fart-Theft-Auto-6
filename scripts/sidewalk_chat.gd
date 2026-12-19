extends RefCounted

# A setup belongs to one passerby and the reply to the other. Both must
# still be within earshot when it is time to deliver the punch line.
const PAIRS := [
	["Did your date laugh when you farted?", "Her dad did. In the other car."],
	["I tried to blame it on the dog.", "You were at the aquarium."],
	["Why’s the steam at the power plant green?", "Dad’s on shift. We had chili."],
	["I did one silent fart in yoga.", "You blew out twelve candles."],
	["I let one go in the elevator.", "What floor is it on now?"],
	["My watch says I climbed nine flights.", "How many beans was that?"],
	["My kid’s first word was excuse me.", "That’s two words. What did you feed him?"],
	["How was your first day at the library?", "Fine, till they heard my silent reading."],
	["You sold your car?", "My pants get better mileage."],
	["I farted during the hearing test.", "Is that why you raised both hands?"],
	["My parrot learned to do my farts.", "Can he say excuse me yet?"],
	["I held it in all through dinner.", "I know. You floated home."]
]
const SPECIAL := {
	"police":["The new police station got a sniffer dog.", "Poor thing. Does it get hazard pay?"],
	"rain":["Whose idea was the clear poncho?", "At least we know who farted."],
	"garden":["The ducks keep following me.", "Well, quit answering them."],
	"night":["That foghorn kept me up all night.", "Sorry. I’ll shut the bedroom window."]
}
var first:Node3D
var second:Node3D
var bubble:Control
var turn:=0
var due:=.0
var next:=16.
var answer:=""
var cursor:=-1
var heard:Dictionary={}

func clear()->void:
	if turn==0:return
	for person:Node3D in [first,second]:
		if is_instance_valid(person) and person.has_meta("portrait"):
			person.get_meta("portrait").listener.partner=null
	if is_instance_valid(bubble):bubble.hide()
	turn=0
	first=null
	second=null
	bubble=null
	answer=""

func _quiet(g:Node3D)->bool:
	if g.current_car or g.stores.inside or g.stores.passage.active or g.heat>0. or g.pursuit.active:return false
	if g.mission<10 or g.wedding.active or g.tax.active or g.lunch.active or g.dash.active or g.club.active:return false
	if g.campaign.live and not g.campaign.logbook.active.is_empty():return false
	if g.immersion.active or g.wrecks.dead or g.boxing.rival or g.metro.ride.active or g.midway.trip.active:return false
	return g.message_time<=0. and g.fart_cooldown<=0. and g.game_interface.gameplay.visible

func _near(g:Node3D,p:Node3D,radius:float)->bool:
	if not is_instance_valid(p) or not p.visible or p.position.distance_squared_to(g.player.position)>radius*radius:return false
	return p.has_meta("portrait") and p.get_meta("flee",.0)<=.0 and not g.injuries.is_active(p)

func _lines(g:Node3D,a:Node3D,b:Node3D)->Array:
	var topic:="rain" if g.city.wet else "night" if g.city.night else ""
	if a.has_meta("garden_route") or b.has_meta("garden_route"):topic="garden"
	for post in g.depot.posts:
		if post.door.distance_squared_to(a.position)<34.*34.:
			topic="police"
			break
	if topic!="" and not heard.has(topic):
		heard[topic]=true
		return SPECIAL[topic]
	if cursor<0:cursor=posmod(int(a.get_meta("index",0))+int(b.get_meta("index",0)),PAIRS.size())
	var pair:Array=PAIRS[cursor]
	cursor=(cursor+1)%PAIRS.size()
	if cursor==0:heard.clear()
	return pair

func _say(g:Node3D,p:Node3D,line:String)->float:
	return g.game_interface.overheard(g.street.speaker(p).to_upper(),line,p,true)

func _find_pair(g:Node3D)->void:
	var near:Array[Node3D]=[]
	for a in g.people:
		if not _near(g,a,6.8) or not g._street_visible(g.player.position,a.position):continue
		for b in near:
			if a.position.distance_squared_to(b.position)>4.*4.:continue
			# The punch line needs a different voice from the setup.
			var cast:Node=g.sound.voices.locals
			if cast.casting("",a,"0")==cast.casting("",b,"0"):continue
			var drift:Vector3=a.get_meta("walk_velocity",Vector3.ZERO)-b.get_meta("walk_velocity",Vector3.ZERO)
			if (a.position-b.position+drift*2.).length_squared()>6.5*6.5:continue
			if not g._street_visible(a.position,b.position):continue
			var pair:=_lines(g,a,b)
			var length:=_say(g,a,pair[0])
			if length<=.0:return
			first=a
			second=b
			first.get_meta("portrait").listener.partner=second.get_meta("portrait")
			second.get_meta("portrait").listener.partner=first.get_meta("portrait")
			turn=1
			answer=pair[1]
			due=g.game_time+maxf(1.94,length+.43)
			bubble=g.game_interface.local_call
			next=g.game_time+90.
			return
		near.append(a)

func update(g:Node3D,voices:Node)->void:
	if turn==0:
		if g.game_time<next:return
		next=g.game_time+1.75
		if voices.gain<=0. or voices.presence>.01 or voices.locals.gap>0. or not _quiet(g):return
		if not is_instance_valid(g.game_interface.local_call) or not g.game_interface.local_call.visible:
			_find_pair(g)
		return
	if not _quiet(g) or not _near(g,first,10.) or not _near(g,second,10.) or first.position.distance_squared_to(second.position)>8.*8.:
		voices.end_exchange()
		return
	if g.game_time<due or voices.locals.duration>0. or voices.locals.gap>0.:return
	if turn==1:
		var length:=_say(g,second,answer)
		turn=2
		due=g.game_time+maxf(2.,length)
		bubble=g.game_interface.local_call
	else:
		clear()
