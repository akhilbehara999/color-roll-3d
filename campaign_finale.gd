extends Control
## The saved receipt drives this screen. None of its animations can change the wallet.
signal home_requested
signal levels_requested
signal reward_revealed

const FONT = preload("res://assets/Nunito.ttf")
const Cast = preload("res://avatar_strip.gd")
const INK = Color("#172843")
const AMBER = Color("#9a4f18")
const FINISH = 500
const PAL := [Color("#ff2864"),Color("#ffb929"),Color("#6f60e1"),Color("#36b4d5"),Color("#fff6db")]
var reward := 20
var balance := 20
var best := 0
var reduced := false
var elapsed := 0.
var did_chime := false
var hero: Control
var podium: Control
var card: Control
var footer: Control
var count_label: Label
var wallet_label: Label
var done_label: Label
var home_button: Button
var levels_button: Button
var specks: Array[Vector4] = []
var reveal_complete:=false

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_STOP
	var rng:=RandomNumberGenerator.new()
	rng.seed=505001
	for i in range(86):
		specks.append(Vector4(rng.randf_range(-171.,171.),rng.randf_range(-227.,56.),rng.randf_range(.12,1.),rng.randf_range(.65,1.25)))
	hero=_group()
	_capsule(hero,Rect2(116,34,188,35),Color("#ffedd4"),Color("#fffaf0"),18,Color("#ac66252c"),5)
	_text(hero,"A K   G A M E S",Rect2(116,35,188,33),14,AMBER,850)
	_text(hero,"C O N G R A T U L A T I O N S",Rect2(18,88,384,36),18,AMBER,900)
	for layer_n in range(14,0,-1):
		var depth: Color=Color("#cb690b").lerp(Color("#f3a323"),1.-float(layer_n)/15.)
		_text(hero,str(FINISH),Rect2(15,113+layer_n,390,158),150,depth,1000,Color("#fff2cc"),8 if layer_n==14 else 1)
	_text(hero,str(FINISH),Rect2(15,113,390,158),150,Color("#ffc238"),1000,Color("#fff2cc"),5)
	_text(hero,"LEVELS COMPLETE",Rect2(18,275,384,49),36,INK,1000)
	_text(hero,"Every tile painted. Every chapter cleared.",Rect2(22,322,376,36),17,Color("#73513f"),850)
	hero.pivot_offset=Vector2(210,207)
	podium=_group()
	_capsule(podium,Rect2(24,383,372,122),Color("#fff1df"),Color("#fff9ed"),29,Color("#7c491e35"),9)
	_capsule(podium,Rect2(34,450,352,39),Color("#f6d8aa"),Color("#fff3d9"),19,Color("#96513835"),4)
	var cast:=Cast.new()
	cast.ids.assign(["pearl","kai","nova","pip","bolt","moss"])
	cast.reduced=reduced
	cast.position=Vector2(28,369)
	cast.size=Vector2(364,111)
	podium.add_child(cast)
	_text(podium,"T H E   F U L L   C R E W",Rect2(38,484,344,20),11,AMBER,900)
	card=_group()
	_capsule(card,Rect2(24,526,372,196),Color("#fff3dc"),Color("#fffcf1"),33,Color("#a75a2c45"),13)
	_capsule(card,Rect2(32,534,356,180),Color("#fff5df"),Color("#f5d697"),27,Color.TRANSPARENT,0)
	_capsule(card,Rect2(132,543,156,28),Color("#ffe6ae"),Color("#fff7db"),14,Color.TRANSPARENT,0)
	_text(card,"CAMPAIGN REWARD" if reward==999999 else "REPLAY REWARD",Rect2(132,544,156,27),12,AMBER,970)
	count_label=_text(card,"+0",Rect2(37,578,346,81),70,INK,1000)
	done_label=_text(card,"✓  COINS ADDED TO YOUR WALLET",Rect2(44,664,332,35),14,AMBER,1000)
	card.pivot_offset=Vector2(210,621)
	footer=_group()
	_capsule(footer,Rect2(24,738,372,60),Color("#fff1df"),Color("#fff9ef"),23,Color("#7c491e22"),5)
	_text(footer,"WALLET BALANCE",Rect2(37,745,178,17),11,AMBER,900)
	wallet_label=_text(footer,_digits(balance),Rect2(37,762,178,27),22,INK,1000)
	_text(footer,"LEVEL 500 BEST",Rect2(213,745,160,17),11,AMBER,900)
	_text(footer,"%d swipes" % best,Rect2(213,762,160,27),22,INK,1000)
	home_button=_button(footer,"Back to Home",Rect2(24,825,218,67),true,func(): home_requested.emit())
	levels_button=_button(footer,"Levels",Rect2(252,825,144,67),false,func(): levels_requested.emit())
	_text(footer,"Progress and rewards saved",Rect2(38,905,344,27),13,Color("#794e3c"),850)
	if reduced: finish_reveal()
	else: _pose()

