extends SceneTree

# Optional bake for The Finger. Read the portrait locally, keeping only
# differences in skin reflectance across the measured facial landmarks.
# The full image, background, hair and eye reflections never enter the pack.
const SIZE := Vector2i(576,864)
const OUT := "res://assets/portraits/finger_tone.res"
var levels:Array[Image]=[]
var cafe:Array[Image]=[]
var sun:Array[Image]=[]

func sample(p:Vector2,level:int,stack:Array[Image])->Vector3:
	var im=stack[level]
	var q=p*Vector2(im.get_size())/Vector2(stack[0].get_size())-Vector2(.5,.5)
	q=q.clamp(Vector2.ZERO,Vector2(im.get_size())-Vector2(1.001,1.001))
	var pix=Vector2i(q.floor())
	var t=q-q.floor()
	var a=im.get_pixelv(pix).lerp(im.get_pixelv(pix+Vector2i.RIGHT),t.x)
	var b=im.get_pixelv(pix+Vector2i.DOWN).lerp(im.get_pixelv(pix+Vector2i.ONE),t.x)
	var c=a.lerp(b,t.y)
	return Vector3(c.r,c.g,c.b)

func contrast(p:Vector2,stack:Array[Image],radius:int,weight:float)->float:
	const AXIS:=Vector3(.42,.47,.11)
	var a=.072+sample(p,0,stack).dot(AXIS)
	var b=.072+sample(p,radius,stack).dot(AXIS)
	var c=.072+sample(p,radius+2,stack).dot(AXIS)
	return clampf(log(a/b)+weight*log(b/c),-.34,.186)

func detail(x:float,y:float)->float:
	var ax=absf(x)
	var side=smoothstep(46.,69.,ax)
	var oval=1.-smoothstep(46.,65.,ax)
	var tone:=0.
	# The cafe view is nearly straight on. Use its brow creases, lower
	# eyelids and cheek folds, correcting the roll using the pupil line.
	var t=112.-y
	var h=3.12*t if t<0. else 2.77*t
	var w=x*3.11+side*17.-12.*(1.-smoothstep(4.,29.,ax))*smoothstep(12.,40.,t)*(1.-smoothstep(43.,62.,t))
	var p=Vector2(425.,512.)+Vector2(w,h).rotated(-.15)
	var lid=Vector2((ax-31.)*.36,y-112.).length()
	var blend=oval*smoothstep(4.,8.,lid)*(1.-smoothstep(150.,167.,y))
	# Keep the diagonal shirt edge and collar beyond both sides of the chin.
	blend*=smoothstep(14.+.48*ax,29.+.52*ax,y)*smoothstep(5.,10.,Vector2(maxf(0.,ax-31.),y-44.).length())
	blend*=smoothstep(8.,13.,Vector2(maxf(0.,ax-11.),y-67.).length())
	if blend>0.:
		tone+=contrast(p,cafe,4,.62)*blend*.49
	# Daylight supplies beard and forehead texture. Exclude all eyewear,
	# including the bridge and the shadows cast on the upper cheeks.
	var height=815.-(y-44.)*4.17
	var across=x*4.18
	var coord=Vector2(432.+across+.063*(height-815.),height-.085*across)
	var upper=smoothstep(147.,158.,y)*(1.-smoothstep(181.-15.*side,194.-18.*side,y))
	var lower=(1.-smoothstep(68.,78.,y))*smoothstep(-5.+.011*ax*ax,9.+.012*ax*ax,y)
	lower*=smoothstep(1.,4.,Vector2(maxf(0.,ax-32.),y-44.).length())
	lower*=smoothstep(8.,13.,Vector2(maxf(0.,ax-12.),y-67.).length())
	var strength=oval*(.46*upper+.63*lower)
	if strength>0.:
		tone+=contrast(coord,sun,3,.61)*strength
	return clampf(tone,-.32,.145)

