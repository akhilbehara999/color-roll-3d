extends TextureRect
const TILE_SHADER = preload("res://assets/tile.gdshader")
const PEARL_SHADER = preload("res://assets/pearl.gdshader")
const MechanicsVisual = preload("res://mechanics_visual.gd")
var mechanics_visual: Node3D
var sv: SubViewport
var space: Node3D
var camera: Camera3D
var _wide_board := false
var _board_width := 0.
var _projected_height := 0.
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
var runner: Node3D
var character_id := "pearl"
var _runner_facing := Vector2.DOWN
var _runner_distance := 0.
var _runner_last_strength := 0.
var _runner_running := false
var _runner_idle_clock := 0.
var _runner_anim: Tween
var _blocked_reaction: Tween
var _reaction_anchor := Vector3.ZERO
var _reaction_scale := Vector3.ONE
var _speck_meshes: Array[MeshInstance3D] = []
var _speck_timers := PackedFloat32Array()
var _speck_material: StandardMaterial3D
var _speck_next := 0
var _foot_contact := -1

const RUNNER_SCRIPT := "res://runner_rig.gd"
const RUNNERS := ["kai","nova","pip","bolt","moss"]
const SPECK_COUNT := 5
const SPECK_TIME := .145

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
	visibility_changed.connect(_sync_visibility)
	_fit()
	_sync_visibility()

func _fit() -> void:
	if is_instance_valid(sv):
		var ratio:=minf(1.20,sqrt(1100000./maxf(1.,size.x*size.y))) if _wide_board else 1.4
		sv.size = Vector2i(maxi(2,roundi(size.x*ratio)),maxi(2,roundi(size.y*ratio)))
		if _wide_board and is_instance_valid(camera):
			camera.size = _landscape_camera_span()

func _landscape_camera_span() -> float:
	return maxf(_board_width*size.y/maxf(1.,size.x-34.),_projected_height/.94)

func build(cells: Array, pads: Array, active: int, coat: Variant, contrast: bool, mode := "game", walls: Array = [], paint_color: Color = RASPBERRY, rainbow := false, appearance := "pearl") -> void:
	_wide_board=mode=="desktop"
	_cancel_runner_animation()
	runner=null
	_speck_meshes.clear()
	_speck_timers.clear()
	_speck_material=null
	_runner_facing=Vector2.DOWN
	_runner_distance=0.
	_runner_running=false
	_runner_idle_clock=0.
	if is_instance_valid(space): space.free()
	mechanics_visual=null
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
		var desired_width:=clampf(size.x-10.,1.,369.)
		_board_width=wide
		_projected_height=projected_height
		camera.size = _landscape_camera_span() if _wide_board else maxf(wide*size.y/desired_width,projected_height/.94)
		camera.position = Vector3(0,11.7,5.2)
	space.add_child(camera)
	camera.look_at(Vector3(0,0.02,0),Vector3.UP)
	if _wide_board: _fit()
	set_character(appearance)

func _sync_visibility() -> void:
	if not is_instance_valid(sv): return
	var onscreen:=is_visible_in_tree()
	sv.render_target_update_mode=SubViewport.UPDATE_ALWAYS if onscreen else SubViewport.UPDATE_DISABLED
	set_process(onscreen and is_instance_valid(runner))

func _process(delta: float) -> void:
	if not is_instance_valid(runner): return
	if not _runner_running and not (_runner_anim and _runner_anim.is_running()) and not is_instance_valid(_blocked_reaction):
		_runner_idle_clock+=delta
		runner.call("idle",_runner_idle_clock,reduced)
	for i in range(_speck_timers.size()):
		if _speck_timers[i]<=0.: continue
		_speck_timers[i]=maxf(0.,_speck_timers[i]-delta)
		_speck_meshes[i].visible=_speck_timers[i]>0.
		_speck_meshes[i].scale=Vector3.ONE*(.2+.8*(_speck_timers[i]/SPECK_TIME))

func _cancel_runner_animation() -> void:
	if _runner_anim and _runner_anim.is_valid(): _runner_anim.kill()
	_runner_anim=null

func set_character(id: String) -> void:
	var safe:=id.strip_edges().to_lower()
	if not RUNNERS.has(safe): safe="pearl"
	if not is_instance_valid(ball) or not is_instance_valid(space): return
	# Re-equipping the same runner keeps its current heading without recreating nodes.
	if safe==character_id and is_instance_valid(runner): return
	_clear_blocked_reaction()
	_cancel_runner_animation()
	clear_character_particles()
	if is_instance_valid(runner):
		runner.hide()
		runner.queue_free()
	runner=null
	character_id="pearl"
	ball.show()
	_runner_running=false
	if safe!="pearl" and ResourceLoader.exists(RUNNER_SCRIPT):
		var script: Script=load(RUNNER_SCRIPT)
		runner=script.new()
		space.add_child(runner)
		runner.call("setup",safe)
		runner.call("face",_runner_facing,true)
		runner.call("idle",0.,reduced)
		character_id=safe
		_sync_runner_position()
		ball.hide()
	_sync_visibility()

