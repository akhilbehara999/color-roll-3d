extends Control
## Store-only view. It never changes a live puzzle or writes a save directly.
const IDS := ["classic","jungle","space","ocean","rainbow","india"]
const TITLES := ["Classic","Jungle","Space","Ocean","Rainbow","India"]
const TAGS := ["The original studio","Sunlit rainforest","Orbit at twilight","Sunlit reef","Cloud carnival","Sunrise in Agra"]
const PRICE := 400
const INK := Color("#162341")
const Board := preload("res://board.gd")
const Puzzle := preload("res://puzzle.gd")

var game: Control
var sheet: Control
var demo: Control
var preview_scene: Control
var preview_id := ""
var preview_serial := 0
var listening := false
var paying := false
var card_nodes := {}
var fallback := false

func draw_grid(glow_id := "") -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	var scroll:=ScrollContainer.new()
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.position=Vector2(9,166)
	scroll.size=Vector2(402,790)
	add_child(scroll)
	var grid:=Control.new()
	grid.custom_minimum_size=Vector2(402,786)
	grid.mouse_filter=Control.MOUSE_FILTER_PASS
	scroll.add_child(grid)
	for i in range(IDS.size()):
		var id: String=IDS[i]
		var title: String=TITLES[i]
		var card:=game._panel(Rect2(6+(i%2)*200,5+floori(i/2.0)*258,190,249),Color("#fff1e1"),27,grid) as Panel
		var edge:=card.get_theme_stylebox("panel") as StyleBoxFlat
		edge.border_color=Color("#fffbf3")
		edge.border_width_bottom=6
		edge.shadow_size=8
		card_nodes[id]=card
		var photo_box:=Rect2(7,7,176,162)
		game._art(_thumb(id),photo_box,card)
		game._art_button(photo_box,"Preview "+title,open_preview.bind(id),false,card)
		game._label(title,Rect2(5,171,180,30),25,INK,1000,card)
		var active: bool=game.wallet.active_background()==id
		var owned: bool=game.wallet.owns_background(id)
		game._polished_button("Equipped" if active else ("Equip" if owned else "400"),Rect2(17,201,156,42),open_preview.bind(id),"red" if active else ("cream" if owned else "gold"),"check" if active else ("" if owned else "coin"),20,card)
		if glow_id==id and not game.config.reduced:
			card.pivot_offset=card.size/2.0
			card.scale=Vector2.ONE*.96
			card.create_tween().tween_property(card,"scale",Vector2.ONE,.30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _thumb(id: String) -> Texture2D:
	var path: String="res://assets/background-thumbs/%s.webp" % id
	return load(path) as Texture2D if ResourceLoader.exists(path) else null

func show_photo(id: String, rect: Rect2, parent: Control) -> void:
	var photo: TextureRect=game._art(_thumb(id),rect,parent)
	photo.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED

func open_preview(id: String) -> void:
	if not IDS.has(id): return
	close_preview()
	preview_id=id
	preview_serial+=1
	var serial:=preview_serial
	sheet=Control.new()
	sheet.name="BackgroundPreview"
	sheet.size=Vector2(420,960)
	sheet.mouse_filter=Control.MOUSE_FILTER_STOP
	add_child(sheet)
	var dim:=ColorRect.new()
	dim.color=Color("#1c25466b")
	dim.size=sheet.size
	sheet.add_child(dim)
	dim.mouse_filter=Control.MOUSE_FILTER_STOP
	var frame: Panel=game._panel(Rect2(12,172,396,756),Color("#fff1e1"),31,sheet)
	frame.mouse_filter=Control.MOUSE_FILTER_STOP
	var index:=IDS.find(id)
	game._label(TITLES[index],Rect2(37,7,322,55),41,INK,1000,frame)
	game._label(TAGS[index],Rect2(45,61,306,25),17,Color("#865737"),900,frame)
	game._polished_button("Cancel",Rect2(300,565,83,44),func():close_preview(),"cream","",16,frame)
	var window:=Panel.new()
	window.clip_contents=true
	window.size=Vector2(372,404)
	window.position=Vector2(12,102)
	var border:=StyleBoxFlat.new()
	border.bg_color=Color("#ffe5ca")
	border.set_corner_radius_all(19)
	window.add_theme_stylebox_override("panel",border)
	frame.add_child(window)
	preview_scene=game._mount_background(window,id,"preview",Rect2(0,0,372,404))
	fallback=id!="classic" and not is_instance_valid(preview_scene)
	if fallback: show_photo(id,Rect2(0,0,372,404),window)
	demo=Board.new()
	demo.reduced=game.config.reduced
	var preview_placement: Dictionary={
		"classic":Rect2(44,97,284,220),
		"jungle":Rect2(139,171,216,171),
		"space":Rect2(146,170,212,168),
		"ocean":Rect2(11,184,211,171),
		"rainbow":Rect2(11,190,211,168),
		"india":Rect2(80,204,212,168)
	}
	var board_rect: Rect2=preview_placement[id]
	demo.position=board_rect.position
	demo.size=board_rect.size
	window.add_child(demo)
	demo.build([[0,0],[1,0],[2,0],[0,1],[2,1],[0,2],[1,2],[2,2]],[],0,Puzzle.initial(0),game.config.contrast,"game",[],game._paint_ink(),game.wallet.active_paint()=="rainbow",game.wallet.active_character())
	if is_instance_valid(preview_scene) and preview_scene.has_method("set_safe_rect"):
		preview_scene.set_safe_rect(Rect2(board_rect.position/window.size,board_rect.size/window.size))
	var listen: Button=game._btn("Listen",Rect2(12,516,147,46),func():_toggle_listen(id),"cream","sound",19,frame)
	listen.name="Listen"
	var music_label:=game._label("",Rect2(161,522,219,34),16,Color("#865737"),800,frame) as Label
	music_label.text="Music + ambience" if id!="classic" else "Original soundtrack"
	_listen_label(listen,music_label)
	var active: bool=game.wallet.active_background()==id
	var owned: bool=game.wallet.owns_background(id)
	var balance: int=game.wallet.balance()
	var short:=maxi(0,PRICE-balance)
	var copy: String="Your current background" if active else ("Owned · Free to equip" if owned else ("400 coins · %s left after purchase" % game._price(balance-PRICE)))
	if not owned and short>0: copy="%s more coins · %d %s" % [game._price(short),ceili(short/20.0),"win" if short<=20 else "wins"]
	if fallback: copy="Live scenery unavailable"
	var detail:=game._label(copy,Rect2(9,603,378,43),18,INK,900,frame) as Label
	detail.name="PurchaseMessage"
	var action: Button=game._polished_button("Equipped" if active else ("Equip" if owned else "Buy & Equip"),Rect2(20,653,356,63),func():_purchase(id),"cream" if active else "red","check" if active else ("" if owned else "coin"),25,frame)
	action.name="ConfirmBackground"
	action.disabled=active or (not owned and short>0) or fallback
	set_focused(game.background_focused)
	if not game.config.reduced:
		frame.pivot_offset=frame.size*.5
		var source:Control=card_nodes.get(id)
		var destination:=frame.position
		if is_instance_valid(source):
			frame.position=source.global_position+source.size*.5-frame.size*.5
			frame.scale=Vector2(.48,.33)
		frame.modulate.a=.22
		var tweener:=frame.create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tweener.tween_property(frame,"position",destination,.24)
		tweener.tween_property(frame,"scale",Vector2.ONE,.24)
		tweener.tween_property(frame,"modulate:a",1.0,.24)
		_demo_loop.call_deferred(serial)

func _demo_loop(serial: int) -> void:
	await get_tree().create_timer(.7).timeout
	var path: Array=[[[1,0],[2,0]],[[2,1],[2,2]],[[1,2],[0,2]],[[0,1],[0,0]]]
	var index_map:={"10":1,"20":2,"01":3,"21":4,"02":5,"12":6,"22":7,"00":0}
	while is_inside_tree() and serial==preview_serial and is_instance_valid(demo):
		for segment in path:
			if serial!=preview_serial or not is_instance_valid(demo): return
			while not game.background_focused:
				await get_tree().create_timer(.15).timeout
				if serial!=preview_serial or not is_inside_tree(): return
			demo.roll_path(segment,func(i: int):
				if serial!=preview_serial or not is_instance_valid(demo): return
				var cell: Array=segment[i]
				demo.wet_paint(index_map[str(cell[0])+str(cell[1])],Vector2.ZERO,false))
			await get_tree().create_timer(.52).timeout
			while serial==preview_serial and is_inside_tree() and not game.background_focused:
				await get_tree().create_timer(.15).timeout
			if serial!=preview_serial or not is_inside_tree(): return
		if serial!=preview_serial or not is_instance_valid(demo): return
		for j in range(1,8): demo.paint(j,false)

func set_focused(focused: bool) -> void:
	if is_instance_valid(demo):
		demo.process_mode=Node.PROCESS_MODE_INHERIT if focused else Node.PROCESS_MODE_DISABLED
		demo.sv.render_target_update_mode=SubViewport.UPDATE_ALWAYS if focused else SubViewport.UPDATE_DISABLED

func _listen_label(button: Button, label: Label) -> void:
	if not game.config.music and (preview_id=="classic" or not game.config.get("ambience",true)):
		button.disabled=true
		label.text="Muted in Settings"

func _toggle_listen(id: String) -> void:
	listening=not listening
	var button: Button=sheet.find_child("Listen",true,false)
	if button: button.text="Stop" if listening else "Listen"
	game._set_background_audition(id if listening else "")

func close_preview(restore:=true) -> bool:
	if not is_instance_valid(sheet): return false
	preview_serial+=1
	if is_instance_valid(demo): demo.hide()
	if is_instance_valid(preview_scene) and preview_scene.has_method("set_focused"):
		preview_scene.set_focused(false)
	sheet.hide()
	sheet.queue_free()
	sheet=null
	demo=null
	preview_scene=null
	preview_id=""
	if listening:
		if restore: game._set_background_audition("")
		else: game.background_audition=""
	listening=false
	paying=false
	return true

func _purchase(id: String) -> void:
	if paying or preview_id!=id or fallback: return
	paying=true
	var bought: bool
	if game.wallet.owns_background(id): bought=game.wallet.equip_background(id)
	else: bought=game.wallet.buy_background(id)
	if bought:
		game._click("gold")
		close_preview(false)
		game.show_store(id)
	else:
		paying=false
		var message: Label=sheet.find_child("PurchaseMessage",true,false)
		if message: message.text="Couldn’t save. No coins spent."
