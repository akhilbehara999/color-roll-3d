extends Node3D
## Procedural vinyl toy figures. Root is the middle of the tile at ground height.
## Facing and gait never move the root or participate in the puzzle rules.

const SCULPT_SHADER=preload("res://runner_surface.gdshader")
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
static var sculpts: Dictionary={}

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
var sleeve_skins: Array[MeshInstance3D]=[]
var leg_skins: Array[MeshInstance3D]=[]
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
	sleeve_skins.clear()
	leg_skins.clear()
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

# Each ring is (world axis, half-width, half-depth, depth-center). A cubic loft
# makes a continuous hand, jacket, boot or face rather than stacked primitives.
func _sculpt(parent: Node3D,key: String,p: Vector3,rings: Array,hex: String,fabric:=.0,rough:=.46,bend:=false,length:=.13,minor_ink:="",division:=-.11,foot_axis:=false)->MeshInstance3D:
	var node:=MeshInstance3D.new()
	node.mesh=_loft_mesh(key,rings,foot_axis)
	var mat:=ShaderMaterial.new()
	mat.shader=SCULPT_SHADER
	mat.set_shader_parameter("base_ink",Color(hex))
	mat.set_shader_parameter("rough",rough)
	mat.set_shader_parameter("gloss",.37 if fabric>.4 else .53)
	mat.set_shader_parameter("fabric",fabric)
	mat.set_shader_parameter("skin_bend",bend)
	mat.set_shader_parameter("elbow_offset",-length)
	if not minor_ink.is_empty():
		mat.set_shader_parameter("second_ink",Color(minor_ink))
		mat.set_shader_parameter("split_ink",true)
		mat.set_shader_parameter("division",division)
	node.material_override=mat
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	node.position=p
	return node

func _ring(row: Array)->Vector4:
	return Vector4(float(row[0]),float(row[1]),float(row[2]),float(row[3]))

func _sample_ring(rings: Array,i: int,t: float)->Vector4:
	var a:=_ring(rings[maxi(0,i-1)])
	var b:=_ring(rings[i])
	var c:=_ring(rings[i+1])
	var d:=_ring(rings[mini(rings.size()-1,i+2)])
	var t2:=t*t
	var t3:=t2*t
	var s:=.5*(2.*b+(-a+c)*t+(2.*a-5.*b+4.*c-d)*t2+(-a+3.*b-3.*c+d)*t3)
	s.x=lerpf(b.x,c.x,t)
	s.y=maxf(s.y,.0007)
	s.z=maxf(s.z,.0007)
	return s

func _loft_mesh(id: String,rings: Array,foot_axis: bool)->ArrayMesh:
	if sculpts.has(id): return sculpts[id]
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SIDES:=30
	const DENSITY:=3
	var shape: Array[Vector4]=[]
	for i in range(rings.size()-1):
		for j in range(DENSITY): shape.append(_sample_ring(rings,i,float(j)/DENSITY))
	shape.append(_ring(rings[-1]))
	for layer in range(shape.size()-1):
		for a in range(SIDES):
			for index: int in [0,1,3,0,3,2]:
				var u:=float(a+index%2)/SIDES
				var v:=float(layer+index/2)/(shape.size()-1.)
				var row:=shape[layer+index/2]
				var theta:=u*TAU
				var vertex:=Vector3(cos(theta)*row.y,row.x,sin(theta)*row.z+row.w)
				if foot_axis:
					vertex=Vector3(vertex.x,vertex.z,vertex.y)
					# Swap x as well to retain clockwise winding in the new axis.
					vertex.x=-vertex.x
				st.set_uv(Vector2(u,v))
				st.add_vertex(vertex)
	st.generate_normals()
	var result:=st.commit()
	sculpts[id]=result
	return result

