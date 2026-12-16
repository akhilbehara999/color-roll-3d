extends Node3D
## Procedural vinyl toy figures. Root is the middle of the tile at ground height.
## Facing and gait never move the root or participate in the puzzle rules.

const IDS := ["kai","nova","pip","bolt","moss"]
const PALETTES := {
	"kai": ["#df995d","#ff780b","#243047","#fa7617","#3c2119","#fff9e8"],
	"nova":["#9c5637","#ae33dd","#303039","#a845dc","#2c1818","#ffcf67"],
	"pip": ["#afd92c","#fffced","#11a6b1","#10a5b4","#8dbd25","#35dcfb"],
	"bolt":["#eef4fb","#eff4fb","#1b64bf","#2467c7","#173356","#ffbd18"],
	"moss":["#a8d08e","#80334e","#74533b","#7b492a","#285955","#cfb082"],
}
const LIMB := .186
const HIP_HEIGHT := .430
const EAR_EYES := "#281810"
const IVORY := "#fff6e4"
static var materials: Dictionary = {}
static var sphere_mesh: SphereMesh
static var cube_mesh: ArrayMesh

var avatar_id := "kai"
var body_root: Node3D
var torso: Node3D
var head: Node3D
var hips: Node3D
var pony: Node3D
var hood_motion: Node3D
var antennae: Array[Node3D] = []
var legs: Array[Node3D] = []
var knees: Array[Node3D] = []
var shoes: Array[Node3D] = []
var arms: Array[Node3D] = []
var elbows: Array[Node3D] = []
var eye_group: Array[Node3D] = []
var snout: Node3D
var facing_tween: Tween
var palette: Array = []

func setup(id: String) -> void:
	avatar_id=id.to_lower()
	if avatar_id not in IDS: avatar_id="kai"
	if is_instance_valid(body_root):
		remove_child(body_root)
		body_root.queue_free()
	legs.clear()
	knees.clear()
	shoes.clear()
	arms.clear()
	elbows.clear()
	eye_group.clear()
	antennae.clear()
	pony=null
	hood_motion=null
	palette=PALETTES[avatar_id]
	body_root=_joint(self,Vector3.ZERO)
	torso=_joint(body_root,Vector3(0,.505,0))
	hips=_joint(body_root,Vector3(0,HIP_HEIGHT,0))
	head=_joint(torso,Vector3(0,.365,.015))
	_body()
	_limb_geometry()
	_face_geometry()
	idle(0.,true)

func _ready() -> void:
	if not is_instance_valid(body_root): setup(avatar_id)

func _joint(parent: Node3D,p: Vector3) -> Node3D:
	var node:=Node3D.new()
	parent.add_child(node)
	node.position=p
	return node

func _material(hex: String,gloss: float,emits:=false) -> StandardMaterial3D:
	var key: String=hex+str(gloss)+str(emits)
	if materials.has(key): return materials[key]
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color(hex)
	mat.roughness=1.-gloss
	mat.metallic=.09 if avatar_id=="bolt" else .0
	if emits:
		mat.emission_enabled=true
		mat.emission=Color(hex)
		mat.emission_energy_multiplier=.56
	materials[key]=mat
	return mat

func _mesh(parent: Node3D,p: Vector3,r: Vector3,hex: String,gloss: float,block:=false,emits:=false) -> MeshInstance3D:
	if not sphere_mesh:
		sphere_mesh=SphereMesh.new()
		sphere_mesh.radius=.5
		sphere_mesh.height=1.
		sphere_mesh.radial_segments=18
		sphere_mesh.rings=10
	var node:=MeshInstance3D.new()
	node.mesh=_rounded_cube() if block else sphere_mesh
	node.material_override=_material(hex,gloss,emits)
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	node.position=p
	node.scale=r
	return node

