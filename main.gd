extends Control
const BoardView = preload("res://board.gd")
const Studio = preload("res://intro.gd")
const GODOT_LOGO = preload("res://assets/godot-engine.svg")
const THEME_TRACK = preload("res://assets/pearl-and-paint.ogg")
const CAMPAIGN_REV := 3
const VictoryParticles = preload("res://victory_particles.gd")
const PLAY_ART = preload("res://assets/gameplay-reference.png")
const PLAY_HARD = preload("res://assets/gameplay-hard.png")
const HOME_ART = preload("res://assets/home-reference.png")
const LEVELS_ART = preload("res://assets/levels-reference.png")
const VICTORY_ART = preload("res://assets/victory-reference.png")
const SETTINGS_ART = preload("res://assets/settings-reference.png")
const FONT = preload("res://assets/Nunito.ttf")
const NAVY := Color("#162341")
const RASPBERRY := Color("#f92558")
const HONEY := Color("#ffc93a")
const CREAM := Color("#fff0dd")
const FILE := "user://color-roll-save.json"
const DIRS := [Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]
const CHAPTERS := ["Learn the roll","Read the board","Change the route","Master the route"]
const ICONS := {
	"music":"<path d='M9 17V5l12-2v12M9 8l12-2'/><ellipse cx='6' cy='17.5' rx='3' ry='2.5' fill='currentColor'/><ellipse cx='18' cy='15.5' rx='3' ry='2.5' fill='currentColor'/>",
	"back":"<path d='m15 4-8 8 8 8'/>",
	"pause":"<path d='M8 4v16m8-16v16'/>",
	"play":"<path fill='currentColor' stroke-width='1' d='M6.5 3.5 20 12 6.5 20.5z'/>",
	"undo":"<path d='M9 5 3 10l6 4M3 10h11a6 6 0 0 1 0 12h-3'/>",
	"hint":"<path d='M9 19h6m-5 3h4m-6-6c0-2-3-3-3-7a7 7 0 0 1 14 0c0 4-3 5-3 7'/>",
	"grid":"<path fill='currentColor' stroke-width='1' d='M3 3h7v7H3zM14 3h7v7h-7zM3 14h7v7H3zM14 14h7v7h-7z'/>",
	"gear":"<path d='m10 2-1 3-3 1-3-1-2 4 3 2v2l-3 2 2 4 3-1 3 1 1 3h4l1-3 3-1 3 1 2-4-3-2v-2l3-2-2-4-3 1-3-1-1-3z'/><circle cx='12' cy='12' r='3'/>",
	"reset":"<path d='M5 4v6h6M5 10a8 8 0 1 1 0 6'/>",
	"sound":"<path fill='currentColor' stroke-width='1' d='M3 9h4l6-5v16l-6-5H3z'/><path d='M17 8a6 6 0 0 1 0 8m3-11a10 10 0 0 1 0 14'/>",
	"vibe":"<rect x='7' y='3' width='10' height='18' rx='2'/><path d='M3 7v10m18-10v10'/>",
	"motion":"<path d='M6 6h15M3 12h15m-8 6h10'/>",
	"contrast":"<circle cx='12' cy='12' r='9'/><path fill='currentColor' stroke-width='1' d='M12 3a9 9 0 0 0 0 18z'/>",
	"check":"<path d='m5 12 5 5 9-10'/>",
	"next":"<path d='M4 12h15m-6-6 6 6-6 6'/>",
	"lock":"<rect x='5' y='10' width='14' height='11' rx='2'/><path d='M8 10V6a4 4 0 0 1 8 0v4'/>"
}
var stage: Control
var board_view
var undo_btn: Button
var status: Label
var layer: Control
var screen := ""
var back_screen := "home"
var last_level := 0
var levels: Array = []
var config := {"sound":true,"vibration":true,"reduced":false,"contrast":false,"music":true,"touch_tip_seen":false,"best":{},"completed":{},"run":{}}
var run := {}
var busy := false
var finger := -1
var down_at := Vector2.ZERO
var transitions: Array = []
var maps := {}
var audio: AudioStreamPlayer
var clips := {}
var generated_icons := {}
var custom_qa := ""
var scene_revision := 0
var celebrating := false
var advance_busy := false
var victory_style: ShaderMaterial
var victory_stats: Control
var victory_tw: Tween
var confetti: Control
var next_button: Button
var queued_direction := -1
var captured_reveal := false
var soundtrack: AudioStreamPlayer
var music_resume_at:=0.0
var touch_mode := OS.has_feature("mobile")
var hint_active := false
var edge_masks: Array = []

func _ready() -> void:
	Engine.max_fps=60
	get_tree().auto_accept_quit=false
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://levels.json"))
	levels = parsed if parsed is Array else []
	for lvl in levels: lvl.pads = lvl.pads.map(func(value): return int(value))
	var argv := OS.get_cmdline_user_args()
	if argv.has("--logic"):
		_load_test_routes()
		_verify_levels()
		return
	for arg in argv:
		if arg.begins_with("--qa="): custom_qa=arg.trim_prefix("--qa=")
	if argv.has("--victory-video") or argv.has("--campaign-video"): custom_qa="movie"
	if not custom_qa.is_empty(): _load_test_routes()
	load_game()
	if DisplayServer.get_name() != "headless":
		audio = AudioStreamPlayer.new()
		audio.max_polyphony=4
		add_child(audio)
		for pair in [["move",520.0],["paint",660.0],["wall",170.0],["undo",350.0],["victory",830.0]]:
			clips[pair[0]]=_tone(pair[1],0.14 if pair[0]!="victory" else 0.35)
		clips["liquid"]=_music([[0.,515.,.10,.8],[.035,255.,.135,.62]],.20)
		clips["settle"]=_music([[0.,385.,.075,.49],[.016,930.,.066,.50]],.135)
		clips["ripple"]=_music([[0.,523.25,.20,.37],[.07,659.25,.20,.36],[.14,783.99,.21,.40],[.225,1046.5,.23,.45],[.30,1318.5,.20,.37]],.53)
		clips["gold"]=_music([[0.,783.99,.46,.60],[.027,1046.5,.52,.63],[.10,1318.5,.43,.52],[.20,1567.98,.32,.33]],.59)
		clips["sparkle"]=_music([[.0,2093.0,.12,.26],[.11,1975.53,.16,.20],[.18,2637.02,.14,.24]],.35)
		clips["next"]=_music([[0.,380.,.08,.69],[.04,250.,.29,.34]],.31,true)
		soundtrack=AudioStreamPlayer.new()
		var loop:=THEME_TRACK.duplicate() as AudioStreamOggVorbis
		loop.loop=true
		soundtrack.stream=loop
		soundtrack.volume_db=-19
		add_child(soundtrack)
	show_home()
	if argv.has("--campaign-video"): call_deferred("_record_campaign_start")
	elif argv.has("--victory-video"): call_deferred("_victory_record")
	elif argv.has("--short-screen"): call_deferred("_short_screen_qa")
	elif not custom_qa.is_empty(): call_deferred("_capture_all")
	elif DisplayServer.get_name()!="headless": _opening(argv.has("--intro-video"))

func _load_test_routes() -> void:
	var routes: Variant=JSON.parse_string(FileAccess.get_file_as_string("res://design/solver-routes.json"))
	for i in range(levels.size()):
		levels[i]["solution"]=routes[i]