func _swirl(parent: Node3D,points: Array,width: float,depth: float,color: String,shine:=.58,taper:=true) -> MeshInstance3D:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var vertices: Array[PackedVector3Array]=[]
	var path: Array[Vector3]=[]
	for i in range(points.size()-1):
		var a: Vector3=points[maxi(0,i-1)]
		var b: Vector3=points[i]
		var cc: Vector3=points[i+1]
		var d: Vector3=points[mini(points.size()-1,i+2)]
		for j in range(3):
			var t:=j/3.
			path.append(.5*(2.*b+(-a+cc)*t+(2.*a-5.*b+4.*cc-d)*t*t+(-a+3.*b-3.*cc+d)*t*t*t))
	path.append(points[-1])
	const SIDES:=13
	for i in range(path.size()):
		var tangent: Vector3=(path[mini(i+1,path.size()-1)]-path[maxi(0,i-1)]).normalized()
		var along:=float(i)/(path.size()-1.)
		var swell:=lerpf(1.,maxf(.015,pow(sin(along*PI),.60)*(1.-along*.41)),.97 if taper else .1)
		var pole:=Vector3.UP if absf(tangent.dot(Vector3.UP))<.90 else Vector3.FORWARD
		var cross:=tangent.cross(pole).normalized()
		var bay:=cross.cross(tangent).normalized()
		var row:=PackedVector3Array()
		for j in range(SIDES):
			var a:=j*TAU/SIDES
			row.append(path[i]+(cross*cos(a)*width+bay*sin(a)*depth)*swell)
		vertices.append(row)
	for i in range(vertices.size()-1):
		for j in range(SIDES):
			var k:=(j+1)%SIDES
			for v: Vector3 in [vertices[i][j],vertices[i][k],vertices[i+1][k],vertices[i][j],vertices[i+1][k],vertices[i+1][j]]:
				st.add_vertex(v)
	st.generate_normals()
	var node:=MeshInstance3D.new()
	node.mesh=st.commit()
	node.material_override=_material(color,shine)
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node

