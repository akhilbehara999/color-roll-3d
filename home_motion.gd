extends Control
## The Home art is passive; the real buttons are sibling Controls above it.
## All times are seconds. This node never handles input, rewards, settings or saving.

const TILE_SHADER = preload("res://assets/home_motion/tile.gdshader")
const SHINE_SHADER = preload("res://assets/home_motion/letter_shine.gdshader")
const CENTERS := [Vector2(110, 515), Vector2(214, 500), Vector2(316, 486)]
const LEFT_TOUCH := .32
const HOP := .42
const TO_MIDDLE := .48
const MIDDLE_TOUCH := TO_MIDDLE + HOP
const TO_RIGHT := 1.06
const RIGHT_TOUCH := TO_RIGHT + HOP
const HOLD_END := RIGHT_TOUCH + .15 + 1.50
const RETURN_TIME := .66
const PERIOD := HOLD_END + RETURN_TIME - LEFT_TOUCH

# Shared only across Home instances while the game is open. Time is charged only while a
# visible live instance owns the clock, so revisits resume its countdown instead of stacking it.
static var shine_wait := -1.0
static var shine_elapsed := -1.0
static var shine_owner := 0

var paint: Color = Color("#f92558"):
	set(value):
		paint = value
		for material in _tiles:
			material.set_shader_parameter("pigment", paint)
var rainbow := false:
	set(value):
		rainbow=value
		for material in _tiles: material.set_shader_parameter("rainbow_mode",rainbow)
var reduced_motion := false:
	set(value):
		reduced_motion = value
		if is_node_ready():
			_render(_clock)
			_logo.set_shader_parameter("sweep", -1.0)
var _clock := 0.0
var _elapsed := 0.0
var _logo: ShaderMaterial
var _tiles: Array[ShaderMaterial] = []
var _tile_sprites: Array[TextureRect] = []
var _tile_y: Array[float] = []
var _ribbon: TrailInk
var _shadow: TextureRect
var _pearl: TextureRect
var _vein: PearlTrace
var _active := true

class TrailInk extends Node2D:
	var start := Vector2.ZERO
	var end := Vector2.ZERO
	var amount := 0.0
	var paint := Color("#f92558")
	var clock := 0.0
	func _draw() -> void:
		if amount < .006 or start.distance_squared_to(end) < 3.:
			return
		var span := end-start
		var bow := minf(27., absf(span.x)*.24)
		var path := PackedVector2Array()
		var shape_hi := PackedVector2Array()
		var shape_lo := PackedVector2Array()
		for k in range(19):
			var u := k / 18.0
			var center := start + span * u - Vector2(0., sin(PI*u)*bow)
			var thick := (1. + 4.0*sin(PI*pow(u,.78))) * amount
			path.append(center - Vector2(0, thick*.52))
			shape_hi.append(center - Vector2(0, thick))
			shape_lo.append(center + Vector2(0, thick*.8))
		for k in range(shape_lo.size()-1,-1,-1):
			shape_hi.append(shape_lo[k])
		var cap := clampf(amount*1.75, 0.0, 1.0)
		draw_colored_polygon(shape_hi, Color(paint.darkened(.16),cap*.88))
		draw_polyline(path, Color(paint.lightened(.46), cap*.80), maxf(.32,amount*1.4), true)
		for i in range(2):
			var u := .26 + .26*i
			var ptr := start + span*u - Vector2(0,sin(PI*u)*bow + 10.0+3.*i+2.*sin(clock*7.))
			var radius := (2.6 - i*.85) * amount
			draw_circle(ptr, radius, Color(paint, cap), true, -1., true)
			draw_circle(ptr - Vector2(radius*.34, radius*.30), radius*.32, Color(paint.lightened(.76),cap), true, -1., true)

