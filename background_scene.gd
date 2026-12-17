extends Control
## Scenic rendering only. No board geometry, hit testing or gameplay state.

const PALETTES := {
	"jungle": [Color("#e9efa7"), Color("#7bae86"), Color("#315e4d")],
	"space": [Color("#3d335c"), Color("#272742"), Color("#191a34")],
	"ocean": [Color("#95eee2"), Color("#4bafbc"), Color("#21546b")],
	"rainbow": [Color("#7bb9f8"), Color("#c6dffc"), Color("#cfb6ed")],
	"india": [Color("#afa8df"), Color("#f2bcac"), Color("#f9dfb1")],
}

var _id := "classic"
var _layout := "game"
var _reduced := false
var _low := false
var _focused := true
var _clock := 0.0
var _accum := 0.0
var _celebration := -1.0
var _obstacle := Rect2(0.06, 0.26, 0.88, 0.59)
var _height := 960.0
var _gradient: GradientTexture2D
var _colors: Array = []
var _phase := 0.0
var _base: TextureRect
var _plate: TextureRect
var _plate_material: ShaderMaterial
var _motion_tier := 0
var _slow_score := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	resized.connect(_update_layout)
	visibility_changed.connect(_sync_processing)
	_sync_processing()

func configure(id: String, layout: String, reduced: bool, low_quality: bool = false) -> void:
	if id.to_lower() != _id:
		_clock = 0.0
		_celebration = -1.0
		_phase = randf_range(0.0, 6.0)
	_id = id.to_lower()
	_layout = layout
	_motion_tier = 0
	_slow_score = 0.0
	_reduced = reduced
	_low = low_quality
	_obstacle = Rect2(0.12, 0.28, 0.76, 0.55) if layout == "preview" else Rect2(0.06, 0.26, 0.88, 0.59)
	_colors = PALETTES.get(_id, [])
	if not _colors.is_empty():
		var grad := Gradient.new()
		grad.offsets = PackedFloat32Array([0.0, 0.47, 1.0])
		grad.colors = PackedColorArray(_colors)
		_gradient = GradientTexture2D.new()
		_gradient.gradient = grad
		_gradient.width = 8
		_gradient.height = 128
		_gradient.fill_from = Vector2(0.5, 0.0)
		_gradient.fill_to = Vector2(0.5, 1.0)
	else:
		_gradient = null
	_update_plate()
	_sync_processing()
	queue_redraw()

func set_safe_rect(rect: Rect2) -> void:
	_obstacle = rect
	_update_layout()

func set_focused(focused: bool) -> void:
	_focused = focused
	_sync_processing()

func victory() -> void:
	if not _reduced and _motion_tier < 2:
		_celebration = 0.0
		queue_redraw()

func _sync_processing() -> void:
	set_process(_gradient != null and not _reduced and _motion_tier < 2 and _focused and is_visible_in_tree())

func _process(delta: float) -> void:
	# Ignore modal/window stalls. Simplify first, then hold a still scene on
	# hardware that repeatedly exceeds the low-end 30 FPS time budget.
	if delta < 0.75:
		_slow_score = clampf(_slow_score + (delta if delta >= 0.038 else -delta*2.2), 0.0, 2.5)
		var threshold := 2.3 if _motion_tier == 0 else 2.5
		if _slow_score >= threshold:
			_motion_tier += 1
			_slow_score = 0.0
			if _motion_tier >= 2:
				_celebration = -1.0
				if _plate_material: _plate_material.set_shader_parameter("victory_progress",-1.0)
				_sync_processing()
				queue_redraw()
				return
	_clock += delta
	if _celebration >= 0.0:
		_celebration += delta
		if _celebration > 1.2:
			_celebration = -1.0
	_accum += delta
	if _accum >= (0.066 if _low or _motion_tier > 0 else 0.04):
		_accum = 0.0
		if _plate_material:
			_plate_material.set_shader_parameter("clock_seconds", _clock)
			_plate_material.set_shader_parameter("victory_progress", _celebration/1.2)
			_plate_material.set_shader_parameter("motion_amount", .35 if _motion_tier > 0 else (.67 if _low else 1.0))
		queue_redraw()

