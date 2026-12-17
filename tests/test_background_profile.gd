extends SceneTree
## Run on a GUI renderer. Reports local, not Android-device measurements.
const Game = preload("res://main.tscn")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	if DisplayServer.get_name()=="headless":
		quit(2)
		return
	var game:=Game.instantiate()
	game.set_meta("boot_owns_intro",true)
	root.add_child(game)
	game.intro_active=false
	game.config.coins=5000
	game.config.chapter_seen={}
	game.config.chapter_seen[str(game._chapter_for(352))]=true
	print("Renderer: ",RenderingServer.get_video_adapter_name())
	for id in ["classic","jungle","space","ocean","rainbow","india"]:
		if game.wallet.owns_background(id): game.wallet.equip_background(id)
		else: game.wallet.buy_background(id)
		game.start_level(352)
		if id!="classic" and not is_instance_valid(game.background_view):
			push_error("Missing requested background "+id)
			quit(1)
			return
		await create_timer(.7).timeout
		var samples: Array[float]=[]
		var start:=Time.get_ticks_usec()
		var last:=start
		var max_ram:=0
		while last-start<2400000:
			await process_frame
			var stamp:=Time.get_ticks_usec()
			samples.append((stamp-last)/1000.)
			last=stamp
			max_ram=maxi(max_ram,int(Performance.get_monitor(Performance.MEMORY_STATIC)))
		samples.sort()
		print("Profile 120 tiles ",id,": ",samples.size()," frames; median ",snappedf(samples[samples.size()/2],0.1)," ms; p90 ",snappedf(samples[floori(samples.size()*.9)],0.1)," ms; Godot heap peak ",snappedf(max_ram/1048576.,0.1)," MiB")
	quit()
