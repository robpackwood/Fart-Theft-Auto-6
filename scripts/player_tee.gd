extends "res://scripts/tailored_clothes.gd"

# Shared bind points keep the door, steering, boxing and carrying poses.
# Each profile supplies its own chest, waist, shoulder and sleeve cut.
const JERSEY:=Color("151722")
const ARM_LEFT:=19
const ARM_RIGHT:=20

# A ridge with a shallow hollow just below it. Use different widths along
# each fold to gather cloth at the seams and ease it out over the print.
func _fold(distance:float,width:float)->float:
	var t:=distance/width
	return exp(-t*t)-.61*exp(-(t+1.35)*(t+1.35))

func _finish_panel(start:int,columns:int)->void:
	for k in range(start,positions.size()):
		var j:=(k-start)%columns
		var tangent:=positions[k-j+(j+1)%columns]-positions[k-j+(j+columns-1)%columns]
		var sweep_y:=positions[mini(positions.size()-columns+j,k+columns)]-positions[maxi(start+j,k-columns)]
		normals[k]=tangent.cross(sweep_y).normalized()

# The sleeve turns independently of the chest, but both pieces of cloth
# round the same shoulder. Share the slope where the two panels overlap.
func _shoulder_normal(p:Vector3,side:float,n:Vector3)->Vector3:
	var slope:=Vector3(side*maxf(.009,absf(p.x)-.131),maxf(.0,p.y-.39),p.z*1.24)
	var weight:=smoothstep(.335,.427,p.y)*smoothstep(.115,.179,absf(p.x))
	return n.lerp(slope.normalized(),weight*.87).normalized()

func shirt(woman:bool)->ArrayMesh:
	# Turn in the hem, then taper to the rib cage. Both necklines share the
	# same binding and end beneath the animated throat, even on a head turn.
	var profile:=[[-.038,.169,.119,.003],[-.032,.188,.137,.002],[-.026,.19,.139,.002],
		[-.013,.186,.135,.002],[.014,.179,.132,.002],[.065,.161,.12,.0],
		[.115,.144,.11,.001],[.168,.133,.104,.002],[.208,.134,.108,.001],
		[.26,.144,.126,-.005],[.305,.158,.136,-.011],[.348,.17,.143,-.021],
		[.38,.167,.138,-.017],[.418,.163,.121,-.009],[.447,.161,.108,-.004],
		[.468,.155,.096,-.002],[.486,.141,.087,-.002],[.502,.112,.081,-.004]]
	if not woman:
		profile=[[-.039,.176,.117,.0],[-.032,.2,.149,-.006],[-.026,.201,.151,-.006],
			[-.013,.2,.148,-.006],[.014,.195,.147,-.008],[.058,.188,.144,-.011],
			[.111,.182,.14,-.015],[.164,.18,.137,-.015],[.212,.179,.132,-.011],
			[.268,.185,.134,-.008],[.312,.191,.137,-.009],[.37,.194,.138,-.008],
			[.407,.203,.132,-.006],[.438,.209,.121,-.003],[.463,.207,.109,-.001],
			[.48,.193,.096,.0],[.493,.165,.089,-.001],[.502,.126,.082,-.004]]
	profile.append_array([[.507,.103,.079,-.005],[.511,.097,.08,-.006],[.52,.082,.077,-.008],
		[.527,.069,.071,-.009],[.529,.061,.066,-.009],[.528,.049,.056,-.008],[.523,.001,.001,.0]])
	garment(profile,JERSEY,JACKET,1.,80,.12)
	for k in positions.size():
		var p:=positions[k]
		var ray:=radial[k]
		var side:=ray.x*ray.x
		var front:=maxf(-ray.y,.0)
		var y:=p.y
		# The cloth slides up over each hip. Lift the seam and carry its
		# tension diagonally across the belly, leaving the centre relaxed.
		var pull:=side*(.036+.008*ray.x)+.012*ray.x*ray.y
		var hem:=.49*pull-.004*front
		p.y+=hem*(1.-smoothstep(-.013,.14,y))
		var waist:=y-pull
		var fold:=.0046*_fold(waist-.007,.014)
		fold+=.0059*_fold(waist-.055+.018*ray.x,.014-.005*side)
		fold+=.0053*_fold(y-.107-.039*ray.x+.015*side,.017-.007*side)
		fold+=.0038*_fold(y-.155-.044*side+.023*ray.x,.012)
		fold*=(.39+.61*smoothstep(.0,.86,side))*smoothstep(-.023,.002,y)
		var armhole:=smoothstep(.31,.96,side)*(1.-smoothstep(.424,.482,y))
		if woman:armhole*=.48
		fold+=armhole*(.0049*_fold(y-.19-.112*side,.018)+.0037*_fold(y-.32-.05*side,.022))
		# A rounded front binding slopes down from the shoulder seam.
		p.y-=(.029 if woman else .026)*front*sqrt(front)*smoothstep(.433,.526,y)
		if not woman:
			# The shirt bridges the seam between the chest and deltoid.
			# Flatten its front at the armhole and slope down to the sleeve.
			var yoke:=smoothstep(.328,.432,y)*(1.-smoothstep(.469,.517,y))
			p.z+=ray.y*.027*yoke*side
			p.y-=.009*yoke*side
			fold+=.0023*yoke*_fold(absf(p.x)-.125+.38*(y-.44),.009)
		p.x+=fold*ray.x
		p.z+=fold*ray.y
		radial[k]=Vector2(y,ray.y)
		styles[k].y+=fold*21.
		if woman:
			# Shape the front panel only. Keep a shallow span of stretched
			# jersey across the print and ease it into the underarm seams.
			var fullness:=smoothstep(.208,.348,p.y)*(1.-smoothstep(.344,.469,p.y))
			var span:float=.042-.004*exp(-pow(p.x/.045,2.))
			p.z-=smoothstep(.01,.121,-p.z)*fullness*span
		positions[k]=p
	_finish_panel(0,80)
	if not woman:
		for k in positions.size():
			normals[k]=_shoulder_normal(positions[k],signf(positions[k].x),normals[k])
	return bake()

