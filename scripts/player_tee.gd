extends "res://scripts/tailored_clothes.gd"

# Shared bind points keep the door, steering, boxing and carrying poses.
# Each profile supplies its own chest, waist, shoulder and sleeve cut.
const JERSEY:=Color("151722")
const ARM_LEFT:=19
const ARM_RIGHT:=20

func shirt(woman:bool)->ArrayMesh:
	# Inset waist, bias-cut seams and drape at the side of each hip.
	var profile:=[[-.041,.16,.109,.005],[-.026,.191,.137,.001],[.014,.184,.13,.004],
		[.061,.166,.119,.002],[.107,.154,.114,.0],[.147,.143,.106,.003],
		[.194,.137,.105,.003],[.236,.139,.113,-.001],[.266,.144,.12,-.006],
		[.301,.158,.131,-.014],[.353,.171,.143,-.022],[.382,.168,.139,-.017],
		[.423,.16,.116,-.008],[.453,.17,.096,.0],[.475,.179,.088,.0],
		[.492,.148,.081,.0],[.508,.114,.075,.0],[.524,.081,.071,-.004],[.54,.042,.055,-.006]]
	if not woman:
		profile=[[-.041,.174,.111,.0],[-.029,.203,.152,-.006],[-.019,.204,.15,-.005],
			[.006,.203,.142,-.005],[.036,.196,.142,-.006],[.077,.195,.136,-.01],
			[.14,.192,.141,-.015],[.192,.191,.14,-.014],[.241,.19,.137,-.012],
			[.308,.19,.136,-.009],[.37,.193,.138,-.008],[.408,.191,.127,-.006],
			[.445,.19,.114,-.001],[.466,.186,.102,.002],[.49,.165,.093,.002],
			[.507,.131,.079,.0],[.527,.086,.068,-.004],[.543,.045,.057,-.004]]
	garment(profile,JERSEY,JACKET,1.,72,.114)
	for k in positions.size():
		var p:=positions[k]
		var side:=absf(p.x)
		var panel:=smoothstep(.064,.165,side)
		var fall:=smoothstep(-.039,.046,p.y)*(1.-smoothstep(.312,.423,p.y))
		var fold:=sin(p.y*74.+p.x*15.+sin(p.x*33.)*1.2)*.0033+cos(p.y*147.+p.x*47.)*.0016
		var gather:=cos(66.*p.x+sin(18.*p.y)+3.*p.y)*.0018
		var drape:=(fold*panel+gather)*.18
		p.z+=signf(p.z)*fall*drape
		p.y+=.002*sin(21.*p.x-.83)*(1.-smoothstep(.017,.162,p.y))
		styles[k].y+=drape*fall*13.
		if woman:
			# Shape the front panel only. Keep a shallow span of stretched
			# jersey across the print and ease it into the underarm seams.
			var front:=smoothstep(.01,.121,-p.z)
			var fullness:=smoothstep(.226,.342,p.y)*(1.-smoothstep(.353,.466,p.y))
			var span:=.046-.007*exp(-pow(p.x/.045,2.))
			p.z-=front*fullness*span
		positions[k]=p
	# Recompute the cloth normals after fitting the panels.
	for k in positions.size():
		var j:=k%72
		var tangent:=positions[k-j+(j+1)%72]-positions[k-j+(j+71)%72]
		var sweep_y:=positions[mini(positions.size()-72+j,k+72)]-positions[maxi(j,k-72)]
		normals[k]=tangent.cross(sweep_y).normalized()
	return bake()

func arm(woman:bool,left:bool)->ArrayMesh:
	var skin:=Color("dd9f85") if woman else Color("d59b7e")
	var rows:=[[-.545,.008,.012,0],[-.538,.015,.018,.0],[-.531,.022,.024,.0],[-.523,.028,.029,0],[-.471,.033,.038,.0],
		[-.427,.041,.044,.001],[-.376,.049,.051,.002],[-.323,.048,.049,.003],
		[-.296,.044,.045,.006],[-.282,.044,.047,.005],[-.264,.045,.046,.003],
		[-.214,.054,.054,-.002],[-.157,.059,.059,-.004],[-.108,.061,.066,-.005],
		[-.046,.046,.049,.0],[-.029,.026,.029,.0],[-.003,.001,.001,.0]]
	var scale_r:=.789 if woman else .968
	for row:Array in rows:
		# Keep the watch, palm and elbow aligned while tapering the upper arm.
		var radius:=scale_r
		if not woman:
			radius*=1.-.05*smoothstep(-.474,-.376,row[0])-.08*smoothstep(-.296,-.157,row[0])
		row[1]*=radius
		row[2]*=radius
	shape(rows,skin,ARM_LEFT if left else ARM_RIGHT,1.,40)
	oval(Vector3(.0,-.524,.0),Vector3(.024,.022,.025)*scale_r,skin,.6,.0,ARM_LEFT if left else ARM_RIGHT,26)
	var hem:=-.082 if woman else -.17
	var sleeve:=[[hem,.065,.074,-.002],[hem+.009,.07,.076,-.002],[hem+.023,.068,.075,-.004],
		[-.044,.066,.077,-.002],[-.009,.065,.079,-.001],[.023,.061,.071,.0],
		[.041,.046,.052,.0],[.048,.028,.031,.0],[.052,.001,.001,.0]]
	for row:Array in sleeve:
		var ease:=scale_r if woman else scale_r*.94
		row[1]*=ease
		row[2]*=ease
	garment(sleeve,JERSEY,STRIPE,-1. if left else 1.,42,.24)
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
