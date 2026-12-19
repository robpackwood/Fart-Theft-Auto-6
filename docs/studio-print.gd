extends "res://docs/airwaves-print.gd"
# Original faceplates. All legends live on the physical console, so the
# two VU needles and five motorised faders can cross them during playback.
const FILES:=["vinyl-a","vinyl-b","vu","master","turntable","live","standby","lid"]
const SIZE:=[Vector2i(768,768),Vector2i(768,768),Vector2i(960,512),Vector2i(1536,1792),Vector2i(1536,1536),Vector2i(896,320),Vector2i(896,320),Vector2i(768,768)]
const BRICK:=Color("d52f32")
const FACE:=Color("1e2636")
const OFF:=Color("c1c7bf")
const TONES:=[Color("ff8051"),Color("4ef4dd"),Color("ffd65f")]
const C:=HORIZONTAL_ALIGNMENT_CENTER

func run()->void:
	await bake(FILES,SIZE,"studio")

func draw_sheet()->void:
	rng.seed=9703
	match plate:
		0,1:_vinyl(plate)
		2:_vu()
		3:_master()
		4:_phono()
		5,6:_lamp(plate==5)
		7:_coffee()

func _ring(x:float,y:float,r:float,w:float,tint:Color)->void:
	sheet.draw_circle(Vector2(x,y),r,tint,false,w,true)

func _ink(x:float,y:float,width:float,id:String,pt:int,col:Color=OFF)->void:
	_text(x,y,id,pt,T.NARROW,col,C,width)

func _rimtext(mid:Vector2,r:float,words:String,sz:int,step:float,col:Color)->void:
	for i in words.length():
		var rot:=(i-(words.length()-1)*.5)*step
		sheet.draw_set_transform(mid+Vector2.UP.rotated(rot)*r,rot)
		_ink(-20,0,40,words[i],sz,col)
	sheet.draw_set_transform(Vector2.ZERO)

func _vinyl(side:int)->void:
	var paint:Color=TONES[side]
	_block(0,0,768,768,paint)
	_ring(384,384,349,8,NIGHT)
	_ring(384,384,291,3,NIGHT)
	_rimtext(Vector2(384,384),308.,"THE DRAFT  •  GAS CITY  •  97.3 FM",37,.074,NIGHT)
	_text(0,250,"ON   AIR",124,T.HEAD,NIGHT,C,768.)
	_block(0,270,768,233,NIGHT)
	_ink(59,400,229,"33 RPM",68,paint)
	_ink(464,403,235,"SIDE "+("B" if side else "A"),65,paint)
	_ring(384,384,96,3,paint)
	_ring(384,384,73,12,paint)
	_ink(70,585,628,"HORN SECTION" if side else "WIND SECTION",57,NIGHT)
	_ink(70,637,628,"STEREO     •     GC 973",34,NIGHT)

func _vu()->void:
	_block(0,0,960,512,Color("ffe9ae"))
	var origin:=Vector2(480,541)
	for n in 49:
		sheet.draw_set_transform(Vector2.ZERO)
		var a:=(n-24)*.034
		var d:=Vector2.UP.rotated(a)
		var major:=n%4==0
		var ink:=BRICK if n>=36 else NIGHT
		sheet.draw_line(origin+d*460,origin+d*(418. if major else 438.),ink,6. if major else 3.,true)
		if major:
			var p:=origin+d*492.
			sheet.draw_set_transform(p,a)
			_ink(-42,9,84,["20","15","10","7","5","4","3","2","1","0","1","2","3"][n/4],36,ink)
	sheet.draw_set_transform(Vector2.ZERO)
	sheet.draw_arc(origin,411.,-2.39,-1.162,72,NIGHT,4.,true)
	sheet.draw_arc(origin,411.,-1.162,-.755,28,BRICK,16.,true)
	_ink(0,340,960,"VU",112,NIGHT)
	_ink(0,394,960,"PEAK   /   600 Ω",33,NIGHT)
	_ink(44,387,125,"−",68,NIGHT)
	_ink(790,387,125,"+",68,BRICK)
	for i in 32:_block(0,i,960,1,Color(NIGHT,.37*(1.-i/32.)))

func _knob(center:Vector2,radius:float,color:Color)->void:
	for i in 31:
		var d:=Vector2.UP.rotated((i-15.)*.15)
		sheet.draw_line(center+d*radius,center+d*(radius+(19. if i%5==0 else 9.)),color,6. if i%5==0 else 4.,true)
	sheet.draw_circle(center,radius-7,NIGHT,true,-1,true)

