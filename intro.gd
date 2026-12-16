extends Control
signal ended
const FONT = preload("res://assets/Nunito.ttf")
const BACK = preload("res://assets/ak-cream-background.png")
const REFERENCE = preload("res://assets/studio-reference.png")
const ART_SHADER = preload("res://assets/studio-art.gdshader")
var hold_art: TextureRect
var logo_art: TextureRect
var hold_mix := 0.0
var clock := 0.0
var done := false
var sound_on := true
var with_skip := true
var pop_played := false
var whoosh_played := false
var mark: Control
var glints: Array[ShaderMaterial] = []
var player: AudioStreamPlayer
var pop: AudioStreamWAV
var whoosh: AudioStreamWAV
var pearl: Texture2D
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_STOP
	mark=Control.new()
	mark.position=Vector2(210,451)
	mark.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(mark)
	logo_art=_studio_layer(true,Vector2(-210,-451),mark)
	hold_art=_studio_layer(false,Vector2.ZERO,self)
	pearl=_pearl()
	player=AudioStreamPlayer.new();add_child(player)
	rng.seed=8120
	pop=_sound(false)
	whoosh=_sound(true)
	_update()

func _studio_layer(isolated: bool,offset: Vector2,parent: Control) -> TextureRect:
	var t:=TextureRect.new()
	t.texture=REFERENCE
	t.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode=TextureRect.STRETCH_SCALE
	t.position=offset
	t.size=Vector2(420,960)
	t.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var m:=ShaderMaterial.new()
	m.shader=ART_SHADER
	m.set_shader_parameter("clean",BACK)
	m.set_shader_parameter("isolated",isolated)
	t.material=m
	glints.append(m)
	parent.add_child(t)
	return t

func _process(delta: float) -> void:
	if done: return
	clock+=delta
	_update()
	if clock>=3.0: _end()

func _update() -> void:
	var begin:=smoothstep(.45,.625,clock)
	var settle:=smoothstep(.625,1.0,clock)
	var exit_time:=clampf((clock-2.32)/.54,0.0,1.0)
	var exit_x:=pow(exit_time,2.5)*510.0
	var windup: float=sin(clampf((clock-2.2)/.12,0.0,1.0)*PI)*10.0
	mark.position=Vector2(210.0+exit_x-windup,451.0+(1.0-begin)*37.0-exit_x*.105)
	var sz:=lerpf(.85,1.04,begin)-settle*.04
	mark.scale=Vector2.ONE*sz
	hold_mix=smoothstep(.97,1.09,clock)*(1.0-smoothstep(2.2,2.31,clock))
	mark.modulate.a=smoothstep(.45,.62,clock)*(1.0-smoothstep(2.83,2.86,clock))*(1.0-hold_mix)
	(hold_art.material as ShaderMaterial).set_shader_parameter("hold",hold_mix)
	modulate.a=1.0-smoothstep(2.85,3.0,clock)
	for mat in glints:
		mat.set_shader_parameter("streak",lerpf(.18,1.35,smoothstep(1.05,2.02,clock)))
		mat.set_shader_parameter("glow",smoothstep(1.01,1.16,clock)*(1.0-smoothstep(1.91,2.11,clock)))
	if clock>=.55 and not pop_played:
		pop_played=true
		_play(pop)
	if clock>=2.33 and not whoosh_played:
		whoosh_played=true
		_play(whoosh)
	queue_redraw()

func _play(stream: AudioStreamWAV) -> void:
	if not sound_on or not is_instance_valid(player): return
	player.stream=stream
	player.play()

func _curve(t: float) -> Vector2:
	return Vector2(82.0+260.0*t,627.0+sin(t*PI*1.32)*12.0-t*15.0)