func arm(woman:bool,left:bool)->ArrayMesh:
	var skin:=Color("dd9f85") if woman else Color("d59b7e")
	var side:=-1. if left else 1.
	var rows:=[[-.545,.008,.012,0],[-.538,.015,.018,.0],[-.531,.022,.024,.0],[-.523,.028,.029,0],
		[-.503,.03,.032,.0],[-.474,.033,.037,.0],[-.451,.035,.04,-.001],
		[-.424,.039,.044,-.002],[-.391,.046,.05,-.003],[-.366,.049,.052,-.003],
		[-.342,.049,.051,-.001],[-.32,.047,.048,.002],[-.303,.045,.046,.005],
		[-.289,.044,.046,.007],[-.281,.044,.046,.007],[-.27,.043,.044,.004],
		[-.25,.046,.047,.0],[-.229,.05,.053,-.002],[-.206,.055,.057,-.005],
		[-.182,.058,.06,-.005],[-.158,.058,.061,-.004],[-.126,.058,.062,-.003],
		[-.09,.061,.063,-.002],[-.053,.057,.057,.0],[-.028,.039,.04,.0],[-.003,.001,.001,.0]]
	var scale_r:=.789 if woman else .968
	for row:Array in rows:
		# Keep the watch, palm and elbow aligned while tapering the upper arm.
		var radius:=scale_r
		if not woman:
			radius*=1.-.05*smoothstep(-.474,-.376,row[0])-.08*smoothstep(-.296,-.157,row[0])
		row[1]*=radius
		row[2]*=radius
	shape(rows,skin,ARM_LEFT if left else ARM_RIGHT,1.,40)
	# The outside of the forearm swells below the elbow. Keep the wrist
	# centre fixed while rolling the inside edge toward the thumb.
	for k in positions.size():
		var p:=positions[k]
		var ray:=radial[k]
		var forearm:float=exp(-pow((p.y+.36)/.051,2.))
		var elbow:float=exp(-pow((p.y+.286)/.019,2.))
		p.x+=side*(.004*forearm-.0028*elbow)
		p.z+=.0031*elbow*maxf(.0,ray.y)
		p.z-=.0027*forearm*ray.x*side
		positions[k]=p
	_finish_panel(0,40)
	oval(Vector3(.0,-.524,.0),Vector3(.024,.022,.025)*scale_r,skin,.6,.0,ARM_LEFT if left else ARM_RIGHT,26)
	var hem:=-.082 if woman else -.17
	var sleeve:=[[hem+.003,.055,.061,-.002],[hem,.067,.074,-.002],
		[hem+.003,.069,.075,-.002],[hem+.013,.068,.075,-.003],[hem+.018,.068,.074,-.003]]
	if not woman:
		sleeve.append_array([[-.121,.071,.078,-.005],[-.089,.073,.082,-.004]])
	sleeve.append_array([[-.049,.074,.088,-.003],[-.015,.074,.09,-.002],
		[.008,.072,.085,-.001],[.03,.062,.073,.0],[.044,.048,.057,.0],
		[.053,.031,.037,.0],[.058,.015,.017,.0],[.059,.001,.001,.0]])
	for row:Array in sleeve:
		var ease:=.801 if woman else .953
		row[1]*=ease
		row[2]*=ease
	var cap:=positions.size()
	garment(sleeve,JERSEY,STRIPE,side,48,.38)
	for k in range(cap,positions.size()):
		var p:=positions[k]
		var ray:=radial[k]
		# Extend the cap toward the neck so its tangent meets the sloping
		# shoulder. Keep the loose turned hem clear of the flexing biceps.
		var top:=smoothstep(-.04,.06,p.y)
		var cuff:=p.y-hem
		var tuck:=smoothstep(.013,.051,cuff)*(1.-smoothstep(-.046,.026,p.y))
		var fold:=tuck*.0026*_fold(cuff-.041-.024*ray.x,.012)
		if not woman:
			# The sleeve drapes down from the shoulder seam, with the
			# inward part of its cap concealed below the top panel.
			var shoulder:=smoothstep(-.095,.029,p.y)
			p.y-=.009*shoulder
			p.z*=1.-.119*shoulder
			fold+=.0027*tuck*_fold(p.y+.088+.037*ray.x,.011)
		p.x+=side*(fold*ray.x-.019*top)
		p.z+=fold*ray.y
		p.y-=.007*top*ray.x+.003*ray.y*(1.-top)
		positions[k]=p
		radial[k].y=cuff
		styles[k].y+=fold*17.
	_finish_panel(cap,48)
	# Ease the inward normals toward the chest. The cap still rotates with
	# the shoulder and retains its own silhouette as the arm rises.
	for k in range(cap,positions.size()):
		var n:=normals[k]
		var inward:=smoothstep(.0,.83,-radial[k].x)*smoothstep(-.13,-.02,positions[k].y)
		n.x=lerpf(n.x,.46*side,inward*.84)
		if woman:
			normals[k]=n.normalized()
		else:
			var chest:=positions[k]+Vector3(.178*side,.444,.0)
			normals[k]=_shoulder_normal(chest,side,n)
	if woman:
		for j in (1 if left else 3):
			var y:=-.524+.012*j
			# Taper the bracelets with the arm and roll both edges in to
			# meet the skin. Keep a small gap between the metal bands.
			var r:=.026+.001*j
			var z:=.028+.0015*j
			shape([[y,.021,.022,.0],[y,r,z,.0],[y+.0014,r+.0008,z+.0008,.0],
				[y+.0075,r+.0008,z+.0008,.0],[y+.009,r,z,.0],[y+.009,.021,.022,.0]],
				Color("ecc890") if j==1 or left else Color("d1d6e1"),METAL,.8,36)
	else:
		if not left:
			for k in 3:
				var y:=-.514+.009*k
				shape([[y,.034,.035,.0],[y+.002,.035,.036,.0],[y+.008,.035,.036,.0],[y+.009,.034,.035,.0]],Color("c18a3c") if k==1 else JERSEY,LEATHER,.6,36)
		if left:
			shape([[-.51,.036,.04,.0],[-.507,.04,.042,.0],[-.478,.04,.042,.0],[-.475,.036,.04,.0]],JERSEY,LEATHER,.64,32)
			oval(Vector3(-.039,-.492,.0),Vector3(.007,.023,.023),Color("b7b8bf"),.5,.0,METAL,24)
			oval(Vector3(-.045,-.492,.0),Vector3(.004,.019,.019),Color("12181c"),.5,.0,LENS,24)
	return bake()
