extends Control

const COLORS := [Color("#f7315f"),Color("#fcb536"),Color("#fff3d5"),Color("#d52453"),Color("#ffd77b")]
var pieces: Array[Dictionary] = []
var elapsed := 0.
var elapsed_until := 1.6

func _ready() -> void:
	mouse_filter=MOUSE_FILTER_IGNORE
	var rng:=RandomNumberGenerator.new()
	rng.seed=73451
	for i in range(30):
		var side:=1 if i%2==0 else -1
		pieces.append({
			"origin":Vector2(19 if side==1 else 401,rng.randf_range(351.,477.)),
			"velocity":Vector2(side*rng.randf_range(-13.,75.),rng.randf_range(-244.,-132.)),
			"wait":rng.randf_range(0.,.24)+(0.13 if side==-1 else 0.),
			"angle":rng.randf_range(-PI,PI),"spin":rng.randf_range(-9.,9.),
			"seed":rng.randf_range(0.,TAU),"size":rng.randf_range(2.7,7.4),
			"color":COLORS[i%COLORS.size()],"kind":i%5
		})

func _process(delta: float) -> void:
	elapsed+=delta
	if elapsed>elapsed_until: queue_free()
	else: queue_redraw()

func _draw() -> void:
	for p in pieces:
		var t: float=elapsed-p.wait
		if t<0. or t>1.05: continue
		var drag: float=(1.-exp(-2.1*t))/2.1
		var pos: Vector2=p.origin+p.velocity*drag+Vector2(sin(t*9.+p.seed)*7.*t,160.*t*t)
		var a: float=p.angle+t*p.spin
		var w: float=p.size
		var k: float=.3+.7*absf(cos(t*11.+p.seed))
		var alpha:=1.-smoothstep(.59,1.05,t)
		var side_fade:=1.-smoothstep(42.,91.,minf(pos.x,420.-pos.x))
		var c: Color=p.color.lerp(Color("#fff8d5"),maxf(0.,sin(a))*.33)
		c.a=alpha*side_fade
		if c.a<=0.: continue
		draw_set_transform(pos,a,Vector2(k,1.))
		if p.kind==1:
			draw_colored_polygon(PackedVector2Array([Vector2(0,-w*1.7),Vector2(w*.26,-w*.34),Vector2(w,0),Vector2(w*.25,w*.26),Vector2(0,w*1.7),Vector2(-w*.25,w*.26),Vector2(-w,0),Vector2(-w*.25,-w*.26)]),c)
		elif p.kind==2:
			draw_circle(Vector2.ZERO,w*.44,c)
		else:
			draw_colored_polygon(PackedVector2Array([Vector2(-w*.38,-w),Vector2(w*.48,-w*.82),Vector2(w*.47,w),Vector2(-w*.39,w*.57)]),c)