func _screw(p:Vector2,r:float)->void:
	sheet.draw_circle(p,r+3,NIGHT,true,-1,true)
	sheet.draw_circle(p-Vector2.ONE*2,r,Color("797d83"),true,-1,true)
	var d:=Vector2.RIGHT.rotated(rng.randf()*PI)*r*.76
	sheet.draw_line(p-d,p+d,NIGHT,7,true)
	sheet.draw_line(p-d.rotated(PI*.5),p+d.rotated(PI*.5),NIGHT,7,true)

func _master()->void:
	_block(0,0,1536,1792,FACE)
	_block(35,35,1466,1722,Color("131927"))
	_block(38,39,1460,1714,Color("293142"))
	_text(92,144,"DRAFT",103,T.HEAD,PAPER)
	_ink(448,125,790,"ON AIR    /    BROADCAST CONSOLE",48,MINT)
	_ink(1270,129,174,"MD  8",42,OFF)
	_block(120,185,1296,4,OFF)
	for i in 5:
		var x:=215+i*276
		var tint:Color=[TONES[0],TONES[1],TONES[2],OFF,MINT][i]
		_block(x-121,235,242,974,Color("222834"))
		_knob(Vector2(x,359),76,OFF)
		_ink(x-118,491,236,"TRIM",31,OFF)
		_block(x-20,577,40,490,NIGHT)
		for j in 31:
			var y:=583+j*16
			var col:=Color("eb9141") if j<6 else OFF
			var w:=42. if j%5==0 else 23.
			_block(x+29,y,w,3,col)
			_block(x-29-w,y,w,3,col)
			if j%5==0:_ink(x+70,y+10,48,["6","0","5","10","15","20","∞"][j/5],24,col)
		_block(x-115,1116,230,68,tint)
		_ink(x-113,1166,226,["WIND","HORN","TILL","AUX","MIX"][i],46,NIGHT)
	_block(73,1261,1390,7,OFF)
	for i in 3:
		var x:=309+i*459
		_block(x-199,1328,398,310,NIGHT)
		_ink(x-176,1714,352,"PAD    0%d"%(i+1),41,TONES[i])
	for x in [70,1466]:
		for y in [70,1724]:_screw(Vector2(x,y),21)

func _phono()->void:
	_block(0,0,1536,1536,Color("212635"))
	_block(34,36,1468,1466,Color("171d2b"))
	_block(39,41,1458,1456,Color("2c3341"))
	_text(89,140,"STEREO   /   973",73,T.HEAD,PAPER,HORIZONTAL_ALIGNMENT_LEFT,616)
	_ink(717,124,338,"QUARTZ   LOCK",38,OFF)
	_ring(682,758,593,17,NIGHT)
	_ring(682,758,615,4,OFF)
	_block(1330,567,42,652,NIGHT)
	for i in 41:
		var y:=573+i*16
		_block(1354,y,69 if i%5==0 else 40,4,OFF)
	_ink(1237,1306,225,"PITCH",38,OFF)
	_ink(130,1267,228,"CUE",39,MINT)
	_ink(371,1439,267,"33    /    45",39,OFF)
	_ink(797,1443,366,"DIRECT    DRIVE",41,OFF)
	for x in [85,1451]:
		for y in [74,1458]:_screw(Vector2(x,y),18)

func _lamp(live:bool)->void:
	var tint:=Color("dc1732") if live else Color("0d3340")
	_block(0,0,896,320,tint)
	_block(12,12,872,296,tint.lightened(.15))
	_block(18,18,860,284,tint)
	_ink(22,238,852,"ON AIR" if live else "STANDBY",234 if live else 198,PAPER if live else MINT)
	for y in range(2,320,5):_block(0,y,896,1,Color(NIGHT,.18))

func _coffee()->void:
	_block(0,0,768,768,Color("f2e0c2"))
	for r in [353,329,261]:_ring(384,384,r,5,Color("bca985"))
	_rimtext(Vector2(384,384),271.,"CAUTION    •    HOT BEANS",42,.106,Color("663528"))
	_text(84,433,"BEAN",179,T.HEAD,Color("633539"),C,600.)
	_ink(84,532,600,"THERE",100,Color("633539"))
	_block(293,654,182,44,NIGHT)
