extends RefCounted

# Each circuit asks for a different load. Fire when the needle is in
# the mint band. A bad note wastes the breath, never a previous circuit.
const T:=preload("res://scripts/air_type.gd")
const HUD:=preload("res://scripts/assignment_hud.gd")
const REQUEST:=[[.618],[.41,.761],[.652,.314,.786]]
const SPEED:=[.502,.604,.715]
const WINDOW:=[.172,.141,.118]
const PITCH:=[[1.],[1.12246,1.3348],[1.,1.2599,1.4983]]
const TITLE:=["Light Silent But Deli","Restart the streetlights","Light up downtown"]
const BUS:=["DELI","PUFF ST","SKYLINE"]
const BLUNDERS:=[&"pip",&"question",&"flub",&"counter"]
var job:Node3D
var host:Node
var needle:=.0
var forward:=true
var band:=.18
var center:=.56
var hit:=0
var circuit:=0
var misses:=0
var faults:=0
var perfect:=0
var settle:=.0
var feedback:=.0
var wobble:=.0
var pulse:=.0
var kick:=.0
var tag:=""
var success:=false
var time:=.0

func enter(owner_job:Node3D)->void:
	job=owner_job
	host=job.host
	faults=0
	perfect=0
	start()

func start()->void:
	circuit=clampi(job.stage-3,0,2)
	hit=0
	misses=0
	needle=.0
	forward=true
	pulse=.0
	wobble=.0
	kick=.0
	tag=""
	time=.0
	feedback=.0
	settle=2.256 if job.stage==3 else .54
	_choose()

func _choose()->void:
	center=REQUEST[circuit][hit]
	band=WINDOW[circuit]+minf(misses*.039,.113)

func aligned()->bool:
	return absf(center-needle)<=band

func fire()->void:
	if settle>.0 or job.stage>circuit+3:return
	var offset:=absf(needle-center)
	success=aligned()
	kick=1. if success else .44
	wobble=.451 if success else .15
	feedback=.85
	host.g.fart_cooldown=.55
	if not success:
		host.effect(host.g.sound.raspberries.clips[BLUNDERS[faults%BLUNDERS.size()]],-5.45,.89+needle*.445)
		host.sound("brownout",-13.495,.863+needle*.21)
		host.line("bad%d"%(faults%4))
		faults+=1
		misses+=1
		tag="TOO LOW" if needle<center else "TOO HIGH"
		settle=.536
		_choose()
		return
	var pitch:float=PITCH[circuit][hit]
	var last:bool=hit==REQUEST[circuit].size()-1
	host.effect(host.g.sound.raspberries.clips[&"low_c"],-5.368,pitch)
	host.sound("breaker",-12.91,1.03 if not last else .886)
	pulse=1.
	if offset<.034:
		perfect+=1
		tag="DEAD CENTRE"
	else:tag="ON THE GRID"
	hit+=1
	misses=0
	if last:
		host.sound("engage",-11.,1.+.086*circuit)
		job.light(circuit)
	else:
		settle=.76
		_choose()
		forward=center>needle

func animation(dt:float)->void:
	time+=dt
	kick=maxf(.0,kick-dt*1.471)
	wobble=maxf(.0,wobble-dt)
	pulse=maxf(.0,pulse-dt*1.321)
	feedback=maxf(.0,feedback-dt)
	var recoil:=kick*kick*(.78+.22*sin(kick*21.32))
	var lit:=circuit+(1 if job.outage>=.0 else 0)
	job.plant.drive(dt,needle,recoil,lit)
	job.plant.sit(host.hero,dt,needle,recoil,wobble*sin(wobble*22.7))

func step(dt:float)->void:
	var waiting:=settle>.0
	settle=maxf(.0,settle-dt)
	if not waiting:
		var inside:=aligned()
		var pace:float=SPEED[circuit]*(1.-minf(.054*misses,.28))
		needle+=pace*dt*(1. if forward else -1.)
		if needle>=1. or needle<=.0:
			forward=not forward
			needle=clampf(needle,.0,1.)
		if aligned() and not inside:host.sound("relay",-18.681,PITCH[circuit][hit])
	animation(dt)

func camera()->void:
	var drift:=sin(.68*time+circuit*2.)
	var sway:=wobble*sin(wobble*27.)
	var eye:=Vector3(.25*drift+.026*sway,1.321+.062*cos(time*.936)+.062*sway,3.811-.273*pulse)
	var target:=Vector3(.0,.866+.038*sway,-.143)
	host.g.camera.fov=48.32+1.86*sway
	host.g.camera.position=job.plant.to_global(job.plant.CONSOLE+eye)
	host.g.camera.look_at(job.plant.to_global(job.plant.CONSOLE+target))

func overlay(ui:HUD)->void:
	ui.prompt=""
	ui.hint=""
	ui.goal(TITLE[circuit],job.stage,6,T.SUN)
	ui.box(Rect2(971,24,285,86),HUD.BASE,13)
	ui.word(Vector2(989,52),"BREAKER   %02d"%(circuit+1),147,18,T.MINT,T.NARROW)
	ui.word(Vector2(1123,52),BUS[circuit],113,17,T.PAPER,T.NARROW,HORIZONTAL_ALIGNMENT_RIGHT)
	var n:int=REQUEST[circuit].size()
	for i in n:
		var w:=255./n
		ui.box(Rect2(988+i*w,68,w-6.,24),T.MINT if i<hit else T.SUN if i==hit else HUD.FILL,5)
	var prompt:="[RB]    FART" if host.g.using_pad else "[F]    FART"
	var idle:=settle>.0
	var hot:=aligned() and not idle
	var top:=636.
	var ink:=T.MINT if hot else T.PAPER
	var title:=prompt+"   •   NOW!" if hot else prompt+"   in the green"
	var tint:=T.MINT if success else T.CORAL
	if idle:
		title="Get ready" if feedback<=.0 else tag
		ink=tint if feedback>.0 else HUD.SOFT
	ui.box(Rect2(207,top-7,866,74),HUD.BASE,14)
	ui.centre(Vector2(348,top+37),title,244.,25,ink,T.HEAD)
	var light:=Color("597088")
	var base:=Vector2(488,top+33)
	var width:=558.
	ui.meter(base,width+19,19,1.,HUD.FILL)
	for i in range(1,20):
		var mark:=base+Vector2(width*.05*i,0)
		ui.draw_line(mark+Vector2.UP*6.,mark+Vector2.DOWN*6.,light,1.48,true)
	var a:=maxf(.0,center-band)
	var b:=minf(1.,center+band)
	var mid:=base+Vector2.RIGHT*width*center
	var green:=Color("2aae80") if not hot else T.MINT
	ui.draw_rect(Rect2(base+Vector2(a*width,-10),Vector2((b-a)*width,20)),green)
	ui.draw_line(mid+Vector2.UP*10.,mid+Vector2.DOWN*10.,T.INK,3.,true)
	var cursor:=base+Vector2.RIGHT*width*needle
	ui.draw_line(cursor+Vector2.UP*19.,cursor+Vector2.DOWN*19.,T.INK,12.,true)
	ui.draw_line(cursor+Vector2.UP*18.,cursor+Vector2.DOWN*18.,T.SUN,6.,true)
	ui.draw_colored_polygon(PackedVector2Array([cursor+Vector2(0,-10),cursor+Vector2(-10,-22),cursor+Vector2(10,-22)]),T.SUN)
	if feedback>.0 and not idle:
		ui.box(Rect2(560,36,160,36),HUD.BASE,9)
		ui.centre(Vector2(640,61),tag,148,18,tint,T.NARROW)