func _rounded_cube() -> ArrayMesh:
	if cube_mesh: return cube_mesh
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N:=7
	var samples: Array[Array]=[]
	for a in N+1:
		var row: Array[Vector3]=[]
		for b in N+1: row.append(Vector3(float(a)/N-.5,float(b)/N-.5,.5))
		samples.append(row)
	for axis in range(3):
		for reverse in [false,true]:
			for i in N:
				for j in N:
					var quad: Array[Vector3]=[samples[i][j],samples[i+1][j],samples[i+1][j+1],samples[i][j+1]]
					for k: int in ([0,1,2,0,2,3] if reverse else [0,2,1,0,3,2]):
						var p: Vector3=quad[k]
						if reverse: p.z*=-1.
						if axis==1: p=Vector3(p.z,p.x,p.y)
						if axis==2: p=Vector3(p.y,p.z,p.x)
						var interior:=p.clamp(Vector3.ONE*-.335,Vector3.ONE*.335)
						var normal: Vector3=(p-interior).normalized()
						st.set_normal(normal)
						st.add_vertex(interior+normal*.165)
	cube_mesh=st.commit()
	return cube_mesh

func _line(parent: Node3D,a: Vector3,b: Vector3,thick: float,hex: String,gloss:=.34) -> void:
	var line:=_mesh(parent,(a+b)*.5,Vector3(thick,a.distance_to(b)+thick*.42,thick),hex,gloss)
	line.quaternion=Quaternion(Vector3.UP,(b-a).normalized())

func _body() -> void:
	var shell:=avatar_id in ["pip","bolt"]
	_mesh(torso,Vector3(0,.018,0),Vector3(.371,.32,.243),palette[1],.42,avatar_id=="bolt")
	_mesh(torso,Vector3(0,-.116,.006),Vector3(.31,.111,.23),palette[2],.3)
	_mesh(torso,Vector3(0,.176,0),Vector3(.154,.115,.142),palette[0],.47)
	if shell:
		_mesh(torso,Vector3(0,.043,.123),Vector3(.145,.14,.035),palette[2],.55)
		_mesh(torso,Vector3(0,.043,.146),Vector3(.085,.082,.024),"#49ecff",.78,false,true)
		_mesh(torso,Vector3(0,.043,.159),Vector3(.036,.04,.012),"#e7ffff",.72,false,true)
		if avatar_id=="bolt":
			for x in [-.058,.058]:
				_mesh(torso,Vector3(x,.07,-.124),Vector3(.033,.128,.025),"#25dcfc",.78,true,true)
			_mesh(torso,Vector3(0,-.03,-.111),Vector3(.153,.07,.029),"#4265a2",.4,true)
		else:
			_mesh(torso,Vector3(0,.026,-.127),Vector3(.15,.149,.04),"#15a3a9",.62)
			_mesh(torso,Vector3(0,.026,-.148),Vector3(.072,.07,.019),"#aafbfa",.64)
	else:
		var accent: String=palette[5]
		_line(torso,Vector3(0,.139,.113),Vector3(0,-.094,.116),.018,accent)
		_mesh(torso,Vector3(0,.087,.126),Vector3(.024,.037,.016),accent,.42)
		if avatar_id=="kai":
			hood_motion=_joint(torso,Vector3(0,.14,-.093))
			_mesh(hood_motion,Vector3(0,-.01,-.038),Vector3(.244,.193,.139),"#db5705",.37)
			_line(hood_motion,Vector3(-.077,.02,-.096),Vector3(0,-.072,-.102),.021,"#ff8a26")
			_line(hood_motion,Vector3(0,-.072,-.102),Vector3(.077,.02,-.096),.021,"#ff8a26")
			for side in [-1.,1.]:
				_line(torso,Vector3(side*.046,.109,.134),Vector3(side*.07,.025,.133),.013,IVORY)
			_mesh(torso,Vector3(0,-.056,.115),Vector3(.172,.078,.034),"#e95f0a",.36)
		elif avatar_id=="nova":
			_line(torso,Vector3(-.131,.066,-.099),Vector3(0,-.038,-.127),.024,"#db74f4")
			_line(torso,Vector3(0,-.038,-.127),Vector3(.131,.066,-.099),.024,"#db74f4")
		elif avatar_id=="moss":
			var patch:=_mesh(torso,Vector3(.057,-.012,-.119),Vector3(.115,.106,.026),"#bc8a72",.3,true)
			patch.rotation.z=-.19
			for y in [-.04,.0,.04]:
				_line(patch.get_parent(),Vector3(.02,y,-.137),Vector3(.041,y+.015,-.139),.011,"#47343f")

