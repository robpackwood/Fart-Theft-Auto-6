extends SceneTree

const Take:=preload("res://scripts/single_chart.gd")
const Mix:=preload("res://scripts/single_audio.gd")
var failures:=0

func _initialize()->void:call_deferred("run")

func check(state:bool,note:String)->void:
	if not state:
		failures+=1
		push_error("FAIL "+note)
	else:print("OK ",note)

func run()->void:
	var t:=Take.new()
	var deck:=Mix.new()
	root.add_child(deck)
	deck.simulated=true
	deck.begin(.7)
	check(absf(Mix.BACKING.get_length()-Take.LENGTH*Take.STEP)<.02 and not Mix.BACKING.loop,"Music length matches the chart")
	check(deck.bank.size()==12 and deck.pads.size()==8,"The kit has four voices per pad and a finite pool")
	check(t.notes.size()==Take.COUNT and Take.CHART.size()*8==Take.BREAK-Take.LEAD,"32 bars including intro, response and outro")
	var inputs:=0
	for n in t.notes:
		t.update(n.x)
		if t.hit(int(n.y)):inputs+=1
	check(t.hits==48 and inputs==48 and t.perfect==48 and t.misses==0 and t.longest==48 and t.passed(),"All 48 cues respond on the beat")
	for i in 8:
		t.update(104.+i)
		if i!=3:t.hit(i%3)
	check(t.phrase=="FHB-HBFH","Solo records rests too")
	var save:=t.summary()
	check(Take.valid(save),"Perfect record is playable")
	for invalid in ["FFHB----X","--------","FHHHF--0",[],7]:
		save.phrase=invalid
		check(not Take.valid(save),"Reject invalid phrase "+str(invalid))
	t.reset()
	for n in t.notes:
		t.update(n.x+.31)
		t.hit(int(n.y))
	check(t.hits==48 and t.perfect==0 and t.passed(),"Forgiving hits earn less than perfect hits")
	t.reset()
	for n in t.notes:
		t.update(n.x-.01)
		t.hit((int(n.y)+1)%3)
		t.hit(int(n.y))
	check(t.misses==48 and t.hits==0 and not t.passed(),"Button mashing cannot correct a wrong note")
	t.reset()
	for n in t.notes:
		t.update(n.x)
		t.hit(0)
	check(not t.passed(),"One repeated key cannot clear the show")
	t.reset(true)
	for i in 19:
		t.update(t.notes[i].x+.451)
		t.hit(int(t.notes[i].y))
	t.update(118.)
	check(t.passed() and t.hits==19 and t.phrase==Take.DEFAULT and Take.valid(t.summary()),"Easy beat accepts a wider window and supplies the opening riff")
	deck.freeze(true)
	deck.run(2.)
	check(deck.clock==0.,"A suspended turntable keeps its place")
	deck.freeze(false)
	deck.reprise(1.,"FBH-BHFF")
	for i in 59:deck.run(.24)
	check(deck.last_hit==1 and deck.sample_at==110,"Custom bridge follows the playback clock")
	for i in 40:deck.run(.24)
	check(not deck.playing and deck.last_hit==-1,"The final beat retires the deck")
	deck.queue_free()
	await process_frame
	await create_timer(.3).timeout
	if failures==0:print("PASS single")
	quit(failures)