class PearlTrace extends Node2D:
	var angle := 0.0
	func _draw() -> void:
		# A subtle curved surface inclusion moves with the pearl; the artwork's high
		# softbox highlights do not rotate with it.
		var face := cos(angle)
		if face < .08:
			return
		var at := 18.*sin(angle)
		var path := PackedVector2Array()
		for k in range(21):
			var u := k/20.
			path.append(Vector2(at + 6.*sin(u*PI), -19.+39.*u + at*.15))
		draw_polyline(path, Color(.67,.45,.57,face*.11), .9, true)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE
	# No timer is attached to any input control.
	shine_owner = get_instance_id()
	if shine_wait < 0.0:
		shine_wait = randf_range(50.0,60.0)
	var background := _sprite(preload("res://assets/home_motion/backdrop.png"),Rect2(0,0,420,960))
	_logo = ShaderMaterial.new()
	_logo.shader = SHINE_SHADER
	_logo.set_shader_parameter("letter_mask",preload("res://assets/home_motion/letter-mask.png"))
	background.material = _logo
	var soft := _soft_shadow()
	var tray_shadow := _sprite(soft, Rect2(34,573,357,69))
	tray_shadow.modulate = Color(.51,.25,.12,.43)
	tray_shadow.rotation = -.108
	_sprite(preload("res://assets/home_motion/tray.png"),Rect2(19,425.5,383.5,184.5))
	_tile(preload("res://assets/home_motion/tile-left.png"),Rect2(41,461,133.5,113.5))
	var middle = preload("res://assets/home_motion/tile-middle.png")
	_tile(middle,Rect2(149,446.5,132,110.5))
	_tile(middle,Rect2(252,432.5,132,107.5))
	_ribbon = TrailInk.new()
	add_child(_ribbon)
	_shadow = _sprite(soft, Rect2(0,0,90,28))
	_pearl = _sprite(preload("res://assets/home_motion/marble.png"),Rect2(0,0,86,86))
	_vein = PearlTrace.new()
	add_child(_vein)
	_render(0.0)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED:
		_active = false
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		_active = true

func _sprite(tex: Texture2D, box: Rect2) -> TextureRect:
	var layer := TextureRect.new()
	layer.texture = tex
	layer.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	layer.stretch_mode = TextureRect.STRETCH_SCALE
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.position = box.position
	layer.size = box.size
	add_child(layer)
	return layer

func _tile(tex: Texture2D, box: Rect2) -> void:
	var material := ShaderMaterial.new()
	material.shader = TILE_SHADER
	material.set_shader_parameter("pigment", paint)
	material.set_shader_parameter("rainbow_mode",rainbow)
	var layer := _sprite(tex,box)
	layer.material = material
	_tile_sprites.append(layer)
	_tile_y.append(box.position.y)
	_tiles.append(material)

func _soft_shadow() -> ImageTexture:
	var im := Image.create_empty(64,32,false,Image.FORMAT_RGBA8)
	for y in range(32):
		for x in range(64):
			var d := Vector2((x-31.5)/31.5,(y-15.5)/15.5)
			var strength := exp(-3.7*d.length_squared())*(1.0-smoothstep(.70,1.0,d.length()))
			im.set_pixel(x,y,Color(.44,.23,.18,strength))
	return ImageTexture.create_from_image(im)

func _process(delta: float) -> void:
	if not is_visible_in_tree() or not _active:
		return
	if reduced_motion:
		return
	_elapsed += delta
	_clock = _elapsed
	if _elapsed >= LEFT_TOUCH:
		_clock = LEFT_TOUCH + fposmod(_elapsed - LEFT_TOUCH, PERIOD)
	_render(_clock)
	if shine_owner == get_instance_id():
		_advance_shine(delta)

func _advance_shine(delta: float) -> void:
	var active_delta := delta
	if shine_elapsed < 0.0:
		shine_wait -= delta
		if shine_wait <= 0.0:
			shine_elapsed = 0.0
			active_delta = -shine_wait
		else:
			return
	shine_elapsed += active_delta
	if shine_elapsed >= .8:
		shine_elapsed = -1.0
		shine_wait = randf_range(50.,60.)
		_logo.set_shader_parameter("sweep",-1.)
	else:
		_logo.set_shader_parameter("sweep",shine_elapsed/.8)

func _draw_landing(index: int, elapsed: float, clear_since := -1.0) -> void:
	var p := clampf(elapsed/.15,0.0,1.0)
	var spring := 0.0
	if elapsed > 0.0 and elapsed < .12:
		var t := elapsed/.12
		spring = 3.0*sin(TAU*t)*(1.0-t)
	if clear_since >= 0.0:
		p = 1.0-smoothstep(0.,.12,clear_since)
	_tiles[index].set_shader_parameter("painted",p)
	_tiles[index].set_shader_parameter("clearing",clear_since >= 0.)
	_tile_sprites[index].position.y = _tile_y[index]+spring

