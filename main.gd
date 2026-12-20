extends Control
const DesktopLayout = preload("res://desktop_layout.gd")
const DESKTOP_ART = preload("res://assets/ak-cream-background.png")
var desktop := false
var desktop_backdrop: Control
var desktop_back: Control
var desktop_pause: Control
var desktop_shades: Array[Control]=[]

const HomeMotion = preload("res://home_motion.gd")
const BackgroundShop = preload("res://background_shop.gd")
const SCENERY_SOURCE := "res://background_scene.gd"
const BACKGROUND_AUDIO_SOURCE := "res://background_audio.gd"
const BACKGROUND_AUDIO_DIR := "res://assets/background_audio/"
const ChapterIntro = preload("res://chapter_intro.gd")
const Mechanics = preload("res://mechanics_rules.gd")
const MECHANICS_REV := 1
const HARD_CAMPAIGN_REV := 1
const Puzzle = preload("res://puzzle.gd")
const SaveWallet = preload("res://save_wallet.gd")
const BoardView = preload("res://board.gd")
const Studio = preload("res://revised_studio.gd")
const CampaignFinale = preload("res://campaign_finale.gd")
const HEART_FULL = preload("res://assets/heart-full.svg")
const HEART_EMPTY = preload("res://assets/heart-empty.svg")
const HEART_DAMAGE = preload("res://assets/heart-damage.gdshader")
const MAX_HEARTS := 3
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
const CHAPTERS := [
	"Learn the Roll","Read the Board","Change the Route","Master the Route",
	"Long Crossings","Upper Paths","Bridgework","Hidden Turns","Deep Water",
	"High Ground","Winding Paths","Tall Towers","Many Ways Home","Castle Gates",
	"Inner Circles","The Final Climb","The Last Four"
]
const PAINT := {
	"raspberry":["Raspberry","#f32654",0], "ocean":["Ocean","#0089f5",600],
	"mint":["Mint","#08ce91",300], "mango":["Mango","#ff9818",400],
	"violet":["Violet","#8838f5",700], "ice":["Ice","#38d5ff",1000],
	"rainbow":["Rainbow","#a254fb",1500]
}
const HINT_PRICE := 500
const ICONS := {
	"music":"<path d='M9 17V5l12-2v12M9 8l12-2'/><ellipse cx='6' cy='17.5' rx='3' ry='2.5' fill='currentColor'/><ellipse cx='18' cy='15.5' rx='3' ry='2.5' fill='currentColor'/>",
	"back":"<path d='m15 4-8 8 8 8'/>",
	"exit":"<path d='M10 4H5v16h5m2-8h9m-4-4 4 4-4 4'/>",
	"pause":"<path d='M8 4v16m8-16v16'/>",
	"play":"<path fill='currentColor' stroke-width='1' d='M6.5 3.5 20 12 6.5 20.5z'/>",
	"undo":"<path d='M9 5 3 10l6 4M3 10h11a6 6 0 0 1 0 12h-3'/>",
	"bag":"<path d='M8 8V6a4 4 0 0 1 8 0v2'/><path d='M5 9h14l2 12H3z' fill='currentColor'/><path d='M8 11h.1m7.9 0h.1' stroke='#fff2df'/>",
	"coin":"<circle cx='12' cy='12' r='9' fill='#ffd646' stroke='#efa616'/><path d='m12 5 2 4 5 .6-3.5 3.4.8 5.1-4.3-2.2-4.3 2.2.8-5.1L5 9.6l5-.6z' fill='#fff08f' stroke='#ed9e14' stroke-width='1.2'/>",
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
var heart_tray: Panel
var heart_icons: Array[TextureRect] = []
var heart_fail: Control
var heart_damage: ColorRect
var heart_damage_tween: Tween
var status: Label
var layer: Control
var exit_layer: CanvasLayer
var exit_previous_focus: Control
var leaving_game := false
var screen := ""
var back_screen := "home"
var last_level := 0
var levels: Array = []
var chapters: Array = []
var chapter_by_level := PackedInt32Array()
var character_shop
var shop_balance: Label
var store_return := "home"
var intro_active:=false
var finale_view: Control
var config := {"sound":true,"vibration":true,"reduced":false,"contrast":false,"music":true,"touch_tip_seen":false,"best":{},"completed":{},"run":{}}
var run := {}
var busy := false
var finger := -1
var down_at := Vector2.ZERO
var transitions: Array = []
var wallet := SaveWallet.new()
var chapter_cover: Control
var chapter_snapshot: TextureRect
var intro_target := -1
var motion_qa := ""
var qa_completed := false
var level_list_scroll := -1
var hint_key := ""
var hint_direction := -1
var hint_worker: Thread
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
var background_store: Control
var background_view: Control
var background_audio: Node
var background_audition := ""
var background_canonical_audio := "classic"
var background_audio_started := false
var background_focused := true
var background_low_device := false
var classic_fade: Tween
var focus_scenery: Array[Control] = []
var music_resume_at:=0.0
var touch_mode := OS.has_feature("mobile")
var hint_active := false
var edge_masks: Array = []
var mechanics := {}
var trap_chips: Array[Button] = []

func _ready() -> void:
	desktop=DesktopLayout.enabled()
	if desktop:
		DesktopLayout.configure(get_window())
		get_viewport().size_changed.connect(_layout_desktop)
	Engine.max_fps=60
	if OS.has_feature("mobile"):
		var physical:=int(OS.get_memory_info().get("physical",0))
		background_low_device=physical>0 and physical<=3*1024*1024*1024
	get_tree().auto_accept_quit=false
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://levels.json"))
	levels = parsed if parsed is Array else []
	if FileAccess.file_exists("res://levels-expansion.json"):
		var extras: Variant=JSON.parse_string(FileAccess.get_file_as_string("res://levels-expansion.json"))
		if extras is Array: levels.append_array(extras)
	_apply_mechanics_levels()
	_apply_hard_campaign()
	for lvl in levels:
		lvl.pads = lvl.pads.map(func(value): return int(value))
	_read_chapters()
	var argv := OS.get_cmdline_user_args()
	if argv.has("--logic"):
		_load_test_routes()
		_verify_levels()
		return
	for arg in argv:
		if arg.begins_with("--qa="): custom_qa=arg.trim_prefix("--qa=")
		if arg.begins_with("--motion-qa="): motion_qa=arg.trim_prefix("--motion-qa=")
	if argv.has("--victory-video") or argv.has("--campaign-video"): custom_qa="movie"
	if not custom_qa.is_empty() or not motion_qa.is_empty(): _load_test_routes()
	load_game()
	if DisplayServer.get_name() != "headless":
		audio = AudioStreamPlayer.new()
		audio.max_polyphony=4
		add_child(audio)
		for pair in [["move",520.0],["paint",660.0],["wall",170.0],["undo",350.0],["victory",830.0]]:
			clips[pair[0]]=_tone(pair[1],0.14 if pair[0]!="victory" else 0.35)
		clips["liquid"]=_music([[0.,515.,.10,.8],[.035,255.,.135,.62]],.20)
		clips["heart_loss"]=_music([[0.,430.,.09,.52],[.045,225.,.13,.39]],.19)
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
	if not motion_qa.is_empty(): call_deferred("_motion_capture")
	elif argv.has("--campaign-video"): call_deferred("_record_campaign_start")
	elif argv.has("--victory-video"): call_deferred("_victory_record")
	elif argv.has("--short-screen"): call_deferred("_short_screen_qa")
	elif not custom_qa.is_empty(): call_deferred("_capture_all")
	elif has_meta("boot_owns_intro"): intro_active=true
	elif DisplayServer.get_name()!="headless": _opening(argv.has("--intro-video"))

func _apply_mechanics_levels() -> void:
	var edits: Variant=JSON.parse_string(FileAccess.get_file_as_string("res://mechanics_levels.json"))
	if not edits is Dictionary: return
	for id in edits:
		var index:=int(id)-1
		if index<0 or index>=levels.size() or not edits[id] is Dictionary: continue
		levels[index].merge(edits[id],true)

func _apply_hard_campaign() -> void:
	if not FileAccess.file_exists("res://hard_campaign.json"): return
	var edits: Variant=JSON.parse_string(FileAccess.get_file_as_string("res://hard_campaign.json"))
	if not edits is Dictionary: return
	for id in edits:
		var index:=int(id)-1
		if index<50 or index>=levels.size() or _has_mechanics(levels[index]) or not edits[id] is Dictionary: continue
		var level: Dictionary=levels[index]
		var changed: bool=false
		for key in ["cells","walls","pads","start"]:
			if edits[id].has(key) and edits[id][key]!=level.get(key): changed=true
		level.merge(edits[id],true)
		if changed: level["hard_board_rev"]=HARD_CAMPAIGN_REV
	# The new gate and trap layouts supersede only their prior local previews.
	for index in [95,143]:
		if index<levels.size() and _has_mechanics(levels[index]):
			levels[index]["hard_board_rev"]=HARD_CAMPAIGN_REV

func _migrate_hard_records() -> void:
	if int(config.get("hard_campaign_rev",0))>=HARD_CAMPAIGN_REV: return
	var archived: Variant=config.get("previous_board_best",{})
	if not archived is Dictionary: archived={}
	for id in config.best.keys():
		if not str(id).is_valid_int(): continue
		var index:=int(id)
		if index<0 or index>=levels.size() or not levels[index].has("hard_board_rev"): continue
		archived[id]=config.best[id]
		config.completed[id]=true
		config.best.erase(id)
	if not archived.is_empty(): config["previous_board_best"]=archived
	config["hard_campaign_rev"]=HARD_CAMPAIGN_REV

func _load_test_routes() -> void:
	var campaign_routes: Variant=JSON.parse_string(FileAccess.get_file_as_string("res://design/campaign-routes-500.json"))
	if campaign_routes is Array and campaign_routes.size()==levels.size():
		for i in range(levels.size()):
			if not levels[i].has("solution"): levels[i]["solution"]=campaign_routes[i]
	var original: Variant=JSON.parse_string(FileAccess.get_file_as_string("res://design/solver-routes.json"))
	if original is Array:
		for i in range(mini(levels.size(),original.size())): levels[i]["solution"]=original[i]
	for arg in OS.get_cmdline_user_args():
		if not arg.begins_with("--expansion-routes="): continue
		var extra: Variant=JSON.parse_string(FileAccess.get_file_as_string(arg.trim_prefix("--expansion-routes=")))
		if extra is Array:
			if extra.size()==levels.size():
				for i in range(levels.size()):
					if not levels[i].has("hard_board_rev"): levels[i]["solution"]=extra[i]
			elif extra.size()==400 and levels.size()==500:
				for i in range(400):
					if not levels[100+i].has("hard_board_rev"): levels[100+i]["solution"]=extra[i]
			else:
				for i in range(mini(76,extra.size())):
					if 24+i<levels.size() and not levels[24+i].has("hard_board_rev"): levels[24+i]["solution"]=extra[i+24 if extra.size()==100 else i]

func _opening(recording: bool) -> void:
	intro_active=true
	var hidden_stage:=stage
	var home_motion:=stage.get_node_or_null("HomeMotion")
	if home_motion: home_motion.hide()
	if not config.reduced or recording:
		var intro:=_splash(recording)
		intro.connect("handoff",func():
			if is_instance_valid(home_motion): home_motion.show()
			if is_instance_valid(hidden_stage) and not config.reduced:
				hidden_stage.position.y=8.
				hidden_stage.create_tween().tween_property(hidden_stage,"position:y",0.,.30).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT))
		intro.connect("ended",func(): intro_active=false;_sync_music())
	else:
		if is_instance_valid(home_motion): home_motion.show()
		intro_active=false
		_sync_music()

func _set_background_audition(id: String) -> void:
	background_audition=id
	_sync_music()

