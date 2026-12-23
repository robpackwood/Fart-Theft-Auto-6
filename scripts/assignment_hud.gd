extends Control

# Draw in the same 1280 x 720 canvas as the phone. The upper corners are
# reserved for the objective and the mechanic. Captions have their own lane.
const T:=preload("res://scripts/air_type.gd")
const BASE:=Color("0c1225f4")
const SOFT:=Color("a9bbd2")
const COOL:=Color("71e2ff")
const LIME:=Color("bafa51")
const PALE:=T.PAPER
const GOLD:=T.SUN
const HOT:=T.CORAL
const MINT:=T.MINT
const FILL:=Color("24354b")
const DIM:=Color("06091896")
var host:Node
var speech_left:=.0
var speaker:=""
var line:=""
var stamp:=""
var details:=""
var prize:=0
var duration:=0
var time:=.0
var prompt:=""
var hint:=""
var cue:=""
var cue_tint:=MINT
var cue_left:=.0
var mode:=""
var foreground:=false
var frames:Dictionary={}

func setup(owner_job:Node)->void:
	host=owner_job
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	size=Vector2(1280,720)
	name="JobOverlay"

func reset()->void:
	speech_left=.0
	cue_left=.0
	stamp=""
	hint=""
	prompt=""
	foreground=false
	mode=""
	time=.0
	queue_redraw()

func tick(dt:float)->void:
	time+=dt
	speech_left=maxf(.0,speech_left-dt)
	cue_left=maxf(.0,cue_left-dt)
	queue_redraw()

func speech(actor:String,text:String,seconds:float)->void:
	speaker=actor
	line=text
	speech_left=seconds

func notice(text:String,colour:=MINT,seconds:=1.7)->void:
	cue=text
	cue_tint=colour
	cue_left=seconds

func result(text:String,stats:String,amount:int,ms:int)->void:
	stamp=text
	details=stats
	prize=amount
	duration=ms
	speech_left=.0
	cue_left=.0
	prompt=""

func box(bounds:Rect2,tint:=BASE,r:=10)->void:
	# Cache a small set of shapes. Paint animated transparencies with
	# draw_rect or draw_circle without growing this table every frame.
	var key:=Vector2i(tint.to_rgba32(),r)
	if not frames.has(key):
		var shape:=StyleBoxFlat.new()
		shape.bg_color=tint
		shape.set_corner_radius_all(r)
		frames[key]=shape
	draw_style_box(frames[key],bounds)

func word(p:Vector2,text:String,limit:float,points:int,tint:=PALE,face:Font=T.BOLD,align:=HORIZONTAL_ALIGNMENT_LEFT)->void:
	if text=="":return
	var measured:=face.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,points).x
	var fit:=mini(points,floori(points*limit/maxf(measured,1.)))
	draw_string(face,p+Vector2(.0,(fit-points)*.33),text,align,limit,fit,tint)

func centre(p:Vector2,text:String,w:float,points:int,col:=PALE,face:Font=T.BOLD)->void:
	word(p-Vector2(w*.5,0),text,w,points,col,face,HORIZONTAL_ALIGNMENT_CENTER)

func meter(at:Vector2,w:float,h:float,value:float,tint:Color,base:=FILL)->void:
	var r:=h*.5
	var delta:=Vector2(w-h,0)
	draw_line(at,at+delta,base,h,true)
	draw_circle(at,r,base,true,-1.,true)
	draw_circle(at+delta,r,base,true,-1.,true)
	if value<=.001:return
	var fill:=at+delta*clampf(value,.0,1.)
	draw_line(at,fill,tint,h,true)
	draw_circle(at,r,tint,true,-1.,true)
	draw_circle(fill,r,tint,true,-1.,true)

func goal(text:String,progress:int,total:int,accent:=GOLD)->void:
	var left:=Vector2(23,24)
	box(Rect2(left+Vector2(0,3),Vector2(358,86)),DIM,13)
	box(Rect2(left,Vector2(358,86)),BASE,13)
	word(left+Vector2(17,25),host.title().to_upper(),251,17,accent,T.NARROW)
	word(left+Vector2(277,25),"%d / %d"%[progress,total],62,17,SOFT,T.BOLD,HORIZONTAL_ALIGNMENT_RIGHT)
	word(left+Vector2(16,58),text,324,29,PALE,T.HEAD)
	var width:=324./total
	for i in total:
		var tint:=MINT if i<progress else accent if i==progress else FILL
		box(Rect2(left.x+17+i*width,left.y+70,width-4.,5.),tint,2)

func point(world:Vector3)->Vector2:
	return host.g.camera.unproject_position(world)