func _limb_geometry() -> void:
	var full_bottom:=avatar_id in ["nova","pip","bolt"]
	for side in [-1.,1.]:
		var leg:=_joint(hips,Vector3(side*.087,0,0))
		var knee:=_joint(leg,Vector3(0,-LIMB,0))
		var shoe:=_joint(knee,Vector3(0,-LIMB,0))
		legs.append(leg)
		knees.append(knee)
		shoes.append(shoe)
		_mesh(leg,Vector3(0,-.075,0),Vector3(.129,.207,.138),palette[2],.35)
		var shin: String=palette[2] if full_bottom else palette[0]
		_mesh(knee,Vector3(0,-.075,0),Vector3(.093,.199,.103),shin,.37)
		if avatar_id=="nova":
			_line(leg,Vector3(side*.064,-.024,.015),Vector3(side*.064,-.137,.015),.012,"#e9ccfa")
			_line(knee,Vector3(side*.048,-.021,.013),Vector3(side*.048,-.135,.013),.011,"#e9ccfa")
		elif avatar_id=="moss" and side>0.:
			_mesh(leg,Vector3(.012,-.071,.064),Vector3(.062,.057,.018),"#c48c60",.38,true)
		if avatar_id in ["bolt","pip"]:
			_mesh(knee,Vector3(0,-.004,.051),Vector3(.084,.076,.035),palette[3],.68,avatar_id=="bolt")
		var sole: String="#dcb68b" if avatar_id=="moss" else "#fff3de"
		_mesh(shoe,Vector3(0,-.04,.035),Vector3(.146,.044,.223),sole,.53)
		_mesh(shoe,Vector3(0,-.011,.043),Vector3(.141,.088,.208),palette[3],.65)
		_mesh(shoe,Vector3(0,-.018,.132),Vector3(.124,.061,.064),sole,.58)
		_mesh(shoe,Vector3(0,.016,-.046),Vector3(.112,.079,.071),palette[3],.46)
		for lace in [0,1]:
			_line(shoe,Vector3(-.027,.031,.049+lace*.02),Vector3(.027,.031,.049+lace*.02),.010,sole,.58)
		var arm:=_joint(torso,Vector3(side*.166,.105,0))
		var elbow:=_joint(arm,Vector3(0,-.13,0))
		arms.append(arm)
		elbows.append(elbow)
		_mesh(arm,Vector3(0,-.045,0),Vector3(.123,.153,.128),palette[1],.49)
		var hand: String=palette[3] if avatar_id in ["pip","bolt"] else palette[0]
		_mesh(elbow,Vector3(0,-.048,0),Vector3(.09,.138,.092),palette[3] if avatar_id in ["pip","bolt"] else palette[1],.52)
		_mesh(elbow,Vector3(0,-.108,.001),Vector3(.104,.1,.093),hand,.54)
		_mesh(elbow,Vector3(-side*.036,-.098,.034),Vector3(.048,.062,.048),hand,.52)

func _face_geometry() -> void:
	if avatar_id=="bolt":
		_bolt()
		return
	var alien:=avatar_id=="pip"
	var skin: String=palette[0]
	var head_size:=Vector3(.46,.416,.378) if alien else Vector3(.42,.414,.362)
	_mesh(head,Vector3.ZERO,head_size,skin,.54)
	_mesh(head,Vector3(0,-.113,.064),Vector3(.299,.167,.258),skin,.50)
	if alien:
		for side in [-1.,1.]:
			var antenna:=_joint(head,Vector3(side*.11,.168,-.018))
			antennae.append(antenna)
			_line(antenna,Vector3.ZERO,Vector3(side*.056,.153,0),.053,skin,.58)
			_mesh(antenna,Vector3(side*.057,.158,0),Vector3(.101,.097,.093),skin,.71)
	else:
		for side in [-1.,1.]:
			_mesh(head,Vector3(side*.196,-.039,.009),Vector3(.086,.115,.071),skin,.52)
			_mesh(head,Vector3(side*.221,-.038,.035),Vector3(.037,.062,.018),"#b36e60" if avatar_id!="moss" else "#7b9f71",.40)
		_hair()
		_mesh(head,Vector3(0,-.034,.185),Vector3(.072,.062,.067),skin,.5)
		for side in [-1.,1.]:
			_mesh(head,Vector3(side*.127,-.083,.15),Vector3(.065,.057,.04),"#da865f" if avatar_id=="kai" else ("#a76964" if avatar_id=="nova" else "#97bc77"),.5)
	_mouth()
	for side in [-1.,1.]:
		var socket:=_joint(head,Vector3(side*.098,.02,.151))
		socket.rotation.y=side*.29
		socket.rotation.z=side*.09 if alien else 0.
		eye_group.append(socket)
		if not alien:
			_mesh(socket,Vector3.ZERO,Vector3(.121,.128,.036),"#fff5df",.64)
			var brown: String="#633524" if avatar_id!="moss" else "#667c3b"
			_mesh(socket,Vector3(-side*.003,-.007,.020),Vector3(.076,.087,.026),brown,.71)
		_mesh(socket,Vector3(0.,-.006,.028),Vector3(.119,.153,.057) if alien else Vector3(.050,.065,.031),"#10181a" if alien else EAR_EYES,.82)
		_mesh(socket,Vector3(-.018,.025,.052 if alien else .044),Vector3(.026,.027,.011),"#fff9e9",.8)
		if not alien:
			_line(head,Vector3(side*.045,.097,.158),Vector3(side*.098,.114,.155),.023,palette[4])
			_line(head,Vector3(side*.098,.114,.155),Vector3(side*.143,.103,.139),.026,palette[4])
	if avatar_id=="moss":
		for i in 3:
			_line(head,Vector3(-.178+i*.024,.084+i*.018,.111),Vector3(-.166+i*.024,.067+i*.018,.145),.012,"#62594e")
		_line(head,Vector3(-.179,.071,.122),Vector3(-.112,.123,.144),.009,"#785846")