func _opening(recording: bool) -> void:
	var cover:=ColorRect.new()
	cover.color=Color.BLACK
	_fill(0,0,420,960,cover)
	add_child(cover)
	var logo:=_art(GODOT_LOGO,Rect2(63,421,294,118.86),cover)
	logo.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	await get_tree().create_timer(.50).timeout
	cover.hide()
	cover.queue_free()
	if not config.reduced or recording:
		var intro:=_splash(recording)
		intro.connect("ended",_sync_music)
	else:
		_sync_music()

func _sync_music() -> void:
	if not is_instance_valid(soundtrack): return
	if config.music:
		if not soundtrack.playing: soundtrack.play(music_resume_at)
	elif soundtrack.playing:
		music_resume_at=soundtrack.get_playback_position()
		soundtrack.stop()

func _notification(what: int) -> void:
	if what==NOTIFICATION_WM_CLOSE_REQUEST: _quit_clean.call_deferred()

func _quit_clean() -> void:
	if is_instance_valid(soundtrack):
		soundtrack.stop()
		soundtrack.stream=null
		await get_tree().create_timer(.08).timeout
	get_tree().quit()

func _splash(recording: bool) -> Control:
	var intro:=Studio.new()
	intro.size=Vector2(420,960)
	intro.with_skip=not recording
	intro.sound_on=config.sound or recording
	add_child(intro)
	return intro

func load_game() -> void:
	if not custom_qa.is_empty() or not FileAccess.file_exists(FILE): return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	if not data is Dictionary: return
	for k in ["sound","vibration","reduced","contrast","music","touch_tip_seen"]:
		if data.get(k) is bool: config[k]=data[k]
	_restore_campaign(data)

func _restore_campaign(data: Dictionary) -> void:
	if data.get("best") is Dictionary: config.best=data.best.duplicate(true)
	if data.get("completed") is Dictionary: config.completed=data.completed.duplicate(true)
	if data.get("run") is Dictionary: config.run=data.run.duplicate(true)
	if int(data.get("layout_rev",0))<CAMPAIGN_REV:
		# Keep unlocks, but a score from a superseded board is not its personal best.
		for id in config.best.keys(): config.completed[id]=true
		for id in config.best.keys():
			if str(id)!="0": config.best.erase(id)
		if int(config.run.get("level",-1))>0: config.run={}

func save_game() -> void:
	if not custom_qa.is_empty(): return
	var file := FileAccess.open(FILE,FileAccess.WRITE)
	if file:
		config["layout_rev"]=CAMPAIGN_REV
		file.store_string(JSON.stringify(config))

func _completed(index: int) -> bool:
	return config.completed.has(str(index)) or config.best.has(str(index))

func _played() -> int:
	for i in range(levels.size()):
		if not _completed(i): return i
	return levels.size()-1

func _current() -> int:
	return clampi(int(config.run.get("level",_played())),0,_played())

func _fill(left: float,top: float,w: float,h: float,target: Control) -> void:
	target.position = Vector2(left,top)
	target.size = Vector2(w,h)

func _new_scene(name: String) -> void:
	scene_revision+=1
	celebrating=false
	queued_direction=-1
	hint_active=false
	if victory_tw and victory_tw.is_valid(): victory_tw.kill()
	if is_instance_valid(stage):
		stage.hide()
		stage.queue_free()
	stage=Control.new()
	_fill(0,0,420,960,stage)
	add_child(stage)
	screen=name
	layer=null
	board_view=null
	finger=-1
	var back := TextureRect.new()
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color("#fff3e2"),Color("#f9dfc5"),Color("#f6d6b9")])
	ramp.offsets = PackedFloat32Array([0.0,0.67,1.0])
	var glow := GradientTexture2D.new()
	glow.width=280;glow.height=640;glow.gradient=ramp
	glow.fill=GradientTexture2D.FILL_RADIAL
	glow.fill_from=Vector2(0.43,0.39);glow.fill_to=Vector2(1.0,1.0)
	back.texture=glow
	back.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	back.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_fill(0,0,420,960,back);stage.add_child(back)
	if not config.reduced:
		stage.modulate.a=0.68
		create_tween().tween_property(stage,"modulate:a",1.0,0.14).set_trans(Tween.TRANS_SINE)

func _font(weight := 900) -> FontVariation:
	var f := FontVariation.new()
	f.base_font=FONT
	f.variation_embolden=clampf(float(weight-700)/670.0,0.0,0.5)
	return f

func _label(txt: String,rect: Rect2,font_size: int,hue := NAVY,weight := 900,parent: Control = null) -> Label:
	var result := Label.new()
	result.text=txt
	result.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	result.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	result.mouse_filter=Control.MOUSE_FILTER_IGNORE
	result.add_theme_font_override("font",_font(weight))
	result.add_theme_font_size_override("font_size",font_size)
	result.add_theme_color_override("font_color",hue)
	(parent if parent else stage).add_child(result)
	_fill(rect.position.x,rect.position.y,rect.size.x,rect.size.y,result)
	return result

func _sticker(txt: String,rect: Rect2,font_size: int,face: Color,deep: Color) -> Label:
	for d in range(8,0,-1):
		var a := _label(txt,Rect2(rect.position+Vector2(0,d),rect.size),font_size,deep,1000)
		a.add_theme_color_override("font_outline_color",CREAM)
		a.add_theme_constant_override("outline_size",13 if d==8 else 0)
	var l := _label(txt,rect,font_size,face,1000)
	l.add_theme_color_override("font_outline_color",CREAM)
	l.add_theme_constant_override("outline_size",9)
	l.add_theme_color_override("font_shadow_color",Color("#331c2960"))
	l.add_theme_constant_override("shadow_offset_y",3)
	return l