# Only the actor's visual pose changes. Cancel before reading ball.position for a move.
func react_to_blocked_swipe(direction: Vector2i, lost_heart: bool, reduced_motion: bool) -> void:
	_clear_blocked_reaction()
	if reduced or reduced_motion or not is_instance_valid(ball) or direction==Vector2i.ZERO: return
	_cancel_runner_animation()
	trail_shadow.scale=Vector3.ONE
	_reaction_anchor=ball.position
	_reaction_scale=ball.scale
	var toward:=Vector3(direction.x,0.,direction.y).normalized()
	var first:=.08 if lost_heart else .11
	var retreat:=-.105 if lost_heart else -.025
	_blocked_reaction=create_tween()
	_blocked_reaction.tween_method(_pose_blocked_reaction.bind(toward,lost_heart),Vector2.ZERO,Vector2(first,1.),.07).set_trans(Tween.TRANS_SINE)
	_blocked_reaction.tween_method(_pose_blocked_reaction.bind(toward,lost_heart),Vector2(first,1.),Vector2(retreat,.85 if lost_heart else .30),.10 if lost_heart else .06).set_trans(Tween.TRANS_SINE)
	_blocked_reaction.tween_method(_pose_blocked_reaction.bind(toward,lost_heart),Vector2(retreat,.85 if lost_heart else .30),Vector2.ZERO,.19 if lost_heart else .10).set_trans(Tween.TRANS_SINE)
	_blocked_reaction.tween_callback(_finish_blocked_reaction)

func _pose_blocked_reaction(pose: Vector2, toward: Vector3, lost_heart: bool) -> void:
	ball.position=_reaction_anchor+toward*pose.x
	if is_instance_valid(runner):
		_sync_runner_position()
		runner.call("blocked_pose",pose.y,lost_heart)
	else:
		var squash: float=pose.y*(.16 if lost_heart else .075)
		ball.scale=_reaction_scale*Vector3(1.+squash*.5,1.-squash,1.+squash*.5)
		ball.position.y-=BALL_RADIUS*squash
	trail_shadow.position=Vector3(ball.position.x,SHADOW_Y,ball.position.z)

func _clear_blocked_reaction() -> void:
	if not is_instance_valid(_blocked_reaction): return
	if _blocked_reaction.is_valid(): _blocked_reaction.kill()
	_finish_blocked_reaction()

func _finish_blocked_reaction() -> void:
	_blocked_reaction=null
	ball.position=_reaction_anchor
	ball.scale=_reaction_scale
	trail_shadow.position=Vector3(ball.position.x,SHADOW_Y,ball.position.z)
	_sync_runner_position()
	if is_instance_valid(runner): runner.call("idle",0.,true)

func get_character_facing() -> Vector2:
	return _runner_facing

func set_character_facing(direction: Vector2) -> void:
	if not direction.is_finite() or direction.length_squared()<.001: return
	_runner_facing=direction.normalized()
	if is_instance_valid(runner): runner.call("face",_runner_facing,true)

func _sync_runner_position() -> void:
	if is_instance_valid(runner) and is_instance_valid(ball):
		runner.position=ball.position-Vector3.UP*BALL_RADIUS

func _begin_runner_travel(shift: Vector3, backwards: bool, seconds: float) -> void:
	_cancel_runner_animation()
	trail_shadow.scale=Vector3.ONE
	if backwards:
		clear_character_particles()
	elif shift.length_squared()>.00001:
		_runner_facing=Vector2(shift.x,shift.z).normalized()
		if is_instance_valid(runner):
			runner.call("face",_runner_facing,reduced,minf(.075,seconds*.25))
	_runner_running=is_instance_valid(runner)
	_runner_last_strength=0.
	_foot_contact=-1

func _stride_runner(distance: float, travelled: float, backwards: bool) -> void:
	if not _runner_running or not is_instance_valid(runner): return
	var progress:=travelled/maxf(distance,.001)
	# The final step compresses to land precisely where the existing swipe stops.
	var shorten:=1.-.32*smoothstep(.80,1.,progress)
	_runner_last_strength=shorten
	var signed_distance:=_runner_distance+travelled*(-1. if backwards else 1.)
	runner.call("stride",signed_distance,_runner_last_strength)
	var flight:=sin(PI*fposmod(signed_distance,1.))
	var soft:=1.+.13*flight*(1.-smoothstep(.8,1.,progress))
	trail_shadow.scale=Vector3(soft,1.,soft)
	var contact:=floori(absf(signed_distance)+.12)
	if not backwards and contact!=_foot_contact and travelled>.13:
		_foot_contact=contact
		_emit_shoe_speck(contact)