func _sync_music() -> void:
	if not is_instance_valid(soundtrack): return
	background_audio_started=true
	var id: String=background_audition if not background_audition.is_empty() else wallet.active_background()
	if not _background_available(id): id="classic"
	if not is_instance_valid(background_audio) and id!="classic" and ResourceLoader.exists(BACKGROUND_AUDIO_SOURCE):
		background_audio=load(BACKGROUND_AUDIO_SOURCE).new()
		add_child(background_audio)
		background_audio.low_memory=background_low_device
		background_audio.set_focused(background_focused)
	if not is_instance_valid(background_audio): id="classic"
	if is_instance_valid(background_audio):
		background_audio.configure(config.music,config.get("ambience",true),config.sound)
		id=background_audio.play_theme(id,1.2,not background_audition.is_empty())
	var changed:=id!=background_canonical_audio
	background_canonical_audio=id
	if classic_fade and classic_fade.is_running() and not changed and config.music: return
	if classic_fade and classic_fade.is_valid(): classic_fade.kill()
	if not config.music:
		_stop_classic_music()
	elif id=="classic":
		if not soundtrack.playing:
			soundtrack.volume_db=-60. if changed else -19.
			soundtrack.play(music_resume_at)
		soundtrack.stream_paused=not background_focused
		if changed:
			classic_fade=create_tween()
			classic_fade.tween_property(soundtrack,"volume_db",-19.,1.2)
		else: soundtrack.volume_db=-19.
	elif soundtrack.playing:
		if changed:
			classic_fade=create_tween()
			classic_fade.tween_property(soundtrack,"volume_db",-60.,1.2)
			classic_fade.tween_callback(_stop_classic_music)
		else: _stop_classic_music()

func _stop_classic_music() -> void:
	if soundtrack.playing:
		music_resume_at=soundtrack.get_playback_position()
		soundtrack.stop()
	soundtrack.volume_db=-19.

func _background_available(id: String) -> bool:
	if id=="classic": return true
	if id not in BackgroundShop.IDS or not ResourceLoader.exists("res://assets/background-thumbs/"+id+".webp"): return false
	if not ResourceLoader.exists(SCENERY_SOURCE) or not ResourceLoader.exists(BACKGROUND_AUDIO_SOURCE): return false
	for stem in ["music","air","win","accent"]:
		if not ResourceLoader.exists(BACKGROUND_AUDIO_DIR+id+"-"+stem+".ogg"): return false
	return true

func _mount_background(parent: Control, id: String, use: String, rect:=Rect2(0,0,420,960)) -> Control:
	if id=="classic" or not _background_available(id): return null
	var theme: Control=load(SCENERY_SOURCE).new()
	theme.name="Background_"+id
	theme.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_fill(rect.position.x,rect.position.y,rect.size.x,rect.size.y,theme)
	parent.add_child(theme)
	theme.configure(id,use,config.reduced,background_low_device or config.get("low_background_effects",false))
	theme.set_focused(background_focused)
	var alive: Array[Control]=[]
	for view in focus_scenery:
		if is_instance_valid(view) and not view.is_queued_for_deletion() and view.is_visible_in_tree(): alive.append(view)
	alive.append(theme)
	focus_scenery=alive
	if not config.reduced and use in ["home","game"]:
		theme.modulate.a=0.
		theme.create_tween().tween_property(theme,"modulate:a",1.,.45)
	return theme

func _protect_board_scenery() -> void:
	if not is_instance_valid(background_view) or not is_instance_valid(board_view): return
	if not background_view.has_method("set_safe_rect"): return
	var view_size: Vector2=Vector2(board_view.sv.size)
	var extent:=Rect2()
	var first:=true
	for cell in board_view.coords:
		for corner in [Vector3(-.66,0,-.66),Vector3(.66,1.15,-.66),Vector3(-.66,1.15,.66),Vector3(.66,0,.66)]:
			var projected: Vector2=board_view.camera.unproject_position(board_view.point(cell,0.)+corner)
			var point: Vector2=board_view.position+projected/view_size*board_view.size*board_view.scale
			if first: extent=Rect2(point,Vector2.ZERO);first=false
			else: extent=extent.expand(point)
	var margin:=extent.grow(9.)
	background_view.set_safe_rect(Rect2((margin.position-background_view.position)/background_view.size,margin.size/background_view.size))

func _background_victory() -> void:
	if is_instance_valid(background_view): background_view.victory()
	if is_instance_valid(background_audio) and background_canonical_audio!="classic":
		background_audio.victory()
	else: _click("gold")

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_IN,NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_RESUMED]:
		var focused:=what in [NOTIFICATION_APPLICATION_FOCUS_IN,NOTIFICATION_APPLICATION_RESUMED]
		if focused==background_focused: return
		background_focused=focused
		if is_instance_valid(soundtrack): soundtrack.stream_paused=not background_focused
		if is_instance_valid(audio): audio.stream_paused=not background_focused
		if is_instance_valid(background_audio): background_audio.set_focused(background_focused)
		if is_instance_valid(background_store): background_store.set_focused(background_focused)
		for view in focus_scenery:
			if is_instance_valid(view): view.set_focused(background_focused)
	if what==NOTIFICATION_WM_CLOSE_REQUEST: _show_exit_confirmation.call_deferred()
	if what==NOTIFICATION_WM_GO_BACK_REQUEST: _handle_exit_back.call_deferred()

func _handle_exit_back() -> void:
	if leaving_game: return
	if is_instance_valid(exit_layer): _dismiss_exit_confirmation()
	else: _show_exit_confirmation()

func _show_exit_confirmation() -> void:
	if leaving_game or is_instance_valid(exit_layer): return
	finger=-1
	exit_previous_focus=get_viewport().gui_get_focus_owner()
	exit_layer=CanvasLayer.new()
	exit_layer.name="ExitConfirmation"
	exit_layer.layer=100
	add_child(exit_layer)
	var dim:=ColorRect.new()
	dim.color=Color("#111932a6")
	dim.mouse_filter=Control.MOUSE_FILTER_STOP
	exit_layer.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var card:=Control.new()
	card.mouse_filter=Control.MOUSE_FILTER_IGNORE
	dim.add_child(card)
	card.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	card.offset_left=-181.0
	card.offset_right=181.0
	card.offset_top=-126.0
	card.offset_bottom=126.0
	card.pivot_offset=Vector2(181,126)
	_panel(Rect2(0,0,362,252),CREAM,32,card)
	_panel(Rect2(155,19,52,52),HONEY,20,card)
	var emblem:=TextureRect.new()
	emblem.texture=_icon("exit",NAVY)
	emblem.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	emblem.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	emblem.mouse_filter=Control.MOUSE_FILTER_IGNORE
	card.add_child(emblem)
	_fill(167,31,28,28,emblem)
	_label("Exit game?",Rect2(21,76,320,51),40,NAVY,1000,card)
	_label("Do you want to exit the game?",Rect2(19,128,324,34),20,NAVY,700,card)
	var keep:=_btn("Keep playing",Rect2(23,177,160,54),_dismiss_exit_confirmation,"selected","",20,card)
	keep.name="KeepPlaying"
	var confirm:=_btn("Exit game",Rect2(194,177,145,54),_quit_clean,"red","",20,card)
	confirm.name="ConfirmExit"
	keep.grab_focus()
	if not config.reduced:
		dim.modulate.a=0.0
		card.scale=Vector2.ONE*.94
		var tween:=dim.create_tween().set_parallel(true)
		tween.tween_property(dim,"modulate:a",1.0,.15)
		tween.tween_property(card,"scale",Vector2.ONE,.19).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _dismiss_exit_confirmation() -> void:
	if leaving_game or not is_instance_valid(exit_layer): return
	exit_layer.hide()
	exit_layer.queue_free()
	exit_layer=null
	if is_instance_valid(exit_previous_focus) and exit_previous_focus.is_visible_in_tree():
		exit_previous_focus.grab_focus()
	exit_previous_focus=null

func _quit_clean() -> void:
	if leaving_game: return
	leaving_game=true
	if hint_worker and hint_worker.is_started(): hint_worker.wait_to_finish()
	if is_instance_valid(soundtrack):
		soundtrack.stop()
		soundtrack.stream=null
		await get_tree().create_timer(.08).timeout
	get_tree().quit()

func _splash(recording: bool) -> Control:
	var intro:=Studio.new()
	intro.size=Vector2(420,960)
	intro.with_skip=not recording
	intro.sound_on=config.sound
	add_child(intro)
	return intro

func load_game() -> void:
	var ephemeral:=not custom_qa.is_empty() or not motion_qa.is_empty()
	var outcome: Error=wallet.load_save(FILE,not ephemeral)
	if outcome!=OK: push_warning("Could not read the previous save: "+error_string(outcome))
	config=wallet.data
	if FileAccess.file_exists("res://hard_campaign.json"): _migrate_hard_records()
	if not custom_qa.is_empty() and motion_qa.is_empty():
		config["chapter_seen"]={}
		for chapter in range(chapters.size()): config.chapter_seen[str(chapter)]=true
		config.hint_uses=12
	config["layout_rev"]=CAMPAIGN_REV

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
	config["layout_rev"]=CAMPAIGN_REV
	var outcome: Error=wallet.save_game()
	if outcome!=OK: push_warning("Could not save progress: "+error_string(outcome))

func _completed(index: int) -> bool:
	return config.completed.has(str(index)) or config.best.has(str(index))

func _played() -> int:
	for i in range(levels.size()):
		if not _completed(i): return i
	return levels.size()-1

func _current() -> int:
	return _played()

func _all_cleared() -> bool:
	return not levels.is_empty() and _completed(levels.size()-1) and _played()==levels.size()-1

func _paint_ink() -> Color:
	return Color(PAINT.get(str(wallet.active_paint()),PAINT.raspberry)[1])

func _read_chapters() -> void:
	var parsed: Variant=JSON.parse_string(FileAccess.get_file_as_string("res://chapters.json"))
	if parsed is Array and not parsed.is_empty(): chapters=parsed
	else:
		for i in range(CHAPTERS.size()):
			chapters.append({"chapter":i+1,"name":CHAPTERS[i],"from":6*i+1,"to":mini(6*i+6,levels.size())})
	chapter_by_level.resize(levels.size())
	var expected:=1
	for i in range(chapters.size()):
		var item: Dictionary=chapters[i]
		assert(int(item.chapter)==i+1 and int(item.from)==expected and int(item.to)<=levels.size())
		for level in range(int(item.from)-1,int(item.to)):
			chapter_by_level[level]=i
		expected=int(item.to)+1
	assert(expected==levels.size()+1)

func _chapter_for(index: int) -> int:
	return chapter_by_level[clampi(index,0,chapter_by_level.size()-1)]

func _fill(left: float,top: float,w: float,h: float,target: Control) -> void:
	target.position = Vector2(left,top)
	target.size = Vector2(w,h)

func _layout_desktop() -> void:
	if not desktop or not is_instance_valid(stage): return
	var view:=get_viewport().get_visible_rect().size
	var area:=DesktopLayout.bounds(view)
	stage.position.x=-area.position.x
	if is_instance_valid(desktop_backdrop):
		_fill(area.position.x,0.,area.size.x,area.size.y,desktop_backdrop)
	for i in range(desktop_shades.size()-1,-1,-1):
		var shade:=desktop_shades[i]
		if not is_instance_valid(shade):
			desktop_shades.remove_at(i)
		else: _fill(area.position.x,0.,area.size.x,area.size.y,shade)
	if screen!="game" or not is_instance_valid(board_view): return
	var play:=DesktopLayout.play_area(view,not levels[last_level].get("traps",[]).is_empty())
	_fill(play.position.x,play.position.y,play.size.x,play.size.y,board_view)
	if is_instance_valid(desktop_back): desktop_back.position.x=area.position.x+25.
	if is_instance_valid(desktop_pause): desktop_pause.position.x=area.end.x-81.
	_protect_board_scenery()

func _desktop_shade(shade: Control) -> void:
	if not desktop: return
	desktop_shades.append(shade)
	_layout_desktop()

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
	background_store=null
	background_view=null
	background_audition=""
	if background_audio_started: _sync_music()
	finale_view=null
	character_shop=null
	shop_balance=null
	layer=null
	heart_fail=null
	heart_damage=null
	heart_icons.clear()
	trap_chips.clear()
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
	if desktop:
		desktop_backdrop=null
		desktop_back=null
		desktop_pause=null
		desktop_shades.clear()
		desktop_backdrop=_mount_background(stage,wallet.active_background(),"desktop")
		if not is_instance_valid(desktop_backdrop):
			desktop_backdrop=_art(DESKTOP_ART,Rect2(0,0,420,960))
		stage.move_child(desktop_backdrop,0)
		if name=="game": back.hide()
		_layout_desktop()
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

