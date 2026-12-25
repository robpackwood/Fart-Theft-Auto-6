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

func shirt(woman:bool,street:=false, drape:=PackedVector3Array())->ArrayMesh:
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
		var fold:=.0056*_fold(waist-.007,.014)
		fold+=.0078*_fold(waist-.055+.018*ray.x,.014-.005*side)
		fold+=.0069*_fold(y-.107-.039*ray.x+.015*side,.017-.007*side)
		fold+=.0051*_fold(y-.155-.044*side+.023*ray.x,.012)
		fold*=(.23+.67*smoothstep(.0,.86,side))*smoothstep(-.023,.002,y)
		# The waist and the opposing hip pull a soft diagonal across the
		# front, losing tension as the fabric stretches over the artwork.
		var slack:=smoothstep(-.012,.034,y)*(1.-smoothstep(.176,.256,y))
		var diagonal:=y+.315*p.x-.009*sin(27.*p.x+13.*y)
		fold+=front*slack*(.0048*_fold(diagonal-.092,.014)
			+.0034*_fold(diagonal-.151-.18*p.x,.01))
		var armhole:=smoothstep(.31,.96,side)*(1.-smoothstep(.424,.482,y))
		if woman:armhole*=.48
		fold+=armhole*(.0049*_fold(y-.19-.112*side,.018)+.0037*_fold(y-.32-.05*side,.022))
		# The side seams carry tension from the underarm. Long soft pulls
		# fan toward the waist, with a separate crease below each scapula.
		var tension:=smoothstep(.081,.166,absf(p.x))*(1.-smoothstep(.362,.454,y))
		var bias:=.023*ray.x+.009*sin(19.*y+ray.x)
		fold+=tension*(.0049*_fold(y-.166-.116*side+bias,.017)
			+.0038*_fold(y-.285-.073*side+.54*bias,.013))
		var back:=maxf(0.,ray.y)
		var shoulder_blade:=exp(-pow((absf(p.x)-.088)/.059,2.)-pow((y-.373)/.075,2.))
		fold+=back*(.009*shoulder_blade-.0041*_fold(y-.286-.056*side,.024))
		# Raise the cloth over the collarbone without shifting the neck seam.
		fold+=.0051*front*_fold(y-.451-.104*absf(p.x),.015)*smoothstep(.02,.093,absf(p.x))
		# A rounded front binding slopes down from the shoulder seam.
		p.y-=(.038 if woman else .033)*front*sqrt(front)*smoothstep(.433,.526,y)
		if not woman:
			# The shirt bridges the seam between the chest and deltoid.
			# Flatten its front at the armhole and slope down to the sleeve.
			var yoke:=smoothstep(.328,.432,y)*(1.-smoothstep(.469,.517,y))
			p.z+=ray.y*.027*yoke*side
			p.y-=.014*yoke*side
			fold+=.0023*yoke*_fold(absf(p.x)-.125+.38*(y-.44),.009)
		p.x+=fold*ray.x
		p.z+=fold*ray.y
		radial[k]=Vector2(y,ray.y)
		styles[k].y+=fold*23.
		if woman:
			# Shape the front panel only. Keep a shallow span of stretched
			# jersey across the print and ease it into the underarm seams.
			# Spread the added depth across several rings above and below
			# the widest section. Follow the curved ribs into the side seam.
			# Use a pair of overlapping curved sections. Their shallow
			# centre span keeps the print under continuous tension.
			var level:=p.y-.315
			var arc:=exp(-pow(level/.082,2.))
			var left:=exp(-pow((p.x+.073)/.059,2.))
			var right:=exp(-pow((p.x-.073)/.059,2.))
			var panel:=smoothstep(.002,.112,-p.z)*smoothstep(.145,.236,p.y)*(1.-smoothstep(.405,.478,p.y))
			var rise:float=.015*arc+.021*(left+right)*arc
			# Allow the cloth to curve into the ribs under the print.
			rise+=.010*exp(-pow((level+.043)/.057,2.))
			rise-=.003*exp(-pow((level-.047)/.049,2.))
			p.z-=panel*rise*(1. if street else .91)
			p.x+=panel*ray.x*.007*arc
			var taper:=exp(-pow((p.y-.18)/.097,2.))
			p.x-=ray.x*.009*taper
			p.z-=ray.y*.007*taper
		if street:
			# A heavier jersey falls past the waistband. Add room around the
			# seat and a pair of diagonals from each side seam, with a small
			# return on the underside of the doubled hem.
			var ease:=1.-smoothstep(.325,.487,y)
			var skirt:=1.-smoothstep(.006,.176,y)
			var bias_y:=.051*ray.x+.037*side+.009*sin(ray.x*6.)
			var crease:=.008*_fold(y-.065-bias_y,.016)+.005*_fold(y-.121+.058*side-.024*ray.x,.021)
			crease+=.007*_fold(y-.17-.12*side-.022*ray.x,.018)*side
			crease*=.56*smoothstep(-.019,.023,y)*(.56+.44*side)
			# The warp hangs off the rib cage. Leave air behind the print
			# and taper the doubled edge so it doesn't flare like a skirt.
			var bridge:=smoothstep(.014,.123,y)*(1.-smoothstep(.175,.294,y))
			var edge:=1.-smoothstep(-.026,.092,y)
			var slack_x:=.009 if woman else .012
			var sling:=.005*_fold(y-.079-.47*p.x-.021*side,.017)
			sling-=.004*_fold(y-.042+.32*p.x,.011)
			crease+=sling*side*skirt
			p.x+=ray.x*(crease+ease*slack_x+bridge*.004-edge*.006)
			p.z+=ray.y*(crease+ease*(.011 if woman else .015)+.005*skirt)
			p.z-=front*bridge*(.008 if woman else .005)
			p.y-=skirt*((.014 if woman else .029)-.007*ray.x+.003*sin(4.*ray.x+ray.y))
			p.y+=edge*(.003*cos(5.*ray.x+ray.y)+.002*sin(9.*ray.y+ray.x))
			if y<-.029:p.y+=.009*(-.029-y)/.009
			styles[k].y+=crease*19.
		# Take the length out below the screen print. The seated pattern
		# already stops higher, so the two cuts finish at the same belt.
		var take_up:float=(.054 if woman else .064) if street else .051
		p.y+=take_up*(1.-smoothstep(.0,.218,p.y))
		positions[k]=p
	# Cut the lining from the pattern before the collision fit. A fold
	# crossing the top of the lining must not change the stitch count.
	var rows:=0
	while rows*80<positions.size() && positions[rows*80].y<.112:rows+=1
	# The offline cloth pass replaces only the outside shell. Rebuild its
	# lining after the drape so the two hems never separate in motion.
	if not drape.is_empty():
		assert(street and drape.size() == positions.size())
		positions = drape
	_finish_panel(0,80)
	if street:
		# An inner face on the loose bottom panel is visible from below
		# when the front rides up. It shares the outer spring weights.
		var start:=positions.size()
		for k in rows*80:
			positions.append(positions[k]-normals[k]*.0014)
			normals.append(-normals[k])
			styles.append(styles[k])
			colors.append(colors[k].darkened(.43))
			radial.append(radial[k])
		for i in range(0,triangles.size(),3):
			if maxi(triangles[i],maxi(triangles[i+1],triangles[i+2]))>=rows*80:continue
			triangles.append(start+triangles[i])
			triangles.append(start+triangles[i+2])
			triangles.append(start+triangles[i+1])
	for k in positions.size():
		var smooth_n:=_shoulder_normal(positions[k],signf(positions[k].x),normals[k])
		normals[k]=normals[k].lerp(smooth_n,.65 if woman else 1.).normalized()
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
		# Model the biceps and triceps as separate masses. Let the radial
		# muscle twist toward the thumb while the ulna stays straight.
		var upper:=exp(-pow((p.y+.174)/.066,2.))
		var radius:=exp(-pow((p.y+.398)/.075,2.))
		var outer:=maxf(.0,side*ray.x)
		var inner:=maxf(.0,-side*ray.x)
		var muscle:=(.0082 if woman else .011)*upper
		p.z+=muscle*ray.y*(.58+.42*absf(ray.y))+.0038*elbow*maxf(.0,ray.y)
		p.x+=side*(.0046*outer*radius-.0037*inner*upper+.0024*outer*elbow)
		p.z-=.0031*radius*outer
		positions[k]=p
	_finish_panel(0,40)
	oval(Vector3(.0,-.524,.0),Vector3(.024,.022,.025)*scale_r,skin,.6,.0,ARM_LEFT if left else ARM_RIGHT,26)
	return sleeve_and_trim(woman,left)