func _update_plate() -> void:
	var path := "res://assets/background-thumbs/%s.webp" % _id
	var texture: Texture2D
	if _gradient != null and ResourceLoader.exists(path):
		texture = load(path) as Texture2D
	if texture == null:
		if is_instance_valid(_plate):
			_base.queue_free()
			_base = null
			_plate.queue_free()
			_plate = null
			_plate_material = null
		return
	if _plate == null:
		_base = TextureRect.new()
		_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_base.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_base.stretch_mode = TextureRect.STRETCH_SCALE
		_base.show_behind_parent = true
		add_child(_base)
		_base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_plate = TextureRect.new()
		_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_plate.show_behind_parent = true
		_plate.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_plate.stretch_mode = TextureRect.STRETCH_SCALE
		add_child(_plate)
		_plate.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_plate_material = ShaderMaterial.new()
		_plate_material.shader = preload("res://assets/background-scenery.gdshader")
		_plate.material = _plate_material
	# Parent draws the quiet base gradient; its child draws the art directly
	# above the base. Normal scenery is in front through the effect pass below.
	_base.texture = _gradient
	_base.visible = _layout in ["game","preview","desktop"]
	_plate.texture = texture
	_plate_material.set_shader_parameter("scenery",texture)
	_plate_material.set_shader_parameter("scenery_aspect",float(texture.get_width())/maxf(1.0,texture.get_height()))
	_plate_material.set_shader_parameter("layout_mode", 0.0 if _layout == "game" else (1.0 if _layout == "preview" else (3.0 if _layout == "desktop" else 2.0)))
	_plate_material.set_shader_parameter("focus_y", 0.42 if _id != "india" else 0.47)
	_plate_material.set_shader_parameter("scene_kind", float(["jungle","space","ocean","rainbow","india"].find(_id)))
	_plate_material.set_shader_parameter("motion_amount",0.0 if _reduced else (.67 if _low else 1.0))
	_plate_material.set_shader_parameter("clock_seconds",_clock)
	_plate_material.set_shader_parameter("victory_progress",_celebration/1.2)
	_update_layout()

func _update_layout() -> void:
	if _plate_material:
		_plate_material.set_shader_parameter("safe_rect", Vector4(_obstacle.position.x,_obstacle.position.y,_obstacle.end.x,_obstacle.end.y))
		_plate_material.set_shader_parameter("output_aspect",size.x/maxf(1.0,size.y))
	queue_redraw()

func _draw() -> void:
	if _gradient == null or size.x < 1.0 or _layout=="desktop":
		return
	var s := size.x / 420.0
	_height = size.y / s
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * s)
	var edge_only := _layout in ["home", "chapter", "win"]
	if not edge_only and _plate == null:
		draw_texture_rect(_gradient, Rect2(0, 0, 420, _height), false)
	var roof := clampf(_obstacle.position.y * _height - 8.0, 0.0, _height * 0.42)
	var ground := clampf(_obstacle.end.y * _height + 8.0, _height * 0.53, _height)
	if edge_only:
		roof = minf(roof, _height * 0.14)
		ground = maxf(ground, _height * 0.86)
	if roof >= 28.0:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(s, s * roof / 160.0))
		if _plate != null:
			_layered_top()
		else:
			_fallback_top(edge_only)
	if _height - ground >= 28.0:
		draw_set_transform(Vector2(0, ground * s), 0.0, Vector2(s, s * (_height - ground) / 142.0))
		if _plate != null:
			_layered_bottom()
		else:
			_fallback_bottom(edge_only)

func _fallback_top(edge_only: bool) -> void:
	match _id:
		"jungle": _jungle_top(edge_only)
		"space": _space_top(edge_only)
		"ocean": _ocean_top(edge_only)
		"rainbow": _rainbow_top(edge_only)
		"india": _india_top(edge_only)

func _fallback_bottom(edge_only: bool) -> void:
	match _id:
		"jungle": _jungle_bottom(edge_only)
		"space": _space_bottom(edge_only)
		"ocean": _ocean_bottom(edge_only)
		"rainbow": _rainbow_bottom(edge_only)
		"india": _india_bottom(edge_only)