func _board(rect: Rect2,cells: Array,pads: Array,pos: int,mask: Vector4i,mode := "game", walls: Array = []) -> void:
	board_view=BoardView.new()
	_fill(rect.position.x,rect.position.y,rect.size.x,rect.size.y,board_view)
	stage.add_child(board_view)
	board_view.reduced=config.reduced
	board_view.build(cells,pads,pos,mask,config.contrast,mode,walls)
	board_view.set_paint_color(_paint_ink(),wallet.active_paint()=="rainbow")
	board_view.set_character(wallet.active_character())

func show_home() -> void:
	_art_home()

func _continue() -> void:
	if _all_cleared():
		show_levels()
		return
	start_level(_current(),true)

func _header(title: String) -> void:
	_icon_button("back","Back",Rect2(19,54,49,49),show_home)
	_label(title,Rect2(83,45,251,74),55,NAVY,1000)

func show_levels() -> void:
	_art_levels()

func show_settings() -> void:
	_art_settings()

func start_level(index: int,resume: bool = false) -> void:
	if busy or is_instance_valid(chapter_cover): return
	var destination:=clampi(index,0,levels.size()-1)
	var chapter:=_chapter_for(destination)
	var show_intro: bool=not _completed(destination) and not config.get("chapter_seen",{}).has(str(chapter))
	var old_image: ImageTexture
	if show_intro and DisplayServer.get_name()!="headless" and is_instance_valid(stage):
		var frame:=get_viewport().get_texture().get_image()
		if not frame.is_empty():
			if desktop:
				var view:=get_viewport().get_visible_rect().size
				var width:=mini(frame.get_width(),roundi(frame.get_width()*420./maxf(420.,view.x)))
				frame=frame.get_region(Rect2i((frame.get_width()-width)/2,0,width,frame.get_height()))
			old_image=ImageTexture.create_from_image(frame)
	var existing: Dictionary=config.run
	var archived: Variant=config.get("frontier_run",{})
	if _completed(destination) and int(existing.get("level",-1))==_played() and not _all_cleared():
		config["frontier_run"]=existing.duplicate(true)
	else:
		if destination==_played() and archived is Dictionary and int(existing.get("level",-1))!=destination and int(archived.get("level",-1))==destination:
			existing=archived
	last_level=destination
	var lvl: Dictionary=levels[last_level]
	mechanics=Mechanics.prepare(lvl) if _has_mechanics(lvl) else {}
	var board_revision:=int(lvl.get("hard_board_rev",0))
	var replaced_run:=resume and int(existing.get("level",-1))==last_level and int(existing.get("hard_board_rev",0))!=board_revision
	var resume_id: String=""
	run={"level":last_level,"pos":int(lvl.start),"mask":Puzzle.initial(int(lvl.start)),"moves":0,"history":[],"hearts":MAX_HEARTS,"blocked_direction":-1}
	if resume and not replaced_run and int(existing.get("level",-1))==last_level and (mechanics.is_empty() or int(existing.get("mechanics_rev",0))==MECHANICS_REV):
		var h: Variant=existing.get("history",[])
		var p:=int(existing.get("pos",-1))
		var m:=Puzzle.decode(existing.get("mask",0))
		if p>=0 and p<lvl.cells.size() and Puzzle.contains(m,p) and m!=Puzzle.full(lvl.cells.size()) and h is Array:
			run={"level":last_level,"pos":p,"mask":m,"moves":int(existing.get("moves",0)),"history":[],
				"hearts":clampi(int(existing.get("hearts",MAX_HEARTS)),0,MAX_HEARTS),
				"blocked_direction":clampi(int(existing.get("blocked_direction",-1)),-1,3)}
			for step in h:
				if step is Array and step.size()>=3 and int(step[0])>=0 and int(step[0])<lvl.cells.size():
					run.history.append([int(step[0]),Puzzle.decode(step[1]),int(step[2]),step[3] if step.size()>3 else [0.,1.]])
			if existing.get("orientation") is Array: run["orientation"]=existing.orientation.duplicate()
			if existing.get("facing") is Array: run["facing"]=existing.facing.duplicate()
			resume_id=str(existing.get("id",""))
			if not resume_id.is_empty(): config.run=existing
	if board_revision>0: run.hard_board_rev=board_revision
	if not mechanics.is_empty():
		run.mechanics_rev=MECHANICS_REV
		run.turn=maxi(0,int(existing.get("turn",0))) if not resume_id.is_empty() else 0
	run.id=wallet.begin_run(last_level,resume_id)
	transitions=_transitions(lvl)
	hint_key=""
	_store_run(false)
	_show_game()
	if replaced_run: _note("Board updated. Starting a fresh attempt.")
	if int(run.hearts)==0:
		_show_heart_failure()
	elif show_intro:
		_begin_chapter(chapter,old_image)

func _begin_chapter(chapter: int,previous: ImageTexture) -> void:
	intro_target=last_level
	stage.modulate.a=1.
	finger=-1
	var focus_owner:=get_viewport().gui_get_focus_owner()
	if focus_owner: focus_owner.release_focus()
	if previous:
		chapter_snapshot=_art(previous,Rect2(0,0,420,960))
		chapter_snapshot.mouse_filter=Control.MOUSE_FILTER_IGNORE
		var plate:=chapter_snapshot
		stage.create_tween().tween_property(plate,"modulate:a",0.,.30 if not config.reduced else .10)
	var cover:=ChapterIntro.new()
	var metadata: Dictionary=chapters[chapter]
	cover.number=int(metadata.chapter)
	cover.title=str(metadata.name)
	cover.first=int(metadata.from)
	cover.last=int(metadata.to)
	cover.character_id=wallet.active_character()
	cover.pigment=_paint_ink()
	cover.reduced=config.reduced
	_fill(0,0,420,960,cover)
	chapter_cover=cover
	cover.cue.connect(_chapter_cue)
	cover.finished.connect(_finish_chapter.bind(chapter,cover))
	stage.add_child(cover)
	if desktop:
		var curtain:=ColorRect.new()
		curtain.color=CREAM
		curtain.show_behind_parent=true
		curtain.mouse_filter=Control.MOUSE_FILTER_IGNORE
		cover.add_child(curtain)
		_desktop_shade(curtain)
	_mount_background(cover,wallet.active_background(),"chapter")

func _chapter_cue(what: String) -> void:
	_click(what)
	if what=="next" and is_instance_valid(board_view) and not config.reduced:
		board_view.assemble(int(run.pos),func():
			_click("settle")
			if config.vibration and OS.has_feature("mobile"): Input.vibrate_handheld(12))

func _finish_chapter(chapter: int,cover: Control) -> void:
	if chapter_cover!=cover or intro_target!=last_level: return
	if is_instance_valid(board_view): board_view.finish_assembly(int(run.pos))
	cover.hide()
	cover.queue_free()
	if is_instance_valid(chapter_snapshot):
		chapter_snapshot.hide()
		chapter_snapshot.queue_free()
	chapter_cover=null
	chapter_snapshot=null
	intro_target=-1
	finger=-1
	if not config.get("chapter_seen") is Dictionary: config["chapter_seen"]={}
	config.chapter_seen[str(chapter)]=true
	save_game()

func _wait_chapter() -> void:
	while is_instance_valid(chapter_cover): await get_tree().process_frame

func _show_game() -> void:
	_new_scene("game")
	var lvl: Dictionary=levels[last_level]
	var themed:=false
	if desktop:
		background_view=desktop_backdrop
		themed=background_view.has_method("set_safe_rect")
		_panel(Rect2(78,26,264,75),Color("#fff0dd"),22,stage)
		_label(lvl.label,Rect2(90,30,240,19),14,Color("#a95518"),1000)
		_label("Level %02d" % (last_level+1),Rect2(83,43,254,57),43,NAVY,1000)
		var play:=DesktopLayout.play_area(get_viewport().get_visible_rect().size,not lvl.get("traps",[]).is_empty())
		_board(play,lvl.cells,lvl.pads,int(run.pos),run.mask,"desktop",lvl.walls)
	else:
		var background:=_art(PLAY_HARD if last_level==20 else PLAY_ART,Rect2(0,0,420,960))
		var skin:=ShaderMaterial.new()
		skin.shader=preload("res://assets/gameplay-art.gdshader")
		skin.set_shader_parameter("original_number",last_level in [6,20])
		skin.set_shader_parameter("original_label",lvl.label=="MEDIUM" or last_level==20)
		background.material=skin
		background_view=_mount_background(stage,wallet.active_background(),"game")
		themed=is_instance_valid(background_view)
		if themed:
			_panel(Rect2(83,59,254,97),Color("#fff0dd"),26,stage)
			_label("Level",Rect2(100,83,145,65),47,NAVY,1000)
		if themed or last_level not in [6,20]:
			_label("%02d" % (last_level+1),Rect2(240,87,94,67),47 if last_level>=99 else 55,NAVY,1000)
		if themed or (lvl.label!="MEDIUM" and last_level!=20):
			var color:=Color("#a95518")
			var difficulty_size:=18
			var difficulty_font:=_font(1000)
			while difficulty_size>11 and difficulty_font.get_string_size(lvl.label,HORIZONTAL_ALIGNMENT_LEFT,-1,difficulty_size).x>108.:
				difficulty_size-=1
			_label(lvl.label,Rect2(122,63,111,28),difficulty_size,color,1000)
			var bars:=1 if lvl.label=="EASY" else 3
			for i in range(3):
				var bar:=_panel(Rect2(236+i*13,70,9,13),color if i<bars else Color("#e5bea1"),3,stage)
				var badge:=bar.get_theme_stylebox("panel") as StyleBoxFlat
				badge.shadow_size=0
				badge.set_border_width_all(0)
		_board(Rect2(17,203,386,612),lvl.cells,lvl.pads,int(run.pos),run.mask,"game",lvl.walls)
	_protect_board_scenery()
	var orientation: Variant=run.get("orientation",[])
	if orientation is Array and orientation.size()==4:
		var q:=Quaternion(float(orientation[0]),float(orientation[1]),float(orientation[2]),float(orientation[3]))
		if q.is_finite() and q.length_squared()>.001: board_view.ball.quaternion=q.normalized()
	var face: Variant=run.get("facing",[])
	if face is Array and face.size()==2:
		board_view.set_character_facing(Vector2(float(face[0]),float(face[1])))
	if desktop:
		desktop_back=_icon_button("back","Back to levels",Rect2(16,29,56,56),func(): if not busy: show_levels())
		desktop_pause=_icon_button("pause","Pause",Rect2(345,29,56,56),pause_game)
	elif themed:
		_icon_button("back","Back to levels",Rect2(16,68,59,60),func(): if not busy: show_levels())
		_icon_button("pause","Pause",Rect2(345,68,59,60),pause_game)
	else:
		_art_button(Rect2(16,68,59,60),"Back to levels",func(): if not busy: show_levels())
		_art_button(Rect2(345,68,59,60),"Pause",pause_game)
	_build_hearts()
	if desktop: heart_tray.position.y=107.
	var hint_btn:=_btn("Hint",Rect2(112,865.,196,61) if desktop else Rect2(112,830,196,72),give_hint,"gold","hint",33)
	hint_btn.name="Hint"
	_refresh_hint_count()
	var tip:=""
	if last_level==0 and int(run.moves)==0:
		tip=("Swipe to roll" if not config.touch_tip_seen else "") if touch_mode else "Use arrow keys or drag"
	status=_label(tip,Rect2(-60,826,540,32) if desktop else Rect2(15,778,390,38),17,Color("#754e43"),750)
	if themed:
		status.add_theme_color_override("font_color",NAVY)
		status.add_theme_color_override("font_outline_color",CREAM)
		status.add_theme_constant_override("outline_size",8)
	trap_chips.clear()
	if not mechanics.is_empty():
		board_view.set_mechanics(lvl,run)
		if not lvl.get("traps",[]).is_empty(): _build_trap_meter()
		_mechanics_tip()
	if desktop: _layout_desktop()

func _store_run(use_board:=true) -> void:
	if run.is_empty(): return
	var saved:=run.duplicate(true)
	saved.mask=Puzzle.encode(run.mask)
	if use_board and screen=="game" and is_instance_valid(board_view) and is_instance_valid(board_view.ball):
		var q: Quaternion=board_view.ball.quaternion
		saved.orientation=[q.x,q.y,q.z,q.w]
		var face: Vector2=board_view.get_character_facing()
		saved.facing=[face.x,face.y]
		run["orientation"]=saved.orientation.duplicate()
		run["facing"]=saved.facing.duplicate()
	saved.history=[]
	for entry in run.history:
		saved.history.append([int(entry[0]),Puzzle.encode(entry[1]),int(entry[2]),entry[3] if entry.size()>3 else [0.,1.]])
	config.run=saved
	save_game()