func sleeve_and_trim(woman:bool,left:bool)->ArrayMesh:
	var side:=-1. if left else 1.
	var hem:=-.137 if woman else -.189
	# Turn the knit a few centimetres up inside the cuff. With the
	# elbow above the shoulder the camera can see the entire opening.
	var sleeve:=[[hem+.042,.009,.012,-.002],[hem+.024,.041,.043,-.002],
		[hem+.011,.052,.057,-.002],[hem+.003,.055,.061,-.002],[hem,.067,.074,-.002],
		[hem+.003,.069,.075,-.002],[hem+.013,.068,.075,-.003],[hem+.018,.068,.074,-.003]]
	if not woman:
		sleeve.append_array([[-.121,.071,.078,-.005],[-.089,.073,.082,-.004]])
	sleeve.append_array([[-.049,.074,.088,-.003],[-.015,.074,.09,-.002],
		[.008,.072,.085,-.001],[.03,.062,.073,.0],[.044,.048,.057,.0],
		[.053,.031,.037,.0],[.058,.015,.017,.0],[.059,.001,.001,.0]])
	for row:Array in sleeve:
		var ease:=.926 if woman else 1.043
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
		fold+=.0034*tuck*_fold(cuff-.066+.029*ray.y-.01*ray.x,.012)
		if not woman:
			# The sleeve drapes down from the shoulder seam, with the
			# inward part of its cap concealed below the top panel.
			var shoulder:=smoothstep(-.095,.029,p.y)
			p.y-=.009*shoulder
			p.z*=1.-.119*shoulder
			fold+=.0027*tuck*_fold(p.y+.088+.037*ray.x,.011)
		fold+=.003*_fold(cuff-.016,.004)+.0035*tuck*_fold(cuff-.079+.017*ray.x,.011)
		# Pull the underarm up and round the outer edge. Keep the inner
		# return on the same bias as the cuff, even above the shoulder.
		var outside:=ray.x
		var free:=1.-smoothstep(.018,.097,cuff)
		# Bias the sleeve grain toward the axilla. Keep the outer seam
		# straight while short diagonal folds collect on the inside.
		var inset:=smoothstep(.04,.91,-outside)
		var pull:=cuff-.048-.026*ray.y+.009*side
		fold+=inset*tuck*(.004*_fold(pull,.012)+.0024*_fold(pull-.043,.009))
		p.y+=inset*(1.-top)*(.011 if woman else .016)
		p.y-=smoothstep(.18,.84,outside)*top*.009
		p.y+=free*(.009*(1.-outside)-.004*ray.y+.0021*sin(4.*ray.y+side))
		fold+=.0039*tuck*_fold(cuff-.057-.04*outside+.013*ray.y,.012)
		fold*=.89
		p.x+=side*(fold*ray.x-.028*top)
		p.z+=fold*ray.y
		p.y-=.007*top*ray.x+.003*ray.y*(1.-top)
		positions[k]=p
		radial[k].y=cuff
		styles[k].y+=fold*17.
		if k<cap+3*48:styles[k].y-=.45
	_finish_panel(cap,48)
	# Ease the inward normals toward the chest. The cap still rotates with
	# the shoulder and retains its own silhouette as the arm rises.
	for k in range(cap,positions.size()):
		var n:=normals[k]
		var inward:=smoothstep(.0,.83,-radial[k].x)*smoothstep(-.13,-.02,positions[k].y)
		n.x=lerpf(n.x,.46*side,inward*.84)
		var chest:=positions[k]+Vector3((.153 if woman else .178)*side,.444,.0)
		var smooth_n:=_shoulder_normal(chest,side,n)
		normals[k]=n.lerp(smooth_n,.65 if woman else 1.).normalized()
	return accessories(woman,left)