func _body() -> void:
	var shell:=avatar_id in ["pip","bolt"]
	var torso_id: String="body_"+avatar_id
	var contour: Array = [
		[-.174,.037,.038,-.01],[-.148,.129,.097,0.],[-.089,.149,.113,.003],
		[-.012,.163,.123,.003],[.073,.183,.125,-.007],[.119,.174,.109,-.008],
		[.150,.129,.077,-.010],[.164,.079,.061,-.014],[.172,.002,.002,-.014]]
	if avatar_id=="nova":
		contour=[[-.164,.001,.001,0.],[-.143,.132,.103,0.],[-.082,.138,.111,0.],[-.037,.132,.116,0.],[.053,.162,.122,.004],[.112,.169,.105,-.01],[.153,.118,.078,-.015],[.174,.001,.001,-.022]]
	elif shell:
		contour=[[-.164,.001,.001,0.],[-.142,.128,.104,-.01],[-.085,.151,.116,-.008],[.011,.157,.124,-.006],[.093,.169,.123,-.009],[.148,.136,.094,-.015],[.178,.001,.001,-.012]]
	if avatar_id=="bolt":
		_mesh(torso,Vector3(0,.01,-.004),Vector3(.352,.347,.255),palette[1],.63,true)
		_mesh(torso,Vector3(0,-.124,.012),Vector3(.246,.09,.198),"#28558d",.48,true)
	else:
		_sculpt(torso,torso_id,Vector3.ZERO,contour,palette[1],.91 if not shell else .44,.50 if not shell else .34)
		_sculpt(torso,"waist_shell" if shell else "ribbed_waist",Vector3.ZERO,[[-.185,.003,.002,0.],[-.165,.119,.096,0.],[-.13,.145,.110,0.],[-.118,.129,.096,0.],[-.106,.004,.004,0.]],palette[2] if shell else palette[1],.95 if not shell else .14,.41)
	_sculpt(torso,"neck",Vector3(0,.162,.002),[[-.03,.064,.06,0.],[.009,.079,.068,0.],[.067,.069,.06,0.],[.108,.043,.042,0.],[.116,.001,.002,0.]],palette[2] if avatar_id=="bolt" else palette[0],.04,.48)
	_sculpt(torso,"collar",Vector3(0,.156,.004),[[-.019,.093,.071,0.],[.004,.104,.081,0.],[.018,.091,.070,0.],[.026,.067,.060,0.]],palette[2] if shell else Color(palette[1]).darkened(.18).to_html(),.72,.41)
	if shell:
		_mesh(torso,Vector3(0,.027,.133),Vector3(.142,.136,.028),palette[2],.59,true)
		_mesh(torso,Vector3(0,.027,.154),Vector3(.088,.084,.021),"#33ddf1",.76,false,true)
		_mesh(torso,Vector3(-.012,.038,.168),Vector3(.034,.031,.011),"#dcffff",.72,false,true)
		if avatar_id=="bolt":
			for x in [-.053,.053]:
				_mesh(torso,Vector3(x,.07,-.132),Vector3(.033,.104,.023),"#25dcfc",.78,true,true)
			_mesh(torso,Vector3(0,-.04,-.126),Vector3(.162,.069,.025),"#4265a2",.48,true)
		else:
			_mesh(torso,Vector3(0,.025,-.126),Vector3(.143,.138,.039),"#1695a7",.62)
			_mesh(torso,Vector3(0,.025,-.153),Vector3(.064,.067,.019),"#aafbfa",.64)
	else:
		var accent: String = Color(palette[1]).darkened(.29).to_html()
		_swirl(torso,[Vector3(0,-.133,.111),Vector3(0,-.076,.122),Vector3(0,.028,.132),Vector3(0,.124,.11)],.008,.004,accent,.41,false)
		var zipper:=_mesh(torso,Vector3(0,.065,.132),Vector3(.018,.029,.013),palette[5],.63,true)
		zipper.rotation.z=.07
		if avatar_id=="kai":
			hood_motion=_joint(torso,Vector3(0,.126,-.083))
			_sculpt(hood_motion,"rounded_hood",Vector3.ZERO,[[-.116,.001,.001,-.08],[-.09,.083,.056,-.05],[-.035,.119,.069,-.045],[.027,.112,.081,-.027],[.055,.087,.064,-.018],[.077,.001,.004,-.009]],"#e9610a",1.,.54)
			_swirl(hood_motion,[Vector3(-.09,.035,-.086),Vector3(-.068,-.028,-.107),Vector3(0,-.08,-.109),Vector3(.068,-.028,-.107),Vector3(.09,.035,-.086)],.012,.006,"#ffab47",.51,false)
			for side in [-1.,1.]:
				_swirl(torso,[Vector3(side*.038,.135,.102),Vector3(side*.055,.095,.116),Vector3(side*.055,.058,.129),Vector3(side*.068,.028,.134)],.0075,.007,IVORY,.36,false)
				_mesh(torso,Vector3(side*.067,.025,.134),Vector3(.014,.026,.012),"#fae7c4",.62)
				_swirl(torso,[Vector3(side*.031,-.084,.12),Vector3(side*.071,-.074,.115),Vector3(side*.102,-.052,.097)],.01,.005,"#d85d09",.48,false)
		elif avatar_id=="nova":
			for side in [-1.,1.]:
				_swirl(torso,[Vector3(side*.147,.101,.077),Vector3(side*.111,.062,.106),Vector3(side*.08,.043,.117)],.015,.0045,"#d766ee",.47,false)
				_swirl(torso,[Vector3(side*.125,.061,-.099),Vector3(side*.071,.017,-.121),Vector3(0,-.029,-.123)],.012,.005,"#df83f6",.48,false)
		elif avatar_id=="moss":
			var patch:=_mesh(torso,Vector3(.053,-.044,-.12),Vector3(.104,.085,.018),"#ba8a72",.37,true)
			patch.rotation.z=-.21
			for y in [-.066,-.035,-.006]:
				_line(torso,Vector3(.017,y,-.134),Vector3(.038,y+.015,-.137),.009,"#574237")
			_swirl(torso,[Vector3(-.107,-.113,.079),Vector3(-.103,-.095,.089),Vector3(-.091,-.111,.098),Vector3(-.077,-.089,.102)],.009,.004,"#b9697f",.37,false)