func _style(col: Color,r: int,degree := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color=col
	s.set_corner_radius_all(r)
	s.set_border_width_all(2)
	s.border_width_bottom=4
	s.border_color=col.lightened(0.36) if degree==0 else col.darkened(0.18)
	s.shadow_color=Color("#823b2246")
	s.shadow_size=6 if degree==0 else 2
	s.shadow_offset=Vector2(0,4)
	s.content_margin_left=10;s.content_margin_right=10
	return s

func _panel(rect: Rect2,col: Color,r: int,parent: Control) -> Panel:
	var p := Panel.new()
	p.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var st := _style(col,r)
	st.shadow_size=12
	p.add_theme_stylebox_override("panel",st)
	parent.add_child(p)
	_fill(rect.position.x,rect.position.y,rect.size.x,rect.size.y,p)
	return p

func _btn(txt: String,rect: Rect2,cb: Callable,look := "cream",sprite := "",font_size := 24,parent: Control = null) -> Button:
	var b := Button.new()
	b.text=txt
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font",_font())
	b.add_theme_font_size_override("font_size",font_size)
	b.add_theme_constant_override("h_separation",8)
	var bg := CREAM
	var ink := NAVY
	match look:
		"red": bg=RASPBERRY;ink=Color("#fff7e8")
		"gold": bg=HONEY
		"quiet": bg=Color("#fff2e080")
		"selected": bg=Color("#fff8ef")
		"off": bg=Color("#f6dfca");ink=Color("#5b6276")
	for state in ["normal","hover","focus","pressed","disabled"]:
		var c := bg
		if state=="hover": c=c.lightened(.11)
		if state=="pressed": c=c.darkened(.13)
		if state=="disabled": c=c.lerp(Color("#efe1d3"),.50)
		var st := _style(c,roundi(minf(28.0,rect.size.y*0.32)),1 if state=="pressed" else 0)
		if state=="focus":
			st.bg_color=Color.TRANSPARENT
			st.shadow_size=0
			st.border_color=Color("#85471b")
			st.set_border_width_all(3)
		elif look=="selected":
			st.border_color=RASPBERRY
			st.set_border_width_all(3)
		b.add_theme_stylebox_override(state,st)
		var k: String = "font_color" if state=="normal" else "font_"+state+"_color"
		b.add_theme_color_override(k,ink if state!="disabled" else Color("#626477"))
		b.add_theme_color_override("icon_"+("normal" if state=="normal" else state)+"_color",Color.WHITE)
	if not sprite.is_empty():
		b.icon=_icon(sprite,ink)
		b.expand_icon=true
		b.add_theme_constant_override("icon_max_width",roundi(minf(rect.size.y*.42,30)))
		b.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER if txt.is_empty() else HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_constant_override("icon_max_width",roundi(minf(30,rect.size.y*.44)))
	b.pressed.connect(func():
		_click("move")
		if cb.is_valid(): cb.call())
	b.pivot_offset=rect.size/2
	b.button_down.connect(func():
		if not config.reduced: create_tween().tween_property(b,"scale",Vector2(.965,.955),0.06))
	b.button_up.connect(func():
		if not config.reduced: create_tween().tween_property(b,"scale",Vector2.ONE,0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))
	(parent if parent else stage).add_child(b)
	_fill(rect.position.x,rect.position.y,rect.size.x,rect.size.y,b)
	return b

func _icon(id: String,color: Color) -> Texture2D:
	var key:=id+color.to_html()
	if generated_icons.has(key): return generated_icons[key]
	var image := Image.new()
	var c := "#"+color.to_html(false)
	var markup := "<svg xmlns='http://www.w3.org/2000/svg' width='64' height='64' viewBox='0 0 24 24' style='color:%s'><g fill='none' stroke='%s' stroke-width='2.5' stroke-linejoin='round' stroke-linecap='round'>%s</g></svg>" %[c,c,ICONS.get(id,"")]
	image.load_svg_from_string(markup)
	var t := ImageTexture.create_from_image(image)
	generated_icons[key]=t
	return t

func _icon_button(icon: String,caption: String,rect: Rect2,cb: Callable) -> Button:
	var b := _btn("",rect,cb,"cream",icon)
	b.tooltip_text=caption
	b.accessibility_name=caption
	return b

func _decor(at: Vector2,r: float,clr: Color,kind := "dot") -> void:
	var t := TextureRect.new()
	var im := Image.new()
	var c := "#"+clr.to_html(false)
	var shape := "<path fill='%s' d='M20 0 Q23 14 40 20 Q24 23 20 40 Q16 24 0 20 Q15 15 20 0z'/>" % c if kind=="star" else "<circle cx='20' cy='20' r='17' fill='%s'/><ellipse cx='15' cy='11' rx='6' ry='3' fill='white' fill-opacity='.52'/>" % c
	im.load_svg_from_string("<svg xmlns='http://www.w3.org/2000/svg' width='80' height='80' viewBox='0 0 40 40'>"+shape+"</svg>")
	t.texture=ImageTexture.create_from_image(im)
	t.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	t.mouse_filter=Control.MOUSE_FILTER_IGNORE
	stage.add_child(t);_fill(at.x,at.y,r,r,t)
	if not config.reduced:
		var tw := t.create_tween().set_loops()
		var phase := 1.2+at.x*.003
		tw.tween_property(t,"position:y",at.y-5.0,phase).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(t,"position:y",at.y,phase).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _board(rect: Rect2,cells: Array,pads: Array,pos: int,mask: int,mode := "game", walls: Array = []) -> void:
	board_view=BoardView.new()
	_fill(rect.position.x,rect.position.y,rect.size.x,rect.size.y,board_view)
	stage.add_child(board_view)
	board_view.reduced=config.reduced
	board_view.build(cells,pads,pos,mask,config.contrast,mode,walls)

func show_home() -> void:
	_art_home()

func _continue() -> void:
	var index := _current()
	start_level(index,true)

func _header(title: String) -> void:
	_icon_button("back","Back",Rect2(19,54,49,49),show_home)
	_label(title,Rect2(83,45,251,74),55,NAVY,1000)

func show_levels() -> void:
	_art_levels()

func show_settings() -> void:
	_art_settings()

func start_level(index: int,resume: bool = false) -> void:
	if busy: return
	last_level=clampi(index,0,levels.size()-1)
	var lvl: Dictionary=levels[last_level]
	run={"level":last_level,"pos":int(lvl.start),"mask":1<<int(lvl.start),"moves":0,"history":[]}
	if resume and int(config.run.get("level",-1)) == last_level:
		var h: Variant = config.run.get("history",[])
		var p:=int(config.run.get("pos",-1))
		var m:=int(config.run.get("mask",0))
		if p>=0 and p<lvl.cells.size() and m>0 and m<((1<<lvl.cells.size())-1) and h is Array:
			run={"level":last_level,"pos":p,"mask":m,"moves":int(config.run.get("moves",0)),"history":h}
	transitions=_transitions(lvl)
	_store_run()
	_show_game()

func _show_game() -> void:
	_new_scene("game")
	var lvl: Dictionary=levels[last_level]
	var background:=_art(PLAY_HARD if last_level==20 else PLAY_ART,Rect2(0,0,420,960))
	var skin:=ShaderMaterial.new()
	skin.shader=preload("res://assets/gameplay-art.gdshader")
	skin.set_shader_parameter("original_number",last_level in [6,20])
	skin.set_shader_parameter("original_label",lvl.label=="MEDIUM" or last_level==20)
	background.material=skin
	if last_level not in [6,20]:
		_label("%02d" % (last_level+1),Rect2(250,87,66,67),55,NAVY,1000)
	if lvl.label!="MEDIUM" and last_level!=20:
		var color:=Color("#a95518")
		_label(lvl.label,Rect2(139,63,84,28),18,color,1000)
		var bars:=1 if lvl.label=="EASY" else 3
		for i in range(3):
			var bar:=_panel(Rect2(236+i*13,70,9,13),color if i<bars else Color("#e5bea1"),3,stage)
			var badge:=bar.get_theme_stylebox("panel") as StyleBoxFlat
			badge.shadow_size=0
			badge.set_border_width_all(0)
	_board(Rect2(17,161,386,654),lvl.cells,lvl.pads,int(run.pos),int(run.mask),"game",lvl.walls)
	_art_button(Rect2(16,68,59,60),"Back to levels",func(): if not busy: show_levels())
	_art_button(Rect2(345,68,59,60),"Pause",pause_game)
	undo_btn=_art_button(Rect2(18,830,183,76),"Undo",undo_move)
	undo_btn.disabled=run.history.is_empty()
	_art_button(Rect2(217,830,186,76),"Hint",give_hint)
	var tip:=""
	if last_level==0 and int(run.moves)==0:
		tip=("Swipe to roll" if not config.touch_tip_seen else "") if touch_mode else "Use arrow keys or drag"
	status=_label(tip,Rect2(15,778,390,38),17,Color("#754e43"),750)

func _store_run() -> void:
	config.run=run.duplicate(true)
	save_game()

func _transitions(lvl: Dictionary) -> Array:
	maps.clear()
	var route_table := []
	edge_masks=[]
	var cells: Array=lvl.cells
	var gates: Array=lvl.pads
	var barriers: Dictionary={}
	for wall in lvl.walls:
		var a:=int(wall[0])
		var b:=int(wall[1])
		barriers[Vector2i(a,b)]=true
		barriers[Vector2i(b,a)]=true
	for i in range(cells.size()):
		var p: Array=cells[i]
		maps[Vector2i(int(p[0]),int(p[1]))]=i
	for i in range(cells.size()):
		var c: Array=cells[i]
		var tile_routes:= []
		var row_masks:= []
		for d in DIRS:
			var path := []
			var mask:=0
			var from:=i
			var p := Vector2i(int(c[0]),int(c[1]))+Vector2i(d)
			while maps.has(p):
				var idx: int=maps[p]
				if barriers.has(Vector2i(from,idx)): break
				path.append(idx)
				mask|=1<<idx
				from=idx
				if gates.has(idx): break
				p+=d
			tile_routes.append(path)
			row_masks.append(mask)
		route_table.append(tile_routes)
		edge_masks.append(row_masks)
	return route_table

func move(d: int) -> void:
	if screen!="game" or is_instance_valid(layer) or advance_busy: return
	if busy:
		queued_direction=d
		return
	var path: Array=transitions[int(run.pos)][d]
	if path.is_empty():
		_click("wall")
		_note("That side is blocked.")
		return
	busy=true
	var snapshot: Array = [int(run.pos),int(run.mask),int(run.moves)]
	run.history.append(snapshot)
	if run.history.size()>140: run.history.pop_front()
	run.moves=int(run.moves)+1
	var cells: Array=levels[last_level].cells
	status.text=""
	undo_btn.disabled=true
	var waypoints := path.map(func(i): return cells[int(i)])
	var total := (1<<cells.size())-1
	var finishing_mask:=int(run.mask)
	for i in path: finishing_mask|=1<<int(i)
	var finishing:=finishing_mask==total
	var final_tile: Array[int]=[-1]
	await board_view.roll_path(waypoints,func(offset: int):
		var i := int(path[offset])
		run.pos=i
		var mask:=int(run.mask)
		if not (mask & (1<<i)):
			run.mask=mask|(1<<i)
			var is_final: bool=int(run.mask)==total
			board_view.wet_paint(i,Vector2(DIRS[d]),is_final)
			if is_final:
				final_tile[0]=i
				_click("liquid")
			elif offset==0 or offset==path.size()-1: _click("paint"),
		finishing)
	busy=false
	undo_btn.disabled=false
	if config.vibration and OS.has_feature("mobile"): Input.vibrate_handheld(15)
	if finishing:
		_click("settle")
		queued_direction=-1
		win(final_tile[0])
	else:
		_store_run()
		var pending:=queued_direction
		queued_direction=-1
		if pending>=0: move.call_deferred(pending)

func undo_move() -> void:
	if screen!="game" or busy or is_instance_valid(layer) or run.history.is_empty(): return
	busy=true
	var snap: Array=run.history.pop_back()
	var from:=int(run.mask)
	run.pos=int(snap[0]);run.mask=int(snap[1]);run.moves=int(snap[2])
	var current:=int(run.mask)
	var cells: Array=levels[last_level].cells
	for i in range(cells.size()):
		if (from & (1<<i))!=(current & (1<<i)): board_view.paint(i,(current & (1<<i))!=0)
	await board_view.roll(cells[int(run.pos)],0.21)
	undo_btn.disabled=run.history.is_empty()
	busy=false
	_click("undo")
	_store_run()
	_note("Last swipe undone.")

func give_hint() -> void:
	if screen!="game" or busy or is_instance_valid(layer) or hint_active: return
	hint_active=true
	var rev:=scene_revision
	var pos:=int(run.pos)
	var mask:=int(run.mask)
	_note("Looking for a route…")
	var direction := await _hint_from(pos,mask,levels[last_level].cells.size(),rev)
	if rev!=scene_revision: return
	hint_active=false
	if direction==-3 or busy or screen!="game" or is_instance_valid(layer) or int(run.pos)!=pos or int(run.mask)!=mask: return
	if direction<0:
		_note("The search is taking too long. Try Undo." if direction==-2 else "No route from here. Try Undo or Restart.")
		return
	var text_dir: Array[String]=["up","right","down","left"]
	_note("Try swiping "+text_dir[direction]+".")
	if not config.reduced:
		var ids: Array=transitions[pos][direction]
		var mesh: MeshInstance3D=board_view.meshes[int(ids[-1])]
		var blink:=stage.create_tween()
		blink.tween_property(mesh,"scale",Vector3(.82,1.38,.82),0.14)
		blink.tween_property(mesh,"scale",Vector3.ONE,0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

# A state is a paint bitmask plus the resting tile. No designer key is read here.
func _hint_from(start: int, mask: int, count: int, revision := -1) -> int:
	var solved: int=(1<<count)-1
	var queue:=PackedInt64Array([(mask<<6)|start])
	var path_first:=PackedInt32Array([-1])
	var seen: Dictionary={queue[0]:true}
	for idx in range(160000):
		if idx>=queue.size(): return -1
		if revision>=0 and idx>0 and idx%1300==0:
			await get_tree().process_frame
			if revision!=scene_revision or screen!="game" or busy or int(run.pos)!=start or int(run.mask)!=mask: return -3
		var p:=int(queue[idx]&63)
		var old:=queue[idx]>>6
		if old==solved: return path_first[idx]
		for d in range(4):
			var path: Array=transitions[p][d]
			if path.is_empty(): continue
			var new_mask:=old|int(edge_masks[p][d])
			var k:=(new_mask<<6)|int(path[-1])
			if seen.has(k): continue
			seen[k]=true
			queue.append(k)
			path_first.append(d if path_first[idx]<0 else path_first[idx])
	return -2

func _note(message: String) -> void:
	if is_instance_valid(status): status.text=message

func pause_game() -> void:
	if busy or screen!="game" or is_instance_valid(layer): return
	finger=-1
	layer=Control.new()
	_fill(0,0,420,960,layer);stage.add_child(layer)
	var tint:=ColorRect.new()
	tint.color=Color(0.095,0.103,0.17,0.57)
	tint.mouse_filter=Control.MOUSE_FILTER_STOP
	_fill(0,0,420,960,tint);layer.add_child(tint)
	_panel(Rect2(49,330,322,313),CREAM,32,layer)
	_label("Paused",Rect2(66,348,288,65),49,NAVY,1000,layer)
	_btn("Resume",Rect2(74,421,272,55),resume_game,"red","play",29,layer)
	_btn("Restart",Rect2(74,488,272,55),func(): start_level(last_level),"cream","reset",28,layer)
	_btn("Levels",Rect2(74,554,272,55),show_levels,"cream","grid",28,layer)
	if not config.reduced:
		layer.modulate.a=0.0
		create_tween().tween_property(layer,"modulate:a",1.0,.17)

func resume_game() -> void:
	if is_instance_valid(layer):
		layer.hide()
		layer.queue_free()
	layer=null
	finger=-1

func win(origin_tile: int) -> void:
	if screen!="game": return
	var moves:=int(run.moves)
	var id:=str(last_level)
	var old:=int(config.best.get(id,99999))
	config.best[id]=mini(old,moves)
	config.completed[id]=true
	config.run={}
	save_game()
	_art_win(moves,int(config.best[id]))
	var version:=scene_revision
	if config.reduced:
		_click("gold")
		return
	celebrating=true
	captured_reveal=false
	await get_tree().create_timer(.30).timeout
	if version!=scene_revision or not celebrating: return
	_click("ripple")
	await board_view.ripple_from(origin_tile,int(run.pos))
	if version!=scene_revision or not celebrating: return
	_reveal_victory()

func _reveal_victory() -> void:
	_click("gold")
	victory_tw=create_tween().bind_node(stage)
	victory_tw.tween_method(_title_frame,0.,1.,.50)
	victory_tw.parallel().tween_callback(_make_confetti).set_delay(.20)
	victory_tw.parallel().tween_method(_stats_frame,0.,1.,.44).set_delay(.50)
	victory_tw.tween_callback(func(): celebrating=false;captured_reveal=true)

func _title_frame(t: float) -> void:
	var spring:=lerpf(.70,1.08,sin(t/.62*PI*.5)) if t<.62 else lerpf(1.08,1.,smoothstep(.62,1.,t))
	victory_style.set_shader_parameter("title_scale",spring)
	victory_style.set_shader_parameter("title_alpha",smoothstep(0.,.28,t))
	victory_style.set_shader_parameter("title_lift",lerpf(.059,0.,smoothstep(0.,.90,t)))
	victory_style.set_shader_parameter("sheen",lerpf(-.25,1.43,smoothstep(.22,1.,t)))

func _stats_frame(t: float) -> void:
	var eased:=1.-pow(1.-t,3.)
	victory_stats.modulate.a=eased
	victory_stats.position.y=lerpf(17.,0.,eased)
	victory_style.set_shader_parameter("stats_alpha",eased)
	victory_style.set_shader_parameter("stats_shift",.018*(1.-eased))

func _make_confetti() -> void:
	_click("sparkle")
	confetti=VictoryParticles.new()
	_fill(0.,0.,420.,960.,confetti)
	stage.add_child(confetti)

func _skip_victory() -> void:
	if not celebrating: return
	celebrating=false
	if victory_tw and victory_tw.is_valid(): victory_tw.kill()
	if is_instance_valid(confetti): confetti.queue_free()
	board_view.stop_ripple(int(run.pos))
	_title_frame(1.)
	_stats_frame(1.)
	captured_reveal=true

func _next() -> void:
	if advance_busy or screen!="win": return
	_skip_victory()
	if last_level+1>=levels.size():
		show_levels()
		return
	var next_index:=last_level+1
	if config.reduced:
		start_level(next_index)
		return
	advance_busy=true
	_click("next")
	if is_instance_valid(next_button):
		next_button.disabled=true
	var press:=create_tween().bind_node(stage)
	press.tween_method(func(v: float): victory_style.set_shader_parameter("button_compression",v),0.,1.,.067)
	var under:=create_tween().bind_node(stage)
	under.tween_method(func(v: float): victory_style.set_shader_parameter("stats_alpha",v),1.,0.,.21)
	under.parallel().tween_method(func(v: float): victory_style.set_shader_parameter("title_alpha",v),1.,0.,.21)
	under.parallel().tween_property(victory_stats,"modulate:a",0.,.20)
	await board_view.retract()
	start_level(next_index)
	stage.modulate.a=1.
	await board_view.assemble(int(run.pos),func(): _click("settle"))
	advance_busy=false

func _input(e: InputEvent) -> void:
	if screen=="win" and not advance_busy:
		if e is InputEventKey and e.pressed and not e.echo:
			if e.keycode in [KEY_ENTER,KEY_KP_ENTER]: _next();get_viewport().set_input_as_handled()
			elif e.keycode in [KEY_SPACE,KEY_ESCAPE]: _skip_victory();get_viewport().set_input_as_handled()
		elif ((e is InputEventScreenTouch and e.pressed) or (e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT)) and e.position.y<802.:
			_skip_victory()
		return
	if screen!="game" or advance_busy: return
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode==KEY_ESCAPE:
			if is_instance_valid(layer): resume_game()
			else: pause_game()
			get_viewport().set_input_as_handled()
			return
		if is_instance_valid(layer): return
		var map: Dictionary={KEY_UP:0,KEY_W:0,KEY_RIGHT:1,KEY_D:1,KEY_DOWN:2,KEY_S:2,KEY_LEFT:3,KEY_A:3}
		if map.has(e.keycode): move(map[e.keycode]);get_viewport().set_input_as_handled()
		elif e.keycode==KEY_Z: undo_move();get_viewport().set_input_as_handled()
		elif e.keycode==KEY_H: give_hint();get_viewport().set_input_as_handled()
	if is_instance_valid(layer) or not is_instance_valid(board_view): return
	if e is InputEventScreenTouch:
		if e.canceled:
			if finger==e.index: finger=-1
		elif e.pressed and finger==-1 and board_view.get_global_rect().has_point(e.position):
			touch_mode=true
			if last_level==0 and int(run.moves)==0 and not config.touch_tip_seen: _note("Swipe to roll")
			finger=e.index
			down_at=e.position
		elif not e.pressed and finger==e.index:
			_swipe_to(e.position-down_at)
			finger=-1
	elif e is InputEventMouseButton and e.device!=InputEvent.DEVICE_ID_EMULATION and e.button_index==MOUSE_BUTTON_LEFT:
		if e.pressed and board_view.get_global_rect().has_point(e.position):
			finger=-2
			down_at=e.position
		elif not e.pressed and finger==-2:
			_swipe_to(e.position-down_at)
			finger=-1

func _swipe_to(delta: Vector2) -> void:
	if delta.length()<19: return
	if last_level==0 and finger>=0: config.touch_tip_seen=true
	if absf(delta.x)>absf(delta.y): move(1 if delta.x>0 else 3)
	else: move(2 if delta.y>0 else 0)

func _click(name: String) -> void:
	if not config.sound or not is_instance_valid(audio) or not clips.has(name): return
	audio.stream=clips[name]
	audio.play()

func _music(notes: Array, length: float, air := false) -> AudioStreamWAV:
	var rate:=22050
	var out:=AudioStreamWAV.new()
	out.format=AudioStreamWAV.FORMAT_16_BITS
	out.mix_rate=rate
	var data:=PackedByteArray()
	data.resize(roundi(length*rate)*2)
	var rng:=RandomNumberGenerator.new()
	rng.seed=523
	for i in range(data.size()/2):
		var t:=float(i)/rate
		var wave:=0.
		for note in notes:
			var x: float=t-note[0]
			if x<0. or x>note[2]: continue
			var gain: float=minf(x*240.,1.)*exp(-x/note[2]*4.2)*note[3]
			var freq: float=note[1]
			var cycle:=TAU*freq*x
			wave+=gain*(sin(cycle)+.30*sin(cycle*2.02)+.09*sin(cycle*3.98))
		if air:
			wave+=rng.randf_range(-.22,.22)*pow(sin(PI*t/length),2.)
		data.encode_s16(i*2,clampi(roundi(wave*5100.),-32768,32767))
	out.data=data
	return out

func _tone(freq: float,length: float) -> AudioStreamWAV:
	var rate:=22050
	var out := AudioStreamWAV.new()
	out.format=AudioStreamWAV.FORMAT_16_BITS
	out.mix_rate=rate
	var bits := PackedByteArray()
	var frames:=int(length*rate)
	bits.resize(frames*2)
	for i in range(frames):
		var x:=float(i)/rate
		var env:=minf(x*140,1.0)*exp(-x/(length*.24))
		var s:=sin(TAU*freq*x)+.25*sin(TAU*freq*1.62*x)
		var n:=clampi(roundi(s*env*3650.0),-32768,32767)
		bits.encode_s16(i*2,n)
	out.data=bits
	return out

func _verify_levels() -> void:
	var errors:=0
	for n in range(levels.size()):
		var lvl: Dictionary=levels[n]
		var t:=_transitions(lvl)
		for wall in lvl.walls:
			var a:=int(wall[0]);var b:=int(wall[1])
			for dir in range(4):
				if t[a][dir].has(b) or t[b][dir].has(a):
					push_error("Wall traversal on level %d" % (n+1));errors+=1
		for row in t:
			for route in row:
				for j in range(route.size()-1):
					if lvl.pads.has(route[j]):
						push_error("Route crossed a pad on level %d" % (n+1));errors+=1
		var pos:=int(lvl.start)
		var mask:=1<<pos
		for d in lvl.solution:
			var path:Array=t[pos][int(d)]
			if path.is_empty(): errors+=1;break
			for a in path: mask|=1<<int(a)
			pos=int(path[-1])
		if mask!=((1<<lvl.cells.size())-1):
			push_error("Incomplete route for level "+str(n+1));errors+=1
		print("Level %02d: %2d tiles, reference route %2d swipes" % [n+1,lvl.cells.size(),lvl.solution.size()])
	var old_settings:=config.duplicate(true)
	_restore_campaign({"layout_rev":2,"best":{"0":5,"1":5,"2":5},"run":{"level":2,"pos":4}})
	if not config.run.is_empty() or config.best.has("1") or int(config.best.get("0",-1))!=5 or _played()!=3:
		push_error("Saved campaign migration lost unlocks or reused stale board data");errors+=1
	config=old_settings
	print("SOLVER VERIFIED ",levels.size()," levels; errors ",errors)
	get_tree().quit(1 if errors else 0)

func _shot(name: String) -> void:
	await get_tree().create_timer(0.28).timeout
	await RenderingServer.frame_post_draw
	var pic:=get_viewport().get_texture().get_image()
	if not pic.is_empty(): print("SCREENSHOT ",name," => ",pic.save_png(custom_qa.path_join(name+".png")))
	else: push_error("Empty screenshot "+name)

func _qa_click(at: Vector2) -> void:
	var move_event := InputEventMouseMotion.new()
	move_event.position=at
	get_viewport().push_input(move_event,true)
	for down in [true,false]:
		var e:=InputEventMouseButton.new()
		e.position=at;e.global_position=at
		e.button_index=MOUSE_BUTTON_LEFT;e.pressed=down
		e.button_mask=MOUSE_BUTTON_MASK_LEFT if down else 0
		get_viewport().push_input(e,true)
		await get_tree().process_frame

func _capture_all() -> void:
	config.best={"0":5,"1":6,"2":6,"3":4,"4":8,"5":9}
	show_home()
	await _shot("01-Home")
	await _qa_click(Vector2(105,840))
	if screen!="levels": push_error("Home Levels control did not work")
	await _shot("02-Levels")
	await _qa_click(Vector2(43,95))
	if screen!="home": push_error("Levels Back control did not work")
	await _qa_click(Vector2(303,840))
	if screen!="settings": push_error("Home Settings control did not work")

	_sync_music()
	await _shot("03-Settings")
	var sound_before: bool=config.sound
	await _qa_click(Vector2(345,833))
	if config.music or soundtrack.playing or config.sound!=sound_before:
		push_error("Music off affected sound or did not pause the loop")
	await _qa_click(Vector2(345,833))
	if not config.music or not soundtrack.playing:
		push_error("Music did not resume")
	print("MUSIC: live Settings switch pauses and resumes the loop independently")
	for index in range(4):
		var setting: String=["sound","vibration","reduced","contrast"][index]
		var initial: bool=config[setting]
		await _qa_click(Vector2(347,433+index*99))
		if config[setting]==initial: push_error("Settings did not toggle "+setting)
		await _qa_click(Vector2(347,433+index*99))
		if config[setting]!=initial: push_error("Settings did not restore "+setting)
	await _qa_click(Vector2(42,94))
	if screen!="home": push_error("Settings back link failed")
	start_level(6)
	var sol: Array=levels[6].solution
	var first := InputEventKey.new()
	first.keycode=[KEY_UP,KEY_RIGHT,KEY_DOWN,KEY_LEFT][int(sol[0])]
	first.pressed=true
	_input(first)
	while busy: await get_tree().process_frame
	if int(run.moves)!=1: push_error("Keyboard did not move marble")
	var directions := [Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT]
	var down:=InputEventScreenTouch.new()
	down.index=0;down.pressed=true;down.position=Vector2(202,490)
	_input(down)
	var up:=InputEventScreenTouch.new()
	up.index=0;up.pressed=false;up.position=down.position+directions[int(sol[1])]*65.0
	_input(up)
	while busy: await get_tree().process_frame
	if int(run.moves)!=2: push_error("Touch swipe did not move marble")
	for i in range(2,5): await move(int(sol[i]))
	await _shot("04-Gameplay")
	pause_game()
	await _shot("05-Pause")
	resume_game()
	var current:=int(run.mask)
	await undo_move()
	await move(int(sol[4]))
	if int(run.mask)!=current: push_error("Undo replay mismatch")
	for i in range(5,sol.size()): await move(int(sol[i]))
	if screen!="win": push_error("Expected victory screen")
	await get_tree().create_timer(2.22).timeout
	if not captured_reveal: push_error("Victory timeline did not finish")
	await _shot("06-Victory")
	print("QA RUN: ",sol.size()," swipes; victory best=",config.best.get("6",-1))
	await _qa_click(Vector2(210,850))
	while advance_busy: await get_tree().process_frame
	if screen!="game" or last_level!=7 or int(run.mask)!=(1<<int(run.pos)): push_error("Next Level control did not load the next board")
	await _victory_controls_qa()
	await _campaign_qa()
	config.best={}
	config.completed={}
	config.run={}
	show_levels()
	await _shot("07-Levels-Fresh-Progress")
	await _qa_click(Vector2(113,284))
	if screen!="levels": push_error("A locked level started")
	await _qa_click(Vector2(49,284))
	if screen!="game" or last_level!=0: push_error("The active level could not be selected")
	print("REFERENCE UI INPUT PASSED: Home, Levels, Settings, Next Level and locked tile")
	await _quit_clean()

# Reference art is drawn unchanged. Native controls sit on top, rather than
# baking progress or navigation into the pictures.
func _art(texture: Texture2D, rect: Rect2, parent: Control = null) -> TextureRect:
	var art := TextureRect.new()
	art.texture=texture
	art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode=TextureRect.STRETCH_SCALE
	art.mouse_filter=Control.MOUSE_FILTER_IGNORE
	(parent if parent else stage).add_child(art)
	_fill(rect.position.x,rect.position.y,rect.size.x,rect.size.y,art)
	return art

func _source_region(tex: Texture2D, rect: Rect2) -> AtlasTexture:
	var t:=AtlasTexture.new()
	t.atlas=tex;t.region=rect;t.filter_clip=true
	return t

func _art_button(rect: Rect2, caption: String, cb: Callable, locked := false, parent: Control = null) -> Button:
	var b:=Button.new()
	b.accessibility_name=caption
	b.tooltip_text=caption
	b.mouse_default_cursor_shape=Control.CURSOR_ARROW if locked else Control.CURSOR_POINTING_HAND
	b.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
	b.add_theme_stylebox_override("disabled",StyleBoxEmpty.new())
	var glow:=StyleBoxFlat.new()
	glow.bg_color=Color(1,1,1,.075);glow.set_corner_radius_all(roundi(minf(rect.size.y*.43,32.0)))
	var press:=glow.duplicate() as StyleBoxFlat
	press.bg_color=Color(.32,.07,.15,.15)
	var focus:=glow.duplicate() as StyleBoxFlat
	focus.bg_color=Color.TRANSPARENT
	focus.border_color=Color("#844622")
	focus.set_border_width_all(2)
	b.add_theme_stylebox_override("hover",glow)
	b.add_theme_stylebox_override("pressed",press)
	b.add_theme_stylebox_override("hover_pressed",press)
	b.add_theme_stylebox_override("focus",focus)
	b.disabled=locked
	b.focus_mode=Control.FOCUS_NONE if locked else Control.FOCUS_ALL
	if not locked:
		b.pressed.connect(func(): _click("move");cb.call())
	(parent if parent else stage).add_child(b)
	_fill(rect.position.x,rect.position.y,rect.size.x,rect.size.y,b)
	return b

func _art_home() -> void:
	_new_scene("home")
	_art(HOME_ART,Rect2(0,0,420,960))
	_art_button(Rect2(24,670,372,107),"Continue",_continue)
	_art_button(Rect2(17,803,186,75),"Levels",show_levels)
	_art_button(Rect2(215,803,186,75),"Settings",func(): back_screen="home";show_settings())

func _art_levels() -> void:
	_new_scene("levels")
	var art:=_art(LEVELS_ART,Rect2(0,0,420,960))
	var src:=Vector2(830,1894)
	var mul:=Vector2(420,960)/src
	var unlocked:=_played()
	var xs: Array[float]=[35,163,292,419,548,674]
	var ys: Array[float]=[497,887,1273,1656]
	var replace := PackedFloat32Array()
	replace.resize(24)
	for idx in range(levels.size()):
		var state:=0
		if _completed(idx): state=1
		elif idx==unlocked: state=2
		replace[idx]=float(state)
	var stencil:=ShaderMaterial.new()
	stencil.shader=preload("res://assets/levels-art.gdshader")
	stencil.set_shader_parameter("states",replace)
	art.material=stencil
	_art_button(Rect2(15,66,58,58),"Back to Home",show_home)
	for idx in range(levels.size()):
		var x:=idx%6
		var y:=idx/6
		var left:=xs[x]*mul.x
		var top:=ys[y]*mul.y
		var box:=Rect2(left,top,62,66)
		var done: bool=_completed(idx)
		var cur: bool=idx==unlocked
		if idx>=6 and done:
			var tick:=TextureRect.new()
			tick.texture=_icon("check",Color("#fff3de"))
			tick.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
			tick.mouse_filter=Control.MOUSE_FILTER_IGNORE
			stage.add_child(tick)
			_fill(left+25,top+50,13,12,tick)
		_art_button(box,"Level %d%s" % [idx+1," complete" if done else " locked" if idx>unlocked else ""],func(): start_level(idx,true),idx>unlocked)

func _art_win(moves: int, best: int) -> void:
	# Same stage, camera, and meshes as the last swipe; art goes behind the live board.
	screen="win"
	finger=-1
	for child in stage.get_children():
		if child!=board_view:
			child.hide()
			child.queue_free()
	var art:=_art(VICTORY_ART,Rect2(0,0,420,960))
	stage.move_child(art,0)
	victory_style=ShaderMaterial.new()
	victory_style.shader=preload("res://assets/victory-art.gdshader")
	art.material=victory_style
	victory_stats=Control.new()
	victory_stats.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_fill(0,0,420,960,victory_stats)
	stage.add_child(victory_stats)
	_art(_source_region(VICTORY_ART,Rect2(185,1500,183,70)),Rect2(93.6,760,92.6,35.5),victory_stats)
	_art(_source_region(VICTORY_ART,Rect2(401,1490,251,88)),Rect2(203,755,127,44.6),victory_stats)
	_label(str(moves),Rect2(30,755,60,40),26,NAVY,1000,victory_stats).horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	_label(str(best),Rect2(334,755,66,40),26,NAVY,1000,victory_stats).horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	if last_level+1<levels.size():
		next_button=_art_button(Rect2(34,812,352,85),"Next Level",_next)
	else:
		# Preserve the gold artwork; replace only the footer's Next label.
		victory_style.set_shader_parameter("hide_next",true)
		_label("All 24 levels complete",Rect2(33,728,354,30),24,Color("#8a4919"),1000,victory_stats)
		next_button=_btn("Levels",Rect2(34,816,352,80),_next,"red","grid",34,victory_stats)
	_art_button(Rect2(135,900,150,49),"Replay",func():
		if not advance_busy:
			_skip_victory()
			start_level(last_level))
	stage.modulate.a=1.0
	if not config.reduced:
		_title_frame(0.)
		_stats_frame(0.)

func _art_settings() -> void:
	_new_scene("settings")
	var art:=_art(SETTINGS_ART,Rect2(0,0,420,960))
	var style:=ShaderMaterial.new()
	style.shader=preload("res://assets/settings-art.gdshader")
	var keys := ["sound","vibration","reduced","contrast"]
	var labels := ["Sound","Vibration","Reduced motion","High contrast tiles"]
	var y_rows := [392.0,492.0,591.0,691.0]
	var current:=PackedFloat32Array()
	for k in keys: current.append(1.0 if config[k] else 0.0)
	style.set_shader_parameter("switches",current)
	art.material=style
	_art_button(Rect2(15,67,60,59),"Back to Home",show_home)
	for i in range(4):
		var key: String=keys[i]
		var caption: String=labels[i]
		var button := _art_button(Rect2(17,y_rows[i],386,82),caption,func():
			config[key]=not config[key]
			save_game()
			_sync_setting(style,keys,key))
		button.toggle_mode=true
		button.add_theme_stylebox_override("pressed",StyleBoxEmpty.new())
		button.add_theme_stylebox_override("hover_pressed",StyleBoxEmpty.new())
		button.set_pressed_no_signal(config[key])
		button.tooltip_text=caption+(" on" if config[key] else " off")
		button.toggled.connect(func(on: bool): button.tooltip_text=caption+(" on" if on else " off"))

	_music_setting_row()

func _music_setting_row() -> void:
	_panel(Rect2(16,793,388,81),Color("#fff0df"),34,stage)
	var icon:=_art(_icon("music",NAVY),Rect2(36,810,43,43))
	icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_label("Music",Rect2(94,803,191,56),26,NAVY,1000).horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	var on:=_source_region(SETTINGS_ART,Rect2(581,795,193,123))
	var off:=_source_region(SETTINGS_ART,Rect2(581,1188,193,123))
	var switch:=_art(on if config.music else off,Rect2(294,803,98,62))
	var mask:=ShaderMaterial.new()
	mask.shader=preload("res://assets/music-switch.gdshader")
	switch.material=mask
	_music_switch_mask(mask,on.region if config.music else off.region)
	var button:=_art_button(Rect2(17,793,386,81),"Music",func():
		config.music=not config.music
		switch.texture=on if config.music else off
		_music_switch_mask(mask,on.region if config.music else off.region)
		_sync_music()
		save_game())
	button.toggle_mode=true
	button.set_pressed_no_signal(config.music)
	button.add_theme_stylebox_override("pressed",StyleBoxEmpty.new())
	button.add_theme_stylebox_override("hover_pressed",StyleBoxEmpty.new())
	button.tooltip_text="Turn background music on or off. Game sounds are separate."

func _music_switch_mask(material: ShaderMaterial, region: Rect2) -> void:
	material.set_shader_parameter("sample_box",Vector4(region.position.x,region.position.y,region.end.x,region.end.y))

func _sync_setting(style: ShaderMaterial,keys: Array,changed: String) -> void:
	var updated:=PackedFloat32Array()
	for k in keys: updated.append(1.0 if config[k] else 0.0)
	if config.reduced:
		style.set_shader_parameter("switches",updated)
	else:
		var prev: PackedFloat32Array=style.get_shader_parameter("switches")
		var idx:=keys.find(changed)
		var from:=prev[idx]
		stage.create_tween().tween_method(func(v: float):
			updated[idx]=v
			style.set_shader_parameter("switches",updated),from,float(config[changed]),.14)

func _victory_record() -> void:
	# Approaching the final swipe using normal game moves, not a simulated win.
	config.reduced=true
	start_level(6)
	var route: Array=levels[6].solution
	for i in range(route.size()-1): await move(int(route[i]))
	config.reduced=false
	board_view.reduced=false
	stage.modulate.a=1.
	await get_tree().create_timer(.30).timeout
	await move(int(route[-1]))
	if screen!="win" or int(config.best.get("6",-1))!=levels[6].solution.size():
		push_error("Level 07 did not finish using the current campaign route")
		get_tree().quit(1)
		return
	await get_tree().create_timer(2.50).timeout
	if not captured_reveal: push_error("Victory title did not finish its reveal")
	await _qa_click(Vector2(210,853))
	while advance_busy: await get_tree().process_frame
	if screen!="game" or last_level!=7 or int(run.moves)!=0 or int(run.mask)!=(1<<int(run.pos)):
		push_error("Next Level did not start cleanly")
		get_tree().quit(1)
		return
	print("VICTORY MOVIE PASS: actual Level 07 clear, ripple and reveal, Next Level loads a fresh Level 08")
	await get_tree().create_timer(.65).timeout
	get_tree().quit()


func _victory_controls_qa() -> void:
	var route: Array=levels[0].solution
	config.reduced=true
	start_level(0)
	for i in range(route.size()-1): await move(int(route[i]))
	config.reduced=false
	board_view.reduced=false
	await move(int(route[-1]))
	if not celebrating: push_error("Victory should animate")
	await _qa_click(Vector2(210,925))
	if screen!="game" or last_level!=0 or int(run.moves)!=0 or int(run.mask)!=(1<<int(run.pos)):
		push_error("Replay should work immediately, even during the ripple")
	config.reduced=true
	start_level(20)
	var hard: Array=levels[20].solution
	for d in hard: await move(int(d))
	if not is_instance_valid(board_view) or screen!="win" or celebrating or int(config.best.get("20",-1))!=hard.size():
		push_error("Reduced Motion or Level 21 layout failed")
	await _qa_click(Vector2(210,850))
	if screen!="game" or last_level!=21 or advance_busy:
		push_error("Reduced Motion should advance instantly")
	config.reduced=false
	start_level(0)
	board_view.reduced=true
	for d in route: await move(int(d))
	var tap:=InputEventMouseButton.new()
	tap.pressed=true;tap.button_index=MOUSE_BUTTON_LEFT;tap.position=Vector2(200,500)
	_input(tap)
	if screen!="win" or celebrating or float(victory_style.get_shader_parameter("title_alpha"))!=1.0:
		push_error("Tap did not skip the reveal")
	print("VICTORY CONTROLS: early Replay, Reduced Motion, Level 21, and tap to skip verified")


func _campaign_qa() -> void:
	config.reduced=true
	start_level(1)
	var a:=int(run.pos)
	await move(1)
	if int(run.moves)!=1: push_error("Level 02 right opening was not playable")
	await undo_move()
	if int(run.pos)!=a or int(run.mask)!=(1<<a): push_error("Undo did not restore Level 02 opening")
	await move(0)
	if int(run.moves)!=1: push_error("Level 02 upper opening was not playable")
	start_level(2)
	await _shot("08-Level-03-Taller-Tray")
	start_level(4)
	if board_view.wall_count!=1: push_error("Level 05 wall was not drawn")
	await move(1)
	if int(run.pos)!=1: push_error("Level 05 pushed through its ivory wall")
	await _shot("09-Level-05-Wall")
	start_level(12)
	await move(1)
	var pad:=int(run.pos)
	if not levels[12].pads.has(pad): push_error("Level 13 did not stop on its pad")
	await move(1)
	await move(3)
	if int(run.pos)!=pad: push_error("A painted stop pad did not stop the return swipe")
	await _shot("10-Level-13-Pad")
	start_level(23)
	# Ask from a different opening than the written solution.
	var level: Dictionary=levels[23]
	var other:=1 if int(level.solution[0])!=1 else 0
	await move(other)
	await give_hint()
	if not status.text.begins_with("Try swiping "): push_error("Live Hint did not find a route from the alternate opening")
	start_level(23)
	await _shot("11-Level-24-Tall-Tray")
	for direction in levels[23].solution: await move(int(direction))
	if screen!="win" or not _completed(23): push_error("Level 24 did not finish")
	await _shot("12-Campaign-Complete")
	await _qa_click(Vector2(210,851))
	if screen!="levels": push_error("Finale did not return to Levels")
	print("CAMPAIGN PASS: new openings, wall, revisited pad, adaptive Hint and finale")
	config.reduced=false

func _record_campaign_start() -> void:
	_opening(true)
	await get_tree().create_timer(4.45).timeout
	if screen!="home" or not soundtrack.playing: push_error("Intro to Home or background music failed")
	await _qa_click(Vector2(210,715))
	if last_level!=0 or screen!="game": push_error("Home did not start Level 01")
	await get_tree().create_timer(.85).timeout
	for idx in range(3):
		for d in levels[idx].solution:
			await move(int(d))
			if screen=="game": await get_tree().create_timer(.20).timeout
		if screen!="win" or not _completed(idx):
			push_error("Campaign movie did not solve level %d" % (idx+1))
			get_tree().quit(1)
			return
		await get_tree().create_timer(2.30).timeout
		if idx<2:
			await _qa_click(Vector2(210,853))
			while advance_busy: await get_tree().process_frame
			if last_level!=idx+1 or screen!="game":
				push_error("Campaign movie did not advance")
				get_tree().quit(1)
				return
			await get_tree().create_timer(.70).timeout
	print("CAMPAIGN MOVIE PASS: Godot, studio, music and actual Levels 01–03")
	await _quit_clean()


func _short_screen_qa() -> void:
	config.reduced=true
	start_level(23)
	var footprint: Vector2=board_view.get_global_rect().size
	if footprint.x<=0. or footprint.y<=0.: push_error("Invalid responsive board bounds")
	await _shot("13-Short-Screen-Level-24")
	show_settings()
	await _shot("14-Short-Screen-Settings")
	print("SHORT SCREEN PASS: 360x640 play and Settings screenshots")
	await _quit_clean()
