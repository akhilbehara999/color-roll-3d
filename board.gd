extends TextureRect
const TILE_SHADER = preload("res://assets/tile.gdshader")
const PEARL_SHADER = preload("res://assets/pearl.gdshader")
var sv: SubViewport
var space: Node3D
var camera: Camera3D
var ball: MeshInstance3D
var trail_shadow: MeshInstance3D
var origin := Vector2.ZERO
var meshes: Array[MeshInstance3D] = []
var mats: Array[ShaderMaterial] = []
var cache := {}
var reduced := false
var tile_nodes: Array[Node3D] = []
var plinth_nodes: Array[Node3D] = []
var coords: Array = []
var shadow: MeshInstance3D
var paint_tweens := {}
var ripple_tween: Tween
var wall_neighbors := {}
var wall_count := 0
var pigment := Color("#f42b59")
var rainbow_pigment := false
var assembly_tween: Tween
var assembly_drop: Tween
var _rolling_paint := {}
var _crossing_offset := -1

const TILE_Y := 0.095
const BALL_RADIUS := 0.425
const BALL_Y := 0.643
const SHADOW_Y := 0.218
const RASPBERRY := Color("#f42b59")
const ACCEL_FRACTION := 0.16
const BRAKE_FRACTION := 0.34
# A one-unit tile is entered at .5. Paint starts a fraction behind the touching pearl.
const CROSS_AT := 0.58

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_SCALE
	sv = SubViewport.new()
	sv.transparent_bg = true
	sv.own_world_3d = true
	sv.msaa_3d = Viewport.MSAA_2X
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(sv)
	texture = sv.get_texture()
	resized.connect(_fit)
	_fit()

func _fit() -> void:
	if is_instance_valid(sv):
		sv.size = Vector2i(maxi(2,roundi(size.x*1.4)),maxi(2,roundi(size.y*1.4)))