func _render(now: float) -> void:
	if not is_instance_valid(_pearl):
		return
	if reduced_motion:
		_draw_landing(0,1.0)
		_draw_landing(1,1.0)
		_draw_landing(2,-1.0)
		_ribbon.amount = 0.0
		_ribbon.queue_redraw()
		_place_pearl(CENTERS[2],0.0,.42)
		return
	var ground: Vector2 = CENTERS[0]
	var lift := 0.0
	var tilt := .15
	var trail_amount := 0.0
	var trail_from := CENTERS[0]
	if now < LEFT_TOUCH:
		var u := now/LEFT_TOUCH
		var enter := smoothstep(0.,1.,u)
		lift = 54.*(1.-u*u)
		tilt = -.55 + enter*.55
	elif now < TO_MIDDLE:
		lift = _settle(now-LEFT_TOUCH)
	elif now < MIDDLE_TOUCH:
		var u := clampf((now-TO_MIDDLE)/HOP,0.,1.)
		ground = CENTERS[0].lerp(CENTERS[1],u)
		lift = 4.*u*(1.-u)*69.
		tilt = .1+u*2.35
		trail_amount = .84*sin(u*PI*.79)
		trail_from = ground.lerp(CENTERS[0],.78) - Vector2(5.,28.+lift*.23)
	elif now < TO_RIGHT:
		ground = CENTERS[1]
		lift = _settle(now-MIDDLE_TOUCH)
		tilt = 2.45
		trail_amount = .54*(1.-smoothstep(0.,.133,now-MIDDLE_TOUCH))
		trail_from = CENTERS[0]-Vector2(8.,27.)
	elif now < RIGHT_TOUCH:
		var u := clampf((now-TO_RIGHT)/HOP,0.,1.)
		ground = CENTERS[1].lerp(CENTERS[2],u)
		lift = 4.*u*(1.-u)*65.
		tilt = 2.45+u*2.25
		trail_amount = .83*sin(u*PI*.79)
		trail_from = ground.lerp(CENTERS[1],.90) - Vector2(8.,28.+lift*.23)
	elif now < HOLD_END:
		ground = CENTERS[2]
		lift = _settle(now-RIGHT_TOUCH)
		tilt = 4.7
		trail_amount = .54*(1.-smoothstep(0.,.135,now-RIGHT_TOUCH))
		trail_from = CENTERS[1]-Vector2(12.,31.)
	else:
		var u := clampf((now-HOLD_END)/RETURN_TIME,0.,1.)
		ground = CENTERS[2].lerp(CENTERS[0],u)
		lift = 4.*u*(1.-u)*79.
		tilt = 4.7*(1.-u)
	_draw_landing(0,now-LEFT_TOUCH,now-(HOLD_END+.40))
	_draw_landing(1,now-MIDDLE_TOUCH,now-(HOLD_END+.24))
	_draw_landing(2,now-RIGHT_TOUCH,now-(HOLD_END+.09))
	_ribbon.amount = trail_amount
	_ribbon.paint = Color.from_hsv(fposmod(_clock*.34,1.),.73,.97) if rainbow else paint
	_ribbon.start = trail_from
	_ribbon.end = ground - Vector2(22.,32.+lift)
	_ribbon.clock = now
	_ribbon.queue_redraw()
	_place_pearl(ground,lift,tilt)

func _settle(t: float) -> float:
	return -2.6*sin(clampf(t/.12,0.,1.)*TAU)*(1.-clampf(t/.12,0.,1.))

func _place_pearl(ground: Vector2, lift: float, angle: float) -> void:
	var air := clampf(lift/75.,0.,1.)
	_shadow.size = Vector2(lerpf(67.,94.,air),lerpf(28.,39.,air))
	_shadow.position = ground + Vector2(3.,3.) - _shadow.size*.5
	_shadow.modulate = Color(.39,.55,.83,lerpf(.80,.35,air))
	var center := ground-Vector2(0.,40.+lift)
	_pearl.position = center - _pearl.size*.5
	_vein.position = center
	_vein.angle = angle
	_vein.queue_redraw()