func _limb_geometry() -> void:
	var full_bottom:=avatar_id in ["nova","pip","bolt"]
	var robot:=avatar_id=="bolt"
	var soft_space:=avatar_id=="pip"
	for side in [-1.,1.]:
		var leg:=_joint(hips,Vector3(side*.086,0,0))
		var knee:=_joint(leg,Vector3(0,-LIMB,0))
		var shoe:=_joint(knee,Vector3(0,-LIMB,0))
		legs.append(leg)
		knees.append(knee)
		shoes.append(shoe)
		var shin: String = palette[2] if full_bottom else palette[0]
		if robot:
			_sculpt(leg,"bolt_thigh",Vector3.ZERO,[[-.20,.001,.001,.0],[-.171,.051,.061,0.],[-.126,.066,.062,0.],[-.036,.088,.072,0.],[.02,.077,.064,0.],[.049,.001,.001,0.]],"#d9e5f9",.13,.37)
			_mesh(knee,Vector3(0,0,.048),Vector3(.111,.1,.049),"#365884",.53,true)
			_sculpt(knee,"bolt_piston",Vector3.ZERO,[[-.19,.001,.001,0.],[-.172,.068,.071,0.],[-.121,.064,.066,0.],[-.033,.054,.05,0.],[.026,.001,.001,0.]],"#1d68be",.1,.28)
			leg_skins.append(null)
		else:
			var contour: Array=[
				[-2.*LIMB+.001,.001,.001,-.005],[-2.*LIMB+.037,.044,.045,-.002],[-.271,.052,.052,-.003],
				[-.216,.052,.054,.003],[-.183,.060,.059,.004],[-.155,.063,.064,.001],[-.096,.073,.073,-.004],
				[-.032,.079,.072,-.004],[.016,.071,.065,0.],[.038,.001,.001,0.]]
			leg_skins.append(_sculpt(leg,"leg_"+avatar_id,Vector3.ZERO,contour,palette[2],.96 if not soft_space else .54,.49,true,LIMB,shin,-.152))
			if avatar_id=="nova":
				_swirl(leg,[Vector3(side*.071,-.009,-.016),Vector3(side*.079,-.054,-.012),Vector3(side*.072,-.097,-.008),Vector3(side*.062,-.141,.0)],.009,.006,"#b7a3d7",.37,false)
			if avatar_id=="moss" and side>0.:
				var patch:=_mesh(leg,Vector3(.029,-.101,.058),Vector3(.065,.059,.015),"#ad805c",.34,true)
				patch.rotation.z=-.21
				for i in range(3):
					_line(leg,Vector3(.004,-.119+i*.018,.068),Vector3(.016,-.11+i*.018,.07),.008,"#eac69a")
		_shoe(shoe,side)
		var arm:=_joint(torso,Vector3(side*.158,.105,.0))
		var elbow:=_joint(arm,Vector3(0,-.13,0))
		arms.append(arm)
		elbows.append(elbow)
		var hand: String=palette[3] if avatar_id in ["pip","bolt"] else palette[0]
		if robot:
			_sculpt(arm,"bolt_arm",Vector3.ZERO,[[-.137,.001,.001,0.],[-.118,.052,.053,0.],[-.060,.064,.067,0.],[.02,.073,.07,0.],[.052,.001,.001,0.]],"#ebf1fa",.1,.29)
			_sculpt(elbow,"bolt_arm_lower",Vector3.ZERO,[[-.11,.001,.001,0.],[-.099,.057,.055,0.],[-.061,.058,.054,0.],[.014,.047,.044,0.],[.034,.001,.001,0.]],"#1f6be2",.10,.34)
			sleeve_skins.append(null)
		else:
			var cuff_ink:=Color(palette[1]).darkened(.18).to_html()
			if soft_space: cuff_ink=palette[3]
			sleeve_skins.append(_sculpt(arm,"sleeve_"+avatar_id,Vector3.ZERO,[
				[-.231,.001,.001,0.],[-.221,.043,.044,.0],[-.195,.05,.048,0.],[-.149,.05,.051,.001],
				[-.12,.058,.061,-.003],[-.065,.061,.066,0.],[-.007,.073,.073,0.],[.033,.062,.062,-.002],[.049,.001,.001,-.002]],
				palette[1],.91 if not soft_space else .32,.52 if not soft_space else .37,true,.13,cuff_ink,-.196))
		_sculpt(elbow,"hand_"+str(side),Vector3(0,-.087,.007),[[-.089,.001,.001,.007],[-.078,.029,.032,.009],[-.055,.048,.048,.005],[-.024,.050,.045,.004],[.008,.037,.036,0.],[.021,.001,.001,0.]],hand,.18,.42)
		_swirl(elbow,[Vector3(-side*.028,-.133,.021),Vector3(-side*.038,-.113,.037),Vector3(-side*.038,-.097,.036)],.019,.019,hand,.56,false)

