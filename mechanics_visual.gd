extends Node3D
const Puzzle = preload("res://puzzle.gd")

var portals := {}
var gates: Array[Dictionary] = []
var traps: Array[Dictionary] = []
var palette := {}

func build(board, level: Dictionary) -> void:
	for i in range(level.get("portals",[]).size()):
		var pair: Array=level.portals[i]
		for cell in pair:
			var tint: Color=[Color("#31d8ff"),Color("#dc95fc"),Color("#5bffb6"),Color("#ffba65")][i%4]
			var prop:=_node(board.point(board.coords[int(cell)],.22))
			_disc(prop,.398,.045,Vector3(0,.018,0),_material(Color("#103a64")))
			_disc(prop,.320,.045,Vector3(0,.041,0),_material(tint.darkened(.35),true))
			_ring(prop,.324,.378,.067,_material(tint,true))
			_spiral(prop,.080,_material(Color("#edfaff"),true))
			portals[int(cell)]=prop
	for gate in level.get("gates",[]):
		var a: Vector3=board.point(board.coords[int(gate.a)],0.)
		var b: Vector3=board.point(board.coords[int(gate.b)],0.)
		var gate_prop:=_node((a+b)*.5)
		if absf(a.x-b.x)>.1: gate_prop.rotation.y=PI*.5
		var gold:=_material(Color("#ffc44c"))
		var amber:=_material(Color("#af5a16"))
		for side in [-1.,1.]:
			var px: float=side*.435
			_box(gate_prop,Vector3(.16,.56,.155),Vector3(px,.49,0),amber)
			_box(gate_prop,Vector3(.175,.085,.18),Vector3(px,.276,0),gold)
			_sphere(gate_prop,.096,Vector3(px,.80,0),gold)
		var bars:=Node3D.new()
		gate_prop.add_child(bars)
		for i in range(5):
			var x:=float(i-2)*.146
			_box(bars,Vector3(.060,.55,.080),Vector3(x,.484,0),gold)
		_box(bars,Vector3(.78,.095,.085),Vector3(0,.75,0),gold)
		_box(bars,Vector3(.78,.08,.085),Vector3(0,.31,0),amber)
		_box(bars,Vector3(.245,.235,.155),Vector3(0,.53,0),amber)
		_sphere(bars,.041,Vector3(0,.567,.085),_material(Color("#583918")))
		_box(bars,Vector3(.042,.082,.016),Vector3(0,.522,.102),_material(Color("#583918")))
		var triggers: Array[Dictionary]=[]
		for kind in ["key","switch"]:
			var key_cell:=int(gate.get(kind,-1))
			if key_cell<0: continue
			var token:=_node(board.point(board.coords[key_cell],.225))
			if kind=="key":
				var key:=Node3D.new()
				token.add_child(key)
				key.rotation.y=-.35
				_ring(key,.109,.192,.16,gold)
				_box(key,Vector3(.37,.091,.113),Vector3(.25,.16,0.),gold)
				_box(key,Vector3(.09,.09,.155),Vector3(.38,.16,.078),gold)
				_box(key,Vector3(.071,.09,.105),Vector3(.22,.16,.054),amber)
			else:
				_box(token,Vector3(.72,.079,.72),Vector3(0,.035,0),amber)
				_disc(token,.265,.067,Vector3(0,.088,0),gold)
				_ring(token,.174,.205,.133,_material(Color("#ffeab1"),true))
			triggers.append({"cell":key_cell,"kind":kind,"node":token})
		gates.append({"bars":bars,"triggers":triggers,"open":false,"tween":null})
	for trap in level.get("traps",[]):
		var prop:=_node(board.point(board.coords[int(trap.cell)],.22))
		_box(prop,Vector3(.88,.078,.88),Vector3(0,.025,0),_material(Color("#543d2d")))
		_box(prop,Vector3(.74,.026,.74),Vector3(0,.074,0),_material(Color("#394356")))
		var strips: Array[MeshInstance3D]=[]
		for j in range(4):
			var z:=.398 if j<2 else -.398
			for k in range(4):
				var dims:=Vector3(.174,.020,.067)
				var p:=Vector3(-.29+float(k)*.194,.077,z)
				if j%2==1:
					dims=Vector3(.067,.020,.174)
					p=Vector3(z,.077,-.29+float(k)*.194)
				if (j+k)%2==0: strips.append(_box(prop,dims,p,_material(Color("#e6b33b"),true)))
		var spike_root:=Node3D.new()
		prop.add_child(spike_root)
		spike_root.position.y=.083
		for x in [-.21,.21]:
			for z in [-.21,.21]:
				var cone:=CylinderMesh.new()
				cone.top_radius=.003
				cone.bottom_radius=.112
				cone.height=.32
				cone.radial_segments=10
				_mesh(spike_root,cone,Vector3(x,.165,z),_material(Color("#4c5469")))
		var emblem:=Node3D.new()
		prop.add_child(emblem)
		_box(emblem,Vector3(.070,.025,.268),Vector3(0,.101,-.057),_material(Color("#ffeaa5"),true))
		_box(emblem,Vector3(.073,.026,.065),Vector3(0,.101,.130),_material(Color("#ffeaa5"),true))
		traps.append({"offset":int(trap.get("offset",0)),"spikes":spike_root,"symbol":emblem,"strips":strips,"phase":-1,"tween":null})

