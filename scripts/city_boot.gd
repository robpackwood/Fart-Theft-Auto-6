extends "res://scripts/character_mesh.gd"

# The cuff follows the shin, the sole follows the foot. Overlap the
# quarters at a common ring so the leather flexes around the ankle.
const HIDE:=21
const BLACK:=Color("211e23")
const PANEL:=Color("30282a")
const EDGE:=Color("4c3730")
const RUBBER:=Color("15141a")
const BUCKLE:=Color("c3995b")

# Longitudinal sections from toe to heel. The same outline guides the
# welt and the lower edge of the leather above it.
const CUT:=[[-.202,0.,-.068,-.053],[-.2,.013,-.07,-.048],[-.193,.024,-.074,-.039],[-.182,.035,-.077,-.032],
		[-.151,.047,-.084,-.022],[-.125,.053,-.087,-.015],[-.103,.054,-.086,-.005],
		[-.08,.05,-.079,.012],[-.059,.046,-.067,.036],[-.035,.046,-.059,.053],
		[-.012,.049,-.056,.061],[.016,.051,-.056,.064],[.045,.049,-.056,.051],
		[.061,.042,-.056,.018],[.072,.029,-.055,-.001],[.079,0.,-.048,-.037]]
const JOIN:=Vector3(.051,.064,.005)
const SIDES:=48

func shaft(side:float)->ArrayMesh:
	# Turning the quarters in at the ankle keeps a high stride clear
	# of the welt. A pair of soft rolls ease the bend above the instep.
	shape([[-.414,.028,.032,.005],[-.399,.033,.047,.005],[-.379,.044,.059,.005],
		[-.374,JOIN.x,JOIN.y,JOIN.z],[-.37,.052,.062,.005],
		[-.362,.05,.061,.005],[-.354,.051,.062,.001],[-.351,.052,.063,.002],
		[-.343,.052,.062,.005],
		[-.336,.054,.065,.004],[-.33,.052,.063,.005],[-.299,.051,.064,.006],
		[-.257,.056,.074,.008],[-.222,.061,.079,.012],[-.207,.061,.079,.013],
		[-.204,.059,.077,.013],[-.205,.054,.07,.013],
		[-.221,.052,.066,.013],[-.241,.045,.053,.011],[-.244,.0,.0,.011]],BLACK,HIDE,1.,48)
	shape([[-.22,.061,.079,.013],[-.217,.062,.081,.013],[-.207,.062,.081,.013],
		[-.203,.06,.08,.013],[-.204,.055,.075,.013]],PANEL,HIDE,.5,48)
	shape([[-.323,.05,.063,.006],[-.32,.055,.067,.006],[-.297,.055,.067,.006],
		[-.294,.051,.063,.006]],PANEL,HIDE,.5,40)
	for edge:float in [-1.,1.]:
		curve([Vector3(.05*edge,-.374,.008),Vector3(.052*edge,-.337,.008),
			Vector3(.0535*edge,-.278,.021),Vector3(.0585*edge,-.218,.039)],
			[.0016,.0016,.0018,.002],EDGE,.3,HIDE,7)
	var buckle:=[]
	for corner:Vector2 in [Vector2(-1,-1),Vector2(-1,1),Vector2(1,1),Vector2(1,-1),Vector2(-1,-1)]:
		buckle.append(Vector3(side*.055,-.308+.014*corner.x,.005+.019*corner.y))
	sweep(buckle,[.002,.002,.002,.002,.002],BUCKLE,.4,18,8)
	sweep([Vector3(.057*side,-.308,-.016),Vector3(.057*side,-.308,.01)],[.0017,.0014],BUCKLE,.4,18,8)
	oval(Vector3(side*.047,-.308,-.031),Vector3(.003,.004,.004),BUCKLE,.5,.0,18,10)
	return bake()

func foot(side:float)->ArrayMesh:
	# Cross sections from almond toe to heel. Raise the waist off
	# the street, retaining the original contact height at both ends.
	var count:=32
	for layer in 2:
		var start:=positions.size()
		for row:Array in CUT:
			var z:float=row[0]
			var low:float=row[2]+[.0,.009][layer]
			var high:float=[row[2]+.011,row[2]+.017][layer]
			for j in count:
				var a:=TAU*j/count
				var u:=-sin(a)
				var v:=cos(a)
				var x:float=row[1]*signf(u)*pow(absf(u),.78)*1.045
				var y:=lerpf(low,high,.5+.5*signf(v)*pow(absf(v),.59))
				positions.append(Vector3(x-side*.005*smoothstep(.116,.192,-z),y,z))
				radial.append(Vector2(u,v))
		_connect(start,CUT.size(),count,[RUBBER,EDGE][layer],Vector2(SOLE if layer==0 else HIDE,.5))
	_upper(side)
	shape([[-.09,.0001,.0001,.033],[-.09,.04,.036,.033],[-.087,.044,.037,.033],
		[-.081,.045,.038,.032],[-.054,.048,.044,.029],[-.05,.043,.04,.028]],RUBBER,SOLE,.5,36)
	# A continuous forefoot pad fills the space between the tread bars.
	shape([[-.089,.041,.034,-.121],[-.087,.048,.037,-.121],
		[-.081,.049,.04,-.121],[-.078,.044,.035,-.121]],RUBBER,SOLE,.4,40)
	for i in 6:
		var z:=-.154+i*.013
		var w:float=.046-.0024*pow(float(i)-2.5,2.)
		shape([[-.09,.001,.0002,z],[-.09,w-.002,.005,z],[-.089,w,.0057,z],
			[-.083,w+.001,.006,z],[-.08,w,.005,z]],RUBBER,SOLE,.5,16)
	return bake()

# Sweep the vamp from the sole up to the same circular profile that
# closes the shaft. The ankle joint rotates both sets of rim vertices.
func _upper(side:float)->void:
	var start:=positions.size()
	var steps:=18
	for row in steps+1:
		var t:=float(row)/steps
		for j in SIDES:
			var angle:=TAU*j/SIDES
			var ray:=Vector2(sin(angle),cos(angle))
			var z:=lerpf(-.202,.079,.5+.5*ray.y)
			var k:=0
			while k<CUT.size()-2 and z>CUT[k+1][0]:k+=1
			var u:=clampf(inverse_lerp(CUT[k][0],CUT[k+1][0],z),.0,1.)
			var width:=sqrt(lerpf(CUT[k][1]**2,CUT[k+1][1]**2,u))
			var bottom:=lerpf(CUT[k][2],CUT[k+1][2],u)+.012
			var offset:=side*.005*smoothstep(.116,.192,-z)
			var rim:=Vector3(ray.x*JOIN.x,.022,ray.y*JOIN.y+JOIN.z)
			var base:=Vector3(.978*width*signf(ray.x)-offset,bottom,z)
			var forward:=smoothstep(.043,.173,-z)
			var flank:=ray.x*ray.x
			var inset:=base.lerp(rim,.043+.054*flank)
			inset.y+=.011+.007*forward
			var toe:=base.lerp(rim,.292+.086*flank)
			toe.y=lerpf(.006,-.019,forward)-.015*flank
			toe.x*=1.-.109*flank
			var high:=base.lerp(rim,.793)
			high.y=.006-.01*flank
			high.x*=.969
			var path:=[base,inset,toe,high,rim]
			var s:=mini(int(t*4.),3)
			var p:Vector3=path[s].cubic_interpolate(path[s+1],path[maxi(0,s-1)],path[mini(4,s+2)],t*4.-s)
			positions.append(p)
			radial.append(ray)
	_connect(start,steps+1,SIDES,BLACK,Vector2(HIDE,1.))