func _mouth() -> void:
	var alien:=avatar_id=="pip"
	var smile:=_mesh(head,Vector3(0,-.112,.185),Vector3(.155,.081,.039) if alien else Vector3(.143,.077,.045),"#461a26",.42)
	smile.rotation.z=-.09 if avatar_id=="moss" else .035
	if avatar_id=="moss":
		_mesh(head,Vector3(.018,-.102,.212),Vector3(.039,.037,.02),"#fff6dc",.58,true)
	elif not alien:
		_mesh(head,Vector3(0,-.096,.208),Vector3(.105,.024,.02),"#fff9df",.68)
	_mesh(head,Vector3(.018,-.134,.204),Vector3(.076,.025,.02),"#f4707c",.63)
	for side in [-1.,1.]:
		_mesh(head,Vector3(side*.062,-.099,.185),Vector3(.029,.029,.025),"#541e28",.39)

func _hair() -> void:
	var base: String=palette[4]
	_mesh(head,Vector3(0,.09,-.036),Vector3(.442,.314,.362),base,.47)
	if avatar_id=="nova":
		pony=_joint(head,Vector3(-.099,.151,-.181))
		_mesh(pony,Vector3(0,.072,-.042),Vector3(.126,.096,.127),"#ffd254",.75)
		for pair in [[-.07,.10,-.08],[.024,.117,-.113],[-.047,.059,-.156],[-.128,.065,-.13],[-.08,-.018,-.177],[-.143,-.035,-.127],[.0,-.029,-.169]]:
			_mesh(pony,Vector3(pair[0],pair[1],pair[2]),Vector3(.158,.179,.145),base if pair[0]<0. else "#432921",.65)
		for i in 7:
			var a:=float(i)*TAU/7.
			_mesh(head,Vector3(sin(a)*.16,.152+cos(a)*.02,cos(a)*.11),Vector3(.158,.127,.148),base if i%2==0 else "#483026",.58)
		_mesh(head,Vector3(-.168,.043,.11),Vector3(.063,.134,.091),"#402b22",.54).rotation.z=.41
		_mesh(head,Vector3(.212,-.083,.049),Vector3(.040,.039,.025),"#ffc64e",.68)
	else:
		for i in 6:
			var phase:=float(i)*.76
			var h:=.147+.064*sin(phase*.72)
			var x:=-.166+i*.062
			var width:=.144+(.03 if i==2 else 0.)
			var tint:=base if i%2==0 else ("#386a62" if avatar_id=="moss" else "#573326")
			var tuft:=_mesh(head,Vector3(x,h,.076+.045*sin(phase)),Vector3(width,.104,.197),tint,.55)
			tuft.rotation.z=-.38+.29*i
			tuft.rotation.x=-.23
		for side in [-1.,1.]:
			_mesh(head,Vector3(side*.187,.044,-.02),Vector3(.066,.135,.138),base,.46).rotation.z=side*.25
		if avatar_id=="moss":
			_mesh(head,Vector3(-.073,.235,.021),Vector3(.16,.09,.22),"#3c7772",.56).rotation.z=.32