func build(cells: Array, pads: Array, active: int, coat: Variant, contrast: bool, mode := "game", walls: Array = [], paint_color: Color = RASPBERRY, rainbow := false) -> void:
	if is_instance_valid(space): space.free()
	meshes.clear()
	mats.clear()
	tile_nodes.clear()
	plinth_nodes.clear()
	coords = cells
	pigment=paint_color
	rainbow_pigment=rainbow
	_rolling_paint.clear()
	_crossing_offset=-1
	for paint_tween in paint_tweens.values():
		if paint_tween.is_valid(): paint_tween.kill()
	paint_tweens.clear()
	wall_neighbors.clear()
	wall_count=walls.size()
	for w in walls:
		var a:=int(w[0])
		var b:=int(w[1])
		wall_neighbors[Vector2i(a,b)]=true
		wall_neighbors[Vector2i(b,a)]=true
	space = Node3D.new()
	sv.add_child(space)
	var lighting := Environment.new()
	lighting.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	lighting.ambient_light_color = Color("#fff1e5")
	lighting.ambient_light_energy = 0.48
	var amb := WorldEnvironment.new()
	amb.environment = lighting
	space.add_child(amb)
	_sun(Vector3(-48, -30, 0), Color("#fff7ed"), 0.80)
	_sun(Vector3(-65, 120, 0), Color("#d5e3ff"), 0.28)
	var left: float = float(cells[0][0])
	var top: float = float(cells[0][1])
	var right := left
	var down := top
	var grid := {}
	for c in cells:
		var p := Vector2i(int(c[0]),int(c[1]))
		grid[p] = true
		left = minf(left,p.x); right = maxf(right,p.x)
		top = minf(top,p.y); down = maxf(down,p.y)
	origin = Vector2((left+right)*0.5,(top+down)*0.5)
	var base := _mat("#e9bd94",0.35)
	var edges := _mat("#ffe8ca",0.24)
	var ring_outer := _mat("#35d3db",0.21)
	var ring_inner := _mat("#ffedd5",0.25)
	var ring_keyline := _mat("#16495f",0.25)
	var circle_keyline := TorusMesh.new()
	circle_keyline.inner_radius=0.23;circle_keyline.outer_radius=0.318
	circle_keyline.rings=32;circle_keyline.ring_segments=10
	var circle_a := TorusMesh.new()
	circle_a.inner_radius=0.248;circle_a.outer_radius=0.303
	circle_a.rings=32;circle_a.ring_segments=10
	var circle_b := TorusMesh.new()
	circle_b.inner_radius=0.141;circle_b.outer_radius=0.176
	circle_b.rings=32;circle_b.ring_segments=10
	var floor_board := PlaneMesh.new()
	floor_board.size = Vector2(9.1,9.1)
	var shadow_mat := ShaderMaterial.new()
	shadow_mat.shader = load("res://assets/shadow.gdshader")
	shadow_mat.set_shader_parameter("strength",0.18)
	shadow = _object(floor_board,shadow_mat,Vector3(0.25,-0.26,0.27))
	shadow.scale = Vector3((right-left+1.0)/6.5,1,(down-top+1.0)/6.5)
	var step := 0
	for c in cells:
		var p := Vector2i(int(c[0]),int(c[1]))
		var pos := point(c,0.0)
		var plinth:=Node3D.new()
		space.add_child(plinth)
		plinth.position=pos
		plinth_nodes.append(plinth)
		var foundation:=_object(_round_box(Vector3(1.036,0.29,1.036),0.10),base,Vector3(0,-0.062,0))
		foundation.reparent(plinth,false)
		var tile := ShaderMaterial.new()
		tile.shader = TILE_SHADER
		tile.set_shader_parameter("filled",1.0 if _has_coat(coat,step) else 0.0)
		tile.set_shader_parameter("paint_tint",_paint_tint())
		tile.set_shader_parameter("rainbow_mode",rainbow_pigment)
		tile.set_shader_parameter("contrast_mode",contrast)
		var tile_node:=Node3D.new()
		plinth.add_child(tile_node)
		tile_nodes.append(tile_node)
		tile_node.position.y=TILE_Y
		var mesh := _object(_round_box(Vector3(0.975,0.24,0.975),0.105),tile,Vector3.ZERO)
		mesh.reparent(tile_node,false)
		mats.append(tile)
		meshes.append(mesh)
		if pads.has(step):
			# A narrow navy keyline keeps the stop mark distinct on Ocean, Mint and Ice.
			var keyline:=_object(circle_keyline,ring_keyline,Vector3(0,.119,0))
			keyline.scale.y=.40
			keyline.reparent(tile_node,false)
			var turquoise:=_object(circle_a,ring_outer,Vector3(0,.122,0))
			turquoise.scale.y=.50
			turquoise.reparent(tile_node,false)
			var ivory:=_object(circle_b,ring_inner,Vector3(0,.122,0))
			ivory.scale.y=.55
			ivory.reparent(tile_node,false)
		for d in [Vector2i(0,-1),Vector2i(1,0),Vector2i(0,1),Vector2i(-1,0)]:
			if not grid.has(p+d):
				var z_axis: bool = d.x != 0
				var dims := Vector3(0.143,0.24,1.125) if z_axis else Vector3(1.125,0.24,0.143)
				var rim:=_object(_round_box(dims,0.066),edges,Vector3(d.x*0.529,0.11,d.y*0.529))
				rim.reparent(plinth,false)
		step += 1
	for wall in walls:
		var a:=int(wall[0])
		var b:=int(wall[1])
		var pa:=point(cells[a],0.)
		var pb:=point(cells[b],0.)
		var at:=(pb-pa)*.5
		at.y=.249
		var dims:=Vector3(.138,.25,1.034) if absf(at.x)>.1 else Vector3(1.034,.25,.138)
		var barrier:=_object(_round_box(dims,.063),edges,at)
		barrier.reparent(plinth_nodes[a],false)
	var sphere := SphereMesh.new()
	sphere.radius = BALL_RADIUS
	sphere.height = BALL_RADIUS*2
	sphere.radial_segments = 48
	sphere.rings = 24
	var pearl := ShaderMaterial.new()
	pearl.shader = PEARL_SHADER
	pearl.set_shader_parameter("pigment_reflection",_paint_tint())
	var contact := PlaneMesh.new()
	contact.size = Vector2(1.3,1.3)
	var contact_mat := ShaderMaterial.new()
	contact_mat.shader = load("res://assets/shadow.gdshader")
	contact_mat.set_shader_parameter("strength",0.66)
	trail_shadow = _object(contact,contact_mat,point(cells[active],SHADOW_Y))
	ball = _object(sphere,pearl,point(cells[active],BALL_Y))
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.near = 0.05
	camera.far = 60.0
	var aspect := size.x/maxf(size.y,1.0)
	# Outer rim extends .529 + .0715 beyond each outer tile center.
	var wide := right-left+1.202
	var depth := down-top+1.202
	if mode == "home":
		camera.size = maxf(2.17,wide/aspect*1.08)
		camera.position = Vector3(0,-0.0,0) + Vector3(3.1,5.3,8.0)
	elif mode == "settings":
		camera.size = 1.85
		camera.position = Vector3(2.8,6.5,6.3)
	else:
		# One orthographic fit. Only the tray and marble count, not the floor shadow.
		var tilt:=atan2(5.2,11.68)
		var projected_height:=depth*cos(tilt)+.86*sin(tilt)
		var desired_width:=minf(size.x-10.,369.)
		camera.size = maxf(wide*size.y/desired_width,projected_height/.94)
		camera.position = Vector3(0,11.7,5.2)
	space.add_child(camera)
	camera.look_at(Vector3(0,0.02,0),Vector3.UP)

