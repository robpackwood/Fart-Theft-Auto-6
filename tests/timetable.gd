extends SceneTree
const Line:=preload("res://scripts/metro_line.gd")
var failures:=0
func expect(ok:bool,what:String)->void:
	if ok:print("OK ",what)
	else:
		push_error(what)
		failures+=1

func _initialize()->void:
	for route in 2:
		var track:=Line.new(route)
		var second:=Line.new(route)
		var before:=track.at
		var work:=true
		var stops:={}
		var fast:=true
		var correct:=true
		for stop in Line.ROWS[route].size():
			for way in [-1,1]:
				track.arrive_shortly(stop,way)
				var delta:=track.board_time(stop)
				track.advance(delta)
				fast=fast and track.docked(stop)
		expect(fast,"Both approaches align doors at every station")
		track.reset(Line.HUB[route],1)
		before=track.at
		for frame in 9600:
			track.advance(.035)
			if frame%3==2:
				second.advance(.105)
				correct=correct and absf(second.at-track.at)<.002 and absf(second.opening-track.opening)<.002
			work=work and absf(track.at-before)<.56 and track.speed>=.0 and track.speed<15.45
			if track.opening>.0:
				work=work and track.speed<.001 and not track.running
				stops[track.last]=true
			before=track.at
		expect(stops.size()==Line.ROWS[route].size() and work,"Every platform served with train stopped before opening")
		expect(correct,"Timetable independent of frame rate")
	if not failures:print("PASS timetable")
	quit(failures)
