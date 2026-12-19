extends Control

# Short bursts of brush strokes around the edge of the frame. Keep the lane,
# character, speech and action cues visible through the middle of the screen.
var game: Node3D
var power := 0.0

func _process(_delta: float) -> void:
	if not game.running or game.paused or game.photo_mode.active or game.destination_map.visible:
		return
	var boost := maxf(game.jump_height * (0.44 if game.dash.active else 0.29), game.nitrous.power*.84)
	if is_zero_approx(boost) and is_zero_approx(power):
		return
	power = minf(boost,1.0)
	queue_redraw()

func _draw() -> void:
	if power <= 0.01:
		return
	for i in 36:
		var angle := i * 2.399963
		var dir := Vector2.from_angle(angle)
		var center := Vector2(640,328)
		var phase := fposmod(game.game_time*2.15 + 0.173*i,1.0)
		var amount := sin(PI*phase) * power
		if amount < 0.02:
			continue
		var reach := minf(642 / maxf(absf(dir.x), 0.001),(393 if dir.y > 0 else 331) / maxf(absf(dir.y),0.001))
		var start := center + dir * reach * (0.90 + phase * 0.11)
		var end := start - dir*(reach*0.24*amount)
		var edge := dir.orthogonal()*amount*(3.7 if i % 4 else 7.0)
		var tint := Color("fff2c0") if i%4 else Color("76ffeb")
		tint.a = amount * 0.78
		draw_colored_polygon(PackedVector2Array([start-edge,start+edge,end]),tint)