func _has_coat(coat: Variant, index: int) -> bool:
	if coat is int:
		return index < 64 and (coat & (1 << index)) != 0
	if coat is Vector3i:
		@warning_ignore("integer_division")
		var lane:=index/30
		return lane<3 and (coat[lane] & (1 << (index%30))) != 0
	if coat is Array or coat is PackedByteArray or coat is PackedInt32Array or coat is PackedInt64Array:
		return index < coat.size() and bool(coat[index])
	return false

func _paint_tint() -> Vector3:
	if pigment.is_equal_approx(RASPBERRY):
		return Vector3(.74,.017,.091)
	return Vector3(pigment.r,pigment.g,pigment.b) * Vector3(.84,.84,.88)

func set_paint_color(srgb: Color, rainbow := false) -> void:
	pigment=srgb
	rainbow_pigment=rainbow
	var tint:=_paint_tint()
	for material in mats:
		material.set_shader_parameter("paint_tint",tint)
		material.set_shader_parameter("rainbow_mode",rainbow)
	if is_instance_valid(ball):
		ball.material_override.set_shader_parameter("pigment_reflection",tint)

func point(c: Array, height: float) -> Vector3:
	return Vector3(float(c[0])-origin.x,height,float(c[1])-origin.y)

func place(c: Array) -> void:
	ball.position = point(c,BALL_Y)
	trail_shadow.position = point(c,SHADOW_Y)

func paint(i: int, on: bool, animate := true) -> void:
	if paint_tweens.has(i): paint_tweens[i].kill()
	mats[i].set_shader_parameter("wet",false)
	var target := 1.0 if on else 0.0
	if not animate or reduced:
		mats[i].set_shader_parameter("filled",target)
		return
	var mat := mats[i]
	mat.set_shader_parameter("wet",false)
	var f := float(mat.get_shader_parameter("filled"))
	var tw:=create_tween()
	paint_tweens[i]=tw
	tw.tween_method(func(v: float): mat.set_shader_parameter("filled",v),f,target,0.17).set_trans(Tween.TRANS_SINE)