func _shoe(shoe: Node3D,side: float) -> void:
	var sole: String="#c9a27a" if avatar_id=="moss" else "#fff2db"
	var trim: String="#ad784b" if avatar_id=="moss" else sole
	_sculpt(shoe,"outsole",Vector3(0,-.043,.02),[
		[-.090,.023,.012,0.],[-.083,.053,.021,0.],[-.041,.071,.023,0.],[.041,.073,.022,0.],
		[.105,.078,.021,0.],[.150,.054,.018,0.],[.166,.001,.002,.004]],sole,.27,.49,false,.13,"",-.11,true)
	_sculpt(shoe,"sneaker_shell",Vector3(0,-.015,.015),[
		[-.078,.012,.016,.011],[-.070,.051,.051,.019],[-.030,.059,.065,.031],[.035,.065,.059,.016],
		[.092,.075,.043,.001],[.129,.060,.030,-.008],[.155,.001,.001,-.007]],palette[3],.41 if avatar_id!="bolt" else .11,.37,false,.13,"",-.11,true)
	_sculpt(shoe,"toecap",Vector3(0,-.024,.107),[
		[-.035,.069,.019,0.],[-.007,.075,.028,.002],[.028,.060,.026,-.005],
		[.054,.022,.013,-.013],[.058,.001,.001,-.012]],trim,.18,.37,false,.13,"",-.11,true)
	_swirl(shoe,[Vector3(side*.051,.017,.006),Vector3(side*.061,.013,.035),Vector3(side*.068,.004,.063)],.009,.006,trim,.61,false)
	if avatar_id in ["kai","nova","moss"]:
		for lace in [0,1,2]:
			var z: float=.023+lace*.018
			_swirl(shoe,[Vector3(-.031,.036-lace*.006,z-.006),Vector3(0,.054-lace*.006,z),Vector3(.031,.036-lace*.006,z+.006)],.006,.006,sole,.50,false)
	else:
		_sculpt(shoe,"boot_cuff",Vector3(0,.045,-.035),[[-.035,.046,.047,0.],[-.007,.063,.058,0.],[.039,.055,.051,0.],[.05,.039,.038,0.]],palette[2],.12,.32)

func _sync_skin() -> void:
	for i in range(2):
		if is_instance_valid(sleeve_skins[i]): sleeve_skins[i].material_override.set_shader_parameter("flex",elbows[i].rotation.x)
		if is_instance_valid(leg_skins[i]): leg_skins[i].material_override.set_shader_parameter("flex",knees[i].rotation.x)