func _layered_top() -> void:
	if _reduced or _motion_tier >= 2:
		return
	match _id:
		"jungle":
			_birds(42.0,Color(.92,1.0,.85,.68))
			if _celebration >= 0.0:
				for i in range(3):
					var f := _celebration/1.2
					_leaf(Vector2(13 + sin(f*TAU+i)*8,26+f*72+i*11),13,f*TAU+i,Color(.81,.94,.39,sin(f*PI)))
		"space":
			for i in range(3 if _low or _motion_tier > 0 else 6):
				var p := Vector2(12+i*12 if i < 3 else 367 + (i-3)*16,21+i*13)
				var a := .3+sin(_clock*(.92+i*.11)+i)*.25
				_star(p,4.5,Color(1.0,.94,.72,a))
			var t := fmod(_clock+_phase,33.0)
			if t < 1.25:
				var p := Vector2(407,11)+Vector2(-61,49)*t
				draw_line(p,p+Vector2(27,-20),Color(1,.9,1,.62),2.0,true)
				_star(p,4.8,Color("#fff5d7"))
		"ocean":
			_bubbles(false)
		"rainbow":
			var t := fmod(_clock+_phase+8.0,26.0)
			if t < 1.8 or _celebration >= 0.0:
				for i in range(3):
					var time := _celebration if _celebration >= 0.0 else t
					_star(Vector2(31+i*15,29+i*12-sin(time*PI/1.2)*12),5+i,Color(1,.94,.67,abs(sin(time*PI/1.8))))
		"india":
			_birds(37.0,Color(.8,.72,.77,.7))

func _layered_bottom() -> void:
	if _reduced or _motion_tier >= 2:
		return
	match _id:
		"space":
			if _celebration >= 0.0:
				_stars(true)
		"ocean":
			_bubbles(true)
		"india":
			if _celebration >= 0.0:
				for i in range(4 if _low or _motion_tier > 0 else 8):
					var x := 14.0 if i%2 else 401.0
					var y := fmod(38*i+_celebration*92,132.0)
					_ellipse(Vector2(x+sin(_celebration*5+i)*9,y),4.3,2.1,Color(1,.68,.27,sin(_celebration*PI/1.2)),i+_celebration*3)

func _ellipse(p: Vector2, x: float, y: float, col: Color, tilt: float = 0.0) -> void:
	var poly := PackedVector2Array()
	var count := 14 if _low else 22
	for i in range(count):
		var a := TAU * i / count
		poly.append(p + Vector2(cos(a) * x, sin(a) * y).rotated(tilt))
	draw_colored_polygon(poly, col)

func _arc(p: Vector2, rx: float, ry: float, start: float, finish: float, col: Color, wide: float, tilt: float = 0.0) -> void:
	var line := PackedVector2Array()
	var count := 16 if _low else 32
	for i in range(count + 1):
		var a := lerpf(start, finish, float(i) / count)
		line.append(p + Vector2(cos(a) * rx, sin(a) * ry).rotated(tilt))
	draw_polyline(line, col, wide, true)

func _poly(points: Array, col: Color) -> void:
	draw_colored_polygon(PackedVector2Array(points), col)

func _star(p: Vector2, r: float, col: Color) -> void:
	_poly([p + Vector2(0,-r), p + Vector2(r*.17,-r*.17), p + Vector2(r*.72,0), p + Vector2(r*.17,r*.17), p + Vector2(0,r), p + Vector2(-r*.17,r*.17), p + Vector2(-r*.72,0), p + Vector2(-r*.17,-r*.17)], col)

func _bird(p: Vector2, scl: float, flap: float, col: Color) -> void:
	draw_polyline(PackedVector2Array([p + Vector2(-14,-flap)*scl,p + Vector2(-7,-4)*scl,p,p + Vector2(8,-4)*scl,p + Vector2(14,-flap)*scl]), col, 2.0*scl, true)

func _birds(y: float, col: Color) -> void:
	if _reduced or _low or _motion_tier > 0:
		return
	var lap := fmod(_clock + 3.0 + _phase, 23.0)
	if lap > 5.5:
		return
	var p := Vector2(-20.0 + lap * 85.0, y + sin(lap) * 8.0)
	_bird(p, 0.48, 4.0 + sin(_clock * 7.0) * 4.0, col)
	_bird(p + Vector2(-18, 7), 0.40, 5.0 + sin(_clock * 7.0 + 0.8) * 3.0, col)

