extends "res://scripts/character_mesh.gd"

# Measurements in head space, before the live pose. The same fittings
# follow the wearer on foot, behind the counter, and in the car.
# Lens plane, lobe X, Y and Z in metres. Locate the piercing on the
# front of each lobe, inside the helix rather than at the skull width.
const FIT:={
	"porter":[.119,.080,.070,.007],"singer":[.109,.077,.072,.006],
	"driver":[.119,.078,.065,.011],"baker":[.101,.075,.074,.007],
	"clerk":[.106,.078,.067,.010],"bartender":[.122,.079,.070,.012],
	"mayor":[.106,.074,.066,.010],"sailor":[.119,.079,.066,.011],
	"dancer":[.105,.074,.066,.010],"reporter":[.102,.074,.070,.011],
	"coach":[.106,.074,.065,.010]
}
const FINISH:=[Color("342628"),Color("ae7a41"),Color("292133"),Color("385453")]
const BRASS:=Color("eaba6e")
static var cache:={}
static var enamel:StandardMaterial3D

static func dress_face(face:MeshInstance3D,label:String,variant:int)->void:
	var style:=posmod(variant*11+4,17)
	var glasses:=style<5
	var jewellery:=style in [1,5,7,8,12,15]
	if not glasses and not jewellery:return
	var key:=label+str(style)
	if not cache.has(key):
		var maker:=new()
		if glasses:maker._spectacles(FIT[label],style)
		if jewellery:maker._earrings(FIT[label],style)
		cache[key]=maker.bake()
		if not enamel:
			enamel=StandardMaterial3D.new()
			enamel.vertex_color_use_as_albedo=true
			enamel.vertex_color_is_srgb=true
			enamel.cull_mode=BaseMaterial3D.CULL_DISABLED
			enamel.metallic=.38
			enamel.roughness=.24
	var part:=MeshInstance3D.new()
	part.name="Accessories"
	part.mesh=cache[key]
	part.material_override=enamel
	part.visibility_range_end=11. if glasses else 5.
	part.visibility_range_end_margin=.45
	part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	face.add_child(part)

func _spectacles(fit:Array,id:int)->void:
	var z:float=fit[0]
	var c:Color=FINISH[id%4]
	var square:=id in [0,3,4]
	var thick:=.00154 if square else .00112
	for side:float in [-1.,1.]:
		var path:=[]
		var width:=[]
		for j in 41:
			var angle:=TAU*j/40.
			var x:=cos(angle)
			var y:=sin(angle)
			if square:
				x=signf(x)*pow(absf(x),.66)
				y=signf(y)*pow(absf(y),.74)
			var u:=.034+x*(.027 if square else .024)
			path.append(Vector3(side*u,.112+y*(.017 if square else .021)+.001*x,z-2.82*u*u))
			width.append(thick*(1.+.296*y))
		sweep(path,width,c,.0,METAL,7)
		var arm:Vector3=path[2]
		var hinge:=arm+Vector3(.005*side,0,-.002)
		sweep([arm,hinge,Vector3(.077*side,.118,.067),Vector3((float(fit[1])-.002)*side,.123,.016),
			Vector3((float(fit[1])-.003)*side,.117,-.002),Vector3((float(fit[1])-.009)*side,.097,-.017)],[.0026,.0026,.0019,.0017,.002,.0024],c)
		oval(hinge+Vector3.BACK*.002,Vector3(.0018,.0009,.001),BRASS,.0,.0,METAL,8)
		var pad:=Vector3(side*.011,.111,z-.004)
		oval(pad,Vector3(.002,.005,.0034),Color("ad8058"),.0,side*.23,METAL,8)
	sweep([Vector3(-.011,.117,z),Vector3(-.006,.12,z+.0006),Vector3(0,.121,z+.001),Vector3(.006,.12,z+.0006),Vector3(.011,.117,z)], [thick,thick,thick,thick,thick],c)

func _earrings(fit:Array,id:int)->void:
	var metal:=BRASS if id%2 else Color("d2dced")
	for side:float in [-1.,1.]:
		var p:=Vector3(fit[1]*side,fit[2],fit[3])
		sweep([p-Vector3(.005*side,0,.008),p],[.00086,.00085],metal,.0,METAL,6)
		oval(p,Vector3.ONE*.0032,metal,.0,.0,METAL,10)
		if id in [7,12,15]:
			var path:=[]
			var widths:=[]
			for j in 25:
				var a:=TAU*j/24.
				path.append(p+Vector3(.005*side*sin(a),.011*(cos(a)-1.),.009*sin(a)))
				widths.append(.00123)
			sweep(path,widths,metal,.0,METAL,7)
		else:
			oval(p+Vector3(side*.0025,0,.0017),Vector3.ONE*.00235,Color("83d6ce") if id==1 else Color("fff6db"),.0,.0,METAL,8)