func _face_geometry() -> void:
	if avatar_id=="bolt":
		_bolt()
		return
	var alien:=avatar_id=="pip"
	var moss:=avatar_id=="moss"
	var skin: String=palette[0]
	var rings: Array=[
		[-.221,.001,.002,.026],[-.201,.082,.074,.026],[-.158,.144,.122,.021],[-.103,.179,.151,.018],
		[-.029,.205,.166,.009],[.049,.207,.172,-.002],[.112,.193,.163,-.008],
		[.165,.165,.139,-.013],[.207,.113,.098,-.014],[.227,.002,.002,-.015]]
	if alien:
		rings=[[-.216,.001,.002,.026],[-.178,.129,.116,.012],[-.117,.187,.153,.013],[-.039,.222,.181,.005],[.07,.217,.181,-.007],[.148,.191,.158,-.014],[.208,.128,.110,-.023],[.234,.002,.002,-.022]]
	_sculpt(head,"face_"+avatar_id,Vector3.ZERO,rings,skin,.03,.41)
	if alien:
		for side in [-1.,1.]:
			var antenna:=_joint(head,Vector3(side*.109,.168,-.027))
			antennae.append(antenna)
			_swirl(antenna,[Vector3.ZERO,Vector3(side*.035,.08,-.006),Vector3(side*.064,.146,-.011),Vector3(side*.073,.166,-.015)],.030,.028,skin,.59,false)
			_sculpt(antenna,"pip_antenna",Vector3(side*.073,.144,-.015),[[-.035,.001,.002,0.],[-.014,.039,.033,0.],[.027,.05,.044,0.],[.055,.028,.025,0.],[.069,.002,.001,0.]],"#b6d94b",.08,.33)
	else:
		for side in [-1.,1.]:
			var ear:=_sculpt(head,"ear",Vector3(side*.195,-.038,.005),[[-.064,.002,.002,0.],[-.046,.033,.034,.003],[.001,.047,.039,0.],[.038,.026,.027,-.005],[.05,.001,.001,-.008]],skin,.03,.50)
			ear.rotation.z=side*-.29
			_swirl(head,[Vector3(side*.209,-.063,.035),Vector3(side*.223,-.036,.042),Vector3(side*.208,-.015,.038)],.010,.009,"#a16650" if not moss else "#779f6c",.47)
		_hair()
		var nose:=_sculpt(head,"nose",Vector3(0,-.031,.15),[
			[-.047,.001,.002,.018],[-.033,.037,.025,.026],[-.009,.036,.036,.026],
			[.025,.023,.020,.011],[.052,.006,.005,.004]],skin,.04,.45)
		nose.rotation.x=-.11
		for side in [-1.,1.]:
			for dot in range(3):
				if avatar_id=="kai":
					_mesh(head,Vector3(side*(.07+dot*.014),-.056+sin(dot*1.7)*.008,.164-dot*.008),Vector3(.009,.008,.006),"#bc7756",.39)
	_mouth()
	for side in [-1.,1.]:
		var socket:=_joint(head,Vector3(side*.091,.027,.151 if alien else .162))
		socket.rotation.y=side*.35
		socket.rotation.z=side*.13 if alien else side*.02
		eye_group.append(socket)
		if not alien:
			_mesh(socket,Vector3(0,.0,.014),Vector3(.128,.119,.041),"#69442f" if not moss else "#4d5d38",.37)
			_mesh(socket,Vector3(0,-.004,.026),Vector3(.114,.107,.043),"#fff6dc",.64)
			var brown: String="#754b30" if not moss else "#718b48"
			_mesh(socket,Vector3(-side*.002,-.007,.047),Vector3(.067,.081,.029),brown,.71)
		_mesh(socket,Vector3(0.,-.007,.039 if alien else .064),Vector3(.133,.163,.073) if alien else Vector3(.047,.062,.024),"#10201e" if alien else EAR_EYES,.82)
		_mesh(socket,Vector3(-.015,.020,.071 if alien else .077),Vector3(.024,.024,.010),"#fff9e9",.8)
		_mesh(socket,Vector3(.015,-.023,.065 if alien else .074),Vector3(.009,.012,.006),"#d7e6d7",.61)
		if not alien:
			_swirl(head,[Vector3(side*.04,.102,.158),Vector3(side*.087,.116,.165),Vector3(side*.118,.114,.159),Vector3(side*.15,.102,.137)],.013,.012,palette[4],.44,false)
	if moss:
		_swirl(head,[Vector3(-.177,.071,.121),Vector3(-.153,.105,.145),Vector3(-.109,.132,.144)],.007,.005,"#6e5e45",.42,false)
		for i in range(3):
			_line(head,Vector3(-.18+i*.024,.084+i*.018,.116),Vector3(-.162+i*.024,.07+i*.018,.145),.009,"#674f3d")

