extends SceneTree
# Bake original shop graphics and thermal receipts with the game's bundled
# type. Run with a live renderer and the project directory as --path.
const T:=preload("res://scripts/air_type.gd")
const INK:=Color("242732")
const WARM:=Color("f3eccf")
const RED:=Color("c3363b")
const PAPER:=Color("fcf8ed")
const BLACK:=Color("101018")
const MINT:=Color("6ef8d5")
const PLATES:=["sample","horn","calibration","cover","race","turn","finish","arrow"]
const SIZES:=[Vector2i(512,896),Vector2i(512,896),Vector2i(640,256),Vector2i(1024,512),Vector2i(384,1792),Vector2i(384,1792),Vector2i(2048,256),Vector2i(1024,256)]
var sheet:Control
var plate:=0
var rng:=RandomNumberGenerator.new()

func _initialize()->void:
	call_deferred("run")

func run()->void:
	await bake(PLATES,SIZES,"print")

func bake(files:Array,dims:Array,folder:String)->void:
	if DisplayServer.get_name()=="headless":
		quit(1)
		return
	var view:=SubViewport.new()
	view.disable_3d=true
	view.transparent_bg=false
	root.add_child(view)
	sheet=Control.new()
	view.add_child(sheet)
	sheet.draw.connect(draw_sheet)
	for i in files.size():
		plate=i
		view.size=dims[i]
		sheet.size=dims[i]
		view.render_target_update_mode=SubViewport.UPDATE_ONCE
		sheet.queue_redraw()
		await RenderingServer.frame_post_draw
		var im:=view.get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		var path:String="res://assets/"+folder+"/"+files[i]+".png"
		if im.save_png(path)!=OK:
			quit(1)
			return
		print("Printed ",path,"  ",im.get_size())
	quit()

func _text(x:float,y:float,words:String,sz:int,face:Font=T.BODY,col:=INK,align:=HORIZONTAL_ALIGNMENT_LEFT,width:=454.)->void:
	sheet.draw_string(face,Vector2(x,y),words,align,width,sz,col)

func _block(x:float,y:float,w:float,h:float,col:=INK)->void:
	sheet.draw_rect(Rect2(x,y,w,h),col)

func _perforation(y:int)->void:
	for i in 25:_block(34+i*18,y,11,2)

func _item(y:int,words:String,cost:String)->void:
	_text(35,y,words,26)
	_text(22,y,cost,26,T.BOLD,INK,HORIZONTAL_ALIGNMENT_RIGHT)

func _barcode(x:int,y:int,h:int,w:int)->void:
	var i:=0
	while i<w-6:
		var thick:=rng.randi_range(1,3)*2
		_block(x+i,y,thick,h)
		i+=thick+rng.randi_range(1,3)*2

func _thermal()->void:
	_block(0,0,512,896,PAPER)
	_text(33,99,"PU PAY",99,T.HEAD)
	_text(335,57,"GAS CITY",32,T.NARROW)
	_text(336,90,"DIST.  07",28,T.NARROW)
	_block(35,119,440,6)
	_text(36,163,"PERSONAL AIR CHARGE",31,T.NARROW)
	_text(22,163,"02 / 02" if plate else "01 / 02",26,T.BOLD,INK,HORIZONTAL_ALIGNMENT_RIGHT)
	_text(35,205,"SILENT BUT DELI" if plate else "PUFF STREET",26,T.BOLD)
	_text(22,205,"METER  82" if plate else "METER  14",25,T.BODY,INK,HORIZONTAL_ALIGNMENT_RIGHT)
	_perforation(231)
	_item(276,"1   PREMIUM FART","$8.00")
	_item(320,"1   CONVENIENCE FEE","$0.99")
	_item(364,"2   SQUEAKS","$31.00")
	_perforation(389)
	_text(35,453,"TOTAL",55,T.NARROW)
	_text(22,453,"$39.99",58,T.NARROW,INK,HORIZONTAL_ALIGNMENT_RIGHT)
	_block(35,479,440,4)
	_text(31,540,"SAMPLE   #  0008",43,T.NARROW,INK,HORIZONTAL_ALIGNMENT_CENTER)
	for i in 108:
		var q:=i/108.
		var pulse:=exp(-pow((q-.22)*17.,2.))+.84*exp(-pow((q-.62)*21.,2.))
		var h:=3.+pulse*(21.+16.*rng.randf())+3.*sin(22.*q)
		_block(41+i*4,597-h,2,2*h)
	_text(32,673,"RECORDING   /   00:01.27",26,T.BOLD,INK,HORIZONTAL_ALIGNMENT_CENTER)
	_barcode(57,707,65,401)
	_text(34,809,"9   73000   00008   1",24,T.BODY,INK,HORIZONTAL_ALIGNMENT_CENTER)
	_text(34,860,"ALL EMISSIONS FINAL",27,T.NARROW,INK,HORIZONTAL_ALIGNMENT_CENTER)
	# Roller marks in the ink only. The shader supplies paper fibres.
	for i in 81:
		_block(0,rng.randi_range(0,896),512,1,Color(PAPER,.11+rng.randf()*.23))
	for i in 5:_block(rng.randi_range(0,503),0,1,896,Color(PAPER,.26))