func _leaf(p: Vector2, length: float, angle: float, col: Color) -> void:
	var v := Vector2.from_angle(angle)
	var n := Vector2(-v.y, v.x)
	var tip := p + v * length
	var points := [p, p + v*length*.24 + n*length*.21, p + v*length*.54 + n*length*.24, p + v*length*.78 + n*length*.13, tip, p + v*length*.78 - n*length*.14, p + v*length*.42 - n*length*.23, p + v*length*.19 - n*length*.14]
	_poly(points, col)
	draw_line(p + v*4.0, tip-v*4.0, col.lightened(0.22), 1.1, true)

func _flower(p: Vector2, radius: float, col: Color) -> void:
	for i in range(6):
		var a := TAU * i / 6.0
		_ellipse(p + Vector2.from_angle(a)*radius*.55, radius*.7, radius*.40, col.darkened(.15), a)
		_ellipse(p + Vector2.from_angle(a)*radius*.59 - Vector2(0,1), radius*.6, radius*.32, col, a)
	draw_circle(p, radius*.26, col.lightened(.52), true, -1, true)

func _canopy(x: float, side: float) -> void:
	for j in range(3):
		var start := Vector2(x + side * j * 31.0, 31.0 - j * 13.0)
		var end := start + Vector2(side * 15.0, 76.0 - j * 10.0)
		draw_line(start, end, Color("#214e40"), 3.4, true)
		for i in range(4):
			var p := start.lerp(end, float(i + 1) / 5.0)
			var a := 1.3 + (i % 2)*1.0 + sin(_clock*0.88 + i + j)*0.14
			_leaf(p, 27.0-j*3.0, a + (0.0 if side > 0.0 else -2.3), Color("#45764a").lightened(j*.13))
	for i in range(6 if not _low else 4):
		var p := Vector2(x + side*i*16.0, 13.0)
		_leaf(p, 57.0-i*2.0, 1.48 + side*0.6 + sin(_clock*.94 + i)*.15, Color("#244f42").lightened(.05*i))

func _macaw(p: Vector2) -> void:
	var win := sin(_celebration * PI / 1.2) if _celebration >= 0.0 else 0.0
	var tilt := sin(_clock*.8) * .14
	_leaf(p + Vector2(-9,12), 30.0, 2.2, Color("#255996"))
	_leaf(p + Vector2(-12,10), 25.0, 2.05, Color("#4184c1"))
	_ellipse(p, 19, 24, Color("#ba3446"), -.42)
	_ellipse(p + Vector2(4,-4), 14, 20, Color("#e94346"), -.40)
	_ellipse(p + Vector2(-8,3), 10 + win * 11.0, 17, Color("#f7b34c"), .44 + win)
	_ellipse(p + Vector2(-12,11), 8 + win * 8.0, 12, Color("#397dc0"), .43 + win)
	_ellipse(p + Vector2(7,-21), 15, 14, Color("#f85547"), tilt)
	_ellipse(p + Vector2(12,-21), 11, 9, Color("#fff3d6"), tilt)
	_ellipse(p + Vector2(22,-19), 8, 11, Color("#37404c"), -.25 + tilt)
	_ellipse(p + Vector2(24,-22), 6, 7, Color("#dfc595"), -.25 + tilt)
	_ellipse(p + Vector2(12,-23), 2.8, 2.9 if fmod(_clock + 3.0, 5.7) > .135 else .55, Color("#331f33"))
	draw_circle(p + Vector2(11,-24), .8, Color.WHITE)

func _jungle_top(edge: bool) -> void:
	if not edge:
		for i in range(5):
			_ellipse(Vector2(56 + i*75, 47 + sin(i*2.0)*36), 49, 57, Color("#629b76").lightened(i*.04))
		for i in range(3):
			_poly([Vector2(290+i*13,0),Vector2(302+i*13,0),Vector2(194+i*41,149),Vector2(170+i*39,143)], Color(1,.94,.67,.12))
		draw_line(Vector2(365,22), Vector2(359,130), Color("#2e725d"), 67, true)
		draw_line(Vector2(363,37), Vector2(352,127), Color("#64bec0"), 44, true)
		for i in range(5 if not _low else 3):
			var y := 32.0 + fmod(_clock * 27.0 + i * 21.0, 63.0)
			draw_line(Vector2(346 + i*7,y), Vector2(342 + i*7,y+25), Color(0.72,1,1,.54), 2.4, true)
		_ellipse(Vector2(350,130), 48, 12, Color(.72,.96,.85,.45))
		_ellipse(Vector2(357 + sin(_clock*.6)*11,126), 28, 9, Color(.92,1,.94,.34))
		draw_line(Vector2(-8,96), Vector2(116,106), Color("#365943"), 20, true)
		draw_line(Vector2(-7,91), Vector2(115,101), Color("#71924e"), 7, true)
		_macaw(Vector2(59,76))
		_birds(55.0, Color("#325c52"))
	else:
		_macaw(Vector2(39,86))
	_canopy(-4, 1)
	_canopy(425, -1)