func _mouth_fill(name: String,hex: String,y_low: float,y_high: float,width: float,depth_bias:=.0)->void:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(18):
		for idx: int in [0,2,3,0,3,1]:
			var t:=float(i+idx%2)/18.
			var q:=2.*t-1.
			var thin:=pow(absf(q),1.81)
			var x:=width*q
			var y:=lerpf(y_high if idx<2 else y_low,-.097+depth_bias,thin)
			if avatar_id=="moss": y+=x*.14
			var z:=.184-.022*q*q+(depth_bias*.18)
			st.set_normal(Vector3(0,0,1))
			st.add_vertex(Vector3(x,y,z))
	var node:=MeshInstance3D.new()
	node.name=name
	node.mesh=st.commit()
	var mat:=_material(hex,.48).duplicate() as StandardMaterial3D
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	node.material_override=mat
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	head.add_child(node)

func _mouth() -> void:
	var alien:=avatar_id=="pip"
	var width:=.086 if alien else .079
	_mouth_fill("Smile","#482024",-.147,-.082,width)
	if avatar_id=="moss":
		_mesh(head,Vector3(.021,-.101,.189),Vector3(.032,.027,.016),"#fff4d7",.58,true).rotation.z=-.11
	elif not alien:
		_mouth_fill("Teeth","#fff4dc",-.102,-.086,.065,.010)
	_mouth_fill("Tongue","#e76c75",-.141,-.129,.050,.016)