# Integrate a short acceleration ramp, a cruise, and a longer braking ramp.
# Translation, paint contact and orientation all use the very same distance.
func _travel_fraction(time: float) -> float:
	var t:=clampf(time,0.,1.)
	var brake_at:=1.-BRAKE_FRACTION
	var area:=1.-(ACCEL_FRACTION+BRAKE_FRACTION)*.5
	if t<ACCEL_FRACTION: return t*t/(2.*ACCEL_FRACTION*area)
	if t<=brake_at: return (t-ACCEL_FRACTION*.5)/area
	var remaining:=1.-t
	return 1.-remaining*remaining/(2.*BRAKE_FRACTION*area)

func _roll_pose(from: Vector3, target: Vector3, orientation: Quaternion, distance: float, axis: Vector3, t: float) -> void:
	ball.position=from.lerp(target,t)
	trail_shadow.position=Vector3(ball.position.x,SHADOW_Y,ball.position.z)
	if distance>0.00001:
		ball.quaternion=(Quaternion(axis,distance/BALL_RADIUS*t)*orientation).normalized()

func _crossed(index: int, callback: Callable) -> void:
	_crossing_offset=index
	callback.call(index)
	_crossing_offset=-1

func _lay_travel_paint(travel: float) -> void:
	for i in _rolling_paint:
		var offset: float=float(_rolling_paint[i][0])
		var deposited:=clampf(travel-offset-CROSS_AT,0.,1.)
		mats[i].set_shader_parameter("filled",deposited)

func roll_path(cells: Array, on_cross: Callable, final_slow := false) -> void:
	if cells.is_empty(): return
	if reduced:
		for i in range(cells.size()): on_cross.call(i)
		place(cells[-1])
		return
	_rolling_paint.clear()
	var from := ball.position
	var target := point(cells[-1],BALL_Y)
	var shift := target-from
	shift.y=0.
	var distance:=shift.length()
	var axis:=Vector3.UP.cross(shift.normalized())
	var orient:=ball.quaternion
	var step := [-1]
	var slide := create_tween()
	slide.tween_method(func(time: float):
		var t:=_travel_fraction(time)
		_roll_pose(from,target,orient,distance,axis,t)
		var cells_travelled:=t*float(cells.size())
		var hit:=mini(cells.size()-1,floori(cells_travelled-CROSS_AT))
		while step[0]<hit:
			step[0]+=1
			_crossed(step[0],on_cross)
		_lay_travel_paint(cells_travelled),
		0.0,1.0,minf(0.48,0.10+0.055*cells.size())+(0.10 if final_slow else 0.0))
	await slide.finished
	while step[0]<cells.size()-1:
		step[0]+=1
		_crossed(step[0],on_cross)
	for i in _rolling_paint:
		var final_tile: bool=_rolling_paint[i][1]
		var mat:=mats[i]
		var filled:=float(mat.get_shader_parameter("filled"))
		var direction: Vector2=mat.get_shader_parameter("paint_dir")
		if final_tile: _droplets(i,direction)
		_finish_wet_paint(i,filled,final_tile)
	_rolling_paint.clear()

func roll(c: Array, seconds: float) -> void:
	var dest := point(c,BALL_Y)
	var from := ball.position
	if reduced:
		place(c)
		return
	var shift:=dest-from
	shift.y=0.
	var distance:=shift.length()
	var axis:=Vector3.UP.cross(shift.normalized())
	var orientation:=ball.quaternion
	var tween:=create_tween()
	tween.tween_method(func(time: float):
		_roll_pose(from,dest,orientation,distance,axis,_travel_fraction(time)),
		0.0,1.0,seconds)
	await tween.finished

# Follow the actual point of contact, not a separate tile timer, while travelling.
# At rest the remaining wet margin on the final tile settles into the surface.
func wet_paint(i: int, direction: Vector2, final_tile: bool) -> void:
	if reduced:
		paint(i,true,false)
		return
	var mat:=mats[i]
	if paint_tweens.has(i): paint_tweens[i].kill()
	mat.set_shader_parameter("wet",true)
	mat.set_shader_parameter("paint_dir",direction)
	mat.set_shader_parameter("filled",0.)
	if _crossing_offset>=0:
		_rolling_paint[i]=[_crossing_offset,final_tile]
	else:
		_finish_wet_paint(i,0.,final_tile)
		if final_tile: _droplets(i,direction)