func _jungle_bottom(_edge: bool) -> void:
	for side in [-1,1]:
		var x := 22.0 if side == 1 else 398.0
		for i in range(4):
			_leaf(Vector2(x,146), 84.0-i*8.0, -1.57+side*(.15+i*.37)+sin(_clock*.9+i)*.092, Color("#36714d").lightened(i*.12))
		_flower(Vector2(x + side*20.0, 124), 15, Color("#f25866"))
		_flower(Vector2(x - side*4.0, 130), 11, Color("#f79857"))
	if _celebration >= 0.0:
		for i in range(3):
			var f := _celebration/1.2
			_leaf(Vector2(24 + sin(f*TAU+i)*11.0, 4 + f*90.0 + i*13.0), 13, f*TAU+i, Color(.79,.91,.31,sin(f*PI)))

func _space_top(edge: bool) -> void:
	var planet := Vector2(70,55)
	_ellipse(planet, 54, 54, Color("#6f64b1"))
	_ellipse(planet + Vector2(-6,-7), 45, 44, Color("#a999da"))
	_ellipse(planet + Vector2(-12,-15), 32, 29, Color("#c6b2eb"))
	for i in range(3):
		_arc(planet+Vector2(0,-17 + i*16 + sin(_clock*.25+i)*1.5), 37+i*2, 8, .19, 2.93, Color("#e1aece").darkened(i*.12), 3.5, -.28)
	for i in range(3):
		_arc(planet, 64+i*5, 15+i*3, 0, PI, Color("#f0c079").lightened(i*.1), 2.8, -.31)
	var center := Vector2(337+sin(_clock*.052)*6,50)
	if not edge:
		_ellipse(center, 60, 25, Color(.67,.33,.73,.16), -.38)
		_ellipse(center, 41, 16, Color(.86,.45,.80,.23), -.38)
		for k in range(2):
			var spiral := PackedVector2Array()
			for i in range(24):
				var a := i*.22 + k*PI
				spiral.append(center + Vector2(cos(a)*(4.0+i*2.0),sin(a)*(3.0+i*.65)).rotated(-.38))
			draw_polyline(spiral,Color(.95,.62,.87,.52),2.6,true)
		_ellipse(center, 8, 4, Color("#ffdfcc"), -.39)
		_ellipse(Vector2(252,106), 15, 15, Color("#5578b5"))
		_ellipse(Vector2(249,102), 10, 10, Color("#88b1de"))
	_stars(false)
	if not _reduced and fmod(_clock+_phase, 33.0) < 1.35:
		var p := Vector2(382,13) + Vector2(-94,65)*fmod(_clock+_phase, 33.0)
		draw_line(p,p+Vector2(26,-17), Color(1,.86,.95,.54), 2.1,true)
		_star(p,4.5,Color("#fff6d4"))

func _stars(bottom: bool) -> void:
	var count := 8 if _low else 18
	for i in range(count):
		var p := Vector2(9+fmod(i*77.0,397.0), 8+fmod(i*41.0,132.0))
		var glint := .65 + sin(_clock * (1.05 + (i%3)*.23) + i)*.24
		_star(p, 1.8+fmod(i*4.7,4.0), Color(.89,.83,1.0,glint))
	if bottom and _celebration >= 0.0:
		var p := PackedVector2Array([Vector2(15,76),Vector2(24,91),Vector2(40,77),Vector2(52,93),Vector2(68,68)])
		var a := sin(_celebration / 1.2 * PI)
		draw_polyline(p,Color(.85,.82,1,a),1.6,true)
		for pt in p:
			_star(pt,6,Color(1,.92,.72,a))

func _space_bottom(_edge: bool) -> void:
	_stars(true)
	for i in range(4):
		var x := 336.0 + i*20.0
		_ellipse(Vector2(x,142),44,18+sin(float(i))*9,Color(.39,.28,.59,.46))