func _transitions(lvl: Dictionary) -> Array:
	var paths:=Puzzle.transitions(lvl)
	edge_masks=Puzzle.build_edges(paths)
	return paths

func move(d: int) -> void:
	if screen!="game" or is_instance_valid(layer) or is_instance_valid(chapter_cover) or advance_busy or d<0 or d>3 or int(run.hearts)<=0: return
	if busy:
		if mechanics.is_empty(): queued_direction=d
		return
	var decision: Dictionary={} if mechanics.is_empty() else Mechanics.step(mechanics,run,d)
	var path: Array=transitions[int(run.pos)][d] if decision.is_empty() else decision.path
	if not decision.is_empty() and decision.hit and not decision.moved:
		_apply_trap_damage(d,decision)
		return
	if path.is_empty():
		_blocked_swipe(d)
		return
	run.blocked_direction=-1
	busy=true
	var face: Vector2=board_view.get_character_facing()
	var snapshot: Array = [int(run.pos),run.mask,int(run.moves),[face.x,face.y]]
	hint_key=""
	run.history.append(snapshot)
	if run.history.size()>140: run.history.pop_front()
	run.moves=int(run.moves)+1
	var cells: Array=levels[last_level].cells
	status.text=""
	var waypoints := path.map(func(i): return cells[int(i)])
	var total:=Puzzle.full(cells.size())
	var finishing_mask: Vector4i=run.mask
	for i in path: finishing_mask=Puzzle.paint(finishing_mask,int(i))
	if not decision.is_empty(): finishing_mask=decision.mask
	var finishing:=finishing_mask==total
	var final_tile: Array[int]=[-1]
	await board_view.roll_path(waypoints,func(offset: int):
		var i := int(path[offset])
		run.pos=i
		var mask: Vector4i=run.mask
		if not Puzzle.contains(mask,i):
			run.mask=Puzzle.paint(mask,i)
			var is_final: bool=run.mask==total
			board_view.wet_paint(i,Vector2(DIRS[d]),is_final)
			if is_final:
				final_tile[0]=i
				_click("liquid")
			elif offset==0 or offset==path.size()-1: _click("paint"),
		finishing and (decision.is_empty() or int(decision.portal_to)<0))
	if not decision.is_empty():
		var exit_cell:=int(decision.portal_to)
		if exit_cell>=0:
			await board_view.animate_teleport(cells[int(decision.portal_from)],cells[exit_cell])
			board_view.wet_paint(exit_cell,Vector2(DIRS[d]),finishing)
			if finishing: final_tile[0]=exit_cell
		run.pos=int(decision.pos)
		run.mask=decision.mask
		run.turn=int(decision.turn)
		board_view.set_mechanics(levels[last_level],run)
		_refresh_trap_meter()
		if decision.hit:
			busy=false
			_apply_trap_damage(d,decision)
			if int(run.hearts)==0: return
		elif exit_cell>=0:
			_note("Teleported. Swipe from the exit.")
		elif not decision.opened.is_empty():
			_note("Path unlocked!")
	busy=false
	if config.vibration and OS.has_feature("mobile"): Input.vibrate_handheld(15)
	_click("settle")
	if finishing:
		queued_direction=-1
		win(final_tile[0])
	else:
		_store_run()
		var pending:=queued_direction
		queued_direction=-1
		if pending>=0 and not transitions[int(run.pos)][pending].is_empty():
			# An input buffered during a roll can continue moving, but it cannot
			# penalize a collision that did not exist when the player swiped.
			move.call_deferred(pending)

# Internal rewind used by renderer QA; not bound to any player control.
func undo_move() -> void:
	if screen!="game" or busy or is_instance_valid(layer) or is_instance_valid(chapter_cover) or run.history.is_empty(): return
	busy=true
	var snap: Array=run.history.pop_back()
	var before: Vector4i=run.mask
	run.pos=int(snap[0]);run.mask=snap[1];run.moves=int(snap[2])
	var current: Vector4i=run.mask
	hint_key=""
	var cells: Array=levels[last_level].cells
	for i in range(cells.size()):
		if Puzzle.contains(before,i)!=Puzzle.contains(current,i): board_view.paint(i,Puzzle.contains(current,i))
	await board_view.roll(cells[int(run.pos)],0.21)
	if snap.size()>3 and snap[3] is Array and snap[3].size()==2:
		board_view.set_character_facing(Vector2(float(snap[3][0]),float(snap[3][1])))
	busy=false
	_click("undo")
	_store_run()
	_note("Last swipe undone.")

func _has_mechanics(lvl: Dictionary) -> bool:
	return not (lvl.get("portals",[]).is_empty() and lvl.get("gates",[]).is_empty() and lvl.get("traps",[]).is_empty())

func _mechanics_tip() -> void:
	var lvl: Dictionary=levels[last_level]
	if not lvl.get("traps",[]).is_empty(): _note("Traps change after a swipe that moves.")
	elif not lvl.get("portals",[]).is_empty(): _note("Enter one portal. Exit the other.")
	elif not lvl.get("gates",[]).is_empty(): _note("Collect a key or paint a switch.")

func _build_trap_meter() -> void:
	for i in range(3):
		var chip:=_btn(["Safe","Warning","Active"][i],Rect2(62+i*100,778 if desktop else 735,96,40),Callable(),"cream","",17)
		chip.mouse_filter=Control.MOUSE_FILTER_IGNORE
		chip.focus_mode=Control.FOCUS_NONE
		trap_chips.append(chip)
	_refresh_trap_meter()

func _refresh_trap_meter() -> void:
	if trap_chips.is_empty(): return
	var traps: Array=levels[last_level].get("traps",[])
	var phase:=posmod(int(run.get("turn",0))+int(traps[0].offset),3)
	var colors: Array[Color]=[Color("#a2dbbd"),HONEY,RASPBERRY]
	for i in range(trap_chips.size()):
		var chip:=trap_chips[i]
		chip.add_theme_stylebox_override("normal",_style(colors[i] if i==phase else Color("#efdbc6"),12))
		chip.add_theme_color_override("font_color",Color.WHITE if i==2 and i==phase else NAVY)
		chip.accessibility_name=chip.text+(" (current trap phase)" if i==phase else "")

func _apply_trap_damage(direction: int,result: Dictionary) -> void:
	run.blocked_direction=-1
	run.hearts=int(result.hearts)
	hint_key=""
	board_view.react_to_blocked_swipe(DIRS[direction],true,config.reduced)
	_refresh_hearts(int(run.hearts))
	_flash_heart_damage()
	_click("heart_loss")
	if config.vibration and OS.has_feature("mobile"): Input.vibrate_handheld(35)
	_note("Trap hit! One heart lost.")
	_store_run()
	if int(run.hearts)==0: _show_heart_failure(true)

func _build_hearts() -> void:
	heart_tray=_panel(Rect2(137,150,146,47),Color("#fff4e8"),20,stage)
	heart_tray.name="HeartTray"
	var box:=heart_tray.get_theme_stylebox("panel") as StyleBoxFlat
	box.border_color=Color("#e6b28e")
	box.shadow_size=4
	box.shadow_offset=Vector2(0,2)
	for i in range(MAX_HEARTS):
		var heart:=_art(HEART_FULL,Rect2(14+i*39,4,37,37),heart_tray)
		heart.pivot_offset=Vector2(18.5,18.5)
		heart_icons.append(heart)
	_refresh_hearts()

