extends TextureRect
## Shared transparent stage for the chapter cameo and the six-avatar finale.
var ids: Array[String]=[]
var actors: Array[Node3D]=[]
var reduced:=false
var viewport_3d: SubViewport
var elapsed:=0.0

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode=TextureRect.STRETCH_SCALE
	viewport_3d=SubViewport.new()
	viewport_3d.size=Vector2i(maxi(2,roundi(size.x*1.6)),maxi(2,roundi(size.y*1.6)))
	viewport_3d.transparent_bg=true
	viewport_3d.own_world_3d=true
	viewport_3d.msaa_3d=Viewport.MSAA_2X
	viewport_3d.render_target_update_mode=SubViewport.UPDATE_WHEN_VISIBLE
	add_child(viewport_3d)
	texture=viewport_3d.get_texture()
	var scene:=Node3D.new()
	viewport_3d.add_child(scene)
	var world:=WorldEnvironment.new()
	world.environment=Environment.new()
	world.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color=Color("#fff7e7")
	world.environment.ambient_light_energy=.67
	scene.add_child(world)
	var sun:=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-36,-30,0)
	sun.light_color=Color("#fff1d9")
	sun.light_energy=1.27
	scene.add_child(sun)
	var rim:=DirectionalLight3D.new()
	rim.rotation_degrees=Vector3(-36,140,0)
	rim.light_color=Color("#b9d2ff")
	rim.light_energy=.38
	scene.add_child(rim)
	var camera:=Camera3D.new()
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=maxf(1.60,(float(ids.size()-1)*1.32+1.18)/(size.x/maxf(1.,size.y))) if ids.size()>1 else 1.49
	camera.position=Vector3(0,1.27,4.30)
	scene.add_child(camera)
	camera.look_at(Vector3(0,.55,0),Vector3.UP)
	camera.current=true
	var rig: Script=load("res://runner_rig.gd") if ResourceLoader.exists("res://runner_rig.gd") else null
	for i in range(ids.size()):
		var who:=ids[i]
		if who=="pearl":
			var marble:=MeshInstance3D.new()
			var body:=SphereMesh.new()
			body.radius=.43
			body.height=.86
			marble.mesh=body
			marble.material_override=ShaderMaterial.new()
			marble.material_override.shader=preload("res://assets/pearl.gdshader")
			scene.add_child(marble)
			marble.position=Vector3((float(i)-(ids.size()-1)*.5)*1.32,.43,0)
			actors.append(marble)
		elif rig:
			var actor: Node3D=rig.new()
			scene.add_child(actor)
			actor.call("setup",who)
			actor.position.x=(float(i)-(ids.size()-1)*.5)*1.32
			actor.call("face",Vector2.RIGHT if ids.size()==1 else Vector2.DOWN,true)
			actors.append(actor)
	set_process(ids.size()>1 and not reduced)

func run_distance(distance: float,strength:=1.0) -> void:
	if actors.is_empty() or not actors[0].has_method("stride"): return
	actors[0].call("stride",distance,strength)

func _process(delta: float) -> void:
	elapsed+=delta
	for i in range(actors.size()):
		var actor:=actors[i]
		if actor.has_method("celebrate"):
			var cycle:=fposmod(elapsed+.07*i,1.95)
			if elapsed<2.65 and cycle<.94: actor.call("celebrate",cycle/.94,false)
			else: actor.call("idle",cycle,false)
		else: actor.rotation.z=.13*sin(elapsed*5.)