func _finish_wet_paint(i: int, from: float, final_tile: bool) -> void:
	var mat:=mats[i]
	if from>=.9999:
		mat.set_shader_parameter("filled",1.)
		mat.set_shader_parameter("wet",false)
		return
	var tw:=create_tween()
	paint_tweens[i]=tw
	tw.tween_method(func(v: float): mat.set_shader_parameter("filled",v),
		from,1.0,0.22 if final_tile else 0.095).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func(): mat.set_shader_parameter("wet",false))

func _droplets(i: int, direction: Vector2) -> void:
	var bead:=SphereMesh.new()
	bead.radius=.065;bead.height=.13;bead.radial_segments=12;bead.rings=8
	var mat:=_mat("#"+pigment.to_html(false),.17)
	var center:=point(coords[i],.27)
	for k in range(4):
		var side:=Vector2(-direction.y,direction.x)
		var vector: Vector2=-direction*(.32+.10*k)+side*(k-1.5)*.25
		var bead_mat:=mat
		if rainbow_pigment:
			bead_mat=_mat(["#f42b59","#ff8c3c","#25cc9e","#5a86ff"][k],.17)
		var node:=_object(bead,bead_mat,center)
		create_tween().tween_method(func(t: float):
			var raise:=.59*sin(PI*t/.65) if t<.65 else .145*sin(PI*(t-.65)/.35)
			node.position=center+Vector3(vector.x*t,raise,vector.y*t)
			node.scale=Vector3.ONE*(1.-smoothstep(.55,1.,t)),
			0.,1.,.35+k*.025)
		create_tween().tween_callback(node.queue_free).set_delay(.45)

# Breadth-first ordering follows the actual connected board, including cut-outs.
func ripple_from(last: int, resting: int) -> void:
	if reduced: return
	var dirs: Array[Vector2i]=[Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]
	var order: Array[int]=[last]
	var depth := {last:0}
	var lookup := {}
	for i in range(coords.size()):
		lookup[Vector2i(int(coords[i][0]),int(coords[i][1]))]=i
	var cursor:=0
	var limit:=1
	while cursor<order.size():
		var current:=order[cursor]
		cursor+=1
		var cell:=Vector2i(int(coords[current][0]),int(coords[current][1]))
		for d in dirs:
			var next: int=lookup.get(cell+d,-1)
			if next<0 or depth.has(next) or wall_neighbors.has(Vector2i(current,next)): continue
			depth[next]=int(depth[current])+1
			limit=maxi(limit,depth[next])
			order.append(next)
	ripple_tween=create_tween().set_parallel()
	for i in order:
		var wait:=float(depth[i])/limit*.28
		ripple_tween.tween_method(_ripple_tile.bind(i,resting),0.0,1.0,.22).set_delay(wait)
	await ripple_tween.finished

func stop_ripple(resting: int) -> void:
	if ripple_tween and ripple_tween.is_valid(): ripple_tween.kill()
	for i in range(tile_nodes.size()): _ripple_tile(1.,i,resting)

func _ripple_tile(t: float, i: int, resting: int) -> void:
	var pulse:=pow(sin(PI*t),1.7)
	var height:=pulse*.19
	tile_nodes[i].position.y=TILE_Y+height
	mats[i].set_shader_parameter("ripple",pulse)
	mats[i].set_shader_parameter("glaze",t)
	if i==resting:
		ball.position.y=BALL_Y+height
		trail_shadow.position.y=SHADOW_Y+height

func retract() -> void:
	if reduced: return
	var tw:=create_tween().set_parallel()
	for i in range(coords.size()):
		var wait:=float(i)/maxf(1.0,coords.size()-1.0)*.105
		var node:=plinth_nodes[i]
		tw.tween_property(node,"position:y",-.94,.135).set_delay(wait).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(node,"scale",Vector3.ONE*.08,.135).set_delay(wait)
	tw.tween_property(ball,"scale",Vector3.ONE*.05,.18)
	tw.tween_property(ball,"position:y",-1.0,.23).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(trail_shadow,"scale",Vector3.ONE*.01,.18)
	tw.tween_property(shadow,"scale",shadow.scale*.05,.23)
	await tw.finished