func _digits(amount: int) -> String:
	var value:=str(maxi(0,amount))
	var out:=""
	for i in range(value.length()):
		if i>0 and (value.length()-i)%3==0: out+=","
		out+=value[i]
	return out

func _group() -> Control:
	var g:=Control.new()
	g.size=Vector2(420,960)
	g.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(g)
	return g

func _face(weight: int) -> FontVariation:
	var f:=FontVariation.new()
	f.base_font=FONT
	f.variation_embolden=clampf((weight-720.)/720.,.0,.52)
	return f

func _text(parent: Node,caption: String,area: Rect2,px: int,hue: Color,weight:=900,outline:=Color.TRANSPARENT,line:=0) -> Label:
	var l:=Label.new()
	l.text=caption
	l.position=area.position
	l.size=area.size
	l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font",_face(weight))
	l.add_theme_font_size_override("font_size",px)
	l.add_theme_color_override("font_color",hue)
	l.add_theme_color_override("font_outline_color",outline)
	l.add_theme_constant_override("outline_size",line)
	parent.add_child(l)
	return l

func _capsule(parent: Node,area: Rect2,fill: Color,border: Color,radius: int,shadow: Color,spread: int) -> Panel:
	var p:=Panel.new()
	var s:=StyleBoxFlat.new()
	s.bg_color=fill
	s.border_color=border
	s.set_border_width_all(2)
	s.border_width_bottom=3
	s.set_corner_radius_all(radius)
	s.shadow_color=shadow
	s.shadow_size=spread
	s.shadow_offset=Vector2(0,6)
	p.add_theme_stylebox_override("panel",s)
	p.position=area.position
	p.size=area.size
	p.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(p)
	return p

func _button(parent: Node,caption: String,area: Rect2,main: bool,action: Callable) -> Button:
	var b:=Button.new()
	b.text=caption
	b.position=area.position
	b.size=area.size
	b.pivot_offset=area.size*.5
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font",_face(950))
	b.add_theme_font_size_override("font_size",25)
	for state in ["normal","hover","pressed","disabled","focus"]:
		var s:=StyleBoxFlat.new()
		var bg:=Color("#f41453") if main else Color("#fff0df")
		var fg:=Color("#fff7e9") if main else INK
		s.bg_color=bg.lightened(.075) if state=="hover" else bg.darkened(.10) if state=="pressed" else bg
		s.border_color=(Color("#ff86a9") if main else Color("#fffaf0"))
		s.set_border_width_all(2)
		s.border_width_bottom=6
		s.set_corner_radius_all(26)
		s.shadow_color=Color("#8b312f43")
		s.shadow_size=8
		s.shadow_offset=Vector2(0,5)
		if state=="focus":
			s.bg_color=Color.TRANSPARENT
			s.border_color=Color("#8b4d20")
			s.set_border_width_all(3)
			s.shadow_size=0
		b.add_theme_stylebox_override(state,s)
		b.add_theme_color_override("font_color" if state=="normal" else "font_"+state+"_color",fg)
	b.pressed.connect(action)
	parent.add_child(b)
	return b

func _process(delta: float) -> void:
	elapsed+=delta
	if not reveal_complete: _pose()
	if elapsed<4.65: queue_redraw()
	else: set_process(false)

