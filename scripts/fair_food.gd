extends RefCounted

# The vendor throws towards the position at release. The shadow stays
# on the boardwalk, giving the player time to block, duck or move.
const Batch:=preload("res://scripts/dog_cart.gd")
const PAINT:=[Color("f24620"),Color("ffc031"),Color("fc62a1")]
const MAX_DISHES:=18
const GRAVITY:=14.72
class Plate:
	var dish:MeshInstance3D
	var splash:MeshInstance3D
	var dot:MeshInstance3D
	var velocity:=Vector3.ZERO
	var start:=Vector3.ZERO
	var end:=Vector3.ZERO
	var age:=.0
	var seconds:=.0
	var splash_time:=.0
	var roll:=.0
	var type:=0
	var aimed:=false
var park:Node3D
var root:=Node3D.new()
var tray:Array[Plate]=[]
var plates:Array[Mesh]=[]
var puddles:Array[Mesh]=[]
var gold:MeshInstance3D
var cursor:=0
var countdown:=.0
var danger:=.0
var thrown:=0
var lid:MeshInstance3D
var watch:=.0
var hush:=.0
var tint:=Color.WHITE
var rng:=RandomNumberGenerator.new()

func build(fair:Node3D)->void:
	park=fair
	rng.seed=49271
	root.name="Food fight"
	park.g.add_child(root)
	var marker:=Batch.new()
	marker.lathe(Vector3.ZERO,[.0,.495,.009,.512,.009,.65,.0,.65],Batch.KETCHUP,Batch.LAMP,28)
	var anchor:=marker.bake()
	for col:Color in PAINT:
		var food:=Batch.new()
		if plates.is_empty():food.dog(Vector3.DOWN*.047,.813)
		elif plates.size()==1:
			food.cap(Vector3.DOWN*.063,.18,.051,Batch.CHALK,Batch.MAT,16)
			food.oval(Vector3.ZERO,Vector3(.169,.085,.18),col,.0,.0,Batch.MAT,12)
			for j in 5:food.oval(Vector3(.065*cos(j*1.26),.057,.065*sin(j*1.26)),Vector3(.048,.052,.048),Batch.MOSS,.0,.0,Batch.MAT,7)
		else:
			food.lathe(Vector3.DOWN*.16,[.0,.102,.289,.133,.303,.136],col,Batch.MAT,16)
			food.cap(Vector3.UP*.147,.143,.024,Batch.CHALK,Batch.MAT,18)
			food._bar(Vector3.UP*.164,Vector3(.058,.339,.013),.012,col)
		plates.append(food.bake())
		var mess:=Batch.new()
		for i in 17:
			var t:float=i*2.41
			var p:=Vector3(cos(t),.0,sin(t))*(.115 if i<6 else rng.randf_range(.247,.57))
			var r:=.213 if i<6 else rng.randf_range(.027,.104)
			mess.oval(p,Vector3(r,.014,r*.892),col,.0,.0,Batch.MAT,7)
		puddles.append(mess.bake())
	for i in MAX_DISHES:
		var p:=Plate.new()
		tray.append(p)
		p.dish=_part(plates[i%3])
		p.splash=_part(puddles[i%3])
		p.dot=_part(anchor)
	var prize:=Batch.new()
	prize.dog(Vector3.ZERO,1.3)
	prize.cap(Vector3.DOWN*.376,.349,.124,Batch.JET,Batch.MAT,32)
	prize.lathe(Vector3.DOWN*.261,[.0,.228,.093,.079,.184,.075,.251,.224],Batch.AMBER,Batch.STEELWORK,16)
	for i in prize.colors.size():prize.colors[i]=Color("ffd74b") if prize.colors[i]!=Batch.JET else Batch.JET
	gold=_part(prize.bake())
	var platter:=Batch.new()
	platter.lathe(Vector3.DOWN*.05,[.0,.34,.021,.385,.096,.431,.113,.419,.064,.329],Batch.CHROME,Batch.STEELWORK,32)
	platter.cap(Vector3.UP*.01,.339,.033,Batch.KETCHUP,Batch.MAT,32)
	platter.cap(Vector3.UP*.041,.287,.008,Batch.AMBER,Batch.MAT,32)
	platter.dog(Vector3.UP*.061,.891)
	lid=_part(platter.bake())

func _part(mesh:Mesh)->MeshInstance3D:
	var p:=MeshInstance3D.new()
	p.mesh=mesh
	p.material_override=park.enamel
	root.add_child(p)
	p.hide()
	return p