func _draw() -> void:
	if not pearl: return
	draw_texture_rect(BACK,Rect2(0,0,420,960),false)
	var enter:=smoothstep(0.0,.8,clock)
	var end:=clampf((clock-2.32)/.54,0.0,1.0)
	var stretch:=pow(end,2.5)*510.0
	var bend:=Vector2(stretch,-stretch*.105)
	var windup:=sin(clampf((clock-2.2)/.12,0.0,1.0)*PI)*10.0
	bend.x-=windup
	if clock<2.86:
		var tip:=clampf((enter-.33)/.67,0.0,1.0)
		if tip>.0:
			var top_edge:=PackedVector2Array()
			var bottom_edge:=PackedVector2Array()
			var highlight:=PackedVector2Array()
			for i in range(49):
				var t:=float(i)/48.0*tip
				var p:=_curve(t)+bend
				var tangent:=(_curve(t+.003)-_curve(t-.003)).normalized()
				var n:=Vector2(-tangent.y,tangent.x)
				var rad:=3.5+11.0*(1.0-t)
				if i<5: rad*=sqrt(maxf(.01,1.0-pow((5.0-i)/5.0,2.0)))
				top_edge.append(p-n*rad)
				bottom_edge.append(p+n*rad)
				highlight.append(p-n*rad*.47)
			var ribbon:=top_edge.duplicate()
			for i in range(bottom_edge.size()-1,-1,-1): ribbon.append(bottom_edge[i])
			var shadow:=PackedVector2Array()
			for p in ribbon: shadow.append(p+Vector2(1,4))
			draw_colored_polygon(shadow,Color("#963d3b23"))
			draw_colored_polygon(ribbon,Color("#f32b61"))
			draw_polyline(highlight,Color("#ff88ad"),2.8,true)
		var pos:=_curve(tip)+bend
		if enter<.33:
			pos=Vector2(lerpf(-49,82,enter/.33),627+sin(enter/.33*PI)*10)
		if clock>0.02:
			draw_texture_rect(pearl,Rect2(pos-Vector2(32,32),Vector2(64,64)),false)
		var appear:=smoothstep(.70,1.03,clock)*(1.0-smoothstep(2.54,2.86,clock))
		if appear>0:
			_star(Vector2(69,317)+bend,17.0+sin(clock*8.8)*3.0,appear)
			_star(Vector2(356,538)+bend,12+sin(clock*8.8+1.7)*2.5,appear)
			_star(Vector2(344,332)+bend,7+sin(clock*8.8+3.0)*2.0,appear*.76)
			draw_circle(Vector2(355,301)+bend,5,Color(1,.17,.36,appear),true,-1.0,true)

func _star(p: Vector2,r: float,alpha: float) -> void:
	var points:=PackedVector2Array()
	for i in range(8):
		var a:=float(i)*TAU/8.0
		points.append(p+Vector2.from_angle(a)*(r if i%2==0 else r*.32))
	draw_colored_polygon(points,Color(1.0,.66,.055,alpha))
	draw_circle(p,r*.20,Color(1.0,.9,.54,alpha*.84),true,-1.0,true)

func _pearl() -> Texture2D:
	var img:=Image.create_empty(128,128,false,Image.FORMAT_RGBA8)
	for y in range(128):
		for x in range(128):
			var p:=Vector2(float(x-63)/55.0,float(y-59)/55.0)
			var dd:=p.length_squared()
			var shadow:=exp(-6.0*Vector2(p.x*.92,(p.y-.71)*1.7).length_squared())*.30
			var shade:=Color(.51,.27,.19,shadow)
			if dd<1.02:
				var z:=sqrt(maxf(0,1.0-dd))
				var n:=Vector3(p.x,-p.y,z)
				var light:=clampf(n.dot(Vector3(-.40,.5,.78)),0,1)
				var hot:=exp(-18.0*Vector2(p.x+.29,(p.y+.36)*1.14).length_squared())*.83
				var base:=Color("#e3afab").lerp(Color("#fffdf2"),.21+.70*light)
				base=base.lerp(Color.WHITE,hot)
				base.a=clampf((1.005-sqrt(dd))*48.0,0.0,1.0)
				shade=shade.blend(base)
			img.set_pixel(x,y,shade)
	return ImageTexture.create_from_image(img)

func _sound(is_whoosh: bool) -> AudioStreamWAV:
	var stream:=AudioStreamWAV.new()
	stream.format=AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate=44100
	var length:=.38 if is_whoosh else .16
	var n:=roundi(length*44100)
	var data:=PackedByteArray()
	data.resize(n*2)
	var smooth_noise:=0.0
	for i in range(n):
		var x:=float(i)/44100
		var value:=0.0
		if is_whoosh:
			smooth_noise=lerpf(smooth_noise,rng.randf_range(-1.0,1.0),.16+(x/length)*.2)
			value=smooth_noise*pow(sin(PI*x/length),1.6)*9200.0
		else:
			var envelope:=minf(x*180.0,1.0)*exp(-x*26.0)
			value=(sin(TAU*(545.0*x-710.0*x*x))+.22*sin(TAU*1040*x))*envelope*5200.0
		data.encode_s16(i*2,clampi(int(value),-32768,32767))
	stream.data=data
	return stream

func _input(e: InputEvent) -> void:
	if not with_skip: return
	if (e is InputEventKey and e.pressed and (e.keycode==KEY_ESCAPE or e.keycode==KEY_SPACE)) or (e is InputEventScreenTouch and e.pressed) or (e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT):
		get_viewport().set_input_as_handled()
		_end()

func _end() -> void:
	if done: return
	done=true
	ended.emit()
	queue_free()