func update_state(state: Dictionary, animate: bool) -> void:
	var mask: Vector4i=state.get("mask",Vector4i.ZERO)
	for item in gates:
		var opened:=false
		for trigger in item.triggers:
			var painted:=Puzzle.contains(mask,int(trigger.cell))
			if trigger.kind=="key": trigger.node.visible=not painted
			elif painted: trigger.node.scale.y=.68
			else: trigger.node.scale.y=1.
			opened=opened or painted
		var bars: Node3D=item.bars
		if opened and not item.open and animate:
			_kill(item.tween)
			bars.show()
			var tw:=create_tween()
			item.tween=tw
			tw.tween_property(bars,"position:y",.94,.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
			tw.tween_callback(bars.hide)
		elif opened!=item.open:
			_kill(item.tween)
			bars.visible=not opened
			bars.position.y=.94 if opened else 0.
		item.open=opened
	for item in traps:
		var phase:=posmod(int(state.get("turn",0))+int(item.offset),3)
		if phase==int(item.phase): continue
		_kill(item.tween)
		var spikes: Node3D=item.spikes
		var colors: Array[Color]=[Color("#7bdab4"),Color("#ffbf30"),Color("#ff7447")]
		for strip in item.strips: strip.material_override=_material(colors[phase],true)
		item.symbol.visible=phase==1
		var height: float=[.035,.25,1.0][phase]
		var next:=Vector3(1.,height,1.)
		if animate and int(item.phase)!=-1:
			var tw:=create_tween()
			item.tween=tw
			tw.tween_property(spikes,"scale",next,.19).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		else: spikes.scale=next
		item.phase=phase

func portal_burst(at: Vector3) -> void:
	var fx:=_node(at+Vector3.UP*.145)
	_ring(fx,.37,.403,0.,_material(Color("#99eeff"),true))
	var tw:=create_tween()
	fx.scale=Vector3.ONE*.65
	tw.tween_property(fx,"scale",Vector3(1.42,.60,1.42),.18).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(fx.queue_free)

func _kill(tween: Tween) -> void:
	if tween and tween.is_valid(): tween.kill()

func _material(color: Color, glow := false) -> StandardMaterial3D:
	var key:=str(color)+str(glow)
	if palette.has(key): return palette[key]
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=color
	mat.roughness=.28
	if glow:
		mat.emission_enabled=true
		mat.emission=color
		mat.emission_energy_multiplier=.48
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	palette[key]=mat
	return mat

func _node(at: Vector3) -> Node3D:
	var child:=Node3D.new()
	add_child(child)
	child.position=at
	return child

func _mesh(parent: Node3D, source: Mesh, at: Vector3, mat: Material) -> MeshInstance3D:
	var prop:=MeshInstance3D.new()
	prop.mesh=source
	prop.material_override=mat
	prop.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(prop)
	prop.position=at
	return prop

func _disc(parent: Node3D, radius: float, height: float, at: Vector3, mat: Material) -> void:
	var mesh:=CylinderMesh.new()
	mesh.top_radius=radius
	mesh.bottom_radius=radius
	mesh.height=height
	mesh.radial_segments=30
	_mesh(parent,mesh,at,mat)

func _ring(parent: Node3D, inner: float, outer: float, y: float, mat: Material) -> void:
	var mesh:=TorusMesh.new()
	mesh.inner_radius=inner
	mesh.outer_radius=outer
	mesh.rings=32
	mesh.ring_segments=8
	_mesh(parent,mesh,Vector3(0,y,0),mat)

func _sphere(parent: Node3D, radius: float, at: Vector3, mat: Material) -> void:
	var mesh:=SphereMesh.new()
	mesh.radius=radius
	mesh.height=radius*2.
	mesh.radial_segments=16
	mesh.rings=8
	_mesh(parent,mesh,at,mat)

func _box(parent: Node3D, dims: Vector3, at: Vector3, mat: Material) -> MeshInstance3D:
	var mesh:=BoxMesh.new()
	mesh.size=dims
	return _mesh(parent,mesh,at,mat)

func _spiral(parent: Node3D, y: float, mat: StandardMaterial3D) -> void:
	var mesh:=ImmediateMesh.new()
	var white:=mat.duplicate() as StandardMaterial3D
	white.cull_mode=BaseMaterial3D.CULL_DISABLED
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP,white)
	for i in range(43):
		var t:=float(i)/42.
		var angle:=t*PI*3.25
		var r:=lerpf(.019,.255,t)
		var half_width:=lerpf(.026,.011,t)
		for radius in [r-half_width,r+half_width]:
			mesh.surface_add_vertex(Vector3(cos(angle)*radius,0,sin(angle)*radius))
	mesh.surface_end()
	_mesh(parent,mesh,Vector3(0,y,0),white)