func marker(world:Vector3,label:String,accent:=GOLD,near:=false)->void:
	var target:=point(world)
	var behind:bool=host.g.camera.is_position_behind(world)
	if behind:target=Vector2(1280,720)-target
	var pin:=target.clamp(Vector2(85,146),Vector2(1195,547 if speech_left>.0 else 588))
	var arrow:=target-pin
	var outside:=arrow.length()>2.
	var axis:=arrow.normalized() if outside else Vector2.DOWN
	if not outside:pin.y+=2.7*sin(4.*time)
	var size_x:=clampf(T.NARROW.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+28.,56.,193.)
	pin.x=clampf(pin.x,size_x*.5+13.,1267.-size_x*.5)
	var center:=pin-axis*29.
	var rect:=Rect2(center-Vector2(size_x*.5,16),Vector2(size_x,32))
	if outside:rect.position=pin-Vector2(size_x*.5,16)-Vector2(axis.x*(size_x*.5+14.),axis.y*29.)
	box(rect.grow(2.),BASE,9)
	box(rect,accent if near else BASE,8)
	centre(rect.get_center()+Vector2(0,6),label,size_x-13.,18,T.INK if near else accent,T.NARROW)
	var side:=axis.orthogonal()
	draw_colored_polygon(PackedVector2Array([pin+axis*4.,pin-axis*9.-side*8.,pin-axis*9.+side*8.]),accent)

func _draw()->void:
	if not host or not host.active or not host.job:return
	if host.finished:
		_finish()
		return
	host.job.overlay(self)
	if foreground:return
	if cue_left>.0:
		var w:=clampf(T.BOLD.get_string_size(cue,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+36.,104.,473.)
		box(Rect2(640.-w*.5,32.,w,36.),BASE,16)
		centre(Vector2(640,56),cue,w-22.,18,cue_tint)
	if speech_left>.0:
		var w:=clampf(T.BOLD.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,21).x+43.,270.,1004.)
		var x:=640.-w*.5
		box(Rect2(x,552.,w,65.),BASE,10)
		word(Vector2(x+18.,574.),speaker.to_upper(),w-40.,16,MINT,T.NARROW)
		word(Vector2(x+18.,602.),line,w-36.,21,PALE,T.BOLD)
	if prompt!="" or hint!="":
		var w:=maxf(T.BOLD.get_string_size(prompt,HORIZONTAL_ALIGNMENT_LEFT,-1,21).x+46.,T.BODY.get_string_size(hint,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+46.)
		w=clampf(w,324.,1006.)
		box(Rect2(640.-w*.5,633.,w,62.),BASE,12)
		centre(Vector2(640,659),prompt,w-32.,21,PALE,T.BOLD)
		centre(Vector2(640,683),hint,w-32.,17,SOFT,T.BODY)

func _finish()->void:
	var t:float=host.clear_time
	var lead:=1.47 if host.id=="heist" else .0
	if lead>.0 and absf(t-lead)<.29:
		var shade:=1.-smoothstep(.052,.29,absf(t-lead))
		draw_rect(Rect2(0,0,1280,720),Color(.025,.034,.062,shade))
	var y:=lerpf(765.,471.,1.-pow(1.-clampf((t-lead)*2.9,.0,1.),3.))
	box(Rect2(270,y,740,215),BASE,18)
	box(Rect2(296,y+21,134,31),MINT,8)
	centre(Vector2(363,y+43),"JOB COMPLETE",118,18,T.INK,T.NARROW)
	word(Vector2(450,y+44),host.title(),409.,23,PALE)
	word(Vector2(864,y+49),"+$%d"%prize,116,34,GOLD,T.HEAD,HORIZONTAL_ALIGNMENT_RIGHT)
	centre(Vector2(640,y+102),stamp,676,41,PALE,T.HEAD)
	var run:="  •  %d:%05.2f"%[duration/60000,fposmod(duration*.001,60.)] if duration else ""
	centre(Vector2(640,y+137),details+run,656,19,MINT)
	draw_line(Vector2(301,y+157),Vector2(980,y+157),FILL,1.)
	if speech_left>.0 and t>.2:
		var w:=clampf(T.BOLD.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x+117.,278.,1034.)
		box(Rect2(640.-w*.5,47,w,41.),BASE,11)
		word(Vector2(656.-w*.5,74),speaker.to_upper(),68.,17,MINT,T.NARROW)
		word(Vector2(728.-w*.5,74),line,w-103.,20,PALE,T.BOLD)
	if t>lead+.58:
		var back:="[A]   Back to the city" if host.g.using_pad else "[Enter]   Back to the city"
		if host.won:
			var album=host.g.bumper_stickers
			var decal:String=album.TEXTS[album.JOB_STICKERS[host.id]]
			word(Vector2(307,y+190),"New sticker   •   "+decal,413,18,GOLD,T.NARROW)
			word(Vector2(726,y+190),back,245,18,SOFT,T.BODY,HORIZONTAL_ALIGNMENT_RIGHT)
		else:centre(Vector2(640,y+190),back,421,19,SOFT)