func _bolt() -> void:
	_mesh(head,Vector3.ZERO,Vector3(.481,.384,.356),"#f5f6fa",.61,true)
	_mesh(head,Vector3(0,.172,-.041),Vector3(.105,.064,.245),"#2675e8",.67,true)
	_mesh(head,Vector3(0,.007,.162),Vector3(.403,.271,.108),"#1c3b5c",.69,true)
	_mesh(head,Vector3(0,.006,.204),Vector3(.352,.233,.048),"#152031",.83,true)
	for side in [-1.,1.]:
		_mesh(head,Vector3(side*.242,.004,-.011),Vector3(.102,.171,.147),"#345d9c",.64)
		_mesh(head,Vector3(side*.273,.005,-.014),Vector3(.075,.143,.138),"#ffc02e",.72)
		_mesh(head,Vector3(side*.301,.006,-.015),Vector3(.021,.1,.101),"#ffda5c",.63)
		var eye:=_joint(head,Vector3(side*.085,.043,.23))
		eye_group.append(eye)
		_line(eye,Vector3(-.03,-.012,0),Vector3(-.014,.016,.003),.022,"#5ff7ff",.66)
		_line(eye,Vector3(-.014,.016,.003),Vector3(.016,.016,.003),.021,"#58f0ff",.66)
		_line(eye,Vector3(.016,.016,.003),Vector3(.033,-.013,0),.022,"#59f9ff",.66)
		_mesh(eye,Vector3(.007,.015,.006),Vector3(.041,.017,.016),"#99faff",.74,false,true)
	_line(head,Vector3(-.042,-.045,.229),Vector3(0,-.064,.23),.018,"#68eeff",.67)
	_line(head,Vector3(0,-.064,.23),Vector3(.042,-.045,.229),.018,"#68eeff",.67)
	_mesh(head,Vector3(0,.004,-.182),Vector3(.202,.16,.03),"#3280e0",.51,true)
	for x in [-.045,.045]:
		_line(head,Vector3(x,.044,-.201),Vector3(x,-.04,-.2),.014,"#7cf8ff",.66)