func pigment(x:float,y:float)->Color:
	var ax=absf(x)
	# All distances on the rig are millimetres. Align the canthi, the tail
	# of the brow, the fold of each cheek and the two corners of the mouth
	# separately to account for yaw and the higher camera in the reference.
	var depth=smoothstep(48.,74.,ax)
	var lower=1.-smoothstep(40.,110.,y)
	var px=300.+x*2.61+depth*16.+lower*16.
	px+=smoothstep(30.,65.,ax)*(10.+4.*signf(x))
	px-=(1.-smoothstep(4.,27.,ax))*smoothstep(41.,71.,y)*(1.-smoothstep(89.,114.,y))*15.
	var py=369.+(112.-y)*(2.52 if y>112. else 2.43)-.164*x
	py+=smoothstep(45.,98.,112.-y)*5.
	var mask=1.-smoothstep(45.,61. if x<0. else 70.,ax)
	mask*=1.-smoothstep(170.,196.-17.*depth,y)
	mask*=smoothstep(-6.+depth*20.,12.+depth*18.,y)
	mask*=smoothstep(156.,178.,px)*(1.-smoothstep(462.,488.,px))
	# The near jaw turns out of view before the far side. Follow its outline
	# down to the chin so there is no contribution from the shirt collar.
	var border=167.+.33*maxf(0.,py-493.)+.58*maxf(0.,py-571.)
	mask*=smoothstep(border+7.,border+29.,px)
	mask*=1.-smoothstep(619.,653.,py)
	# Live eyelids, the rims of the nose and the moving lip loops supply
	# their own edges. Do not let dark pixels cast a second static shadow.
	mask*=smoothstep(8.,14.,Vector2((ax-31.)*.51,y-112.).length())
	mask*=smoothstep(11.,18.,Vector2(ax*.55,y-69.).length())
	mask*=smoothstep(6.,10.,Vector2(maxf(0.,ax-25.),y-43.).length())
	var skin=Vector3(.849,.646,.512)
	if mask>0.:
		var p=Vector2(px,py)*Vector2(levels[0].get_size())/Vector2(700.,746.)
		var fine=sample(p,1,levels).lerp(sample(p,2,levels),.53)
		var local=sample(p,4,levels)
		var broad=sample(p,6,levels)
		# Remove room lighting by comparing local tones to their surround
		# in log space. Preserve small marks and the natural unevenness of
		# the eyebrow and smile folds under new directional lighting.
		var axis=Vector3(.42,.47,.11)
		var high=log((.074+fine.dot(axis))/(.074+local.dot(axis)))
		var mid=log((.074+local.dot(axis))/(.074+broad.dot(axis)))
		var chroma=clampf((fine.x-fine.y)-(broad.x-broad.y),-.068,.068)
		var glabella=smoothstep(78.,102.,y)*(1.-smoothstep(131.,149.,y))
		var cheek=1.-smoothstep(.0,18.,absf(y-74.))
		var feature=maxf(glabella,cheek*smoothstep(18.,26.,ax))
		var gain=clampf((.54*high+.44*mid)*(.58+.32*feature),-.32,.112)
		skin*=1.+mask*gain*.54
		skin+=Vector3(.14,-.46,-.38)*chroma*mask
	skin*=1.+detail(x,y)
	return Color(skin.x,skin.y,skin.z)

func measure(path:String,framing:Vector2i,stack:Array[Image])->bool:
	var photo=Image.load_from_file(path)
	if not photo or photo.get_size()!=framing:
		return false
	stack.append(photo)
	for i in range(1,7):
		var next=Image.create_from_data(photo.get_width(),photo.get_height(),false,photo.get_format(),photo.get_data())
		next.resize(photo.get_width()>>i,photo.get_height()>>i,Image.INTERPOLATE_LANCZOS)
		stack.append(next)
	return true

func _initialize()->void:
	var args=OS.get_cmdline_user_args()
	if args.size()!=3 or not measure(args[0],Vector2i(1358,1448),levels) or not measure(args[1],Vector2i(914,996),cafe) or not measure(args[2],Vector2i(1078,1126),sun):
		push_error("Expected the original, cafe and daylight references with the calibrated framing.")
		quit(1)
		return
	var field=Image.create(SIZE.x,SIZE.y,false,Image.FORMAT_RGB8)
	for j in SIZE.y:
		for i in SIZE.x:
			field.set_pixel(i,j,pigment((i+.5)*.25-72.,206.-(j+.5)*.25))
	field.generate_mipmaps()
	var status=ResourceSaver.save(ImageTexture.create_from_image(field),OUT,ResourceSaver.FLAG_COMPRESS)
	print("Baked skin reflectance ",SIZE," ",status)
	quit(0 if status==OK else 1)