func _inspection()->void:
	_block(0,0,640,256,WARM)
	_block(0,0,640,72,RED)
	_text(24,53,"CALIBRATION  /  PASSED",52,T.NARROW,PAPER,HORIZONTAL_ALIGNMENT_LEFT,616.)
	_text(22,116,"DEPT. OF AIR QUALITY",33,T.BOLD)
	_text(22,157,"TESTED BY  /  SID P. HONK",32,T.NARROW)
	_barcode(23,174,57,369)
	sheet.draw_circle(Vector2(521,163),78,RED,false,6.,true)
	sheet.draw_circle(Vector2(521,163),68,RED,false,2.,true)
	_text(460,177,"08",83,T.HEAD,RED,HORIZONTAL_ALIGNMENT_CENTER,118)
	_text(457,208,"ISLAND",24,T.NARROW,RED,HORIZONTAL_ALIGNMENT_CENTER,128)

func _housing()->void:
	_block(0,0,1024,512,BLACK)
	_block(16,16,992,480,Color("30394b"))
	_block(20,20,984,472,INK)
	_block(42,42,940,242,Color("ea3051"))
	_text(67,240,"PU PAY",217,T.HEAD,PAPER,HORIZONTAL_ALIGNMENT_LEFT,590)
	for i in 3:
		sheet.draw_arc(Vector2(797,172),51.+i*27.,-PI*.5,PI*.5,56,PAPER,14,true)
	sheet.draw_circle(Vector2(793,172),19,PAPER,true,-1.,true)
	_text(48,364,"PERSONAL AIR MONITOR",70,T.NARROW,PAPER,HORIZONTAL_ALIGNMENT_LEFT,780)
	_text(49,435,"SIDEWALK DIVISION   /   GRADE A",47,T.BOLD,MINT,HORIZONTAL_ALIGNMENT_LEFT,856)
	for i in 9:
		for j in 11:sheet.draw_circle(Vector2(859+i*13,318+j*12),4,BLACK,true,-1.,true)

func draw_sheet()->void:
	rng.seed=731
	match plate:
		0,1:_thermal()
		2:_inspection()
		3:_housing()
		4,5:_flag(plate==5)
		6:_finish()
		7:_chevrons()

const NIGHT:=Color("0e1224")
const SPRINT:=Color("30ffd8")
const BEND:=Color("ffb615")
func _checker(x:int,y:int,dim:int,cols:int,rows:int,tint:Color)->void:
	for i in cols:
		for j in rows:
			if (i+j)%2==0:_block(x+i*dim,y+j*dim,dim,dim,tint)

func _seam(w:int,h:int)->void:
	for y in [7,h-7]:
		for i in range(2,w,11):
			_block(i,y,7,2,Color("00000075"))
			_block(i,y+2,7,1,Color("ffffff82"))
	for x in [8,w-9]:
		for i in range(2,h,11):
			_block(x,i,2,7,Color("00000075"))
			_block(x+2,i,1,7,Color("ffffff82"))

func _flag(turn:bool)->void:
	var tint:=BEND if turn else SPRINT
	_block(0,0,384,1792,tint)
	_checker(0,0,48,8,4,NIGHT)
	for i in 2:
		var y:=217.+139*i
		sheet.draw_colored_polygon(PackedVector2Array([Vector2(25,y+85),Vector2(192,y),Vector2(359,y+85),Vector2(359,y+164),Vector2(192,y+79),Vector2(25,y+164)]),NIGHT)
	sheet.draw_set_transform(Vector2(0,1502),-PI*.5)
	_text(0,239,"THE DRAFT",239,T.HEAD,NIGHT,HORIZONTAL_ALIGNMENT_CENTER,986)
	_text(0,335,"9 7 . 3    F M     /     G A S   C I T Y",66,T.NARROW,NIGHT,HORIZONTAL_ALIGNMENT_CENTER,986)
	sheet.draw_set_transform(Vector2.ZERO)
	_block(0,1530,384,262,NIGHT)
	_text(0,1717,"97.3",196,T.HEAD,tint,HORIZONTAL_ALIGNMENT_CENTER,384)
	_seam(384,1792)

func _finish()->void:
	_block(0,0,2048,256,NIGHT)
	_checker(0,0,32,11,8,PAPER)
	_checker(1696,0,32,11,8,PAPER)
	_block(368,12,1312,232,BEND)
	_text(384,197,"F I N I S H",211,T.HEAD,NIGHT,HORIZONTAL_ALIGNMENT_CENTER,1280)
	_seam(2048,256)

func _chevrons()->void:
	_block(0,0,1024,256,NIGHT)
	for i in 5:
		var x:=i*196.+28.
		sheet.draw_colored_polygon(PackedVector2Array([Vector2(x,17),Vector2(x+80,17),Vector2(x+175,128),Vector2(x+80,239),Vector2(x,239),Vector2(x+95,128)]),BEND)
	for i in 115:
		for j in 28:sheet.draw_circle(Vector2(6+i*9,6+j*9),2,Color("09132f53"))
	_seam(1024,256)