# Y is measured along the outstretched arm. The bands sit just above
# the joint, where the skinned forearm still rotates as one piece.
const FACE:=17
const POLISHED:=18
const HIDE:=22
const WATCH_Y:=-.490

func _band(y:float,width:float,rx:float,rz:float,thickness:float,tint:Color,kind:int)->void:
	var lo:=y-width*.5
	var hi:=y+width*.5
	var b:=minf(.00112,minf(thickness*.41,width*.25))
	shape([[lo,rx-thickness,rz-thickness,.0],
		[lo,rx-b,rz-b,.0],[lo+b,rx,rz,.0],
		[hi-b,rx,rz,.0],[hi,rx-b,rz-b,.0],
		[hi,rx-thickness,rz-thickness,.0],
		[lo,rx-thickness,rz-thickness,.0]],tint,kind,width,48)

func _leather_watch()->void:
	var gold:=Color("d7ad6d")
	var steel:=Color("bfc3cb")
	var black:=Color("352820")
	_band(WATCH_Y,.0238,.0291,.0362,.0043,black,HIDE)
	# Case, inner lip, crystal and winding crown.
	var mount:=Transform3D(Basis(Vector3.BACK,PI*.5),Vector3(.0,WATCH_Y,.0))
	shape([[.023,.012,.012,.0],[.024,.018,.018,.0],[.026,.0202,.0202,.0],
		[.031,.0202,.0202,.0],[.0319,.0196,.0196,.0],[.032,.018,.018,.0]],
		steel,POLISHED,1.,52,mount)
	shape([[.0315,.0186,.0186,.0],[.0326,.0198,.0198,.0],[.0335,.0193,.0193,.0],
		[.0341,.0174,.0174,.0],[.0337,.0165,.0165,.0],[.033,.0164,.0164,.0]],
		gold,POLISHED,1.,52,mount)
	var begin:=positions.size()
	shape([[.033,.0168,.0168,.0],[.0335,.0168,.0168,.0],
		[.0336,.00001,.00001,.0]],Color.WHITE,FACE,1.,52,mount)
	for i in range(begin,positions.size()):
		radial[i]=Vector2(WATCH_Y-positions[i].y,positions[i].z)/.0167
	var crown:=Transform3D(Basis(Vector3.RIGHT,PI),Vector3(-.028,WATCH_Y,.0))
	shape([[.019,.002,.002,.0],[.0204,.003,.003,.0],[.022,.003,.003,.0],
		[.0226,.0026,.0026,.0],[.0227,.00001,.00001,.0]],gold,POLISHED,1.,20,crown)
	for side:float in [-1.,1.]:
		for edge:float in [-1.,1.]:
			var y:=WATCH_Y+edge*.0121
			curve([Vector3(-.0271,y,side*.012),Vector3(-.0254,y,side*.0169),
				Vector3(-.0213,y,side*.022)],[.0021,.0023,.00186],steel,1.,POLISHED,8)
	# Brass buckle, pin and the overlapping leather keeper behind it.
	var clasp:=Vector3(.0284,WATCH_Y,.0)
	curve([clasp+Vector3(.0,-.013,-.006),clasp+Vector3(.0,-.013,.006),
		clasp+Vector3(.0,.013,.006),clasp+Vector3(.0,.013,-.006),
		clasp+Vector3(.0,-.013,-.006)],[.0014,.0014,.0014,.0014,.0014],gold,1.,POLISHED)
	curve([clasp+Vector3(.0,.0,-.007),clasp+Vector3(.002,.0,.006)],
		[.0009,.0008],steel,1.,POLISHED)
	oval(clasp+Vector3(-.0024,.0,.014),Vector3(.0034,.014,.003),black,1.,.0,HIDE,14)

func accessories(woman:bool,left:bool)->ArrayMesh:
	if woman:
		for j in (1 if left else 3):
			var y:=-.506+.011*j
			var rx:=.02594+.00086*j
			var rz:=.0328+.00105*j
			var shade:=Color("ebbc72") if j==1 or left else Color("c78b4f")
			_band(y,.0074,rx,rz,.0031,shade,POLISHED)
			if j==1 or left:
				_band(y,.0023,rx+.00048,rz+.00048,.0012,Color("fad794"),POLISHED)
	elif left:
		_leather_watch()
	else:
		for k in 3:
			var leather:=Color("6b4224") if k==1 else Color("291e1b")
			_band(-.506+.0091*k,.008,.028+.00072*k,.035+.00094*k,.0037,leather,HIDE)
		oval(Vector3(.028,-.497,.0),Vector3(.0021,.011,.005),Color("cba477"),1.,.0,POLISHED,14)
	return bake()