func _ocean_top(edge: bool) -> void:
	if not edge:
		for i in range(4):
			var x := 35.0+i*102.0 + sin(_clock*.35+i)*8.0
			_poly([Vector2(x,0),Vector2(x+17,0),Vector2(x+72,123),Vector2(x+31,132)], Color(.95,1,.78,.14))
		for i in range(4):
			_arc(Vector2(i*126.0-17,12), 92, 9+i%2*4, 0, PI, Color(.77,1,.92,.55), 2.2)
	var t := fmod(_clock + 3.5, 33.0)
	if t < 9.5 or _reduced:
		var p := Vector2(39.0 if edge or _reduced else (16.0+t*34.0), 66.0+sin(_clock*.7)*7)
		_turtle(p)
	_bubbles(false)

func _turtle(p: Vector2) -> void:
	var f := sin(_clock * 2.1) * maxf(0.0, sin(_clock*.73))
	_ellipse(p+Vector2(-13,7), 17,5,Color("#469a76"),.42+f*.2)
	_ellipse(p+Vector2(12,7), 19,6,Color("#66b387"),-.54+f*.25)
	_ellipse(p+Vector2(26,-3),12,9,Color("#7bb989"),-.15)
	_ellipse(p+Vector2(31,-6),2.5,2.5,Color("#243a40"))
	draw_circle(p+Vector2(32,-7), .8, Color.WHITE)
	_ellipse(p,25,13,Color("#8d725f"),-.10)
	_ellipse(p+Vector2(-2,-2),22,10,Color("#c18c50"),-.10)
	_arc(p+Vector2(-1,-1), 19, 8, 3.26, TAU, Color("#fae4a3"), 1.4, -.1)
	_arc(p+Vector2(-1,-2), 9, 8, .11, TAU, Color("#e2b87b"), 1.0, -.1)
	_ellipse(p+Vector2(3,10), 17,5,Color("#7dc18c"),.45+f*.37)

func _fish(p: Vector2, flip: float) -> void:
	_poly([p+Vector2(-7*flip,0),p+Vector2(-16*flip,-6),p+Vector2(-16*flip,6)],Color("#e77942"))
	_ellipse(p,10,6.7,Color("#ff9b47"),-.06*flip)
	_ellipse(p+Vector2(-3*flip,0),2.3,5.9,Color("#ffe7ce"),-.12)
	draw_circle(p+Vector2(5*flip,-1.4), 1.55, Color("#402f35"))

func _bubbles(bottom: bool) -> void:
	if _reduced:
		return
	for i in range(4 if _low or _motion_tier > 0 else 10):
		var side := -1 if i%2 else 1
		var t := fmod(_clock*.19 + .271*i,1.0)
		var p := Vector2((27.0 if side > 0 else 393.0) + sin(t*6.0+i)*10.0, 133.0 - t*117.0)
		if bottom and _celebration >= 0.0:
			p += Vector2(sin(_celebration*8.0+i)*12.0,-_celebration*24)
		var r := 2.8+i%4*1.65
		_arc(p,r,r,0,TAU,Color(.79,1,1,.62),1.05)
		draw_circle(p-Vector2(r*.38,r*.35),1.2,Color(.92,1,1,.75))

func _ocean_bottom(edge: bool) -> void:
	if not edge:
		_ellipse(Vector2(210,144),224,14,Color("#548f99"))
	for side in [-1,1]:
		var x := 35.0 if side > 0 else 385.0
		for i in range(3):
			_leaf(Vector2(x,147),72.0-i*7,-1.57+side*i*.40+sin(_clock*.8+i)*.24,Color("#4b9e88").lightened(i*.09))
		for i in range(4):
			var base := Vector2(x+side*i*9,147)
			var top := base + Vector2(side*(i-1)*7,-33-i%2*21)
			var col := Color("#c16697").lightened(i*.07)
			draw_line(base,top,col,7,true)
			_ellipse(top,3.5,4.8,col.lightened(.16))
			draw_line(base.lerp(top,.52),top+Vector2(side*12,12),col,5.3,true)
			_ellipse(top+Vector2(side*12,12),2.9,3.2,col)
	for i in range(3):
		var u := sin(_clock*.44-i*.30)
		var center := 85.0 if edge else 210.0
		_fish(Vector2(center+u*(32 if edge else 110)-i*23,43+i*13+sin(_clock*.64+i)*9),1.0 if cos(_clock*.44-i*.30)>0 else -1.0)
	_bubbles(true)

