extends RefCounted

# Some jobs play their last voice line in the same frame that the test ends.
# The dummy mixer releases playback on its own clock. Keep only IDs so the
# test doesn't keep the very playbacks it's waiting for alive.
static func finish(tree:SceneTree, game:Node)->void:
	var pending:=PackedInt64Array()
	for kind in ["AudioStreamPlayer","AudioStreamPlayer3D"]:
		for player:Node in game.find_children("*",kind,true,false):
			if player.has_stream_playback():
				pending.append(player.get_stream_playback().get_instance_id())
			player.stop()
	game.queue_free()
	await tree.process_frame
	for id in pending:
		while is_instance_id_valid(id):
			await tree.process_frame