func _finish_runner_travel(distance: float, backwards: bool) -> void:
	_runner_running=false
	_runner_distance+=distance*(-1. if backwards else 1.)
	if not is_instance_valid(runner): return
	if reduced:
		runner.call("idle",0.,true)
		return
	var from_strength:=_runner_last_strength
	_runner_anim=create_tween()
	_runner_anim.tween_method(func(t: float):
		if is_instance_valid(runner):
			runner.call("stride",_runner_distance,lerpf(from_strength,0.,t))
			trail_shadow.scale=Vector3.ONE*(1.-.08*sin(t*PI)),
		0.,1.,.10).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_runner_anim.tween_callback(func(): trail_shadow.scale=Vector3.ONE)

func _emit_shoe_speck(contact: int) -> void:
	if reduced or not is_visible_in_tree(): return
	if _speck_meshes.is_empty():
		_speck_material=_mat("#"+pigment.to_html(false),.19)
		var tiny:=SphereMesh.new()
		tiny.radius=.053
		tiny.height=.05
		tiny.radial_segments=8
		tiny.rings=4
		for i in range(SPECK_COUNT):
			var item:=_object(tiny,_speck_material,Vector3.ZERO)
			item.hide()
			_speck_meshes.append(item)
			_speck_timers.append(0.)
	_speck_material.albedo_color=pigment
	var node:=_speck_meshes[_speck_next]
	var side:=Vector2(-_runner_facing.y,_runner_facing.x)*(.13 if contact%2==0 else -.13)
	var behind:=side-_runner_facing*.11
	node.position=Vector3(runner.position.x+behind.x,SHADOW_Y+.022,runner.position.z+behind.y)
	node.scale=Vector3(1.2,.47,.91)
	node.show()
	_speck_timers[_speck_next]=SPECK_TIME
	_speck_next=(_speck_next+1)%SPECK_COUNT

func clear_character_particles() -> void:
	for i in range(_speck_meshes.size()):
		if is_instance_valid(_speck_meshes[i]): _speck_meshes[i].hide()
		_speck_timers[i]=0.

func character_victory() -> void:
	if not is_instance_valid(runner): return
	_cancel_runner_animation()
	clear_character_particles()
	runner.call("face",Vector2.DOWN,true)
	if reduced:
		runner.call("celebrate",.54,true)
		return
	_runner_anim=create_tween()
	_runner_anim.tween_method(func(t: float):
		if is_instance_valid(runner): runner.call("celebrate",t,false),0.,1.,.72)

func _has_coat(coat: Variant, index: int) -> bool:
	if coat is int:
		return index < 64 and (coat & (1 << index)) != 0
	if coat is Vector3i or coat is Vector4i:
		@warning_ignore("integer_division")
		var lane:=index/30
		return lane<(4 if coat is Vector4i else 3) and (coat[lane] & (1 << (index%30))) != 0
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
	_clear_blocked_reaction()
	ball.position = point(c,BALL_Y)
	trail_shadow.position = point(c,SHADOW_Y)
	_sync_runner_position()

# The rules engine owns all mechanics state. This layer only renders it.
func set_mechanics(level: Dictionary, state: Dictionary) -> void:
	if not is_instance_valid(space): return
	if not is_instance_valid(mechanics_visual):
		if level.get("portals",[]).is_empty() and level.get("gates",[]).is_empty() and level.get("traps",[]).is_empty(): return
		mechanics_visual=MechanicsVisual.new()
		space.add_child(mechanics_visual)
		mechanics_visual.call("build",self,level)
		mechanics_visual.call("update_state",state,false)
	else:
		mechanics_visual.call("update_state",state,not reduced)