func _rainbow_top(edge: bool) -> void:
	var hues := [Color("#f17ba8"),Color("#f8a879"),Color("#f7d76f"),Color("#86d8ad"),Color("#66c6ec"),Color("#ac94ec")]
	var center := Vector2(202,166)
	for i in range(hues.size()):
		var band: Color = hues[i]
		if _celebration >= 0.0:
			band = band.lightened(maxf(0.0, 1.0-absf(_celebration-i*.103)*10)*.44)
		if not edge:
			_arc(center,202-i*11,147-i*11,PI*1.07,TAU-PI*.07,band,10.5)
	var shimmer := fmod(_clock + _phase + 13.0,26.0)
	if not edge and not _reduced and shimmer < 2.5:
		var a := PI*1.09+shimmer*(PI*.82/2.5)
		_arc(center,184,132,a,a+.12,Color(1,1,1,.48),4.0)
	var p := Vector2(348 + sin(_clock*.37)*8,64 + sin(_clock*.71)*5)
	_balloon(p)
	for i in range(3):
		var y := 49.0 + i*24.0
		if _celebration >= 0.0:
			y -= maxf(0.0,sin((_celebration-i*.12)*PI/.83))*17.0
		_star(Vector2(29+i*34,y), 8-i, Color("#ffdf88"))

func _balloon(p: Vector2) -> void:
	_ellipse(p, 25,28,Color("#c965a4"))
	_ellipse(p+Vector2(0,-2),22,26,Color("#f197b8"))
	_ellipse(p+Vector2(-5,-3),12,25,Color("#ffe5d6"))
	_ellipse(p+Vector2(1,-3),6,25,Color("#ed73ae"))
	var b := p+Vector2(sin(_clock*.71-.42)*2,39)
	draw_line(p+Vector2(-9,19),b+Vector2(-5,-3),Color("#a67c75"),1.2,true)
	draw_line(p+Vector2(9,19),b+Vector2(5,-3),Color("#a67c75"),1.2,true)
	draw_rect(Rect2(b-Vector2(7,3),Vector2(14,9)),Color("#bd885e"))
	draw_line(b+Vector2(-7,-3),b+Vector2(7,-3),Color("#f6c78c"),2.1,true)

func _cloud(p: Vector2, factor: float, col: Color) -> void:
	_ellipse(p,44*factor,19*factor,col.darkened(.12))
	_ellipse(p+Vector2(-26,-5)*factor,23*factor,19*factor,col)
	_ellipse(p+Vector2(-6,-12)*factor,28*factor,25*factor,col.lightened(.14))
	_ellipse(p+Vector2(25,-2)*factor,26*factor,21*factor,col.lightened(.03))
	_ellipse(p+Vector2(2,7)*factor,32*factor,16*factor,col.lightened(.08))

func _rainbow_bottom(_edge: bool) -> void:
	_cloud(Vector2(56 + sin(_clock*.081)*22,106),1.12,Color("#c8a8e4"))
	_cloud(Vector2(359 + sin(_clock*.081+2.1)*21,106),1.04,Color("#c8b1eb"))
	_cloud(Vector2(20 + sin(_clock*.13)*8,123),1.18,Color("#f1c5ed"))
	_cloud(Vector2(403 + sin(_clock*.13+2)*9,132),1.36,Color("#f4cee7"))

func _kite(p: Vector2, c: Color, sz: float, phase: float) -> void:
	var a := sin(_clock*.8+phase)*.25
	var top := p + Vector2(0,-16).rotated(a)*sz
	var left := p + Vector2(-13,-1).rotated(a)*sz
	var right := p + Vector2(13,-1).rotated(a)*sz
	var tip := p + Vector2(0,18).rotated(a)*sz
	_poly([top,left,tip,right],c)
	_poly([top,p,tip,right],c.lightened(.37))
	draw_line(top,tip,c.darkened(.21),1.0,true)
	var line := PackedVector2Array()
	for i in range(9):
		line.append(tip+Vector2(sin(i*.63+_clock*.97+phase)*i*.8,i*3.6)*sz)
	draw_polyline(line,c.lightened(.25),1.45,true)