func _refresh_hearts(lost := -1) -> void:
	var hearts:=int(run.hearts)
	heart_tray.tooltip_text="%d of %d hearts" % [hearts,MAX_HEARTS]
	heart_tray.accessibility_name=heart_tray.tooltip_text
	for i in range(heart_icons.size()):
		# Leave an earlier heart completing its own deflate on rapid input.
		if i==lost and not config.reduced: continue
		if bool(heart_icons[i].get_meta("deflating",false)): continue
		heart_icons[i].texture=HEART_FULL if i<hearts else HEART_EMPTY
	if lost<0 or lost>=heart_icons.size() or config.reduced: return
	var heart:=heart_icons[lost]
	heart.set_meta("deflating",true)
	var tween:=heart.create_tween()
	tween.tween_property(heart,"scale",Vector2(1.11,1.06),.045)
	tween.tween_property(heart,"scale",Vector2(.83,.51),.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(func():
		heart.texture=HEART_EMPTY
		heart.set_meta("deflating",false))
	tween.tween_property(heart,"scale",Vector2.ONE,.19).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _flash_heart_damage() -> void:
	if config.reduced: return
	if not is_instance_valid(heart_damage):
		heart_damage=ColorRect.new()
		heart_damage.name="HeartDamage"
		heart_damage.mouse_filter=Control.MOUSE_FILTER_IGNORE
		var fx:=ShaderMaterial.new()
		fx.shader=HEART_DAMAGE
		heart_damage.material=fx
		_fill(0,0,420,960,heart_damage)
		stage.add_child(heart_damage)
	if heart_damage_tween and heart_damage_tween.is_valid(): heart_damage_tween.kill()
	heart_damage.modulate.a=1.
	heart_damage_tween=heart_damage.create_tween()
	heart_damage_tween.tween_property(heart_damage,"modulate:a",0.,.31).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _blocked_swipe(direction: int) -> void:
	var loses_heart:=int(run.blocked_direction)==direction
	board_view.react_to_blocked_swipe(DIRS[direction],loses_heart,config.reduced)
	_click("heart_loss" if loses_heart else "wall")
	if not loses_heart:
		run.blocked_direction=direction
		_note("Blocked. Same swipe again costs a heart.")
	else:
		run.blocked_direction=-1
		run.hearts=maxi(0,int(run.hearts)-1)
		_refresh_hearts(int(run.hearts))
		_flash_heart_damage()
		if config.vibration and OS.has_feature("mobile"): Input.vibrate_handheld(35)
		_note("Heart lost! Try a different direction.")
	_store_run()
	if int(run.hearts)==0: _show_heart_failure(true)

func _show_heart_failure(on_hit := false) -> void:
	if is_instance_valid(heart_fail): return
	finger=-1
	queued_direction=-1
	layer=Control.new()
	heart_fail=layer
	layer.name="HeartFailure"
	_fill(0,0,420,960,layer)
	stage.add_child(layer)
	var shade:=ColorRect.new()
	shade.color=Color("#271b35a8")
	_fill(0,0,420,960,shade)
	layer.add_child(shade)
	_desktop_shade(shade)
	var card:=Control.new()
	card.pivot_offset=Vector2(210,480)
	_fill(0,0,420,960,card)
	layer.add_child(card)
	_panel(Rect2(36,266,348,427),CREAM,33,card)
	_panel(Rect2(172,290,76,76),Color("#f9dfda"),31,card)
	_art(HEART_EMPTY,Rect2(180,299,60,60),card)
	_label("Level Failed",Rect2(56,371,308,61),42,NAVY,1000,card)
	_label("Out of hearts",Rect2(56,431,308,31),21,Color("#9b3752"),1000,card)
	_label("Retry this level with three fresh hearts.",Rect2(52,465,316,43),16,NAVY,800,card)
	var retry:=_btn("Retry",Rect2(69,524,282,62),func(): start_level(last_level),"red","reset",29,card)
	retry.name="RetryHearts"
	_btn("Levels",Rect2(69,605,282,53),show_levels,"cream","grid",25,card)
	if not config.reduced:
		shade.modulate.a=0.
		card.modulate.a=0.
		card.scale=Vector2(.92,.92)
		var tween:=layer.create_tween()
		if on_hit: tween.tween_interval(.16)
		tween.set_parallel(true)
		tween.tween_property(shade,"modulate:a",1.,.25)
		tween.tween_property(card,"modulate:a",1.,.18)
		tween.tween_property(card,"scale",Vector2.ONE,.30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _hint_id() -> String:
	return "%d/%d/%s/%d/%d" % [last_level,int(run.pos),str(run.mask),int(run.get("turn",0)),int(run.hearts)]

func _refresh_hint_count() -> void:
	var chip:=stage.get_node_or_null("HintCount")
	if is_instance_valid(chip):
		chip.hide()
		chip.queue_free()
	if wallet.hints()>0:
		var label:=_label(str(wallet.hints()),Rect2(258,833,39,34),18,Color("#855518"),1000)
		label.mouse_filter=Control.MOUSE_FILTER_IGNORE
		label.name="HintCount"

func give_hint() -> void:
	if screen!="game" or busy or is_instance_valid(layer) or is_instance_valid(chapter_cover) or hint_active: return
	var requested_key:=_hint_id()
	if requested_key==hint_key:
		_show_hint_cue(hint_direction)
		return
	if wallet.hints()==0 and wallet.balance()<HINT_PRICE:
		_note("%d more coins needed for a hint." % (HINT_PRICE-wallet.balance()))
		return
	if hint_worker and hint_worker.is_started(): return
	hint_active=true
	var rev:=scene_revision
	_note("Looking for a route…")
	var direction := await _hint_from(int(run.pos),run.mask,levels[last_level].cells.size(),rev)
	if rev!=scene_revision: return
	hint_active=false
	if direction==-3 or busy or screen!="game" or is_instance_valid(layer) or _hint_id()!=requested_key: return
	if direction<0:
		_note("No hint found yet. Try a different route." if direction==-2 else "No route from here. Restart from Pause.")
		return
	if wallet.hints()>0:
		_apply_hint(false,direction,requested_key)
		return
	_sheet()
	_label("Buy and use 1 hint?",Rect2(20,630,380,74),31,NAVY,1000,layer)
	_label("500 coins  •  %s left" % _price(wallet.balance()-HINT_PRICE),Rect2(20,724,380,53),23,NAVY,900,layer)
	_polished_button("Cancel",Rect2(20,835,146,63),_close_sheet,"cream","",24,layer)
	_polished_button("Buy & use",Rect2(176,835,222,63),_apply_hint.bind(true,direction,requested_key),"red","",23,layer)

func _apply_hint(buy: bool,direction: int,requested_key: String) -> void:
	if requested_key!=_hint_id() or screen!="game" or busy or direction<0: return
	var outcome:=wallet.buy_and_consume_hint() if buy else wallet.consume_hint()
	if outcome!=OK:
		_close_sheet()
		_note("Couldn’t save the hint. Nothing was charged.")
		return
	_close_sheet()
	hint_key=requested_key
	hint_direction=direction
	_refresh_hint_count()
	_show_hint_cue(direction)

func _show_hint_cue(direction: int) -> void:
	var text_dir: Array[String]=["up","right","down","left"]
	_note("Try swiping "+text_dir[direction]+".")
	if not config.reduced:
		var ids: Array=transitions[int(run.pos)][direction] if mechanics.is_empty() else Mechanics.step(mechanics,run,direction).path
		if ids.is_empty(): return
		var mesh: MeshInstance3D=board_view.meshes[int(ids[-1])]
		var blink:=stage.create_tween()
		blink.tween_property(mesh,"scale",Vector3(.90,1.33,.90),0.14)
		blink.tween_property(mesh,"scale",Vector3.ONE,0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

# A designer route is not itself a hint. Each candidate continuation is
# replayed from the player's actual tile, paint, gate triggers and trap phase.
# Offer it only when it safely paints every tile from that live state.
static func _verified_mechanic_hint(rules: Dictionary,state: Dictionary,route: Array) -> int:
	for offset in range(route.size()-1,-1,-1):
		var current:=state
		for i in range(offset,route.size()):
			current=Mechanics.step(rules,current,int(route[i]))
			if not current.moved or current.hit: break
			if current.mask==rules.goal: return int(route[offset])
	return -1

func _hint_from(start: int,mask: Vector4i,count: int,revision := -1) -> int:
	hint_worker=Thread.new()
	var routes:=edge_masks
	var rules:=mechanics
	var state:=run.duplicate(true)
	var reference: Array=levels[int(run.level)].get("solution",[])
	var task:=func():
		if rules.is_empty(): return Puzzle.solve(routes,start,mask,count)
		var verified:=_verified_mechanic_hint(rules,state,reference)
		return verified if verified>=0 else Mechanics.hint(rules,state)
	var started:=hint_worker.start(task)
	if started!=OK: return -2
	while hint_worker.is_alive():
		await get_tree().process_frame
	var answer:=int(hint_worker.wait_to_finish())
	hint_worker=null
	return answer if revision<0 or revision==scene_revision else -3

func _note(message: String) -> void:
	if is_instance_valid(status): status.text=message

func pause_game() -> void:
	if busy or screen!="game" or is_instance_valid(layer) or is_instance_valid(chapter_cover): return
	finger=-1
	layer=Control.new()
	_fill(0,0,420,960,layer);stage.add_child(layer)
	var tint:=ColorRect.new()
	tint.color=Color(0.095,0.103,0.17,0.57)
	tint.mouse_filter=Control.MOUSE_FILTER_STOP
	_fill(0,0,420,960,tint);layer.add_child(tint)
	_desktop_shade(tint)
	_panel(Rect2(49,303,322,363),CREAM,32,layer)
	_label("Paused",Rect2(66,348,288,65),49,NAVY,1000,layer)
	_btn("Resume",Rect2(74,421,272,55),resume_game,"red","play",29,layer)
	_btn("Restart",Rect2(74,488,272,55),func(): start_level(last_level),"cream","reset",28,layer)
	_btn("Levels",Rect2(74,545,272,49),show_levels,"cream","grid",25,layer)
	_btn("Store",Rect2(74,606,272,49),func():
		_store_run()
		store_return="game"
		show_store(),"cream","bag",25,layer)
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
	var result: Error=wallet.complete_run(str(run.id),last_level,moves,levels.size())
	if result!=OK:
		_note("Couldn’t save this win. Tap Retry.")
		if not stage.has_node("RetryWin"):
			var retry:=_btn("Retry",Rect2(123,711,174,55),func():
				if is_instance_valid(stage.get_node_or_null("RetryWin")): stage.get_node("RetryWin").hide()
				win(origin_tile),"gold","reset",25)
			retry.name="RetryWin"
		else: stage.get_node("RetryWin").show()
		return
	if int(config.get("frontier_run",{}).get("level",-1))==last_level: config["frontier_run"]={}
	level_list_scroll=-1
	if last_level+1==levels.size():
		if not config.reduced:
			screen="finishing_campaign"
			var version_before:=scene_revision
			await get_tree().create_timer(.17).timeout
			if version_before!=scene_revision: return
			if background_canonical_audio=="classic": _click("ripple")
			await board_view.ripple_from(origin_tile,int(run.pos))
			if version_before!=scene_revision: return
			board_view.character_victory()
			await get_tree().create_timer(.28).timeout
			if version_before!=scene_revision: return
		_open_campaign_finale(int(config.last_payout.get("coins",20)),int(config.best[id]))
		return
	if config.reduced: board_view.character_victory()
	_art_win(moves,int(config.best[id]))
	var version:=scene_revision
	if config.reduced:
		_background_victory()
		return
	celebrating=true
	captured_reveal=false
	await get_tree().create_timer(.30).timeout
	if version!=scene_revision or not celebrating: return
	if background_canonical_audio=="classic": _click("ripple")
	await board_view.ripple_from(origin_tile,int(run.pos))
	if version!=scene_revision or not celebrating: return
	board_view.character_victory()
	_reveal_victory()

func _open_campaign_finale(coins: int,best: int) -> void:
	_new_scene("win")
	stage.modulate.a=1.
	var finale:=CampaignFinale.new()
	finale.reward=coins
	finale.balance=wallet.balance()
	finale.best=best
	finale.reduced=config.reduced
	_fill(0,0,420,960,finale)
	finale_view=finale
	finale.home_requested.connect(show_home)
	finale.levels_requested.connect(show_levels)
	finale.reward_revealed.connect(func():
		_background_victory()
		if config.vibration and OS.has_feature("mobile"): Input.vibrate_handheld(25))
	stage.add_child(finale)
	background_view=_mount_background(stage,wallet.active_background(),"win")
	if config.reduced: _background_victory()

func _reveal_victory() -> void:
	_background_victory()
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
	if background_canonical_audio=="classic": _click("sparkle")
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
	if _chapter_for(last_level)!=_chapter_for(next_index) and not _completed(next_index) and not config.get("chapter_seen",{}).has(str(_chapter_for(next_index))):
		start_level(next_index)
		return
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
	if is_instance_valid(chapter_cover):
		advance_busy=false
		return
	await board_view.assemble(int(run.pos),func(): _click("settle"))
	advance_busy=false

func _input(e: InputEvent) -> void:
	if is_instance_valid(exit_layer):
		if e.is_action_pressed("ui_cancel"):
			_dismiss_exit_confirmation()
			get_viewport().set_input_as_handled()
		return
	if desktop and e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_F11:
		DesktopLayout.toggle_fullscreen(get_window())
		get_viewport().set_input_as_handled()
		return
	if intro_active or is_instance_valid(finale_view): return
	if is_instance_valid(chapter_cover):
		var tapped: bool = (e is InputEventScreenTouch and e.pressed) or (e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT)
		var key: bool = e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER,KEY_ESCAPE]
		get_viewport().set_input_as_handled()
		if tapped or key: chapter_cover.finish()
		return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_ESCAPE:
		if screen=="store":
			_leave_store()
			get_viewport().set_input_as_handled()
			return
		if screen in ["settings","levels"]:
			show_home()
			get_viewport().set_input_as_handled()
			return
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
			if is_instance_valid(layer):
				if layer!=heart_fail: resume_game()
			else: pause_game()
			get_viewport().set_input_as_handled()
			return
		if is_instance_valid(layer): return
		var map: Dictionary={KEY_UP:0,KEY_W:0,KEY_RIGHT:1,KEY_D:1,KEY_DOWN:2,KEY_S:2,KEY_LEFT:3,KEY_A:3}
		if map.has(e.keycode): move(map[e.keycode]);get_viewport().set_input_as_handled()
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
	var routes_checked:=0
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
		if not lvl.has("solution"): continue
		routes_checked+=1
		if _has_mechanics(lvl):
			var rules:=Mechanics.prepare(lvl)
			var state:={"pos":int(lvl.start),"mask":Puzzle.initial(int(lvl.start)),"turn":0,"hearts":MAX_HEARTS}
			for d in lvl.solution:
				state=Mechanics.step(rules,state,int(d))
				if not state.moved or state.hit:
					push_error("Invalid challenge swipe on level %d" % (n+1));errors+=1
					break
			if state.mask!=rules.goal:
				push_error("Incomplete challenge route on level %d" % (n+1));errors+=1
			print("Level %02d: challenge route %d swipes" % [n+1,lvl.solution.size()])
			continue
		var pos:=int(lvl.start)
		var mask:=Puzzle.initial(pos)
		for d in lvl.solution:
			var path:Array=t[pos][int(d)]
			if path.is_empty(): errors+=1;break
			for a in path: mask=Puzzle.paint(mask,int(a))
			pos=int(path[-1])
		if mask!=Puzzle.full(lvl.cells.size()):
			push_error("Incomplete route for level "+str(n+1));errors+=1
		print("Level %02d: %2d tiles, reference route %2d swipes" % [n+1,lvl.cells.size(),lvl.solution.size()])
	var old_settings:=config.duplicate(true)
	_restore_campaign({"layout_rev":2,"best":{"0":5,"1":5,"2":5},"run":{"level":2,"pos":4}})
	if not config.run.is_empty() or config.best.has("1") or int(config.best.get("0",-1))!=5 or _played()!=3:
		push_error("Saved campaign migration lost unlocks or reused stale board data");errors+=1
	config=old_settings
	print("BOARD CHECK: ",levels.size()," layouts, ",routes_checked," reference routes; errors ",errors)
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
	await _qa_click(Vector2(371,53))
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
	var current: Vector4i=run.mask
	await undo_move()
	await move(int(sol[4]))
	if run.mask!=current: push_error("Undo replay mismatch")
	for i in range(5,sol.size()): await move(int(sol[i]))
	if screen!="win": push_error("Expected victory screen")
	await get_tree().create_timer(2.22).timeout
	if not captured_reveal: push_error("Victory timeline did not finish")
	await _shot("06-Victory")
	print("QA RUN: ",sol.size()," swipes; victory best=",config.best.get("6",-1))
	await _qa_click(Vector2(210,850))
	while advance_busy: await get_tree().process_frame
	if screen!="game" or last_level!=7 or run.mask!=Puzzle.initial(int(run.pos)): push_error("Next Level control did not load the next board")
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

func _wallet_badge(rect: Rect2) -> Label:
	_panel(rect,Color("#fff0dd"),24,stage)
	_art(_icon("coin",Color("#a66116")),Rect2(rect.position+Vector2(9,8),Vector2(35,35)))
	var amount:=_price(wallet.balance())
	var px:=27
	var face:=_font(1000)
	while px>11 and face.get_string_size(amount,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>rect.size.x-49.: px-=1
	return _label(amount,Rect2(rect.position+Vector2(41.,0.),Vector2(rect.size.x-43.,rect.size.y)),px,NAVY,1000)

func _art_home() -> void:
	_new_scene("home")
	var motion:=HomeMotion.new()
	motion.name="HomeMotion"
	motion.size=Vector2(420,960)
	motion.paint=_paint_ink()
	motion.character_id=wallet.active_character()
	motion.rainbow=wallet.active_paint()=="rainbow"
	motion.reduced_motion=config.reduced
	stage.add_child(motion)
	background_view=_mount_background(stage,wallet.active_background(),"home")
	_wallet_badge(Rect2(18,28,117,53))
	_icon_button("gear","Settings",Rect2(347,27,56,55),func(): back_screen="home";show_settings())
	var play_text:="Levels" if _all_cleared() else ("Play" if config.completed.is_empty() and config.run.is_empty() else "Continue")
	_polished_button(play_text,Rect2(24,677,372,98),_continue,"red","play",46)
	_polished_button("Levels",Rect2(19,807,185,74),show_levels,"cream","grid",27)
	_polished_button("Store",Rect2(216,807,185,74),func(): store_return="home";show_store(),"cream","bag",27)

func _polished_button(caption: String,rect: Rect2,action: Callable,tone: String,icon: String,px: int,parent: Control=null) -> Button:
	var btn:=_btn(caption,rect,action,tone,"",px,parent)
	if not icon.is_empty():
		btn.accessibility_name=caption
		btn.text=""
		var iw:=minf(rect.size.y*.44,px*.80)
		var face:=_font()
		var label_width:=ceilf(face.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x)+2.
		var combined:=iw+9.+label_width
		var start:=(rect.size.x-combined)*.5
		var fg:=Color("#fff8e8") if tone=="red" else NAVY
		var glyph:=_art(_icon(icon,fg),Rect2(start,(rect.size.y-iw)*.5-3.,iw,iw),btn)
		glyph.mouse_filter=Control.MOUSE_FILTER_IGNORE
		_label(caption,Rect2(start+iw+9.,-2.,label_width,rect.size.y),px,fg,900,btn)
	var tones: Dictionary={
		"red":["#ff6d94","#ff174f","#e6003c","#ab002b","#ff8ea8"],
		"gold":["#fff2ad","#ffd426","#f9b903","#cc7802","#fff0a1"],
		"cream":["#ffffff","#fff5e8","#fae3ca","#e0ba95","#fffdf6"]
	}
	var chosen: Array=tones.get(tone,tones.cream)
	for state in ["normal","hover","pressed"]:
		var key: String="button:"+tone+":"+str(rect.size)+":"+state
		var tex: Texture2D=generated_icons.get(key)
		if not tex:
			var w:=int(rect.size.x)*2
			var h:=int(rect.size.y)*2
			var body:="<svg xmlns='http://www.w3.org/2000/svg' width='%d' height='%d' viewBox='0 0 200 80' preserveAspectRatio='none'><defs><linearGradient id='s' x2='.20' y2='1'><stop stop-color='%s'/><stop offset='.32' stop-color='%s'/><stop offset='.77' stop-color='%s'/><stop offset='1' stop-color='%s'/></linearGradient><radialGradient id='g' cx='.22' cy='0' r='.78'><stop stop-color='#ffffff' stop-opacity='.25'/><stop offset='1' stop-color='#ffffff' stop-opacity='0'/></radialGradient></defs><rect x='4' y='8' width='192' height='68' rx='29' fill='#80552b' opacity='.15'/><rect x='2' y='2' width='196' height='68' rx='29' fill='url(#s)' stroke='%s' stroke-width='1.8'/><rect x='6' y='5' width='188' height='61' rx='28' fill='url(#g)'/></svg>" % [w,h,chosen[0],chosen[1],chosen[2],chosen[3],chosen[4]]
			var raster:=Image.new()
			raster.load_svg_from_string(body)
			tex=ImageTexture.create_from_image(raster)
			generated_icons[key]=tex
		var skin:=StyleBoxTexture.new()
		skin.texture=tex
		skin.modulate_color=Color(.91,.91,.91) if state=="pressed" else Color.WHITE
		btn.add_theme_stylebox_override(state,skin)
	return btn

func _art_levels() -> void:
	_new_scene("levels")
	_icon_button("back","Back to Home",Rect2(18,55,57,57),show_home)
	_label("Levels",Rect2(98,46,226,70),59,NAVY,1000)
	var scroll:=ScrollContainer.new()
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_fill(10,137,400,790,scroll)
	stage.add_child(scroll)
	var body:=Control.new()
	body.custom_minimum_size=Vector2(400,182.*chapters.size())
	body.mouse_filter=Control.MOUSE_FILTER_PASS
	scroll.add_child(body)
	var unlocked:=_played()
	for chapter in range(chapters.size()):
		var y:=chapter*182.
		_label("CHAPTER %02d" % (chapter+1),Rect2(20,y+13,360,30),20,Color("#97511e"),1000,body)
		var item: Dictionary=chapters[chapter]
		_label(str(item.name),Rect2(9,y+43,382,39),33 if str(item.name).length()<22 else 28,NAVY,1000,body)
		var first:=int(item.from)-1
		var count:=int(item.to)-first
		var origin:=(400.-count*61.)*.5
		for col in range(count):
			var idx:=first+col
			var done:=_completed(idx)
			var locked:=idx>unlocked and not done
			var tone:="red" if done else ("off" if locked else "selected")
			var button:=_btn("%02d" % (idx+1),Rect2(origin+col*61.,y+100,58,68),func():
				level_list_scroll=scroll.scroll_vertical
				start_level(idx,true),tone,"",23 if idx>=99 else 28,body)
			button.disabled=locked
			button.accessibility_name="Level %d%s" % [idx+1," complete" if done else (" locked" if locked else "")]
			if done or locked:
				_art(_icon("check" if done else "lock",Color("#fff6e5") if done else Color("#7a655c")),Rect2(origin+col*61.+21,y+150,15,13),body)
	if level_list_scroll<0: level_list_scroll=maxi(0,_chapter_for(unlocked)*182-48)
	scroll.set_deferred("scroll_vertical",level_list_scroll)

func show_store(glow_id := "") -> void:
	_new_scene("store")
	_icon_button("back","Back",Rect2(17,27,55,55),_leave_store)
	_label("Store",Rect2(127,25,163,58),48,NAVY,1000)
	shop_balance=_wallet_badge(Rect2(285,27,118,53))
	var tab: String=config.get("store_tab","paints")
	_panel(Rect2(16,100,388,57),Color("#fff1df"),28,stage)
	for segment in [["Paint","paints",19,81,23],["Characters","characters",100,143,22],["Backgrounds","backgrounds",243,157,21]]:
		var bounds:=Rect2(segment[2],103,segment[3],51)
		if tab==segment[1]:
			_polished_button(segment[0],bounds,_store_tab.bind(segment[1]),"red","",segment[4])
		else:
			_art_button(bounds,segment[0],_store_tab.bind(segment[1]))
			_label(segment[0],bounds,segment[4],NAVY,900)
	if tab=="backgrounds":
		var shop:=BackgroundShop.new()
		shop.game=self
		_fill(0,0,420,960,shop)
		stage.add_child(shop)
		background_store=shop
		shop.draw_grid(glow_id)
		return
	if tab=="characters":
		var source: Script=load("res://character_shop.gd") if ResourceLoader.exists("res://character_shop.gd") else null
		if source:
			var shop=source.new()
			shop.wallet=wallet
			shop.paint=_paint_ink()
			shop.reduced=config.reduced
			_fill(0,0,420,960,shop)
			character_shop=shop
			shop.purchase_requested.connect(_character_transaction.bind(shop))
			stage.add_child(shop)
		return
	var scroll:=ScrollContainer.new()
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_fill(10,165,400,776,scroll)
	stage.add_child(scroll)
	var body:=Control.new()
	body.custom_minimum_size=Vector2(400,851)
	body.mouse_filter=Control.MOUSE_FILTER_PASS
	scroll.add_child(body)
	_panel(Rect2(8,6,384,101),Color("#fff0dc"),27,body)
	_art(_icon("hint",Color("#df910b")),Rect2(25,20,65,65),body)
	_label("1 Hint",Rect2(100,21,154,47),34,NAVY,1000,body)
	_label("%d available" % wallet.hints(),Rect2(115,62,135,27),15,Color("#84532f"),800,body)
	_polished_button("500",Rect2(263,28,111,57),_store_hint_sheet,"gold","coin",26,body)
	_label("Paint Colors",Rect2(20,119,360,56),36,NAVY,1000,body)
	var j:=0
	for id in PAINT:
		var row:=floori(float(j)/2.)
		var col:=j%2
		var rect:=Rect2(8.+col*193.,182.+row*173.,184.,161.) if j<6 else Rect2(8.,703.,384.,123.)
		_panel(rect,Color("#fff0dd"),25,body)
		var swatch_rect:=Rect2(rect.position+Vector2(45,10),Vector2(92,68)) if j<6 else Rect2(rect.position+Vector2(13,18),Vector2(113,83))
		_art(_swatch(id),swatch_rect,body)
		_art_button(swatch_rect,"Preview "+str(PAINT[id][0]),_paint_sheet.bind(id),false,body)
		var title_box:=Rect2(rect.position+Vector2(0,78),Vector2(184,30)) if j<6 else Rect2(rect.position+Vector2(124,17),Vector2(240,39))
		_label(PAINT[id][0],title_box,25,NAVY,1000,body)
		var where:=Rect2(rect.position+Vector2(15,108),Vector2(154,49)) if j<6 else Rect2(rect.position+Vector2(150,61),Vector2(213,51))
		var equipped: bool=wallet.active_paint()==id
		var owned:=wallet.owns_paint(id)
		var caption: String="Equipped" if equipped else ("Equip" if owned else _price(int(PAINT[id][2])))
		var tone:="red" if equipped else ("cream" if owned else "gold")
		var glyph:="check" if equipped else ("" if owned else "coin")
		_polished_button(caption,where,_paint_sheet.bind(id),tone,glyph,22,body)
		j+=1

func _store_tab(tab: String) -> void:
	if tab==config.get("store_tab","paints"): return
	config["store_tab"]=tab
	save_game()
	show_store()

func _leave_store() -> void:
	if is_instance_valid(background_store) and background_store.close_preview(): return
	if is_instance_valid(character_shop) and character_shop.close_preview(): return
	if is_instance_valid(layer):
		_close_sheet()
		return
	if store_return=="game" and not run.is_empty():
		store_return="home"
		_show_game()
		return
	show_home()

func _character_transaction(id: String,shop: Control) -> void:
	if character_shop!=shop or not is_instance_valid(shop): return
	var before: int=wallet.balance()
	var outcome: Error=wallet.equip_character(id) if wallet.owns_character(id) else wallet.buy_character(id)
	shop.call("resolve_purchase",outcome)
	if outcome!=OK: return
	if is_instance_valid(shop_balance):
		if not config.reduced and before!=wallet.balance():
			var tween:=stage.create_tween()
			var balance_label:=shop_balance
			tween.tween_method(func(amount: float):
				if is_instance_valid(balance_label): balance_label.text=_price(roundi(amount)),
				float(before),float(wallet.balance()),.33)
		else:
			shop_balance.text=_price(wallet.balance())
	_click("gold")
	if config.vibration and OS.has_feature("mobile"): Input.vibrate_handheld(14)

func _price(amt: int) -> String:
	var value:=str(maxi(0,amt))
	var grouped:=""
	for i in range(value.length()):
		if i>0 and (value.length()-i)%3==0: grouped+=","
		grouped+=value[i]
	return grouped

func _swatch(id: String) -> Texture2D:
	var key:="swatch:"+id
	if generated_icons.has(key): return generated_icons[key]
	var paint:=Color(PAINT[id][1])
	var stops:=""
	if id=="rainbow":
		stops="<stop stop-color='#fa365e'/><stop offset='.21' stop-color='#ffaa29'/><stop offset='.40' stop-color='#f8df42'/><stop offset='.55' stop-color='#22cb80'/><stop offset='.77' stop-color='#258ef8'/><stop offset='1' stop-color='#862deb'/>"
	else:
		stops="<stop stop-color='#%s'/><stop offset='.50' stop-color='#%s'/><stop offset='1' stop-color='#%s'/>" % [paint.lightened(.34).to_html(false),paint.to_html(false),paint.darkened(.28).to_html(false)]
	var svg:="<svg xmlns='http://www.w3.org/2000/svg' width='220' height='158' viewBox='0 0 110 79'><defs><linearGradient id='oil' x2='1' y2='1'>%s</linearGradient><pattern id='stripe' width='21' height='21' patternUnits='userSpaceOnUse' patternTransform='rotate(42)'><rect width='10' height='21' fill='#fff' opacity='.18'/></pattern></defs><g transform='rotate(-8 54 38)'><rect x='7' y='9' width='92' height='63' rx='19' fill='#673d2b' opacity='.27'/><rect x='7' y='4' width='92' height='62' rx='19' fill='url(#oil)'/><rect x='7' y='4' width='92' height='62' rx='19' fill='url(#stripe)'/><path d='M16 24Q18 10 34 10h5' fill='none' stroke='#fff' stroke-opacity='.81' stroke-linecap='round' stroke-width='3'/></g><circle cx='101' cy='13' r='7' fill='url(#oil)'/><circle cx='106' cy='25' r='3' fill='url(#oil)'/></svg>" % stops
	var im:=Image.new()
	im.load_svg_from_string(svg)
	var tx:=ImageTexture.create_from_image(im)
	generated_icons[key]=tx
	return tx

func _close_sheet() -> void:
	if not is_instance_valid(layer): return
	layer.hide()
	layer.queue_free()
	layer=null
	finger=-1

func _sheet() -> void:
	_close_sheet()
	layer=Control.new()
	layer.mouse_filter=Control.MOUSE_FILTER_STOP
	_fill(0,0,420,960,layer)
	stage.add_child(layer)
	var tint:=ColorRect.new()
	tint.color=Color("#1c254661")
	_fill(0,0,420,960,tint)
	layer.add_child(tint)
	_panel(Rect2(0,594,420,366),Color("#fff1e0"),29,layer)

func _paint_sheet(id: String) -> void:
	_sheet()
	var row:Array=PAINT[id]
	var owned:=wallet.owns_paint(id)
	var cost:=int(row[2])
	var short:=maxi(0,cost-wallet.balance())
	_label(str(row[0]),Rect2(16,610,388,50),42,NAVY,1000,layer)
	for i in range(3):
		_art(_swatch(id),Rect2(64+i*101,676,91,68),layer)
	var copy:="Equipped paint" if wallet.active_paint()==id else "Already in your collection" if owned else "%s coins  •  %s left after purchase" % [_price(cost),_price(wallet.balance()-cost)]
	if not owned and short>0: copy="%s more coins needed  •  %d wins" % [_price(short),ceili(short/20.)]
	_label(copy,Rect2(12,757,396,62),20,NAVY,900,layer)
	_polished_button("Cancel",Rect2(20,835,146,63),_close_sheet,"cream","",24,layer)
	var action:="Back to play" if short>0 and not owned else ("Equip" if owned else "Buy & equip")
	_polished_button(action,Rect2(176,835,222,63),func():
		if not owned and short>0:
			show_home()
			return
		var result: Error=wallet.equip_paint(id) if owned else wallet.buy_paint(id)
		if result==OK:
			_click("gold")
			show_store()
		else:
			_label("Couldn’t save. Tap again to retry.",Rect2(12,909,396,31),16,Color("#91371f"),850,layer),
		"red","",23,layer)

func _store_hint_sheet() -> void:
	_sheet()
	var short:=maxi(0,HINT_PRICE-wallet.balance())
	_label("1 Hint",Rect2(16,621,388,62),45,NAVY,1000,layer)
	_label("500 coins  •  %d available" % wallet.hints(),Rect2(16,684,388,53),24,NAVY,900,layer)
	var copy:="%d coins left after purchase" % (wallet.balance()-HINT_PRICE) if short==0 else "%d more coins needed" % short
	_label(copy,Rect2(16,755,388,54),20,NAVY,900,layer)
	_polished_button("Cancel",Rect2(20,835,146,63),_close_sheet,"cream","",24,layer)
	_polished_button("Buy hint" if short==0 else "Back to play",Rect2(176,835,222,63),func():
		if short>0: show_home()
		elif wallet.buy_hint()==OK:
			_click("gold")
			show_store()
		else: _label("Couldn’t save. Tap again to retry.",Rect2(12,909,396,31),16,Color("#91371f"),850,layer),
		"red","",23,layer)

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
	background_view=_mount_background(stage,wallet.active_background(),"win")
	if is_instance_valid(background_view): stage.move_child(background_view,1)
	victory_stats=Control.new()
	victory_stats.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_fill(0,0,420,960,victory_stats)
	stage.add_child(victory_stats)
	_art(_source_region(VICTORY_ART,Rect2(185,1500,183,70)),Rect2(93.6,760,92.6,35.5),victory_stats)
	_art(_source_region(VICTORY_ART,Rect2(401,1490,251,88)),Rect2(203,755,127,44.6),victory_stats)
	_label(str(moves),Rect2(30,755,60,40),26,NAVY,1000,victory_stats).horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	_label(str(best),Rect2(334,755,66,40),26,NAVY,1000,victory_stats).horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	var campaign_final:=last_level+1>=levels.size()
	if campaign_final or last_level==99:
		var fit:=.89 if campaign_final else .94
		board_view.scale=Vector2.ONE*fit
		board_view.position=Vector2(210.-board_view.size.x*fit*.5,184. if campaign_final else 174.)
		_panel(Rect2(172,792,76,25),Color("#ffe6a5"),11,victory_stats)
		_art(_icon("coin",Color("#ad601b")),Rect2(181,795,19,19),victory_stats)
		_label("+20",Rect2(197,792,46,25),16,Color("#8a4919"),1000,victory_stats)
	else:
		_panel(Rect2(166,690,88,31),Color("#ffe6a5"),14,victory_stats)
		_art(_icon("coin",Color("#ad601b")),Rect2(176,694,22,22),victory_stats)
		_label("+20",Rect2(195,690,51,31),19,Color("#8a4919"),1000,victory_stats)
	if last_level+1<levels.size():
		next_button=_art_button(Rect2(34,812,352,85),"Next Level",_next)
	else:
		victory_style.set_shader_parameter("hide_next",true)
		_label("500 LEVELS COMPLETE!",Rect2(33,728,354,30),25,Color("#8a4919"),1000,victory_stats)
		next_button=_polished_button("Levels",Rect2(21,819,184,72),_next,"red","grid",29,victory_stats)
		_polished_button("Home",Rect2(215,819,184,72),show_home,"cream","",27,victory_stats)
		var cast=preload("res://avatar_strip.gd").new()
		cast.ids.assign(["pearl","kai","nova","pip","bolt","moss"])
		cast.reduced=config.reduced
		_fill(13,175,394,65,cast)
		victory_stats.add_child(cast)
	if last_level==99:
		_label("100-LEVEL MILESTONE",Rect2(33,726,354,32),23,Color("#8a4919"),1000,victory_stats)
	if last_level+1<levels.size():
		_art_button(Rect2(135,900,150,49),"Replay",func():
			if not advance_busy:
				_skip_victory()
				start_level(last_level))
	_protect_board_scenery()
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
			_sync_setting(style,keys,key)
			if key=="sound": _sync_music())
		button.toggle_mode=true
		button.add_theme_stylebox_override("pressed",StyleBoxEmpty.new())
		button.add_theme_stylebox_override("hover_pressed",StyleBoxEmpty.new())
		button.set_pressed_no_signal(config[key])
		button.tooltip_text=caption+(" on" if config[key] else " off")
		button.toggled.connect(func(on: bool): button.tooltip_text=caption+(" on" if on else " off"))

	_music_setting_row()
	_ambience_setting_row()

func _ambience_setting_row() -> void:
	_panel(Rect2(16,881,388,60),Color("#fff0df"),27,stage)
	_art(_icon("sound",NAVY),Rect2(41,896,34,34))
	_label("Ambience",Rect2(94,883,190,53),23,NAVY,1000).horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	var on:=_source_region(SETTINGS_ART,Rect2(581,795,193,123))
	var off:=_source_region(SETTINGS_ART,Rect2(581,1188,193,123))
	var switch:=_art(on if config.get("ambience",true) else off,Rect2(303,885,85,54))
	var mask:=ShaderMaterial.new()
	mask.shader=preload("res://assets/music-switch.gdshader")
	switch.material=mask
	_music_switch_mask(mask,on.region if config.get("ambience",true) else off.region)
	var button:=_art_button(Rect2(17,881,386,60),"Ambience",func():
		config["ambience"]=not config.get("ambience",true)
		switch.texture=on if config.ambience else off
		_music_switch_mask(mask,on.region if config.ambience else off.region)
		_sync_music()
		save_game())
	button.tooltip_text="Turn themed environmental sounds on or off."
	button.toggle_mode=true
	button.set_pressed_no_signal(config.get("ambience",true))
	button.add_theme_stylebox_override("pressed",StyleBoxEmpty.new())
	button.add_theme_stylebox_override("hover_pressed",StyleBoxEmpty.new())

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
	if screen!="game" or last_level!=7 or int(run.moves)!=0 or run.mask!=Puzzle.initial(int(run.pos)):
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
	if screen!="game" or last_level!=0 or int(run.moves)!=0 or run.mask!=Puzzle.initial(int(run.pos)):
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
	if int(run.pos)!=a or run.mask!=Puzzle.initial(a): push_error("Undo did not restore Level 02 opening")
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
	await _shot("12-Level-24-Complete")
	await _qa_click(Vector2(210,851))
	if screen!="game" or last_level!=24: push_error("Level 24 did not advance to the new chapter")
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

# Recording is driven by the same handlers as touch and keyboard. Its save is memory-only.
func _motion_capture() -> void:
	_sync_music()
	var parts:=motion_qa.split(",",true,1)
	var mode:String=parts[0]
	var output:String=parts[1] if parts.size()==2 else ""
	if not output.is_empty(): DirAccess.make_dir_recursive_absolute(output)
	if mode=="home":
		config.coins=780
		HomeMotion.shine_wait=2.25
		config.completed={"0":true}
		show_home()
		await get_tree().create_timer(.51).timeout
		await _motion_shot(output,"01-home-first-landing")
		await get_tree().create_timer(.94).timeout
		await _motion_shot(output,"02-home-three-tiles")
		await get_tree().create_timer(1.33).timeout
		await _motion_shot(output,"03-home-return-jump")
		await get_tree().create_timer(.57).timeout
		show_store()
		await get_tree().create_timer(.46).timeout
		await _motion_shot(output,"04-store")
		_paint_sheet("ocean")
		await get_tree().create_timer(.62).timeout
		if wallet.buy_paint("ocean")!=OK: _motion_fail("Ocean transaction failed")
		show_home()
		await get_tree().create_timer(1.49).timeout
		await _motion_shot(output,"05-home-ocean")
		await get_tree().create_timer(2.55).timeout
	elif mode=="roll":
		config["chapter_seen"]={"0":true}
		wallet.data.paint_owned={"raspberry":true,"ocean":true}
		wallet.equip_paint("ocean")
		start_level(1)
		await get_tree().create_timer(.53).timeout
		await move(1)
		await get_tree().create_timer(.32).timeout
		await undo_move()
		await get_tree().create_timer(.62).timeout
		var directions: Array=levels[1].solution
		var seen: Dictionary={}
		for d in directions:
			seen[int(d)]=true
			await move(int(d))
			if screen=="game": await get_tree().create_timer(.30).timeout
			if int(run.moves)==2: await _motion_shot(output,"06-visible-roll")
		if seen.size()!=4 or screen!="win": _motion_fail("Four-direction playback failed")
		await get_tree().create_timer(2.04).timeout
		await _motion_shot(output,"07-completed-roll")
		await get_tree().create_timer(.35).timeout
	elif mode=="characters":
		await _capture_characters(output)
	elif mode=="expansion":
		await _capture_expansion(output)
	elif mode=="finale":
		config.paint_owned={"raspberry":true,"ocean":true}
		wallet.equip_paint("ocean")
		config.ownedCharacterIds=["pearl","kai","nova","pip","bolt","moss"]
		wallet.equip_character("nova")
		await _motion_prime(499)
		await get_tree().create_timer(.44).timeout
		await move(int(levels[499].solution[-1]))
		var frames_left:=420
		while not is_instance_valid(finale_view) and frames_left>0:
			frames_left-=1
			await get_tree().process_frame
		if screen!="win" or not _completed(499) or not is_instance_valid(finale_view) or wallet.balance()!=999999:
			_motion_fail("Level 500 finale or exact 999,999 coin reward failed")
			return
		await get_tree().create_timer(.97).timeout
		await _motion_shot(output,"03-Prize-Animation")
		await get_tree().create_timer(1.38).timeout
		await _motion_shot(output,"04-Campaign-Congratulations")
		await get_tree().create_timer(.80).timeout
	elif mode=="largest":
		config["chapter_seen"]={str(_chapter_for(352)):true}
		start_level(352)
		await get_tree().create_timer(.60).timeout
		await _motion_shot(output,"12-Level-353-small-phone")
	elif mode=="chapter":
		start_level(0)
		await get_tree().create_timer(1.22).timeout
		await _motion_shot(output,"08-chapter-01-intro")
		await _wait_chapter()
		await get_tree().create_timer(.46).timeout
		await _capture_boundary(5,output,"09-chapter-02")
		await _capture_boundary(23,output,"10-chapter-05")
		await _capture_boundary(95,output,"11-chapter-17")
		await _motion_prime(99)
		await get_tree().create_timer(.19).timeout
		await move(int(levels[99].solution[-1]))
		await get_tree().create_timer(2.18).timeout
		await _motion_shot(output,"12-level-100-finale")
		if screen!="win" or last_level!=99 or not _completed(99): _motion_fail("Level 100 finale not reached")
		await get_tree().create_timer(.42).timeout
		_next()
		if screen!="levels": _motion_fail("Level 100 did not return to level selection")
		await get_tree().create_timer(.45).timeout
	else:
		await _motion_regression()
	if qa_completed: return
	print("MOTION QA PASS ",mode)
	await _quit_clean()

func _motion_shot(output: String,caption: String) -> void:
	if output.is_empty() or DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	var img:=get_viewport().get_texture().get_image()
	img.save_png(output.path_join(caption+".png"))

func _motion_prime(index: int) -> void:
	if not config.has("chapter_seen"): config["chapter_seen"]={}
	config.chapter_seen[str(_chapter_for(index))]=true
	var original: bool=config.reduced
	config.reduced=true
	start_level(index)
	for i in range(levels[index].solution.size()-1):
		await move(int(levels[index].solution[i]))
	config.reduced=original
	board_view.reduced=original
	_show_game()
	await get_tree().process_frame

func _capture_boundary(index: int,output: String,caption: String) -> void:
	await _motion_prime(index)
	await get_tree().create_timer(.16).timeout
	var wallet_before:int=wallet.balance()
	await move(int(levels[index].solution[-1]))
	if screen!="win" or wallet.balance()!=wallet_before+20: _motion_fail("Boundary reward failed")
	await get_tree().create_timer(1.80).timeout
	_next()
	if not is_instance_valid(chapter_cover): _motion_fail("Boundary intro missing")
	await get_tree().create_timer(1.18).timeout
	await _motion_shot(output,caption)
	await _wait_chapter()
	if last_level!=index+1 or int(run.moves)!=0: _motion_fail("Chapter destination was not loaded once")
	await get_tree().create_timer(.56).timeout

func _motion_regression() -> void:
	for n in range(4):
		show_home()
		await get_tree().process_frame
		var found:=0
		for node in get_tree().get_nodes_in_group("test_home_motion"):
			if node.is_visible_in_tree(): found+=1
		if stage.find_children("HomeMotion","",false,false).size()!=1 or found>1: _motion_fail("Home duplicated")
	config.reduced=true
	start_level(0)
	if not is_instance_valid(chapter_cover): _motion_fail("First-run chapter missing")
	var revision:=scene_revision
	var press:=InputEventScreenTouch.new()
	press.index=3
	press.pressed=true
	press.position=Vector2(210,470)
	_input(press)
	var release:=InputEventScreenTouch.new()
	release.index=3
	release.position=Vector2(335,470)
	_input(release)
	if last_level!=0 or is_instance_valid(chapter_cover) or scene_revision!=revision or int(run.moves)!=0: _motion_fail("Chapter tap leaked or rebuilt board")
	var first_mask: Vector4i=run.mask
	var old_id: String=run.id
	await move(1)
	var saved_mask: Vector4i=run.mask
	show_home()
	start_level(0,true)
	if is_instance_valid(chapter_cover) or run.mask!=saved_mask or run.id!=old_id: _motion_fail("Resume state not exact")
	await undo_move()
	if run.mask!=first_mask or int(run.moves)!=0: _motion_fail("Undo failed after reopening")
	config.completed["0"]=true
	start_level(1)
	await move(0)
	var frontier_mask: Vector4i=run.mask
	var frontier_moves:=int(run.moves)
	start_level(0)
	show_home()
	_continue()
	if last_level!=1 or run.mask!=frontier_mask or int(run.moves)!=frontier_moves: _motion_fail("Replaying lost the campaign frontier")
	# Verify legacy save and new save on a throwaway directory, never the player's save.
	var sample_path:="user://motion-regression-%s.json" % str(Time.get_ticks_usec())
	var probe:=SaveWallet.new()
	var legacy:=FileAccess.open(sample_path,FileAccess.WRITE)
	var done:={}
	for i in range(24): done[str(i)]=true
	legacy.store_string(JSON.stringify({"layout_rev":3,"best":{"0":5},"completed":done,"sound":false}))
	legacy.close()
	if probe.load_save(sample_path)!=OK or probe.balance()!=480 or probe.data.sound: _motion_fail("Legacy migration failed")
	if probe.load_save(sample_path)!=OK or probe.balance()!=480: _motion_fail("Legacy reward duplicated")
	probe.data.chapter_seen={"4":true}
	probe.data.run={"level":24,"mask":Puzzle.encode(Puzzle.paint(Puzzle.initial(0),70)),"id":"reopen-receipt"}
	if probe.save_game()!=OK: _motion_fail("New-format save failed")
	var reopened:=SaveWallet.new()
	if reopened.load_save(sample_path)!=OK or not reopened.data.chapter_seen.has("4") or not Puzzle.contains(Puzzle.decode(reopened.data.run.mask),70):
		_motion_fail("Chapter and multiword paint did not persist across reopen")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(sample_path))
	if levels.size()!=500: _motion_fail("500 levels not loaded")
	for idx in [5,23,95,99,105,495,498,499]:
		await _motion_prime(idx)
		var before:int=wallet.balance()
		await move(int(levels[idx].solution[-1]))
		if screen!="win" or wallet.balance()!=before+(999999 if idx==499 else 20): _motion_fail("Completion did not pay exactly once")
		_next()
		if idx<499:
			var changes_chapter:=_chapter_for(idx)!=_chapter_for(idx+1)
			if changes_chapter and not is_instance_valid(chapter_cover): _motion_fail("Chapter transition absent")
			if is_instance_valid(chapter_cover): chapter_cover.finish()
			if last_level!=idx+1 or int(run.moves)!=0: _motion_fail("Wrong chapter destination")
		elif screen!="levels": _motion_fail("Level 500 finale should return to levels")
	# Recovery search is based on current painted state, never on designer routes.
	start_level(24)
	var hint:=await _hint_from(int(run.pos),run.mask,levels[24].cells.size(),scene_revision)
	if hint<0 or transitions[int(run.pos)][hint].is_empty(): _motion_fail("Live Level 25 hint failed")

func _motion_fail(message: String) -> void:
	push_error(message)
	qa_completed=true
	get_tree().quit(1)

func _capture_characters(output: String) -> void:
	config.coins=1200
	config.store_tab="characters"
	config["chapter_seen"]={"0":true}
	show_store()
	await get_tree().create_timer(.66).timeout
	if not is_instance_valid(character_shop): _motion_fail("Characters tab not created");return
	await _motion_shot(output,"02-Character-Store")
	var shop=character_shop
	shop.open_preview("kai")
	await get_tree().create_timer(.36).timeout
	await _motion_shot(output,"03-Kai-Preview")
	for d in [Vector2.RIGHT,Vector2.UP,Vector2.LEFT,Vector2.DOWN]:
		shop.try_direction(d)
		await get_tree().create_timer(.48).timeout
	if wallet.balance()!=1200 or wallet.active_character()!="pearl": _motion_fail("Preview modified the save");return
	shop._confirm_purchase()
	await get_tree().create_timer(.68).timeout
	if wallet.balance()!=800 or wallet.active_character()!="kai": _motion_fail("Kai purchase was not atomic");return
	shop.close_preview()
	await _motion_shot(output,"04-Kai-Equipped")
	await get_tree().create_timer(.29).timeout
	shop.open_preview("bolt")
	await get_tree().create_timer(.43).timeout
	shop._confirm_purchase()
	await get_tree().create_timer(.68).timeout
	if wallet.balance()!=0 or wallet.active_character()!="bolt": _motion_fail("Bolt purchase was not atomic");return
	shop.close_preview()
	show_home()
	await get_tree().create_timer(1.37).timeout
	await _motion_shot(output,"05-Bolt-Home")
	await get_tree().create_timer(.30).timeout
	start_level(1)
	await get_tree().create_timer(.47).timeout
	await move(1)
	await get_tree().create_timer(.36).timeout
	await _motion_shot(output,"06-Bolt-Gameplay")
	await undo_move()
	await get_tree().create_timer(.30).timeout
	# Re-equipping from Pause must preserve the exact in-progress board.
	await move(0)
	var m: Vector4i=run.mask
	var old_pos:=int(run.pos)
	var old_moves:=int(run.moves)
	pause_game()
	_store_run()
	store_return="game"
	show_store()
	_character_transaction("kai",character_shop)
	await get_tree().create_timer(.30).timeout
	_leave_store()
	if screen!="game" or old_pos!=int(run.pos) or old_moves!=int(run.moves) or m!=run.mask or wallet.balance()!=0:
		_motion_fail("Re-equipping changed the current board or wallet");return
	await get_tree().create_timer(.59).timeout
	await _motion_shot(output,"07-Kai-Resumed-Game")
	await get_tree().create_timer(.48).timeout

func _capture_expansion(output: String) -> void:
	if levels.size()!=500: _motion_fail("500 levels not loaded");return
	config.paint_owned={"raspberry":true,"ocean":true}
	wallet.equip_paint("ocean")
	config.ownedCharacterIds=["pearl","kai","nova","pip","bolt","moss"]
	wallet.equip_character("nova")
	for i in range(99): config.completed[str(i)]=true
	await _motion_prime(99)
	await get_tree().create_timer(.18).timeout
	await move(int(levels[99].solution[-1]))
	await get_tree().create_timer(1.62).timeout
	await _motion_shot(output,"08-Level-100-Milestone")
	_next()
	if not is_instance_valid(chapter_cover) or last_level!=100: _motion_fail("100 → 101 chapter missing");return
	await get_tree().create_timer(1.02).timeout
	await _motion_shot(output,"09-Chapter-18")
	await _wait_chapter()
	await get_tree().create_timer(.38).timeout
	await move(int(levels[100].solution[0]))
	await get_tree().create_timer(.35).timeout
	await _motion_shot(output,"10-Level-101")
	await move(int(levels[100].solution[1]))
	await get_tree().create_timer(.40).timeout
	wallet.equip_character("moss")
	await _motion_prime(499)
	await get_tree().create_timer(.28).timeout
	await move(int(levels[499].solution[-1]))
	await get_tree().create_timer(2.25).timeout
	if screen!="win" or not _completed(499): _motion_fail("Level 500 finale failed");return
	await _motion_shot(output,"11-Level-500-Finale")
	await get_tree().create_timer(.85).timeout
