extends "res://scripts/counter_fittings.gd"

const MUSTARD:=Color("ffbd16")
const KETCHUP:=Color("dc3021")
const STRIPE_RED:=Color("d12525")
const BUN:=Color("eb9c48")
const MEAT:=Color("b53d23")
const ENAMEL:=Color("15465a")

func dog(at:Vector3,scale:float)->void:
	for offset in [-1.,1.]:
		oval(at+Vector3(0,.046,.058*offset)*scale,Vector3(.326,.081,.067)*scale,BUN,.0,.0,MAT,15)
	oval(at+Vector3.UP*.104*scale,Vector3(.396,.071,.069)*scale,MEAT,.0,.0,MAT,15)
	var pts:=[]
	var radius:=[]
	for j in 19:
		var x:float=(j-9)/9.
		pts.append(at+Vector3(x*.283,.179-.026*x*x,.032*sin(x*14.))*scale)
		radius.append(.012*scale)
	sweep(pts,radius,MUSTARD,.0,MAT,6)