func animate_teleport(from_cell: Array, to_cell: Array) -> void:
	_clear_blocked_reaction()
	if reduced:
		place(to_cell)
		return
	_cancel_runner_animation()
	var actor: Node3D=runner if is_instance_valid(runner) else ball
	var normal:=actor.scale
	if is_instance_valid(mechanics_visual): mechanics_visual.call("portal_burst",point(from_cell,.21))
	var fade:=create_tween()
	fade.tween_property(actor,"scale",normal*Vector3(.37,.64,.37),.09).set_trans(Tween.TRANS_SINE)
	await fade.finished
	place(to_cell)
	if is_instance_valid(mechanics_visual): mechanics_visual.call("portal_burst",point(to_cell,.21))
	var reveal:=create_tween()
	reveal.tween_property(actor,"scale",normal,.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await reveal.finished
	actor.scale=normal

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
	_sync_runner_position()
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
	_clear_blocked_reaction()
	var from := ball.position
	var target := point(cells[-1],BALL_Y)
	var shift := target-from
	shift.y=0.
	var distance:=shift.length()
	var seconds:=minf(.48,.10+.055*cells.size())+(.10 if final_slow else 0.)
	_begin_runner_travel(shift,false,seconds)
	if reduced:
		for i in range(cells.size()): on_cross.call(i)
		place(cells[-1])
		_finish_runner_travel(distance,false)
		return
	_rolling_paint.clear()
	var axis:=Vector3.UP.cross(shift.normalized())
	var orient:=ball.quaternion
	var step := [-1]
	var slide := create_tween()
	slide.tween_method(func(time: float):
		var t:=_travel_fraction(time)
		_roll_pose(from,target,orient,distance,axis,t)
		_stride_runner(distance,distance*t,false)
		var cells_travelled:=t*float(cells.size())
		var hit:=mini(cells.size()-1,floori(cells_travelled-CROSS_AT))
		while step[0]<hit:
			step[0]+=1
			_crossed(step[0],on_cross)
		_lay_travel_paint(cells_travelled),
		0.0,1.0,seconds)
	await slide.finished
	_finish_runner_travel(distance,false)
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
	_clear_blocked_reaction()
	var dest := point(c,BALL_Y)
	var from := ball.position
	var shift:=dest-from
	shift.y=0.
	var distance:=shift.length()
	_begin_runner_travel(shift,true,seconds)
	if reduced:
		place(c)
		_finish_runner_travel(distance,true)
		return
	var axis:=Vector3.UP.cross(shift.normalized())
	var orientation:=ball.quaternion
	var tween:=create_tween()
	tween.tween_method(func(time: float):
		var t:=_travel_fraction(time)
		_roll_pose(from,dest,orientation,distance,axis,t)
		_stride_runner(distance,distance*t,true),
		0.0,1.0,seconds)
	await tween.finished
	_finish_runner_travel(distance,true)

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
		_sync_runner_position()

func retract() -> void:
	_clear_blocked_reaction()
	if reduced: return
	_cancel_runner_animation()
	clear_character_particles()
	var tw:=create_tween().set_parallel()
	for i in range(coords.size()):
		var wait:=float(i)/maxf(1.0,coords.size()-1.0)*.105
		var node:=plinth_nodes[i]
		tw.tween_property(node,"position:y",-.94,.135).set_delay(wait).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(node,"scale",Vector3.ONE*.08,.135).set_delay(wait)
	tw.tween_property(ball,"scale",Vector3.ONE*.05,.18)
	tw.tween_property(ball,"position:y",-1.0,.23).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if is_instance_valid(runner):
		tw.tween_property(runner,"scale",Vector3.ONE*.05,.18)
		tw.tween_property(runner,"position:y",-1.0-BALL_RADIUS,.23).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(trail_shadow,"scale",Vector3.ONE*.01,.18)
	tw.tween_property(shadow,"scale",shadow.scale*.05,.23)
	await tw.finished

func assemble(start: int, landed: Callable) -> void:
	_clear_blocked_reaction()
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
	_sync_runner_position()
	trail_shadow.visible=false
	mats[start].set_shader_parameter("filled",0.0)
	var drop:=create_tween()
	assembly_drop=drop
	drop.tween_interval(.125)
	drop.tween_method(_drop_actor,ball.position.y,BALL_Y,.102).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	drop.tween_callback(func():
		trail_shadow.visible=true
		wet_paint(start,Vector2.DOWN,false)
		landed.call())
	drop.tween_method(_drop_actor,BALL_Y,BALL_Y+.16,.048).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	drop.tween_method(_drop_actor,BALL_Y+.16,BALL_Y,.063).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await drop.finished
	assembly_drop=null
	assembly_tween=null

func _drop_actor(y: float) -> void:
	ball.position.y=y
	_sync_runner_position()

func finish_assembly(start: int) -> void:
	if not assembly_drop or not assembly_drop.is_valid(): return
	assembly_drop.kill()
	if assembly_tween and assembly_tween.is_valid(): assembly_tween.kill()
	assembly_drop=null
	assembly_tween=null
	for node in plinth_nodes:
		node.position.y=0.
		node.scale=Vector3.ONE
	_drop_actor(BALL_Y)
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