func clear()->void:
	if gold:gold.hide()
	if lid:lid.hide()
	for p in tray:
		p.dish.hide()
		p.dot.hide()
		p.splash.hide()
	countdown=.08
	danger=3.5
	watch=.0
	thrown=0
	cursor=0

func toss(origin:Vector3,landing:Vector3,heavy:bool)->void:
	if tray[cursor].aimed and tray[cursor].dish.visible:cursor=(cursor+1)%MAX_DISHES
	var p:=tray[cursor]
	cursor=(cursor+1)%MAX_DISHES
	var span:=origin.distance_to(landing)
	var duration:=1.46 if heavy else clampf(.673+.047*span,.69,1.34)
	p.aimed=heavy
	p.start=origin
	p.end=landing
	p.velocity=(landing-origin)/duration+Vector3.UP*(.5*GRAVITY*duration)
	p.seconds=duration
	p.age=.0
	p.roll=rng.randf_range(7.,13.)
	p.type=thrown%3
	thrown+=1
	p.dish.mesh=plates[p.type]
	p.dish.position=origin
	p.dish.scale=Vector3.ONE*(1.6 if heavy else .908)
	p.dish.show()
	p.splash.hide()
	p.dot.visible=heavy
	if heavy:
		park.g.sound.events.cue(&"yeet",origin,-15.1)
		p.dot.position=landing
		watch=duration

func spray(at:Vector3,count:int)->void:
	for i in count:
		var off:=Vector3.RIGHT.rotated(Vector3.UP,TAU*i/count)*rng.randf_range(1.47,3.2)
		toss(at+Vector3.UP*.89,at+off+Vector3.UP*.071,false)

func _land(p:Plate,event:RefCounted)->void:
	p.dish.hide()
	p.dot.hide()
	p.splash.position=p.end
	p.splash.rotation.y=p.roll
	p.splash.scale=Vector3.ONE*.37
	p.splash.mesh=puddles[p.type]
	p.splash.show()
	p.splash_time=.0
	if p.aimed or hush<=.0:
		var gain:float=-13.16 if p.aimed else -18.71-minf(15.,p.end.distance_to(park.g.player.position)*1.75)
		park.g.sound.events.cue([&"splat0",&"splat1",&"splat2"][p.type],p.end,gain,.876+p.roll*.016)
		hush=.146
	if p.aimed:
		watch=.0
		tint=PAINT[p.type]
		event.splat(p.end)

func advance(event:RefCounted,dt:float)->void:
	hush=maxf(.0,hush-dt)
	countdown-=dt
	watch=maxf(.0,watch-dt)
	if countdown<=.0:
		var i:=(2*thrown+thrown/3)%6
		var to:Vector3=park.SITE+Vector3(rng.randf_range(1.86,4.16)*(1. if i<3 else -1.),.071,rng.randf_range(-6.3,7.31))
		toss(park.booths[i]+Vector3.UP*1.79,to,false)
		countdown=rng.randf_range(.162,.462)
	if event.stage==3 and event.g.boxing.festival:
		danger-=dt
		if danger<=.0:
			var pos:Vector3=event.g.player.position+Vector3.UP*.074
			var i:int=(3 if pos.x<park.SITE.x else 0)+posmod(thrown,3)
			toss(park.booths[i]+Vector3.UP*1.87,pos,true)
			danger=4.71+minf(1.82,.62*event.retries)
	lid.visible=watch>.0 and event.opponent!=null and event.g.boxing.festival
	if lid.visible:
		var actor:Node3D=event.opponent
		var ease:=smoothstep(.0,.16,1.46-watch)
		lid.position=actor.position+Vector3.UP*(.699+.472*ease)-actor.basis.z*.464
		lid.rotation=Vector3(-1.387*ease,actor.rotation.y,.124*sin(event.time*5.))
	for p in tray:
		if p.dish.visible:
			p.age+=dt
			p.dish.position=p.start+p.velocity*p.age-Vector3.UP*(.5*GRAVITY*p.age*p.age)
			p.dish.rotation=Vector3(p.age*p.roll*.47,p.age*p.roll,p.roll*.14)
			if p.aimed:p.dot.scale=Vector3.ONE*(1.41+.28*cos(p.age*19.))
			if p.age>=p.seconds:_land(p,event)
		elif p.splash.visible:
			p.splash_time+=dt
			var scale:=.46+.54*smoothstep(.0,.23,p.splash_time)-smoothstep(2.76,3.4,p.splash_time)
			p.splash.scale=Vector3.ONE*maxf(.01,scale)
			if p.splash_time>=3.4:p.splash.hide()