func _minaret(x: float, y: float, s: float) -> void:
	draw_rect(Rect2(x-6*s,y-48*s,12*s,49*s),Color("#e4c7bf"))
	draw_rect(Rect2(x-5*s,y-47*s,8*s,47*s),Color("#fff0df"))
	for i in range(3):
		draw_rect(Rect2(x-8*s,y-i*17*s-10*s,16*s,2.3*s),Color("#c49f9f"))
	_ellipse(Vector2(x,y-49*s),7*s,5.8*s,Color("#fff1dc"))
	draw_line(Vector2(x,y-62*s),Vector2(x,y-54*s),Color("#ce9778"),1.3*s,true)

func _india_top(edge: bool) -> void:
	if not edge:
		_ellipse(Vector2(213,76),58,57,Color(1,.89,.64,.40))
		_ellipse(Vector2(214,76),43,43,Color(1,.92,.71,.74))
		for i in range(4):
			var x: float = [109.0,143.0,277.0,310.0][i]
			_minaret(x,141.0,1.03 if i==0 or i==3 else .79)
		draw_rect(Rect2(153,91,114,49),Color("#f8e6d7"))
		draw_rect(Rect2(161,96,97,37),Color("#efe0da"))
		draw_rect(Rect2(181,83,58,58),Color("#fff1df"))
		draw_rect(Rect2(153,138,114,5),Color("#dbc0b8"))
		var dome := [Vector2(181,88),Vector2(178,75),Vector2(183,60),Vector2(194,49),Vector2(202,43),Vector2(210,33),Vector2(219,43),Vector2(228,49),Vector2(238,61),Vector2(243,76),Vector2(239,88)]
		_poly(dome,Color("#fff0dc"))
		_arc(Vector2(209,75),27,30,PI,TAU,Color("#d8b5a9"),1.8)
		draw_line(Vector2(210,27),Vector2(210,43),Color("#cc8d65"),2.2,true)
		for i in range(3):
			var x := 169.0+i*41
			var w := 19.0 if i==1 else 11.0
			draw_rect(Rect2(x-w/2,113,w,25),Color("#c6a8b0"))
			_ellipse(Vector2(x,114),w/2,9,Color("#c6a8b0"))
		_birds(54.0,Color("#937d91"))
	var rise := -sin(_celebration*PI/1.2)*25 if _celebration>=0 else 0.0
	_kite(Vector2(350,35+sin(_clock*.7)*7+rise),Color("#eb6c93"),1.0,0.0)
	_kite(Vector2(391,74+sin(_clock*.82+2)*8+rise),Color("#54aebb"),.69,1.7)
	if edge:
		_kite(Vector2(44,55+sin(_clock*.6)*5),Color("#eaa058"),.74,1.0)

func _india_bottom(edge: bool) -> void:
	if not edge:
		_poly([Vector2(179,10),Vector2(241,10),Vector2(338,142),Vector2(82,142)],Color("#e2baa3"))
		_poly([Vector2(186,15),Vector2(234,15),Vector2(321,142),Vector2(99,142)],Color("#8fbfcb"))
		for i in range(4):
			var y := 38.0+fmod(i*23.0+sin(_clock*.8)*3.0,87.0)
			var w := y*.54
			draw_line(Vector2(210-w,y),Vector2(210+w,y),Color(.91,.95,1,.41),1.45,true)
	for side in [-1,1]:
		for i in range(5):
			var p := Vector2(210 + side*(52.0+i*28), 22+i*23)
			if edge and i<3:
				continue
			_ellipse(p,5.0+i*1.15,12+i*4.0,Color("#537768"),.12*side)
			_ellipse(p+Vector2(-2,-3),2.5+i*.65,8+i*3.0,Color("#84a372"),.11*side)
		var x := 22.0 if side < 0 else 398.0
		_flower(Vector2(x,126),17,Color("#eba552"))
		_flower(Vector2(x-side*24,134),13,Color("#f6be54"))
	if _celebration>=0 and not _reduced:
		for i in range(4 if _low else 8):
			var x := 14.0 if i%2 else 400.0
			var y := fmod(41*i + _celebration*95,132.0)
			_ellipse(Vector2(x+sin(_celebration*5+i)*9,y),4.3,2.1,Color(1,.68,.27,sin(_celebration*PI/1.2)),i+_celebration*3)