func face(direction: Vector2,instant:=false,seconds:=.075) -> void:
	if not is_instance_valid(body_root) or direction.length_squared()<.001: return
	var target:=atan2(direction.x,direction.y)
	if facing_tween and facing_tween.is_valid(): facing_tween.kill()
	if instant or not is_inside_tree():
		body_root.rotation.y=target
	else:
		var actual:=body_root.rotation.y
		facing_tween=create_tween().bind_node(self)
		facing_tween.tween_method(func(v: float): body_root.rotation.y=lerp_angle(actual,target,v),0.,1.,clampf(seconds,.022,.075)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _feet_pose(index: int,foot_y: float,foot_z: float,tilt: float) -> void:
	var dy:=foot_y-hips.position.y
	var radius:=clampf(Vector2(dy,foot_z).length(),.015,2.*LIMB-.001)
	var bend:=acos(clampf(radius/(2.*LIMB),-.99,.999))
	var direction:=atan2(-foot_z,-dy)
	legs[index].rotation.x=direction-bend
	knees[index].rotation.x=2.*bend
	shoes[index].rotation.x=tilt-direction-bend

func stride(distance: float,strength:=1.0) -> void:
	if not is_instance_valid(body_root): return
	var drive:=clampf(strength,0.,1.)
	var phase:=fposmod(distance*.5,1.)
	var wave:=sin(phase*TAU)
	var lift_mult:=.85 if avatar_id=="nova" else (1.40 if avatar_id=="pip" else (1.03 if avatar_id=="bolt" else 1.))
	torso.rotation.x=drive*(.17 if avatar_id=="kai" else .12)
	torso.rotation.y=.15*wave*drive
	torso.rotation.z=.06*wave*drive
	torso.position.y=.505+(maxf(0.,sin(phase*TAU*2.))*.057*lift_mult-.019)*drive
	head.rotation=Vector3(-torso.rotation.x*.46,-.43*torso.rotation.y,.05*wave*drive if avatar_id=="moss" else .0)
	var hip_y:=lerpf(HIP_HEIGHT,.356+(torso.position.y-.505)*.23,drive)
	var targets: Array[Vector3]=[]
	for i in range(2):
		var step:=fposmod(phase+i*.5,1.)
		var contact:=.262
		match avatar_id:
			"nova": contact=.244
			"pip": contact=.213
			"bolt": contact=.251
			"moss": contact=.29 if i==0 else .231
		# Phase covers two tiles. Matching amplitude to the contact fraction
		# cancels translation exactly during a full-strength stance.
		var z:=0.
		var y:=.066
		var roll:=0.
		if step<contact:
			z=contact-2.*step
		else:
			var p:=(step-contact)/(1.-contact)
			z=lerpf(-contact,contact,smoothstep(0.,1.,p))
			var swing_height:=.145 if avatar_id=="pip" else (.093 if avatar_id=="bolt" else .123)
			y+=sin(p*PI)*swing_height*drive
			roll=-sin(p*TAU)*.21*drive
		z*=drive
		hip_y=minf(hip_y,y+sqrt(maxf(.008,pow(2.*LIMB-.002,2.)-z*z)))
		targets.append(Vector3(y,z,roll))
		var counter: float=sin(step*TAU+PI*.2)
		arms[i].rotation.x=counter*.79*drive-(.45 if avatar_id=="moss" else .13)
		arms[i].rotation.z=-.15 if i==0 else .15
		elbows[i].rotation.x=-.48-maxf(0.,-counter)*.64*drive
	hips.position.y=hip_y
	for i in range(2): _feet_pose(i,targets[i].x,targets[i].y,targets[i].z)
	_secondary(distance*TAU,drive)
	_blink(1.)

func _secondary(t: float,strength: float) -> void:
	if is_instance_valid(pony):
		pony.rotation.x=-.25*strength+.21*sin(t)*strength
		pony.rotation.z=.28*cos(t)*strength
	if is_instance_valid(hood_motion): hood_motion.rotation.x=.17*sin(t)*strength
	for i in range(antennae.size()):
		antennae[i].rotation.z=.24*sin(t+i*.6)*strength
		antennae[i].rotation.x=-.15*strength+.22*cos(t+i*.5)*strength

func _blink(value: float) -> void:
	for eye in eye_group: eye.scale.y=value

func idle(clock: float,reduced:=false) -> void:
	stride(0.,0.)
	if not is_instance_valid(body_root): return
	if reduced: return
	var breath:=sin(clock*3.)*.008
	torso.position.y=.505+breath
	head.rotation.z=.035*sin(clock*1.7)
	_secondary(clock*4.,.37)
	_blink(.10+smoothstep(0.,.14,absf(fposmod(clock+2.7,3.7)-1.0))*.90)

func celebrate(progress: float,reduced:=false) -> void:
	idle(0.,true)
	if not is_instance_valid(body_root): return
	if reduced:
		head.rotation.z=.11
		arms[1].rotation.x=-1.06
		return
	var cheer:=sin(clampf(progress,0.,1.)*PI)
	var hops:=2. if avatar_id=="pip" else 1.
	var bounce:=absf(sin(clampf(progress,0.,1.)*PI*hops))*.13
	torso.position.y=.505+bounce
	hips.position.y=HIP_HEIGHT+bounce
	for i in range(2): _feet_pose(i,.066+bounce,0.,0.)
	match avatar_id:
		"kai":
			arms[1].rotation.x=-1.55*cheer
			elbows[1].rotation.x=-1.15*cheer
		"nova":
			arms[0].rotation.x=-1.73*cheer
			arms[0].rotation.z=-.36*cheer
			head.rotation.z=.13*cheer
		"pip":
			_blink(1.-.87*pow(absf(sin(progress*PI*2.)),13.))
			arms[0].rotation.z=-.58*cheer
			arms[1].rotation.z=.58*cheer
		"bolt":
			arms[1].rotation.z=.69*cheer
			arms[1].rotation.x=-1.15*cheer
			elbows[1].rotation.x=-1.45*cheer
		_:
			arms[0].rotation.x=-1.91*cheer
			arms[1].rotation.x=-1.77*cheer
			head.rotation.z=.28*cheer
	_secondary(progress*TAU*2.,cheer)
