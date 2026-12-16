extends Control
## Temporary chapter cover. Input and the one-shot handoff are owned by Main.
signal finished
signal cue(name: String)
const FONT = preload("res://assets/Nunito.ttf")
const INK = Color("#152442")
const GOLD = Color("#ad601b")
var number := 1
var title := ""
var first := 1
var last := 6
var pigment := Color("#f32654")
var character_id := "pearl"
var cameo
var reduced := false
var elapsed := 0.0
var ended := false
var sent_lift := false
var sent_star := false
var sent_exit := false
var title_group: Control
var pearl: Texture2D
var cream: GradientTexture2D
var underline_y:=512.

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	title_group=Control.new()
	title_group.mouse_filter=Control.MOUSE_FILTER_IGNORE
	title_group.position=Vector2(24,352)
	title_group.size=Vector2(372,212)
	title_group.pivot_offset=Vector2(186,104)
	add_child(title_group)
	_type("C H A P T E R   %02d" % number,Rect2(0,0,372,35),24,GOLD,Color("#ffefcf"))
	var face:=_face()
	var lines: Array[String]=[title]
	var px:=46
	while px>39 and face.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>351.: px-=1
	if face.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>351.:
		var words:=title.split(" ")
		if words.size()>1:
			var best:=10000.
			for i in range(1,words.size()):
				var a:=" ".join(words.slice(0,i))
				var b:=" ".join(words.slice(i))
				var widest:=maxf(face.get_string_size(a,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x,face.get_string_size(b,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x)
				if widest<best:
					lines=[a,b]
					best=widest
	for i in range(lines.size()):
		_type(lines[i],Rect2(0,51.+50.*i,372,58),px,INK,Color("#fff7e9"),true)
	underline_y=488.+50.*(lines.size()-1)+(34. if character_id!="pearl" else 0.)
	_type("Levels %02d–%02d" % [first,last],Rect2(0,162.+50.*(lines.size()-1)+(32. if character_id!="pearl" else 0.),372,40),24,Color("#87512e"),Color("#fff4df"))
	_type("Tap to skip",Rect2(0,307,372,35),16,Color("#83594b"),Color.TRANSPARENT)
	pearl=_pearl_texture()
	if character_id!="pearl":
		cameo=preload("res://avatar_strip.gd").new()
		cameo.ids.assign([character_id])
		cameo.reduced=reduced
		cameo.size=Vector2(61,65)
		add_child(cameo)
	var colors:=Gradient.new()
	colors.colors=PackedColorArray([Color("#fff5e5"),Color("#fbe0bf")])
	cream=GradientTexture2D.new()
	cream.gradient=colors
	cream.width=210
	cream.height=480
	cream.fill=GradientTexture2D.FILL_RADIAL
	cream.fill_from=Vector2(.50,.46)
	cream.fill_to=Vector2(1.,1.)
	_tick_visuals()

func _face() -> FontVariation:
	var face:=FontVariation.new()
	face.base_font=FONT
	face.variation_embolden=.38
	return face

func _type(word: String,r: Rect2,f: int,ink: Color,outline: Color,edged:=false) -> void:
	var label:=Label.new()
	var face:=_face()
	label.text=word
	label.position=r.position
	label.size=r.size
	label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	label.text_overrun_behavior=TextServer.OVERRUN_NO_TRIMMING
	label.add_theme_font_override("font",face)
	label.add_theme_font_size_override("font_size",f)
	label.add_theme_color_override("font_color",ink)
	label.add_theme_color_override("font_outline_color",outline)
	label.add_theme_constant_override("outline_size",5 if edged else 0)
	label.add_theme_color_override("font_shadow_color",Color("#86663e65") if edged else Color.TRANSPARENT)
	label.add_theme_constant_override("shadow_offset_y",4)
	title_group.add_child(label)

func _process(delta: float) -> void:
	if ended: return
	elapsed+=delta
	if elapsed>=(.58 if reduced else 2.2):
		finish()
		return
	if not reduced:
		if elapsed>.51 and not sent_lift:
			sent_lift=true
			cue.emit("liquid")
		if elapsed>1.03 and not sent_star:
			sent_star=true
			cue.emit("sparkle")
		if elapsed>1.83 and not sent_exit:
			sent_exit=true
			cue.emit("next")
	_tick_visuals()

func _tick_visuals() -> void:
	if reduced:
		title_group.modulate.a=smoothstep(0.,.15,elapsed)*(1.-smoothstep(.39,.57,elapsed))
	else:
		var arrive:=smoothstep(.38,.70,elapsed)
		var depart:=smoothstep(1.88,2.16,elapsed)
		var up:=lerpf(19.,0.,arrive)-depart*12.
		title_group.position=Vector2(24.+depart*430.,352.+up)
		title_group.scale=Vector2.ONE*(lerpf(.90,1.035,arrive)-.035*smoothstep(.67,.81,elapsed))
		title_group.modulate.a=smoothstep(.36,.54,elapsed)*(1.-smoothstep(2.06,2.18,elapsed))
	if is_instance_valid(cameo):
		var roll:=smoothstep(.30,.79,elapsed)
		var dep:=pow(clampf((elapsed-1.82)/.38,0.,1.),1.7)
		cameo.position=Vector2(lerpf(69.,336.,roll)+dep*363.-30.,underline_y-60.)
		cameo.modulate.a=smoothstep(.3,.44,elapsed)*(1.-smoothstep(2.11,2.2,elapsed))
		if not reduced: cameo.run_distance(roll*5.4+dep*6.1,.82 if elapsed<.80 or elapsed>1.82 else 0.)
		else: cameo.modulate.a=0.
	queue_redraw()

func _draw() -> void:
	var cover:=smoothstep(0.,.30,elapsed)*(1.-smoothstep(1.85,2.2,elapsed))
	if reduced: cover=smoothstep(0.,.10,elapsed)*(1.-smoothstep(.38,.58,elapsed))
	if cream: draw_texture_rect(cream,Rect2(0,0,420,960),false,Color(1,1,1,cover))
	else: draw_rect(Rect2(0,0,420,960),Color(.999,.921,.831,cover))
	if reduced or not pearl or elapsed<.3: return
	var entry_sweep:=smoothstep(.30,.65,elapsed)*(1.-smoothstep(.63,.91,elapsed))
	if entry_sweep>0.:
		var sweep_x:=lerpf(-90.,465.,smoothstep(.30,.68,elapsed))
		draw_rect(Rect2(sweep_x-100.,underline_y-11.,160.,23.),Color(pigment.r,pigment.g,pigment.b,entry_sweep*.14))
	var roll:=smoothstep(.30,.79,elapsed)
	var accelerate:=pow(clampf((elapsed-1.82)/.38,0.,1.),1.7)
	var drift:=accelerate*363.
	var x:=lerpf(69.,336.,roll)+drift
	var retract:=smoothstep(1.83,2.11,elapsed)
	var ribbon:=PackedVector2Array()
	var highlight:=PackedVector2Array()
	for i in range(35):
		var u:=lerpf(retract,roll,float(i)/34.)
		var p:=Vector2(85.+237.*u+drift,underline_y+sin(u*PI*1.24)*10.-u*6.)
		ribbon.append(p)
		highlight.append(p+Vector2(0,-1.4))
	if roll>retract+.004:
		draw_polyline(ribbon,pigment.darkened(.24),7.,true)
		draw_polyline(highlight,pigment.lightened(.12),4.6,true)
		draw_polyline(highlight,pigment.lightened(.62),1.1,true)
	if x<455. and not is_instance_valid(cameo):
		var y:=underline_y-17.+sin(roll*PI*1.24)*10.-roll*6.
		draw_texture_rect(pearl,Rect2(x-17,y-16,34,38),false,Color(1,1,1,smoothstep(.3,.40,elapsed)))
	var alpha:=smoothstep(.66,.87,elapsed)*(1.-smoothstep(1.80,2.03,elapsed))
	_star(Vector2(63,403),12.+3.*sin(smoothstep(.92,1.14,elapsed)*PI),alpha)
	_star(Vector2(365,underline_y-15.),9.+3.*sin(smoothstep(1.12,1.42,elapsed)*PI),alpha)

func _star(at: Vector2,r: float,a: float) -> void:
	var points:=PackedVector2Array()
	for i in range(8):
		points.append(at+Vector2.from_angle(i*TAU/8.)*(r if i%2==0 else r*.29))
	draw_colored_polygon(points,Color(1.,.68,.09,a))
	draw_circle(at,2.,Color(1.,.95,.65,a))

func _pearl_texture() -> Texture2D:
	var im:=Image.create_empty(72,80,false,Image.FORMAT_RGBA8)
	for y in range(80):
		for x in range(72):
			var p:=Vector2((x-35.5)/31.,(y-32.)/31.)
			var r:=p.length()
			var shadow:=exp(-9.*Vector2(p.x,(p.y-1.02)*2.).length_squared())*.30
			var c:=Color(.46,.26,.20,shadow)
			if r<1.025:
				var z:=sqrt(maxf(0.,1.-r*r))
				var light:=maxf(0.,Vector3(p.x,p.y,z).dot(Vector3(-.47,-.55,.69)))
				var hot:=exp(-25.*(p-Vector2(-.31,-.37)).length_squared())
				var pearl_c:=Color("#bbaaaf").lerp(Color("#fff9e9"),.28+.67*light).lerp(Color.WHITE,hot*.94)
				pearl_c.a=1.-smoothstep(.974,1.015,r)
				c=c.blend(pearl_c)
			im.set_pixel(x,y,c)
	return ImageTexture.create_from_image(im)

func finish() -> void:
	if ended: return
	ended=true
	set_process(false)
	finished.emit()