func _pose() -> void:
	var headline:=smoothstep(.05,.58,elapsed)
	var rack:=smoothstep(.36,.84,elapsed)
	var coin:=smoothstep(.60,1.13,elapsed)
	var end:=smoothstep(.96,1.48,elapsed)
	hero.modulate.a=headline
	hero.position.y=lerpf(24.,0.,headline)
	hero.scale=Vector2.ONE*(lerpf(.89,1.04,headline)-.04*smoothstep(.51,.78,elapsed))
	podium.modulate.a=rack
	podium.position.y=lerpf(17.,0.,rack)
	card.modulate.a=coin
	card.position.y=lerpf(25.,0.,coin)
	card.scale=Vector2.ONE*(lerpf(.94,1.024,coin)-.024*smoothstep(1.05,1.37,elapsed))
	footer.position.y=lerpf(16.,0.,end)
	footer.modulate.a=end
	home_button.disabled=true
	levels_button.disabled=true
	var progress:=smoothstep(.69,2.12,elapsed)
	var visual_reward:=roundi(reward*progress)
	count_label.text="+"+_digits(visual_reward)
	wallet_label.text=_digits(balance-reward+visual_reward)
	done_label.modulate.a=smoothstep(1.81,2.2,elapsed)
	if elapsed>=.78 and not did_chime:
		did_chime=true
		reward_revealed.emit()
	if elapsed>=2.2: finish_reveal()

func finish_reveal() -> void:
	reveal_complete=true
	for group: Control in [hero,podium,card,footer]:
		group.modulate.a=1.
		group.scale=Vector2.ONE
		group.position.y=0.
	count_label.text="+"+_digits(reward)
	wallet_label.text=_digits(balance)
	done_label.modulate.a=1.
	home_button.disabled=false
	levels_button.disabled=false
	if reduced: set_process(false)
	queue_redraw()

func _input(event: InputEvent) -> void:
	if reveal_complete: return
	var pressed: bool=(event is InputEventScreenTouch and event.pressed) or (event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT) or (event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_SPACE,KEY_ENTER,KEY_ESCAPE])
	if pressed:
		get_viewport().set_input_as_handled()
		elapsed=4.65
		finish_reveal()

func _draw() -> void:
	draw_rect(Rect2(0,0,420,960),Color("#fae0c1"))
	for i in range(39):
		var f:=float(i)/39.
		draw_circle(Vector2(209,306),lerpf(414.,6.,f),Color("#ffedce10"))
	draw_arc(Vector2(210,199),138.,.06,TAU-.06,95,Color("#ffdfab80"),1.4,true)
	draw_arc(Vector2(210,199),153.,.32,PI-.32,64,Color("#ffd39498"),1.3,true)
	for i in range(12):
		var at:=Vector2(210,198)+Vector2.from_angle(-PI*.69+i*TAU/12.)*(153.+(i%3)*9.)
		_draw_star(at,3.5+(i%4)*.72,Color("#ffc24e8a"))
	if reduced: return
	var burst:=maxf(0.,elapsed-.22)
	if burst>4.3: return
	for i in range(specks.size()):
		var p:=specks[i]
		var t:=burst-p.z*.52
		if t<=0.: continue
		var off:=Vector2(p.x*t,p.y*t+105.*t*t)
		var at:=Vector2(210,228)+off
		if absf(at.x-210.)<104. and at.y>115. and at.y<340.: continue
		var alpha: float=(1.-smoothstep(1.9,3.7,t))*.91
		var tint: Color=PAL[i%PAL.size()]
		tint.a=alpha
		if i%8==0: _draw_star(at,4.6*p.w,tint)
		else:
			var slant:=Vector2.from_angle(t*(1.+p.w)*2.+i*.45)
			draw_line(at-slant*4.2,at+slant*4.2,tint,2.7*p.w,true)
	var glint:=smoothstep(.24,.38,elapsed)*(1.-smoothstep(1.21,1.57,elapsed))
	var gx:=lerpf(45.,376.,smoothstep(.19,1.40,elapsed))
	_draw_star(Vector2(gx,182.-sin(elapsed*3.)*23.),9.*glint,Color(1.,.98,.83,glint))

func _draw_star(at: Vector2,radius: float,color: Color) -> void:
	if radius<.72 or color.a<.045: return
	var points:=PackedVector2Array()
	for j in range(8):
		points.append(at+Vector2.from_angle(j*PI/4.)*(radius if j%2==0 else radius*.28))
	draw_colored_polygon(points,color)