func _hair() -> void:
	var hair: String=palette[4]
	var nova:=avatar_id=="nova"
	var moss:=avatar_id=="moss"
	var honey: String="#594033" if nova else ("#3b766b" if moss else "#6a422c")
	var low: String="#281814" if not moss else "#234744"
	_sculpt(head,"scalp_"+avatar_id,Vector3(0,0,-.023),[
		[-.057,.002,.002,-.031],[-.036,.154,.105,-.016],[.026,.194,.142,-.017],
		[.103,.212,.164,-.018],[.179,.191,.151,-.009],[.224,.123,.102,-.01],[.247,.002,.002,-.018]],hair,.23,.45)
	for side in [-1.,1.]:
		_swirl(head,[Vector3(side*.137,.165,.005),Vector3(side*.183,.121,.026),Vector3(side*.202,.060,.041),Vector3(side*.179,-.038,.051)],.047,.034,low,.52)
		_swirl(head,[Vector3(side*.045,.202,-.063),Vector3(side*.094,.165,-.149),Vector3(side*.137,.079,-.15),Vector3(side*.14,.014,-.114)],.027,.030,honey,.54)
	if nova:
		for i in range(7):
			var x:=-.157+i*.050
			_swirl(head,[Vector3(x-.037,.177,-.055),Vector3(x-.026,.225,-.01),Vector3(x+.026,.204,.08),Vector3(x+.032,.149,.121),Vector3(x+.007,.139,.125),Vector3(x-.018,.172,.144)],.044,.041,honey if i%3==1 else hair,.59)
		pony=_joint(head,Vector3(-.104,.167,-.167))
		_sculpt(pony,"gold_ponytail_band",Vector3(-.008,.058,-.036),[[-.034,.040,.048,0.],[-.009,.063,.062,0.],[.029,.058,.058,0.],[.053,.038,.041,0.]],"#eab353",.24,.26)
		for i in range(6):
			var x:=-.108+float(i)*.029
			var top:=.119+sin(i*.43)*.079
			_swirl(pony,[Vector3(-.018,.065,-.027),Vector3(x,top,-.091),Vector3(x-.036,top-.035,-.146),Vector3(x+.014,.043,-.183),Vector3(x-.014,-.032-i*.005,-.169),Vector3(x+.014,-.081,-.126),Vector3(x+.048,-.065,-.079)],.051,.048,honey if i==1 or i==4 else hair,.54)
		_swirl(head,[Vector3(-.151,.183,.105),Vector3(-.189,.114,.133),Vector3(-.178,.035,.13),Vector3(-.182,.01,.108),Vector3(-.198,.046,.099)],.025,.022,honey,.56)
		_mesh(head,Vector3(.221,-.072,.041),Vector3(.033,.047,.025),"#f7bf4c",.67)
	else:
		for i in range(7):
			var x:=-.17+float(i)*.051
			var f:=sin(float(i)*.64)
			var tip:=Vector3(x+.062,.168+f*.077,.135+f*.036)
			if moss: tip=Vector3(x-.080,.184+f*.071,.09+f*.034)
			_swirl(head,[Vector3(x-.014,.181,-.113),Vector3(x-.049,.215+f*.027,-.001),Vector3(x-.033,.195+f*.039,.106),tip],.063,.043,honey if i in [1,4] else hair,.59)
		_swirl(head,[Vector3(-.095,.208,-.02),Vector3(-.136,.192,.112),Vector3(-.185,.111,.116),Vector3(-.214,.066,.082)],.044,.033,honey,.54)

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
	_sync_skin()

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

# The board controls the short impulse; joint poses never change character facing.
func blocked_pose(strength: float,lost_heart: bool) -> void:
	idle(0.,true)
	if not is_instance_valid(body_root): return
	var t:=clampf(strength,0.,1.)
	if not lost_heart:
		torso.rotation.x=-.15*t
		head.rotation.x=-.15*t
		arms[0].rotation.x-=.36*t
		arms[1].rotation.x-=.36*t
	else:
		match avatar_id:
			"kai": # Guard up, then settle.
				torso.rotation.x=-.28*t
				arms[0].rotation.x-=1.03*t
				arms[1].rotation.x-=1.03*t
				elbows[0].rotation.x-=.52*t
				elbows[1].rotation.x-=.52*t
			"nova": # Turn away and shield with one arm.
				torso.rotation.y=.33*t
				head.rotation.z=.29*t
				arms[0].rotation.x-=1.14*t
				arms[0].rotation.z-=.34*t
			"pip": # Springy antenna recoil and wide arms.
				head.rotation.x=-.34*t
				arms[0].rotation.z-=.64*t
				arms[1].rotation.z+=.64*t
				_secondary(1.,t)
			"bolt": # Brief mechanical lock-up.
				torso.rotation.x=-.20*t
				head.rotation.y=.30*t
				arms[0].rotation.x-=.94*t
				arms[1].rotation.x-=.70*t
				elbows[1].rotation.x-=.72*t
			"moss": # Duck into the hood.
				torso.position.y-=.05*t
				torso.rotation.x=.26*t
				head.rotation.x=.30*t
				arms[0].rotation.x-=.60*t
				arms[1].rotation.x-=.60*t
		_blink(1.-.77*t)
	_sync_skin()

func celebrate(progress: float,reduced:=false) -> void:
	idle(0.,true)
	if not is_instance_valid(body_root): return
	if reduced:
		head.rotation.z=.11
		arms[1].rotation.x=-1.06
		_sync_skin()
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
	_sync_skin()
