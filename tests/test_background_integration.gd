extends SceneTree
const Game = preload("res://main.tscn")
const Shop = preload("res://background_shop.gd")
var game: Control
var errors := 0
var native := false
var captures := OS.get_environment("CR_BG_CAPTURES")

func _initialize() -> void:
	call_deferred("_test")

func check(ok: bool, line: String) -> void:
	if not ok:
		errors+=1
		push_error(line)

func pause_for(seconds: float) -> void:
	if native: await create_timer(seconds).timeout
	else: await process_frame

func capture(label: String) -> void:
	if not native or captures.is_empty(): return
	await RenderingServer.frame_post_draw
	var texture:=root.get_texture()
	check(texture.get_image().save_png(captures.path_join(label+".png"))==OK,"Capture "+label)

func click(x: float, y: float) -> void:
	if native: await game._qa_click(Vector2(x,y))
	else: await process_frame

func choose(id: String) -> bool:
	if not game.wallet.owns_background(id): return game.wallet.buy_background(id)
	return game.wallet.equip_background(id)

func _open_grid() -> void:
	game.config.store_tab="backgrounds"
	game.show_store()
	await pause_for(.20)

func _test() -> void:
	native=DisplayServer.get_name()!="headless"
	game=Game.instantiate()
	game.set_meta("boot_owns_intro",true)
	root.add_child(game)
	game.intro_active=false
	game.background_focused=true
	game.config.sound=true
	game.config.music=true
	game.config.ambience=true
	game.config.reduced=not native
	game._sync_music()
	game.config.coins=1200
	game.config.chapter_seen={}
	game._load_test_routes()
	check(game.levels.size()==500 and game.chapters.size()==84,"Campaign count")
	check(game.wallet.active_background()=="classic","Fresh game begins in Classic")
	game.config.store_tab="paints"
	game.show_store()
	await pause_for(.22)
	if native:
		await click(310,124)
		check(is_instance_valid(game.background_store),"Native Backgrounds tab click")
	else: await _open_grid()
	check(game.background_store.card_nodes.size()==6,"Exactly 6 background cards")
	await capture("01-Backgrounds-Store")
	game.config.coins=360
	if native: await click(318,260)
	else: game.background_store.open_preview("jungle")
	await pause_for(.28)
	var sheet: Control=game.background_store.sheet
	check(is_instance_valid(sheet),"Click card opens preview")
	check(sheet.find_child("PurchaseMessage",true,false).text=="40 more coins · 2 wins","Shortfall displayed")
	check(sheet.find_child("ConfirmBackground",true,false).disabled,"Underfunded purchase disabled")
	game._leave_store()
	check(not is_instance_valid(game.background_store.sheet),"Back closes preview without leaving store")
	check(game.wallet.balance()==360 and game.wallet.active_background()=="classic","Preview doesn't spend")
	game.config.coins=400
	game.show_store()
	game.background_store.open_preview("jungle")
	await pause_for(.30)
	sheet=game.background_store.sheet
	check(sheet.find_child("PurchaseMessage",true,false).text=="400 coins · 0 left after purchase","Exact balance quote")
	if native:
		await click(101,714)
		check(game.background_audition=="jungle","Listen previews Jungle")
		check(game.background_audio._wanted=="jungle","Soundtrack starts")
		await capture("02-Jungle-Live-Preview")
		await click(205,852)
	else: game.background_store._purchase("jungle")
	check(game.wallet.balance()==0 and game.wallet.active_background()=="jungle","Native confirm spends exactly 400 and equips")
	check(game.background_audition.is_empty(),"Purchase discards preview intent")
	if native: check(game.background_audio._wanted=="jungle","Preview audio retained after equip")

	game.config.coins=2000
	for id in Shop.IDS:
		check(choose(id),"Choose "+id)
		game.show_home()
		check((id=="classic")==not is_instance_valid(game.background_view),"Home Classic/themed scenery")
		for level in [0,99,100,499]:
			game.config.chapter_seen[str(game._chapter_for(level))]=true
			game.start_level(level)
			check((id=="classic")==not is_instance_valid(game.background_view),"Scenery mount %s L%s"%[id,level+1])
			check(game.run.hearts==3 and game.run.moves==0,"Initial gameplay unchanged")
			var first: int=game.levels[level].solution[0]
			await game.move(first)
			check(game.run.hearts==3 and game.run.moves==1,"Swiping unaffected %s L%s"%[id,level+1])
			if native and level==99:
				await capture("Play-"+id)
			if native and level==499:
				await pause_for(.08)
	# Test all paint types and a non-Pearl character on the 120-tile campaign board.
	game.config.coins=18000
	game.wallet.buy_character("kai")
	check(choose("ocean"),"Equip owned ocean")
	game.config.chapter_seen[str(game._chapter_for(352))]=true
	for color in game.PAINT:
		if not game.wallet.owns_paint(color): check(game.wallet.buy_paint(color)==OK,"Paint buy")
		else: check(game.wallet.equip_paint(color)==OK,"Paint equip")
		game.start_level(352)
		check(game.board_view.character_id=="kai" and game.board_view.rainbow_pigment==(color=="rainbow"),"Active character and paint")
		await process_frame
	await capture("03-Ocean-Large-Board")
	game.start_level(0)
	var direction: int=await game._hint_from(game.run.pos,game.run.mask,game.levels[0].cells.size())
	check(direction>=0,"Hint still works with an equipped theme")
	# Chapter overlay and a true victory, including the existing payout.
	game.config.reduced=not native
	game.config.chapter_seen={}
	game.config.completed.erase("0")
	game.config.best.erase("0")
	game.start_level(0)
	check(is_instance_valid(game.chapter_cover),"Chapter visible")
	if is_instance_valid(game.chapter_cover):
		check(game.chapter_cover.has_node("Background_ocean"),"Themed chapter edge")
		game.chapter_cover.finish()
	await pause_for(.1)
	var before: int=game.wallet.balance()
	for d in game.levels[0].solution: await game.move(d)
	check(game.screen=="win" and game.wallet.balance()==before+20,"Original reward remains")
	await pause_for(1.65)
	await capture("04-Ocean-Victory")
	game.config.reduced=true
	game.config.chapter_seen[str(game._chapter_for(499))]=true
	game.start_level(499)
	var finale_balance: int=game.wallet.balance()
	for d in game.levels[499].solution: await game.move(d)
	check(is_instance_valid(game.finale_view) and game.wallet.balance()==finale_balance+999999,"Themed Level 500 still awards finale")
	await _open_grid()
	var bytes_before:=int(Performance.get_monitor(Performance.MEMORY_STATIC))
	for i in range(20):
		var id: String=Shop.IDS[i%6]
		game.background_store.open_preview(id)
		if native and i%3==0:
			game.background_store._toggle_listen(id)
		await process_frame
		game._leave_store()
		await process_frame
		check(not is_instance_valid(game.background_store.sheet),"Preview closes %s" % i)
	if native:
		await pause_for(1.4)
		var voices:=0
		for child in game.background_audio.get_children():
			if child is AudioStreamPlayer and child.playing: voices+=1
		check(voices<=2,"Only equipped theme voices remain")
		print("Active theme voices after 20 previews: ",voices)
	print("Preview-cycle Godot static memory before / after: ",bytes_before," / ",int(Performance.get_monitor(Performance.MEMORY_STATIC)))
	check(game.wallet.active_background()=="ocean","Preview cycle kept active theme")
	var file := FileAccess.open("user://color-roll-save.json",FileAccess.READ)
	var saved: Variant=JSON.parse_string(file.get_as_text()) if file!=null else null
	check(saved is Dictionary and saved.get("equippedBackgroundId")=="ocean","Game save persisted the selection")
	print("BACKGROUND INTEGRATION: 6 themes, all paint colors, levels 1/100/101/353/500, 20 preview cycles; ",errors," errors.")
	quit(1 if errors else 0)