func assemble(start: int, landed: Callable) -> void:
	if reduced: return
	var tw:=create_tween().set_parallel()
	assembly_tween=tw
	for i in range(coords.size()):
		var wait:=.09*float(i)/maxf(1.0,coords.size()-1.0)
		var node:=plinth_nodes[i]
		node.position.y=-.78;node.scale=Vector3.ONE*.09
		tw.tween_property(node,"position:y",0.,.165).set_delay(wait).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(node,"scale",Vector3.ONE,.165).set_delay(wait).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	ball.position.y=BALL_Y+1.25
	trail_shadow.visible=false
	mats[start].set_shader_parameter("filled",0.0)
	var drop:=create_tween()
	assembly_drop=drop
	drop.tween_interval(.125)
	drop.tween_property(ball,"position:y",BALL_Y,.102).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	drop.tween_callback(func():
		trail_shadow.visible=true
		wet_paint(start,Vector2.DOWN,false)
		landed.call())
	drop.tween_property(ball,"position:y",BALL_Y+.16,.048).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	drop.tween_property(ball,"position:y",BALL_Y,.063).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await drop.finished
	assembly_drop=null
	assembly_tween=null

func finish_assembly(start: int) -> void:
	if not assembly_drop or not assembly_drop.is_valid(): return
	assembly_drop.kill()
	if assembly_tween and assembly_tween.is_valid(): assembly_tween.kill()
	assembly_drop=null
	assembly_tween=null
	for node in plinth_nodes:
		node.position.y=0.
		node.scale=Vector3.ONE
	ball.position.y=BALL_Y
	trail_shadow.visible=true
	mats[start].set_shader_parameter("filled",1.)

func _sun(degrees: Vector3,c: Color,energy: float) -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = degrees
	sun.light_color = c
	sun.light_energy = energy
	space.add_child(sun)

func _mat(hex: String, roughness: float) -> StandardMaterial3D:
	var result := StandardMaterial3D.new()
	result.albedo_color = Color(hex)
	result.roughness = roughness
	return result

func _object(mesh: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	node.position = pos
	space.add_child(node)
	return node

func _round_box(full: Vector3, radius: float) -> ArrayMesh:
	var key := str(full)+":"+str(radius)
	if cache.has(key): return cache[key]
	var h := full*0.5
	var core := h-Vector3.ONE*radius
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var normals := [Vector3.RIGHT,Vector3.LEFT,Vector3.UP,Vector3.DOWN,Vector3.BACK,Vector3.FORWARD]
	for normal in normals:
		var u: Vector3 = Vector3.RIGHT if absf(normal.x)<0.5 else Vector3.UP
		var v: Vector3 = normal.cross(u)
		var hu := h.dot(u.abs()); var hv := h.dot(v.abs())
		var hn := h.dot(normal.abs())
		var us := _samples(hu,radius); var vs := _samples(hv,radius)
		for a in range(us.size()-1):
			for b in range(vs.size()-1):
				for pair in [Vector2i(0,0),Vector2i(0,1),Vector2i(1,1),Vector2i(0,0),Vector2i(1,1),Vector2i(1,0)]:
					var p: Vector3 = normal*hn + u*us[a+pair.x] + v*vs[b+pair.y]
					var inner := p.clamp(-core,core)
					var norm := (p-inner).normalized()
					surface.set_normal(norm)
					surface.set_uv(Vector2((p.x+h.x)/full.x,(p.z+h.z)/full.z))
					surface.add_vertex(inner+norm*radius)
	var result := surface.commit()
	cache[key] = result
	return result

func _samples(h: float,r: float) -> PackedFloat32Array:
	return PackedFloat32Array([-h,-h+r*0.27,-h+r*0.66,-h+r,h-r,h-r*0.66,h-r*0.27,h])
